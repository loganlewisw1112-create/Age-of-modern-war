extends "res://tools/art/g13_floor_kit.gd"
## G13 UNDERSTRIKE - SECURITY + COMMAND (bunker floor 1, the entrance level). LAYOUT V2, approved by the owner
## 2026-12-12 (docs/g13/security/layout_security_v2.json, tools/art/g13_security_wireframe_v2.py; research and sources:
## docs/g13/security/RESEARCH_v2.md). Tiles = layout metres / 4; z in metres. Figure facing k: 0 east, 2 south,
## 4 west, 6 north (k * 45 degrees, y south) - standing figures use face() to look at a point.
## Game points kept open: lift landing (5.6, 3.0) - the lift door is EAST - raid entry (6.2, 4.2), stair landing (3.5, 10.5).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=security --frames=0-31 --out=<abs dir>
## LOOP (32 frames, seamless):
##   vehicles  the QRF vehicle in bay A1 goes up and a new one comes down, both through the sally port; the two gates
##             are never open together. Outer gate .02-.26: the new APC rolls off the lift over the apron's drive-over
##             under-vehicle scanner and arch into the trap .08-.20; two inspectors with mirrors .28-.48; inner gate .48-.76: the old APC
##             reverses out of A1 into the trap .52-.60, the new one drives into A1 .60-.70; outer gate .78-1.0: the
##             old one reverses into the lift .82-.94. At PH 1 each stands where the other stood at PH 0.
##   people    one crew member comes in from the lift while one goes out to it, through the screening hall, the blast
##             tunnel (a dog-leg: the screening door does not face the lock), the two-door lock (one door always shut)
##             and the airtight vestibule; they pass inside the lock. Lock: inner .20-.38, outer .38-.58, inner .58-.78.
##   guards    four posts on the lift door, raid entry and stair foot; the tower's searchlight sweeps the court; a
##             sergeant inspects three guards at guard mount; a QRF soldier checks in at the armory issue window.
const COURT := [3.0, 6.5, 5.0, 12.0]
const APRON := [5.0, 7.5, 0.0, 4.0]
const P1 := [6.5, 8.0, 4.0, 5.5]
const P2 := [3.5, 5.0, 12.5, 14.0]
const P3 := [0.0, 1.5, 6.0, 7.5]
const GATE := [8.0, 9.5, 4.0, 6.0]
const SCREEN_H := [7.0, 9.5, 6.5, 10.0]
const SALLY := [7.5, 11.5, 0.0, 4.0]
const TUNNEL := [9.5, 11.0, 4.0, 12.0]
const POCKET := [9.5, 11.0, 12.0, 14.0]
const LOCK := [11.0, 13.0, 4.5, 6.5]
const BAYS := [11.5, 15.5, 0.0, 3.5]
const READY := [15.5, 17.75, 0.0, 3.5]
const ARMORY := [17.75, 20.0, 0.0, 3.5]
const SPINE_A := [11.5, 20.0, 3.5, 4.5]
const HOLD := [11.0, 13.0, 6.5, 7.5]
const VEST := [13.0, 14.0, 4.5, 7.5]
const DECON := [14.0, 17.5, 4.5, 7.5]
const LINK := [17.5, 18.5, 4.5, 10.0]
const MOUNT := [18.5, 20.0, 4.5, 7.5]
const CSC := [11.0, 14.0, 7.5, 10.0]
const REST := [14.0, 17.5, 7.5, 10.0]
const AID := [18.5, 20.0, 7.5, 10.0]
const SPINE_B := [11.0, 20.0, 10.0, 11.0]
const COMMS := [11.0, 13.5, 11.0, 14.0]
const CP := [13.5, 20.0, 11.0, 14.0]

const LIFT_IN := Vector2(4.4, 4.3)     # the crew member's spot in the lift (south side; the vehicle slot is north)
const SPINE_END := Vector2(16.0, 4.0)
const VSLOT := Vector2(3.0, 2.6)       # the vehicle slot in the lift
const VTRAP_IN := Vector2(9.6, 2.6)    # inbound lane in the trap (over the under-vehicle scanner)
const VTRAP_OUT := Vector2(9.0, 1.0)   # outbound lane
const VBAY_A1 := Vector2(12.6, 1.6)
const VBAY_A2 := Vector2(14.55, 1.6)
const OUTER_X := 10.9                  # lock doors: slab x OUTER_X..+0.2 and INNER_X..+0.2, closed y 4.75-6.25
const INNER_X := 12.9
const DOOR_Y0 := 4.75
const C_CONC := Color8(150, 146, 136)
const C_SAND := Color8(166, 150, 112)
const C_WALL := Color8(206, 210, 206)
const C_DESK := Color8(80, 88, 96)
const C_SCRN := Color8(110, 170, 230)
const C_STEEL := Color8(120, 126, 130)

const GUARD_SEC := {"role": "scale", "weapon": "rifle", "wlen": 6.5, "pack": "none", "suit": Color8(72, 80, 62),
	"plate": Color8(56, 62, 50), "helm": Color8(62, 68, 54), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.4, "web": Color8(56, 62, 50)}
const SERGEANT := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(72, 80, 62),
	"plate": Color8(150, 120, 60), "helm": Color8(62, 68, 54), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.2, "web": Color8(150, 120, 60)}
const QRF := {"role": "scale", "weapon": "rifle", "wlen": 6.5, "pack": "none", "suit": Color8(64, 74, 58),
	"plate": Color8(50, 56, 46), "helm": Color8(50, 56, 46), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.4, "web": Color8(50, 56, 46)}
const STAFF := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(70, 82, 100),
	"plate": Color8(60, 70, 86), "helm": Color8(40, 40, 44), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.0, "web": Color8(60, 70, 86)}
const OFFICER := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(58, 66, 54),
	"plate": Color8(150, 120, 60), "helm": Color8(40, 40, 44), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.0, "web": Color8(150, 120, 60)}
const CREWP := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(110, 104, 92),
	"plate": Color8(90, 84, 72), "helm": Color8(220, 220, 214), "visor": Color8(60, 66, 60), "boot": Color8(40, 40, 40),
	"head": "open", "bulk": 2.0, "web": Color8(90, 84, 72)}
const INSPECT := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(72, 80, 62),
	"plate": Color8(230, 200, 40), "helm": Color8(62, 68, 54), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.2, "web": Color8(230, 200, 40)}   # vehicle inspector, hi-vis vest
const MEDIC_SC := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(226, 228, 222),
	"plate": Color8(200, 50, 50), "helm": Color8(220, 220, 214), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(200, 50, 50)}
const DECONP := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(90, 110, 80),
	"plate": Color8(70, 90, 64), "helm": Color8(60, 64, 60), "visor": Color8(40, 44, 44), "boot": Color8(30, 30, 30),
	"head": "full", "bulk": 2.4, "web": Color8(70, 90, 64)}   # decon attendant in protective suit and mask

const CREWM := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(110, 104, 92),
	"plate": Color8(90, 84, 72), "helm": Color8(60, 64, 60), "visor": Color8(40, 44, 44), "boot": Color8(40, 40, 40),
	"head": "full", "bulk": 2.0, "web": Color8(90, 84, 72)}   # crew in a respirator (lockdown)

const VEH = preload("res://tools/art/g12_roster_models_veh.gd")

## Floor state ("run" only in this pass; emergency / shutdown views come next).
static var STATE = "run"


static func running() -> bool:
	return STATE == "run"


static func em() -> bool:   # EMERGENCY: raid alarm, the floor in lockdown
	return STATE == "emergency"


static func sd() -> bool:   # SHUTDOWN: stand-down / maintenance night, skeleton watch
	return STATE == "shutdown"


static func strobe(pt: Dictionary, x: float, y: float, z: float) -> void:
	cz(pt, x, y, z, z + 0.15, 0.1, Color8(200, 30, 20), 8)
	var on = 0.5 + 0.5 * cos(TAU * (PH * 8.0 + x * 0.13 + y * 0.07))
	glow(pt, Vector3(x, y, z + 0.1), 1.4, Color(1.0, 0.15, 0.1, 0.12 + 0.3 * on))


static func tag(pt: Dictionary, x: float, y: float, z: float, nrm := Vector3(0, 1, 0)) -> void:
	# a lockout padlock and red tag on an isolator
	bx(pt, x - 0.05, x + 0.05, y - 0.02, y + 0.02, z, z + 0.16, RED)
	cz(pt, x, y, z + 0.16, z + 0.22, 0.03, Color8(220, 200, 60), 6)


static func face(x: float, y: float, tx: float, ty: float) -> int:
	return face_k(Vector2(tx - x, ty - y).angle())


static func spec() -> Dictionary:
	STATE = "run"
	var paint: Array = []
	paint += hatch_segs(COURT[0] + 0.05, COURT[2] + 0.05, COURT[1] - 0.05, COURT[3] - 0.05, Color(0.85, 0.3, 0.25, 0.16), 0.7)
	paint += rect_segs(COURT[0] + 0.05, COURT[2] + 0.05, COURT[1] - 0.05, COURT[3] - 0.05, Color(0.9, 0.35, 0.3, 0.6), 0.25)
	paint += _pl([Vector2(5.4, 4.3), Vector2(5.6, 5.4), Vector2(7.0, 7.5)], Color(0.35, 0.6, 0.95, 0.5))   # walkway in
	paint += _pl([Vector2(7.0, 9.0), Vector2(5.6, 5.6), Vector2(5.4, 4.5)], Color(0.95, 0.7, 0.3, 0.5))   # walkway out
	paint += _pl([Vector2(6.95, 6.6), Vector2(6.95, 9.9)], Color(0.95, 0.85, 0.2, 0.9))                    # stop line
	paint += hatch_segs(APRON[0] + 0.05, 2.15, APRON[1] - 0.05, 3.05, Color(0.95, 0.78, 0.2, 0.25), 0.45)  # vehicle lane
	paint += hatch_segs(LOCK[0] + 0.05, LOCK[2] + 0.05, LOCK[1] - 0.05, LOCK[3] - 0.05, Color(0.95, 0.78, 0.2, 0.25), 0.45)
	paint += hatch_segs(POCKET[0] + 0.15, POCKET[2] + 0.05, POCKET[1] - 0.15, POCKET[3] - 0.05, Color(0.85, 0.3, 0.25, 0.25), 0.45)
	paint += rect_segs(SPINE_A[0] + 0.05, SPINE_A[2] + 0.05, SPINE_A[1] - 0.05, SPINE_A[3] - 0.05, Color(0.92, 0.92, 0.88, 0.35), 0.3)
	paint += rect_segs(SPINE_B[0] + 0.05, SPINE_B[2] + 0.05, SPINE_B[1] - 0.05, SPINE_B[3] - 0.05, Color(0.92, 0.92, 0.88, 0.35), 0.3)
	paint += rect_segs(LINK[0] + 0.05, LINK[2] + 0.05, LINK[1] - 0.05, LINK[3] - 0.05, Color(0.92, 0.92, 0.88, 0.35), 0.3)
	for bx0 in [11.6, 13.6]:   # bay lines
		paint += rect_segs(bx0, 0.25, bx0 + 1.9, 3.0, Color(0.95, 0.85, 0.2, 0.6), 0.25)
	return {
		"name": "SECURITY + COMMAND - THE ENTRANCE LEVEL", "file": "floor_security", "frames": 32, "key": 10,
		"paint": paint, "hall": _hall_build, "bunker_fixtures": true,
		"sub": "LAYOUT V2 - BUNKER FLOOR 1 - 4 M TILE - KILL ZONE UNDER FOUR POSTS - SCREENING - BLAST TUNNEL DOG-LEG - TWO-DOOR LOCK - VESTIBULE + DECON - VEHICLE SALLY PORT - SECURITY HQ - COMMAND POST",
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [13.0, 14.0, -3.0, -1.0], "gate": [13, 14], "hd": 4.0, "build": _peek_cbrn},
			{"kind": "room", "axis": "n", "rect": [16.0, 17.0, -3.0, -1.0], "gate": [16, 17], "hd": 4.0, "build": _peek_escape},
		],
		"closeups": [
			{"at": [9.4, 2.4, 0.1], "size": [430, 260], "frame": 12, "title": "VEHICLE SALLY PORT - TWO GATES, MIRRORS; SCANNER ON THE APRON"},
			{"at": [8.3, 8.1, 0.1], "size": [430, 260], "frame": 5, "title": "SCREENING HALL - QUEUE, BADGE GATES, X-RAY, ARCH, SEARCH BOOTH"},
			{"at": [11.4, 5.6, 0.1], "size": [430, 260], "frame": 15, "title": "BLAST TUNNEL + TWO-DOOR LOCK - THEY PASS INSIDE"},
			{"at": [15.6, 6.0, 0.1], "size": [430, 260], "frame": 9, "title": "VESTIBULE + DECONTAMINATION LINE - CHUTE, SHOWERS, MONITOR"},
			{"at": [12.5, 8.4, 0.1], "size": [430, 260], "frame": 20, "title": "CENTRAL SECURITY CONTROL + HOLDING CELLS"},
			{"at": [19.2, 6.0, 0.1], "size": [430, 260], "frame": 3, "title": "GUARD MOUNT - BRIEF, INSPECT, DISPATCH"},
			{"at": [17.8, 2.0, 0.1], "size": [430, 260], "frame": 22, "title": "READY ROOM + ARMORY ISSUE WINDOW"},
			{"at": [16.6, 12.5, 0.1], "size": [430, 260], "frame": 26, "title": "COMMAND POST - THE OPERATING PICTURE"},
			{"at": [4.0, 7.5, 0.1], "size": [430, 260], "frame": 18, "title": "THE KILL ZONE UNDER FOUR GUARD POSTS"},
		],
		"strip_at": [9.0, 6.0, 0.1], "strip_size": [434, 280],
		"strip": [
			{"frame": 3, "text": "A NEW APC ROLLS OFF THE LIFT OVER THE UNDER-VEHICLE SCANNER", "at": [8.0, 2.6, 0.1]},
			{"frame": 12, "text": "OUTER GATE SHUT: MIRRORS ROUND IT, SCAN ON THE CONSOLE", "at": [9.6, 2.6, 0.1]},
			{"frame": 18, "text": "INNER GATE: THE OLD ONE REVERSES OUT, THE NEW ONE PARKS", "at": [11.6, 1.8, 0.1]},
			{"frame": 4, "text": "CREW OFF THE LIFT, ACROSS THE KILL ZONE TO SCREENING", "at": [5.8, 6.0, 0.1]},
			{"frame": 9, "text": "THE INNER DOOR OPENS FOR THE ONE GOING OUT", "at": [13.0, 5.6, 0.1]},
			{"frame": 14, "text": "INNER SHUT - THE OUTER OPENS - THEY PASS IN THE LOCK", "at": [11.6, 5.6, 0.1]},
			{"frame": 21, "text": "THROUGH THE VESTIBULE TO THE SPINE", "at": [13.5, 4.6, 0.1]},
			{"frame": 24, "text": "OUT THROUGH THE EXIT TURNSTILE AND BACK TO THE LIFT", "at": [7.0, 9.0, 0.1]},
			{"frame": 27, "text": "THE OLD APC REVERSES INTO THE LIFT", "at": [5.0, 2.0, 0.1]},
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
	# segments stop half a wall (0.03) short of their ends, so walls that meet at corners touch without crossing
	y0 += 0.03
	y1 -= 0.03
	var a = y0
	for g in gaps:
		if g[0] > a:
			bx(pt, x - 0.03, x + 0.03, a, g[0], 0.0, h, col)
		a = g[1]
	if a < y1:
		bx(pt, x - 0.03, x + 0.03, a, y1, 0.0, h, col)


static func wallxh(pt: Dictionary, y: float, x0: float, x1: float, gaps := [], h := 1.1, col := C_WALL) -> void:
	x0 += 0.03
	x1 -= 0.03
	var a = x0
	for g in gaps:
		if g[0] > a:
			bx(pt, a, g[0], y - 0.03, y + 0.03, 0.0, h, col)
		a = g[1]
	if a < x1:
		bx(pt, a, x1, y - 0.03, y + 0.03, 0.0, h, col)


static func floor_of(pt: Dictionary, r: Array, col: Color) -> void:
	bx(pt, r[0], r[1], r[2], r[3], 0.0, 0.02, col)


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	court(S)
	sangar(S, P1, "n", Vector2(5.05, 3.0))
	sangar(S, P2, "n", Vector2(3.5, 10.5), Vector2(6.2, 4.2), false)
	overwatch(S)
	gatehouse(S)
	sally_port(S)
	screening(S)
	tunnel(S)
	lock(S)
	traffic(S)
	bays(S)
	ready_room(S)
	armory(S)
	qrf_run(S)
	vestibule(S)
	holding(S)
	decon(S)
	guard_mount(S)
	security_control(S)
	guard_rest(S)
	aid_post(S)
	comms(S)
	command_post(S)
	corridors(S)
	wall_services(S, [[13, 14], [16, 17]], [], false)
	_labels_sec()


static func _labels_sec() -> void:
	mark(1, 4.75, 8.5, 0.6, "ENTRANCE COURT - THE KILL ZONE")
	mark(2, 7.25, 4.75, 2.8, "P1 - SANGAR ON THE LIFT DOOR AND RAID ENTRY")
	mark(3, 4.25, 13.25, 2.8, "P2 - SANGAR ON THE STAIR DOOR")
	mark(4, 0.75, 6.75, 5.2, "P3 - OVERWATCH TOWER, SEARCHLIGHT")
	mark(5, 8.75, 5.0, 3.2, "P4 - GATEHOUSE: GATES, LOCK DOORS, ID")
	mark(6, 9.5, 2.0, 4.2, "VEHICLE SALLY PORT - TWO GATES, NEVER BOTH OPEN")
	mark(7, 8.25, 8.25, 2.6, "SCREENING HALL")
	mark(8, 10.25, 9.0, 3.4, "BLAST TUNNEL - DOG-LEG")
	mark(9, 10.25, 13.0, 3.0, "BLAST POCKET - BLAST VALVES")
	mark(10, 12.0, 5.5, 4.4, "BLAST LOCK - ONE DOOR ALWAYS SHUT")
	mark(11, 13.5, 6.0, 2.6, "AIRTIGHT VESTIBULE")
	mark(12, 15.75, 6.0, 2.8, "DECONTAMINATION LINE")
	mark(13, 12.0, 7.0, 2.2, "HOLDING CELLS")
	mark(14, 12.5, 8.75, 2.8, "CENTRAL SECURITY CONTROL")
	mark(15, 19.25, 6.0, 2.4, "GUARD MOUNT")
	mark(16, 15.75, 8.75, 2.4, "GUARD REST + LOCKERS")
	mark(17, 19.25, 8.75, 2.4, "AID POST")
	mark(18, 13.5, 1.75, 3.6, "QRF VEHICLE BAYS")
	mark(19, 16.6, 1.75, 2.6, "READY ROOM (QRF)")
	mark(20, 18.9, 1.75, 2.6, "ARMORY")
	mark(21, 12.25, 12.5, 2.6, "COMMS + SERVERS")
	mark(22, 16.75, 12.5, 3.8, "COMMAND POST")
	mark(23, 13.5, -0.5, 4.2, "CBRN FILTER PLANT")
	mark(24, 16.5, -0.5, 4.2, "ESCAPE SHAFT + CABLE VAULT")


# ------------------------------------------------------------------ door / gate timing (0 shut .. 1 open)
static func door_open(which: String) -> float:
	if not running():   # lockdown (emergency) and shutdown: both lock doors stay shut
		return 0.0
	if which == "outer":
		return ss(0.38, 0.44, PH) - ss(0.52, 0.58, PH)
	return ss(0.20, 0.26, PH) - ss(0.32, 0.38, PH) + ss(0.58, 0.64, PH) - ss(0.72, 0.78, PH)


static func gate_open(which: String) -> float:
	if not running():   # lockdown and shutdown: both sally-port gates stay shut
		return 0.0
	if which == "outer":
		return ss(0.02, 0.08, PH) - ss(0.20, 0.26, PH) + ss(0.78, 0.82, PH) - ss(0.95, 1.0, PH)
	return ss(0.48, 0.52, PH) - ss(0.70, 0.76, PH)


# ------------------------------------------------------------------ court + guard posts
static func court(S: Array) -> void:
	var pt = M.part(S, 1)
	for c in [[3.1, 5.1], [6.4, 11.9]]:   # warning signs at the court corners
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 1.6), 0.04, STEEL_D)
		bx(pt, c[0] - 0.12, c[0] + 0.12, c[1] - 0.01, c[1] + 0.01, 1.6, 1.9, Color8(220, 60, 40))
	cz(pt, 5.08, 3.6, 3.3, 3.5, 0.15, Color8(200, 60, 40), 8)   # raid siren over the lift door
	cz(pt, 3.08, 10.5, 2.6, 2.8, 0.15, Color8(200, 60, 40), 8)  # and over the stair door
	for cam in [[0.1, 5.2], [6.9, 11.9], [9.45, 4.2]]:            # cameras
		bx(pt, cam[0] - 0.06, cam[0] + 0.06, cam[1] - 0.06, cam[1] + 0.06, 3.3, 3.45, Color8(40, 44, 48))
	if em():   # raid alarm: the sirens flash, strobes across the floor
		for sp in [[5.08, 3.6, 3.55], [3.08, 10.5, 2.85]]:
			glow(pt, Vector3(sp[0], sp[1], sp[2]), 1.8, Color(1.0, 0.15, 0.1, 0.25 + 0.3 * (0.5 + 0.5 * cos(TAU * PH * 8.0))))
		for sp in [[6.0, 0.12, 4.4], [9.5, 0.12, 7.2], [15.5, 0.12, 4.4], [0.12, 9.0, 4.4], [12.0, 4.45, 4.2], [12.5, 7.95, 3.0],
				[16.0, 10.95, 3.4], [19.9, 6.0, 2.6]]:
			strobe(pt, sp[0], sp[1], sp[2])
	if sd():   # stand-down: amber beacons where work is isolated
		for sp in [[9.5, 0.12, 7.2], [12.0, 4.45, 4.2]]:
			beacon(pt, sp[0], sp[1], sp[2])


static func sangar(S: Array, r: Array, front: String, look: Vector2, raid := Vector2(5.6, 3.0), manned_sd := true) -> void:
	# a covered fighting position: concrete walls with a firing slit all round, corner posts, camouflage net (no roof
	# slab: roof-off view), the entry gap in the back wall; one guard behind the front wall sweeping his arc
	var pt = M.part(S, 1)
	var x0: float = r[0]
	var x1: float = r[1]
	var y0: float = r[2]
	var y1: float = r[3]
	var mx = (x0 + x1) * 0.5
	var fy = y0 if front == "n" else y1
	var by = y1 if front == "n" else y0
	var fy0 = fy + 0.02 if front == "n" else fy - 0.1   # walls drawn inside the post's rectangle
	var by0 = by - 0.1 if front == "n" else by + 0.02
	bx(pt, x0, x1, fy0, fy0 + 0.08, 0.0, 1.3, C_SAND)
	bx(pt, x0, x0 + 0.08, y0 + 0.1, y1 - 0.1, 0.0, 1.3, C_SAND)
	bx(pt, x1 - 0.08, x1, y0 + 0.1, y1 - 0.1, 0.0, 1.3, C_SAND)
	bx(pt, x0, mx - 0.2, by0, by0 + 0.08, 0.0, 1.3, C_SAND)
	bx(pt, mx + 0.2, x1, by0, by0 + 0.08, 0.0, 1.3, C_SAND)
	for row in 4:   # sandbag courses on the front face
		var sy = fy - 0.041 if front == "n" else fy + 0.041
		ln(pt, Vector3(x0, sy, 0.3 + row * 0.3), Vector3(x1, sy, 0.3 + row * 0.3), Color8(130, 116, 86), Vector3(0, -1 if front == "n" else 1, 0))
	for c in [[x0 + 0.04, y0 + 0.04], [x1 - 0.04, y0 + 0.04], [x0 + 0.04, y1 - 0.04], [x1 - 0.04, y1 - 0.04]]:
		rod(pt, Vector3(c[0], c[1], 1.3), Vector3(c[0], c[1], 2.1), 0.07, STEEL_D)
	pg(pt, [Vector3(x0, y0, 2.1), Vector3(x1, y0, 2.1), Vector3(x1, y1, 2.1), Vector3(x0, y1, 2.1)], Color(0.35, 0.4, 0.3, 0.3))
	var gx = mx
	var gy = fy + 0.3 if front == "n" else fy - 0.3
	if em():   # lockdown: weapon up on the raid's way in
		fig(S, GUARD_SEC, gx, gy, face(gx, gy, raid.x, raid.y), "aim")
		return
	if sd() and not manned_sd:   # skeleton watch: this post stands empty
		return
	var k0 = face(gx, gy, look.x, look.y)
	var q = int(PH * 4.0) % 4
	fig(S, GUARD_SEC, gx, gy, k0 if q % 2 == 0 else posmod(k0 + (1 if q == 1 else -1), 8), "idle")


static func overwatch(S: Array) -> void:
	# P3: raised tower between the lift and the stairs, front to the east, searchlight sweeping landing and court
	var pt = M.part(S, 1)
	var r = P3
	for c in [[r[0] + 0.05, r[2] + 0.05], [r[1] - 0.05, r[2] + 0.05], [r[0] + 0.05, r[3] - 0.05], [r[1] - 0.05, r[3] - 0.05]]:
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 2.4), 0.12, STEEL_D)
	bx(pt, r[0], r[1], r[2], r[3], 2.4, 2.55, Color8(110, 112, 110))
	bx(pt, r[1] - 0.08, r[1], r[2], r[3], 2.55, 3.6, C_CONC)             # front parapet (east, the court)
	bx(pt, r[0] + 0.08, r[1] - 0.08, r[2], r[2] + 0.08, 2.55, 3.6, C_CONC)
	bx(pt, r[0] + 0.08, r[1] - 0.08, r[3] - 0.08, r[3], 2.55, 3.6, C_CONC)
	bx(pt, r[0], r[0] + 0.08, r[2], 6.55, 2.55, 3.6, C_CONC)             # back parapet, the ladder hatch beside it
	for st in 8:   # ladder up the back (west wall side)
		ln(pt, Vector3(0.03, 6.75, 0.3 * st), Vector3(0.03, 7.15, 0.3 * st), STEEL_L, Vector3(1, 0, 0))
	pg(pt, [Vector3(r[0], r[2], 4.55), Vector3(r[1], r[2], 4.55), Vector3(r[1], r[3], 4.55), Vector3(r[0], r[3], 4.55)], Color(0.35, 0.4, 0.3, 0.3))
	for c in [[r[0] + 0.04, r[2] + 0.04], [r[1] - 0.04, r[2] + 0.04], [r[0] + 0.04, r[3] - 0.04], [r[1] - 0.04, r[3] - 0.04]]:
		rod(pt, Vector3(c[0], c[1], 3.6), Vector3(c[0], c[1], 4.55), 0.07, STEEL_D)
	cz(pt, 1.35, 6.4, 3.6, 3.85, 0.25, Color8(220, 220, 210), 10)
	var a = 0.5 - 0.5 * cos(TAU * PH)
	var spot = Vector2(5.8, 3.4).lerp(Vector2(4.5, 11.0), a)   # landing -> court -> stair foot and back
	if em():   # lockdown: the light is held on the lift door
		spot = Vector2(5.6, 3.0)
	glow(pt, Vector3(spot.x, spot.y, 0.05), 3.0, Color(1.0, 0.95, 0.75, 0.4 if em() else 0.22))
	ln(pt, Vector3(1.35, 6.4, 3.75), Vector3(spot.x, spot.y, 0.05), Color(1.0, 0.95, 0.75, 0.25))
	fig(S, GUARD_SEC, 1.1, 6.75, face(1.1, 6.75, spot.x, spot.y), "aim" if em() else "idle", 2.55)


static func gatehouse(S: Array) -> void:
	# P4: armoured booth; north window on the sally port, south window on the screening queue; runs both gates and
	# both lock doors (four big lamps), ID check, duress alarm
	var pt = M.part(S, 1)
	var r = GATE
	floor_of(pt, [r[0], 9.47, r[2], r[3]], Color8(120, 120, 116))
	bx(pt, r[0], 9.47, r[2] + 0.05, r[2] + 0.13, 0.0, 1.1, C_CONC)          # north wall, glazed above
	bx(pt, r[0], 9.47, r[3] - 0.08, r[3], 0.0, 1.1, C_CONC)                 # south wall, glazed above
	bx(pt, r[0], r[0] + 0.08, r[2] + 0.13, 4.6, 0.0, 1.1, C_CONC)           # west wall, door gap 4.6-5.0
	bx(pt, r[0], r[0] + 0.08, 5.0, r[3] - 0.08, 0.0, 1.1, C_CONC)
	for gl in [[r[0], r[2] + 0.13, 9.47, r[2] + 0.13, Vector3(0, -1, 0)], [r[0], r[3], 9.47, r[3], Vector3(0, 1, 0)]]:
		pg(pt, [Vector3(gl[0], gl[1], 1.1), Vector3(gl[2], gl[3], 1.1), Vector3(gl[2], gl[3], 2.6), Vector3(gl[0], gl[1], 2.6)], Color(0.6, 0.8, 0.9, 0.35), gl[4])
	for c in [[r[0] + 0.04, r[2] + 0.17], [9.43, r[2] + 0.17], [r[0] + 0.04, r[3] - 0.04], [9.43, r[3] - 0.04]]:
		rod(pt, Vector3(c[0], c[1], 1.1), Vector3(c[0], c[1], 2.6), 0.06, STEEL_D)
	bx(pt, 8.2, 9.4, 4.2, 4.42, 0.0, 0.85, C_DESK)    # north console: the gate panel and CCTV of the trap
	bx(pt, 8.3, 9.3, 5.58, 5.8, 0.0, 0.85, C_DESK)    # south console: ID check, lock panel
	lamp(pt, 8.45, 4.43, 0.86, true, gate_open("outer") > 0.02)
	lamp(pt, 8.75, 4.43, 0.86, true, gate_open("inner") > 0.02)
	lamp(pt, 8.6, 5.57, 0.86, true, door_open("outer") > 0.02)
	lamp(pt, 8.9, 5.57, 0.86, true, door_open("inner") > 0.02)
	cz(pt, 9.15, 5.65, 0.86, 0.9, 0.04, Color8(230, 60, 40), 6)   # duress button
	var busy = gate_open("outer") > 0.01 and gate_open("outer") < 0.99 or gate_open("inner") > 0.01 and gate_open("inner") < 0.99
	if em():   # lockdown: gates and lock doors locked from here, the radio net to security control
		fig(S, GUARD_SEC, 8.8, 4.65, 6, "act_0" if int(PH * 16.0) % 2 == 0 else "idle")
		fig(S, GUARD_SEC, 8.8, 5.35, 2, "act_0")
		lamp(pt, 9.2, 4.43, 0.86, int(PH * 8.0) % 2 == 0, false)   # LOCKDOWN lamp
		return
	if sd():   # one on the booth overnight
		fig(S, GUARD_SEC, 8.8, 4.65, 6, "idle")
		return
	fig(S, GUARD_SEC, 8.8, 4.65, 6, "act_0" if busy else "idle")   # facing the gate panel (north)
	fig(S, GUARD_SEC, 8.8, 5.35, 2, "act_0" if door_open("outer") + door_open("inner") > 0.02 else "idle")


# ------------------------------------------------------------------ vehicle sally port
static func vin_pose() -> Dictionary:
	# the new APC: lift slot -> trap (inspected) -> bay A1 (lockdown and shutdown: parked in A1)
	if not running():
		return {"p": VBAY_A1, "yaw": 0.0}
	var u = PH
	if u < 0.08:
		return {"p": VSLOT, "yaw": 0.0}
	if u < 0.20:
		return {"p": VSLOT.lerp(VTRAP_IN, ss(0.08, 0.20, u)), "yaw": 0.0}
	if u < 0.60:
		return {"p": VTRAP_IN, "yaw": 0.0}
	if u < 0.70:
		var q = along([VTRAP_IN, Vector2(10.9, 2.6), VBAY_A1], ss(0.60, 0.70, u))
		return {"p": q.p, "yaw": float(q.yaw)}
	return {"p": VBAY_A1, "yaw": 0.0}


static func vout_pose() -> Dictionary:
	# the old APC: bay A1 -> reverses into the trap -> reverses into the lift slot (nose east all the way)
	var u = PH
	if u < 0.52:
		return {"p": VBAY_A1, "yaw": 0.0}
	if u < 0.60:
		var q = along([VBAY_A1, Vector2(11.2, 1.0), VTRAP_OUT], ss(0.52, 0.60, u))
		return {"p": q.p, "yaw": float(q.yaw) + PI}
	if u < 0.82:
		return {"p": VTRAP_OUT, "yaw": 0.0}
	if u < 0.94:
		var q2 = along([VTRAP_OUT, Vector2(5.6, 1.0), Vector2(4.6, 2.6), VSLOT], ss(0.82, 0.94, u))   # turns west of the scan arch
		return {"p": q2.p, "yaw": float(q2.yaw) + PI}
	return {"p": VSLOT, "yaw": 0.0}


static func apc_at(S: Array, p: Vector2, yaw: float) -> void:
	if REC_ONLY:   # the overlap audit adds its own vehicle boxes
		return
	VEH.build("a_cg_apc", S, M.sub(_T, w(Vector3(p.x, p.y, 0.0)), yaw), {})


static func sally_port(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = SALLY
	floor_of(pt, [r[0], r[1], r[2], 3.87], Color8(118, 118, 112))
	bx(pt, r[0], r[1], 3.87, 4.0, 0.0, 1.1, C_CONC)   # south wall (cut at 1.1 m to show the trap)
	haz(pt, Vector3(r[0] + 0.05, 3.935, 1.101), Vector3(r[1] - 0.05, 3.935, 1.101), 12, Vector3(0, 0, 1))
	# vertical-lift steel gates in portal frames at x 7.5 (outer) and 11.5 (inner)
	for g in [["outer", 7.5], ["inner", 11.5]]:
		var gx: float = g[1]
		var o = gate_open(g[0])
		for py in [0.06, 3.81]:
			rod(pt, Vector3(gx, py, 0.0), Vector3(gx, py, 6.6), 0.12, STEEL_D)
		bx(pt, gx - 0.06, gx + 0.06, 0.06, 3.81, 6.6, 6.8, STEEL_D)
		var gz = 3.3 * o
		bx(pt, gx - 0.04, gx + 0.04, 0.12, 3.75, gz, gz + 3.2, C_STEEL)
		haz(pt, Vector3(gx + 0.041, 0.2, gz + 0.25), Vector3(gx + 0.041, 3.7, gz + 0.25), 10, Vector3(1, 0, 0))
		lamp(pt, gx + 0.08, 3.6, 3.4, true, o > 0.98)
	# on the lift apron (layout v2): a drive-over under-vehicle scanner plate in the in lane and an overhead scan arch;
	# the APC is scanned as it rolls off the lift, and the images come up on the inspection console in the trap
	var a = vin_pose()
	var drive = running() and PH >= 0.08 and PH < 0.20 and a.p.x > 4.6 and a.p.x < 8.0
	bx(pt, 5.6, 7.2, 2.25, 2.95, 0.0, 0.03, Color8(60, 64, 70))
	if drive:
		var sxp = clampf(a.p.x, 5.6, 7.2)
		ln(pt, Vector3(sxp, 2.27, 0.035), Vector3(sxp, 2.93, 0.035), Color8(120, 240, 160))
	for py in [2.05, 3.2]:
		rod(pt, Vector3(6.6, py, 0.0), Vector3(6.6, py, 3.4), 0.08, Color8(200, 204, 206))
	bx(pt, 6.55, 6.65, 2.05, 3.2, 3.4, 3.55, Color8(200, 204, 206))
	if drive:
		glow(pt, Vector3(6.6, 2.6, 3.4), 0.5, Color(0.3, 1.0, 0.4, 0.5))
	var scan = running() and PH >= 0.28 and PH < 0.48   # the mirror inspection in the trap, both gates shut
	bx(pt, 10.9, 11.3, 3.55, 3.8, 0.0, 1.1, C_DESK)
	pg(pt, [Vector3(10.95, 3.549, 0.9), Vector3(11.25, 3.549, 0.9), Vector3(11.25, 3.549, 1.08), Vector3(10.95, 3.549, 1.08)], C_SCRN if scan else Color8(40, 50, 60), Vector3(0, -1, 0))
	# the two APCs
	apc_at(S, a.p, float(a.yaw))
	if running():   # the outbound APC is only on this floor while the swap runs
		var b = vout_pose()
		apc_at(S, b.p, float(b.yaw))
	if sd():   # both gates locked out for the night
		for gx in [7.5, 11.5]:
			tag(pt, gx + 0.1, 3.7, 1.2, Vector3(1, 0, 0))
	if em():   # the trap is empty and sealed; the inspectors cover the outer gate from the console end
		fig(S, INSPECT, 10.78, 3.7, 4, "act_0" if int(PH * 16.0) % 4 == 0 else "idle")
		fig(S, INSPECT, 10.6, 3.2, 4, "idle")
		return
	if sd():
		return
	# inspectors: one walks round the stopped APC with a mirror, one at the console
	if scan:
		var loop = [Vector2(8.3, 1.9), Vector2(10.85, 1.9), Vector2(10.85, 3.35), Vector2(8.3, 3.35), Vector2(8.3, 1.9)]
		var q = along(loop, (PH - 0.28) / 0.2)
		fig(S, INSPECT, q.p.x, q.p.y, face_k(float(q.yaw)), "walk_%d" % (int(PH * 64.0) % 6))
	else:
		fig(S, INSPECT, 8.1, 3.4, 2 if PH < 0.5 else 0, "idle")
	fig(S, INSPECT, 10.78, 3.7, 0, "act_0" if scan else "idle")   # at the console, clear of the APC's turn


# ------------------------------------------------------------------ screening hall
static func screening(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = SCREEN_H
	floor_of(pt, r, Color8(134, 136, 136))
	wallxh(pt, 6.5, r[0], 9.5)
	wallxh(pt, 10.0, r[0], 9.5)
	wally(pt, r[0], 6.5, 10.0, [[7.0, 8.0], [8.5, 9.5]])
	bx(pt, 7.1, 9.45, 8.22, 8.28, 0.0, 1.0, STEEL_L)   # divider: in lane north, out lane south
	for qx in [7.3, 7.6]:   # queue stanchions
		for qy in [7.1, 7.9]:
			rod(pt, Vector3(qx, qy, 0.0), Vector3(qx, qy, 0.95), 0.03, STEEL_D)
	for ty in [7.05, 7.95]:   # badge turnstiles (waist-high gates either side of the lane)
		bx(pt, 7.85, 8.0, ty - 0.08, ty + 0.08, 0.0, 1.0, Color8(60, 66, 72))
	var badge = running() and PH >= 0.15 and PH < 0.17
	lamp(pt, 7.92, 7.13, 1.0, true, badge)
	bx(pt, 8.1, 8.7, 6.58, 6.85, 0.0, 1.1, Color8(200, 204, 206))   # bag x-ray, the screener's screen
	for k in 3:   # bags on the belt (the belt stops in lockdown and shutdown)
		var u = fposmod((PH if running() else 0.0) * 4.0 + k / 3.0, 1.0)
		ln(pt, Vector3(8.11 + 0.58 * u, 6.71, 0.7), Vector3(8.13 + 0.58 * u, 6.71, 0.7), Color8(40, 40, 40))
	bx(pt, 8.1, 8.14, 6.6, 6.82, 1.1, 1.4, Color8(40, 44, 48))
	for py in [7.05, 7.95]:   # walk-through metal detector arch
		rod(pt, Vector3(8.95, py, 0.0), Vector3(8.95, py, 2.1), 0.06, Color8(200, 204, 206))
	bx(pt, 8.92, 8.98, 7.05, 7.95, 2.1, 2.25, Color8(200, 204, 206))
	if running() and PH >= 0.18 and PH < 0.21:
		glow(pt, Vector3(8.95, 7.5, 2.2), 0.6, Color(0.3, 1.0, 0.4, 0.6))
	bx(pt, 9.05, 9.45, 6.55, 6.95, 0.0, 2.0, Color8(90, 110, 130))   # search booth (curtained)
	rod(pt, Vector3(8.4, 8.9, 0.0), Vector3(8.4, 8.9, 2.2), 0.05, STEEL_D)   # full-height exit turnstile on the out lane
	bx(pt, 8.25, 8.55, 8.32, 9.95, 2.2, 2.3, STEEL_D)
	var ra = TAU * 0.25 * ss(0.62, 0.65, PH) if running() else 0.0
	for arm in 3:
		for az in [0.5, 1.0, 1.5]:
			var aa = ra + TAU * arm / 3.0
			ln(pt, Vector3(8.4, 8.9, az), Vector3(8.4 + 0.2 * cos(aa), 8.9 + 0.2 * sin(aa), az), STEEL_L)
	if em():   # lockdown: screening closed, both guards cover the two doors from the court
		fig(S, GUARD_SEC, 8.4, 6.95, face(8.4, 6.95, 7.0, 7.5), "aim")
		fig(S, GUARD_SEC, 9.25, 7.2, face(9.25, 7.2, 7.0, 9.0), "aim_c")
		return
	if sd():   # closed for the night: nobody in the hall
		return
	fig(S, GUARD_SEC, 8.4, 6.95, 6, "act_0" if PH >= 0.14 and PH < 0.19 else "idle")   # screener at the x-ray
	fig(S, GUARD_SEC, 9.25, 7.2, face(9.25, 7.2, 8.95, 7.5), "idle")                    # search guard by the arch


# ------------------------------------------------------------------ blast tunnel, pocket, lock
static func tunnel(S: Array) -> void:
	var pt = M.part(S, 1)
	floor_of(pt, [9.625, 10.875, 4.0, 14.0], Color8(112, 110, 104))
	for seg in [[4.0, 7.0], [8.0, 8.5], [9.5, 14.0]]:   # west wall: full height (the screening doors are its gaps)
		bx(pt, 9.5, 9.625, seg[0], seg[1], 0.0, 3.0, C_CONC)
	for seg in [[4.0, 4.5], [8.0, 14.0]]:                # east wall, cut at 1.1 m (the lock's jamb and the outer door's pocket fill 4.5-8.0)
		bx(pt, 10.875, 11.0, seg[0], seg[1], 0.0, 1.1, C_CONC)
	haz(pt, Vector3(10.94, 8.05, 1.101), Vector3(10.94, 13.95, 1.101), 20, Vector3(0, 0, 1))
	# blast pocket at the dead end: blast-valve louvres in the end wall, relief grating
	for k in 6:
		ln(pt, Vector3(9.7 + k * 0.2, 13.97, 0.5), Vector3(9.7 + k * 0.2, 13.97, 2.6), Color8(60, 60, 58), Vector3(0, -1, 0))
	bx(pt, 9.7, 10.8, 13.2, 13.9, 0.0, 0.05, Color8(70, 70, 66))
	for ly in [5.0, 8.5, 11.5]:   # tunnel lights
		cz(pt, 9.66, ly, 2.6, 2.7, 0.06, Color8(240, 230, 180), 6)


static func lock(S: Array) -> void:
	var pt = M.part(S, 1)
	floor_of(pt, LOCK, Color8(120, 118, 110))
	bx(pt, LOCK[0], LOCK[1], 4.375, 4.5, 0.0, 4.0, C_CONC)          # north wall (full height)
	bx(pt, OUTER_X + 0.25, INNER_X - 0.05, 6.5, 6.625, 0.0, 1.1, C_CONC)   # south wall between the pockets, cut at 1.1 m
	for jx in [OUTER_X, INNER_X]:   # door jambs above the opening (full height)
		bx(pt, jx, jx + 0.2, 4.5, DOOR_Y0, 0.0, 4.0, C_CONC)
	for d in [["outer", OUTER_X], ["inner", INNER_X]]:   # each door slides south in a slot: two side plates and an end cap, cut at 1.1 m
		var x0: float = d[1]
		bx(pt, x0 - 0.05, x0 - 0.02, DOOR_Y0 + 1.5, 8.0, 0.0, 1.1, C_CONC)
		bx(pt, x0 + 0.22, x0 + 0.25, DOOR_Y0 + 1.5, 8.0, 0.0, 1.1, C_CONC)
		bx(pt, x0 - 0.02, x0 + 0.22, 7.95, 8.0, 0.0, 1.1, C_CONC)
		var o = door_open(d[0])
		var y0 = DOOR_Y0 + 1.6 * o
		bx(pt, x0 + 0.01, x0 + 0.19, y0, y0 + 1.5, 0.0, 3.0, Color8(120, 126, 130))
		haz(pt, Vector3(x0 + 0.191, y0 + 0.05, 2.8), Vector3(x0 + 0.191, y0 + 1.45, 2.8), 6, Vector3(1, 0, 0))
		for hy in [0.4, 0.75, 1.1]:   # locking bolts
			cz(pt, x0 + 0.2, y0 + hy, 1.5, 1.65, 0.12, Color8(200, 200, 196), 8)
		ln(pt, Vector3(x0 + 0.1, 7.95, 1.0), Vector3(x0 + 0.1, y0 + 1.5, 1.0), Color8(60, 110, 170))   # hydraulic ram
		lamp(pt, x0 + 0.1, 4.45, 4.0, true, o > 0.98)
	bx(pt, 11.75, 12.25, 4.5, 4.54, 1.4, 1.9, Color8(60, 66, 72))   # interlock panel: never both green
	lamp(pt, 11.85, 4.55, 1.6, true, door_open("outer") < 0.02 and not em())   # lockdown: both red - sealed
	lamp(pt, 12.15, 4.55, 1.6, true, door_open("inner") < 0.02 and not em())
	if sd():   # the outer door's hydraulics are serviced overnight: ram isolated and tagged, a fitter at the slab
		tag(pt, 11.2, 4.77, 1.4)   # on the ram's isolation valve, the lock side of the jamb
		bx(pt, 11.15, 11.45, 6.05, 6.35, 0.0, 0.35, Color8(60, 110, 170))   # hydraulic service cart
		fig(S, CREWP, 11.35, 5.4, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


# ------------------------------------------------------------------ the two people through the lock
static func _walk(pts: Array, a: float, b: float) -> Dictionary:
	var q = along(pts, ss(a, b, PH))
	return {"p": q.p, "k": face_k(float(q.yaw)), "mode": "walk_%d" % (int(PH * 64.0) % 6)}


static func in_pose() -> Dictionary:
	var u = PH
	if u < 0.03:
		return {"p": LIFT_IN, "k": 0, "mode": "idle"}
	if u < 0.16:
		return _walk([LIFT_IN, Vector2(5.4, 4.3), Vector2(5.6, 5.4), Vector2(7.0, 7.5)], 0.03, 0.16)
	if u < 0.26:
		return _walk([Vector2(7.0, 7.5), Vector2(9.5, 7.5), Vector2(10.25, 7.5), Vector2(10.25, 5.5), Vector2(10.6, 5.5)], 0.16, 0.26)
	if u < 0.44:
		return {"p": Vector2(10.6, 5.5), "k": 0, "mode": "idle"}
	if u < 0.52:
		return _walk([Vector2(10.6, 5.5), Vector2(12.0, 5.3)], 0.44, 0.52)
	if u < 0.64:
		return {"p": Vector2(12.0, 5.3), "k": 0, "mode": "idle"}
	if u < 0.72:
		return _walk([Vector2(12.0, 5.3), Vector2(13.5, 5.3)], 0.64, 0.72)
	if u < 0.90:
		return _walk([Vector2(13.5, 5.3), Vector2(13.5, 4.0), SPINE_END], 0.72, 0.90)
	return {"p": SPINE_END, "k": 4, "mode": "idle"}


static func out_pose() -> Dictionary:
	var u = PH
	if u < 0.03:
		return {"p": SPINE_END, "k": 4, "mode": "idle"}
	if u < 0.18:
		return _walk([SPINE_END, Vector2(13.5, 4.0), Vector2(13.5, 5.7), Vector2(13.4, 5.7)], 0.03, 0.18)
	if u < 0.26:
		return {"p": Vector2(13.4, 5.7), "k": 4, "mode": "idle"}
	if u < 0.32:
		return _walk([Vector2(13.4, 5.7), Vector2(11.6, 5.9)], 0.26, 0.32)
	if u < 0.44:
		return {"p": Vector2(11.6, 5.9), "k": 4, "mode": "idle"}
	if u < 0.48:
		return _walk([Vector2(11.6, 5.9), Vector2(10.25, 5.9)], 0.44, 0.48)
	if u < 0.60:
		return _walk([Vector2(10.25, 5.9), Vector2(10.25, 9.0), Vector2(9.5, 9.0)], 0.48, 0.60)
	if u < 0.75:
		return _walk([Vector2(9.5, 9.0), Vector2(7.0, 9.0), Vector2(5.6, 5.6), Vector2(5.4, 4.3), LIFT_IN], 0.60, 0.75)
	return {"p": LIFT_IN, "k": 0, "mode": "idle"}


static func traffic(S: Array) -> void:
	if em():   # lockdown: nobody moves through the lock; the two caught inside mask up in the vestibule
		fig(S, CREWM, 13.4, 5.3, 0, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
		fig(S, CREWM, 13.4, 6.2, 0, "idle")
		return
	if sd():
		return
	var a = in_pose()
	var b = out_pose()
	fig(S, CREWP, a.p.x, a.p.y, int(a.k), a.mode)
	fig(S, CREWP, b.p.x, b.p.y, int(b.k), b.mode)


# ------------------------------------------------------------------ north band: QRF bays, ready room, armory
static func bays(S: Array) -> void:
	var pt = M.part(S, 1)
	floor_of(pt, BAYS, Color8(110, 108, 100))
	wallxh(pt, 3.5, BAYS[0] + 0.1, BAYS[1], [[13.6, 14.2]])   # clear of the inner gate   # low wall to the spine, personnel gate
	for cx in [12.5, 14.5]:   # charging posts on the north wall
		bx(pt, cx - 0.15, cx + 0.15, 0.08, 0.3, 0.0, 1.7, Color8(60, 70, 80))
		lamp(pt, cx, 0.31, 1.4, true, true)
	apc_at(S, VBAY_A2, 0.0)   # the second QRF vehicle, parked and charging
	ln(pt, Vector3(14.5, 0.3, 1.0), Vector3(14.5, 1.2, 1.2), Color8(30, 30, 30))


static func ready_room(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = READY
	floor_of(pt, r, Color8(100, 104, 96))
	wally(pt, r[0], r[2], r[3])
	wallxh(pt, r[3], r[0], r[1], [[16.2, 16.8]])
	for by in [0.25, 1.05]:   # double bunks along the north wall side
		for c in [[15.62, by + 0.03], [16.45, by + 0.03], [15.62, by + 0.6], [16.45, by + 0.6]]:
			rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 1.6), 0.04, STEEL_D)
		bx(pt, 15.6, 16.47, by, by + 0.63, 0.3, 0.45, Color8(90, 100, 80))
		bx(pt, 15.6, 16.47, by, by + 0.63, 1.3, 1.45, Color8(90, 100, 80))
	bx(pt, 17.35, 17.7, 0.2, 2.2, 0.0, 1.9, Color8(80, 88, 72))   # kit racks: helmets, plate carriers
	for k in 5:
		cz(pt, 17.33, 0.4 + k * 0.38, 1.6, 1.75, 0.12, Color8(62, 68, 54), 8)
	bx(pt, 15.55, 15.62, 2.3, 3.3, 0.9, 2.0, Color8(200, 204, 206))   # briefing board
	pg(pt, [Vector3(15.621, 2.4, 1.0), Vector3(15.621, 3.2, 1.0), Vector3(15.621, 3.2, 1.9), Vector3(15.621, 2.4, 1.9)], Color8(120, 150, 120), Vector3(1, 0, 0))
	bx(pt, 16.0, 16.4, 2.3, 3.2, 0.0, 0.45, Color8(120, 110, 96))     # bench
	if em():   # lockdown: the QRF has gone to its vehicle
		return
	fig(S, QRF, 16.6, 2.5, face(16.6, 2.5, 15.6, 2.8), "idle")
	fig(S, QRF, 16.6, 3.05, face(16.6, 3.05, 15.6, 2.8), "act_0" if int(PH * 32.0) % 8 < 2 else "idle")


static func armory(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = ARMORY
	floor_of(pt, r, Color8(100, 100, 96))
	wally(pt, r[0], r[2], r[3])
	wallxh(pt, r[3], r[0], r[1], [[18.4, 19.2], [19.4, 19.8]])   # issue window gap + the vault day gate
	bx(pt, 18.4, 19.2, 3.47, 3.53, 0.0, 1.05, Color8(150, 130, 100))   # issue counter in the window
	for gx in [19.4, 19.8]:   # vault day gate: barred
		rod(pt, Vector3(gx, 3.5, 0.0), Vector3(gx, 3.5, 2.1), 0.04, STEEL_D)
	for k in 6:
		ln(pt, Vector3(19.43 + k * 0.06, 3.5, 0.1), Vector3(19.43 + k * 0.06, 3.5, 2.0), STEEL_D, Vector3(0, 1, 0))
	bx(pt, 17.9, 19.9, 0.08, 0.4, 0.0, 1.9, Color8(70, 76, 70))   # rifle racks on the north wall
	for k in 14:
		ln(pt, Vector3(18.0 + k * 0.13, 0.405, 0.4), Vector3(18.0 + k * 0.13, 0.405, 1.6), Color8(40, 42, 40), Vector3(0, 1, 0))
	bx(pt, 19.55, 19.92, 0.6, 2.2, 0.0, 1.6, Color8(90, 100, 80))   # ammunition lockers
	bx(pt, 17.9, 18.25, 1.4, 2.6, 0.0, 0.85, Color8(120, 110, 96))  # armorer's cleaning / repair bench
	lamp(pt, 19.9, 2.9, 2.2, true, true)                            # vault alarm (set when empty)
	var at_window = em() or (running() and PH >= 0.38 and PH < 0.58)
	fig(S, OFFICER, 18.8, 3.1, 2 if at_window else face(18.8, 3.1, 18.1, 2.0), "act_0" if at_window else "idle")   # armorer


static func qrf_pose() -> Dictionary:
	var pts = [Vector2(16.5, 2.75), Vector2(16.5, 4.0), Vector2(18.8, 4.0), Vector2(18.8, 3.85)]
	var u = PH
	if u < 0.12:
		return {"p": pts[0], "k": 6, "mode": "idle"}
	if u < 0.38:
		return _walk(pts, 0.12, 0.38)
	if u < 0.58:
		return {"p": pts[3], "k": 6, "mode": "act_0" if u < 0.5 else "idle"}
	if u < 0.84:
		var rb = pts.duplicate()
		rb.reverse()
		return _walk(rb, 0.58, 0.84)
	return {"p": pts[0], "k": 6, "mode": "idle"}


static func ammo_pose() -> Dictionary:
	# lockdown: an ammunition runner between the armory issue window and the QRF's APC (there and back each loop)
	var pts = [Vector2(18.8, 3.8), Vector2(13.9, 3.8), Vector2(13.9, 2.6)]
	var u = PH
	if u < 0.10:
		return {"p": pts[0], "k": 6, "mode": "act_0"}
	if u < 0.40:
		return _walk(pts, 0.10, 0.40)
	if u < 0.60:
		return {"p": pts[2], "k": 4, "mode": "act_0" if u < 0.5 else "idle"}
	if u < 0.90:
		var rb = pts.duplicate()
		rb.reverse()
		return _walk(rb, 0.60, 0.90)
	return {"p": pts[0], "k": 6, "mode": "act_0"}


static func qrf_run(S: Array) -> void:
	if em():   # the QRF squad stacked at its APC's side, weapons drawn, waiting for the order; the runner brings ammo
		for i in 4:
			fig(S, QRF, 11.95 + i * 0.4, 2.4, 6, "act_0" if (i + int(PH * 16.0)) % 5 == 0 else "idle")
		var r = ammo_pose()
		fig(S, QRF, r.p.x, r.p.y, int(r.k), r.mode)
		return
	if sd():
		return
	var a = qrf_pose()
	fig(S, QRF, a.p.x, a.p.y, int(a.k), a.mode)


# ------------------------------------------------------------------ vestibule, holding, decon
static func vestibule(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = VEST
	floor_of(pt, r, Color8(150, 156, 160))
	wallxh(pt, 4.5, r[0] + 0.1, r[1], [[13.2, 13.8]])   # north: clean exit to spine A
	wally(pt, r[1], 4.5, 7.5, [[5.8, 6.4]])              # east: into decon
	wallxh(pt, 7.5, 13.15, r[1])   # south: from the inner door's slot
	bx(pt, 13.75, 13.95, 6.9, 7.45, 0.0, 1.8, Color8(200, 204, 206))   # overpressure gauge board + mask rack
	lamp(pt, 13.85, 6.88, 1.6, true, true)


static func holding(S: Array) -> void:
	var pt = M.part(S, 1)
	floor_of(pt, [11.25, 12.85, 6.63, 7.5], Color8(140, 140, 136))
	bx(pt, 12.03, 12.07, 6.63, 7.45, 0.0, 2.2, C_CONC)   # wall between the two cells
	for cx0 in [11.25, 12.07]:   # barred fronts facing security control
		for k in 9:
			ln(pt, Vector3(cx0 + 0.05 + k * 0.08, 7.47, 0.0), Vector3(cx0 + 0.05 + k * 0.08, 7.47, 2.1), STEEL_D, Vector3(0, 1, 0))
		bx(pt, cx0 + 0.05, cx0 + 0.65, 6.7, 6.95, 0.0, 0.45, Color8(90, 96, 100))   # bunk
	fig(S, CREWP, 11.55, 7.15, 2, "idle")   # one held for questioning


static func decon(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = DECON
	floor_of(pt, r, Color8(170, 180, 186))
	wallxh(pt, 4.5, r[0], r[1], [[16.6, 17.4]])   # north: the clean exit to spine A
	wallxh(pt, 7.5, r[0], r[1])
	wally(pt, r[1], 4.5, 7.5)   # east wall, to the link corridor
	# 1 outer-garment drop: lidded bins and the disposal chute
	for k in 2:
		cz(pt, 14.25 + k * 0.3, 4.75, 0.0, 0.9, 0.5, Color8(200, 170, 40), 10)
	cz(pt, 14.85, 4.75, 0.0, 2.6, 0.6, Color8(120, 126, 130), 10)
	# 2 three showers along the north wall: stalls, heads, drains; the walk route runs along y 6.1
	for k in 3:
		var sx0 = 15.0 + k * 0.42
		bx(pt, sx0, sx0 + 0.03, 4.6, 5.45, 0.0, 2.1, Color8(200, 210, 214))
		cz(pt, sx0 + 0.21, 4.65, 2.2, 2.28, 0.1, STEEL_L, 6)
		bx(pt, sx0 + 0.12, sx0 + 0.3, 5.0, 5.18, 0.0, 0.01, Color8(60, 64, 66))
	bx(pt, 16.26, 16.29, 4.6, 5.45, 0.0, 2.1, Color8(200, 210, 214))
	# 3 radiation portal monitor across the route
	for py in [5.6, 6.6]:
		bx(pt, 16.45, 16.6, py - 0.08, py + 0.08, 0.0, 2.1, Color8(230, 200, 40))
	lamp(pt, 16.52, 5.5, 2.12, true, true)
	# 4 redress: clean clothing shelves and a bench
	bx(pt, 17.05, 17.4, 6.2, 7.4, 0.0, 1.9, Color8(150, 156, 160))
	bx(pt, 16.75, 16.95, 6.9, 7.4, 0.0, 0.45, Color8(120, 110, 96))
	if em():   # lockdown: the line made ready for anyone coming in contaminated
		fig(S, DECONP, 14.5, 6.9, face(14.5, 6.9, 14.0, 6.1), "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		fig(S, DECONP, 15.4, 6.9, face(15.4, 6.9, 15.4, 6.1), "idle")
	elif running():
		fig(S, DECONP, 14.5, 6.9, face(14.5, 6.9, 14.0, 6.1), "idle" if int(PH * 32.0) % 8 < 5 else "act_0")   # attendant on standby


# ------------------------------------------------------------------ guard mount, security control, rest, aid
static func guard_mount(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = MOUNT
	floor_of(pt, r, Color8(104, 108, 100))
	wally(pt, r[0], r[2], r[3], [[5.5, 6.3]])
	wallxh(pt, r[3], r[0], r[1])
	cz(pt, 18.75, 4.85, 0.0, 0.9, 0.25, Color8(150, 130, 90), 10)   # weapon clearing barrel by the door
	bx(pt, 19.92, 19.97, 5.0, 7.0, 0.9, 2.0, Color8(200, 204, 206))  # duty board
	pg(pt, [Vector3(19.919, 5.1, 1.0), Vector3(19.919, 6.9, 1.0), Vector3(19.919, 6.9, 1.9), Vector3(19.919, 5.1, 1.9)], Color8(120, 150, 120), Vector3(-1, 0, 0))
	if sd():   # nobody on mount overnight
		return
	if em():   # the relief, briefed and armed, faces the door for dispatch; the sergeant on the radio at the door
		for gy in [5.4, 6.0, 6.6]:
			fig(S, GUARD_SEC, 19.3, gy, 4, "idle")
		fig(S, SERGEANT, 18.85, 6.0, 0, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
		return
	for gy in [5.4, 6.0, 6.6]:   # three guards stood in line facing the board
		fig(S, GUARD_SEC, 19.1, gy, 0, "idle")
	var sy = 5.2 + 1.6 * (0.5 - 0.5 * cos(TAU * PH))   # the sergeant walks the line and inspects
	fig(S, SERGEANT, 19.55, sy, 4 if int(PH * 16.0) % 4 == 0 else (2 if sin(TAU * PH) > 0.0 else 6), "walk_%d" % (int(PH * 64.0) % 6))


static func security_control(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = CSC
	floor_of(pt, [11.15, r[1], 8.0, r[3]], Color8(96, 100, 108))
	wallxh(pt, 10.0, r[0], r[1], [[13.2, 13.8]])
	wally(pt, r[1], 7.5, 10.0)
	# video wall on the north side (between the lock-door pockets): feeds cycle; one shows the court's searchlight
	bx(pt, 11.3, 12.75, 8.02, 8.12, 0.8, 2.8, Color8(30, 34, 38))
	for gx in 4:
		for gz in 3:
			var c = int(PH * 4.0 + gx * 1.3 + gz * 2.1) % 3
			var col = [Color8(80, 100, 96), Color8(96, 110, 120), Color8(110, 104, 90)][c]
			if em() and gz == 2 and gx < 2:   # the lift and court cameras flagged red
				col = Color8(200, 50, 40) if int(PH * 8.0) % 2 == 0 else Color8(110, 40, 36)
			pg(pt, [Vector3(11.35 + gx * 0.35, 8.121, 0.9 + gz * 0.62), Vector3(11.65 + gx * 0.35, 8.121, 0.9 + gz * 0.62),
				Vector3(11.65 + gx * 0.35, 8.121, 1.45 + gz * 0.62), Vector3(11.35 + gx * 0.35, 8.121, 1.45 + gz * 0.62)], col, Vector3(0, 1, 0))
	var sp = 0.5 - 0.5 * cos(TAU * PH)
	glow(pt, Vector3(11.4 + 0.2 * sp, 8.13, 2.4), 0.18, Color(1.0, 0.95, 0.7, 0.8))
	bx(pt, 11.4, 13.6, 8.6, 8.85, 0.0, 0.8, C_DESK)   # the desk facing the wall: doors, gates, alarms, radio
	lamp(pt, 11.6, 8.6, 0.81, true, door_open("outer") < 0.02)
	lamp(pt, 11.8, 8.6, 0.81, true, door_open("inner") < 0.02)
	lamp(pt, 12.0, 8.6, 0.81, true, gate_open("outer") < 0.02)
	lamp(pt, 12.2, 8.6, 0.81, true, gate_open("inner") < 0.02)
	for ox in ([12.6] if sd() else [11.9, 12.6, 13.3]):
		fig(S, STAFF, ox, 9.1, 6, "act_0" if em() and int(PH * 16.0 + ox * 3.0) % 3 < 2 or int(PH * 32.0 + ox * 3.0) % 6 < 2 else "idle")
	if sd():
		return
	bx(pt, 13.45, 13.9, 9.4, 9.85, 0.0, 0.8, C_DESK)   # supervisor's desk
	fig(S, SERGEANT, 13.3, 9.6, 0, "idle")


static func guard_rest(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = REST
	floor_of(pt, r, Color8(110, 104, 96))
	wallxh(pt, 10.0, r[0], r[1], [[15.4, 16.0]])
	wally(pt, r[1], 7.5, 10.0, [[8.4, 9.2]])
	bx(pt, 14.1, 15.9, 7.58, 7.88, 0.0, 1.9, Color8(150, 156, 160))   # lockers
	for k in 2:   # bunks
		bx(pt, 16.4, 17.4, 7.65 + k * 0.7, 8.15 + k * 0.7, 0.0, 0.45, Color8(90, 100, 80))
	bx(pt, 14.4, 15.2, 8.6, 9.1, 0.0, 0.75, Color8(150, 130, 100))    # table
	bx(pt, 14.1, 14.35, 9.3, 9.9, 0.0, 0.9, Color8(200, 204, 206))    # kitchenette
	if em():   # lockdown: the rest guards have gone to hold spine A
		return
	fig(S, GUARD_SEC, 14.8, 9.35, 6, "act_0" if int(PH * 32.0) % 8 < 3 else "idle")
	if running():
		fig(S, GUARD_SEC, 15.45, 8.85, 4, "idle")


static func aid_post(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = AID
	floor_of(pt, r, Color8(196, 200, 196))
	wally(pt, r[0], r[2], r[3], [[8.4, 9.2]])
	wallxh(pt, r[3], r[0], r[1])
	bx(pt, 19.0, 19.8, 8.0, 8.5, 0.0, 0.8, Color8(220, 220, 214))   # trauma bed
	cz(pt, 19.85, 8.25, 0.0, 1.7, 0.1, STEEL_L, 6)                   # drip stand
	bx(pt, 19.55, 19.92, 9.0, 9.9, 0.0, 1.9, Color8(200, 204, 206))  # medical cabinet
	cz(pt, 18.65, 7.7, 1.6, 1.65, 0.15, Color8(200, 40, 40), 8)
	fig(S, MEDIC_SC, 19.3, 8.8, face(19.3, 8.8, 19.4, 8.25), "act_0" if (em() and int(PH * 32.0) % 4 < 3) or int(PH * 32.0) % 6 < 2 else "idle")


# ------------------------------------------------------------------ comms + command post
static func comms(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = COMMS
	floor_of(pt, r, Color8(104, 108, 112))
	wallxh(pt, r[2], r[0], r[1], [[12.0, 12.6]])
	wally(pt, r[1], r[2], r[3])
	for ry in [11.9, 12.9]:   # rack rows, LEDs blinking
		bx(pt, 11.6, 13.3, ry, ry + 0.3, 0.0, 2.2, Color8(40, 44, 48))
		for k in 9:
			var on = (k * 7 + int(PH * 16.0) + int(ry)) % 4 != 0
			cz(pt, 11.7 + k * 0.18, ry + 0.31, 1.2 + 0.3 * (k % 3), 1.24 + 0.3 * (k % 3), 0.03, Color8(110, 220, 120) if on else Color8(240, 170, 40), 6)
	bx(pt, 11.08, 11.4, 11.4, 13.8, 0.0, 0.8, C_DESK)   # radio desk, radio stacks
	for k in 3:
		bx(pt, 11.1, 11.38, 11.6 + k * 0.7, 11.9 + k * 0.7, 0.8, 1.25, Color8(60, 70, 60))
	bx(pt, 13.05, 13.4, 13.4, 13.9, 0.0, 1.6, Color8(200, 204, 206))   # UPS
	fig(S, STAFF, 11.52, 12.6, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


static func command_post(S: Array) -> void:
	var pt = M.part(S, 1)
	var r = CP
	floor_of(pt, r, Color8(96, 100, 108))
	wallxh(pt, r[2], r[0], r[1], [[13.8, 14.6]])
	# the common operating picture: a video wall along the north side, tracks crossing it, a sweep turning
	bx(pt, 15.0, 19.6, 11.08, 11.2, 0.6, 3.4, Color8(30, 34, 38))
	pg(pt, [Vector3(15.05, 11.201, 0.7), Vector3(19.55, 11.201, 0.7), Vector3(19.55, 11.201, 3.3), Vector3(15.05, 11.201, 3.3)],
		Color8(62, 30, 30) if em() else (Color8(20, 34, 40) if sd() else Color8(26, 52, 62)), Vector3(0, 1, 0))
	if em():   # the raid flagged on the picture: the entrance level outlined in red, flashing
		var fl = 0.5 + 0.5 * cos(TAU * PH * 8.0)
		glow(pt, Vector3(15.6, 11.21, 2.6), 0.6, Color(1.0, 0.2, 0.15, 0.4 + 0.5 * fl))
		ln(pt, Vector3(15.2, 11.205, 2.2), Vector3(16.2, 11.205, 2.2), Color8(240, 60, 40), Vector3(0, 1, 0))
		ln(pt, Vector3(15.2, 11.205, 3.0), Vector3(16.2, 11.205, 3.0), Color8(240, 60, 40), Vector3(0, 1, 0))
	for gx in 5:
		ln(pt, Vector3(15.1 + gx * 1.0, 11.202, 0.75), Vector3(15.1 + gx * 1.0, 11.202, 3.25), Color8(50, 90, 100), Vector3(0, 1, 0))
	for k in 6:
		var u = fposmod(PH * (1.0 + k % 2) + k * 0.17, 1.0)
		glow(pt, Vector3(15.2 + 4.2 * u, 11.21, 1.0 + 2.0 * fposmod(k * 0.37, 1.0) + 0.25 * sin(TAU * (u + k * 0.2))), 0.25,
			Color(0.35, 0.6, 1.0, 0.8) if k % 3 else Color(1.0, 0.3, 0.25, 0.8))
	var sa = TAU * PH
	ln(pt, Vector3(19.0, 11.203, 2.4), Vector3(19.0 + 0.45 * cos(sa), 11.203, 2.4 + 0.45 * sin(sa)), Color8(120, 240, 160), Vector3(0, 1, 0))
	# two tiers of consoles facing it; operators behind them, looking north
	for row in [[12.0, 0.0, 12.45], [12.75, 0.25, 13.2]]:
		var dy: float = row[0]
		var rz: float = row[1]
		if rz > 0.0:
			bx(pt, 15.0, 19.6, 12.6, 13.4, 0.0, rz, Color8(80, 84, 90))
		bx(pt, 15.2, 19.4, dy, dy + 0.25, rz, rz + 0.8, Color8(70, 78, 88))
		var seat = 0
		for ox in [15.6, 16.5, 17.4, 18.3, 19.1]:
			bx(pt, ox - 0.18, ox + 0.18, dy + 0.02, dy + 0.07, rz + 0.8, rz + 1.12, Color8(40, 44, 48))
			var manned = not (rz > 0.0 and ox > 19.0)
			if sd():   # overnight: two consoles on the front row
				manned = rz == 0.0 and (ox == 15.6 or ox == 17.4)
			if manned:
				var busy_n = 3 if em() else 6
				fig(S, STAFF, ox, float(row[2]), 6, "act_0" if (seat + int(PH * 32.0 + dy * 5.0)) % busy_n < 2 else "idle", rz)
			seat += 1
	# watch officer's dais behind the rows; glass briefing room at the west end
	bx(pt, 16.6, 18.0, 13.45, 13.95, 0.0, 0.6, Color8(80, 84, 90))
	bx(pt, 16.7, 17.9, 13.45, 13.62, 0.6, 1.4, Color8(70, 78, 88))
	fig(S, OFFICER, 17.3, 13.8, 6, "act_0" if int(PH * 32.0) % (4 if em() else 8) < 3 else "idle", 0.6)
	for c in [[13.6, 12.6], [14.7, 12.6], [13.6, 13.95], [14.7, 13.95]]:
		rod(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0], c[1], 2.6), 0.05, STEEL_L)
	pg(pt, [Vector3(14.7, 12.6, 0.0), Vector3(14.7, 13.95, 0.0), Vector3(14.7, 13.95, 2.6), Vector3(14.7, 12.6, 2.6)], Color(0.6, 0.8, 0.9, 0.25), Vector3(1, 0, 0))
	pg(pt, [Vector3(13.6, 12.6, 0.0), Vector3(14.7, 12.6, 0.0), Vector3(14.7, 12.6, 2.6), Vector3(13.6, 12.6, 2.6)], Color(0.6, 0.8, 0.9, 0.25), Vector3(0, -1, 0))
	bx(pt, 13.8, 14.5, 13.05, 13.5, 0.0, 0.75, Color8(150, 130, 100))
	if sd():   # overnight: the briefing room is dark and nobody walks the picture
		return
	fig(S, OFFICER, 14.15, 12.85, 2, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")
	fig(S, STAFF, 14.15, 13.7, 6, "act_0" if em() and int(PH * 16.0) % 2 == 0 else "idle")
	if em():   # the duty officer at the picture, on the entrance level
		fig(S, OFFICER, 15.8, 11.55, 6, "act_0" if int(PH * 16.0) % 4 < 3 else "idle")
		return
	var wx = 15.2 + 4.2 * (0.5 - 0.5 * cos(TAU * PH))   # the duty officer walks along the picture
	fig(S, OFFICER, wx, 11.55, 0 if sin(TAU * PH) > 0.0 else 4, "walk_%d" % (int(PH * 64.0) % 6))


static func corridors(S: Array) -> void:
	var pt = M.part(S, 1)
	for r in [SPINE_A, SPINE_B, LINK]:
		floor_of(pt, r, Color8(150, 156, 160))
	for ly in [4.0, 10.5]:
		for lx in [12.5, 15.0, 17.5, 19.5]:
			cz(pt, lx, ly, 3.0, 3.05, 0.1, Color8(240, 230, 180), 6)
	if em():   # lockdown: the inner line - two guards from the rest room hold spine A on the vestibule door
		for gx in [12.55, 14.45]:
			fig(S, GUARD_SEC, gx, 4.25, face(gx, 4.25, 13.5, 4.6), "aim_c")
	if sd():   # the night sergeant walks the round: spine A, the link corridor, spine B, and back
		var q = round_pose()
		fig(S, SERGEANT, q.p.x, q.p.y, int(q.k), q.mode)


static func round_pose() -> Dictionary:
	var pts = [Vector2(12.0, 4.0), Vector2(18.0, 4.0), Vector2(18.0, 10.5), Vector2(12.0, 10.5)]
	if PH < 0.02:
		return {"p": pts[0], "k": 0, "mode": "idle"}
	if PH < 0.48:
		return _walk(pts, 0.02, 0.48)
	if PH < 0.52:
		return {"p": pts[3], "k": 4, "mode": "act_0"}   # checks the comms room door
	if PH < 0.98:
		var rb = pts.duplicate()
		rb.reverse()
		return _walk(rb, 0.52, 0.98)
	return {"p": pts[0], "k": 0, "mode": "idle"}


# ------------------------------------------------------------------ back rooms through their doors
static func _peek_cbrn(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 13.0, 14.0, -3.0, -1.0, -0.02, 0.0, Color8(100, 104, 100))
	for k in 2:
		bx(pt, 13.15 + k * 0.45, 13.5 + k * 0.45, -2.8, -2.3, 0.0, 2.2, Color8(170, 176, 180))


static func _peek_escape(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 16.0, 17.0, -3.0, -1.0, -0.02, 0.0, Color8(104, 108, 112))
	for st in 6:
		ln(pt, Vector3(16.3, -2.9, 0.4 * st), Vector3(16.7, -2.9, 0.4 * st), STEEL_L, Vector3(0, 1, 0))
