extends "res://tools/art/g13_life_kit.gd"
## LIFE-R1 water treatment plant, a whole floor. Flow: borehole -> raw tanks -> feed pumps -> multimedia filters ->
## cartridge filters -> UF rack -> high-pressure pumps -> RO banks (brine to the sump) -> UV + minerals -> clean tank ->
## distribution pumps -> bunker riser. All numbers on the sheet are PROVISIONAL.

const OPER := LOOK_OPS     # operators: yellow top, yellow hat
const TECH := LOOK_TECH     # technicians and fitters: yellow top, red hat
const CHEM := LOOK_LAB      # chemist: white coat, red cap
const WS := 18.0            # seconds of the workers' loop
const BEACONS := [Vector3(6.3, 5.05, 0), Vector3(14.3, 4.9, 0), Vector3(19.7, 4.9, 0), Vector3(8.0, 8.0, 0), Vector3(19.6, 11.6, 0)]
const INLET := Vector3(6.3, 4.8, 0.1)


static func spec() -> Dictionary:
	return {
		"name": "WATER TREATMENT PLANT - ULTRAFILTRATION + REVERSE OSMOSIS", "file": "life_water", "key": 0.3,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - A 1.8 M PERSON IS 18 PX - ALL NUMBERS PROVISIONAL - CIVILIAN WORKERS ONLY",
		"paint": lanes(rect_segs(9.6, 3.55, 14.6, 4.35, Color(0.45, 0.75, 0.55, 0.45)) + rect_segs(15.6, 7.4, 17.2, 11.9, Color(0.45, 0.75, 0.55, 0.45))),
		"hall": _hall_life, "bunker_fixtures": true,
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [6.0, 8.0, -3.0, 0.0], "gate": [6, 8], "hd": 5.0, "build": _bore_room},
			{"kind": "room", "axis": "n", "rect": [14.0, 16.0, -2.5, 0.0], "gate": [14, 16], "hd": 4.0, "build": _chem_room},
			{"kind": "room", "axis": "w", "rect": [-2.5, 0.0, 7.0, 9.0], "gate": [7, 9], "hd": 4.0, "build": _spares_room},
			{"kind": "pit", "rect": [18.3, 19.7, 12.2, 13.6], "depth": 3.0, "build": _sump},
		],
		"lamps": [[5.0, 5.0], [10.0, 5.0], [16.0, 7.0], [8.0, 12.0], [18.0, 3.0]],
		"machines": [
			{"title": "RAW WATER TANKS + FEED PUMPS", "at": [8.3, 2.6, 2.5], "size": [190, 130]},
			{"title": "MULTIMEDIA FILTERS - BACKWASH VALVES", "at": [12.0, 2.6, 2.2], "size": [190, 130]},
			{"title": "CARTRIDGE HOUSINGS + UF RACK", "at": [17.0, 2.4, 1.8], "size": [190, 130]},
			{"title": "RO BANKS - ELEMENT CHANGE", "at": [15.0, 9.2, 1.5], "size": [210, 144]},
			{"title": "HIGH-PRESSURE PUMPS + BRINE SUMP", "at": [17.8, 9.8, 1.0], "size": [190, 130]},
			{"title": "CLEAN WATER TANK - STOCK GAUGE - DISTRIBUTION", "at": [6.1, 10.8, 3.6], "size": [190, 150]},
			{"title": "UV REACTOR + MINERAL DOSING + LAB BENCH", "at": [9.9, 11.8, 1.0], "size": [190, 130]},
		],
		"posts": 5, "worker_s": WS,
		"cycles": [
			{"id": "filter_operator", "s": 18.0, "title": "FILTER OPERATOR - WALKS THE FILTERS, OPENS THE BACKWASH VALVE, READS THE GAUGE", "at": [11.8, 3.5, 1.2], "size": [120, 90]},
			{"id": "membrane_tech", "s": 18.0, "title": "MEMBRANE TECHNICIAN - DRAWS AN ELEMENT OUT, CARRIES IT TO THE TROLLEY, HOSES IT, PUSHES IT HOME", "at": [16.2, 8.85, 1.0], "size": [110, 84]},
			{"id": "water_chemist", "s": 18.0, "title": "WATER CHEMIST - SAMPLES THE TANK, TESTS AT THE BENCH, LOGS IT", "at": [8.75, 12.1, 1.0], "size": [156, 100]},
			{"id": "pump_fitter", "s": 18.0, "title": "PUMP FITTER - FEELS EACH HIGH-PRESSURE PUMP MOTOR, READS THE GAUGE, MOVES TO THE NEXT", "at": [18.1, 9.85, 1.0], "size": [120, 100]},
			{"id": "control_operator", "s": 9.0, "title": "CONTROL OPERATOR - TYPES AT THE DESK, CALLS ON THE RADIO", "at": [11.5, 13.2, 1.0], "size": [90, 70]},
		],
		"steps": [
			"BOREHOLE PUMP (NORTH ROOM) FILLS THE TWO RAW TANKS", "FEED PUMPS PUSH IT THROUGH FOUR SAND / CARBON FILTERS",
			"CARTRIDGE HOUSINGS CATCH 5 MICRON GRIT, UF RACK STOPS BACTERIA", "HIGH-PRESSURE PUMPS DRIVE IT THROUGH THE RO BANKS - SALT LEAVES AS BRINE",
			"UV LAMPS KILL WHAT IS LEFT, MINERALS ARE DOSED BACK", "THE CLEAN TANK IS THE STOCK - ITS GAUGE IS THE READOUT - PUMPS SEND IT UP",
		],
	}


static func _bore_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	cz(pt, 7.0, -1.6, 0.0, 0.5, 1.6, STEEL_D, 14)
	cz(pt, 7.0, -1.6, 0.5, 2.4, 0.5, PUMPB, 10)
	cz(pt, 7.0, -1.6, 2.4, 3.3, 0.75, PUMPB, 10)
	cyh(pt, Vector3(7.0, -1.6, 1.4), Vector3(7.0, 0.0, 1.4), 0.3, RAW)
	wheel(pt, 7.35, -1.0, 1.6, 0.35, mph() * 2.0)


static func _chem_room(S: Array, _t: Dictionary) -> void:
	for i in 3:
		drum(S, 14.4 + 0.55 * i, -1.6, Color8(52, 110, 190), 1.3, 0.55)
	var pt := M.part(S, 1)
	for i in 4:
		bx(pt, 14.2 + 0.4 * i, 14.5 + 0.4 * i, -2.4, -2.15, 0.0, 0.7, Color8(214, 208, 180))


static func _spares_room(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for k in 3:
		for i in 4:
			cyh(pt, Vector3(-2.3, 7.3 + 0.4 * i, 0.5 + 0.8 * k), Vector3(-1.2, 7.3 + 0.4 * i, 0.5 + 0.8 * k), 0.14, Color8(232, 230, 214))
	for x in [-2.35, -1.15]:
		for y in [7.15, 8.75]:
			bx(pt, x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.0, 2.6, STEEL)


static func _sump(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	var lv := -1.2 if LSTATE != "damaged" else -0.3
	pg(pt, [Vector3(18.3, 12.2, lv), Vector3(19.7, 12.2, lv), Vector3(19.7, 13.6, lv), Vector3(18.3, 13.6, lv)], Color8(120, 84, 40))
	cyh(pt, Vector3(18.6, 12.5, 0.4), Vector3(18.6, 12.5, lv - 0.2), 0.16, BRINE, 8)


static func _hall_life(S: Array) -> void:
	wall_services(S, [[6, 8], [14, 16]], [[7, 9]], false)
	site(S, [[5.7, 9.4, 1.1, 3.7], [10.0, 13.8, 0.9, 3.0], [14.5, 19.8, 0.6, 4.4], [12.3, 15.7, 7.4, 11.9], [4.7, 7.9, 8.9, 12.1], [8.4, 11.6, 10.6, 13.7], [16.4, 19.8, 7.4, 11.6]])
	pads(S, POSTS)
	for part in [["Raw tanks (2) + feed pumps (2)", _raw], ["Multimedia filters (4)", _filters], ["Cartridge housings + UF rack", _cart_uf],
			["RO banks, panel, high-pressure pumps", _ro], ["Clean tank, distribution pumps, UV, dosing, bench", _polish], ["Pipework", _pipes],
			["Mezzanine, stores, desk, switchgear, CIP skid, totes", _furniture], ["Workers", _workers]]:
		REC_SRC = part[0]
		(part[1] as Callable).call(S)
	REC_SRC = ""
	beacons(S, BEACONS, INLET)
	_state(S)
	_labels_life()


static func _raw(S: Array) -> void:
	var lv := 0.06 if LSTATE == "input" else (0.45 if LSTATE == "damaged" else 0.72)
	tank(S, 6.5, 2.4, 3.3, 5.0, Color8(96, 122, 112), lv, RAW)
	tank(S, 8.4, 1.9, 3.0, 5.0, Color8(96, 122, 112), lv * 0.85, RAW)
	pump(S, 9.4, 3.3, PUMPB, 0.85, true)
	pump(S, 9.4, 4.4, PUMPB, 0.85, true)
	if LSTATE == "input" and BSTAGE >= 4:
		var am := Color8(255, 180, 40) if int(PH * 8.0) % 2 == 0 else Color8(214, 140, 24)
		full_mark(6.5, 2.4, 3.3, 5.0, am, 0.0)
		full_mark(8.4, 1.9, 3.0, 5.0, am, 0.0)


static func _filters(S: Array) -> void:
	for i in 4:
		var x := 10.45 + 1.0 * i
		if BSTAGE < 3:
			plinth(S, x - 0.35, x + 0.35, 1.45, 2.15, 0.2)
			continue
		var pt := M.part(S, 1)
		for d in [Vector2(-0.25, -0.2), Vector2(0.25, -0.2), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
			bx(pt, x + d.x - 0.04, x + d.x + 0.04, 1.8 + d.y - 0.04, 1.8 + d.y + 0.04, 0.0, 0.7, STEEL_D)
		var col := Color8(52, 104, 178)
		cz(pt, x, 1.8, 0.45, 0.7, 0.9, col.darkened(0.15), 16, 1.5)
		cz(pt, x, 1.8, 0.7, 3.5, 1.5, col, 16)
		cz(pt, x, 1.8, 3.5, 4.0, 1.5, col.lightened(0.05), 16, 0.6)
		ringz(pt, x, 1.8, 2.1, 1.56, col.darkened(0.3))
		cz(pt, x, 1.8, 4.0, 4.4, 0.25, SS, 8)
		var q := M.part(S, 1, 0.5)
		# valve cluster on the front: red handwheel and a round pressure gauge
		cyh(q, Vector3(x, 2.15, 1.3), Vector3(x, 3.06, 1.3), 0.14, SS)
		var backwash := i == 2 and posted(0) and WPH > 0.29 and WPH < 0.57
		wheel(q, x, 3.1, 1.3, 0.34, 0.3 + (WPH - 0.29) / 0.28 * TAU * 3.0 if backwash else 0.3)
		cyh(q, Vector3(x + 0.2, 2.2, 2.5), Vector3(x + 0.2, 2.32, 2.5), 0.22, CWHITE, 12)
		var a := -2.0 + (1.6 if moving() else 0.0) + 0.12 * sin(TAU * mph() * 5.0 + i)
		ln(q, Vector3(x + 0.2, 2.33, 2.5), Vector3(x + 0.2 + cos(a) * 0.045, 2.33, 2.5 - sin(a) * 0.2), RED)


static func _cart_uf(S: Array) -> void:
	for i in 2:
		var x := 14.9 + 0.95 * i
		plinth(S, x - 0.3, x + 0.3, 2.1, 2.7, 0.2)
		if BSTAGE < 3:
			continue
		var pt := M.part(S, 1)
		cz(pt, x, 2.4, 0.2, 1.6, 0.95, SS, 16)
		cz(pt, x, 2.4, 1.6, 1.82, 1.12, SS_D, 16)
		cz(pt, x, 2.4, 1.82, 2.1, 0.9, SS, 16, 0.3)
		for j in 10:
			var t := TAU * j / 10.0
			cz(pt, x + cos(t) * 0.27, 2.4 + sin(t) * 0.27, 1.55, 2.0, 0.08, PUMPB, 6)
		cz(pt, x, 2.4, 2.1, 2.7, 0.08, SS_D, 6)
		cz(pt, x, 2.4, 2.7, 2.95, 0.24, CWHITE, 10)
	# UF rack: white membrane housings stacked four high between black headers
	if BSTAGE >= 2:
		for x in [16.7, 18.1, 19.5]:
			for y in [1.0, 2.6]:
				var p0 := M.part(S, 1)
				bx(p0, x - 0.055, x + 0.055, y - 0.055, y + 0.055, 0.0, 4.3, STEEL_L)
		var fr := M.part(S, 1)
		for z in [0.3, 4.25]:
			for y in [1.0, 2.6]:
				beam(fr, Vector3(16.7, y, z), Vector3(19.5, y, z), 0.14, 0.14, STEEL_L)
			for x in [16.7, 18.1, 19.5]:
				beam(fr, Vector3(x, 1.0, z), Vector3(x, 2.6, z), 0.14, 0.14, STEEL_L)
	if BSTAGE >= 3:
		var pt2 := M.part(S, 1)
		for k in 4:
			var z := 0.8 + 0.95 * k
			for y in [1.25, 2.3]:
				cyh(pt2, Vector3(16.95, y, z), Vector3(19.25, y, z), 0.36, CWHITE, 12)
				for xx in [16.95, 19.13]:
					cyh(pt2, Vector3(xx, y, z), Vector3(xx + 0.12, y, z), 0.42, Color8(40, 44, 48), 12)
	# thick dark headers at both ends of the rack, an elbow into every tube
	var hdr := Color8(46, 50, 56)
	for xx in [16.55, 19.6]:
		var end := 16.95 if xx < 17.0 else 19.25
		for y in [1.25, 2.3]:
			pipe(S, [Vector3(xx, y, 0.45), Vector3(xx, y, 3.85)], hdr, 0.27, false)
			for k in 4:
				pipe(S, [Vector3(xx, y, 0.8 + 0.95 * k), Vector3(end, y, 0.8 + 0.95 * k)], hdr, 0.2, false)
		pipe(S, [Vector3(xx, 1.25, 3.85), Vector3(xx, 2.3, 3.85)], hdr, 0.27, false)
		pipe(S, [Vector3(xx, 1.25, 0.45), Vector3(xx, 2.3, 0.45)], hdr, 0.27, false)


## A flange pair (two discs) and, on top, a stem with a red hand wheel.
static func valve(S: Array, p: Vector3, along_x := false, wheel_on := true) -> void:
	if BSTAGE < 4:
		return
	var pt := M.part(S, 1, 0.3)
	var d := Vector3(0.05, 0, 0) if along_x else Vector3(0, 0.05, 0)
	cyh(pt, p - d * 1.6, p - d * 0.5, 0.42, SS, 10)
	cyh(pt, p + d * 0.5, p + d * 1.6, 0.42, SS, 10)
	if wheel_on:
		rod(pt, p, p + Vector3(0, 0, 0.7), 0.07, SS_D)
		wheel(pt, p.x, p.y + 0.03, p.z + 0.75, 0.3, 0.3)


static func gauge(S: Array, p: Vector3) -> void:
	if BSTAGE < 4:
		return
	var pt := M.part(S, 2)
	rod(pt, p - Vector3(0, 0, 0.35), p, 0.04, SS_D)
	cyh(pt, p, p + Vector3(0, 0.03, 0), 0.24, CWHITE, 12)
	ln(pt, p + Vector3(0, 0.035, 0), p + Vector3(0.03, 0.035, 0.14), RED)


static func _ro_bank(S: Array, y0: float) -> void:
	var x0 := 12.6
	var x1 := 15.5
	if BSTAGE >= 2:
		for x in [x0 + 0.1, (x0 + x1) * 0.5, x1 - 0.1]:
			var p0 := M.part(S, 1)
			for y in [y0, y0 + 1.25]:
				bx(p0, x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.0, 3.3, SS)
			beam(p0, Vector3(x, y0, 3.3), Vector3(x, y0 + 1.25, 3.3), 0.12, 0.12, SS)
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	for k in 4:
		var z := 0.55 + 0.75 * k
		for j in 3:
			var y := y0 + 0.2 + 0.43 * j
			cyh(pt, Vector3(x0, y, z), Vector3(x1, y, z), 0.26, Color8(44, 66, 126), 10)
			cyh(pt, Vector3(x0 - 0.06, y, z), Vector3(x0 + 0.04, y, z), 0.3, SS, 10)
			cyh(pt, Vector3(x1 - 0.04, y, z), Vector3(x1 + 0.06, y, z), 0.3, SS, 10)
	var br := M.part(S, 1, 0.45)
	var xm := (x0 + x1) * 0.5
	for x in [x0 + 0.1, x1 - 0.1]:
		rod(br, Vector3(x, y0, 0.2), Vector3(x, y0 + 1.25, 3.2), 0.05, STEEL_L)
		rod(br, Vector3(x, y0 + 1.25, 0.2), Vector3(x, y0, 3.2), 0.05, STEEL_L)
	for seg in [[x0 + 0.1, xm], [xm, x1 - 0.1]]:
		rod(br, Vector3(seg[0], y0 + 1.28, 0.2), Vector3(seg[1], y0 + 1.28, 3.25), 0.05, STEEL_L)
		rod(br, Vector3(seg[1], y0 + 1.28, 0.2), Vector3(seg[0], y0 + 1.28, 3.25), 0.05, STEEL_L)
	# second pipe layer: collectors on the east ends, concentrate low, permeate high, with flanges and gauges
	if BSTAGE >= 4:
		for j in 3:
			var y := y0 + 0.2 + 0.43 * j
			pipe(S, [Vector3(x1 + 0.06, y, 0.55), Vector3(x1 + 0.3, y, 0.55), Vector3(x1 + 0.3, y, 2.8), Vector3(x1 + 0.06, y, 2.8)], SS_D, 0.13, false)
		pipe(S, [Vector3(x1 + 0.3, y0 + 0.2, 0.35), Vector3(x1 + 0.3, y0 + 1.06, 0.35)], BRINE, 0.22, false)
		pipe(S, [Vector3(x1 + 0.3, y0 + 0.2, 3.05), Vector3(x1 + 0.3, y0 + 1.06, 3.05)], PERM, 0.22, false)
		valve(S, Vector3(x1 + 0.3, y0 + 0.63, 3.05))
		gauge(S, Vector3(x1 + 0.3, y0 + 1.06, 3.8))


static func _ro(S: Array) -> void:
	_ro_bank(S, 7.6)
	_ro_bank(S, 10.3)
	panel(S, 13.2, 14.6, 12.15, 2.2)
	for y in [8.6, 10.7]:
		pump(S, 18.6, y, PUMPB, 1.3)


static func _polish(S: Array) -> void:
	var lv := 0.55
	if LSTATE == "work":
		lv = 0.55 + 0.3 * PH
	elif LSTATE == "idle":
		lv = 1.0
	elif LSTATE in ["power", "input"]:
		lv = 0.14
	elif LSTATE == "damaged":
		lv = 0.3
	if STORE >= 0.0:
		lv = STORE
	tank(S, 6.0, 10.5, 5.4, 6.0, SS, lv, PERM)
	if LSTATE == "idle" and BSTAGE >= 4:
		full_mark(6.0, 10.5, 5.4, 6.0)
	for i in 2:
		pump(S, 4.9 + 1.5 * i, 13.0, PUMPB, 0.8)
	# UV reactor: stainless chamber, violet-blue sight ports lit only with power
	if BSTAGE >= 2:
		for x in [8.9, 10.9]:
			stand(S, x, 11.0, 0.9)
	if BSTAGE >= 3:
		var pt := M.part(S, 1)
		cyh(pt, Vector3(8.6, 11.0, 1.35), Vector3(11.2, 11.0, 1.35), 0.55, SS, 14)
		for x in [8.6, 11.1]:
			cyh(pt, Vector3(x, 11.0, 1.35), Vector3(x + 0.12, 11.0, 1.35), 0.68, SS_D, 14)
		var q := M.part(S, 1, 0.5)
		var uv := Color8(150, 120, 255) if moving() and LSTATE == "work" else Color8(52, 50, 66)
		for i in 4:
			bx(q, 9.0 + 0.5 * i, 9.22 + 0.5 * i, 11.1, 11.16, 1.3, 1.62, uv)
		if moving() and LSTATE == "work":
			glow(q, Vector3(9.9, 11.3, 0.06), 4.5, Color(0.55, 0.45, 1.0, 0.16))
		bx(pt, 9.6, 10.3, 10.75, 10.95, 1.9, 2.4, CWHITE)
		for i in 3:
			drum(S, 11.6, 10.6 + 0.42 * i, [Color8(226, 190, 52), Color8(214, 216, 208), Color8(70, 150, 90)][i], 0.9, 0.4)
		# sample station: line from the clean tank, a pedestal with a tap, a basin with a drain
		var sp := M.part(S, 1)
		cyh(sp, Vector3(7.0, 11.35, 0.95), Vector3(7.5, 11.5, 0.95), 0.07, PERM, 8)
		bx(sp, TAP.x - 0.05, TAP.x + 0.05, TAP.y - 0.05, TAP.y + 0.05, 0.0, 1.45, SS)
		bx(sp, TAP.x + 0.05, TAP.x + 0.17, TAP.y - 0.06, TAP.y + 0.06, 0.55, 0.68, CWHITE)
		bx(sp, TAP.x + 0.07, TAP.x + 0.15, TAP.y - 0.04, TAP.y + 0.04, 0.681, 0.685, PERM.darkened(0.2))
		rod(sp, Vector3(TAP.x + 0.05, TAP.y, 1.32), Vector3(TAP.x + 0.12, TAP.y, 1.32), 0.06, STEEL_L)
		rod(sp, Vector3(TAP.x + 0.12, TAP.y, 1.34), Vector3(TAP.x + 0.12, TAP.y, 1.22), 0.06, STEEL_L)
		bx(sp, TAP.x + 0.055, TAP.x + 0.085, TAP.y - 0.03, TAP.y + 0.03, 1.4, 1.46, PERM)
		# chemist's bench with test rack and meter
		var b := M.part(S, 1)
		bx(b, 9.0, 10.6, 12.75, 13.25, 0.82, 0.92, CWHITE)
		for x in [9.05, 10.5]:
			bx(b, x, x + 0.05, 12.8, 13.2, 0.0, 0.82, STEEL_D)
		for i in 6:
			bx(b, 9.15 + 0.11 * i, 9.2 + 0.11 * i, 12.9, 12.96, 0.92, 1.2, [PERM, FILT, RAW][i % 3])
		bx(b, 10.0, 10.45, 12.85, 13.1, 0.92, 1.25, Color8(40, 46, 52))


static func _pipes(S: Array) -> void:
	var live := LSTATE != "input" and LSTATE != "damaged"
	pipe(S, [Vector3(7.0, 0.05, 5.6), Vector3(7.0, 2.4, 5.6)], RAW, 0.3, live)
	# raw tank 1 -> feed pump 2, raw tank 2 -> feed pump 1 (suction on the tank side)
	pipe(S, [Vector3(6.6, 3.1, 0.77), Vector3(6.6, 4.4, 0.77), Vector3(8.9, 4.4, 0.77)], RAW, 0.28, live)
	pipe(S, [Vector3(8.4, 2.6, 0.77), Vector3(8.4, 3.3, 0.77), Vector3(8.9, 3.3, 0.77)], RAW, 0.28, live)
	valve(S, Vector3(6.6, 3.8, 0.77))
	valve(S, Vector3(8.4, 3.0, 0.77))
	# both deliveries up into the filter header
	pipe(S, [Vector3(9.14, 3.3, 1.25), Vector3(9.14, 3.3, 1.7), Vector3(9.14, 2.95, 1.7), Vector3(13.45, 2.95, 1.7)], RAW, 0.28, live)
	pipe(S, [Vector3(9.14, 4.4, 1.25), Vector3(9.14, 4.4, 1.7), Vector3(9.8, 4.4, 1.7), Vector3(9.8, 2.95, 1.7)], RAW, 0.28, live)
	gauge(S, Vector3(9.8, 3.6, 2.4))
	for i in 4:
		pipe(S, [Vector3(10.45 + i, 2.95, 1.7), Vector3(10.45 + i, 2.55, 1.7)], RAW, 0.2, false)
		# filter outlet with its valve into the filtrate header
		pipe(S, [Vector3(10.45 + i, 1.7, 4.45), Vector3(10.45 + i, 1.2, 4.45)], FILT, 0.2, false)
		valve(S, Vector3(10.45 + i, 1.45, 4.45))
	pipe(S, [Vector3(10.45, 1.2, 4.45), Vector3(14.9, 1.2, 4.45), Vector3(14.9, 2.4, 2.9)], FILT, 0.28, live)
	pipe(S, [Vector3(15.85, 2.4, 0.6), Vector3(15.85, 3.1, 0.6), Vector3(16.55, 3.1, 0.6), Vector3(16.55, 2.3, 0.6)], FILT, 0.26, live)
	valve(S, Vector3(16.2, 3.1, 0.6), true)
	# UF permeate (filtered, not yet clean) crosses the drive aisle high up to the high-pressure pumps
	stand(S, 19.75, 4.9, 6.2)
	stand(S, 19.75, 7.2, 6.2)
	pipe(S, [Vector3(19.6, 2.3, 3.85), Vector3(19.6, 2.3, 4.7), Vector3(19.35, 3.6, 6.3), Vector3(19.35, 8.6, 6.3), Vector3(19.35, 8.6, 1.3)], FILT, 0.3, live)
	# branch to the second pump at floor level behind the pumps, so nothing hangs in front of the fitter
	pipe(S, [Vector3(19.35, 8.6, 2.6), Vector3(19.75, 8.6, 2.6), Vector3(19.75, 8.6, 0.5), Vector3(19.75, 10.7, 0.5), Vector3(19.75, 10.7, 1.3), Vector3(19.35, 10.7, 1.3)], FILT, 0.3, live)
	valve(S, Vector3(19.35, 5.9, 6.3), false, false)
	for y in [8.6, 10.7]:
		var far: float = y - 0.6 if y < 9.0 else y + 0.35
		pipe(S, [Vector3(18.9, y, 2.1), Vector3(18.9, y, 3.6), Vector3(15.75, y, 3.6), Vector3(15.75, far, 2.8)], SS_D, 0.3, live, 10)
		valve(S, Vector3(17.3, y, 3.6), true)
		gauge(S, Vector3(17.9, y, 4.3))
	pipe(S, [Vector3(12.45, 7.8, 2.8), Vector3(12.45, 9.9, 2.8), Vector3(12.45, 9.9, 3.9), Vector3(11.4, 9.9, 3.9), Vector3(11.2, 11.0, 1.35)], PERM, 0.26, live)
	pipe(S, [Vector3(8.6, 11.0, 1.35), Vector3(8.0, 11.0, 1.35), Vector3(8.0, 11.0, 7.3), Vector3(6.7, 10.75, 7.3), Vector3(6.7, 10.75, 6.2)], PERM, 0.26, live)
	pipe(S, [Vector3(15.8, 9.6, 0.35), Vector3(15.8, 12.5, 0.25), Vector3(18.6, 12.5, 0.4)], BRINE, 0.24, live)
	valve(S, Vector3(15.8, 9.9, 0.35))
	# clean tank -> suction header -> both distribution pumps -> delivery header -> bunker riser
	pipe(S, [Vector3(6.0, 11.85, 0.74), Vector3(6.0, 12.45, 0.74)], PERM, 0.28, live)
	pipe(S, [Vector3(5.38, 12.45, 0.74), Vector3(6.88, 12.45, 0.74)], PERM, 0.28, false)
	for x in [5.38, 6.88]:
		pipe(S, [Vector3(x, 12.45, 0.74), Vector3(x, 13.0, 0.74)], PERM, 0.24, false)
	for x in [5.1, 6.6]:
		pipe(S, [Vector3(x, 13.0, 1.4), Vector3(x, 13.45, 1.55)], PERM, 0.24, false)
		valve(S, Vector3(x, 13.25, 1.5))
	pipe(S, [Vector3(6.6, 13.45, 1.55), Vector3(4.0, 13.45, 1.6), Vector3(4.0, 8.9, 1.6), Vector3(0.25, 8.9, 1.6), Vector3(0.25, 8.9, 6.0)], PERM, 0.28, live)
	pipe(S, [Vector3(11.6, 11.0, 0.95), Vector3(11.1, 11.2, 1.3)], DOSE, 0.1, live)


static func _furniture(S: Array) -> void:
	# mezzanine behind the filters for the top valves, drains under the wet plant
	if BSTAGE >= 3:
		platform(M.part(S, 1), 10.4, 13.9, 0.35, 0.95, 4.1)
	grate(S, 10.1, 13.9, 3.05, 3.3)
	grate(S, 12.4, 15.8, 9.45, 9.75)
	grate(S, 5.0, 7.8, 12.15, 12.4)
	tray_run(S, 9.0, 13.9, 0.25, [9.4, 13.7])
	mcc(S, 12.4, 15.0, 13.75)
	desk(S, 11.5, 13.0, CTRL - Vector2(11.5, 13.0))
	_stores(S)
	# clean-in-place skid for the membranes: poly tank, pump and hoses
	tank(S, 16.3, 5.0 - 0.9, 1.3, 1.9, CWHITE, 0.6, FILT)
	pipe(S, [Vector3(16.3, 4.45, 0.4), Vector3(16.9, 4.6, 0.4), Vector3(17.4, 4.4, 0.4)], CWHITE, 0.09, false)
	pump(S, 17.9, 4.45, SS_D, 0.6)
	# bunded dosing totes, safety shower
	var gm := M.part(S, -1)
	for e in [[6.9, 12.9, 8.6, 12.9], [8.6, 12.9, 8.6, 13.85], [8.6, 13.85, 6.9, 13.85], [6.9, 13.85, 6.9, 12.9]]:
		beam(gm, Vector3(e[0], e[1], 0.12), Vector3(e[2], e[3], 0.12), 0.18, 0.24, HIVIS)
	for i in 4:
		tote(S, 7.2 + 0.36 * i, 13.4, [DOSE, PERM, DOSE, BRINE][i])
	shower(S, 8.6, 9.6)
	# rack of new membrane elements beside the change area
	if BSTAGE >= 3:
		var r := M.part(S, 1)
		for x in [9.5, 10.2]:
			bx(r, x, x + 0.04, 7.45, 7.75, 0.0, 1.6, STEEL)
		for k in 3:
			for j in 2:
				cyh(r, Vector3(9.45, 7.5 + 0.18 * j, 0.4 + 0.5 * k), Vector3(10.3, 7.5 + 0.18 * j, 0.4 + 0.5 * k), 0.13, Color8(232, 230, 214), 8)
	# guard rail at the brine pit
	var g := M.part(S, 1)
	for p in [[18.2, 12.1], [19.0, 12.1], [19.8, 12.1], [18.2, 12.9], [18.2, 13.7]]:
		rod(g, Vector3(p[0], p[1], 0.0), Vector3(p[0], p[1], 1.0), 0.05, HIVIS)
	ln(g, Vector3(18.2, 12.1, 1.0), Vector3(19.8, 12.1, 1.0), HIVIS)
	ln(g, Vector3(18.2, 12.1, 1.0), Vector3(18.2, 13.7, 1.0), HIVIS)


## Refill store beside the lane: filter media in big bags on pallets, boxed membrane elements, a hand pallet truck.
static func _stores(S: Array) -> void:
	if BSTAGE < 3:
		return
	var pt := M.part(S, 1)
	var empty := LSTATE == "input"
	for i in 3:
		for j in 2:
			var x := 9.9 + 0.62 * i
			var y := 7.45 + 0.75 * j
			bx(pt, x - 0.26, x + 0.26, y - 0.3, y + 0.3, 0.0, 0.18, Color8(150, 116, 72))
			if empty and i + j > 0:
				continue
			var col := Color8(206, 180, 128) if j == 0 else Color8(52, 54, 58)
			bx(pt, x - 0.22, x + 0.22, y - 0.26, y + 0.26, 0.18, 1.35, Color8(232, 230, 222))
			bx(pt, x - 0.17, x + 0.17, y - 0.21, y + 0.21, 1.35, 1.5, col)
			bx(pt, x - 0.1, x + 0.1, y + 0.261, y + 0.27, 0.55, 1.0, col)
			for d in [-0.2, 0.2]:
				rod(pt, Vector3(x + d, y + d * 0.6, 1.35), Vector3(x + d * 0.5, y, 1.75), 0.04, PUMPB)
	for k in 3:
		for i in 3:
			bx(pt, 9.75 + 0.5 * i, 10.2 + 0.5 * i, 9.0, 9.35, 0.02 + 0.36 * k, 0.35 + 0.36 * k, Color8(196, 170, 120))
			bx(pt, 9.85 + 0.5 * i, 10.1 + 0.5 * i, 9.351, 9.36, 0.12 + 0.36 * k, 0.25 + 0.36 * k, PUMPB)
	# pallet truck
	bx(pt, 11.55, 12.15, 8.75, 8.85, 0.04, 0.16, ORANGE)
	bx(pt, 11.55, 12.15, 9.05, 9.15, 0.04, 0.16, ORANGE)
	bx(pt, 12.12, 12.28, 8.75, 9.15, 0.04, 0.55, ORANGE)
	rod(pt, Vector3(12.2, 8.95, 0.5), Vector3(12.45, 8.95, 1.25), 0.06, HAZ_K)
	rod(pt, Vector3(12.45, 8.8, 1.25), Vector3(12.45, 9.1, 1.25), 0.06, HAZ_K)


const TAP := Vector2(7.5, 11.52)      # sample tap of the clean tank


const POSTS := [Vector2(12.45, 3.3), Vector2(15.9, 8.66), Vector2(9.55, 12.45), Vector2(17.78, 8.72), CTRL]
const CTRL := Vector2(11.6, 13.28)    # the control operator's stool, within reach of the desk


## The figure at each post while the floor waits for input or for room in the tank (the game's idle and no-input states).
static func _waiting() -> Array:
	return [
		func(S: Array) -> void: person(S, 12.45, 3.4, PI * 0.25, OPER, p_hands(1.0, -2.8, 0.6, 2.4, 1.0, 3.2, 0.0, 0.1, "tablet")),
		func(S: Array) -> void: person(S, 15.95, 8.86, PI * 0.25, TECH, p_hands(0.8, -2.8, 0.6, 0.8, 2.8, 0.6)),
		func(S: Array) -> void: person(S, 9.55, 12.45, PI * 0.5, CHEM, p_hands(2.4, -0.8, 2.8, 2.6, 1.0, 2.8, 0.0, 0.2, "tablet")),
		func(S: Array) -> void: person(S, 17.78, 8.86, PI * 0.25, TECH, p_hands(0.8, -2.8, 0.6, 2.2, 1.2, 4.2)),
		func(S: Array) -> void: person(S, CTRL.x, CTRL.y, -PI * 0.25, OPER, p_hands(1.6, -1.8, 0.8, 1.6, 1.8, 0.8, 0.35)),
	]


static func _workers(S: Array) -> void:
	if not staffed():
		return
	_change_place(S)
	if GAME:
		game_crew(S, [_operator, _technician, _chemist, _fitter, _controller], _waiting())
		return
	if LSTATE == "work":
		_operator(S)
		_technician(S)
		_chemist(S)
		_fitter(S)
		_controller(S)
	elif LSTATE == "nocrew":
		pass
	elif LSTATE == "idle":
		person(S, 9.4, 12.5, PI * 0.5, CHEM, p_hands(2.6, -1.0, 2.6, 2.6, 1.0, 2.6, 0.2, 0.3, "tablet"))
		person(S, 13.9, 12.7, -PI * 0.5, TECH, p_hands(2.4, -1.5, 3.4, 1.0, 3.0, 0.4))
	elif LSTATE == "input":
		person(S, 8.4, 3.5, -2.3, OPER, p_hands(1.0, -2.6, 1.0, 1.4, 1.4, 8.5, 0.0, 0.0, "tablet"))
		person(S, 13.9, 12.7, -PI * 0.5, TECH, p_hands(3.0, -1.0, 3.2, 3.0, 1.0, 3.2))
	elif LSTATE == "power":
		go(S, OPER, [Vector2(11.0, 3.6), Vector2(11.0, 5.9), Vector2(8.0, 5.9)], -0.5, 1.5)
		person(S, 13.9, 12.7, -PI * 0.5, TECH, p_hands(3.0, -0.8, 3.6 + osc(2), 3.0, 0.8, 3.6, 0.25, 0.3, "tablet"))
		person(S, 6.4, 7.0, PI, CHEM, p_hands(1.0, -3.0, 0.6, 2.2, 2.0, 6.0))
	else:
		person(S, 15.4, 3.9, -0.6, OPER, p_hands(3.4, -1.0, 3.0, 3.4, 1.0, 3.0, 0.3, 0.8, "wheel", PH))
		person(S, 16.0, 9.0, PI, TECH, p_hands(3.0, -1.2, 1.0 + 0.6 * osc(3), 3.0, 1.2, 1.0, 0.9, 1.0))


## Filter operator: walks from the header to vessel 3, turns its backwash valve, reads the gauge, walks back. 18 s.
static func _operator(S: Array) -> void:
	var at := Vector2(12.45, 3.3)
	var home := Vector2(11.0, 3.65)
	var turn_f := func(u: float) -> void:
		var turn := u * 4.0
		var a := turn * TAU
		person(S, at.x, at.y, -PI * 0.5, OPER, p_hands(3.6, -1.2 + cos(a), 3.0 + sin(a) * 1.1, 3.6, 1.2 + cos(a + PI), 3.0 - sin(a) * 1.1, 0.2, 0.7, "wheel", turn))
	var gauge_f := func(_u: float) -> void:
		person(S, at.x, at.y, -PI * 0.5, OPER, p_hands(0.6, -3.0, 0.6, 2.2, 1.0, 7.4, 0.0, -0.3))
	route(S, OPER, [{"walk": [home, Vector2(at.x, 3.65), at]}, {"w": 5.0, "f": turn_f}, {"w": 2.6, "f": gauge_f},
		{"walk": [at, Vector2(at.x, 3.65), home]}], WPH * WS, WS)


const VMOUTH := 15.56                      # east face of the near RO bank, x
const VY := 8.66                          # the vessel that is open, y
const VZ := 1.3
const EL_L := 0.375                       # membrane element: 1.5 m long, 0.3 m thick, everywhere
const TR := Vector3(16.17, 9.12, 0.98)     # west end of the free cradle on the trolley
const EL_OUT := 15.98                     # west end of the element when it lies on the roller stand


static func element(pt: Dictionary, x: float, y: float, z: float) -> void:
	cyh(pt, Vector3(x, y, z), Vector3(x + EL_L, y, z), 0.15, Color8(232, 230, 214), 10)
	for e in [0.0, EL_L - 0.018]:
		cyh(pt, Vector3(x + e, y, z), Vector3(x + e + 0.018, y, z), 0.17, Color8(60, 90, 160), 10)


## What stands at the change place whether or not the technician is there: the trolley, the roller stand.
static func _change_place(S: Array) -> void:
	var pt := M.part(S, 1)
	# trolley: 2 m long, two cradles, one spare element on it
	bx(pt, 16.1, 16.62, 9.04, 9.34, 0.68, 0.76, HIVIS)
	bx(pt, 16.1, 16.62, 9.04, 9.34, 0.2, 0.27, STEEL_D)
	for d in [Vector2(16.12, 9.05), Vector2(16.58, 9.05), Vector2(16.12, 9.31), Vector2(16.58, 9.31)]:
		bx(pt, d.x, d.x + 0.025, d.y, d.y + 0.025, 0.08, 0.76, STEEL_D)
		cz(pt, d.x + 0.012, d.y + 0.012, 0.0, 0.1, 0.08, HAZ_K, 6)
	for x in [16.22, 16.5]:
		for y in [TR.y, 9.27]:
			bx(pt, x - 0.015, x + 0.015, y - 0.05, y + 0.05, 0.76, 0.85, STEEL_D)
	element(pt, TR.x, 9.27, TR.z)
	# roller stand in line with the vessel
	for x in [16.03, 16.3]:
		rod(pt, Vector3(x, VY - 0.07, 0.0), Vector3(x, VY, 1.08), 0.05, HIVIS)
		rod(pt, Vector3(x, VY + 0.07, 0.0), Vector3(x, VY, 1.08), 0.05, HIVIS)
		bx(pt, x - 0.012, x + 0.012, VY - 0.05, VY + 0.05, 1.06, 1.13, STEEL_L)
	ln(pt, Vector3(16.03, VY, 0.35), Vector3(16.3, VY, 0.35), HIVIS)


## Membrane technician at the east end of the near RO bank (18 s): unlatches the end cap, draws one element out onto a
## roller stand, steps round behind it, carries it across to the trolley, hoses it down, carries it back, pushes it home.
## The element is one solid of fixed length that always lies east-west; the hands go to it.
static func _technician(S: Array) -> void:
	var home := Vector2(15.72, VY)
	var pulled := Vector2(EL_OUT + EL_L + 0.12, VY)
	var behind := Vector2(EL_OUT + EL_L * 0.5, VY - 0.14)
	var at_tr := Vector2(TR.x + EL_L * 0.5, TR.y - 0.14)
	var inside := VMOUTH - EL_L           # west end when home
	var both := func(x: float, y: float, yaw: float, c: Vector3, cr: float, le: float) -> Dictionary:
		var o := Vector3(0.09, 0, 0)
		return p_reach(x, y, yaw, c + o, c - o, cr, le)      # facing south: left hand east
	var cap := func(u: float) -> void:
		var a := u * TAU * 2.0
		var c := Vector3(VMOUTH + 0.04, VY, VZ)
		var o := Vector3(0.0, cos(a) * 0.035, sin(a) * 0.14)
		person(S, home.x, home.y, PI, TECH, p_reach(home.x, home.y, PI, c + o, c - o, 0.0, 0.4))
	var draw_ := func(u: float) -> void:      # stepping back east, a hand on the end of the element
		var xw := lerpf(inside, EL_OUT, u)
		var p := Vector2(lerpf(home.x, pulled.x, u), VY)
		var end := Vector3(xw + EL_L, VY, VZ)
		var po := p_reach(p.x, p.y, PI, end + Vector3(0, 0.03, 0), end + Vector3(0, -0.03, 0.05), 0.0, -0.3)
		po["walk"] = fposmod(-(p.x - home.x) * 4.0 / STRIDE, 1.0)
		person(S, p.x, p.y, PI, TECH, po)
		if not PROBE:
			element(M.part(S, 1), xw, VY, VZ)
	var on_stand := func(_x: float, _y: float, _yaw: float) -> void: element(M.part(S, 1), EL_OUT, VY, VZ)
	var held := func(x: float, y: float, back: bool, u: float, mv: float) -> void:   # u 0 = at the stand, 1 = in the cradle
		var c := Vector3(EL_OUT + EL_L * 0.5, VY, VZ).lerp(Vector3(TR.x + EL_L * 0.5, TR.y, TR.z), u)
		c.z += 0.2 * sin(PI * u)
		c.y = y + 0.14
		var po: Dictionary = both.call(x, y, PI * 0.5, c, 0.0, 0.3)
		if mv > 0.0:
			po["walk"] = fposmod((-1.0 if back else 1.0) * mv / STRIDE, 1.0)
		person(S, x, y, PI * 0.5, TECH, po)
		if not PROBE:
			element(M.part(S, 1), c.x - EL_L * 0.5, c.y, c.z)
	var over := func(u: float) -> void:
		held.call(lerpf(behind.x, at_tr.x, u), lerpf(behind.y, at_tr.y, u), false, u, u * behind.distance_to(at_tr) * 4.0)
	var back_ := func(u: float) -> void:
		held.call(lerpf(at_tr.x, behind.x, u), lerpf(at_tr.y, behind.y, u), true, 1.0 - u, maxf(0.001, u * behind.distance_to(at_tr) * 4.0))
	var hose := func(u: float) -> void:
		var h := sin(u * TAU * 2.0)
		var tip := Vector3(at_tr.x + 0.12 * h, at_tr.y + 0.09, 1.3)
		person(S, at_tr.x, at_tr.y, PI * 0.5, TECH, p_reach(at_tr.x, at_tr.y, PI * 0.5, tip + Vector3(0.05, -0.04, -0.1), tip, 0.0, 0.4))
		if PROBE:
			return
		var q := M.part(S, 2)
		element(q, TR.x, TR.y, TR.z)
		rod(q, tip, tip + Vector3(0.0, 0.025, -0.05), 0.05, HAZ_K)
		var last := tip
		for i in 5:   # hose back to the reel on the trolley's end
			var p := tip.lerp(Vector3(16.6, 9.02, 0.7), (i + 1) / 5.0) - Vector3(0, 0, 0.25 * sin(PI * (i + 1) / 5.0))
			ln(q, last, p, Color8(40, 90, 170))
			last = p
		for i in 7:
			var f := fposmod(u * 14.0 + i / 7.0, 1.0)
			bx(q, tip.x - 0.01 + 0.012 * (i % 3), tip.x + 0.012 * (i % 3), tip.y + 0.02 + 0.03 * f, tip.y + 0.03 + 0.03 * f, 1.25 - 0.2 * f, 1.33 - 0.2 * f, Color8(150, 205, 245))
	var rest := func(at: Vector2, yaw: float, u: float) -> void:   # let go / take hold at the stand
		var c := Vector3(EL_OUT + EL_L * 0.5, VY, VZ)
		person(S, at.x, at.y, yaw, TECH, both.call(at.x, at.y, yaw, c + Vector3(0, 0, 0.1 * (1.0 - u)), 0.0, 0.3))
		on_stand.call(0.0, 0.0, 0.0)
	var push := func(u: float) -> void:
		var xw := lerpf(EL_OUT, inside, u)
		var p := Vector2(lerpf(pulled.x, home.x, u), VY)
		var end := Vector3(xw + EL_L, VY, VZ)
		var po := p_reach(p.x, p.y, PI, end + Vector3(0, 0.03, 0), end + Vector3(0, -0.03, 0.05), 0.0, 0.6)
		po["walk"] = fposmod((pulled.x - p.x) * 4.0 / STRIDE, 1.0)
		person(S, p.x, p.y, PI, TECH, po)
		if not PROBE and u < 0.99:
			element(M.part(S, 1), xw, VY, VZ)
	var pull_s := (pulled.x - home.x) * 4.0 / 1.1
	var side := Vector2(pulled.x, behind.y)
	var over_s := behind.distance_to(at_tr) * 4.0 / 0.9
	route(S, TECH, [{"w": 1.4, "f": cap}, {"sec": pull_s, "f": draw_},
		{"walk": [pulled, side, behind], "carry": on_stand}, {"w": 0.5, "f": func(u: float) -> void: rest.call(behind, PI * 0.5, u)},
		{"sec": over_s, "f": over}, {"w": 2.6, "f": hose}, {"sec": over_s, "f": back_},
		{"w": 0.5, "f": func(u: float) -> void: rest.call(behind, PI * 0.5, 1.0 - u)}, {"walk": [behind, side, pulled], "carry": on_stand},
		{"sec": pull_s, "f": push}], WPH * WS, WS)


## Water chemist: fills a bottle at the sample tap of the clean tank, walks to the bench, holds it to the light, logs it, walks back. 18 s.
static func _chemist(S: Array) -> void:
	var tap := Vector2(7.78, 11.62)
	var mid := Vector2(8.3, 12.35)
	var bench := Vector2(9.55, 12.45)
	var fill := func(u: float) -> void:   # bottle under the running tap, the other hand on the knob
		var b := Vector3(TAP.x + 0.12, TAP.y, 1.0)
		person(S, tap.x, tap.y, PI, CHEM, p_reach(tap.x, tap.y, PI, Vector3(TAP.x + 0.07, TAP.y + 0.02, 1.48), b, 0.0, 0.7, "bottle"))
		if u > 0.15 and u < 0.85 and not PROBE:
			for dx in [0.0, 0.012]:
				ln(M.part(S, 2), Vector3(TAP.x + 0.12 + dx, TAP.y + 0.02, 1.24), Vector3(TAP.x + 0.12 + dx, TAP.y + 0.02, 0.7), Color8(150, 210, 250))
	var light := func(u: float) -> void:
		person(S, bench.x, bench.y, PI * 0.5, CHEM, p_hands(1.0, -2.6, 0.8, 2.8, 1.0, 7.6 + 0.3 * sin(u * TAU * 2.0), 0.0, -0.2, "bottle"))
	var note := func(u: float) -> void:
		person(S, bench.x, bench.y, PI * 0.5, CHEM, p_hands(2.4, -0.8, 2.8, 2.6, 1.0, 2.8 + 0.4 * sin(u * TAU * 5.0), 0.0, 0.4, "tablet"))
	route(S, CHEM, [{"w": 2.0, "f": fill}, {"walk": [tap, mid, bench], "prop": "bottle"}, {"w": 1.6, "f": light},
		{"w": 1.8, "f": note}, {"walk": [bench, mid, tap], "prop": "bottle"}], WPH * WS, WS)


static func _state(S: Array) -> void:
	if LSTATE == "nocrew":
		empty_posts(S, POSTS)
	if LSTATE == "damaged":
		scorch(S, 16.2, 3.6, 4.0)
		scorch(S, 12.0, 11.8, 3.0)
		puddle(S, 16.2, 4.0, 1.8, 0.9)
		puddle(S, 12.2, 9.9, 1.0, 0.7)
		spray(S, 16.85, 2.8, 3.4, PERM, -0.9, 0.9)
		spray(S, 12.45, 9.9, 3.9, PERM, -0.8, 0.4)
		smoke(S, 17.3, 10.9, 1.8)
		flames(S, 18.6, 10.9, 1.3)
		flames(S, 14.2, 13.5, 2.3, 0.8)
		smoke(S, 14.2, 13.5, 3.0)
		var pt := M.part(S, 1)
		cyh(pt, Vector3(16.3, 3.3, 0.2), Vector3(18.0, 4.3, 0.2), 0.34, CWHITE)   # a UF housing blown off its rack
	if LSTATE == "input":
		puddle(S, 7.4, 3.6, 0.3, 0.2, Color(0.35, 0.28, 0.15, 0.6))


static func _labels_life() -> void:
	if BSTAGE < 4:
		return
	mark(1, 7.4, 2.2, 6.0, "RAW WATER TANKS 170 + 140 M3 - BOREHOLE HEAD BEHIND THE NORTH GATE")
	mark(2, 12.0, 1.8, 4.8, "MULTIMEDIA FILTERS (SAND + CARBON) - BACKWASH VALVES")
	mark(3, 15.4, 2.4, 3.2, "5 MICRON CARTRIDGE HOUSINGS")
	mark(4, 18.1, 1.7, 4.6, "ULTRAFILTRATION RACK - 8 HOUSINGS")
	mark(5, 18.6, 10.9, 2.6, "HIGH-PRESSURE PUMPS")
	mark(6, 14.0, 9.6, 3.8, "REVERSE OSMOSIS - 2 BANKS OF 12 VESSELS")
	mark(7, 9.9, 11.0, 2.6, "UV REACTOR + MINERAL DOSING")
	mark(8, 6.0, 10.5, 7.0, "CLEAN WATER TANK 550 M3 - ITS GAUGE IS THE STOCK")
	mark(9, 5.6, 13.0, 2.0, "DISTRIBUTION PUMPS TO THE BUNKER RISER")
	mark(10, 19.0, 12.9, 0.4, "BRINE SUMP AND DRAIN")
	mark(11, 13.7, 13.6, 2.6, "MOTOR CONTROL CENTRE")
	mark(12, 11.5, 13.0, 2.2, "CONTROL DESK")
	mark(13, 7.8, 13.4, 1.8, "BUNDED DOSING TOTES + SAFETY SHOWER")
	mark(14, 16.6, 4.1, 2.6, "CLEAN-IN-PLACE SKID FOR THE MEMBRANES")
	mark(15, 10.7, 8.0, 2.2, "REFILL STORE: SAND AND CARBON BIG BAGS, BOXED ELEMENTS, PALLET TRUCK")
	mark(16, 9.0, 6.05, 0.3, "LIFT LANE TO THE EAST DOOR - PAINTED, KEPT CLEAR")


## Pump fitter: a hand on the end bell of each high-pressure pump motor, then reads the gauge; walks along the open side
## of the pumps, where nothing hides them. 18 s.
static func _fitter(S: Array) -> void:
	var a := Vector2(17.78, 8.72)
	var b := Vector2(17.78, 10.82)
	var steps: Array = []
	for pair in [[a, b], [b, a]]:
		var here: Vector2 = pair[0]
		var feel := func(u: float) -> void:
			var m := Vector3(18.06, here.y - 0.1, 1.15 + 0.05 * sin(u * TAU * 3.0))
			person(S, here.x, here.y, 0.0, TECH, p_reach(here.x, here.y, 0.0, m, m + Vector3(0.0, 0.12, -0.25), 0.35, 1.4))
		var read := func(u: float) -> void:
			person(S, here.x, here.y, PI * 0.25, TECH, p_hands(2.4, -0.8, 3.0, 2.6, 0.8, 3.0 + 0.4 * sin(u * TAU * 4.0), 0.0, 0.3, "tablet"))
		steps.append({"w": 1.2, "f": feel})
		steps.append({"w": 1.0, "f": read})
		steps.append({"walk": [here, pair[1]]})
	route(S, TECH, steps, WPH * WS, WS)


## Control room operator at the desk (9 s): types; turns to the camera with the radio at the ear; types; turns side on and
## points down the hall with a straight arm.
static func _controller(S: Array) -> void:
	turned(func(t: float) -> void: _controller_step(S, fposmod(t / 9.0, 1.0)), WPH * WS)


static func _controller_step(S: Array, u: float) -> void:
	var at := CTRL
	var edge := Vector3(at.x, 13.13, 0.9)      # the desk's near edge
	if u < 0.2 or (u >= 0.5 and u < 0.68):
		var k := sin(u * TAU * 14.0)
		person(S, at.x, at.y, -PI * 0.5, OPER, p_reach(at.x, at.y, -PI * 0.5, edge + Vector3(-0.045, 0, 0.09 * maxf(0.0, k)), edge + Vector3(0.045, 0, 0.09 * maxf(0.0, -k)), 0.35, 0.5))
	elif u < 0.5:
		var r := ss(0.22, 0.27, u) - ss(0.45, 0.5, u)
		person(S, at.x, at.y, PI * 0.25, OPER, p_hands(1.4 + 1.6 * r * (0.5 + 0.5 * sin(u * TAU * 12.0)), -3.2, 1.0 + 2.0 * r, lerpf(2.0, 0.9, r), 2.9, lerpf(1.6, 6.6, r), 0.35, 0.0, "radio"))
	else:
		var p := ss(0.7, 0.76, u) - ss(0.93, 1.0, u)
		person(S, at.x, at.y, -PI * 0.25, OPER, p_hands(0.8, -2.8, 0.8, lerpf(1.0, 6.4, p), 1.8, lerpf(0.8, 5.0 + 0.3 * sin(u * TAU * 10.0), p), 0.35, 0.3 * p))
