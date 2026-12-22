extends "res://tools/art/g13_life_med_crew.gd"
## LIFE-R2 medicine production, a whole floor. Process order: goods in by the lift -> weighing booth -> fermenters ->
## chromatography -> freeze dryer along the back wall; carts take weighed bins over the aisle to the pass box; inside the
## glazed cleanroom suite: granulator -> tablet press -> blister line and cartoner on the north side, vial line, quality
## control and the finished pallets on the south side. Machines: g13_life_med_parts.gd; workers: g13_life_med_crew.gd.

const FL_CLEAN := Color8(104, 140, 142)    # sealed resin, mid tone: white suits stand out on it
const FL_STER := Color8(94, 130, 150)
const FL_PACK := Color8(112, 142, 128)
const FL_QC := Color8(112, 128, 148)
const FL_GOWN := Color8(150, 166, 164)
const FL_NORTH := Color8(116, 128, 126)
const BEACONS := [Vector3(5.45, 4.95, 0), Vector3(11.05, 5.0, 0), Vector3(16.75, 5.0, 0), Vector3(8.78, 7.05, 0), Vector3(19.75, 7.05, 0)]
const INLET := Vector3(6.0, 3.9, 0.1)      # on the open floor before the empty racking and pallets
const GOODS := [[16.55, 10.75], [17.75, 10.75], [16.55, 12.1], [17.75, 12.1]]   # finished pallets, tiles

static var LAID: Array = []


static func spec() -> Dictionary:
	return {
		"name": "MEDICINE PRODUCTION - CLEANROOM PHARMACY PLANT", "file": "life_medicine", "key": 0.42,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - A 1.8 M PERSON IS 18 PX - ALL NUMBERS PROVISIONAL - CIVILIAN WORKERS ONLY",
		"paint": LAID, "hall": _hall_life, "bunker_fixtures": true, "worker_s": WS,
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -3.0, 0.0], "gate": [5, 7], "hd": 5.0, "build": _store_room},
			{"kind": "room", "axis": "w", "rect": [-2.5, 0.0, 7.0, 9.0], "gate": [7, 9], "hd": 4.0, "build": _plant_room},
		],
		"lamps": [[5.0, 5.0], [10.0, 5.0], [16.0, 7.0], [8.0, 12.0], [18.0, 3.0]],
		"machines": [
			{"title": "GOODS IN + WEIGHING BOOTH", "at": [8.6, 2.0, 1.6], "size": [220, 150]},
			{"title": "TWO FERMENTERS - AGITATORS, PORTS, HOSES", "at": [12.9, 2.5, 2.6], "size": [200, 150]},
			{"title": "COLUMNS + FREEZE DRYER WITH DOMED DOOR", "at": [17.1, 2.3, 2.2], "size": [230, 150]},
			{"title": "FLUID-BED GRANULATOR - WHEELED BOWL", "at": [10.0, 8.7, 3.0], "size": [150, 150]},
			{"title": "ROTARY TABLET PRESS - TURRET, HOPPERS, TUB", "at": [12.9, 8.9, 2.4], "size": [150, 150]},
			{"title": "BLISTER LINE AND CARTONER", "at": [17.0, 8.9, 1.4], "size": [260, 170]},
			{"title": "VIAL LINE - WASH, HOT TUNNEL, FILL, STOPPER, TABLE", "at": [10.2, 12.0, 1.4], "size": [270, 180]},
			{"title": "QUALITY CONTROL + FINISHED PALLETS", "at": [16.9, 12.2, 1.0], "size": [280, 170]},
			{"title": "AIR LOCK, GOWNING, WATER STILLS", "at": [6.4, 9.2, 1.8], "size": [230, 150]},
		],
		"posts": 6,
		"cycles": [
			{"id": "compounder", "s": WS, "title": "COMPOUNDER - SCOOPS, WEIGHS, FILLS THE BIN, SETS IT ON THE CART, TAKES THE EMPTY BIN", "at": [10.0, 2.5, 1.2], "size": [120, 92]},
			{"id": "fermentation_tech", "s": WS, "title": "FERMENTATION TECH - DRAWS A SAMPLE, HOLDS IT TO THE LIGHT, TESTS AND LOGS IT", "at": [11.7, 3.1, 1.4], "size": [110, 84]},
			{"id": "granulator_op", "s": WS, "title": "GRANULATOR OPERATOR - FILLS THE BOWL, ROLLS IT IN, LOCKS IT, PULLS IT OUT EMPTY", "at": [10.2, 9.1, 1.8], "size": [110, 116]},
			{"id": "press_op", "s": WS, "title": "PRESS OPERATOR - LIFTS THE BIN, CLIMBS, TIPS IT INTO THE HOPPER, SAMPLES TABLETS", "at": [12.75, 9.2, 1.5], "size": [120, 110]},
			{"id": "packer", "s": WS, "title": "PACKER - LIFTS A CARTON OFF THE LINE, TURNS, SEALS IT ON THE ROLLERS, TWICE A LOOP", "at": [19.2, 10.2, 0.9], "size": [120, 110]},
			{"id": "qc_analyst", "s": WS, "title": "QC ANALYST - MICROSCOPE, ANALYSER, RELEASE ENTRY", "at": [15.0, 12.7, 1.1], "size": [116, 84]},
		],
		"steps": [
			"DRUMS AND SACKS OF FEEDSTOCK COME OFF THE LIFT INTO THE RACKING", "THE COMPOUNDER WEIGHS THEM IN THE FILTERED BOOTH; CARTS TAKE THE BINS ACROSS TO THE PASS BOX",
			"FERMENTERS GROW THE ACTIVE INGREDIENT, THE COLUMNS PURIFY IT, THE FREEZE DRYER DRIES IT", "THE GRANULATOR MIXES AND DRIES THE POWDER, THE ROTARY PRESS STAMPS TABLETS",
			"THE BLISTER LINE SEALS THEM IN CARDS AND BOXES THEM; THE VIAL LINE WASHES, FILLS AND CAPS VIALS", "QUALITY CONTROL TESTS A SAMPLE, THEN THE CARTONS WITH THE GREEN CROSS GO ON THE PALLETS: THAT STACK IS THE STOCK",
		],
	}


## Floor paint for the current building stage. Called from the store room's builder, which runs before the paint is laid.
static func _lay_floor() -> void:
	LAID.clear()
	if BSTAGE >= 3:
		LAID.append_array(slab(8.75, 0.45, 11.15, 5.0, FL_NORTH, 0.06))
		LAID.append_array(slab(11.2, 0.45, 19.9, 5.0, FL_CLEAN.darkened(0.08), 0.08))
		LAID.append_array(slab(5.4, 3.35, 7.95, 4.75, Color8(120, 122, 116), 0.04))
		LAID.append_array(slab(7.0, 7.25, 8.9, 10.4, FL_GOWN, 0.08))
		LAID.append_array(slab(8.9, 7.25, 14.2, 10.4, FL_CLEAN))
		LAID.append_array(slab(14.2, 7.25, 19.9, 10.4, FL_PACK))
		LAID.append_array(slab(7.0, 10.4, 13.8, 13.9, FL_STER))
		LAID.append_array(slab(13.8, 10.4, 16.3, 13.9, FL_QC))
		LAID.append_array(slab(16.3, 10.4, 19.9, 13.9, FL_PACK.darkened(0.05)))
		LAID.append_array(slab(3.75, 8.75, 6.85, 13.85, Color8(118, 122, 118), 0.04))
		# green route from the air lock through the rooms; cart crossing on the aisle
		LAID.append_array(rect_segs(10.15, 5.35, 11.1, 6.75, Color(0.95, 0.95, 0.9, 0.55), 0.18))
		for g in GOODS:
			LAID.append_array(rect_segs(g[0] - 0.08, g[1] - 0.08, g[0] + 1.02, g[1] + 1.02, Color(0.95, 0.85, 0.25, 0.8)))
	LAID.append_array(lanes())


static func _store_room(S: Array, _t: Dictionary) -> void:
	_lay_floor()
	for i in 4:
		for j in 2:
			drum(S, 5.25 + 0.48 * i, -2.5 + 0.8 * j, PUMPB if LSTATE != "input" or i == 0 and j == 0 else Color8(70, 72, 70), 1.2, 0.5)


static func _plant_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, -2.3, -0.8, 7.2, 8.8, 0.0, 2.2, SS_D)
	cz(pt, -1.5, 8.0, 2.2, 2.6, 2.2, STEEL_D, 14)
	var a := TAU * mph() * 4.0
	for i in 4:
		rod(pt, Vector3(-1.5, 8.0, 2.65), Vector3(-1.5 + cos(a + i * PI / 2.0) * 0.45, 8.0 + sin(a + i * PI / 2.0) * 0.45, 2.65), 0.12, CWHITE)


static func _hall_life(S: Array) -> void:
	wall_services(S, [[5, 7]], [[7, 9]], false)
	site(S, [[7.1, 8.7, 0.5, 1.3], [9.05, 11.1, 0.9, 2.1], [11.4, 14.4, 1.5, 3.0], [14.6, 16.6, 1.5, 3.3], [17.15, 19.85, 0.8, 3.15], [9.6, 10.7, 7.9, 8.8], [12.0, 13.4, 8.1, 9.0], [14.5, 19.6, 8.4, 9.3], [7.4, 13.0, 11.5, 12.4], [14.1, 16.1, 12.3, 12.9]])
	REC_SRC = "signs"
	_signs(S)
	_mats(S)
	REC_SRC = "feedstock racking and pallets"
	goods_in(S)
	var sc := s_compounder()
	var fill := 0.0
	var bin_on := true
	if LSTATE == "work":
		fill = (0.5 * ss(0.3, 0.7, prog(sc, "pour1")) + 0.5 * ss(0.3, 0.7, prog(sc, "pour2"))) * (1.0 - ss(0.3, 0.8, prog(sc, "fill")))
		bin_on = prog(sc, "lift") < 0.25 or prog(sc, "put") >= 0.75
	REC_SRC = "weighing booth"
	booth_weigh(S, fill, bin_on)
	REC_SRC = "carts"
	carts(S, sc)
	REC_SRC = "fermenters and media tanks"
	fermenters(S)
	REC_SRC = "sample desk"
	_sample_desk(S)
	REC_SRC = "columns, pump skid, totes"
	columns(S)
	REC_SRC = "freeze dryer"
	freeze_dryer(S, _door())
	REC_SRC = "vial trolleys (north)"
	vial_trolley(S, 18.6, 4.45, AQUA, LSTATE != "input")
	REC_SRC = "vial trolleys (north)"
	vial_trolley(S, 19.4, 4.45, AMB, LSTATE != "input")
	REC_SRC = "vial trolleys (north)"
	vial_trolley(S, 17.05, 4.45, AMB, LSTATE != "input")
	var b := bowl()
	REC_SRC = "granulator"
	granulator(S, b.y, b.lvl, b.lock, b.run)
	REC_SRC = "powder bins"
	_powder_bin(S)
	REC_SRC = "tablet press and tub"
	press(S, 0.9 if LSTATE != "input" else 0.0)
	REC_SRC = "press steps"
	press_steps(S)
	REC_SRC = "press charging bin"
	press_bin(S)
	var bs := belt_state()
	REC_SRC = "blister line and cartoner"
	blister_line(S, bs.adv, bs.end)
	REC_SRC = "roller conveyor and wrapper"
	rollers(S)
	REC_SRC = "vial line"
	vial_line(S)
	REC_SRC = "gowning, reels, vial racks"
	_rooms(S)
	REC_SRC = "finished pallets and cold cabinet"
	_goods_out(S)
	REC_SRC = "quality control"
	_qc(S)
	REC_SRC = "water stills, services, packaging store"
	_utilities(S)
	REC_SRC = "glass walls, air lock, pass box, duct"
	_suite_walls(S)
	REC_SRC = "Workers"
	crew_all(S)
	beacons(S, BEACONS, INLET)
	_state(S)
	_labels_life()


## Freeze dryer door over the 18 s loop: shut, swings open, stands open while the shelves are read, swings shut.
static func _door() -> float:
	if LSTATE == "damaged" or LSTATE == "work":
		return ss(0.34, 0.5, mq()) - ss(0.78, 0.94, mq())
	return 0.0


static func _mats(S: Array) -> void:
	pads(S, POSTS, Color8(52, 78, 92))


# ------------------------------------------------------------------ signs that need no text
static func _signs(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	# green cross on a white panel, back wall and west wall
	for x in [9.15, 16.7]:
		bx(pt, x - 0.5, x + 0.5, 0.1, 0.13, 1.95, 5.55, Color8(240, 242, 236))
		cross(pt, Vector3(x, 0.135, 3.75), "y", 1.45)
	bx(pt, 0.1, 0.13, 12.4, 13.4, 1.95, 5.55, Color8(240, 242, 236))
	cross(pt, Vector3(0.135, 12.9, 3.75), "x", 1.45)
	# the product on the wall: a blister card 7 m wide
	card_sign(pt, 11.75, 13.75, 0.13, 2.1, 5.5, 4, 4)
	# lit double cross over the air-lock door
	if BSTAGE >= 4:
		var q := M.part(S, 1)
		rod(q, Vector3(7.75, 7.25, 2.6), Vector3(7.75, 7.25, 3.3), 0.1, SS_D)
		var on := lc(Color8(60, 236, 120)) if LSTATE != "work" else Color8(60, 236, 120)
		var c := Vector3(7.75, 7.25, 4.5)   # square to the camera, like a pharmacy's street sign
		for ring in [[1.3, 0.5, Color8(240, 246, 240)], [1.08, 0.3, on]]:
			var s: float = ring[0]
			var t: float = ring[1]
			for r in [[s, t], [t, s]]:
				var hx: float = r[0] * 0.7071 / 4.0 * 0.95
				var fwd := 0.0 if ring[0] > 1.2 else 0.02
				pg(q, [c + Vector3(-hx + fwd, hx + fwd, -r[1]), c + Vector3(hx + fwd, -hx + fwd, -r[1]), c + Vector3(hx + fwd, -hx + fwd, r[1]), c + Vector3(-hx + fwd, hx + fwd, r[1])], ring[2], Vector3.ZERO)
		if LSTATE == "work":
			glow(q, Vector3(7.75, 7.3, 4.35), 3.4, Color(0.3, 1.0, 0.5, 0.16))


# ------------------------------------------------------------------ rooms
static func _suite_walls(S: Array) -> void:
	# tall glass on the two sides behind the machines, waist-high cut-away glass on the sides toward the camera
	glazing(S, Vector2(7.0, 7.22), Vector2(7.42, 7.22), 2.6)
	glazing(S, Vector2(8.1, 7.22), Vector2(9.0, 7.22), 2.6)
	glazing(S, Vector2(9.7, 7.22), Vector2(19.9, 7.22), 2.6)
	glazing(S, Vector2(7.0, 7.22), Vector2(7.0, 13.9), 2.6)
	glazing(S, Vector2(8.9, 7.22), Vector2(8.9, 9.3), 1.5)
	glazing(S, Vector2(7.0, 10.42), Vector2(8.2, 10.42), 1.4)
	glazing(S, Vector2(8.9, 10.42), Vector2(13.1, 10.42), 1.4)
	glazing(S, Vector2(13.8, 10.42), Vector2(15.4, 10.42), 1.4)
	glazing(S, Vector2(16.3, 10.42), Vector2(18.6, 10.42), 1.4)
	glazing(S, Vector2(11.55, 7.22), Vector2(11.55, 9.1), 1.4)
	glazing(S, Vector2(14.2, 7.22), Vector2(14.2, 9.4), 1.4)
	glazing(S, Vector2(13.8, 10.42), Vector2(13.8, 13.0), 1.4)
	glazing(S, Vector2(16.3, 10.42), Vector2(16.3, 13.0), 1.4)
	glazing(S, Vector2(7.0, 13.88), Vector2(19.9, 13.88), 1.1, 0.2)
	glazing(S, Vector2(19.9, 7.22), Vector2(19.9, 13.88), 1.1, 0.2)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	# air lock: outer door in the aisle wall, inner door behind it, a lamp over each: never both green
	for d in [[7.42, 7.22, true], [7.42, 8.55, false]]:
		var y: float = d[1]
		for x in [7.42, 8.06]:
			bx(pt, x, x + 0.05, y - 0.04, y + 0.04, 0.0, 2.6, SS_D)
		bx(pt, 7.42, 8.11, y - 0.05, y + 0.05, 2.45, 2.78, SS)
		bx(pt, 7.47, 8.06, y - 0.02, y + 0.02, 0.0, 0.5, SS)
		pane(pt, Vector2(7.47, y), Vector2(8.06, y), 0.5, 2.45, Color(0.6, 0.9, 0.8, 0.24))
		bx(pt, 7.7, 7.83, y + 0.05, y + 0.07, 2.53, 2.7, lc(RED if d[2] else Color8(90, 230, 120)))
	glazing(S, Vector2(8.11, 8.55), Vector2(8.9, 8.55), 1.5)
	glazing(S, Vector2(7.0, 8.55), Vector2(7.42, 8.55), 1.5)
	# pass box in the glass: steel hatch box, open mouth on the aisle side, a bin seen inside
	bx(pt, 9.0, 9.7, 7.14, 7.55, 0.0, 0.5, SS_D)
	bx(pt, 9.0, 9.7, 7.14, 7.55, 0.5, 1.75, SS)
	bx(pt, 9.0, 9.7, 7.1, 7.6, 1.75, 1.9, SS_D)
	pg(pt, [Vector3(9.1, 7.552, 0.65), Vector3(9.6, 7.552, 0.65), Vector3(9.6, 7.552, 1.6), Vector3(9.1, 7.552, 1.6)], Color8(60, 92, 104), Vector3(0, 1, 0))
	bx(pt, 9.62, 9.68, 7.55, 7.57, 1.0, 1.25, lc(Color8(90, 230, 120)))
	# clean-air unit on the air-lock roof, its duct from the plant room on hangers, a branch to the filling machine
	if BSTAGE >= 4:
		for p in [Vector2(1.6, 7.95), Vector2(4.4, 7.95), Vector2(6.6, 7.95)]:
			rod(pt, Vector3(p.x, p.y, 0.0), Vector3(p.x, p.y, 3.0), 0.09, STEEL_D)
		cyh(pt, Vector3(-0.6, 7.95, 3.35), Vector3(7.1, 7.95, 3.35), 0.42, SS, 12)
		bx(pt, 7.03, 7.4, 7.7, 8.2, 2.72, 3.85, CWHITE)   # filter box on the glass wall's corner, grille over the gowning room
		bx(pt, 7.01, 7.42, 7.68, 8.22, 3.85, 3.95, SS_D)
		for k in 5:
			ln(pt, Vector3(7.402, 7.75, 2.9 + 0.16 * k), Vector3(7.402, 8.15, 2.9 + 0.16 * k), STEEL_D, Vector3(1, 0, 0))
		for i in 7:
			cyh(pt, Vector3(0.6 + 1.0 * i, 7.95, 3.35), Vector3(0.65 + 1.0 * i, 7.95, 3.35), 0.47, SS_D, 12)


static func _rooms(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	# gowning room: lockers, step-over bench with clean boots, white suits on a rail, hand-wash sink, cap dispenser
	for i in 4:
		bx(pt, 7.06, 7.3, 8.72 + 0.32 * i, 9.02 + 0.32 * i, 0.0, 2.0, Color8(96, 152, 178))
		ln(pt, Vector3(7.301, 8.78 + 0.32 * i, 1.6), Vector3(7.301, 8.96 + 0.32 * i, 1.6), Color8(50, 84, 104), Vector3(1, 0, 0))
		ln(pt, Vector3(7.301, 8.78 + 0.32 * i, 1.45), Vector3(7.301, 8.96 + 0.32 * i, 1.45), Color8(50, 84, 104), Vector3(1, 0, 0))
	bx(pt, 7.75, 7.93, 8.85, 9.95, 0.4, 0.5, CWHITE)
	for i in 4:
		bx(pt, 7.78, 7.9, 8.92 + 0.26 * i, 9.0 + 0.26 * i, 0.5, 0.66, [PUMPB, CWHITE][i % 2])
	for y in [8.87, 9.88]:
		bx(pt, 7.78, 7.9, y, y + 0.05, 0.0, 0.4, SS_D)
	for x in [8.05, 8.8]:
		bx(pt, x, x + 0.03, 10.05, 10.08, 0.0, 2.1, SS_D)
	rod(pt, Vector3(8.05, 10.06, 2.05), Vector3(8.83, 10.06, 2.05), 0.06, SS_D)
	for i in 4:
		bx(pt, 8.1 + 0.18 * i, 8.22 + 0.18 * i, 10.03, 10.1, 0.85, 1.95, Color8(246, 248, 244))
		bx(pt, 8.13 + 0.18 * i, 8.19 + 0.18 * i, 10.03, 10.1, 1.95, 2.08, RED)
	# deduster and metal check between press and blister line; racks of tablet tubs on both sides
	for k in 2:
		tub(S, 14.45, 9.72, 0.1 + 0.62 * k, 0.95 if LSTATE != "input" else 0.0)
		tub(S, 14.95, 9.72, 0.1 + 0.62 * k, 0.95 if LSTATE != "input" else 0.0, PUMPB, [CWHITE, CWHITE, Color8(230, 236, 244)])
	for x in [14.22, 14.7, 15.18]:
		bx(pt, x, x + 0.03, 9.54, 9.57, 0.0, 1.45, SS_D)
		bx(pt, x, x + 0.03, 9.87, 9.9, 0.0, 1.45, SS_D)
	# foil and film store by the blister line: upright reels on a pallet, stacks of flat green-cross cartons
	bx(pt, 15.75, 17.1, 9.65, 10.25, 0.0, 0.16, PALLET)
	for i in 3:
		cz(pt, 15.98 + 0.42 * i, 9.94, 0.16, 0.62, 0.72, [Color8(150, 206, 232), FOIL, Color8(150, 206, 232)][i], 16)
		cz(pt, 15.98 + 0.42 * i, 9.94, 0.62, 0.64, 0.2, STEEL_D, 8)
	bx(pt, 17.35, 18.55, 9.65, 10.25, 0.0, 0.16, PALLET)
	for i in 2:
		for k in 6:
			bx(pt, 17.4 + 0.58 * i, 17.92 + 0.58 * i, 9.7, 10.2, 0.16 + 0.13 * k, 0.27 + 0.13 * k, CARTON)
		cross(pt, Vector3(17.66 + 0.58 * i, 9.95, 0.925), "z", 0.62)
	# sterile room: racks of filled vials cooling, tray station, returns bin
	vial_trolley(S, 7.65, 13.2, AMB, LSTATE != "input")
	vial_trolley(S, 8.45, 13.2, AQUA, LSTATE != "input")
	vial_trolley(S, 9.25, 13.2, AMB, LSTATE != "input")
	bx(pt, 10.2, 12.0, 12.95, 13.45, 0.82, 0.9, SS)
	for x in [10.23, 11.1, 11.92]:
		for y in [12.98, 13.38]:
			bx(pt, x, x + 0.04, y, y + 0.04, 0.0, 0.82, SS_D)
	bx(pt, 10.25, 11.95, 13.0, 13.4, 0.25, 0.32, SS)
	for i in 3:
		vial_tray(pt, 10.26 + 0.58 * i, 10.78 + 0.58 * i, 13.0, 13.4, 0.9, [AMB, AQUA, AMB][i], 6, 4, LSTATE != "input")
	for i in 4:
		carton(pt, 10.35 + 0.4 * i, 13.06, 0.32, 0.3, 0.28, 0.45)
	# empty vials in shrink wrap, waiting for the washer
	bx(pt, 12.45, 13.55, 12.95, 13.65, 0.0, 0.16, PALLET)
	for k in 3:
		bx(pt, 12.5, 13.5, 13.0, 13.6, 0.16 + 0.42 * k, 0.55 + 0.42 * k, Color8(170, 212, 226))
		for i in 8:
			ln(pt, Vector3(12.55 + 0.13 * i, 13.602, 0.2 + 0.42 * k), Vector3(12.55 + 0.13 * i, 13.602, 0.5 + 0.42 * k), Color8(232, 246, 250), Vector3(0, 1, 0))
	# filter terminal over the filling machine
	if moving():
		glow(pt, Vector3(10.7, 12.5, 0.05), 3.4, Color(0.8, 0.95, 1.0, 0.16))


## The compounder's weighed powder, brought by the pass box to the granulator operator's right hand.
static func _powder_bin(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var x := 10.44
	var y := 9.75
	for d in [Vector2(-0.12, -0.12), Vector2(0.09, -0.12), Vector2(-0.12, 0.09), Vector2(0.09, 0.09)]:
		bx(pt, x + d.x, x + d.x + 0.03, y + d.y, y + d.y + 0.03, 0.0, 0.35, SS_D)
	cz(pt, x, y, 0.3, 1.0, 0.55, SS, 14)
	ringz(pt, x, y, 0.92, 0.6, SS_D)
	# powder level: three scoops go out while the bowl is charged; the spout from the pass box side refills it afterwards
	var lvl := 1.0 if LSTATE != "input" else 0.0
	if LSTATE == "work":
		var st := s_granulator()
		var v := prog(st, "charge") * 3.0
		var out := 0.0
		for k in 3:
			out += ss(0.1, 0.24, v - k)
		lvl = 1.0 - 0.3 * out + 0.9 * prog(st, "run")
	cz(pt, x, y, 1.0, 1.04, 0.55, SS, 14)
	cz(pt, x, y, 1.041, 1.045, 0.49, Color8(70, 80, 88), 12)
	if lvl > 0.02:
		cz(pt, x, y, 1.046, 1.05 + 0.2 * lvl, 0.2 + 0.28 * lvl, POWDER, 12, 0.08)
	rod(pt, Vector3(x + 0.17, y - 0.12, 0.0), Vector3(x + 0.17, y - 0.12, 2.2), 0.07, SS_D)
	rod(pt, Vector3(x + 0.17, y - 0.12, 2.2), Vector3(x, y, 2.2), 0.09, SS_D)
	cz(pt, x, y, 1.85, 2.2, 0.1, SS, 10, 0.22)
	if LSTATE == "work" and prog(s_granulator(), "run") > 0.05 and prog(s_granulator(), "run") < 0.95:
		for i in 5:
			dot(pt, x + 0.008 * (i % 2), y, 1.82 - 0.6 * fposmod(WPH * 48.0 + i / 5.0, 1.0), POWDER)
	for i in 3:   # sealed bins in the queue by the pass box
		cz(pt, 9.2 + 0.32 * i, 9.95, 0.0, 0.75, 0.5, SS, 12)
		cz(pt, 9.2 + 0.32 * i, 9.95, 0.75, 0.83, 0.54, SS_D, 12)
		bx(pt, 9.17 + 0.32 * i, 9.23 + 0.32 * i, 10.07, 10.08, 0.3, 0.5, [ORANGE, PERM, HIVIS][i])


static func _sample_desk(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	bx(pt, 11.22, 11.72, 3.02, 3.26, 0.8, 0.88, SS)
	for x in [11.24, 11.67]:
		bx(pt, x, x + 0.04, 3.04, 3.24, 0.0, 0.8, SS_D)
	bx(pt, 11.27, 11.54, 3.06, 3.18, 0.88, 1.5, CWHITE)
	screen(pt, 11.29, 11.52, 3.182, 1.05, 1.42)
	for i in 3:
		vial(pt, 11.60, 3.08 + 0.06 * i, 0.88, AMB)


static func _goods_out(S: Array) -> void:
	if BSTAGE < 4:
		return
	var n: Array = {"work": [12, 12, 8, 4], "nocrew": [12, 12, 8, 4], "idle": [16, 16, 16, 16], "input": [4, 0, 0, 0], "power": [12, 12, 8, 4], "damaged": [12, 12, 8, 4]}.get(LSTATE, [0, 0, 0, 0])
	for i in 4:
		pallet_of(S, GOODS[i][0], GOODS[i][1], n[i])
	if LSTATE == "idle":
		for g in GOODS:
			BRIGHT.append([g[0] + 0.5, g[1] + 0.5, 1.4, 86.0])
		SIGNS.append(func(Sx: Array) -> void:   # a cyan frame round the full store and four full bars over it
			var c := Color8(80, 214, 255)
			var g := M.part(Sx, 3)
			for z in [3.85, 3.95, 4.05]:
				for e in [[16.45, 10.65, 18.8, 10.65], [18.8, 10.65, 18.8, 13.15], [18.8, 13.15, 16.45, 13.15], [16.45, 13.15, 16.45, 10.65]]:
					ln(g, Vector3(e[0], e[1], z), Vector3(e[2], e[3], z), c)
			# four full bars in a cased board on a post at the corner of the store
			var px := 18.95
			var py := 12.0
			rod(g, Vector3(px, py, 0.0), Vector3(px, py, 3.4), 0.12, STEEL_D)
			cz(g, px, py, 0.0, 0.1, 0.4, STEEL_D, 10)
			var bar := func(h: float, z0: float, z1: float, n: float, col: Color) -> void:
				pg(g, [Vector3(px - h + n, py + h + n, z0), Vector3(px + h + n, py - h + n, z0), Vector3(px + h + n, py - h + n, z1), Vector3(px - h + n, py + h + n, z1)], col, Vector3.ZERO)
			bar.call(0.4, 3.3, 5.9, 0.03, Color8(110, 116, 118))
			bar.call(0.35, 3.42, 5.78, 0.035, Color8(14, 16, 18))
			for k in 4:
				bar.call(0.28, 3.56 + 0.56 * k, 3.96 + 0.56 * k, 0.04, c))
	# cold cabinet with glass doors: vials that must stay cool, a white cross on the green head
	var pt := M.part(S, 1)
	bx(pt, 16.5, 18.7, 13.42, 13.62, 0.0, 2.3, CWHITE)
	bx(pt, 16.5, 18.7, 13.62, 13.76, 0.0, 0.3, SS_D)
	bx(pt, 16.48, 18.72, 13.4, 13.78, 2.3, 2.75, GREENX)
	for x in [16.9, 18.3]:
		cross(pt, Vector3(x, 13.784, 2.52), "y", 0.2, Color8(248, 250, 246))
	var lit := Color8(150, 220, 244) if LSTATE != "power" else Color8(40, 58, 68)
	pg(pt, [Vector3(16.55, 13.624, 0.35), Vector3(18.65, 13.624, 0.35), Vector3(18.65, 13.624, 2.2), Vector3(16.55, 13.624, 2.2)], lit, Vector3(0, 1, 0))
	for k in 3:
		var z := 0.42 + 0.6 * k
		ln(pt, Vector3(16.55, 13.63, z), Vector3(18.65, 13.63, z), SS_D, Vector3(0, 1, 0))
		if LSTATE == "input":
			continue
		for i in 24:
			var x := 16.6 + 0.085 * i
			for d in [0.0, 0.03]:
				ln(pt, Vector3(x + d, 13.635, z + 0.08), Vector3(x + d, 13.635, z + 0.28), [AMB, AQUA, AMB][k], Vector3(0, 1, 0))
			dot(pt, x, 13.637, z + 0.4, PILL_R)
	for x in [16.5, 17.2, 17.93, 18.66]:
		bx(pt, x, x + 0.04, 13.62, 13.76, 0.3, 2.3, SS)
	# pallet truck beside the stacks
	bx(pt, 18.92, 19.12, 12.75, 13.45, 0.15, 0.26, HIVIS)
	bx(pt, 19.22, 19.42, 12.75, 13.45, 0.15, 0.26, HIVIS)
	bx(pt, 18.92, 19.42, 12.6, 12.78, 0.1, 0.9, HIVIS)
	rod(pt, Vector3(19.17, 12.68, 0.9), Vector3(19.17, 12.4, 1.9), 0.08, HAZ_K)


static func _qc(S: Array) -> void:
	if BSTAGE < 3:
		return
	var b := M.part(S, 1)
	var x0 := QCB.x
	var y0 := QCB.y
	cab(b, x0, x0 + 2.05, y0, y0 + 0.55, 0.0, 0.86, CWHITE, 6)
	bx(b, x0 - 0.03, x0 + 2.08, y0 - 0.03, y0 + 0.58, 0.86, 0.94, Color8(58, 70, 80))
	# microscope: base, arm, stage with a lit slide, twin eyepieces
	var mx := x0 + 0.45
	bx(b, mx - 0.12, mx + 0.12, y0 + 0.28, y0 + 0.54, 0.94, 1.04, Color8(236, 238, 232))
	bx(b, mx - 0.04, mx + 0.04, y0 + 0.28, y0 + 0.36, 1.04, 1.7, Color8(236, 238, 232))
	bx(b, mx - 0.09, mx + 0.09, y0 + 0.36, y0 + 0.54, 1.18, 1.24, STEEL_D)
	bx(b, mx - 0.03, mx + 0.03, y0 + 0.42, y0 + 0.48, 1.24, 1.27, lc(Color8(150, 255, 190)))
	cz(b, mx, y0 + 0.44, 1.34, 1.62, 0.13, HAZ_K, 8)
	bx(b, mx - 0.07, mx + 0.07, y0 + 0.3, y0 + 0.5, 1.6, 1.76, Color8(236, 238, 232))
	for d in [-0.04, 0.04]:
		rod(b, Vector3(mx + d, y0 + 0.46, 1.74), Vector3(mx + d, y0 + 0.54, 1.95), 0.07, HAZ_K)
	# analyser with a sample carousel and a chart screen
	var ax := x0 + 1.28
	bx(b, ax - 0.27, ax + 0.27, y0 + 0.16, y0 + 0.5, 0.94, 1.55, CWHITE)
	bx(b, ax - 0.27, ax + 0.27, y0 + 0.5, y0 + 0.51, 1.35, 1.5, GREENX)
	cz(b, ax - 0.1, y0 + 0.33, 1.55, 1.62, 0.42, STEEL_D, 14)
	for i in 8:
		var t := TAU * (mq() * 3.0 + i / 8.0)
		cz(b, ax - 0.1 + cos(t) * 0.075, y0 + 0.33 + sin(t) * 0.075, 1.62, 1.85, 0.07, [PILL_R, AMB, AQUA][i % 3], 5)
	bx(b, ax + 0.36, ax + 0.72, y0 + 0.12, y0 + 0.17, 1.05, 1.95, Color8(30, 36, 42))
	var g := lc(SCREEN)
	for i in 7:   # chromatogram peaks
		var hgt: float = [0.1, 0.5, 0.15, 0.7, 0.2, 0.35, 0.1][(i + int(mq() * 18.0)) % 7]
		ln(b, Vector3(ax + 0.39 + 0.045 * i, y0 + 0.172, 1.15), Vector3(ax + 0.39 + 0.045 * i, y0 + 0.172, 1.15 + hgt), g, Vector3(0, 1, 0))
	# sample racks, and behind the bench the incubator with a glass door and the fume hood
	vial_tray(b, x0 + 0.68, x0 + 0.96, y0 + 0.12, y0 + 0.42, 0.94, AQUA, 4, 3, LSTATE != "input")
	cab(b, 14.0, 14.9, 10.6, 10.95, 0.0, 2.2, CWHITE, 2)
	for i in 2:
		pg(b, [Vector3(14.06 + 0.45 * i, 10.955, 0.5), Vector3(14.4 + 0.45 * i, 10.955, 0.5), Vector3(14.4 + 0.45 * i, 10.955, 2.0), Vector3(14.06 + 0.45 * i, 10.955, 2.0)], lc(Color8(255, 196, 110)) if LSTATE == "power" else Color8(250, 200, 120), Vector3(0, 1, 0))
		for k in 3:
			ln(b, Vector3(14.06 + 0.45 * i, 10.96, 0.8 + 0.4 * k), Vector3(14.4 + 0.45 * i, 10.96, 0.8 + 0.4 * k), STEEL_D, Vector3(0, 1, 0))
			for j in 5:
				dot(b, 14.09 + 0.45 * i + 0.065 * j, 10.962, 0.93 + 0.4 * k, PILL_R)
	cab(b, 15.15, 16.15, 10.6, 11.05, 0.0, 0.95, CWHITE, 3)
	bx(b, 15.15, 16.15, 10.6, 10.68, 0.95, 2.3, CWHITE)
	for x in [15.15, 16.1]:
		bx(b, x, x + 0.05, 10.68, 11.05, 0.95, 2.3, CWHITE)
	bx(b, 15.15, 16.15, 10.6, 11.05, 2.3, 2.75, SS)
	cz(b, 15.65, 10.8, 2.75, 3.5, 0.3, SS, 10)
	for i in 4:
		cz(b, 15.32 + 0.2 * i, 10.85, 0.95, 1.2 + 0.1 * (i % 2), 0.2, [AMB, AQUA, Color8(120, 200, 130), PILL_R][i], 8, 0.08)
	pane(b, Vector2(15.2, 11.05), Vector2(16.1, 11.05), 1.5, 2.3, GL)
	cz(b, 15.95, 13.2, 0.0, 0.55, 0.09, STEEL_D, 6)   # stool
	cz(b, 15.95, 13.2, 0.0, 0.06, 0.42, STEEL_D, 10)
	cz(b, 15.95, 13.2, 0.55, 0.65, 0.4, PUMPB, 12)


## Water stills, storage tank, compressor, cleaning skid, packaging store in the south-west corner.
static func _utilities(S: Array) -> void:
	plinth(S, 3.9, 6.8, 8.95, 10.3, 0.2)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for i in 3:
		var x := 4.25 + 0.55 * i
		var h := 4.6 - 0.7 * i
		cz(pt, x, 9.6, 0.2, h, 0.75, SS, 14)
		for j in 4:
			ringz(pt, x, 9.6, 0.8 + (h - 1.2) * j / 3.0, 0.83, SS_D)
		cz(pt, x, 9.6, h, h + 0.35, 0.75, SS_D, 14, 0.2)
		gauge(pt, x, 9.8, h - 0.6, 0.18)
		valve(pt, x, 9.86, 0.7, RED)
	tank(S, 6.3, 9.6, 1.6, 2.8, SS, 0.75, PERM)
	for p in [Vector2(0.9, 8.6), Vector2(2.6, 8.75)]:
		stand(S, p.x, p.y, 4.05)
	pipe(S, [Vector3(-0.6, 8.55, 4.2), Vector3(4.25, 8.9, 4.2), Vector3(4.25, 9.6, 4.9)], PERM, 0.16, true)
	pipe(S, [Vector3(4.25, 9.6, 4.9), Vector3(4.8, 9.6, 4.2), Vector3(5.35, 9.6, 3.4), Vector3(6.3, 9.6, 3.4)], SS_D, 0.12, true)
	pipe(S, [Vector3(6.3, 10.05, 0.5), Vector3(6.3, 11.75, 0.5), Vector3(7.5, 11.75, 0.5)], PERM, 0.13, true)
	# cleaning skid: two dosing tanks, pump, panel
	plinth(S, 4.0, 6.1, 10.75, 11.75, 0.15)
	for i in 2:
		cz(pt, 4.4 + 0.65 * i, 11.2, 0.15, 1.7, 0.95, [CWHITE, Color8(110, 170, 210)][i], 16)
		cz(pt, 4.4 + 0.65 * i, 11.2, 1.7, 1.9, 0.95, SS_D, 16, 0.4)
	pump(S, 5.65, 11.4, PUMPB, 0.6)
	# oil-free compressor and switchgear
	plinth(S, 3.9, 6.75, 12.3, 13.7, 0.15, PLINTH)
	cyh(pt, Vector3(4.1, 12.7, 0.95), Vector3(5.7, 12.7, 0.95), 0.75, Color8(196, 120, 40), 14)
	pump(S, 6.05, 13.3, Color8(196, 120, 40), 0.85)
	mcc(S, 4.0, 5.2, 13.8, 1.8)
	# packaging store: shrink-wrapped glass vials, reels, flat cartons
	for i in 3:
		var x := 0.5 + 1.1 * i
		bx(pt, x, x + 0.95, 12.6, 13.5, 0.0, 0.16, PALLET)
		for k in 3:
			if i == 1:
				for j in 2:
					cz(pt, x + 0.24 + 0.46 * j, 13.05, 0.16 + 0.5 * k, 0.62 + 0.5 * k, 0.8, [Color8(150, 206, 232), FOIL][j], 14)
			else:
				bx(pt, x + 0.04, x + 0.91, 12.64, 13.46, 0.16 + 0.5 * k, 0.62 + 0.5 * k, Color8(170, 212, 226) if i == 0 else CARTON)
				for j in 6:
					if i == 0:
						ln(pt, Vector3(x + 0.1 + 0.14 * j, 13.462, 0.2 + 0.5 * k), Vector3(x + 0.1 + 0.14 * j, 13.462, 0.58 + 0.5 * k), Color8(232, 246, 250), Vector3(0, 1, 0))
		if i == 2:
			cross(pt, Vector3(x + 0.47, 13.464, 0.9), "y", 0.45)
			cross(pt, Vector3(x + 0.912, 13.05, 0.9), "x", 0.45)
	shower(S, 8.6, 5.0)
	tray_run(S, 9.9, 19.5, 0.25, [11.3, 14.6, 18.0])


static func _state(S: Array) -> void:
	if LSTATE == "nocrew":
		empty_posts(S, POSTS)
	if LSTATE == "damaged":
		scorch(S, 13.4, 4.0, 4.0)
		scorch(S, 16.6, 9.9, 3.0)
		puddle(S, 13.3, 3.9, 1.3, 0.7, Color(0.6, 0.45, 0.15, 0.75))
		spray(S, 13.8, 2.9, 1.5, AMB, 0.8, 0.9)
		smoke(S, 16.9, 9.0, 2.6)
		smoke(S, 13.8, 2.0, 5.0)
		flames(S, 17.1, 9.3, 1.2)
		flames(S, 13.6, 3.2, 0.2, 0.8)
		for i in 16:   # vials thrown off the table
			puddle(S, 13.0 + 0.4 * cos(i * 2.1) * (1.0 + i * 0.08), 12.75 + 0.2 * sin(i * 2.1) * (1.0 + i * 0.06), 0.05, 0.04, Color(0.95, 0.72, 0.3, 0.9))


static func _labels_life() -> void:
	if BSTAGE < 4:
		return
	mark(1, 6.0, -0.2, 4.8, "GOODS IN: FEEDSTOCK STORE AND LIFT")
	mark(2, 7.9, 0.9, 5.6, "FEEDSTOCK RACKING")
	mark(3, 10.0, 1.4, 4.7, "WEIGHING BOOTH - FILTERED DOWNFLOW")
	mark(4, 12.9, 1.6, 6.9, "FERMENTERS - AGITATORS, SIGHT PORTS")
	mark(5, 15.5, 1.9, 5.8, "CHROMATOGRAPHY COLUMNS - PURIFICATION")
	mark(6, 18.6, 1.3, 6.0, "FREEZE DRYER")
	mark(7, 10.15, 8.35, 7.4, "FLUID-BED GRANULATOR / DRYER")
	mark(8, 12.95, 8.5, 6.6, "ROTARY TABLET PRESS")
	mark(9, 16.0, 8.4, 4.0, "BLISTER LINE")
	mark(10, 18.6, 8.5, 3.6, "CARTONER AND PACKING POST")
	mark(11, 7.9, 11.6, 3.7, "VIAL LINE - WASHER AND HOT-AIR TUNNEL")
	mark(12, 10.7, 11.7, 4.6, "VIAL FILLING UNDER GLASS")
	mark(13, 15.1, 12.6, 2.5, "QUALITY CONTROL LAB")
	mark(14, 17.6, 11.2, 4.2, "FINISHED PALLETS - THE STOCK")
	mark(15, 17.6, 13.5, 3.3, "COLD CABINET FOR VIALS")
	mark(16, 7.3, 7.3, 3.4, "AIR LOCK")
	mark(17, 7.7, 9.6, 2.6, "GOWNING ROOM")
	mark(18, 9.35, 7.3, 2.5, "PASS BOX FOR WEIGHED BINS")
	mark(19, 4.8, 9.6, 5.6, "PURIFIED WATER STILLS + TANK (FED BY THE WATER PLANT)")
	mark(20, 4.9, 12.7, 2.4, "CLEANING SKID, AIR COMPRESSOR, SWITCHGEAR")
