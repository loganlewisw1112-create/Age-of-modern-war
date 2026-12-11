extends "res://tools/art/g13_floor_lab.gd"
## G13 UNDERSTRIKE - LAB FLOOR WITH ITS CONTAINMENT SUITE AND EXPOSURE TEST CELL LAID OPEN (roof off, joined through
## the 1-tile rock rim and the door passages), the way g13_floor_hospital_rooms.gd shows the hospital's store.
## Layout v1.1: docs/g13/lab/layout_lab_v1_1.json. The live lab floor (its hall and all its loops) plus:
##   CONTAINMENT SUITE (behind the north wall, x 8-19, y -8..-1): outer change, personal shower, inner (suit) change,
##   chemical shower, the hot lab (suit lab: class III glovebox lines, analysers, culture racks, breathing-air hose
##   drops), the double-door autoclave through the rim, the effluent decon plant and the double-HEPA exhaust plant.
##   Exit is only chemical shower -> inner change -> personal shower -> outer change (CDC BSL-4 order).
##   EXPOSURE TEST CELL (behind the west wall, x -6..-1, y 6-13): sealed chamber, turntable with an armour panel and
##   suit fabric, robot arm spraying the nanite test aerosol, extraction; control room with a viewing window.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=lab_rooms --frames=0-31 --out=<abs dir>
##
## LOOP (locked to the lab floor's own)
##   rotation IN   office .00 -> outer change .14 (scrubs) -> inner change .18-.28 (suit on) -> chemical-shower airlock
##                 .30-.34 -> hot lab glovebox G2 .42 (takes over)
##   rotation OUT  G2 .50 -> chemical shower .56-.64 (spray) -> inner change .66-.74 (suit off) -> personal shower
##                 .76-.82 -> outer change .84 -> hall .90 -> office 1.0
##   hot lab       gloveboxes worked all loop; a suited tech takes a rack to the autoclave .10-.20 (it cycles .00-.48,
##                 opens to the hall .52); breathing-air hoses sway
##   test cell     turntable turns all loop; aerosol spray .30-.60 (purple), extraction clears it .60-.80
##   plant         HEPA fans turn; effluent tank cycle lamp (heat .00-.50, cool .50-1.0)
const L0 = preload("res://tools/art/g13_floor_lab.gd")
const NROOM := [8.0, 21.0, -10.0, -1.0]   # drawn cut: the rooms end at x 19 / y 13; the extra 2 tiles keep the raised
const WROOM := [-8.0, -1.0, 6.0, 15.0]   # rock rim (drawn at wall-top height) from hiding the rooms' near side
const ROCKF := Color8(58, 54, 50)
const G2 := Vector2(12.0, -8.25)
const HOLD := Vector2(13.3, -6.2)   # the incoming tech waits here (.38-.46) while the last shift walks out past      # glovebox station the rotation hands over
const HOSE := Color8(220, 190, 50)
const ARM := Vector2(-2.7, 9.4)      # test cell robot arm (between the turntable and the sample hatch)
const HATCH_C := Vector2(-2.4, 10.95)


static func spec() -> Dictionary:
	var s: Dictionary = L0.spec()
	s.tubes = [
		{"kind": "shaft", "axis": "n", "rect": NROOM, "gate": [8, 10], "deep": false, "build": _north_build},
		{"kind": "shaft", "axis": "w", "rect": WROOM, "gate": [7, 10], "deep": false, "build": _west_build},
	]
	s.name = "LAB FLOOR - CONTAINMENT SUITE AND EXPOSURE TEST CELL"
	s.file = "floor_lab_rooms"
	s["sub"] = "THE LIVE LAB FLOOR WITH THE ROOMS BEHIND ITS NORTH AND WEST DOORS LAID OPEN - SUIT LAB EXIT ONLY THROUGH THE CHEMICAL SHOWER - 4 M TILE"
	s.hall = _rhall
	s.closeups = [
		{"at": [12.0, -7.5, 1.2], "size": [430, 260], "frame": 11, "title": "HOT LAB - SUITED STAFF ON BREATHING AIR AT THE CLASS III GLOVEBOX LINES"},
		{"at": [11.0, -4.0, 1.2], "size": [430, 260], "frame": 19, "title": "EXIT - CHEMICAL SHOWER SPRAYS THE SUIT - THEN SUIT OFF - SHOWER - OUT"},
		{"at": [17.5, -6.5, 1.6], "size": [430, 260], "frame": 8, "title": "EFFLUENT DECON TANKS AND THE DOUBLE-HEPA EXHAUST PLANT"},
		{"at": [-5.5, 9.0, 1.4], "size": [430, 260], "frame": 14, "title": "EXPOSURE TEST CELL - TURNTABLE, ROBOT ARM, NANITE TEST AEROSOL"},
	]
	s.strip = [
		{"frame": 3, "text": "A SCIENTIST LEAVES THE OFFICE FOR THE SUIT LAB", "at": [16.0, 9.0, 1.0]},
		{"frame": 7, "text": "INNER CHANGE - THE POSITIVE-PRESSURE SUIT GOES ON", "at": [11.25, -4.0, 1.2]},
		{"frame": 13, "text": "INTO THE HOT LAB - HOSE CONNECTED - TAKES OVER GLOVEBOX 2", "at": [12.0, -7.5, 1.2]},
		{"frame": 6, "text": "A TECH TAKES A WASTE RACK TO THE DOUBLE-DOOR AUTOCLAVE", "at": [13.75, -4.5, 1.0]},
		{"frame": 19, "text": "OUT ONLY THROUGH THE CHEMICAL SHOWER - THE SUIT IS SPRAYED DOWN", "at": [12.5, -4.0, 1.2]},
		{"frame": 25, "text": "SUIT OFF - PERSONAL SHOWER - OUTER CHANGE - BACK TO THE HALL", "at": [9.5, -4.0, 1.0]},
		{"frame": 14, "text": "TEST CELL - ARMOUR AND SUIT FABRIC TURN IN THE TEST AEROSOL", "at": [-5.5, 8.5, 1.2]},
		{"frame": 23, "text": "EXTRACTION CLEARS THE CELL - OPERATORS WATCH FROM THE CONTROL ROOM", "at": [-4.0, 12.0, 1.0]},
	]
	s.strip_at = [10.0, -4.0, 1.0]
	return s


static func _rhall(S: Array) -> void:
	L0._hall_build(S)
	rotation_hall(S)


# ================================================================== the rotation (hall part; the room part is drawn in the shaft layer)
static func rot_in() -> Array:
	# office door -> aisle between dispatch and office -> west of the dispatch rack -> along the AMR lane's north side
	# -> the north door (x 8.25, west of the clean-room airlock) -> outer change ... -> round the west end of the
	# glovebox line 2 -> waits east of G2 (.46-.50) while the last shift leaves, takes over (.50-.52)
	return [[0.0, 0.12, [Vector2(17.1, 11.4), Vector2(17.1, 11.0), Vector2(14.5, 11.0), Vector2(14.5, 8.35), Vector2(8.25, 8.35),
			Vector2(8.25, 5.4), Vector2(8.9, 5.4), Vector2(8.9, -2.8), Vector2(8.75, -3.6), Vector2(8.75, -4.0)]],
		[0.14, 0.18, [Vector2(8.75, -4.0), Vector2(9.5, -4.0), Vector2(11.2, -4.0)]],
		[0.28, 0.34, [Vector2(11.2, -4.0), Vector2(12.5, -4.2), Vector2(12.5, -5.4)]],
		[0.34, 0.38, [Vector2(12.5, -5.4), Vector2(12.8, -6.2), HOLD]],
		[0.46, 0.52, [HOLD, Vector2(12.5, -6.3), Vector2(8.4, -6.3), Vector2(8.4, -8.25), G2]]]


static func rot_out() -> Array:
	return [[0.40, 0.46, [G2, Vector2(8.4, -8.25), Vector2(8.4, -6.3), Vector2(12.5, -6.3), Vector2(12.5, -4.0)]],
		[0.64, 0.66, [Vector2(12.5, -4.0), Vector2(11.2, -4.0)]],
		[0.74, 0.76, [Vector2(11.2, -4.0), Vector2(10.0, -4.0)]],
		[0.82, 0.84, [Vector2(10.0, -4.0), Vector2(8.75, -4.0)]],
		[0.86, 1.0, [Vector2(8.75, -4.0), Vector2(8.75, -3.6), Vector2(8.9, -2.8), Vector2(8.9, 5.4), Vector2(8.25, 5.4), Vector2(8.25, 8.35),
			Vector2(14.5, 8.35), Vector2(14.5, 11.0),
			Vector2(17.1, 11.0), Vector2(17.1, 11.4)]]]


static func kit_in(u: float) -> Dictionary:
	return SCI if u < 0.2 else SUIT


static func kit_out(u: float) -> Dictionary:
	return SUIT if u < 0.7 else SCI


## Where a legs() walker is now (for splitting the drawing between the hall layer and the room layer).
static func legs_pos(plan: Array) -> Vector2:
	var last: Vector2 = (plan[0][2] as Array)[0]
	for lg in plan:
		if PH < float(lg[0]):
			return last
		if PH < float(lg[1]):
			return along(lg[2], ss(float(lg[0]), float(lg[1]), PH)).p
		last = (lg[2] as Array)[(lg[2] as Array).size() - 1]
	return last


static func rotation_hall(S: Array) -> void:
	if not running():
		return
	if PH < 0.52 and legs_pos(rot_in()).y >= -0.2:
		legs(S, rot_in(), kit_in)
	if PH >= 0.4 and legs_pos(rot_out()).y >= -0.2:
		legs(S, rot_out(), kit_out)


static func rotation_room(S: Array) -> void:
	if not running():
		return
	if PH < 0.52 and legs_pos(rot_in()).y < -0.2:
		legs(S, rot_in(), kit_in)
	if PH >= 0.4 and legs_pos(rot_out()).y < -0.2:
		legs(S, rot_out(), kit_out)
	# the glovebox G2 operator (always there: the IN walker becomes them at .42, the OUT walker leaves from them .50)
	if PH < 0.4 or PH >= 0.52:   # G2 is left for .40-.52 while the shifts swap
		fig(S, SUIT, G2.x, G2.y, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


# ================================================================== containment suite (north)
static func _north_build(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	# corridors through the rim (y -3..-1): to the outer change (x 8-9.5) and from the autoclave's clean door (x 13-14.5)
	for c in [[8.0, 9.5], [13.0, 16.0]]:   # change corridor; autoclave clean corridor (also the breathing-air plant's door)
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
		wally(pt, c[1], -3.0, -1.0, [], 0.0)
	bx(pt, 19.0, 21.0, -10.0, -1.0, -0.02, 0.0, ROCKF)   # cut rock beside the suite
	# everything else sits 2 tiles further north (12 m behind the wall): drawn on a shifted pose
	var T0 = _T
	_T = M.sub(T0, w(Vector3(0.0, -2.0, 0.0)))
	REC_OFF = Vector2(0.0, -2.0)
	# floors: change rooms (clean), hot lab (sealed epoxy), plant (concrete)
	bx(pt, 8.0, 13.0, -3.0, -1.0, -0.02, 0.0, CLEANF)
	bx(pt, 8.0, 16.0, -8.0, -3.0, -0.02, 0.0, Color8(176, 186, 196))
	bx(pt, 16.0, 19.0, -8.0, -1.0, -0.02, 0.0, Color8(100, 104, 100))
	bx(pt, 13.0, 16.0, -3.0, -1.0, -0.02, 0.0, Color8(120, 126, 128))
	# partitions: change chain y -3 (glass above), between rooms x 9.5 / 10.5 / 12 / 13, hot lab east x 16, plant split y -5
	wallx(pt, -3.0, 8.0, 13.0, [[12.2, 12.8]], 2.6)
	wally(pt, 9.5, -3.0, -1.0, [[-2.3, -1.7]], 2.6)
	wally(pt, 10.5, -3.0, -1.0, [[-2.3, -1.7]], 2.6)
	wally(pt, 12.0, -3.0, -1.0, [[-2.3, -1.7]], 2.6)
	wally(pt, 13.0, -3.0, -1.0, [], 2.6)
	wally(pt, 16.0, -8.0, -1.0, [], 2.6)
	wallx(pt, -5.0, 16.0, 19.0, [], 0.0)
	wallx(pt, -3.0, 13.0, 16.0, [], 2.6)
	# outer change: lockers, bench, scrubs shelf
	for lk in 4:
		bx(pt, 8.1 + lk * 0.3, 8.36 + lk * 0.3, -2.95, -2.7, 0.0, 2.0, Color8(80, 96, 110))
	bx(pt, 8.1, 8.3, -2.4, -1.4, 0.0, 0.45, Color8(110, 140, 170))   # bench along the west wall
	bx(pt, 9.2, 9.45, -2.9, -2.3, 0.0, 1.6, Color8(200, 204, 206))
	# personal shower: two stalls, water when used (.76-.82)
	for sy in [-2.7, -1.5]:
		bx(pt, 9.55, 10.45, sy - 0.25, sy + 0.25, 0.0, 0.05, Color8(150, 190, 210))
		rod(pt, Vector3(10.0, sy, 0.0), Vector3(10.0, sy, 2.3), 0.03, STEEL_L)
	if running() and PH >= 0.76 and PH < 0.82:
		for k in 5:
			ln(pt, Vector3(9.9 + k * 0.05, -2.0, 2.2), Vector3(9.9 + k * 0.05, -2.0, 0.2), Color8(150, 200, 255))
	# inner change: suit racks (blue suits), hose test panel, bench
	for sk in 4:
		bx(pt, 10.7 + sk * 0.3, 10.9 + sk * 0.3, -2.9, -2.75, 0.4, 1.9, SUIT.suit)
		cz(pt, 10.8 + sk * 0.3, -2.82, 1.9, 2.2, 0.12, SUIT.helm, 8)
	cabinet(pt, 11.6, 11.95, -1.4, -1.1, 1.8, Color8(80, 88, 96))
	for hk in 2:
		ln(pt, Vector3(11.4 + hk * 0.3, -2.0, 3.0), Vector3(11.3 + hk * 0.3, -1.9, 1.2), HOSE)
	# chemical shower: stainless booth, spray when used (.56-.64), airtight doors with lamps
	bx(pt, 12.0, 12.08, -3.0, -1.0, 0.0, 2.6, STEEL_L)
	for e in [[12.0, -3.0, 13.0, -3.0], [13.0, -3.0, 13.0, -1.0], [12.0, -1.0, 13.0, -1.0]]:   # open-cut: only the booth rim
		ln(pt, Vector3(e[0], e[1], 2.6), Vector3(e[2], e[3], 2.6), STEEL_L)
	var spray = (PH >= 0.56 and PH < 0.64) if running() else (STATE == "emergency" and int(PH * 16.0) % 4 != 3)   # emergency: decon cycles back to back
	for jy in [-2.6, -2.0, -1.4]:
		for jz in [0.6, 1.3, 2.0]:
			ln(pt, Vector3(12.1, jy, jz), Vector3(12.35 if spray else 12.13, jy, jz - 0.12), Color8(120, 220, 160) if spray else STEEL_D)
	if spray:
		glow(pt, Vector3(12.5, -2.0, 1.2), 0.9, Color(0.5, 0.9, 0.6, 0.3))
	lamp(pt, 12.5, -3.05, 2.3, true, not spray)
	lamp(pt, 12.05, -1.7, 2.3, true, not spray)
	# double-door autoclave (x 13-14.5, y -3..0 through the rim): long chamber, hot-lab door, rack loaded .10-.20
	bx(pt, 13.25, 14.25, -2.9, -1.1, 0.0, 2.0, Color8(190, 196, 200))
	bx(pt, 13.4, 14.1, -2.95, -2.9, 0.3, 1.8, Color8(150, 156, 160))
	bx(pt, 13.4, 14.1, -1.1, -1.05, 0.3, 1.8, Color8(150, 156, 160))
	cz(pt, 13.75, -2.0, 2.0, 2.4, 0.25, STEEL_D, 10)
	lamp(pt, 14.3, -3.06, 2.2, true, PH >= 0.48 and PH < 0.56)
	# HOT LAB: two class III glovebox lines, analysers, culture racks, breathing-air hose rail, suited staff
	for row in [-7.1, -5.4]:
		bx(pt, 9.0, 15.0, row - 0.35, row + 0.35, 0.0, 0.9, STEEL_D)
		bx(pt, 9.0, 15.0, row - 0.35, row + 0.35, 0.9, 1.9, Color8(200, 206, 208))
		var gx = 9.3
		while gx < 14.9:
			pg(pt, [Vector3(gx, row + 0.351, 1.1), Vector3(gx + 0.5, row + 0.351, 1.1), Vector3(gx + 0.5, row + 0.351, 1.75), Vector3(gx, row + 0.351, 1.75)],
				Color(0.55, 0.75, 0.85, 0.45), Vector3(0, 1, 0))
			for gp in [gx + 0.15, gx + 0.35]:
				cz(pt, gp, row + 0.36, 1.15, 1.25, 0.07, Color8(30, 30, 30), 6)
			gx += 0.75
		bx(pt, 8.9, 9.0, row - 0.35, row + 0.35, 0.9, 1.9, Color8(120, 130, 140))   # pass-through port at the end
	for cr in 3:   # nanite culture racks (purple glow)
		bx(pt, 15.2, 15.8, -7.8 + cr * 1.6, -6.6 + cr * 1.6, 0.0, 2.1, Color8(60, 64, 70))
		for sh in 4:
			ln(pt, Vector3(15.19, -7.7 + cr * 1.6, 0.4 + sh * 0.45), Vector3(15.19, -6.7 + cr * 1.6, 0.4 + sh * 0.45),
				NANO if (sh + cr + int(PH * 8.0)) % 3 != 0 else NANO.darkened(0.5), Vector3(-1, 0, 0))
	for an in 3:
		cabinet(pt, 9.2 + an * 1.2, 9.9 + an * 1.2, -4.0, -3.6, 1.5, Color8(214, 216, 208))
	bx(pt, 8.6, 15.4, -6.3, -6.2, 3.2, 3.3, STEEL_L)   # hose rail
	for hd in [10.0, 11.5, 13.0, 14.5]:
		var sway = 0.08 * sin(TAU * (PH * 2.0) + hd)
		ln(pt, Vector3(hd, -6.25, 3.2), Vector3(hd + sway, -6.25 + 0.3, 1.4), HOSE)
	if running():
		fig(S, SUIT, 14.2, -8.25, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		fig(S, SUIT, 14.5, -6.8, 2, "act_0" if int(PH * 32.0 + 2.0) % 4 < 2 else "idle")
		# the tech with the waste rack to the autoclave .10-.20 and back .20-.28
		var tpath = [Vector2(10.5, -6.85), Vector2(13.0, -6.85), Vector2(13.75, -5.4)]
		var tq = tpath[0]
		if PH >= 0.1 and PH < 0.2:
			tq = along(tpath, ss(0.1, 0.2, PH)).p
		elif PH >= 0.2 and PH < 0.28:
			var tb = tpath.duplicate()
			tb.reverse()
			tq = along(tb, ss(0.2, 0.28, PH)).p
		fig(S, SUIT, tq.x, tq.y, 1 if PH < 0.2 else 5, "walk_%d" % (int(PH * 64.0) % 6) if PH >= 0.1 and PH < 0.28 else "idle")
		if PH < 0.2:
			bx(pt, tq.x + 0.15, tq.x + 0.45, tq.y + 1.85, tq.y + 2.15, 0.6, 1.2, Color8(200, 204, 206))
	rotation_room(S)
	# EFFLUENT DECON PLANT (y -5..-1): two heat-treatment tanks, heat exchanger, pumps, pipes; cycle lamp
	for tx in [16.8, 18.2]:
		cz(pt, tx, -3.0, 0.0, 3.0, 2.0, Color8(196, 200, 204), 16)
		cz(pt, tx, -3.0, 3.0, 3.3, 1.6, Color8(176, 180, 184), 16)
		lamp(pt, tx + 0.5, -2.45, 1.6, true, PH >= 0.5 if running() else STATE == "shutdown")
	bx(pt, 16.2, 18.8, -1.5, -1.2, 0.0, 0.8, Color8(60, 120, 200))
	rod(pt, Vector3(16.0, -3.0, 2.0), Vector3(16.8, -3.0, 2.0), 0.08, STEEL_L)
	# DOUBLE-HEPA EXHAUST PLANT (y -8..-5): two filter banks, two fans (duty + standby), ducts up
	for bnk in [[16.3, 17.3], [17.7, 18.7]]:
		bx(pt, bnk[0], bnk[1], -7.8, -6.4, 0.0, 2.4, Color8(200, 204, 206))
		for fl in 4:
			ln(pt, Vector3(bnk[0] + 0.1 + fl * 0.22, -6.399, 0.3), Vector3(bnk[0] + 0.1 + fl * 0.22, -6.399, 2.2), STEEL_D, Vector3(0, 1, 0))
	for fn in [16.8, 18.2]:
		cz(pt, fn, -5.7, 0.0, 1.6, 0.6 * 4.0 / 4.0, Color8(90, 96, 100), 14)
		var a = TAU * PH * 6.0 if (fn < 17.0 or STATE == "emergency") else 0.4   # emergency: standby fan cuts in too
		for bl in 3:
			var aa = a + TAU * bl / 3.0
			ln(pt, Vector3(fn, -5.7, 1.61), Vector3(fn + 0.12 * cos(aa), -5.7 + 0.12 * sin(aa), 1.61), Color8(30, 30, 30))
		cz(pt, fn, -5.7, 1.6, 7.0, 0.3, Color8(150, 156, 160), 10)
	cabinet(pt, 16.2, 16.6, -5.0, -4.7, 1.8, Color8(80, 88, 96))
	_plant_details(pt)
	_hot_lab_details(S, pt)
	_room_states(S, pt)
	mark(21, 12.0, -8.6, 3.6, "HOT LAB (SUIT LAB) - CLASS III GLOVEBOX LINES - BREATHING AIR")
	mark(22, 9.0, -4.5, 3.0, "OUTER CHANGE")
	mark(23, 10.0, -4.0, 3.3, "PERSONAL SHOWER")
	mark(24, 11.25, -4.5, 3.0, "INNER CHANGE - SUITS")
	mark(25, 12.5, -4.0, 3.4, "CHEMICAL SHOWER")
	mark(26, 17.5, -5.0, 3.8, "EFFLUENT DECON PLANT")
	mark(27, 17.5, -9.0, 3.2, "DOUBLE-HEPA EXHAUST - BAG-IN/BAG-OUT HOUSINGS")
	mark(28, 15.25, -4.0, 3.6, "BREATHING-AIR PLANT - COMPRESSORS - PURIFIERS - BACKUP CYLINDERS")
	mark(29, 14.8, -5.8, 3.0, "IMAGING BAY - ELECTRON MICROSCOPE")
	_T = T0
	REC_OFF = Vector2.ZERO


# ================================================================== exposure test cell (west)
static func _west_build(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, -8.0, -1.0, 13.0, 15.0, -0.02, 0.0, ROCKF)   # cut rock beside the cell
	bx(pt, -3.0, -1.0, 7.4, 9.6, -0.02, 0.0, Color8(150, 156, 160))   # corridor through the rim to the cell airlock
	wallx(pt, 7.4, -3.0, -1.0, [], 0.0)
	var PH_REAL = PH
	if not running():   # no test runs: the cell stands as after its decon (panel on the stopped turntable)
		PH = 0.95
	var T0 = _T
	_T = M.sub(T0, w(Vector3(-2.0, 0.0, 0.0)))   # cell and control room 12 m behind the wall
	REC_OFF = Vector2(-2.0, 0.0)
	bx(pt, -6.0, -1.0, 6.0, 11.0, -0.02, 0.0, Color8(96, 100, 106))
	bx(pt, -6.0, -1.0, 11.0, 13.0, -0.02, 0.0, Color8(110, 104, 92))
	# the sealed cell: thick walls (cut low here), viewing window wall to the control room (y 11), airlock to the hall
	wallx(pt, 11.0, -6.0, -1.0, [], 2.4, Color8(150, 154, 150))
	wally(pt, -1.0, 6.0, 11.0, [[7.4, 9.6]], 0.0, Color8(150, 154, 150))
	bx(pt, -1.4, -1.0, 7.4, 9.6, 0.0, 2.6, Color8(110, 116, 120))   # airlock door (shut)
	var test_on = PH >= 0.28 and PH < 0.92
	lamp(pt, -1.0, 7.3, 2.7, true, not test_on)   # door interlock: red through test, extraction and fogging
	# turntable with an armour panel and a suit-fabric frame
	cz(pt, -3.5, 8.5, 0.0, 0.25, 2.0, STEEL_D, 18)
	var a = TAU * PH
	var Tt = M.sub(_T, w(Vector3(-3.5, 8.5, 0.25)), a)
	var tp = M.part(S, 1)
	var on_tt = PH < 0.10 or PH >= 0.28
	var stain = 1.0 if PH < 0.10 else ss(0.3, 0.6, PH)
	var panel_c = Color8(92, 104, 70).lerp(Color8(96, 70, 120), stain)
	if on_tt:
		L.bx(tp, Tt, -0.9, 0.9, -0.1, 0.1, 0.0, 1.8, L.rp(panel_c))
	L.bx(tp, Tt, -0.6, 0.6, 0.6, 0.7, 0.2, 1.6, L.rp(SUIT.suit.lerp(NANO, 0.5 * stain)))
	L.bx(tp, Tt, -0.65, 0.65, 0.58, 0.72, 1.6, 1.7, L.rp(STEEL_L))
	# robot arm with the aerosol nozzle; the test aerosol and extraction
	var spr = PH >= 0.3 and PH < 0.6
	# the arm swaps the test panel through the sample hatch (.04-.28): turntable -> hatch (old out, new in) -> turntable
	var y_tt = atan2(8.5 - ARM.y, -3.5 - ARM.x)
	var y_h = atan2(HATCH_C.y - ARM.y, HATCH_C.x - ARM.x)
	var yaw = y_tt
	if PH >= 0.10 and PH < 0.16:
		yaw = lerp_angle(y_tt, y_h, ss(0.10, 0.16, PH))
	elif PH >= 0.16 and PH < 0.24:
		yaw = y_h
	elif PH >= 0.24 and PH < 0.28:
		yaw = lerp_angle(y_h, y_tt, ss(0.24, 0.28, PH))
	var reach = 2.45 if (PH >= 0.04 and PH < 0.28) else 2.2
	var bend = -0.3 if (PH >= 0.04 and PH < 0.28) else (0.3 * sin(TAU * PH * 2.0) if spr else -0.1)
	var tip = robot2(pt, ARM.x, ARM.y, yaw, reach, bend, NANO if spr else STEEL_L)
	var carry = (PH >= 0.10 and PH < 0.18) or (PH >= 0.20 and PH < 0.28)
	if carry:
		var pc = Color8(96, 70, 120) if PH < 0.18 else Color8(92, 104, 70)
		bx(pt, tip.x - 0.2, tip.x + 0.2, tip.y - 0.04, tip.y + 0.04, tip.z - 0.9, tip.z, pc)
	# sample hatch in the window wall (double door, the control-room side loads the fresh panel)
	bx(pt, HATCH_C.x - 0.35, HATCH_C.x + 0.35, 10.75, 11.25, 0.6, 1.4, Color8(214, 216, 208))
	lamp(pt, HATCH_C.x + 0.3, 10.74, 1.5, true, not (PH >= 0.16 and PH < 0.24))
	# sensor mast (particle counters, blinking while there is aerosol) and a camera on the wall
	rod(pt, Vector3(-4.7, 7.0, 0.0), Vector3(-4.7, 7.0, 2.2), 0.04, STEEL_L)
	for sz in [0.8, 1.4, 2.0]:
		bx(pt, -4.8, -4.6, 6.92, 7.08, sz - 0.1, sz + 0.1, Color8(230, 232, 228))
		if spr or (PH >= 0.6 and PH < 0.8):
			if int(PH * 64.0 + sz * 10.0) % 3 == 0:
				glow(pt, Vector3(-4.7, 7.09, sz), 0.2, Color(0.7, 0.4, 1.0, 0.6))
	bx(pt, -5.95, -5.85, 9.4, 9.6, 2.4, 2.6, Color8(40, 44, 48))
	rod(pt, Vector3(-5.9, 9.5, 2.5), Vector3(-5.6, 9.2, 2.4), 0.03, Color8(40, 44, 48))
	# decontamination after each test: hydrogen-peroxide vapour fogging .80-.92, the beacon amber
	var fog = ss(0.80, 0.84, PH) - ss(0.88, 0.92, PH)
	cz(pt, -1.6, 6.4, 2.6, 2.75, 0.1, Color8(240, 170, 40) if PH >= 0.8 and PH < 0.92 else Color8(70, 70, 70), 8)
	bx(pt, -1.9, -1.4, 6.2, 6.5, 0.0, 0.7, Color8(230, 232, 228))   # VHP generator
	if fog > 0.02:
		for k in 12:
			var fx = -5.5 + 4.2 * fposmod(k * 0.37 + PH * 0.6, 1.0)
			var fy = 6.4 + 4.2 * fposmod(k * 0.61 + PH * 0.4, 1.0)
			glow(pt, Vector3(fx, fy, 0.5 + 0.15 * (k % 6)), 0.6, Color(0.95, 0.97, 1.0, 0.3 * fog))
	var dens = ss(0.3, 0.4, PH) - ss(0.6, 0.8, PH)
	if dens > 0.02:
		for k in 14:
			var px = -3.5 + 1.3 * sin(TAU * (PH * 1.7 + k / 14.0))
			var py = 8.5 + 1.3 * cos(TAU * (PH * 1.3 + k / 7.0))
			glow(pt, Vector3(px, py, 0.6 + 0.12 * (k % 8)), 0.45, Color(0.6, 0.35, 0.9, 0.3 * dens))
	bx(pt, -5.9, -5.5, 6.3, 7.3, 1.0, 3.4, Color8(90, 96, 100))   # extraction duct
	for fz in [1.4, 2.0, 2.6]:
		ln(pt, Vector3(-5.49, 6.4, fz), Vector3(-5.49, 7.2, fz), STEEL_D if dens < 0.5 else NANO, Vector3(1, 0, 0))
	# control room: consoles at the window, two operators
	for cx in [-5.0, -3.5, -2.0]:
		bx(pt, cx - 0.5, cx + 0.5, 11.3, 11.7, 0.0, 0.8, Color8(60, 66, 72))
		pg(pt, [Vector3(cx - 0.4, 11.3, 0.82), Vector3(cx + 0.4, 11.3, 0.82), Vector3(cx + 0.4, 11.3, 1.2), Vector3(cx - 0.4, 11.3, 1.2)], SCREEN, Vector3(0, -1, 0))
		# live trace: aerosol concentration (purple) and panel coating response (green)
		for sg in 6:
			var u0 = sg / 6.0
			var u1 = (sg + 1) / 6.0
			var z0 = 0.86 + 0.28 * dens * (0.5 + 0.5 * sin(u0 * 6.0 + cx))
			var z1 = 0.86 + 0.28 * dens * (0.5 + 0.5 * sin(u1 * 6.0 + cx))
			ln(pt, Vector3(cx - 0.38 + 0.76 * u0, 11.299, z0), Vector3(cx - 0.38 + 0.76 * u1, 11.299, z1), Color8(190, 140, 255), Vector3(0, -1, 0))
	PH = PH_REAL
	fig(S, SCI, -6.2, 12.1, 0, "act_0" if spr or (STATE == "emergency" and int(PH * 32.0) % 4 < 2) else "idle")
	if STATE != "shutdown":
		fig(S, SCI, HATCH_C.x, 11.9, 0, "act_0" if (running() and PH >= 0.18 and PH < 0.24) or STATE == "emergency" else "idle")   # loads the fresh panel
		fig(S, SCI, -4.6, 12.1, 0, "act_0" if STATE == "emergency" and int(PH * 32.0 + 2.0) % 4 < 2 else "idle")
	if STATE == "emergency":   # cell sealed: red beacon, interlock red, extraction on full
		strobe(pt, -3.5, 6.2, 2.6)
		lamp(pt, -1.0, 7.3, 2.7, true, false)
		for fz in [1.4, 2.0, 2.6]:
			ln(pt, Vector3(-5.49, 6.4, fz), Vector3(-5.49, 7.2, fz), Color8(255, 120, 100), Vector3(1, 0, 0))
	mark(31, -5.5, 8.5, 2.6, "EXPOSURE TEST CELL - TURNTABLE - ROBOT ARM - TEST AEROSOL")
	mark(32, -5.5, 12.0, 2.0, "TEST CONTROL ROOM - SAMPLE HATCH")
	mark(33, -1.6, 6.4, 3.0, "VHP DECON FOGGER - CELL INTERLOCK")
	_T = T0
	REC_OFF = Vector2.ZERO



# ================================================================== breathing-air plant, HEPA and effluent details
static func _plant_details(pt: Dictionary) -> void:
	# breathing-air plant (x 14.5-16, y -3..-1; door from the autoclave clean corridor)
	bx(pt, 14.5, 16.0, -3.0, -1.0, -0.01, 0.0, Color8(118, 122, 120))
	wally(pt, 14.5, -3.0, -1.0, [], 0.0)
	for c in [[14.6, 15.15, true], [15.35, 15.9, false]]:   # duty + standby compressors
		bx(pt, c[0], c[1], -2.05, -1.55, 0.0, 1.1, Color8(60, 110, 170))
		var fa = TAU * PH * 10.0 if c[2] and STATE != "shutdown" else 0.0
		for bl in 3:
			var aa = fa + TAU * bl / 3.0
			ln(pt, Vector3((c[0] + c[1]) * 0.5, -1.8, 1.11), Vector3((c[0] + c[1]) * 0.5 + 0.1 * cos(aa), -1.8 + 0.1 * sin(aa), 1.11), Color8(30, 30, 30))
		lamp(pt, c[1] - 0.05, -1.54, 0.9, c[2] and STATE != "shutdown")
	var a_online = PH < 0.5   # twin purifier towers swap every half loop (one adsorbs, one regenerates)
	for tw in [[14.8, a_online], [15.15, not a_online]]:
		cz(pt, tw[0], -2.65, 0.0, 2.1, 0.5, Color8(200, 204, 206), 10)
		lamp(pt, tw[0], -2.52, 1.9, true, tw[1])
	cz(pt, 15.65, -2.6, 0.0, 2.3, 0.85, Color8(190, 70, 60), 12)   # air receiver
	for cy in 7:   # backup breathing-air cylinders, chained to the wall
		cz(pt, 14.65 + cy * 0.2, -1.2, 0.0, 1.6, 0.11, Color8(230, 230, 230), 8)
		cz(pt, 14.65 + cy * 0.2, -1.2, 1.6, 1.75, 0.05, STEEL_D, 6)
	ln(pt, Vector3(14.55, -1.32, 1.2), Vector3(15.95, -1.32, 1.2), STEEL_L)
	bx(pt, 14.51, 14.55, -2.4, -2.1, 1.3, 1.7, Color8(236, 236, 230))   # CO / dew point monitor
	cz(pt, 14.56, -2.25, 1.75, 1.8, 0.04, Color8(80, 220, 120), 6)
	# main breathing-air line up into the hot lab's hose rail
	rod(pt, Vector3(15.65, -2.6, 2.3), Vector3(15.65, -2.6, 3.25), 0.06, HOSE)
	rod(pt, Vector3(15.65, -2.6, 3.25), Vector3(15.65, -6.25, 3.25), 0.06, HOSE)
	rod(pt, Vector3(15.65, -6.25, 3.25), Vector3(15.4, -6.25, 3.25), 0.06, HOSE)
	# HEPA bag-in/bag-out ports and differential gauges on each bank
	for bnk in [[16.3, 17.3], [17.7, 18.7]]:
		for bz in [0.7, 1.7]:
			bx(pt, bnk[0] + 0.25, bnk[1] - 0.25, -6.4, -6.35, bz - 0.3, bz + 0.3, Color8(60, 64, 66))
			cz(pt, (bnk[0] + bnk[1]) * 0.5, -6.33, bz - 0.15, bz + 0.15, 0.12, Color8(220, 200, 60), 8)
		bx(pt, bnk[1] - 0.15, bnk[1] - 0.05, -6.36, -6.34, 2.0, 2.2, Color8(236, 236, 230))
	# effluent tanks: sight-glass levels (A fills while B holds at temperature, then they swap)
	for tk in [[16.8, 0.0], [18.2, 0.5]]:
		var u = fposmod((PH if running() else 0.3) - float(tk[1]), 1.0)
		var lvl = lerpf(0.4, 2.6, ss(0.0, 0.45, u)) - lerpf(0.0, 2.2, ss(0.55, 0.95, u))
		ln(pt, Vector3(tk[0] + 0.35, -2.5, 0.3), Vector3(tk[0] + 0.35, -2.5, 2.8), Color8(40, 44, 48), Vector3(0, 1, 0))
		ln(pt, Vector3(tk[0] + 0.37, -2.49, 0.3), Vector3(tk[0] + 0.37, -2.49, lvl), Color8(120, 200, 240), Vector3(0, 1, 0))
	bx(pt, 17.3, 17.7, -1.9, -1.6, 0.0, 0.5, Color8(60, 120, 200))   # sump pump
	cabinet(pt, 18.4, 18.8, -4.9, -4.6, 1.7, Color8(80, 88, 96))   # effluent control (cycle log)


static func _hot_lab_details(S: Array, pt: Dictionary) -> void:
	# sample canisters ride the transfer conveyor inside each glovebox line (seen through the glass)
	for row in [-7.1, -5.4]:
		bx(pt, 9.0, 15.0, row - 0.05, row + 0.05, 0.9, 0.93, STEEL_D)
		for k in 2:
			var cxp = 9.2 + 5.6 * fposmod((PH if running() else 0.1) * 2.0 + k * 0.5 + (0.25 if row > -6.0 else 0.0), 1.0)
			cz(pt, cxp, row, 0.93, 1.12, 0.12, Color8(230, 230, 230), 8)
		# rapid transfer port at the line's east end: a sealed container docks .50-.60 (lamp amber while docked)
		cz(pt, 15.05, row, 1.1, 1.5, 0.3, Color8(220, 200, 60), 10)
	var docked = running() and PH >= 0.5 and PH < 0.6
	lamp(pt, 15.02, -6.7, 1.9, true, not docked)
	# imaging bay: glass box, electron microscope column, its operator console
	wallx(pt, -4.5, 14.45, 15.15, [], 2.6)
	wally(pt, 14.45, -4.5, -3.1, [[-4.2, -3.8]], 2.6)
	cz(pt, 14.85, -3.6, 0.0, 0.6, 0.35, Color8(200, 204, 206), 12)
	cz(pt, 14.85, -3.6, 0.6, 2.1, 0.18, Color8(220, 222, 224), 12)
	cz(pt, 14.85, -3.6, 2.1, 2.4, 0.25, Color8(60, 120, 200), 10)
	bx(pt, 14.55, 15.1, -4.45, -4.25, 0.72, 0.78, Color8(170, 160, 140))
	pg(pt, [Vector3(14.6, -4.4, 0.8), Vector3(15.0, -4.4, 0.8), Vector3(15.0, -4.4, 1.15), Vector3(14.6, -4.4, 1.15)], Color8(40, 60, 90) if int(PH * 16.0) % 2 == 0 else Color8(60, 90, 130), Vector3(0, -1, 0))
	# liquid pass-through dunk tank at the west end of the lab (samples out in disinfectant)
	bx(pt, 8.55, 8.95, -4.6, -4.0, 0.0, 1.0, STEEL_L)
	bx(pt, 8.6, 8.9, -4.55, -4.05, 1.0, 1.02, Color8(120, 200, 160))



# ================================================================== staff by state, emergency, shutdown (north suite)
static func _room_states(S: Array, pt: Dictionary) -> void:
	# drawn in the suite's shifted pose (plan y = layout - 2); figures are given in hall tiles (unshifted)
	if STATE != "emergency":
		fig(S, WORKER, 15.4, -4.3, 4, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")   # breathing-air plant tech: dew point, CO, pressures
		fig(S, WORKER, 18.0, -3.75, 4, "act_0" if int(PH * 32.0 + 4.0) % 8 < 3 else "idle")   # effluent operator: cycle log, sample tap
	if STATE == "shutdown":
		bx(pt, 15.1, 15.15, -1.55, -1.5, 0.5, 0.8, RED)   # compressors locked out
		# hot lab fumigation: vapour generator inside, haze pulses through the room, NO ENTRY lamp at the shower door
		bx(pt, 13.2, 13.6, -4.4, -4.1, 0.0, 0.8, Color8(230, 232, 228))
		lamp(pt, 13.4, -4.42, 0.9, true, false)
		lamp(pt, 12.85, -3.05, 2.3, true, false)
		for k in 22:
			var fx = 8.6 + 6.2 * fposmod(k * 0.37 + PH, 1.0)   # whole cycles per loop: seamless
			var fy = -7.8 + 4.4 * (0.5 + 0.5 * sin(TAU * (k * 0.61 + PH)))
			glow(pt, Vector3(fx, fy, 0.6 + 0.2 * (k % 7)), 1.1, Color(0.78, 0.86, 0.92, 0.3 + 0.1 * sin(TAU * PH * 2.0 + k)))
		mark(34, 11.5, -6.8, 3.4, "HOT LAB FUMIGATION - SEALED - NO ENTRY")
		mark(35, 15.25, -3.5, 2.8, "BREATHING AIR LOCKED OUT - ONE HEPA FAN KEEPS THE SUITE NEGATIVE")
	if STATE == "emergency":
		for sp in [[10.0, -7.95, 3.0], [13.5, -3.1, 2.8], [17.5, -4.9, 3.0]]:
			strobe(pt, sp[0], sp[1], sp[2])
		lamp(pt, 15.95, -1.35, 1.9, true, false)   # breathing air on the backup cylinders
		# suit-lab staff leave the only way out: queued for the chemical shower, one in it, one doffing in the inner change
		fig(S, SUIT, 12.5, -4.0, 2, "idle")
		fig(S, SUIT, 12.5, -5.7, 2, "idle")
		fig(S, SUIT, 12.9, -6.25, 2, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		fig(S, SUIT, 11.2, -4.0, 6, "act_0")
		mark(34, 12.5, -5.0, 3.4, "EVACUATION THROUGH THE CHEMICAL SHOWER - BACK-TO-BACK DECON")
		mark(35, 15.25, -3.5, 2.8, "BREATHING AIR ON BACKUP CYLINDERS - BOTH HEPA FANS")
