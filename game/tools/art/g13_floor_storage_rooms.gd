extends "res://tools/art/g13_floor_storage.gd"
## G13 UNDERSTRIKE - STORAGE WITH ITS FOUR BACK ROOMS LAID OPEN (roof off; layout v1, approved 2026-12-11:
## docs/g13/storage/layout_storage_v1.json). The live storage hall and all its loops, plus, in plan position
## (tiles = layout metres / 4; rooms 12 m behind the walls, corridors through the rim):
##   NORTH  dust filter plant (baghouse with pulse-jet cleaning, dust skip under its hoppers, main fan, stack)
##          assay lab (sample receipt, drying oven, lab crusher + pulveriser, riffle splitter, XRF analyser)
##   WEST   belt + spares store (belt rolls, idler racks, crusher liners, belt-splicing press)
##          line control + welfare (control desk facing the line mimic and CCTV, mess room, lockers)
## STATE (base): emergency - fan stopped, explosion isolation shut, rooms evacuated, control room stays manned as
## the fire control point; shutdown - fan locked out while the filter's last cleaning pulses run, rooms empty, the
## control room logs the stop.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage_rooms --frames=0-31 --out=<abs dir>
const S0 = preload("res://tools/art/g13_floor_storage.gd")
const NCUT := [8.5, 18.5, -7.0, -1.0]     # the north cut (rooms end at x 16.5: 2 tiles more keep the raised rim off them)
const WCUT := [-8.5, -1.0, 0.0, 12.5]     # the west cut (rooms end at y 10.5)
const ROCKF := Color8(58, 54, 50)
const DUST := [9.0, 12.5, -6.0, -3.0]
const ASSAY := [14.0, 16.5, -6.0, -3.0]
const SPARES := [-7.0, -3.0, 1.0, 4.0]
const CONTROL := [-7.0, -3.0, 7.5, 10.5]
const LABT := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(226, 228, 222),
	"plate": Color8(70, 84, 104), "helm": Color8(90, 70, 50), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(70, 84, 104)}   # assay tech: lab coat


static func spec() -> Dictionary:
	var s: Dictionary = S0.spec()
	s.name = "STORAGE - BACK ROOMS LAID OPEN"
	s.file = "floor_storage_rooms"
	s.sub = "THE LIVE STORAGE FLOOR WITH ITS FOUR BACK ROOMS LAID OPEN: DUST FILTER PLANT, ASSAY LAB, BELT + SPARES STORE, LINE CONTROL + WELFARE - 4 M TILE"
	s.tubes = [   # door peeks first (they only show in their own door openings), the two cuts last
		{"kind": "room", "axis": "n", "rect": [14.0, 15.0, -3.0, -1.0], "gate": [14, 15], "hd": 4.0, "build": _cor_n},
		{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 8.0, 9.0], "gate": [8, 9], "hd": 4.0, "build": _cor_w},
		{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [10, 11], "deep": false, "build": _north},
		{"kind": "shaft", "axis": "w", "rect": WCUT, "gate": [2, 3], "deep": false, "build": _west},
	]
	s.closeups = [
		{"at": [10.4, -4.8, 2.4], "size": [430, 260], "frame": 5, "title": "DUST FILTER PLANT - BAGHOUSE, PULSE-JET CLEANING, MAIN FAN"},
		{"at": [15.2, -4.6, 1.2], "size": [430, 260], "frame": 11, "title": "ASSAY LAB - PULVERISER, SPLITTER, XRF ANALYSER"},
		{"at": [-5.2, 2.6, 1.2], "size": [430, 260], "frame": 17, "title": "BELT + SPARES STORE - SPLICING PRESS, BELT ROLLS, LINERS"},
		{"at": [-5.4, 8.9, 1.2], "size": [430, 260], "frame": 23, "title": "LINE CONTROL + WELFARE - MIMIC, CCTV, MESS ROOM"},
	]
	s.strip = [
		{"frame": 3, "text": "THE HOODS' DUST IS PULLED THROUGH THE BAGHOUSE", "at": [10.0, -5.1, 4.0]},
		{"frame": 7, "text": "PULSE JETS KNOCK THE CAKE OFF THE BAGS INTO THE SKIP", "at": [9.9, -5.1, 4.8]},
		{"frame": 11, "text": "THE SAMPLE IS DRIED, CRUSHED, PULVERISED AND SPLIT", "at": [14.5, -4.4, 1.2]},
		{"frame": 15, "text": "THE XRF READS ITS METAL CONTENT", "at": [15.85, -5.65, 1.2]},
		{"frame": 19, "text": "A SPLICE IS CURED IN THE BELT PRESS", "at": [-4.1, 3.45, 1.0]},
		{"frame": 23, "text": "THE CONTROL ROOM WATCHES THE WHOLE LINE ON THE MIMIC", "at": [-6.6, 8.3, 1.6]},
		{"frame": 27, "text": "A BREAK IN THE MESS ROOM", "at": [-5.3, 9.8, 1.0]},
	]
	s.strip_at = [6.0, -2.0, 1.0]
	return s


# ------------------------------------------------------------------ low walls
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
	for c in [[10.0, 11.0], [14.0, 15.0]]:   # corridors through to the hall
		bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
		wally(pt, c[0], -3.0, -1.0, [], 0.0)
		wally(pt, c[1], -3.0, -1.0, [], 0.0)
	_dust_plant(S, pt)
	_assay(S, pt)
	if STATE == "emergency":
		for sp in [[10.75, -5.9, 3.0], [15.25, -5.9, 3.0]]:
			strobe(pt, sp[0], sp[1], sp[2])


static func _dust_plant(S: Array, pt: Dictionary) -> void:
	var r = DUST
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(104, 106, 100))
	room_walls(pt, r, "s", 10.0, 11.0)
	# baghouse on four legs: body, two hoppers, rotary valve, the dust skip under it, pulse-jet header on top
	for lg in [[9.35, -5.65], [10.45, -5.65], [9.35, -4.55], [10.45, -4.55]]:
		rod(pt, Vector3(lg[0], lg[1], 0.0), Vector3(lg[0], lg[1], 1.4), 0.06, STEEL_D)
	bx(pt, 9.3, 10.5, -5.7, -4.5, 1.4, 4.6, Color8(170, 176, 180))
	bx(pt, 9.5, 10.3, -5.5, -4.7, 0.9, 1.4, Color8(150, 156, 160))
	bx(pt, 9.8, 10.0, -5.2, -5.0, 0.7, 0.9, Color8(60, 110, 170))
	bx(pt, 9.55, 10.25, -5.45, -4.75, 0.0, 0.6, Color8(110, 110, 100))
	bx(pt, 9.6, 10.2, -5.4, -4.8, 0.6, 0.62, Color8(150, 146, 136))   # collected dust in the skip
	bx(pt, 9.35, 10.45, -5.65, -5.55, 4.6, 4.75, Color8(60, 110, 170))
	pg(pt, [Vector3(10.501, -5.4, 3.0), Vector3(10.501, -4.8, 3.0), Vector3(10.501, -4.8, 4.0), Vector3(10.501, -5.4, 4.0)], Color8(220, 90, 40), Vector3(1, 0, 0))   # explosion vent
	# the hall's hood ducts come in high through the corridor and drop into the baghouse
	ln(pt, Vector3(10.5, -1.0, 6.0), Vector3(10.5, -3.2, 6.0), Color8(150, 156, 160))
	ln(pt, Vector3(10.5, -3.2, 6.0), Vector3(9.9, -5.1, 6.0), Color8(150, 156, 160))
	rod(pt, Vector3(9.9, -5.1, 4.75), Vector3(9.9, -5.1, 6.0), 0.12, Color8(150, 156, 160))
	# pulse-jet cleaning: the rows fire in turn (eight per loop; running and the shutdown run-down)
	if STATE != "emergency":
		var row = int(PH * 8.0) % 4
		var f = fposmod(PH * 8.0, 1.0)
		if f < 0.5:
			glow(pt, Vector3(9.45 + row * 0.3, -5.1, 4.5), 0.7, Color(0.9, 0.9, 0.85, 0.5 * (1.0 - f * 2.0)))
	# main (induced-draught) fan, its motor, the stack up to the exhaust main
	bx(pt, 11.0, 11.9, -5.8, -5.0, 0.0, 1.6, Color8(60, 110, 170))
	bx(pt, 11.95, 12.35, -5.6, -5.2, 0.2, 0.8, Color8(70, 76, 80))
	ln(pt, Vector3(10.5, -5.1, 3.0), Vector3(11.0, -5.4, 1.2), Color8(150, 156, 160))
	rod(pt, Vector3(11.45, -5.4, 1.6), Vector3(11.45, -5.4, 7.0), 0.18, Color8(150, 156, 160))
	var fa = TAU * PH * 10.0 if running() else 0.0
	for bl in 4:
		ln(pt, Vector3(11.45, -4.99, 0.8), Vector3(11.45 + 0.3 * cos(fa + TAU * bl / 4.0), -4.99, 0.8 + 0.3 * sin(fa + TAU * bl / 4.0)), Color8(30, 30, 30), Vector3(0, 1, 0))
	# control panel by the door: differential pressure, fan, isolation flap
	cabinet(pt, 11.5, 12.3, -3.35, -3.15, 1.9, Color8(80, 88, 96))
	lamp(pt, 11.65, -3.36, 1.6, true, running())                  # fan: green running, red stopped
	lamp(pt, 11.9, -3.36, 1.6, true, STATE != "emergency")        # explosion isolation flap: red when shut
	lamp(pt, 12.15, -3.36, 1.6, STATE != "emergency", true)        # cleaning cycle
	if running():
		crew(S, OPER, 11.9, -3.6, 4, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	if STATE == "shutdown":
		bx(pt, 12.05, 12.2, -5.195, -5.16, 0.4, 0.6, RED)   # fan motor locked out and tagged
		fig(S, MECH_ST, 12.15, -4.9, 0, "act_0")


static func _assay(S: Array, pt: Dictionary) -> void:
	var r = ASSAY
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(176, 186, 196))
	room_walls(pt, r, "s", 14.0, 15.0)
	# sample receipt bench by the door with the morning's buckets
	bx(pt, 15.3, 16.3, -3.4, -3.15, 0.0, 0.9, Color8(214, 216, 208))
	for k in 3:
		cz(pt, 15.45 + k * 0.3, -3.27, 0.9, 1.3, 0.2, Color8(230, 230, 230), 8)
	# drying oven
	bx(pt, 15.9, 16.35, -4.6, -3.9, 0.0, 1.8, Color8(200, 204, 206))
	lamp(pt, 15.88, -4.25, 1.5, true, running())
	# lab jaw crusher and the ring-mill pulveriser (its lid shakes while it runs)
	bx(pt, 14.2, 14.6, -5.0, -4.6, 0.0, 1.0, Color8(60, 64, 66))
	bx(pt, 14.2, 14.6, -4.4, -4.0, 0.0, 1.0, Color8(70, 110, 140))
	var sh = 0.01 * sin(TAU * PH * 32.0) if running() else 0.0
	bx(pt, 14.22 + sh, 14.58 + sh, -4.38, -4.02, 1.0, 1.1, Color8(200, 200, 196))
	# benches: riffle splitter, XRF analyser (its window lights while it reads)
	bx(pt, 14.2, 15.4, -5.85, -5.5, 0.0, 0.9, Color8(214, 216, 208))
	bx(pt, 14.3, 14.6, -5.8, -5.55, 0.9, 1.2, STEEL_L)
	bx(pt, 15.5, 16.35, -5.9, -5.4, 0.0, 0.9, Color8(214, 216, 208))
	bx(pt, 15.6, 16.1, -5.85, -5.45, 0.9, 1.4, Color8(90, 100, 120))
	var reading = running() and fposmod(PH * 4.0, 1.0) < 0.6
	pg(pt, [Vector3(15.7, -5.449, 1.0), Vector3(16.0, -5.449, 1.0), Vector3(16.0, -5.449, 1.25), Vector3(15.7, -5.449, 1.25)],
		Color8(120, 240, 160) if reading else Color8(40, 50, 46), Vector3(0, 1, 0))
	if running():
		crew(S, LABT, 14.75, -4.2, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		crew(S, LABT, 15.9, -5.2, 0, "act_0" if reading else "idle")


# ================================================================== west cut
static func _west(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, WCUT[0], WCUT[1], WCUT[2], WCUT[3], -0.03, -0.01, ROCKF)
	for c in [[2.0, 3.0], [8.0, 9.0]]:
		bx(pt, -3.0, -1.0, c[0], c[1], -0.02, 0.0, Color8(150, 156, 160))
		wallxh(pt, c[0], -3.0, -1.0, [], 0.0)
		wallxh(pt, c[1], -3.0, -1.0, [], 0.0)
	_spares(S, pt)
	_control(S, pt)
	if STATE == "emergency":
		for sp in [[-6.9, 2.5, 3.0], [-6.9, 9.8, 3.0]]:
			strobe(pt, sp[0], sp[1], sp[2])


static func _spares(S: Array, pt: Dictionary) -> void:
	var r = SPARES
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(110, 104, 92))
	room_walls(pt, r, "e", 2.0, 3.0)
	for rx in [-6.4, -5.55, -4.7]:   # conveyor belt rolls on their cradles
		cz(pt, rx, 1.55, 0.0, 1.2, 1.4, Color8(40, 40, 40), 14)
		cz(pt, rx, 1.55, 1.2, 1.22, 0.3, Color8(150, 150, 146), 8)
	bx(pt, -6.9, -6.55, 2.2, 3.9, 0.0, 2.2, Color8(60, 100, 170))   # idler racks
	for lv in 4:
		for k in 4:
			ln(pt, Vector3(-6.54, 2.3 + k * 0.42, 0.3 + lv * 0.5), Vector3(-6.54, 2.62 + k * 0.42, 0.3 + lv * 0.5), Color8(170, 170, 166), Vector3(1, 0, 0))
	bx(pt, -6.2, -5.6, 3.3, 3.85, 0.0, 0.15, Color8(150, 120, 80))   # spare jaw and cone liners on a pallet
	bx(pt, -6.15, -5.65, 3.35, 3.8, 0.15, 0.8, Color8(90, 90, 86))
	# belt-splicing (vulcanising) press: the platens heat and cure while it runs
	bx(pt, -4.7, -3.5, 3.15, 3.75, 0.0, 0.9, Color8(60, 64, 66))
	bx(pt, -4.65, -3.55, 3.2, 3.7, 0.9, 1.0, Color8(200, 160, 40))
	var cure = running() and fposmod(PH * 2.0, 1.0) < 0.7
	if cure:
		glow(pt, Vector3(-4.1, 3.45, 1.0), 0.9, Color(1.0, 0.55, 0.2, 0.3 + 0.1 * sin(TAU * PH * 8.0)))
	if running():
		crew(S, MECH_ST, -4.1, 2.85, 4, "act_0" if cure else "idle")
	if STATE == "shutdown":
		bx(pt, -4.0, -3.85, 3.105, 3.14, 0.4, 0.7, RED)   # press isolated and tagged


static func _control(S: Array, pt: Dictionary) -> void:
	var r = CONTROL
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, Color8(120, 110, 96))
	room_walls(pt, r, "e", 8.0, 9.0)
	wallxh(pt, 9.05, -7.0, -4.0)   # control room | mess room
	# control desk facing the line mimic and the CCTV wall
	bx(pt, -6.9, -6.4, 7.7, 8.9, 0.0, 0.75, Color8(80, 88, 96))
	bx(pt, -6.95, -6.91, 7.7, 8.9, 1.0, 2.2, Color8(30, 34, 38))
	var lc = Color8(120, 240, 160)
	if STATE == "emergency":
		lc = Color8(240, 60, 40) if int(PH * 16.0) % 2 == 0 else Color8(120, 30, 24)
	elif STATE == "shutdown":
		lc = Color8(110, 116, 112)
	ln(pt, Vector3(-6.905, 7.8, 1.9), Vector3(-6.905, 8.8, 1.9), lc, Vector3(1, 0, 0))   # the line on the mimic
	for k in 5:
		var u = fposmod((PH if running() else 0.0) * 4.0 + k / 5.0, 1.0)
		ln(pt, Vector3(-6.905, 7.8 + u, 1.9), Vector3(-6.905, 7.84 + u, 1.95), Color8(240, 220, 120), Vector3(1, 0, 0))
	for gy in 3:
		for gz in 2:
			pg(pt, [Vector3(-6.905, 7.82 + gy * 0.35, 1.05 + gz * 0.35), Vector3(-6.905, 8.12 + gy * 0.35, 1.05 + gz * 0.35),
				Vector3(-6.905, 8.12 + gy * 0.35, 1.35 + gz * 0.35), Vector3(-6.905, 7.82 + gy * 0.35, 1.35 + gz * 0.35)], Color8(70, 90, 100), Vector3(1, 0, 0))
	# the operator: at the desk in every state (the fire control point in an emergency, logging the stop at shutdown)
	fig(S, WORKER, -6.1, 8.3, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	# mess room: table, two on their break, lockers, kettle counter
	bx(pt, -5.9, -4.7, 9.55, 9.95, 0.0, 0.75, Color8(170, 160, 140))
	bx(pt, -3.45, -3.15, 9.3, 10.35, 0.0, 1.9, Color8(150, 156, 160))
	bx(pt, -4.4, -3.7, 10.15, 10.4, 0.0, 0.9, Color8(200, 204, 206))
	if running():
		crew(S, OPER, -5.6, 9.35, 4, "act_0" if int(PH * 32.0) % 8 < 3 else "idle")
		crew(S, WORKER, -5.0, 10.2, 0, "act_0" if int(PH * 32.0 + 4.0) % 8 < 3 else "idle")
