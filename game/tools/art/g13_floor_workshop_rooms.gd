extends "res://tools/art/g13_floor_workshop.gd"
## G13 UNDERSTRIKE - VEHICLE WORKSHOP WITH ITS SEVEN BACK SHOPS LAID OPEN (roof off; layout v1, approved 2026-12-11:
## docs/g13/workshop/layout_workshop_v1.json). The live workshop hall and all its loops, plus, in plan position
## (tiles = layout metres / 4; rooms 12 m behind the walls, corridors through the rim):
##   NORTH  wash-water plant (separator, settling tanks, sand filter, pumps)   POL store (bunded bulk tanks, waste oil,
##          pump skid feeding the bay reels, drums)   weld + fabrication (plasma table, welding bays, press brake)
##          battery shop (charger racks, hydrogen fan, cart run)
##   WEST   compressor room (duty / standby screw compressors, dryer, receivers)   paint + blast booth (MB-01 Wraith
##          being sprayed, floor grates, ceiling filters)   electronics + calibration (benches, racks, a sensor turret
##          on its test stand)
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop_rooms --frames=0-31 --out=<abs dir>
const W0 = preload("res://tools/art/g13_floor_workshop.gd")
const NCUT := [5.5, 21.0, -8.0, -1.0]     # the north cut (rooms end at x 19: 2 tiles more keep the raised rim off them)
const WCUT := [-9.0, -1.0, 0.0, 14.5]     # the west cut (rooms end at y 12.5)
const ROCKF := Color8(58, 54, 50)
const WASH := [6.0, 8.5, -6.0, -3.0]
const POL := [9.0, 11.5, -7.0, -3.0]
const WELD := [12.0, 15.5, -7.0, -3.0]
const BATT := [16.0, 19.0, -6.0, -3.0]
const COMP := [-7.0, -3.0, 0.5, 3.5]
const BOOTH := [-8.5, -3.0, 4.5, 8.5]
const ELEC := [-7.0, -3.0, 9.5, 12.5]
const WRAITH := Vector2(-5.75, 6.5)
const TECH := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(226, 228, 222),
	"plate": Color8(70, 84, 104), "helm": Color8(90, 70, 50), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(70, 84, 104)}   # electronics tech: light ESD coat


static func spec() -> Dictionary:
	var s: Dictionary = W0.spec()
	s.name = "VEHICLE WORKSHOP - BACK SHOPS LAID OPEN"
	s.file = "floor_workshop_rooms"
	s.sub = "THE LIVE WORKSHOP WITH ITS SEVEN BACK SHOPS LAID OPEN: WASH WATER, POL, WELD + FABRICATION, BATTERIES, COMPRESSORS, BOOTH + BLAST, ELECTRONICS - 4 M TILE"
	s.tubes = [   # door peeks first (they only show in their own door openings), the two cuts last
		{"kind": "room", "axis": "n", "rect": [7.0, 8.0, -3.0, -1.0], "gate": [7, 8], "hd": 4.0, "build": _cor_n},
		{"kind": "room", "axis": "n", "rect": [10.0, 11.0, -3.0, -1.0], "gate": [10, 11], "hd": 4.0, "build": _cor_n},
		{"kind": "room", "axis": "n", "rect": [17.0, 18.0, -3.0, -1.0], "gate": [17, 18], "hd": 4.0, "build": _cor_n},
		{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 1.0, 3.0], "gate": [1, 3], "hd": 4.0, "build": _cor_w},
		{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 10.0, 12.0], "gate": [10, 12], "hd": 4.0, "build": _cor_w},
		{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [13, 14], "deep": false, "build": _north},
		{"kind": "shaft", "axis": "w", "rect": WCUT, "gate": [6, 8], "deep": false, "build": _west},
	]
	s.closeups = [
		{"at": [13.7, -5.2, 1.2], "size": [430, 260], "frame": 9, "title": "WELD + FABRICATION - PLASMA TABLE, WELDING BAYS, PRESS BRAKE"},
		{"at": [10.2, -5.2, 1.6], "size": [430, 260], "frame": 5, "title": "POL STORE - BUNDED BULK TANKS FEED THE BAY REELS"},
		{"at": [7.2, -4.6, 1.4], "size": [430, 260], "frame": 13, "title": "WASH WATER PLANT - SEPARATOR, SETTLING, SAND FILTER"},
		{"at": [17.5, -4.6, 1.2], "size": [430, 260], "frame": 20, "title": "BATTERY SHOP - CHARGER RACKS, HYDROGEN FAN, CART"},
		{"at": [-5.8, 6.5, 1.4], "size": [430, 260], "frame": 17, "title": "BOOTH + BLAST BOOTH - MB-01 WRAITH BEING SPRAYED"},
		{"at": [-5.0, 11.0, 1.2], "size": [430, 260], "frame": 24, "title": "ELECTRONICS + CALIBRATION - BENCHES, SENSOR ON ITS STAND"},
		{"at": [-5.0, 2.0, 1.4], "size": [430, 260], "frame": 3, "title": "COMPRESSOR ROOM - DUTY + STANDBY, DRYER, RECEIVERS"},
	]
	s.strip = [
		{"frame": 3, "text": "WASH WATER: SEPARATED, SETTLED, FILTERED, BACK TO THE GANTRY", "at": [7.2, -4.6, 1.2]},
		{"frame": 7, "text": "THE POL PUMPS FEED OIL, GREASE AND COOLANT TO THE BAY REELS", "at": [10.9, -4.7, 1.2]},
		{"frame": 11, "text": "THE PLASMA TABLE CUTS A NEW ARMOUR PLATE", "at": [13.0, -6.3, 1.2]},
		{"frame": 15, "text": "WELDERS JOIN BRACKETS BEHIND THEIR SCREENS", "at": [14.8, -5.6, 1.2]},
		{"frame": 19, "text": "A CHARGED BATTERY GOES OUT ON THE CART", "at": [17.4, -4.0, 1.0]},
		{"frame": 23, "text": "THE PAINTERS SPRAY THE WRAITH IN THE BOOTH", "at": [-5.8, 6.5, 1.4]},
		{"frame": 27, "text": "A SENSOR TURRET IS CALIBRATED ON ITS STAND", "at": [-5.0, 11.6, 1.2]},
		{"frame": 31, "text": "SCREW COMPRESSOR ON DUTY, THE SPARE STANDS BY", "at": [-6.0, 1.2, 1.2]},
	]
	s.strip_at = [6.0, -2.0, 1.0]
	return s


static func wally(pt: Dictionary, x: float, y0: float, y1: float, gaps := [], h := 1.1) -> void:
	var a = y0
	var segs: Array = []
	for g in gaps:
		if g[0] > a:
			segs.append(Vector2(a, g[0]))
		a = g[1]
	if a < y1:
		segs.append(Vector2(a, y1))
	for sg in segs:
		bx(pt, x - 0.03, x + 0.03, sg.x, sg.y, 0.0, h, Color8(206, 210, 206))


static func wallxh(pt: Dictionary, y: float, x0: float, x1: float, gaps := [], h := 1.1) -> void:
	var a = x0
	var segs: Array = []
	for g in gaps:
		if g[0] > a:
			segs.append(Vector2(a, g[0]))
		a = g[1]
	if a < x1:
		segs.append(Vector2(a, x1))
	for sg in segs:
		bx(pt, sg.x, sg.y, y - 0.03, y + 0.03, 0.0, h, Color8(206, 210, 206))


static func room_walls(pt: Dictionary, r: Array, door_axis: String, d0: float, d1: float) -> void:
	# low walls round a room; its door on the south side (north rooms) or the east side (west rooms)
	wallxh(pt, r[2], r[0], r[1])
	wally(pt, r[0], r[2], r[3])
	if door_axis == "s":
		wallxh(pt, r[3], r[0], r[1], [[d0, d1]])
		wally(pt, r[1], r[2], r[3])
	else:
		wallxh(pt, r[3], r[0], r[1])
		wally(pt, r[1], r[2], r[3], [[d0, d1]])


static func _cor_n(S: Array, t: Dictionary) -> void:
	var pt = M.part(S, 0)
	var r: Array = t.rect
	bx(pt, r[0], r[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))


static func _cor_w(S: Array, t: Dictionary) -> void:
	var pt = M.part(S, 0)
	var r: Array = t.rect
	bx(pt, -3.0, -1.0, r[2], r[3], -0.02, 0.0, Color8(150, 156, 160))


# ================================================================== north cut
static func _north(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, NCUT[0], NCUT[1], NCUT[2], NCUT[3], -0.03, -0.01, ROCKF)
	for c in [[7.0, 8.0], [10.0, 11.0], [13.0, 14.0], [17.0, 18.0]]:   # corridors through to the hall
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
		wally(pt, c[0], -3.0, -1.0, [], 0.0)
		wally(pt, c[1], -3.0, -1.0, [], 0.0)
	_wash_plant(S, pt)
	_pol(S, pt)
	_weld(S, pt)
	_battery(S, pt)


static func _wash_plant(S: Array, pt: Dictionary) -> void:
	var r = WASH
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(112, 118, 120))
	room_walls(pt, r, "s", 7.0, 8.0)
	bx(pt, 6.2, 7.4, -5.8, -5.1, 0.0, 1.6, Color8(150, 156, 160))   # oil-water separator
	for hx in [6.4, 6.8, 7.2]:
		bx(pt, hx - 0.1, hx + 0.1, -5.6, -5.3, 1.6, 1.65, STEEL_D)
	cz(pt, 7.9, -5.3, 0.0, 2.8, 2.0, Color8(180, 186, 190), 16)   # settling tanks
	cz(pt, 7.9, -4.2, 0.0, 2.4, 1.6, Color8(180, 186, 190), 16)
	cz(pt, 6.5, -4.2, 0.0, 2.2, 0.9, Color8(120, 150, 170), 12)   # sand filter
	for px in [6.35, 6.8]:   # recycle pumps (alternate) and the sludge skip
		bx(pt, px - 0.15, px + 0.15, -3.55, -3.3, 0.0, 0.6, Color8(60, 120, 200))
		lamp(pt, px, -3.29, 0.65, running() and (px < 6.5) == (PH < 0.5))
	bx(pt, 7.15, 7.55, -3.75, -3.35, 0.0, 0.9, Color8(120, 90, 60))
	rod(pt, Vector3(6.5, -4.2, 2.2), Vector3(6.5, -4.2, 2.6), 0.06, Color8(70, 130, 210))
	ln(pt, Vector3(6.5, -4.2, 2.6), Vector3(7.5, -2.0, 2.6), Color8(70, 130, 210))
	for k in (4 if running() else 0):   # clean water heading back to the gantry
		var u = fposmod(PH * 4.0 + k * 0.25, 1.0)
		var p = Vector3(6.5, -4.2, 2.62).lerp(Vector3(7.5, -2.0, 2.62), u)
		ln(pt, p, p + Vector3(0.1, 0.2, 0.0), Color8(200, 230, 255))
	if running():
		fig(S, WORKER, 6.9, -4.7, 4, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")


static func _pol(S: Array, pt: Dictionary) -> void:
	var r = POL
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(110, 104, 92))
	room_walls(pt, r, "s", 10.0, 11.0)
	for e in [[9.15, -6.9, 11.35, -6.9], [9.15, -5.1, 11.35, -5.1]]:   # bund kerb round the bulk tanks
		bx(pt, e[0], e[2], e[1] - 0.03, e[1] + 0.03, 0.0, 0.4, YEL)
	bx(pt, 9.12, 9.18, -6.9, -5.1, 0.0, 0.4, YEL)
	bx(pt, 11.32, 11.38, -6.9, -5.1, 0.0, 0.4, YEL)
	var tc = [Color8(200, 160, 40), Color8(200, 60, 50), Color8(80, 170, 90)]
	for i in 3:
		var tx = 9.6 + i * 0.65
		cz(pt, tx, -6.0, 0.0, 3.0, 1.1, Color8(170, 170, 166), 14)
		cz(pt, tx, -6.0, 2.2, 2.5, 1.12, tc[i], 14)
		rod(pt, Vector3(tx, -6.0, 3.0), Vector3(tx, -6.0, 4.0), 0.05, tc[i])
		ln(pt, Vector3(tx, -6.0, 4.0), Vector3(10.9, -4.7, 4.0), tc[i])
	bx(pt, 9.3, 10.4, -5.0, -4.6, 0.3, 1.5, Color8(40, 40, 40))   # waste-oil tank on saddles
	for sx in [9.45, 10.25]:
		bx(pt, sx - 0.05, sx + 0.05, -5.0, -4.6, 0.0, 0.3, STEEL_D)
	bx(pt, 10.6, 11.3, -4.9, -4.5, 0.0, 0.7, Color8(60, 100, 160))   # pump skid
	for k in 3:
		var on = running() and (k + int(PH * 6.0)) % 3 != 0
		lamp(pt, 10.75 + k * 0.22, -4.49, 0.75, on)
	rod(pt, Vector3(10.9, -4.7, 0.7), Vector3(10.9, -4.7, 4.0), 0.06, STEEL_L)
	ln(pt, Vector3(10.9, -4.7, 4.0), Vector3(10.9, -1.0, 4.0), STEEL_L)   # to the bay reels
	for d in 6:   # drum racks by the door
		cz(pt, 9.3 + (d % 3) * 0.2, -3.6 - (d / 3) * 0.25, 0.0, 0.9, 0.3, Color8(60, 90, 150), 10)
	if running():
		fig(S, WORKER, 10.6, -4.2, 4, "act_0" if int(PH * 32.0 + 3.0) % 8 < 3 else "idle")
	if STATE == "emergency":   # foam deluge over the bulk tanks
		for k in 10:
			glow(pt, Vector3(9.3 + 1.9 * fposmod(k * 0.37 + PH, 1.0), -6.6 + 1.3 * (0.5 + 0.5 * sin(TAU * (k * 0.61 + PH))), 0.6 + 0.25 * (k % 5)), 1.0, Color(0.95, 0.95, 0.9, 0.35))
	if STATE == "shutdown":
		bx(pt, 10.6, 10.75, -4.47, -4.44, 0.3, 0.6, RED)   # pump skid locked out


static func _weld(S: Array, pt: Dictionary) -> void:
	var r = WELD
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(96, 98, 100))
	room_walls(pt, r, "s", 13.0, 14.0)
	# plasma table, its gantry travelling the plate, the torch spark
	bx(pt, 12.3, 14.0, -6.8, -5.8, 0.0, 0.85, Color8(70, 70, 70))
	bx(pt, 12.35, 13.95, -6.75, -5.85, 0.85, 0.88, Color8(150, 150, 146))   # plate
	var gx = 12.45 + 1.4 * (0.5 - 0.5 * cos(TAU * PH)) if running() else 12.45
	for gy in [-6.85, -5.75]:
		bx(pt, gx - 0.05, gx + 0.05, gy - 0.03, gy + 0.03, 0.85, 1.6, Color8(220, 170, 40))
	bx(pt, gx - 0.06, gx + 0.06, -6.85, -5.75, 1.6, 1.7, Color8(220, 170, 40))
	var ty = -6.3 + 0.35 * sin(TAU * PH * 2.0)
	rod(pt, Vector3(gx, ty, 1.0), Vector3(gx, ty, 1.6), 0.03, STEEL_D)
	if running():
		glow(pt, Vector3(gx, ty, 0.92), 0.4, Color(0.7, 0.85, 1.0, 0.6 if int(PH * 64.0) % 2 == 0 else 0.35))
	# two welding bays behind red screens, fume arms, arc flashes
	for by in [-6.8, -5.4]:
		bx(pt, 14.15, 14.2, by, by + 1.2, 0.0, 1.9, Color8(180, 50, 40))
		bx(pt, 14.2, 15.45, by + 1.17, by + 1.2, 0.0, 1.9, Color8(180, 50, 40))
		bx(pt, 14.6, 15.2, by + 0.2, by + 0.6, 0.0, 0.85, Color8(80, 80, 80))   # weld table
		ln(pt, Vector3(15.4, by + 0.1, 2.6), Vector3(15.0, by + 0.4, 1.4), Color8(220, 170, 40))
		var arc = running() and int(PH * 64.0 + by * 3.0) % 3 != 0
		if running():
			fig(S, MECH, 14.9, by + 0.85, 0, "act_0" if arc else "idle")
		if arc:
			glow(pt, Vector3(14.9, by + 0.45, 1.0), 0.5, Color(0.75, 0.85, 1.0, 0.6))
	# press brake (ram strokes) and the plate rack by the door
	bx(pt, 12.3, 13.6, -4.6, -4.2, 0.0, 1.0, STEEL_D)
	bx(pt, 12.3, 12.4, -4.6, -4.2, 1.0, 2.4, STEEL_D)
	bx(pt, 13.5, 13.6, -4.6, -4.2, 1.0, 2.4, STEEL_D)
	var ram = 1.9 - 0.6 * maxf(0.0, sin(TAU * PH * 3.0)) if running() else 1.9
	bx(pt, 12.45, 13.45, -4.45, -4.35, ram, 2.3, Color8(200, 200, 196))
	bx(pt, 14.6, 15.4, -3.9, -3.25, 0.0, 1.6, Color8(120, 90, 60))
	if running():
		fig(S, MECH, 12.95, -3.85, 4, "act_0" if sin(TAU * PH * 3.0) > 0.3 else "idle")
	if STATE == "shutdown":
		bx(pt, 15.3, 15.45, -6.0, -5.95, 1.0, 1.3, RED)   # gas manifold closed and tagged


static func _battery(S: Array, pt: Dictionary) -> void:
	var r = BATT
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(100, 106, 110))
	room_walls(pt, r, "s", 17.0, 18.0)
	for i in 3:   # charger racks with batteries, charge LEDs
		var rx = 16.3 + i * 0.85
		bx(pt, rx, rx + 0.7, -5.8, -5.4, 0.0, 1.8, Color8(60, 66, 72))
		for lv in 3:
			bx(pt, rx + 0.05, rx + 0.65, -5.78, -5.42, 0.2 + lv * 0.55, 0.5 + lv * 0.55, Color8(40, 40, 40))
			var lc = Color8(110, 220, 120) if (i + lv + int(PH * 8.0)) % 4 != 0 else Color8(240, 170, 40)
			cz(pt, rx + 0.6, -5.39, 0.35 + lv * 0.55, 0.42 + lv * 0.55, 0.04, lc, 6)
	# hydrogen extraction fan high on the back wall (always running)
	bx(pt, 17.2, 17.8, -5.98, -5.9, 3.8, 4.4, Color8(150, 156, 160))
	var a = TAU * PH * 8.0
	for bl in 3:
		ln(pt, Vector3(17.5, -5.89, 4.1), Vector3(17.5 + 0.25 * cos(a + TAU * bl / 3.0), -5.89, 4.1 + 0.25 * sin(a + TAU * bl / 3.0)), Color8(30, 30, 30), Vector3(0, 1, 0))
	# eyewash and acid spill kit, the battery cart run: rack -> door .10-.40, back .60-.90
	rod(pt, Vector3(16.15, -3.5, 0.0), Vector3(16.15, -3.5, 1.1), 0.05, Color8(60, 170, 80))
	cz(pt, 16.15, -3.5, 1.1, 1.15, 0.15, YEL, 8)
	bx(pt, 18.5, 18.85, -3.6, -3.25, 0.0, 0.9, YEL)
	var u = float(trk([[0.0, 0.0], [0.1, 0.0], [0.4, 1.0], [0.6, 1.0], [0.9, 0.0], [1.0, 0.0]])) if running() else 0.0
	var cp = Vector2(17.0, -4.95).lerp(Vector2(17.5, -3.6), u)
	bx(pt, cp.x - 0.2, cp.x + 0.2, cp.y - 0.12, cp.y + 0.12, 0.1, 0.6, Color8(200, 60, 50))
	bx(pt, cp.x - 0.15, cp.x + 0.15, cp.y - 0.1, cp.y + 0.1, 0.6, 0.95, Color8(40, 40, 40))
	var moving = running() and ((PH >= 0.1 and PH < 0.4) or (PH >= 0.6 and PH < 0.9))
	if running():
		fig(S, MECH, cp.x + 0.3, cp.y + 0.05, 5 if u < 0.5 else 1, ("walk_%d" % (int(PH * 64.0) % 6)) if moving else "idle")


# ================================================================== west cut
static func _west(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, WCUT[0], WCUT[1], WCUT[2], WCUT[3], -0.03, -0.01, ROCKF)
	for c in [[1.0, 3.0], [6.0, 8.0], [10.0, 12.0]]:
		bx(pt, -3.0, -1.0, c[0], c[1], -0.02, 0.0, Color8(150, 156, 160))
		wallxh(pt, c[0], -3.0, -1.0, [], 0.0)
		wallxh(pt, c[1], -3.0, -1.0, [], 0.0)
	_compressors(S, pt)
	_paint_booth(S, pt)
	_electronics(S, pt)


static func _compressors(S: Array, pt: Dictionary) -> void:
	var r = COMP
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(100, 104, 100))
	room_walls(pt, r, "e", 1.0, 3.0)
	for c in [[0.8, 1.6, true], [2.2, 3.0, false]]:   # duty + standby screw compressors (fan on top)
		bx(pt, -6.6, -5.4, c[0], c[1], 0.0, 1.8, Color8(60, 110, 170))
		var fa = TAU * PH * 10.0 if c[2] and STATE != "shutdown" else 0.0
		for bl in 3:
			ln(pt, Vector3(-6.0, (c[0] + c[1]) * 0.5, 1.81), Vector3(-6.0 + 0.2 * cos(fa + TAU * bl / 3.0), (c[0] + c[1]) * 0.5 + 0.2 * sin(fa + TAU * bl / 3.0), 1.81), Color8(30, 30, 30))
		lamp(pt, -5.35, (c[0] + c[1]) * 0.5, 1.5, c[2] and STATE != "shutdown")
	bx(pt, -4.9, -4.3, 0.8, 1.6, 0.0, 2.0, Color8(200, 204, 206))   # refrigerated dryer
	cz(pt, -4.6, 2.9, 0.0, 3.0, 0.8, Color8(190, 70, 60), 12)        # receiver
	bx(pt, -4.0, -3.6, 0.7, 1.0, 0.0, 1.6, Color8(150, 156, 160))   # filter set
	rod(pt, Vector3(-3.8, 0.85, 1.6), Vector3(-3.8, 0.85, 3.6), 0.07, STEEL_L)
	ln(pt, Vector3(-3.8, 0.85, 3.6), Vector3(-1.0, 2.0, 3.6), STEEL_L)   # air main to the hall
	if STATE != "emergency":   # shutdown: the tech locks the compressors out
		fig(S, WORKER, -4.4, 2.0, 2, "act_0" if STATE == "shutdown" or int(PH * 32.0) % 6 < 2 else "idle")
	if STATE == "shutdown":
		bx(pt, -5.38, -5.34, 1.0, 1.3, 0.8, 1.2, RED)


static func _paint_booth(S: Array, pt: Dictionary) -> void:
	var r = BOOTH
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(90, 92, 98))
	room_walls(pt, r, "e", 6.0, 8.0)
	for k in 9:   # floor exhaust grates
		bx(pt, -8.2 + k * 0.6, -7.9 + k * 0.6, 5.0, 8.0, 0.0, 0.005, Color8(50, 54, 56))
	bx(pt, -8.28, -8.12, 5.0, 8.0, 0.0, 1.0, Color8(230, 226, 210))   # exhaust filter bank at the far end (the door end stays open)
	veh(S, "mb01", WRAITH, PI)
	# two painters with spray guns working down each side; the mist follows the gun
	var a = TAU * PH
	var p1 = Vector2(-6.6 + 1.6 * (0.5 - 0.5 * cos(a)), 7.05)
	var p2 = Vector2(-4.9 - 1.6 * (0.5 - 0.5 * cos(a)), 5.95)
	if not running():
		return
	fig(S, WORKER, p1.x, p1.y, 0, "act_0")
	fig(S, WORKER, p2.x, p2.y, 4, "act_0")
	for p in [[p1, -0.35], [p2, 0.35]]:
		var q: Vector2 = p[0]
		glow(pt, Vector3(q.x, q.y + float(p[1]), 1.4), 0.9, Color(0.45, 0.5, 0.35, 0.35 + 0.1 * sin(TAU * PH * 8.0)))


static func _electronics(S: Array, pt: Dictionary) -> void:
	var r = ELEC
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(120, 110, 96))
	room_walls(pt, r, "e", 10.0, 12.0)
	for bxx in [-6.6, -5.4, -4.2]:   # ESD benches with scopes; traces sweep
		bx(pt, bxx - 0.45, bxx + 0.45, 9.65, 9.95, 0.85, 0.9, Color8(70, 110, 160))
		bx(pt, bxx - 0.45, bxx + 0.45, 9.65, 9.95, 0.0, 0.85, Color8(150, 140, 120))
		bx(pt, bxx - 0.2, bxx + 0.2, 9.65, 9.75, 0.9, 1.3, Color8(40, 44, 48))
		for sg in 5:
			var u0 = sg / 5.0
			var u1 = (sg + 1) / 5.0
			ln(pt, Vector3(bxx - 0.18 + 0.36 * u0, 9.751, 1.1 + 0.08 * sin(TAU * (u0 * 2.0 + PH * 4.0))),
				Vector3(bxx - 0.18 + 0.36 * u1, 9.751, 1.1 + 0.08 * sin(TAU * (u1 * 2.0 + PH * 4.0))), Color8(120, 240, 160), Vector3(0, 1, 0))
	bx(pt, -6.9, -6.5, 10.5, 12.3, 0.0, 2.0, Color8(60, 66, 72))   # calibration racks
	for k in 6:
		cz(pt, -6.49, 10.7 + k * 0.28, 1.6, 1.65, 0.04, Color8(110, 220, 120) if (k + int(PH * 8.0)) % 5 != 0 else Color8(240, 170, 40), 6)
	# sensor turret on its test stand, slewing through its calibration arc
	cz(pt, -5.0, 11.6, 0.0, 0.9, 0.5, STEEL_D, 10)
	var yaw = 0.8 * sin(TAU * PH) if running() else 0.0
	var tip = Vector3(-5.0 + 0.3 * cos(yaw), 11.6 + 0.3 * sin(yaw), 1.2)
	bx(pt, -5.12, -4.88, 11.48, 11.72, 0.9, 1.25, Color8(90, 100, 80))
	ln(pt, Vector3(-5.0, 11.6, 1.15), tip, Color8(40, 44, 48))
	if running():
		fig(S, TECH, -5.5, 10.25, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		fig(S, TECH, -4.2, 10.25, 4, "act_0" if int(PH * 32.0 + 2.0) % 6 < 2 else "idle")
		fig(S, TECH, -4.3, 11.5, 2, "act_0" if int(PH * 32.0 + 1.0) % 4 < 2 else "idle")   # at the turret stand
	if STATE == "emergency":   # strobes in every back shop; the fire doors are shut
		for sp in [[7.25, -5.9, 3.0], [10.25, -6.9, 3.0], [13.75, -6.9, 3.0], [17.5, -5.9, 3.0], [-6.9, 2.0, 3.0], [-8.4, 6.5, 3.0], [-6.9, 11.0, 3.0]]:
			strobe(pt, sp[0], sp[1], sp[2])
