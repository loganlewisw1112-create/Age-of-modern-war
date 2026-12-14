extends "res://tools/art/g13_floor_security.gd"
## G13 UNDERSTRIKE - SECURITY + COMMAND WITH ITS TWO BACK ROOMS LAID OPEN (roof off; layout v2, approved 2026-12-12:
## docs/g13/security/layout_security_v2.json). The live floor and all its loops, plus, in plan position behind the
## north wall (tiles = layout metres / 4; rooms 12 m behind the wall, corridors through the rim):
##   CBRN filter plant  46-60 x -24..-12 m: surface intake through a blast valve, pre-filter, three gas (NBC) filter
##                      units, bypass damper, duty + standby supply fans, overpressure panel. Normal running: filters
##                      bypassed, duty fan only. Lockdown: bypass shut, air through the filters, both fans, the floor
##                      held at overpressure. Shutdown: ventilation never stops - the duty fan runs while a filter
##                      cartridge is changed and the standby fan is locked out.
##   escape shaft + cable vault  64-78 x -24..-12 m: the caged-ladder escape shaft to the surface behind an armoured
##                      door; the power and comms cables entering through a gas-tight gland plate, cable trays, the
##                      main switchboard, gas suppression bottles. Lockdown: the escape door is held by a guard.
##                      Shutdown: a cable jointer splices a cable with the board isolated and tagged.
## Corridors: the layout puts them at 50-54 m and 66-70 m; the renderer's wall gates are whole tiles, so they are
## drawn at tiles [13, 14] and [16, 17] (52-56 m and 64-68 m), the same gates as the main view's peeks.
## The cut stops at x 44 m and 82 m: the Basilisk ramp (x 32-44 m) and the Seraph tube (x 82-112 m) are in the rock
## either side.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security_rooms --frames=0-31 --out=<abs dir>
const S0 = preload("res://tools/art/g13_floor_security.gd")
const NCUT := [11.0, 20.5, -7.0, -1.0]
const ROCKF := Color8(58, 54, 50)
const CBRN := [11.5, 15.0, -6.0, -3.0]
const ESC := [16.0, 19.5, -6.0, -3.0]
const OPER := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(60, 84, 120),
	"plate": Color8(220, 200, 60), "helm": Color8(220, 220, 214), "visor": Color8(60, 66, 60), "boot": Color8(40, 40, 40),
	"head": "open", "bulk": 2.0, "web": Color8(220, 200, 60)}   # plant / cable technician


static func spec() -> Dictionary:
	var s: Dictionary = S0.spec()
	s.name = "SECURITY + COMMAND - BACK ROOMS LAID OPEN"
	s.file = "floor_security_rooms"
	s.sub = "THE LIVE ENTRANCE LEVEL WITH ITS TWO BACK ROOMS LAID OPEN: CBRN FILTER PLANT, ESCAPE SHAFT + CABLE VAULT - 4 M TILE"
	s.tubes = [   # the door peek first (it only shows in its own door opening), the cut last
		{"kind": "room", "axis": "n", "rect": [16.0, 17.0, -3.0, -1.0], "gate": [16, 17], "hd": 4.0, "build": _cor},
		{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [13, 14], "deep": false, "build": _north},
	]
	s.closeups = [
		{"at": [13.2, -4.6, 0.4], "size": [430, 260], "frame": 6, "title": "CBRN FILTER PLANT - BLAST VALVE, FILTER UNITS, FANS"},
		{"at": [17.3, -4.6, 0.4], "size": [430, 260], "frame": 18, "title": "ESCAPE SHAFT + CABLE VAULT"},
	]
	s.strip = [
		{"frame": 2, "text": "SURFACE AIR COMES DOWN THROUGH THE BLAST VALVE", "at": [11.9, -5.6, 0.6]},
		{"frame": 8, "text": "NORMAL RUNNING: FILTERS BYPASSED, THE DUTY FAN SUPPLIES THE FLOOR", "at": [14.4, -4.4, 0.4]},
		{"frame": 14, "text": "THE TECHNICIAN LOGS THE OVERPRESSURE", "at": [11.9, -4.1, 0.4]},
		{"frame": 20, "text": "THE CABLE TECH WALKS THE TRAYS", "at": [18.0, -5.2, 0.4]},
		{"frame": 26, "text": "THE ESCAPE SHAFT: A CAGED LADDER TO THE SURFACE", "at": [16.7, -5.3, 0.6]},
	]
	s.strip_at = [15.5, -3.5, 0.2]
	return s


static func _cor(S: Array, t: Dictionary) -> void:
	var pt = M.part(S, 0)
	var r: Array = t.rect
	bx(pt, r[0], r[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))


static func room_walls(pt: Dictionary, r: Array, d0: float, d1: float) -> void:
	# low walls round a back room, its door on the south side
	wallxh(pt, r[2], r[0], r[1])
	wally(pt, r[0], r[2], r[3])
	wallxh(pt, r[3], r[0], r[1], [[d0, d1]])
	wally(pt, r[1], r[2], r[3])


# ================================================================== the north cut
static func _north(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, NCUT[0], NCUT[1], NCUT[2], NCUT[3], -0.03, -0.01, ROCKF)
	for c in [[13.0, 14.0], [16.0, 17.0]]:   # corridors through to the hall
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
	_cbrn(S, pt)
	_escape(S, pt)
	if em():
		for sp in [[12.6, -5.9, 3.0], [17.6, -5.9, 3.0]]:
			strobe(pt, sp[0], sp[1], sp[2])
	if sd():
		beacon(pt, 14.6, -3.15, 2.4)


static func fan(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, spin: bool) -> void:
	# a centrifugal supply fan on its base, motor beside it, the guard disc on the south face turning
	bx(pt, x0, x1, y0, y1, 0.0, 1.4, Color8(60, 110, 170))
	var cx = (x0 + x1) * 0.5
	var a = TAU * PH * 8.0 if spin else 0.3
	for bl in 4:
		ln(pt, Vector3(cx, y1 + 0.01, 0.75), Vector3(cx + 0.22 * cos(a + TAU * bl / 4.0), y1 + 0.01, 0.75 + 0.22 * sin(a + TAU * bl / 4.0)), Color8(30, 30, 30), Vector3(0, 1, 0))
	lamp(pt, x1 - 0.06, y1 + 0.01, 1.2, true, spin)


static func _cbrn(S: Array, pt: Dictionary) -> void:
	var r = CBRN
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(104, 108, 104))
	room_walls(pt, r, 13.0, 14.0)
	var filtered = em()
	# surface intake: the duct comes down the north-west corner into the blast valve (shuts on a blast wave)
	rod(pt, Vector3(11.85, -5.75, 3.4), Vector3(11.85, -5.75, 7.5), 0.2, Color8(150, 156, 160))
	bx(pt, 11.6, 12.15, -5.95, -5.5, 2.4, 3.4, Color8(90, 96, 100))
	lamp(pt, 12.16, -5.72, 3.0, true, true)
	rod(pt, Vector3(11.85, -5.75, 0.0), Vector3(11.85, -5.75, 2.4), 0.06, STEEL_D)   # its stand
	# pre-filter, then three gas (NBC) filter units on a skid: activated carbon + particulate (HEPA) canisters
	bx(pt, 12.3, 12.85, -5.95, -5.4, 0.0, 2.2, Color8(170, 176, 180))
	ln(pt, Vector3(12.15, -5.72, 2.9), Vector3(12.3, -5.72, 2.0), Color8(150, 156, 160))
	bx(pt, 12.95, 14.45, -5.95, -5.3, 0.0, 0.2, Color8(80, 84, 86))
	for i in 3:
		var fx = 13.2 + i * 0.5
		var open_unit = sd() and i == 2   # shutdown: unit 3's cartridge is out for a change
		cz(pt, fx, -5.62, 0.2, 1.4 if open_unit else 1.9, 0.2, Color8(70, 110, 80), 12)
		lamp(pt, fx, -5.41, 1.2, true, filtered or running())
		if filtered:
			glow(pt, Vector3(fx, -5.4, 1.2), 0.4, Color(0.4, 1.0, 0.5, 0.35))
	bx(pt, 12.85, 14.5, -5.75, -5.5, 2.2, 2.45, Color8(150, 156, 160))   # header over the units into the fans
	# bypass damper (normal running: open; lockdown: shut so all air goes through the filters)
	bx(pt, 12.85, 14.5, -5.95, -5.8, 2.9, 3.15, Color8(150, 156, 160))
	cz(pt, 13.6, -5.79, 2.95, 3.1, 0.08, Color8(110, 220, 120) if not filtered else Color8(230, 60, 40), 8)
	# duty and standby fans; the supply main rises and runs out over the corridor to the hall
	fan(pt, 14.3, 14.85, -5.05, -4.5, true)
	fan(pt, 14.3, 14.85, -4.3, -3.75, filtered)
	rod(pt, Vector3(14.57, -4.4, 1.4), Vector3(14.57, -4.4, 3.6), 0.14, Color8(150, 156, 160))
	ln(pt, Vector3(14.57, -4.4, 3.6), Vector3(13.5, -3.0, 3.6), Color8(150, 156, 160))
	ln(pt, Vector3(13.5, -3.0, 3.6), Vector3(13.5, -1.0, 3.6), Color8(150, 156, 160))
	# overpressure panel on the west wall: NORMAL / FILTERED lamps and the gauge
	bx(pt, 11.55, 11.75, -4.6, -3.6, 0.0, 1.9, Color8(80, 88, 96))
	lamp(pt, 11.76, -4.4, 1.6, true, not filtered)
	lamp(pt, 11.76, -4.1, 1.6, filtered, true)
	cz(pt, 11.76, -3.8, 1.5, 1.7, 0.08, Color8(230, 230, 220), 8)
	if filtered:
		glow(pt, Vector3(11.78, -3.8, 1.6), 0.3, Color(0.4, 1.0, 0.5, 0.5))
	if running():   # the plant technician at the panel, logging
		fig(S, OPER, 12.0, -4.1, 4, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	elif filtered:   # lockdown: one on the panel, one reading the filters' pressure drop
		fig(S, OPER, 12.0, -4.1, 4, "act_0" if int(PH * 16.0) % 2 == 0 else "idle")
		fig(S, OPER, 13.7, -5.05, 6, "act_0" if int(PH * 16.0 + 3.0) % 4 < 2 else "idle")
	else:   # shutdown: the standby fan locked out; a fitter changes unit 3's cartridge
		tag(pt, 14.6, -3.73, 0.6)
		bx(pt, 13.45, 13.95, -4.95, -4.65, 0.0, 0.5, Color8(200, 180, 60))   # the trolley with the old cartridge
		cz(pt, 13.7, -4.8, 0.5, 0.95, 0.18, Color8(70, 110, 80), 10)
		fig(S, OPER, 14.2, -5.15, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


static func _escape(S: Array, pt: Dictionary) -> void:
	# kept west of x 18.6: the rock east of the cut (the Seraph tube's side) stands at wall height and hides the room's
	# east end from this camera
	var r = ESC
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(110, 108, 104))
	room_walls(pt, r, 16.0, 17.0)
	# the escape shaft in the north-west corner, by the room door: concrete collar (low on the camera sides), armoured
	# door on its south side facing the room door, the caged ladder up to the surface
	bx(pt, 16.1, 17.35, -5.97, -5.87, 0.0, 4.0, Color8(130, 126, 118))   # north side, full height
	bx(pt, 16.1, 16.2, -5.87, -4.7, 0.0, 4.0, Color8(130, 126, 118))     # west side, full height
	bx(pt, 17.25, 17.35, -5.87, -4.7, 0.0, 1.1, Color8(130, 126, 118))   # east side, cut
	bx(pt, 16.1, 16.5, -4.7, -4.6, 0.0, 1.1, Color8(130, 126, 118))      # south side, cut, the door between
	bx(pt, 17.0, 17.35, -4.7, -4.6, 0.0, 1.1, Color8(130, 126, 118))
	if em():   # lockdown: the escape door unlocked and held open
		bx(pt, 16.51, 16.57, -4.68, -4.2, 0.0, 2.1, Color8(120, 126, 130))
	else:
		bx(pt, 16.51, 16.99, -4.68, -4.62, 0.0, 2.1, Color8(120, 126, 130))
	cz(pt, 16.75, -4.58, 2.2, 2.32, 0.1, Color8(110, 220, 120), 8)   # green ESCAPE lamp over the door
	for side in [16.5, 16.9]:   # caged ladder up the shaft
		rod(pt, Vector3(side, -5.8, 0.0), Vector3(side, -5.8, 8.0), 0.03, STEEL_L)
	for st in 26:
		ln(pt, Vector3(16.5, -5.8, 0.3 * st), Vector3(16.9, -5.8, 0.3 * st), STEEL_L, Vector3(0, 1, 0))
	for hoop in 7:
		var hz = 2.4 + hoop * 0.8
		ln(pt, Vector3(16.45, -5.8, hz), Vector3(16.45, -5.35, hz), STEEL_L)
		ln(pt, Vector3(16.45, -5.35, hz), Vector3(16.95, -5.35, hz), STEEL_L)
		ln(pt, Vector3(16.95, -5.35, hz), Vector3(16.95, -5.8, hz), STEEL_L)
	# cable vault: the riser from the surface through the gas-tight gland plate, three tiers of cable tray
	bx(pt, 18.2, 18.6, -5.97, -5.9, 1.0, 3.2, Color8(90, 96, 100))   # gland plate
	rod(pt, Vector3(18.4, -5.8, 3.2), Vector3(18.4, -5.8, 7.5), 0.12, Color8(40, 40, 40))
	for tz in [1.2, 1.8, 2.4]:
		bx(pt, 17.5, 18.6, -5.88, -5.6, tz, tz + 0.05, Color8(150, 156, 160))
		for c in 4:
			var col = [Color8(30, 30, 30), Color8(200, 110, 40), Color8(60, 60, 60), Color8(60, 120, 60)][c]
			ln(pt, Vector3(17.55, -5.84 + c * 0.06, tz + 0.08), Vector3(18.55, -5.84 + c * 0.06, tz + 0.08), col)
	# main switchboard: a line of panels across the vault, lamps on the door side; gas suppression bottles by the door
	bx(pt, 17.5, 18.6, -4.3, -4.0, 0.0, 2.0, Color8(80, 88, 96))
	for k in 4:
		lamp(pt, 17.65 + k * 0.27, -3.99, 1.6, true, not sd() or k > 0)
	for gx in [17.6, 17.85]:
		cz(pt, gx, -3.3, 0.0, 1.5, 0.11, Color8(190, 40, 40), 10)
	if running():   # the cable tech walks the trays, checking (there and back)
		var q = _walk([Vector2(17.6, -5.25), Vector2(18.5, -5.25)], 0.05, 0.45) if PH < 0.5 else _walk([Vector2(18.5, -5.25), Vector2(17.6, -5.25)], 0.55, 0.95)
		fig(S, OPER, q.p.x, q.p.y, int(q.k), q.mode)
	elif em():   # a guard holds the open escape door, covering the room door
		fig(S, GUARD_SEC, 16.75, -4.1, 2, "aim")
	else:   # shutdown: the board isolated and tagged; a jointer splices a cable on the lowest tray
		tag(pt, 18.3, -3.97, 1.0)
		bx(pt, 17.55, 17.95, -5.5, -5.35, 0.0, 0.8, Color8(200, 180, 60))   # jointing kit on its stand
		fig(S, OPER, 18.2, -5.2, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
