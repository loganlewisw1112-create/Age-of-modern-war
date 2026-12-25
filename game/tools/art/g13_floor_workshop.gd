extends "res://tools/art/g13_floor_kit.gd"
## G13 UNDERSTRIKE - VEHICLE WORKSHOP (bunker floor 12). Layout v1 approved 2026-12-11
## (docs/g13/workshop/layout_workshop_v1.json, tools/art/g13_workshop_wireframe.py). 4 m tiles; z in metres.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=workshop --frames=0-31 --out=<abs dir>
## The vehicles are the game's own borer models (tools/art/g12_borer_models.gd), at their real sizes:
##   wash bay  MB-03 Viper under the travelling wash gantry
##   bay 1     MB-08 Ironclad over the inspection pit: exhaust extraction, lube reels, diagnostics
##   bay 2     MB-05 Badger: crane bridge A lifts its powerpack out onto a stand, it is checked, and goes back in
##   bays 3+4  MB-10 Leviathan (the two-bay borer): cutterhead disc-cutter change from a scaffold tower; crane bridge B
##             brings the fresh cutters up from the cutter rack and takes the worn ones down
## LOOP (32 frames)
##   wash gantry  out .00-.50, back .50-1.0, spraying
##   bridge A     pack up .05-.18, across to the stand .18-.28, down .28-.36; checked .36-.55; back in .55-.85
##   bridge B     pick the fresh pallet .05-.12, up and across .12-.32, down to the top deck .32-.40; cutter crew
##                works .42-.70; worn pallet up .70-.76, back .76-.88, down to the rack .88-.95
##   AMR cart     parts store -> bay 2 .10-.25, drop .25-.30, back .30-.45; -> bay 1 .55-.68, drop .68-.72, back .72-.88
##   test cell    powerpack on the brake runs .10-.90 (red lamp, exhaust shimmer)
##   track shop   link press strokes; tyre changer turns; inflation cage cycle .20-.60
const B = preload("res://tools/art/g12_borer_models.gd")

const WB := [6.0, 8.25, 1.0, 5.0]
const BAY1 := [9.0, 11.75, 1.0, 5.0]
const BAY2 := [11.75, 14.5, 1.0, 5.0]
const BAY34 := [14.5, 20.0, 1.0, 5.0]
const PPS := [4.0, 7.5, 10.0, 13.5]       # powerpack shop
const CELL := [8.25, 10.5, 10.0, 13.5]    # engine test cell
const PARTS := [11.25, 15.0, 10.0, 13.5]  # parts store + tool crib
const TRACK := [15.75, 19.5, 9.5, 12.0]   # track + wheel shop
const OFFICE := [15.75, 19.5, 12.75, 13.75]
const COLS := [9.0, 11.75, 14.5, 17.25, 19.85]   # crane runway columns (x), at y 1.0 and 5.0
const CRANE_Z := 10.8                     # runway beam top (the Leviathan stands 8.7 m)
const VIPER := Vector2(7.125, 3.0)
const IRONCLAD := Vector2(10.375, 3.0)
const BADGER := Vector2(13.1, 3.1)
const LEVI := Vector2(17.1, 3.0)        # tail clear of the bay 2/3 reel bank, nose at x 18.68
const PACK_IN := Vector3(13.1, 3.51, 2.6)  # Badger powerpack seated (bottom z)
const STAND := Vector2(13.1, 4.55)         # powerpack stand at the bay front
const RACK := Vector2(19.6, 4.6)           # disc-cutter rack (bay 4)
const DECK_DROP := Vector2(19.25, 3.6)     # cutter pallet spot on the scaffold's top deck
const SCAF := [18.8, 19.5, 1.9, 4.1]
const COUNTER := Vector2(12.0, 9.75)       # parts issue point (AMR loads here)
const YELLOW_LINE := Color(0.95, 0.78, 0.2, 0.75)

const MECH := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(60, 84, 120),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 200, 40), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}     # mechanic: navy coverall, hi-vis, hard hat
const WARDEN_WS := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(220, 70, 50),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 200, 40), "visor": Color8(60, 66, 60), "boot": Color8(58, 58, 56),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}     # fire warden / fire team: red, hi-vis
const WASHER := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(230, 200, 40),
	"plate": Color8(230, 200, 40), "helm": Color8(60, 66, 70), "visor": Color8(60, 66, 60), "boot": Color8(40, 40, 40),
	"head": "open", "bulk": 2.0, "web": Color8(60, 66, 70)}       # wash operator: yellow waterproofs


## Floor state: "run", "emergency" (fire alarm: hall evacuated to the muster point in the drive aisle, everything
## stopped where it stands, CO2 flood in the test cell, fire team, back-shop fire doors shut, strobes) or "shutdown"
## (end of shift: crane bridges parked at the runway ends and locked out, machines tagged, AMR on charge, a floor
## scrubber does the aisle, the crew lead's checklist round). Set by the variant views' spec().
static var STATE = "run"
const MUSTER_WS := [5.5, 8.4, 5.9, 8.4]


static func running() -> bool:
	return STATE == "run"


static func spec() -> Dictionary:
	STATE = "run"
	var paint: Array = []
	for b in [BAY1, BAY2, BAY34, WB]:
		paint += rect_segs(b[0] + 0.1, b[2] + 0.1, b[1] - 0.1, b[3] - 0.05, Color(0.95, 0.78, 0.2, 0.6), 0.25)
	paint += hatch_segs(5.0, 5.0, 20.0, 5.6, Color(0.95, 0.78, 0.2, 0.25), 0.6)         # keep-clear strip at the bay doors
	paint += _pl([Vector2(3.0, 7.0), Vector2(19.8, 7.0)], Color(0.92, 0.92, 0.88, 0.5))   # aisle centre line
	paint += _pl([COUNTER, Vector2(COUNTER.x, 7.4), Vector2(13.8, 7.4), Vector2(13.8, 5.35)], Color(0.35, 0.6, 0.95, 0.7))
	paint += _pl([Vector2(COUNTER.x, 7.4), Vector2(11.2, 7.4), Vector2(11.2, 5.35)], Color(0.35, 0.6, 0.95, 0.7))
	return {
		"name": "VEHICLE WORKSHOP - REPAIR BAYS, BORER ASSEMBLY, POWERPACKS, PARTS", "file": "floor_workshop", "frames": 32, "key": 12,
		"paint": paint, "hall": _hall_build, "bunker_fixtures": true,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - BUNKER FLOOR 12 - LAYOUT V1 - 32 T BRIDGE CRANE OVER BAYS 1-4 - BACK SHOPS THROUGH THEIR DOORS",
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [7.0, 8.0, -3.0, -1.0], "gate": [7, 8], "hd": 4.0, "build": _peek_wash},
			{"kind": "room", "axis": "n", "rect": [10.0, 11.0, -3.0, -1.0], "gate": [10, 11], "hd": 4.0, "build": _peek_pol},
			{"kind": "room", "axis": "n", "rect": [13.0, 14.0, -3.0, -1.0], "gate": [13, 14], "hd": 4.0, "build": _peek_weld},
			{"kind": "room", "axis": "n", "rect": [17.0, 18.0, -3.0, -1.0], "gate": [17, 18], "hd": 4.0, "build": _peek_battery},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 1.0, 3.0], "gate": [1, 3], "hd": 4.0, "build": _peek_comp},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 6.0, 8.0], "gate": [6, 8], "hd": 4.0, "build": _peek_paint},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 10.0, 12.0], "gate": [10, 12], "hd": 4.0, "build": _peek_elec},
		],
		"closeups": [
			{"at": [17.8, 3.0, 4.0], "size": [430, 260], "frame": 16, "title": "MB-10 LEVIATHAN - DISC-CUTTER CHANGE FROM THE SCAFFOLD"},
			{"at": [13.1, 3.8, 2.5], "size": [430, 260], "frame": 9, "title": "BAY 2 - CRANE LIFTS THE BADGER'S POWERPACK ONTO ITS STAND"},
			{"at": [10.4, 3.4, 1.4], "size": [430, 260], "frame": 4, "title": "BAY 1 - IRONCLAD OVER THE PIT - EXHAUST EXTRACTION - LUBE REELS"},
			{"at": [7.1, 3.0, 1.4], "size": [430, 260], "frame": 6, "title": "WASH BAY - GANTRY JETS AND UNDERBODY WASH ON THE VIPER"},
			{"at": [9.4, 11.8, 1.4], "size": [430, 260], "frame": 14, "title": "ENGINE TEST CELL - POWERPACK RUNS AGAINST THE BRAKE"},
			{"at": [17.6, 10.6, 1.0], "size": [430, 260], "frame": 10, "title": "TRACK + WHEEL SHOP - LINK PRESS, TYRE CHANGER, INFLATION CAGE"},
			{"at": [5.7, 11.7, 1.4], "size": [430, 260], "frame": 20, "title": "POWERPACK SHOP - STANDS AND JIB CRANE"},
			{"at": [13.0, 11.6, 1.6], "size": [430, 260], "frame": 5, "title": "PARTS STORE - VERTICAL LIFT MODULES, ISSUE COUNTER, AMR CART"},
		],
		"strip_at": [12.0, 6.0, 1.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 2, "text": "BRIDGE A HOOKS THE BADGER'S POWERPACK", "at": [13.1, 3.5, 3.0]},
			{"frame": 8, "text": "THE PACK GOES ONTO ITS STAND AT THE BAY FRONT", "at": [13.1, 4.4, 2.0]},
			{"frame": 14, "text": "MECHANICS CHECK IT, THEN THE CRANE PUTS IT BACK", "at": [13.4, 4.5, 1.2]},
			{"frame": 6, "text": "BRIDGE B LIFTS FRESH DISC CUTTERS TO THE LEVIATHAN'S SCAFFOLD", "at": [19.2, 3.8, 6.0]},
			{"frame": 18, "text": "THE CUTTER CREW SWAPS THE DISCS ON THE CUTTERHEAD", "at": [18.8, 3.0, 5.0]},
			{"frame": 4, "text": "THE AMR CART TAKES PARTS FROM THE COUNTER TO BAY 2", "at": [12.8, 7.2, 0.8]},
			{"frame": 12, "text": "TEST CELL: A REBUILT POWERPACK RUNS AGAINST THE BRAKE", "at": [9.4, 11.8, 1.4]},
			{"frame": 24, "text": "WASH BAY: THE GANTRY WALKS BACK OVER THE VIPER", "at": [7.1, 3.0, 2.0]},
		],
	}


static func _pl(pts: Array, col: Color) -> Array:
	var out: Array = []
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n = maxi(1, int(a.distance_to(b) / 0.5))
		for k in n:
			if k % 2 == 0:
				out.append([a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col])
	return out


static func lamp(pt: Dictionary, x: float, y: float, z: float, on: bool, ok := true) -> void:
	cz(pt, x, y, z, z + 0.12, 0.08, (Color8(110, 220, 120) if ok else Color8(230, 60, 40)) if on else Color8(50, 56, 54), 8)


static func veh(S: Array, id: String, p: Vector2, yaw: float) -> void:
	var T = M.sub(_T, w(Vector3(p.x, p.y, 0.0)), yaw)
	B.build(id, S, T)


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	wash_bay(S)
	bay1(S)
	bay2(S)
	bays34(S)
	crane(S)
	powerpack_shop(S)
	test_cell(S)
	parts_store(S)
	track_shop(S)
	office(S)
	amr_run(S)
	emergency_ws(S)
	shutdown_ws(S)
	wall_services(S, [[7, 8], [10, 11], [13, 14], [17, 18]], [[1, 3], [6, 8], [10, 12]], false)
	_labels_ws()


static func _labels_ws() -> void:
	mark(1, 7.1, 3.0, 4.6, "WASH BAY - GANTRY + UNDERBODY JETS - WATER RECYCLED")
	mark(2, 10.4, 2.0, 4.6, "BAY 1 - INSPECTION PIT - EXHAUST EXTRACTION")
	mark(3, 13.1, 2.0, 4.6, "BAY 2 - POWERPACK OUT ON THE CRANE")
	mark(4, 16.9, 2.0, 9.4, "BAYS 3 + 4 - MB-10 LEVIATHAN (TWO-BAY BORER) - CUTTER CHANGE")
	mark(5, 14.5, 1.0, CRANE_Z + 0.6, "32 T BRIDGE CRANE - TWO BRIDGES")
	mark(6, 5.7, 11.7, 3.2, "POWERPACK SHOP - JIB CRANE")
	mark(7, 9.4, 11.8, 4.0, "ENGINE TEST CELL")
	mark(8, 13.1, 11.7, 6.4, "PARTS STORE + TOOL CRIB")
	mark(9, 17.6, 10.7, 3.0, "TRACK + WHEEL SHOP - INFLATION CAGE")
	mark(10, 17.6, 13.2, 2.4, "WORKSHOP OFFICE - JOB BOARD")
	mark(11, 7.5, -0.5, 4.2, "WASH WATER PLANT")
	mark(12, 10.5, -0.5, 4.2, "POL STORE")
	mark(13, 13.5, -0.5, 4.2, "WELD + FABRICATION")
	mark(14, 17.5, -0.5, 4.2, "BATTERY SHOP")
	mark(15, -0.5, 2.0, 4.2, "COMPRESSOR ROOM")
	mark(16, -0.5, 7.0, 4.4, "PAINT + BLAST BOOTH (VEHICLE TUNNEL)")
	mark(17, -0.5, 11.0, 4.2, "ELECTRONICS + CALIBRATION")


# ------------------------------------------------------------------ wash bay
static func wash_bay(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, WB[0], WB[1], WB[2], WB[3], 0.0, 0.02, Color8(120, 128, 134))
	for gy in [1.6, 2.4, 3.2, 4.0]:   # grated trench drain
		bx(pt, 6.9, 7.35, gy, gy + 0.5, 0.02, 0.03, Color8(50, 54, 56))
		for k in 5:
			ln(pt, Vector3(6.9, gy + 0.1 * k, 0.031), Vector3(7.35, gy + 0.1 * k, 0.031), Color8(90, 94, 96))
	# side screens (splash walls to 3 m), strip curtain at the door
	for sx in [WB[0], WB[1]]:
		bx(pt, sx - 0.03, sx + 0.03, WB[2], WB[3], 0.0, 3.0, Color8(176, 184, 188))
	for k in 18:
		var cx = WB[0] + 0.1 + k * 0.12
		ln(pt, Vector3(cx, WB[3], 3.0), Vector3(cx, WB[3], 0.4), Color(0.7, 0.85, 0.95, 0.5), Vector3(0, 1, 0))
	bx(pt, WB[0], WB[1], WB[3] - 0.03, WB[3] + 0.03, 3.0, 3.15, STEEL_D)
	veh(S, "mb03", VIPER, -PI * 0.5)
	# travelling wash gantry on floor rails: posts each side, top beam, spray bars; walks the length and back
	var gy = 1.6 + 2.8 * (0.5 - 0.5 * cos(TAU * PH)) if running() else 1.6   # parked at the far end unless running
	for sx in [6.25, 8.0]:
		bx(pt, sx - 0.05, sx + 0.05, gy - 0.05, gy + 0.05, 0.08, 3.6, STEEL_L)   # rides on its rail
		bx(pt, sx - 0.06, sx + 0.06, 1.2, 4.8, 0.0, 0.08, STEEL_D)   # rail
	bx(pt, 6.2, 8.05, gy - 0.06, gy + 0.06, 3.6, 3.8, STEEL_L)
	if not running():
		cabinet(pt, 8.32, 8.5, 4.2, 4.7, 1.6, Color8(80, 88, 96))
		if STATE == "shutdown":
			bx(pt, 8.31, 8.33, 4.35, 4.5, 0.9, 1.2, RED)   # control box tagged out
		return
	for k in 9:   # spray: from the top bar and both posts
		var sx2 = 6.45 + k * 0.17
		var ph = fposmod(PH * 16.0 + k * 0.3, 1.0)
		ln(pt, Vector3(sx2, gy, 3.55), Vector3(sx2 + 0.03, gy + 0.05, 3.55 - 1.0 - ph), Color8(170, 210, 240))
	for sz in [0.8, 1.6, 2.4]:
		ln(pt, Vector3(6.3, gy, sz), Vector3(6.75, gy + 0.05, sz - 0.2), Color8(170, 210, 240))
		ln(pt, Vector3(7.95, gy, sz), Vector3(7.5, gy + 0.05, sz - 0.2), Color8(170, 210, 240))
	glow(pt, Vector3(7.12, gy, 1.6), 2.2, Color(0.8, 0.9, 1.0, 0.25))
	for ux in [6.6, 7.65]:   # underbody jets in the floor
		ln(pt, Vector3(ux, gy, 0.05), Vector3(ux, gy, 0.6 + 0.2 * sin(TAU * PH * 12.0)), Color8(170, 210, 240))
	# wash operator with a lance at the door, the control box
	cabinet(pt, 8.32, 8.5, 4.2, 4.7, 1.6, Color8(80, 88, 96))
	fig(S, WASHER, 8.6, 4.85, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


# ------------------------------------------------------------------ bay 1: Ironclad over the inspection pit
static func bay1(S: Array) -> void:
	var pt = M.part(S, 1)
	# the pit: open slot with yellow edge, lights along both walls, steps at the south end
	pg(pt, [Vector3(10.1, 1.4, 0.01), Vector3(10.65, 1.4, 0.01), Vector3(10.65, 4.7, 0.01), Vector3(10.1, 4.7, 0.01)], Color8(28, 30, 32))
	haz(pt, Vector3(10.1, 1.4, 0.02), Vector3(10.1, 4.7, 0.02), 14, Vector3(0, 0, 1))
	haz(pt, Vector3(10.65, 1.4, 0.02), Vector3(10.65, 4.7, 0.02), 14, Vector3(0, 0, 1))
	for ly in [1.8, 2.6, 3.4, 4.2]:
		ln(pt, Vector3(10.12, ly, 0.015), Vector3(10.12, ly + 0.4, 0.015), Color8(250, 240, 190))
		ln(pt, Vector3(10.63, ly, 0.015), Vector3(10.63, ly + 0.4, 0.015), Color8(250, 240, 190))
	for st in 4:
		ln(pt, Vector3(10.15, 4.72 + st * 0.06, 0.02), Vector3(10.6, 4.72 + st * 0.06, 0.02), STEEL_L)
	veh(S, "mb08", IRONCLAD, -PI * 0.5)
	# lube reel bank on the bay 1 / 2 divider (oil, grease, ATF, coolant, air) and an exhaust extraction reel
	_reels(pt, 11.75, 2.0)
	var rear = Vector3(10.38, 4.42, 1.9)
	ln(pt, Vector3(11.7, 4.4, 5.0), Vector3(11.0, 4.5, 3.2), Color8(60, 60, 60))
	ln(pt, Vector3(11.0, 4.5, 3.2), rear, Color8(60, 60, 60))
	cz(pt, 11.7, 4.4, 4.9, 5.3, 0.3, Color8(200, 160, 40), 10)   # exhaust reel drum
	ln(pt, Vector3(11.65, 2.4, 4.6), Vector3(10.9, 2.6, 1.8), Color8(40, 40, 40))   # oil hose to the filler
	# diagnostics cart and the mechanic reading it; the pit mechanic's light moves under the hull
	bx(pt, 11.2, 11.5, 3.3, 3.6, 0.0, 1.0, Color8(200, 60, 50))
	bx(pt, 11.22, 11.48, 3.32, 3.35, 1.0, 1.35, Color8(40, 44, 48))
	if not running():
		return
	fig(S, MECH, 11.45, 3.0, 6, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	var lyp = 1.8 + 2.6 * (0.5 - 0.5 * cos(TAU * PH * 2.0))
	glow(pt, Vector3(10.37, lyp, 0.05), 0.6, Color(1.0, 0.95, 0.7, 0.5))


static func _reels(pt: Dictionary, x: float, y0: float) -> void:
	bx(pt, x - 0.12, x + 0.12, y0, y0 + 1.0, 4.6, 5.3, Color8(70, 76, 82))
	var cols = [Color8(40, 40, 40), Color8(220, 160, 40), Color8(200, 60, 50), Color8(60, 140, 200), Color8(90, 170, 90)]
	for k in 5:
		bx(pt, x - 0.11, x + 0.11, y0 + 0.08 + k * 0.18, y0 + 0.2 + k * 0.18, 4.75, 5.15, cols[k])


# ------------------------------------------------------------------ bay 2: Badger, powerpack out and back on bridge A
static func pack_pos() -> Vector3:
	if not running():
		return PACK_IN
	var hz = 4.6
	var u = PH
	var p = PACK_IN
	var top = Vector3(PACK_IN.x, PACK_IN.y, hz)
	var top2 = Vector3(STAND.x, STAND.y, hz)
	var down = Vector3(STAND.x, STAND.y, 0.75)
	if u < 0.05 or u >= 0.85:
		return PACK_IN
	if u < 0.18:
		return PACK_IN.lerp(top, ss(0.05, 0.18, u))
	if u < 0.28:
		return top.lerp(top2, ss(0.18, 0.28, u))
	if u < 0.36:
		return top2.lerp(down, ss(0.28, 0.36, u))
	if u < 0.55:
		return down
	if u < 0.62:
		return down.lerp(top2, ss(0.55, 0.62, u))
	if u < 0.72:
		return top2.lerp(top, ss(0.62, 0.72, u))
	return top.lerp(PACK_IN, ss(0.72, 0.85, u))


static func bay2(S: Array) -> void:
	var pt = M.part(S, 1)
	veh(S, "mb05", BADGER, -PI * 0.5)
	# the stand at the bay front
	bx(pt, STAND.x - 0.22, STAND.x + 0.22, STAND.y - 0.17, STAND.y + 0.17, 0.0, 0.7, Color8(220, 170, 40))
	# the powerpack: engine block + transmission + cooler, lifting frame on top
	var p = pack_pos()
	bx(pt, p.x - 0.17, p.x + 0.17, p.y - 0.15, p.y + 0.15, p.z, p.z + 1.0, Color8(70, 80, 70))
	bx(pt, p.x - 0.17, p.x - 0.05, p.y - 0.15, p.y + 0.15, p.z + 0.1, p.z + 0.8, Color8(110, 110, 100))
	bx(pt, p.x - 0.15, p.x + 0.15, p.y - 0.13, p.y + 0.13, p.z + 1.0, p.z + 1.08, Color8(230, 190, 40))
	_reels(pt, 14.5, 2.0)
	bx(pt, 12.2, 12.5, 3.7, 4.1, 0.0, 0.9, Color8(200, 60, 50))   # roll cab of tools
	if not running():
		return
	var checking = PH >= 0.36 and PH < 0.55
	fig(S, MECH, 13.6, 4.65, 6, "act_0" if checking and int(PH * 64.0) % 4 < 2 else "idle")
	fig(S, MECH, 12.45, 2.6, 2, "act_0" if PH >= 0.85 or PH < 0.05 else "idle")   # guides the pack in and out


# ------------------------------------------------------------------ bays 3 + 4: Leviathan cutter change, bridge B
static func cutter_pos() -> Vector3:
	if not running():
		return Vector3(RACK.x, RACK.y, 1.2)
	var hz = 9.6
	var rack = Vector3(RACK.x, RACK.y, 1.2)
	var deck = Vector3(DECK_DROP.x, DECK_DROP.y, 7.3)
	var r_up = Vector3(RACK.x, RACK.y, hz)
	var d_up = Vector3(DECK_DROP.x, DECK_DROP.y, hz)
	var u = PH
	if u < 0.05 or u >= 0.95:
		return rack
	if u < 0.12:
		return rack.lerp(r_up, ss(0.05, 0.12, u))
	if u < 0.32:
		return r_up.lerp(d_up, ss(0.12, 0.32, u))
	if u < 0.40:
		return d_up.lerp(deck, ss(0.32, 0.40, u))
	if u < 0.70:
		return deck
	if u < 0.76:
		return deck.lerp(d_up, ss(0.70, 0.76, u))
	if u < 0.88:
		return d_up.lerp(r_up, ss(0.76, 0.88, u))
	return r_up.lerp(rack, ss(0.88, 0.95, u))


static func bays34(S: Array) -> void:
	var pt = M.part(S, 1)
	veh(S, "mb10", LEVI, 0.0)
	# scaffold tower at the cutterhead: four posts, three decks with toe boards and rails, a ladder
	var x0 = SCAF[0]
	var x1 = SCAF[1]
	var y0 = SCAF[2]
	var y1 = SCAF[3]
	for px in [x0, x1]:
		for py in [y0, y1]:
			bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, 0.0, 8.3, STEEL_L)
	for dz in [2.4, 4.8, 7.2]:
		bx(pt, x0, x1, y0, y1, dz - 0.08, dz, Color8(160, 120, 60))
		ln(pt, Vector3(x1, y0, dz + 1.0), Vector3(x1, y1, dz + 1.0), YEL)
		ln(pt, Vector3(x0, y0, dz + 1.0), Vector3(x1, y0, dz + 1.0), YEL)
		ln(pt, Vector3(x0, y1, dz + 1.0), Vector3(x1, y1, dz + 1.0), YEL)
	for k in 26:
		ln(pt, Vector3(x1 + 0.03, y1 - 0.3, 0.3 * k), Vector3(x1 + 0.03, y1 - 0.15, 0.3 * k), STEEL_L, Vector3(1, 0, 0))
	pt["scaffold"] = {"f": range(pt.f.size()), "dec": range(pt.dec.size())}   # B-346: what the exporter lifts out as the scaffold layer (marks only, nothing drawn)
	# the disc-cutter rack in bay 4 (crates of discs) and the pallet on the hook
	bx(pt, RACK.x - 0.3, RACK.x + 0.3, RACK.y - 0.3, RACK.y + 0.3, 0.0, 0.6, Color8(120, 90, 60))
	bx(pt, RACK.x - 0.3, RACK.x + 0.3, RACK.y - 0.3, RACK.y + 0.3, 0.6, 0.65, STEEL_D)
	var c = cutter_pos()
	var worn = PH >= 0.70 or PH < 0.05
	var pallet0: int = pt.f.size()
	bx(pt, c.x - 0.15, c.x + 0.15, c.y - 0.15, c.y + 0.15, c.z, c.z + 0.12, Color8(150, 110, 70))
	for k in 4:
		cz(pt, c.x - 0.07 + (k % 2) * 0.14, c.y - 0.07 + (k / 2) * 0.14, c.z + 0.12, c.z + 0.42, 0.22, Color8(140, 90, 60) if worn else Color8(200, 200, 196), 10)
	if running():   # the pallet travels to the scaffold's top deck: it goes with the scaffold (the stopped states leave it on its rack)
		pt.scaffold.f.append_array(range(pallet0, pt.f.size()))
	bx(pt, 14.75, 15.05, 4.5, 4.8, 0.0, 1.1, Color8(80, 88, 96))   # job-card stand
	if not running():
		return
	# the cutter crew: one per deck; they work the discs .42-.70
	var work = PH >= 0.42 and PH < 0.70
	var crew0 = S.size()
	fig(S, MECH, 19.0, 2.3, 4, "act_0" if work and int(PH * 64.0) % 4 < 2 else "idle", 2.4)
	fig(S, MECH, 19.0, 3.4, 4, "act_0" if work and int(PH * 64.0 + 1.0) % 4 < 2 else "idle", 4.8)
	fig(S, MECH, 18.95, 2.6, 4, "act_0" if work and int(PH * 64.0 + 2.0) % 4 < 2 else "idle", 7.2)
	for i in range(crew0, S.size()):
		S[i]["scaffold"] = {}
	if work and int(PH * 32.0) % 3 == 0:   # impact wrench sparks at the cutter face
		(pt.scaffold.dec as Array).append(pt.dec.size())
		glow(pt, Vector3(18.65, 2.9, 5.0), 0.5, Color(1.0, 0.8, 0.4, 0.45))
	fig(S, MECH, 15.2, 4.7, 7, "idle")   # the borer's crew chief with the job card


# ------------------------------------------------------------------ the bridge crane (two bridges on one runway)
static func crane(S: Array) -> void:
	var pt = M.part(S, 1)
	for cx in COLS:
		for cy in [1.0, 5.0]:
			bx(pt, cx - 0.05, cx + 0.05, cy - 0.05, cy + 0.05, 0.0, CRANE_Z - 0.5, Color8(220, 170, 40))   # the beam sits on it
	for cy in [1.0, 5.0]:
		bx(pt, COLS[0], COLS[COLS.size() - 1], cy - 0.06, cy + 0.06, CRANE_Z - 0.5, CRANE_Z, Color8(200, 150, 30))
	if STATE == "shutdown":   # parked at the runway ends, hooks up, locked out
		_bridge(pt, 9.35, 3.0, CRANE_Z - 1.2)
		_bridge(pt, 19.5, 3.0, CRANE_Z - 1.2)
		bx(pt, 9.0, 9.05, 4.85, 4.95, 1.2, 1.5, RED)
		return
	# bridge A stays over bay 2 (x 13.1): trolley and hook follow the powerpack
	var p = pack_pos()
	_bridge(pt, PACK_IN.x, p.y, p.z + 1.08)
	# bridge B follows the cutter pallet
	var c = cutter_pos()
	_bridge(pt, c.x, c.y, c.z + 0.42)


static func _bridge(pt: Dictionary, x: float, ty: float, hook_z: float) -> void:
	bx(pt, x - 0.12, x + 0.12, 0.98, 5.02, CRANE_Z + 0.05, CRANE_Z + 0.5, Color8(240, 190, 40))   # girder between the end trucks
	for ey in [0.9, 5.1]:
		bx(pt, x - 0.2, x + 0.2, ey - 0.08, ey + 0.08, CRANE_Z, CRANE_Z + 0.55, Color8(200, 150, 30))   # end trucks ride on the beams
	bx(pt, x - 0.18, x + 0.18, ty - 0.12, ty + 0.12, CRANE_Z + 0.5, CRANE_Z + 0.95, Color8(80, 88, 96))   # trolley
	rod(pt, Vector3(x - 0.03, ty, CRANE_Z + 0.5), Vector3(x - 0.03, ty, hook_z + 0.3), 0.02, Color8(40, 40, 40))
	rod(pt, Vector3(x + 0.03, ty, CRANE_Z + 0.5), Vector3(x + 0.03, ty, hook_z + 0.3), 0.02, Color8(40, 40, 40))
	bx(pt, x - 0.06, x + 0.06, ty - 0.05, ty + 0.05, hook_z + 0.05, hook_z + 0.3, Color8(240, 190, 40))   # hook block


# ------------------------------------------------------------------ powerpack shop
static func powerpack_shop(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, PPS[0], PPS[1], PPS[2], PPS[3], 0.0, 0.02, Color8(132, 136, 130))
	wallx(pt, PPS[2], PPS[0], PPS[1], [[5.4, 6.4]], 2.4)
	# stand A: a mated powerpack; stand B: engine and transmission split apart for the rebuild
	for st in [[5.0, 12.6], [6.7, 12.6]]:
		bx(pt, st[0] - 0.4, st[0] + 0.4, st[1] - 0.3, st[1] + 0.3, 0.0, 0.6, Color8(220, 170, 40))
	bx(pt, 4.7, 5.3, 12.4, 12.8, 0.6, 1.6, Color8(70, 80, 70))
	bx(pt, 6.35, 6.75, 12.4, 12.8, 0.6, 1.5, Color8(70, 80, 70))     # engine
	bx(pt, 6.85, 7.05, 12.42, 12.78, 0.6, 1.3, Color8(110, 110, 100))   # transmission, apart
	# jib crane: pillar, arm swings between the stands (.2-.35 to B, .7-.85 back to A)
	cz(pt, 5.85, 11.4, 0.0, 3.6, 0.2, Color8(220, 170, 40), 10)
	var ang = lerpf(PI * 0.35, PI * 0.65, float(trk([[0.0, 0.0], [0.2, 0.0], [0.35, 1.0], [0.7, 1.0], [0.85, 0.0], [1.0, 0.0]]))) if running() else PI * 0.35
	var tip = Vector3(5.85 + 1.2 * cos(ang), 11.4 + 1.2 * sin(ang), 3.4)
	ln(pt, Vector3(5.85, 11.4, 3.4), tip, Color8(220, 170, 40))
	ln(pt, tip, tip - Vector3(0.0, 0.0, 1.4), Color8(40, 40, 40))
	# parts bins and the bench with a vice
	bx(pt, 4.1, 4.4, 10.3, 11.8, 0.0, 1.8, Color8(60, 100, 160))
	bx(pt, 6.6, 7.4, 10.15, 10.4, 0.0, 0.9, Color8(150, 120, 80))
	if running():
		fig(S, MECH, 6.0, 12.1, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		fig(S, MECH, 4.65, 11.9, 3, "act_0" if int(PH * 32.0 + 2.0) % 6 < 2 else "idle")


# ------------------------------------------------------------------ engine test cell (enclosed, window to the aisle)
static func test_cell(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, CELL[0], CELL[1], CELL[2], CELL[3], 0.0, 0.02, Color8(110, 114, 116))
	for e in [[CELL[0], CELL[2], CELL[0], CELL[3]], [CELL[1], CELL[2], CELL[1], CELL[3]]]:
		bx(pt, e[0] - 0.06, e[0] + 0.06, CELL[2], CELL[3], 0.0, 3.2, Color8(150, 154, 150))
	bx(pt, CELL[0], CELL[1], CELL[2] - 0.06, CELL[2] + 0.06, 0.0, 1.0, Color8(150, 154, 150))   # window sill
	pg(pt, [Vector3(CELL[0], CELL[2], 1.0), Vector3(CELL[1], CELL[2], 1.0), Vector3(CELL[1], CELL[2], 2.6), Vector3(CELL[0], CELL[2], 2.6)], Color(0.6, 0.8, 0.9, 0.2), Vector3(0, -1, 0))
	bx(pt, CELL[0], CELL[1], CELL[2] - 0.06, CELL[2] + 0.06, 2.6, 3.2, Color8(150, 154, 150))
	var run = running() and PH >= 0.1 and PH < 0.9
	var jit = 0.008 * sin(TAU * PH * 40.0) if run else 0.0
	# test bed: powerpack on its stand, cardan shaft to the brake, exhaust to the stack, cooling unit
	bx(pt, 8.7, 9.6, 11.3, 12.0, 0.0, 0.5, STEEL_D)
	bx(pt, 8.8 + jit, 9.35 + jit, 11.45, 11.85, 0.5, 1.5, Color8(70, 80, 70))
	bx(pt, 9.75, 10.2, 11.4, 11.9, 0.0, 1.2, Color8(60, 110, 170))   # eddy-current brake
	rod(pt, Vector3(9.35, 11.65, 1.0), Vector3(9.75, 11.65, 1.0), 0.06, STEEL_L)
	if run:
		for k in 3:
			var a = TAU * (PH * 30.0 + k / 3.0)
			ln(pt, Vector3(9.55, 11.65 + 0.03 * cos(a), 1.0 + 0.1 * sin(a)), Vector3(9.6, 11.65 + 0.03 * cos(a), 1.0 + 0.1 * sin(a)), YEL)
	rod(pt, Vector3(9.0, 11.65, 1.5), Vector3(9.0, 11.65, 3.0), 0.12, Color8(120, 110, 100))
	rod(pt, Vector3(9.0, 13.2, 3.0), Vector3(9.0, 13.2, 7.0), 0.18, Color8(120, 110, 100))   # stack up through the roof
	ln(pt, Vector3(9.0, 11.65, 3.0), Vector3(9.0, 13.2, 3.0), Color8(120, 110, 100))
	if run:
		glow(pt, Vector3(9.0, 13.2, 7.2), 0.8, Color(0.9, 0.85, 0.8, 0.25 + 0.1 * sin(TAU * PH * 6.0)))
	bx(pt, 8.4, 8.8, 12.9, 13.4, 0.0, 1.6, Color8(170, 176, 180))   # cooling unit
	lamp(pt, 10.3, 9.93, 2.8, true, not run and STATE != "emergency")
	cabinet(pt, 8.6, 9.6, 9.6, 9.85, 1.0, Color8(60, 66, 72))   # control desk at the window
	if running():
		fig(S, MECH, 9.1, 9.45, 4, "act_0" if run and int(PH * 32.0) % 4 < 2 else "idle")
	if STATE == "emergency":   # CO2 flood in the sealed cell
		for k in 10:
			var fx = 8.45 + 1.9 * fposmod(k * 0.37 + PH, 1.0)
			var fy = 10.3 + 3.0 * (0.5 + 0.5 * sin(TAU * (k * 0.61 + PH)))
			glow(pt, Vector3(fx, fy, 0.5 + 0.2 * (k % 6)), 1.0, Color(0.9, 0.92, 0.95, 0.35))
	if STATE == "shutdown":
		bx(pt, 10.25, 10.3, 10.6, 10.8, 1.2, 1.5, RED)   # test bed locked out


# ------------------------------------------------------------------ parts store + tool crib
static func parts_store(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, PARTS[0], PARTS[1], PARTS[2], PARTS[3], 0.0, 0.02, Color8(128, 130, 136))
	# issue counter on the aisle side, the clerk behind it, mesh cage walls of the crib
	bx(pt, 11.5, 13.5, 10.1, 10.4, 0.0, 1.05, Color8(150, 120, 80))
	if running():
		fig(S, WORKER, 12.4, 10.75, 0, "act_0" if (PH >= 0.05 and PH < 0.1) or (PH >= 0.5 and PH < 0.55) else "idle")
	for e in [[PARTS[0], 10.0, PARTS[0], 13.5]]:
		bx(pt, e[0] - 0.03, e[0] + 0.03, e[1], e[3], 0.0, 2.6, Color8(120, 126, 130))
	# three vertical lift modules: tall cabinets, the access window shows a tray moving up and down
	for i in 3:
		var vx = 11.75 + i * 0.85
		bx(pt, vx - 0.3, vx + 0.3, 11.8, 12.8, 0.0, 6.0, Color8(210, 214, 216))
		var tz = 1.0 + 3.5 * (0.5 - 0.5 * cos(TAU * (PH * 2.0 + i * 0.33))) if running() else 1.0
		pg(pt, [Vector3(vx - 0.2, 11.799, 0.9), Vector3(vx + 0.2, 11.799, 0.9), Vector3(vx + 0.2, 11.799, 1.4), Vector3(vx - 0.2, 11.799, 1.4)], Color8(40, 44, 48), Vector3(0, -1, 0))
		ln(pt, Vector3(vx - 0.2, 11.798, tz), Vector3(vx + 0.2, 11.798, tz), Color8(240, 200, 60), Vector3(0, -1, 0))
	# pallet racking on the east side, two levels of crates
	for e in [10.6, 11.9, 13.2]:
		bx(pt, 14.3, 14.35, e - 0.03, e + 0.03, 0.0, 3.0, BLUE)
		bx(pt, 14.85, 14.9, e - 0.03, e + 0.03, 0.0, 3.0, BLUE)
	for lv in 2:
		bx(pt, 14.3, 14.9, 10.6, 13.2, 0.2 + lv * 1.4, 0.28 + lv * 1.4, ORANGE)
		for k in 3:
			bx(pt, 14.4, 14.8, 10.75 + k * 0.8, 11.3 + k * 0.8, 0.28 + lv * 1.4, 1.1 + lv * 1.4, Color8(150, 120, 80))


# ------------------------------------------------------------------ track + wheel shop
static func track_shop(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, TRACK[0], TRACK[1], TRACK[2], TRACK[3], 0.0, 0.02, Color8(126, 128, 122))
	# tyre changer (a wheel turning on its clamp table)
	bx(pt, 16.1, 16.7, 10.0, 10.6, 0.0, 0.9, Color8(200, 60, 50))
	var a = TAU * PH * 3.0 if running() else 0.0
	cz(pt, 16.4, 10.3, 0.9, 1.25, 1.1, Color8(40, 40, 40), 16)
	ln(pt, Vector3(16.4, 10.3, 1.26), Vector3(16.4 + 0.25 * cos(a), 10.3 + 0.25 * sin(a), 1.26), STEEL_L)
	# inflation cage (tyre inside while it is inflated .20-.60, lamp red), the inflation line from outside
	var cage = [17.2, 18.0, 9.8, 10.6]
	for px in [cage[0], cage[1]]:
		for py in [cage[2], cage[3]]:
			bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, 0.0, 2.0, Color8(200, 160, 40))
	for k in 6:
		ln(pt, Vector3(cage[0], cage[2] + k * 0.16, 0.0), Vector3(cage[0], cage[2] + k * 0.16, 2.0), Color8(200, 160, 40), Vector3(-1, 0, 0))
		ln(pt, Vector3(cage[0] + k * 0.16, cage[3], 0.0), Vector3(cage[0] + k * 0.16, cage[3], 2.0), Color8(200, 160, 40), Vector3(0, 1, 0))
	var infl = running() and PH >= 0.2 and PH < 0.6
	bx(pt, 17.45, 17.75, 10.05, 10.35, 0.0, 1.3, Color8(40, 40, 40))   # tyre standing in the cage
	lamp(pt, 18.05, 9.78, 2.1, true, not infl)
	if running():
		fig(S, MECH, 17.6, 11.0, 4, "act_0" if infl else "idle")
	# track link press: frame, ram strokes, a track run on its pallet
	bx(pt, 18.6, 19.2, 10.3, 10.9, 0.0, 0.8, STEEL_D)
	bx(pt, 18.6, 18.7, 10.3, 10.9, 0.8, 2.4, STEEL_D)
	bx(pt, 19.1, 19.2, 10.3, 10.9, 0.8, 2.4, STEEL_D)
	bx(pt, 18.6, 19.2, 10.3, 10.9, 2.4, 2.6, STEEL_D)
	var ram = 1.5 - 0.5 * maxf(0.0, sin(TAU * PH * 4.0)) if running() else 1.5
	bx(pt, 18.8, 19.0, 10.5, 10.7, ram, 2.4, Color8(200, 200, 196))
	for k in 6:
		bx(pt, 16.0 + k * 0.32, 16.28 + k * 0.32, 11.4, 11.8, 0.0, 0.25, Color8(60, 60, 58))
	if running():
		fig(S, MECH, 18.9, 11.2, 4, "act_0" if int(PH * 64.0) % 8 < 3 else "idle")


# ------------------------------------------------------------------ office
static func office(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, OFFICE[0], OFFICE[1], OFFICE[2], OFFICE[3], 0.0, 0.02, Color8(120, 110, 96))
	wallx(pt, OFFICE[2], OFFICE[0], OFFICE[1], [[17.3, 17.9]], 2.4)
	for dx in [16.3, 18.9]:
		bx(pt, dx - 0.35, dx + 0.35, 13.3, 13.6, 0.72, 0.78, Color8(170, 160, 140))
		bx(pt, dx - 0.15, dx + 0.15, 13.55, 13.6, 0.78, 1.15, Color8(40, 44, 48))
	bx(pt, 15.8, 15.9, 12.9, 13.6, 0.8, 2.2, Color8(30, 34, 38))   # job board
	pg(pt, [Vector3(15.91, 12.95, 0.9), Vector3(15.91, 13.55, 0.9), Vector3(15.91, 13.55, 2.1), Vector3(15.91, 12.95, 2.1)], Color8(60, 110, 170), Vector3(1, 0, 0))
	if running():
		fig(S, WORKER, 16.3, 13.05, 4, "idle")
	if STATE != "emergency":
		fig(S, WORKER, 18.9, 13.05, 4, "act_0" if int(PH * 32.0) % 8 < 4 else "idle")


static func wallx(pt: Dictionary, y: float, x0: float, x1: float, gaps := [], gh := 0.0) -> void:
	var segs: Array = []
	var a = x0
	for g in gaps:
		if g[0] > a:
			segs.append(Vector2(a, g[0]))
		a = g[1]
	if a < x1:
		segs.append(Vector2(a, x1))
	for s in segs:
		bx(pt, s.x, s.y, y - 0.03, y + 0.03, 0.0, 1.1, Color8(206, 210, 206))
		if gh > 1.2:
			pg(pt, [Vector3(s.x, y + 0.03, 1.1), Vector3(s.y, y + 0.03, 1.1), Vector3(s.y, y + 0.03, gh), Vector3(s.x, y + 0.03, gh)],
				Color(0.62, 0.82, 0.9, 0.18), Vector3(0, 1, 0))
			ln(pt, Vector3(s.x, y + 0.03, gh), Vector3(s.y, y + 0.03, gh), STEEL_L)


# ------------------------------------------------------------------ the AMR parts cart
static func amr_pose() -> Dictionary:
	var to2 = [COUNTER, Vector2(COUNTER.x, 7.4), Vector2(13.8, 7.4), Vector2(13.8, 5.35)]
	var to1 = [COUNTER, Vector2(COUNTER.x, 7.4), Vector2(11.2, 7.4), Vector2(11.2, 5.35)]
	var u = PH
	if u < 0.10:
		return {"p": COUNTER, "yaw": -PI * 0.5, "load": u >= 0.05}
	if u < 0.25:
		var q = along(to2, ss(0.10, 0.25, u))
		return {"p": q.p, "yaw": q.yaw, "load": true}
	if u < 0.30:
		return {"p": to2[3], "yaw": -PI * 0.5, "load": u < 0.28}
	if u < 0.45:
		var b2 = to2.duplicate()
		b2.reverse()
		var q2 = along(b2, ss(0.30, 0.45, u))
		return {"p": q2.p, "yaw": q2.yaw, "load": false}
	if u < 0.55:
		return {"p": COUNTER, "yaw": PI * 0.5, "load": u >= 0.5}
	if u < 0.68:
		var q3 = along(to1, ss(0.55, 0.68, u))
		return {"p": q3.p, "yaw": q3.yaw, "load": true}
	if u < 0.72:
		return {"p": to1[3], "yaw": -PI * 0.5, "load": u < 0.70}
	if u < 0.88:
		var b1 = to1.duplicate()
		b1.reverse()
		var q4 = along(b1, ss(0.72, 0.88, u))
		return {"p": q4.p, "yaw": q4.yaw, "load": false}
	return {"p": COUNTER, "yaw": PI * 0.5, "load": false}


static func amr_run(S: Array) -> void:
	var a = amr_pose() if running() else {"p": COUNTER, "yaw": PI * 0.5, "load": false}   # parked on charge at the counter
	var T2 = amr(S, (a.p as Vector2).x, (a.p as Vector2).y, float(a.yaw))
	if bool(a.load):
		var pa = M.part(S, 1)
		L.bx(pa, T2, -0.6, 0.6, -0.4, 0.4, 0.5, 1.0, L.rp(Color8(60, 100, 160)))


# ------------------------------------------------------------------ back shops seen through their doors
static func _peek_wash(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 7.0, 8.0, -3.0, -1.0, -0.02, 0.0, Color8(110, 116, 118))
	cz(pt, 7.5, -2.4, 0.0, 2.4, 1.3, Color8(170, 176, 180), 14)   # settling tank
	rod(pt, Vector3(7.2, -1.2, 0.6), Vector3(7.8, -1.2, 0.6), 0.1, Color8(70, 130, 210))


static func _peek_pol(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 10.0, 11.0, -3.0, -1.0, -0.02, 0.0, Color8(110, 104, 90))
	for k in 3:
		cz(pt, 10.25 + k * 0.25, -1.4, 0.0, 0.9, 0.3, [Color8(40, 40, 40), Color8(220, 160, 40), Color8(60, 140, 200)][k], 10)
	cz(pt, 10.5, -2.5, 0.0, 2.6, 1.2, Color8(150, 120, 60), 14)


static func _peek_weld(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 13.0, 14.0, -3.0, -1.0, -0.02, 0.0, Color8(96, 98, 100))
	bx(pt, 13.2, 13.8, -2.6, -1.8, 0.0, 0.85, Color8(70, 70, 70))   # cutting table
	if int(PH * 32.0) % 3 != 0:
		glow(pt, Vector3(13.5, -2.2, 1.0), 0.7, Color(0.7, 0.85, 1.0, 0.5))
	fig(S, MECH, 13.5, -1.6, 0, "act_0")


static func _peek_battery(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 17.0, 18.0, -3.0, -1.0, -0.02, 0.0, Color8(100, 106, 110))
	for k in 3:
		bx(pt, 17.15 + k * 0.28, 17.35 + k * 0.28, -2.8, -2.5, 0.0, 1.4, Color8(60, 66, 72))
		cz(pt, 17.25 + k * 0.28, -2.49, 1.2, 1.3, 0.05, Color8(110, 220, 120) if (k + int(PH * 8.0)) % 3 != 0 else Color8(240, 170, 40), 6)


static func _peek_comp(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 1.0, 3.0, -0.02, 0.0, Color8(100, 104, 100))
	bx(pt, -2.6, -1.6, 1.3, 1.9, 0.0, 1.4, Color8(60, 110, 170))
	cz(pt, -2.0, 2.5, 0.0, 2.2, 0.6, Color8(190, 70, 60), 12)


static func _peek_paint(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 6.0, 8.0, -0.02, 0.0, Color8(90, 92, 98))
	for k in 6:
		ln(pt, Vector3(-2.9, 6.1 + k * 0.33, 3.5), Vector3(-1.1, 6.1 + k * 0.33, 3.5), Color8(220, 220, 220))
	glow(pt, Vector3(-2.0, 7.0, 1.6), 1.6, Color(0.75, 0.8, 0.7, 0.25 + 0.1 * sin(TAU * PH * 3.0)))


static func _peek_elec(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 10.0, 12.0, -0.02, 0.0, Color8(120, 110, 96))
	bx(pt, -2.8, -2.4, 10.3, 11.7, 0.72, 0.8, Color8(170, 160, 140))
	cabinet(pt, -2.9, -2.6, 10.4, 11.0, 1.9, Color8(60, 66, 72))
	fig(S, WORKER, -1.9, 11.0, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")



# ------------------------------------------------------------------ EMERGENCY (fire alarm)
static func strobe(pt: Dictionary, x: float, y: float, z: float) -> void:
	cz(pt, x, y, z, z + 0.15, 0.1, Color8(200, 30, 20), 8)
	var on = 0.5 + 0.5 * cos(TAU * (PH * 8.0 + x * 0.13 + y * 0.07))
	glow(pt, Vector3(x, y, z + 0.1), 1.4, Color(1.0, 0.15, 0.1, 0.12 + 0.3 * on))


static func emergency_ws(S: Array) -> void:
	if STATE != "emergency":
		return
	var pt = M.part(S, 1)
	for sp in [[3.0, 0.15, 5.6], [10.0, 0.15, 5.6], [17.0, 0.15, 5.6], [0.15, 6.0, 5.6], [0.15, 11.0, 5.6], [19.85, 8.0, 5.6], [9.4, 9.9, 3.3]]:
		strobe(pt, sp[0], sp[1], sp[2])
	# everyone from the hall at the muster point in the drive aisle; the warden counts along the rows
	var kits = [MECH, MECH, MECH, MECH, MECH, MECH, MECH, MECH, MECH, MECH, WASHER, WORKER, WORKER, WORKER]
	var i = 0
	for ry in [6.2, 6.7, 7.2, 7.7]:
		for rx in [5.8, 6.35, 6.9, 7.45]:
			if i < kits.size():
				fig(S, kits[i], rx, ry, 2, "idle" if (i + int(PH * 16.0)) % 7 != 0 else "act_0")
			i += 1
	var wy = 6.0 + 1.9 * (0.5 - 0.5 * cos(TAU * PH))
	fig(S, WARDEN_WS, 8.15, wy, 4 if sin(TAU * PH) > 0.0 else 0, "walk_%d" % (int(PH * 64.0) % 6))
	# fire team at the test cell (CO2 flooding inside), extinguisher trolley
	fig(S, WARDEN_WS, 10.75, 9.6, 6, "act_0")
	fig(S, WARDEN_WS, 10.75, 10.1, 6, "idle")
	bx(pt, 11.0, 11.25, 9.75, 9.95, 0.0, 1.0, RED)
	mark(18, 6.7, 7.0, 2.6, "FIRE ALARM - MUSTER POINT - WARDEN HEAD COUNT")
	mark(19, 9.4, 11.8, 4.2, "TEST CELL CO2 FLOOD - FIRE TEAM STANDING BY")


# ------------------------------------------------------------------ SHUTDOWN (end of shift)
static func shutdown_ws(S: Array) -> void:
	if STATE != "shutdown":
		return
	var pt = M.part(S, 1)
	for sp in [[3.0, 0.15, 5.6], [17.0, 0.15, 5.6], [0.15, 11.0, 5.6]]:
		cz(pt, sp[0], sp[1], sp[2], sp[2] + 0.15, 0.1, Color8(220, 150, 30), 8)
		glow(pt, Vector3(sp[0], sp[1], sp[2] + 0.1), 1.2, Color(1.0, 0.65, 0.15, 0.1 + 0.15 * (0.5 + 0.5 * cos(TAU * PH * 2.0))))
	# ride-on floor scrubber working the drive aisle west -> east and back
	var sx = 4.0 + 14.5 * (0.5 - 0.5 * cos(TAU * PH))
	var east = sin(TAU * PH) > 0.0
	bx(pt, sx - 0.25, sx + 0.25, 7.95, 8.25, 0.15, 1.0, Color8(60, 120, 200))   # body on its squeegee skirt
	bx(pt, sx - 0.3, sx + 0.3, 7.9, 8.3, 0.0, 0.15, Color8(40, 40, 40))
	pg(pt, [Vector3(sx - (0.3 if east else -0.3) - 0.9 * (1 if east else -1), 7.95, 0.012), Vector3(sx - (0.3 if east else -0.3), 7.95, 0.012),
		Vector3(sx - (0.3 if east else -0.3), 8.25, 0.012), Vector3(sx - (0.3 if east else -0.3) - 0.9 * (1 if east else -1), 8.25, 0.012)], Color(0.6, 0.7, 0.8, 0.35))
	# the crew lead's round with the checklist: office -> bays -> test cell -> back (along the aisle's south side)
	var pts = [Vector2(17.6, 13.2), Vector2(17.6, 12.4), Vector2(15.4, 12.4), Vector2(15.4, 8.9), Vector2(4.6, 8.9), Vector2(4.6, 6.0),
		Vector2(4.6, 8.9), Vector2(15.4, 8.9), Vector2(15.4, 12.4), Vector2(17.6, 12.4), Vector2(17.6, 13.2)]   # round the track shop
	var q = along(pts, PH)
	var cp: Vector2 = q.p
	fig(S, WORKER, cp.x, cp.y, face_k(float(q.yaw)), "walk_%d" % (int(PH * 64.0) % 6))
	mark(18, 14.5, 1.0, CRANE_Z + 0.6, "CRANE BRIDGES PARKED AT THE RUNWAY ENDS - LOCKED OUT")
	mark(19, 11.0, 8.1, 1.6, "FLOOR SCRUBBER - CREW LEAD'S CHECKLIST ROUND")
