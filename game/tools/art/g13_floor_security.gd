extends "res://tools/art/g13_floor_kit.gd"
## G13 UNDERSTRIKE - SECURITY + COMMAND (bunker floor 1, the entrance level). Layout v1 approved 2026-12-11
## (docs/g13/security/layout_security_v1.json, tools/art/g13_security_wireframe.py). 4 m tiles; z m.
## Game: the Security room "Opens four infantry guard positions at the entrance" (sim/systems/understrike11.gd);
## sealed blast doors slow a raid.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security --frames=0-31 --out=<abs dir>
## LOOP (32 frames) - two people pass through the blast lock, one in, one out; the doors are interlocked (one is
## always shut). At the end of the loop each stands where the other began (same kit, same facing): seamless.
##   inbound  lift .03-.16 -> scan line .16-.22 (arch) -> waits at the outer door .22-.44 -> into the lock .44-.52
##            -> inner door -> out .64-.72 -> spine and main corridor to the comms door .72-.90
##   outbound comms door .03-.20 -> waits at the inner door .20-.26 -> into the lock .26-.32 -> out through the outer
##            door .44-.52 -> exit lane and turnstile, back to the lift .52-.75
##   doors    inner opens .20-.26, shuts .32-.38; outer opens .38-.44, shuts .52-.58; inner opens .58-.64, shuts .72-.78
##   QRF      a ready-room soldier checks in at the armory counter and back; a duty officer walks the watch floor
const COURT := [0.0, 7.5, 5.0, 9.0]
const GP1 := [5.75, 7.25, 3.5, 5.0]
const GP2 := [3.75, 5.25, 9.0, 10.5]
const GP3 := [6.0, 7.5, 9.0, 10.5]
const GATE := [9.5, 11.0, 3.0, 4.5]
const SCAN := [7.5, 8.5, 6.0, 8.0]
const LOCK := [8.5, 11.0, 6.0, 8.0]
const CP := [12.75, 19.5, 1.0, 5.5]
const COMMS := [12.75, 15.5, 6.5, 9.0]
const SECCON := [16.5, 19.5, 6.5, 9.0]
const ARMORY := [12.75, 15.5, 10.0, 13.5]
const READY := [16.5, 19.5, 10.0, 13.5]
const OUTER_X := [8.56, 8.79]
const INNER_X := [10.71, 10.94]
const IN_Y := 6.62
const OUT_Y := 7.75
const LIFT_IN := Vector2(3.0, 4.6)
const COMMS_DOOR := Vector2(15.0, 6.0)
const C_CONC := Color8(150, 146, 136)
const C_SAND := Color8(166, 150, 112)
const C_WALL := Color8(206, 210, 206)

const GUARD_SEC := {"role": "scale", "weapon": "rifle", "wlen": 6.5, "pack": "none", "suit": Color8(72, 80, 62),
	"plate": Color8(56, 62, 50), "helm": Color8(62, 68, 54), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.4, "web": Color8(56, 62, 50)}   # entrance guard: helmet, plate carrier, rifle
const QRF := {"role": "scale", "weapon": "rifle", "wlen": 6.5, "pack": "none", "suit": Color8(64, 74, 58),
	"plate": Color8(50, 56, 46), "helm": Color8(50, 56, 46), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.4, "web": Color8(50, 56, 46)}
const STAFF := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(70, 82, 100),
	"plate": Color8(60, 70, 86), "helm": Color8(40, 40, 44), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.0, "web": Color8(60, 70, 86)}   # command staff
const OFFICER := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(58, 66, 54),
	"plate": Color8(150, 120, 60), "helm": Color8(40, 40, 44), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.0, "web": Color8(150, 120, 60)}  # watch officer
const CREWP := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(110, 104, 92),
	"plate": Color8(90, 84, 72), "helm": Color8(220, 220, 214), "visor": Color8(60, 66, 60), "boot": Color8(40, 40, 40),
	"head": "open", "bulk": 2.0, "web": Color8(90, 84, 72)}   # bunker crew coming and going

## Floor state ("run" only so far; emergency / shutdown views come with the next pass).
static var STATE = "run"


static func running() -> bool:
	return STATE == "run"


static func spec() -> Dictionary:
	STATE = "run"
	var paint: Array = []
	paint += hatch_segs(COURT[0] + 0.1, COURT[2] + 0.1, COURT[1] - 0.1, COURT[3] - 0.1, Color(0.85, 0.3, 0.25, 0.16), 0.7)   # kill zone
	paint += rect_segs(COURT[0] + 0.1, COURT[2] + 0.1, COURT[1] - 0.1, COURT[3] - 0.1, Color(0.9, 0.35, 0.3, 0.6), 0.25)
	paint += _pl([Vector2(7.42, 6.1), Vector2(7.42, 7.95)], Color(0.95, 0.85, 0.2, 0.9))   # stop line at the scan
	paint += _pl([Vector2(3.0, 5.4), Vector2(7.3, 6.62)], Color(0.35, 0.6, 0.95, 0.5))     # walkway in
	paint += _pl([Vector2(7.3, 7.75), Vector2(3.4, 5.4)], Color(0.95, 0.7, 0.3, 0.5))      # walkway out
	paint += hatch_segs(LOCK[0] + 0.05, LOCK[2] + 0.05, LOCK[1] - 0.05, LOCK[3] - 0.05, Color(0.95, 0.78, 0.2, 0.25), 0.45)
	paint += rect_segs(11.3, 0.1, 12.2, 13.9, Color(0.92, 0.92, 0.88, 0.35), 0.3)          # inner spine
	paint += rect_segs(12.3, 5.58, 19.9, 6.42, Color(0.92, 0.92, 0.88, 0.35), 0.3)         # main corridor
	paint += rect_segs(12.3, 9.08, 19.9, 9.92, Color(0.92, 0.92, 0.88, 0.35), 0.3)         # south corridor
	return {
		"name": "SECURITY + COMMAND - THE ENTRANCE LEVEL", "file": "floor_security", "frames": 32, "key": 10,
		"paint": paint, "hall": _hall_build, "bunker_fixtures": true,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - BUNKER FLOOR 1 - LAYOUT V1 - FOUR GUARD POSTS OVER THE ENTRANCE COURT - SCAN LINE - TWO-DOOR BLAST LOCK - COMMAND POST",
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [14.0, 15.0, -3.0, -1.0], "gate": [14, 15], "hd": 4.0, "build": _peek_cbrn},
			{"kind": "room", "axis": "n", "rect": [18.0, 19.0, -3.0, -1.0], "gate": [18, 19], "hd": 4.0, "build": _peek_cable},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 2.0, 3.0], "gate": [2, 3], "hd": 4.0, "build": _peek_rest},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 10.0, 11.0], "gate": [10, 11], "hd": 4.0, "build": _peek_aid},
		],
		"closeups": [
			{"at": [9.7, 7.0, 1.6], "size": [430, 260], "frame": 15, "title": "BLAST LOCK - TWO DOORS, ONE ALWAYS SHUT - THEY PASS INSIDE"},
			{"at": [7.8, 6.8, 1.2], "size": [430, 260], "frame": 6, "title": "SCAN LINE - X-RAY, ARCH, EXIT TURNSTILE - STOP LINE"},
			{"at": [10.2, 3.8, 1.4], "size": [430, 260], "frame": 13, "title": "GATEHOUSE (GUARD POST 4) - ID CHECK, BLAST-DOOR CONTROL"},
			{"at": [6.7, 9.8, 3.2], "size": [430, 260], "frame": 20, "title": "OVERWATCH TOWER (GUARD POST 3) - SEARCHLIGHT OVER THE COURT"},
			{"at": [6.5, 4.3, 1.2], "size": [430, 260], "frame": 3, "title": "GUARD POST 1 - SANGAR ON THE LIFT DOORS"},
			{"at": [16.0, 2.8, 1.6], "size": [430, 260], "frame": 9, "title": "COMMAND POST - WATCH FLOOR FACING THE OPERATING PICTURE"},
			{"at": [18.2, 7.7, 1.4], "size": [430, 260], "frame": 22, "title": "SECURITY CONTROL - CCTV WALL, LOCK INTERLOCK, ALARMS"},
			{"at": [14.1, 11.6, 1.2], "size": [430, 260], "frame": 14, "title": "ARMORY - ISSUE COUNTER, RACKS, AMMUNITION LOCKERS"},
			{"at": [18.0, 11.6, 1.2], "size": [430, 260], "frame": 26, "title": "READY ROOM - THE QUICK REACTION FORCE STANDS BY"},
		],
		"strip_at": [10.0, 6.0, 1.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 2, "text": "CREW OFF THE MAIN LIFT, ACROSS THE COURT UNDER FOUR GUNS", "at": [5.0, 6.0, 1.0]},
			{"frame": 6, "text": "BAG THROUGH THE X-RAY, THROUGH THE ARCH", "at": [7.9, 6.6, 1.2]},
			{"frame": 8, "text": "THE INNER DOOR OPENS FOR THE ONE GOING OUT", "at": [10.8, 7.2, 1.6]},
			{"frame": 11, "text": "INNER SHUT - NOW THE OUTER OPENS", "at": [8.7, 7.0, 1.6]},
			{"frame": 15, "text": "THEY PASS INSIDE THE LOCK", "at": [9.4, 7.0, 1.2]},
			{"frame": 19, "text": "OUTER SHUT - THE INNER OPENS - IN", "at": [10.8, 6.8, 1.6]},
			{"frame": 24, "text": "OUT THROUGH THE TURNSTILE TO THE LIFT", "at": [6.0, 7.2, 1.0]},
			{"frame": 9, "text": "THE WATCH FLOOR FOLLOWS THE OPERATING PICTURE", "at": [16.0, 2.2, 2.0]},
			{"frame": 14, "text": "A QRF SOLDIER CHECKS IN AT THE ARMORY", "at": [13.7, 10.5, 1.0]},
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


static func wally(pt: Dictionary, x: float, y0: float, y1: float, gaps := [], h := 1.1, col := C_WALL) -> void:
	var a = y0
	var segs: Array = []
	for g in gaps:
		if g[0] > a:
			segs.append(Vector2(a, g[0]))
		a = g[1]
	if a < y1:
		segs.append(Vector2(a, y1))
	for sg in segs:
		bx(pt, x - 0.03, x + 0.03, sg.x, sg.y, 0.0, h, col)


static func wallxh(pt: Dictionary, y: float, x0: float, x1: float, gaps := [], h := 1.1, col := C_WALL) -> void:
	var a = x0
	var segs: Array = []
	for g in gaps:
		if g[0] > a:
			segs.append(Vector2(a, g[0]))
		a = g[1]
	if a < x1:
		segs.append(Vector2(a, x1))
	for sg in segs:
		bx(pt, sg.x, sg.y, y - 0.03, y + 0.03, 0.0, h, col)


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	security_wall(S)
	lock(S)
	scan_line(S)
	sangar(S, GP1, "s", 6.5)
	sangar(S, GP2, "n", 4.5)
	overwatch(S)
	gatehouse(S)
	traffic(S)
	command_post(S)
	comms(S)
	security_control(S)
	armory(S)
	ready_room(S)
	qrf_run(S)
	court_kit(S)
	wall_services(S, [[14, 15], [18, 19]], [[2, 3], [10, 11]], false)
	_labels_sec()


static func _labels_sec() -> void:
	mark(1, 3.8, 7.0, 0.6, "ENTRANCE COURT - THE KILL ZONE")
	mark(2, 6.5, 4.25, 2.8, "GUARD POST 1 - SANGAR ON THE LIFT DOORS")
	mark(3, 4.5, 9.75, 2.8, "GUARD POST 2 - SANGAR ON THE STAIR DOORS")
	mark(4, 6.75, 9.75, 5.2, "GUARD POST 3 - OVERWATCH TOWER, SEARCHLIGHT")
	mark(5, 10.2, 3.75, 3.2, "GUARD POST 4 - GATEHOUSE: ID CHECK, BLAST-DOOR CONTROL")
	mark(6, 8.0, 7.0, 2.6, "SCAN LINE - X-RAY, ARCH, EXIT TURNSTILE")
	mark(7, 9.75, 7.0, 4.4, "BLAST LOCK - TWO DOORS IN SERIES, ONE ALWAYS SHUT")
	mark(8, 11.12, 3.0, 4.8, "SECURITY WALL - THE LOCK IS THE ONLY WAY THROUGH")
	mark(9, 16.1, 3.0, 3.8, "COMMAND POST - WATCH FLOOR, OPERATING PICTURE, WATCH OFFICER")
	mark(10, 18.35, 4.9, 2.6, "BRIEFING ROOM")
	mark(11, 14.1, 7.7, 2.6, "COMMS + SERVER ROOM")
	mark(12, 18.0, 7.7, 2.6, "SECURITY CONTROL - CCTV, DOORS, ALARMS")
	mark(13, 14.1, 11.7, 2.4, "ARMORY")
	mark(14, 18.0, 11.7, 2.4, "READY ROOM - QUICK REACTION FORCE")
	mark(15, 14.5, -0.5, 4.2, "CBRN FILTER PLANT")
	mark(16, 18.5, -0.5, 4.2, "CABLE VAULT")
	mark(17, -0.5, 2.5, 4.2, "GUARD REST + LOCKERS")
	mark(18, -0.5, 10.5, 4.2, "ENTRANCE AID POST")


# ------------------------------------------------------------------ blast-lock door timing (0 shut .. 1 open)
static func door_open(which: String) -> float:
	if which == "outer":
		return ss(0.38, 0.44, PH) - ss(0.52, 0.58, PH)
	return ss(0.20, 0.26, PH) - ss(0.32, 0.38, PH) + ss(0.58, 0.64, PH) - ss(0.72, 0.78, PH)


# ------------------------------------------------------------------ security wall
static func security_wall(S: Array) -> void:
	var pt = M.part(S, 1)
	for r in [[0.0, 6.0], [8.0, 14.0]]:
		bx(pt, 11.0, 11.25, r[0], r[1], 0.0, 3.0, C_CONC)
		haz(pt, Vector3(10.999, r[0] + 0.05, 0.25), Vector3(10.999, r[1] - 0.05, 0.25), int((r[1] - r[0]) * 3.0), Vector3(-1, 0, 0))
	# the gatehouse guard's armoured door through the wall behind the booth (always shut)
	pg(pt, [Vector3(10.999, 3.55, 0.0), Vector3(10.999, 4.0, 0.0), Vector3(10.999, 4.0, 2.2), Vector3(10.999, 3.55, 2.2)], Color8(90, 96, 100), Vector3(-1, 0, 0))
	for cy in [1.5, 12.5]:   # cameras on the wall face, watching the court
		bx(pt, 10.88, 10.99, cy - 0.06, cy + 0.06, 2.75, 2.9, Color8(40, 44, 48))


# ------------------------------------------------------------------ blast lock
static func lock(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, LOCK[0], LOCK[1], LOCK[2], LOCK[3], 0.0, 0.02, Color8(120, 118, 110))
	bx(pt, LOCK[0], LOCK[1], 5.9, 6.0, 0.0, 4.0, C_CONC)          # chamber north wall
	bx(pt, 8.85, 10.65, 8.0, 8.1, 0.0, 1.1, C_CONC)               # chamber south wall, cut at 1.1 m to show the lock
	haz(pt, Vector3(8.85, 8.05, 1.101), Vector3(10.65, 8.05, 1.101), 6, Vector3(0, 0, 1))
	for dx in [OUTER_X, INNER_X]:   # door pockets: two side plates and an end cap each
		var x0 = float(dx[0]) - 0.06
		var x1 = float(dx[1]) + 0.06
		bx(pt, x0, x0 + 0.03, 8.0, 10.15, 0.0, 1.1, C_CONC)           # pockets cut at 1.1 m too
		bx(pt, x1 - 0.03, x1, 8.0, 10.15, 0.0, 1.1, C_CONC)
		bx(pt, x0 + 0.03, x1 - 0.03, 10.1, 10.15, 0.0, 1.1, C_CONC)
	for d in [["outer", OUTER_X], ["inner", INNER_X]]:
		var o = door_open(d[0])
		var dx: Array = d[1]
		var y0 = 6.0 + 2.05 * o
		bx(pt, dx[0], dx[1], y0, y0 + 2.0, 0.0, 3.8, Color8(120, 126, 130))
		haz(pt, Vector3(float(dx[0]) - 0.001, y0 + 0.05, 3.6), Vector3(float(dx[0]) - 0.001, y0 + 1.95, 3.6), 8, Vector3(-1, 0, 0))
		var cx = (float(dx[0]) + float(dx[1])) * 0.5
		for hy in [0.5, 1.0, 1.5]:   # locking bolts
			cz(pt, float(dx[0]) - 0.01, y0 + hy, 1.8, 1.95, 0.12, Color8(200, 200, 196), 8)
		ln(pt, Vector3(cx, 10.12, 1.0), Vector3(cx, y0 + 2.0, 1.0), Color8(60, 110, 170))   # hydraulic ram
		lamp(pt, cx, 5.88, 4.0, true, o > 0.98)   # green only when fully open
	# interlock panel on the chamber wall: OUTER / INNER - never both green
	bx(pt, 9.55, 9.95, 6.0, 6.04, 1.4, 1.9, Color8(60, 66, 72))
	lamp(pt, 9.65, 6.05, 1.6, true, door_open("outer") < 0.02)
	lamp(pt, 9.85, 6.05, 1.6, true, door_open("inner") < 0.02)


# ------------------------------------------------------------------ scan line
static func scan_line(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, SCAN[0], SCAN[1], SCAN[2], SCAN[3], 0.0, 0.02, Color8(134, 136, 136))
	bx(pt, 7.55, 8.45, 7.02, 7.08, 0.0, 1.0, STEEL_L)   # divider rail: in lane north, out lane south
	# baggage x-ray tunnel on the in lane, its belt running, the operator's screen at the west end
	bx(pt, 7.55, 7.85, 6.04, 6.22, 0.0, 1.1, Color8(200, 204, 206))
	for k in 3:
		var u = fposmod(PH * 4.0 + k / 3.0, 1.0)
		ln(pt, Vector3(7.56 + 0.28 * u, 6.13, 0.65), Vector3(7.58 + 0.28 * u, 6.13, 0.65), Color8(40, 40, 40))
	bx(pt, 7.56, 7.6, 6.06, 6.2, 1.1, 1.45, Color8(40, 44, 48))
	pg(pt, [Vector3(7.559, 6.07, 1.15), Vector3(7.559, 6.19, 1.15), Vector3(7.559, 6.19, 1.4), Vector3(7.559, 6.07, 1.4)], Color8(110, 170, 230), Vector3(-1, 0, 0))
	# walk-through metal detector arch: flashes green as the inbound crew member passes
	for py in [6.27, 6.95]:
		rod(pt, Vector3(7.95, py, 0.0), Vector3(7.95, py, 2.1), 0.06, Color8(200, 204, 206))
	bx(pt, 7.92, 7.98, 6.25, 6.97, 2.1, 2.25, Color8(200, 204, 206))
	if PH >= 0.18 and PH < 0.21:
		glow(pt, Vector3(7.95, 6.62, 2.2), 0.6, Color(0.3, 1.0, 0.4, 0.6))
	# full-height exit turnstile on the out lane: rotor post, arms turn as the outbound passes
	rod(pt, Vector3(8.0, 7.3, 0.0), Vector3(8.0, 7.3, 2.2), 0.05, STEEL_D)
	bx(pt, 7.85, 8.15, 7.1, 7.95, 2.2, 2.3, STEEL_D)
	var ra = TAU * 0.25 * ss(0.53, 0.56, PH)
	for arm in 3:
		for az in [0.5, 1.0, 1.5]:
			var a = ra + TAU * arm / 3.0
			ln(pt, Vector3(8.0, 7.3, az), Vector3(8.0 + 0.2 * cos(a), 7.3 + 0.2 * sin(a), az), STEEL_L)
	# the screener at the x-ray, the search guard beyond the arch
	fig(S, GUARD_SEC, 7.3, 6.15, 2, "act_0" if PH >= 0.12 and PH < 0.18 else "idle")
	fig(S, GUARD_SEC, 8.3, 6.25, 6 if PH >= 0.16 and PH < 0.24 else 4, "idle")


# ------------------------------------------------------------------ guard posts
static func sangar(S: Array, r: Array, front: String, gx: float) -> void:
	# a covered fighting position: concrete walls with a firing slit all round, roof slab on corner posts, the
	# entry gap in the back wall; one guard behind the front wall
	var pt = M.part(S, 1)
	var x0: float = r[0]
	var x1: float = r[1]
	var y0: float = r[2]
	var y1: float = r[3]
	var mx = (x0 + x1) * 0.5
	var back_y = y0 if front == "s" else y1
	var front_y = y1 if front == "s" else y0
	bx(pt, x0, x1, front_y - 0.04, front_y + 0.04, 0.0, 1.3, C_SAND)
	bx(pt, x0, x0 + 0.08, y0, y1, 0.0, 1.3, C_SAND)
	bx(pt, x1 - 0.08, x1, y0, y1, 0.0, 1.3, C_SAND)
	bx(pt, x0, mx - 0.2, back_y - 0.04, back_y + 0.04, 0.0, 1.3, C_SAND)
	bx(pt, mx + 0.2, x1, back_y - 0.04, back_y + 0.04, 0.0, 1.3, C_SAND)
	for row in 4:   # sandbag courses
		ln(pt, Vector3(x0, front_y + (0.041 if front == "s" else -0.041), 0.3 + row * 0.3), Vector3(x1, front_y + (0.041 if front == "s" else -0.041), 0.3 + row * 0.3), Color8(130, 116, 86), Vector3(0, 1 if front == "s" else -1, 0))
	for c in [[x0 + 0.04, y0 + 0.04], [x1 - 0.04, y0 + 0.04], [x0 + 0.04, y1 - 0.04], [x1 - 0.04, y1 - 0.04]]:
		rod(pt, Vector3(c[0], c[1], 1.3), Vector3(c[0], c[1], 2.1), 0.07, STEEL_D)
	pg(pt, [Vector3(x0, y0, 2.1), Vector3(x1, y0, 2.1), Vector3(x1, y1, 2.1), Vector3(x0, y1, 2.1)], Color(0.35, 0.4, 0.3, 0.3))   # camouflage net (roof slab left off: roof-off view)
	# the guard sweeps his arc: centre, left, centre, right (whole loop)
	var fk = 4 if front == "s" else 0
	var q = int(PH * 4.0) % 4
	var k = fk if q % 2 == 0 else (fk + (1 if q == 1 else 7)) % 8
	var gy = front_y - 0.3 if front == "s" else front_y + 0.3
	fig(S, GUARD_SEC, gx, gy, k, "idle")


static func overwatch(S: Array) -> void:
	# guard post 3: a raised overwatch tower, 180-degree view over the court, searchlight sweeping it
	var pt = M.part(S, 1)
	var r = GP3
	for c in [[r[0] + 0.05, r[2] + 0.05], [r[1] - 0.05, r[2] + 0.05], [r[0] + 0.05, r[3] - 0.05], [r[1] - 0.05, r[3] - 0.05]]:
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 2.4), 0.12, STEEL_D)
	bx(pt, r[0], r[1], r[2], r[3], 2.4, 2.55, Color8(110, 112, 110))
	bx(pt, r[0], r[1], r[2], r[2] + 0.08, 2.55, 3.6, C_CONC)          # front parapet (faces the court)
	bx(pt, r[0], r[0] + 0.08, r[2] + 0.08, r[3], 2.55, 3.6, C_CONC)
	bx(pt, r[1] - 0.08, r[1], r[2] + 0.08, r[3], 2.55, 3.6, C_CONC)
	bx(pt, r[0] + 0.08, 6.55, r[3] - 0.08, r[3], 2.55, 3.6, C_CONC)   # back parapet, the ladder hatch beside it
	for c in [[r[0] + 0.04, r[2] + 0.04], [r[1] - 0.04, r[2] + 0.04], [r[0] + 0.04, r[3] - 0.04], [r[1] - 0.04, r[3] - 0.04]]:
		rod(pt, Vector3(c[0], c[1], 3.6), Vector3(c[0], c[1], 4.55), 0.07, STEEL_D)
	pg(pt, [Vector3(r[0], r[2], 4.55), Vector3(r[1], r[2], 4.55), Vector3(r[1], r[3], 4.55), Vector3(r[0], r[3], 4.55)], Color(0.35, 0.4, 0.3, 0.3))
	for st in 8:   # ladder up the back
		ln(pt, Vector3(6.75, 10.52, 0.3 * st), Vector3(7.15, 10.52, 0.3 * st), STEEL_L, Vector3(0, 1, 0))
	ln(pt, Vector3(6.75, 10.52, 0.0), Vector3(6.75, 10.52, 2.55), STEEL_L, Vector3(0, 1, 0))
	ln(pt, Vector3(7.15, 10.52, 0.0), Vector3(7.15, 10.52, 2.55), STEEL_L, Vector3(0, 1, 0))
	# searchlight on the front parapet and its pool sweeping the court (one sweep and back per loop)
	cz(pt, 6.3, 9.12, 3.6, 3.85, 0.25, Color8(220, 220, 210), 10)
	var a = 0.5 - 0.5 * cos(TAU * PH)
	var spot = Vector2(1.2, 6.2).lerp(Vector2(7.0, 6.6), a)
	glow(pt, Vector3(spot.x, spot.y, 0.05), 3.0, Color(1.0, 0.95, 0.75, 0.22))
	ln(pt, Vector3(6.3, 9.12, 3.75), Vector3(spot.x, spot.y, 0.05), Color(1.0, 0.95, 0.75, 0.25))
	fig(S, GUARD_SEC, 6.9, 9.35, 0 if a > 0.3 and a < 0.7 else (7 if a <= 0.3 else 1), "idle", 2.55)


static func gatehouse(S: Array) -> void:
	# guard post 4: armoured booth by the lock - ID check through the pass window, blast-door control, duress alarm
	var pt = M.part(S, 1)
	var r = GATE
	bx(pt, r[0], 10.97, r[2], r[3], 0.0, 0.02, Color8(120, 120, 116))
	bx(pt, r[0], 10.97, r[2], r[2] + 0.08, 0.0, 2.6, C_CONC)               # north wall (solid)
	bx(pt, 10.89, 10.97, r[2] + 0.08, r[3], 0.0, 2.6, C_CONC)              # east wall against the security wall
	bx(pt, r[0], 10.89, r[3] - 0.08, r[3], 0.0, 1.1, C_CONC)               # south wall, glazed above
	bx(pt, r[0], r[0] + 0.08, r[2] + 0.08, 3.2, 0.0, 1.1, C_CONC)          # west wall, door gap 3.2-3.6, glazed above
	bx(pt, r[0], r[0] + 0.08, 3.6, r[3] - 0.08, 0.0, 1.1, C_CONC)
	pg(pt, [Vector3(r[0], r[3], 1.1), Vector3(10.89, r[3], 1.1), Vector3(10.89, r[3], 2.6), Vector3(r[0], r[3], 2.6)], Color(0.6, 0.8, 0.9, 0.35), Vector3(0, 1, 0))
	pg(pt, [Vector3(r[0], 3.6, 1.1), Vector3(r[0], r[3], 1.1), Vector3(r[0], r[3], 2.6), Vector3(r[0], 3.6, 2.6)], Color(0.6, 0.8, 0.9, 0.35), Vector3(-1, 0, 0))
	for c in [[r[0] + 0.04, r[3] - 0.04], [10.85, r[3] - 0.04], [r[0] + 0.04, 3.64]]:
		rod(pt, Vector3(c[0], c[1], 1.1), Vector3(c[0], c[1], 2.6), 0.06, STEEL_D)
	# console under the window: screens, the pass tray, the blast-door panel (two big lamps) and the duress button
	bx(pt, 9.65, 10.8, 4.15, 4.38, 0.0, 0.85, Color8(80, 88, 96))
	for sx in [9.85, 10.25]:
		bx(pt, sx - 0.12, sx + 0.12, 4.3, 4.36, 0.85, 1.2, Color8(40, 44, 48))
		pg(pt, [Vector3(sx - 0.1, 4.299, 0.9), Vector3(sx + 0.1, 4.299, 0.9), Vector3(sx + 0.1, 4.299, 1.15), Vector3(sx - 0.1, 4.299, 1.15)], Color8(110, 170, 230), Vector3(0, -1, 0))
	lamp(pt, 10.55, 4.27, 0.86, true, door_open("outer") > 0.02)
	lamp(pt, 10.7, 4.27, 0.86, true, door_open("inner") > 0.02)
	cz(pt, 10.62, 4.2, 0.86, 0.9, 0.04, Color8(230, 60, 40), 6)
	var moving = door_open("outer") > 0.01 and door_open("outer") < 0.99 or door_open("inner") > 0.01 and door_open("inner") < 0.99
	fig(S, GUARD_SEC, 10.3, 3.85, 4, "act_0" if moving else "idle")


# ------------------------------------------------------------------ the two people through the lock
static func in_pose() -> Dictionary:
	var u = PH
	var p0 = LIFT_IN
	if u < 0.03:
		return {"p": p0, "k": 4, "mode": "idle"}
	if u < 0.16:
		var q = along([p0, Vector2(3.0, 5.6), Vector2(7.3, IN_Y)], ss(0.03, 0.16, u))
		return {"p": q.p, "k": face_k(float(q.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.22:
		var q2 = along([Vector2(7.3, IN_Y), Vector2(8.45, IN_Y)], ss(0.16, 0.22, u))
		return {"p": q2.p, "k": 2, "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.44:
		return {"p": Vector2(8.45, IN_Y), "k": 2, "mode": "idle"}
	if u < 0.52:
		return {"p": Vector2(8.45, IN_Y).lerp(Vector2(9.6, IN_Y), ss(0.44, 0.52, u)), "k": 2, "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.64:
		return {"p": Vector2(9.6, IN_Y), "k": 2, "mode": "idle"}
	if u < 0.72:
		return {"p": Vector2(9.6, IN_Y).lerp(Vector2(11.75, IN_Y), ss(0.64, 0.72, u)), "k": 2, "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.90:
		var q3 = along([Vector2(11.75, IN_Y), Vector2(11.75, 6.0), COMMS_DOOR], ss(0.72, 0.90, u))
		return {"p": q3.p, "k": face_k(float(q3.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	return {"p": COMMS_DOOR, "k": 0, "mode": "idle"}


static func out_pose() -> Dictionary:
	var u = PH
	if u < 0.03:
		return {"p": COMMS_DOOR, "k": 0, "mode": "idle"}
	if u < 0.20:
		var q = along([COMMS_DOOR, Vector2(11.75, 6.0), Vector2(11.5, 7.45)], ss(0.03, 0.20, u))
		return {"p": q.p, "k": face_k(float(q.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.26:
		return {"p": Vector2(11.5, 7.45), "k": 6, "mode": "idle"}
	if u < 0.32:
		return {"p": Vector2(11.5, 7.45).lerp(Vector2(10.0, 7.45), ss(0.26, 0.32, u)), "k": 6, "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.44:
		return {"p": Vector2(10.0, 7.45), "k": 6, "mode": "idle"}
	if u < 0.52:
		return {"p": Vector2(10.0, 7.45).lerp(Vector2(8.45, OUT_Y), ss(0.44, 0.52, u)), "k": 6, "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.75:
		var q2 = along([Vector2(8.45, OUT_Y), Vector2(7.3, OUT_Y), Vector2(3.0, 5.6), LIFT_IN], ss(0.52, 0.75, u))
		return {"p": q2.p, "k": face_k(float(q2.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	return {"p": LIFT_IN, "k": 4, "mode": "idle"}


static func traffic(S: Array) -> void:
	var a = in_pose()
	var b = out_pose()
	fig(S, CREWP, a.p.x, a.p.y, int(a.k), a.mode)
	fig(S, CREWP, b.p.x, b.p.y, int(b.k), b.mode)


# ------------------------------------------------------------------ command post
static func command_post(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = CP
	bx(pt, r[0], r[1], r[2], r[3], 0.0, 0.02, Color8(96, 100, 108))
	wallxh(pt, r[2], r[0], r[1])
	wallxh(pt, r[3], r[0], r[1], [[13.0, 13.7]])
	wally(pt, r[0], r[2], r[3], [[2.6, 3.4]])
	wally(pt, r[1], r[2], r[3])
	# the common operating picture: a video wall along the north side; tracks cross the map, a sweep turns
	bx(pt, 13.5, 18.8, 1.08, 1.2, 0.6, 3.6, Color8(30, 34, 38))
	pg(pt, [Vector3(13.55, 1.201, 0.7), Vector3(18.75, 1.201, 0.7), Vector3(18.75, 1.201, 3.5), Vector3(13.55, 1.201, 3.5)], Color8(26, 52, 62), Vector3(0, 1, 0))
	for gx in 6:   # map grid
		ln(pt, Vector3(13.6 + gx * 1.0, 1.202, 0.75), Vector3(13.6 + gx * 1.0, 1.202, 3.45), Color8(50, 90, 100), Vector3(0, 1, 0))
	for gz in 4:
		ln(pt, Vector3(13.6, 1.202, 0.9 + gz * 0.8), Vector3(18.7, 1.202, 0.9 + gz * 0.8), Color8(50, 90, 100), Vector3(0, 1, 0))
	for k in 6:   # tracks (blue own, red hostile)
		var u = fposmod(PH * (1.0 + k % 2) + k * 0.17, 1.0)
		var tx = 13.7 + 5.0 * u
		var tz = 1.0 + 2.2 * fposmod(k * 0.37, 1.0) + 0.3 * sin(TAU * (u + k * 0.2))
		glow(pt, Vector3(tx, 1.21, tz), 0.25, Color(0.35, 0.6, 1.0, 0.8) if k % 3 else Color(1.0, 0.3, 0.25, 0.8))
	var sa = TAU * PH
	ln(pt, Vector3(17.9, 1.203, 2.6), Vector3(17.9 + 0.6 * cos(sa), 1.203, 2.6 + 0.6 * sin(sa)), Color8(120, 240, 160), Vector3(0, 1, 0))
	# three tiers of consoles facing it; operators behind them
	for row in [[2.0, 0.0, 2.5], [2.8, 0.25, 3.3], [3.6, 0.5, 4.1]]:
		var dy: float = row[0]
		var rz: float = row[1]
		if rz > 0.0:   # tier risers meet edge to edge (row 2: 2.55-3.35, row 3: 3.35-4.3)
			bx(pt, 13.2, 18.8, dy - 0.25, dy + (0.55 if dy < 3.0 else 0.7), 0.0, rz, Color8(80, 84, 90))
		bx(pt, 13.4, 18.6, dy, dy + 0.3, rz, rz + 0.8, Color8(70, 78, 88))
		var seat = 0
		for ox in [13.9, 15.0, 16.1, 17.2, 18.2]:
			bx(pt, ox - 0.2, ox + 0.2, dy + 0.02, dy + 0.08, rz + 0.8, rz + 1.15, Color8(40, 44, 48))
			var on = (seat + int(PH * 8.0) + int(dy * 3.0)) % 5 != 0
			pg(pt, [Vector3(ox - 0.18, dy + 0.081, rz + 0.84), Vector3(ox + 0.18, dy + 0.081, rz + 0.84), Vector3(ox + 0.18, dy + 0.081, rz + 1.12), Vector3(ox - 0.18, dy + 0.081, rz + 1.12)],
				Color8(110, 170, 230) if on else Color8(90, 150, 200), Vector3(0, 1, 0))
			if not (dy > 3.0 and ox > 18.0):
				fig(S, STAFF, ox, float(row[2]), 0, "act_0" if (seat + int(PH * 32.0 + dy * 5.0)) % 6 < 2 else "idle", rz)
			seat += 1
	# watch officer's dais at the back, steps on its west side
	bx(pt, 15.2, 16.6, 4.5, 5.2, 0.0, 0.7, Color8(80, 84, 90))
	bx(pt, 15.3, 16.5, 4.5, 4.75, 0.7, 1.5, Color8(70, 78, 88))
	for st in 3:   # three separate steps up to the dais
		bx(pt, 14.9 + st * 0.1, 15.0 + st * 0.1, 4.6, 5.1, 0.0, 0.23 * (st + 1), Color8(90, 94, 100))
	fig(S, OFFICER, 15.9, 4.95, 0, "act_0" if int(PH * 32.0) % 8 < 3 else "idle", 0.7)
	# glass briefing room in the south-east corner
	for c in [[17.3, 4.45], [19.4, 4.45], [17.3, 5.4], [19.4, 5.4]]:
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 2.6), 0.05, STEEL_L)
	pg(pt, [Vector3(17.3, 4.45, 0.0), Vector3(19.4, 4.45, 0.0), Vector3(19.4, 4.45, 2.6), Vector3(17.3, 4.45, 2.6)], Color(0.6, 0.8, 0.9, 0.25), Vector3(0, -1, 0))
	pg(pt, [Vector3(17.3, 4.45, 0.0), Vector3(17.3, 5.0, 0.0), Vector3(17.3, 5.0, 2.6), Vector3(17.3, 4.45, 2.6)], Color(0.6, 0.8, 0.9, 0.25), Vector3(-1, 0, 0))
	bx(pt, 17.8, 18.9, 4.75, 5.1, 0.0, 0.75, Color8(150, 130, 100))
	fig(S, OFFICER, 17.65, 4.92, 2, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	fig(S, STAFF, 19.1, 4.92, 6, "idle")
	# the duty officer walks the east aisle between the picture and the dais
	var wy = 1.6 + 2.7 * (0.5 - 0.5 * cos(TAU * PH))
	fig(S, OFFICER, 18.95, wy, 4 if sin(TAU * PH) > 0.0 else 0, "walk_%d" % (int(PH * 64.0) % 6))


# ------------------------------------------------------------------ comms + servers
static func comms(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = COMMS
	bx(pt, r[0], r[1], r[2], r[3], 0.0, 0.02, Color8(104, 108, 112))
	wallxh(pt, r[2], r[0], r[1], [[14.6, 15.4]])
	wallxh(pt, r[3], r[0], r[1])
	wally(pt, r[0], r[2], r[3])
	wally(pt, r[1], r[2], r[3])
	for ry in [7.0, 8.0]:   # server and line racks, their LEDs
		bx(pt, 13.4, 15.3, ry, ry + 0.35, 0.0, 2.2, Color8(40, 44, 48))
		for k in 10:
			var on = (k * 7 + int(PH * 16.0) + int(ry)) % 4 != 0
			cz(pt, 13.5 + k * 0.18, ry + 0.36, 1.2 + 0.3 * (k % 3), 1.24 + 0.3 * (k % 3), 0.03, Color8(110, 220, 120) if on else Color8(240, 170, 40), 6)
	bx(pt, 12.85, 13.2, 7.0, 8.6, 0.0, 0.8, Color8(80, 88, 96))   # radio desk, radio stacks on it
	for k in 3:
		bx(pt, 12.9, 13.15, 7.15 + k * 0.45, 7.45 + k * 0.45, 0.8, 1.25, Color8(60, 70, 60))
	bx(pt, 15.05, 15.4, 8.55, 8.9, 0.0, 1.6, Color8(200, 204, 206))   # UPS
	fig(S, STAFF, 13.32, 7.75, 6, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


# ------------------------------------------------------------------ security control
static func security_control(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = SECCON
	bx(pt, r[0], r[1], r[2], r[3], 0.0, 0.02, Color8(96, 100, 108))
	wallxh(pt, r[2], r[0], r[1], [[17.0, 17.6]])
	wallxh(pt, r[3], r[0], r[1])
	wally(pt, r[0], r[2], r[3])
	wally(pt, r[1], r[2], r[3])
	# CCTV wall on the east side: a grid of feeds that cycle; one shows the court with the searchlight
	bx(pt, 19.3, 19.42, 6.7, 8.8, 0.8, 2.8, Color8(30, 34, 38))
	for gy in 4:
		for gz in 3:
			var c = int(PH * 4.0 + gy * 1.3 + gz * 2.1) % 3
			var col = [Color8(80, 100, 96), Color8(96, 110, 120), Color8(110, 104, 90)][c]
			pg(pt, [Vector3(19.299, 6.75 + gy * 0.5, 0.9 + gz * 0.62), Vector3(19.299, 7.2 + gy * 0.5, 0.9 + gz * 0.62),
				Vector3(19.299, 7.2 + gy * 0.5, 1.45 + gz * 0.62), Vector3(19.299, 6.75 + gy * 0.5, 1.45 + gz * 0.62)], col, Vector3(-1, 0, 0))
	var sp = 0.5 - 0.5 * cos(TAU * PH)
	glow(pt, Vector3(19.29, 6.9 + 0.3 * sp, 2.4), 0.18, Color(1.0, 0.95, 0.7, 0.8))
	bx(pt, 18.4, 19.0, 6.9, 8.6, 0.0, 0.8, Color8(80, 88, 96))   # the desk facing the wall
	lamp(pt, 18.5, 7.0, 0.81, true, door_open("outer") < 0.02)    # lock interlock repeaters
	lamp(pt, 18.7, 7.0, 0.81, true, door_open("inner") < 0.02)
	fig(S, STAFF, 18.2, 7.3, 2, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	fig(S, GUARD_SEC, 18.2, 8.2, 2, "act_0" if int(PH * 32.0 + 2.0) % 6 < 2 else "idle")   # guard dispatcher on the radio


# ------------------------------------------------------------------ armory + ready room
static func armory(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = ARMORY
	bx(pt, r[0], r[1], r[2], r[3], 0.0, 0.02, Color8(100, 100, 96))
	wallxh(pt, r[2], r[0], r[1], [[13.3, 14.0]])
	wallxh(pt, r[3], r[0], r[1])
	wally(pt, r[0], r[2], r[3])
	wally(pt, r[1], r[2], r[3])
	bx(pt, 12.85, 15.0, 10.9, 11.1, 0.0, 1.05, Color8(150, 130, 100))   # issue counter (gap at the east end)
	bx(pt, 12.9, 15.3, 13.0, 13.35, 0.0, 1.9, Color8(70, 76, 70))       # rifle racks on the back wall
	for k in 16:
		ln(pt, Vector3(13.0 + k * 0.14, 12.995, 0.4), Vector3(13.0 + k * 0.14, 12.995, 1.6), Color8(40, 42, 40), Vector3(0, -1, 0))
	bx(pt, 12.9, 13.4, 11.6, 12.7, 0.0, 1.6, Color8(90, 100, 80))       # ammunition lockers
	bx(pt, 14.4, 15.3, 12.0, 12.4, 0.0, 0.85, Color8(120, 110, 96))     # cleaning bench
	fig(S, GUARD_SEC, 14.85, 11.8, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")   # cleaning a rifle
	var at_counter = PH >= 0.38 and PH < 0.58
	fig(S, OFFICER, 13.65, 11.4, 0, "act_0" if at_counter else "idle")   # the armorer


static func ready_room(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = READY
	bx(pt, r[0], r[1], r[2], r[3], 0.0, 0.02, Color8(100, 104, 96))
	wallxh(pt, r[2], r[0], r[1], [[17.2, 17.8]])
	wallxh(pt, r[3], r[0], r[1])
	wally(pt, r[0], r[2], r[3])
	wally(pt, r[1], r[2], r[3])
	for by in [10.4, 11.2, 12.0]:   # double bunks
		for c in [[18.42, by + 0.03], [19.33, by + 0.03], [18.42, by + 0.42], [19.33, by + 0.42]]:
			rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 1.6), 0.04, STEEL_D)
		bx(pt, 18.4, 19.35, by, by + 0.45, 0.3, 0.45, Color8(90, 100, 80))
		bx(pt, 18.4, 19.35, by, by + 0.45, 1.3, 1.45, Color8(90, 100, 80))
	bx(pt, 16.7, 19.3, 13.05, 13.4, 0.0, 1.9, Color8(80, 88, 72))      # kit racks: helmets, plate carriers
	for k in 8:
		cz(pt, 16.85 + k * 0.32, 13.0, 1.6, 1.75, 0.12, Color8(62, 68, 54), 8)
	bx(pt, 16.55, 16.62, 11.0, 12.4, 0.9, 2.0, Color8(200, 204, 206))   # briefing board
	pg(pt, [Vector3(16.621, 11.1, 1.0), Vector3(16.621, 12.3, 1.0), Vector3(16.621, 12.3, 1.9), Vector3(16.621, 11.1, 1.9)], Color8(120, 150, 120), Vector3(1, 0, 0))
	bx(pt, 17.0, 17.4, 11.2, 12.2, 0.0, 0.45, Color8(120, 110, 96))     # bench
	fig(S, QRF, 17.65, 11.4, 6, "idle")
	fig(S, QRF, 17.65, 11.95, 6, "act_0" if int(PH * 32.0) % 8 < 2 else "idle")
	fig(S, QRF, 17.9, 12.6, 0, "idle")


static func qrf_pose() -> Dictionary:
	var pts = [Vector2(17.5, 10.6), Vector2(17.5, 9.5), Vector2(13.65, 9.5), Vector2(13.65, 10.6)]
	var u = PH
	if u < 0.12:
		return {"p": pts[0], "k": 0, "mode": "idle"}
	if u < 0.38:
		var q = along(pts, ss(0.12, 0.38, u))
		return {"p": q.p, "k": face_k(float(q.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	if u < 0.58:
		return {"p": pts[3], "k": 4, "mode": "act_0" if u < 0.5 else "idle"}
	if u < 0.84:
		var rb = pts.duplicate()
		rb.reverse()
		var q2 = along(rb, ss(0.58, 0.84, u))
		return {"p": q2.p, "k": face_k(float(q2.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}
	return {"p": pts[0], "k": 0, "mode": "idle"}


static func qrf_run(S: Array) -> void:
	var a = qrf_pose()
	fig(S, QRF, a.p.x, a.p.y, int(a.k), a.mode)


# ------------------------------------------------------------------ court fittings
static func court_kit(S: Array) -> void:
	var pt = M.part(S, 1)
	# siren / beacon over the lift doors and the stair doors; warning signs on posts at the court corners
	for sp in [[3.0, 5.02, 3.3], [2.0, 8.98, 2.6]]:
		cz(pt, sp[0], sp[1], sp[2], sp[2] + 0.2, 0.15, Color8(200, 60, 40), 8)
	for c in [[0.3, 5.3], [7.2, 8.7]]:
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 1.6), 0.04, STEEL_D)
		bx(pt, c[0] - 0.12, c[0] + 0.12, c[1] - 0.01, c[1] + 0.01, 1.6, 1.9, Color8(220, 60, 40))


# ------------------------------------------------------------------ back rooms through their doors
static func _peek_cbrn(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 14.0, 15.0, -3.0, -1.0, -0.02, 0.0, Color8(100, 104, 100))
	for k in 2:
		bx(pt, 14.15 + k * 0.45, 14.5 + k * 0.45, -2.8, -2.3, 0.0, 2.2, Color8(170, 176, 180))


static func _peek_cable(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 18.0, 19.0, -3.0, -1.0, -0.02, 0.0, Color8(104, 108, 112))
	bx(pt, 18.2, 18.8, -2.8, -2.5, 0.0, 2.0, Color8(40, 44, 48))


static func _peek_rest(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 2.0, 3.0, -0.02, 0.0, Color8(110, 104, 92))
	bx(pt, -2.9, -2.6, 2.1, 2.9, 0.0, 1.9, Color8(150, 156, 160))
	fig(S, GUARD_SEC, -2.0, 2.5, 6, "idle")


static func _peek_aid(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 10.0, 11.0, -0.02, 0.0, Color8(196, 200, 196))
	bx(pt, -2.8, -2.0, 10.25, 10.75, 0.0, 0.8, Color8(220, 220, 214))
	cz(pt, -2.9, 10.5, 0.8, 0.85, 0.15, Color8(200, 40, 40), 8)
