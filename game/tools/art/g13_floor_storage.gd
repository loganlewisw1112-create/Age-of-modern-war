extends "res://tools/art/g13_floor_kit.gd"
## G13 UNDERSTRIKE - STORAGE (bunker floor 13): salvage recovered from new excavation, stock for shipments. Layout v1
## approved 2026-12-11 (docs/g13/storage/layout_storage_v1.json, tools/art/g13_storage_wireframe.py). 4 m tiles; z m.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage --frames=0-31 --out=<abs dir>
## LOOP (32 frames)
##   skip handler   full skip at the lift .00-.06, to the hopper .06-.20, raise .20-.28, tip .28-.38, lower .38-.44,
##                  back .44-.60, empty skip into the lift / full one out .60-.70, waits
##   recovery line  rock flows all loop: hopper -> scalping screen -> jaw crusher -> cone crusher -> sizing screen ->
##                  overband magnet (steel off) -> eddy-current separator (non-ferrous off) -> picking cabin -> the two
##                  overhead conveyors; the bunker shuttle head visits bays 1-3 (.00/.33/.66)
##   baler          ram strokes twice; a bale is pushed out .45-.55
##   stacker cranes aisle 1 retrieves a pallet .00-.60 (aisle 2 the same, half a loop later)
##   forklift       store out-feed .00-.08 -> wrapper .08-.26 (wrapped .26-.38) -> picks it .40-.46 -> main lift
##                  .46-.62 -> drops .62-.68 -> back .68-.90
const HOP := [5.75, 8.25, 1.0, 3.5]
const CRUSH := [9.0, 13.25, 1.0, 3.5]
const METAL := [14.0, 20.0, 1.0, 3.5]
const STORE := [3.75, 10.0, 7.0, 13.5]
const STAGE := [10.75, 14.0, 7.0, 10.0]
const WEIGH := [10.75, 14.0, 10.75, 13.5]
const BALER := [14.75, 17.0, 7.0, 10.0]
const CAGE := [14.75, 17.0, 10.75, 13.5]
const BUNK := [17.75, 20.0, 7.0, 13.5]
const LINE_Y := 2.3
const AISLES := [4.9, 6.8]                # stacker crane aisle centres (x)
const RACKS := [[3.95, 4.55], [5.25, 6.45], [7.15, 7.75]]
const RACK_Y := [7.9, 13.3]
const WRAP := Vector2(12.4, 8.2)           # stretch wrapper turntable
const OUTFEED := Vector2(9.3, 6.75)        # store out-feed conveyor end at the aisle
const LIFT_FORK := Vector2(3.4, 5.9)       # forklift drop point at the main lift
const LIFT_SKIP := Vector2(2.3, 5.8)       # skip handler at the main lift
const HOP_FACE := Vector2(7.0, 4.0)        # skip handler tipping spot (service lane)
const C_ROCK := Color8(150, 140, 125)
const C_FINE := Color8(190, 184, 170)
const C_MID := Color8(160, 150, 135)
const C_COARSE := Color8(120, 112, 100)
const C_FE := Color8(140, 90, 70)
const C_NF := Color8(200, 200, 205)

const OPER := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(230, 130, 40),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 240, 235), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}   # plant operator: orange overall, hi-vis, white hard hat
const MECH_ST := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(60, 84, 120),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 200, 40), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}   # fitter
const SUPER_ST := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(230, 130, 40),
	"plate": Color8(240, 200, 40), "helm": Color8(60, 120, 210), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}   # line supervisor: blue hard hat
## Floor state: "run", "emergency" (belt fire in the picking cabin: the pull-cord has stopped the whole line where it
## stood, deluge on the picking belt, the hall mustered in the drive aisle, the supervisor counts heads, a two-man fire
## team at the cabin, the vault guard holds his post, strobes) or "shutdown" (end of shift: belts run empty, stacker
## cranes home, skip handler and forklift parked in the aisle, crushers, baler and cranes locked out and tagged, a
## floor scrubber does the aisle, the supervisor's checklist round, amber beacons). Set by the variant views' spec().
static var STATE = "run"
const MUSTER_ST := [10.3, 12.95, 5.1, 7.0]   # muster point in the drive aisle (tiles)
const PH_STOP := 0.92                        # where the hall's machines stand when the line is not running
const SKIP_PARK := Vector2(10.9, 5.8)        # shutdown parking in the drive aisle (yaw 0)
const FORK_PARK := Vector2(12.6, 5.8)
const WARDEN_ST := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(230, 130, 40),
	"plate": Color8(220, 60, 50), "helm": Color8(60, 120, 210), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(220, 60, 50)}   # the supervisor in the red warden's vest
const GUARD := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(50, 56, 70),
	"plate": Color8(40, 44, 52), "helm": Color8(40, 44, 52), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.0, "web": Color8(40, 44, 52)}


static func running() -> bool:
	return STATE == "run"


static func crew(S: Array, kit: Dictionary, x: float, y: float, k: int, mode: String, z := 0.0) -> void:
	# the hall's working crew: only at their posts while the line runs (the state overlays place them otherwise)
	if running():
		fig(S, kit, x, y, k, mode, z)


static func spec() -> Dictionary:
	STATE = "run"
	var paint: Array = []
	paint += hatch_segs(5.75, 3.5, 20.0, 5.0, Color(0.95, 0.78, 0.2, 0.18), 0.6)    # line service lane
	paint += _pl([Vector2(1.5, 6.0), Vector2(19.8, 6.0)], Color(0.92, 0.92, 0.88, 0.5))
	paint += rect_segs(14.0, 7.0, 14.75, 13.9, Color(0.95, 0.78, 0.2, 0.5), 0.2)       # south lane
	for ly in [7.3, 8.6, 9.6]:   # staging lane marks
		paint += _pl([Vector2(10.85, ly), Vector2(11.95, ly)], Color(0.35, 0.6, 0.95, 0.6))
	return {
		"name": "STORAGE - SALVAGE RECOVERY AND STOCK FOR SHIPMENTS", "file": "floor_storage", "frames": 32, "key": 10,
		"paint": paint, "hall": _hall_build, "bunker_fixtures": true,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - BUNKER FLOOR 13 - LAYOUT V1 - MUCK IN, AGGREGATE AND METAL OUT - HIGH-BAY STORE TO THE MAIN LIFT",
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [10.0, 11.0, -3.0, -1.0], "gate": [10, 11], "hd": 4.0, "build": _peek_dust},
			{"kind": "room", "axis": "n", "rect": [14.0, 15.0, -3.0, -1.0], "gate": [14, 15], "hd": 4.0, "build": _peek_assay},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 2.0, 3.0], "gate": [2, 3], "hd": 4.0, "build": _peek_spares},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 8.0, 9.0], "gate": [8, 9], "hd": 4.0, "build": _peek_control},
		],
		"closeups": [
			{"at": [7.0, 2.8, 2.0], "size": [430, 260], "frame": 10, "title": "SKIP HANDLER TIPS MUCK INTO THE GRIZZLY HOPPER"},
			{"at": [7.5, 2.0, 2.8], "size": [430, 260], "frame": 15, "title": "ROCK BREAKER BREAKS THE OVERSIZE ON THE GRIZZLY"},
			{"at": [15.6, 1.8, 1.2], "size": [430, 260], "frame": 5, "title": "CROSS-BELT SAMPLER - COURIER TAKES THE BUCKET TO THE ASSAY LAB"},
			{"at": [18.9, 7.2, 1.4], "size": [430, 260], "frame": 15, "title": "SKID-STEER DUMPS AGGREGATE INTO THE OUTBOUND SKIP"},
			{"at": [11.2, 2.3, 1.4], "size": [430, 260], "frame": 4, "title": "SCALPING SCREEN - JAW CRUSHER - CONE CRUSHER - SIZING SCREEN"},
			{"at": [16.3, 2.3, 1.4], "size": [430, 260], "frame": 6, "title": "OVERBAND MAGNET - EDDY-CURRENT SEPARATOR - PICKING CABIN"},
			{"at": [18.8, 9.0, 2.6], "size": [430, 260], "frame": 14, "title": "AGGREGATE BUNKERS - SHUTTLE HEAD FILLS THREE SIZES"},
			{"at": [15.9, 8.6, 1.4], "size": [430, 260], "frame": 15, "title": "CHANNEL BALER - RECOVERED METAL INTO BALES"},
			{"at": [6.0, 10.0, 4.0], "size": [430, 260], "frame": 8, "title": "HIGH-BAY STORE - STACKER CRANES IN BOTH AISLES"},
			{"at": [12.6, 8.4, 1.2], "size": [430, 260], "frame": 10, "title": "STAGING - STRETCH WRAPPER - FORKLIFT TO THE MAIN LIFT"},
			{"at": [15.9, 12.1, 1.4], "size": [430, 260], "frame": 20, "title": "SECURE SALVAGE CAGE - VAULT DOOR - GUARD"},
		],
		"strip_at": [10.0, 6.0, 1.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 3, "text": "A FULL MUCK SKIP COMES OFF THE MAIN LIFT", "at": [2.6, 5.8, 1.0]},
			{"frame": 10, "text": "THE SKIP HANDLER TIPS IT INTO THE GRIZZLY HOPPER", "at": [7.0, 3.4, 2.6]},
			{"frame": 5, "text": "CRUSHED, SCREENED - THE MAGNET LIFTS THE STEEL OUT", "at": [14.8, 2.3, 1.8]},
			{"frame": 12, "text": "PICKERS PULL THE VALUABLE SALVAGE BY HAND", "at": [17.6, 2.3, 1.4]},
			{"frame": 14, "text": "THE BREAKER HAMMERS THE OVERSIZE THROUGH THE GRIZZLY", "at": [7.2, 2.2, 3.2]},
			{"frame": 6, "text": "THE SAMPLER CUTS THE BELT; THE COURIER TAKES THE BUCKET TO ASSAY", "at": [15.2, 1.7, 1.0]},
			{"frame": 19, "text": "THE VALUABLES BOX GOES ACROSS THE FLOOR TO THE VAULT", "at": [14.4, 8.0, 1.0]},
			{"frame": 16, "text": "AGGREGATE TO THE BUNKERS, METAL TO THE BALER", "at": [17.0, 5.5, 5.0]},
			{"frame": 18, "text": "STACKER CRANE BRINGS A PALLET OUT OF THE HIGH BAY", "at": [5.5, 9.0, 3.0]},
			{"frame": 9, "text": "THE FORKLIFT PUTS IT ON THE STRETCH WRAPPER", "at": [12.4, 7.8, 1.0]},
			{"frame": 20, "text": "WRAPPED PALLET TO THE MAIN LIFT: SURFACE OR MAGLEV", "at": [3.6, 6.0, 1.0]},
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


static func rocks(pt: Dictionary, x0: float, x1: float, y: float, z: float, n: int, speed: int, col: Color, seed := 0) -> void:
	# lumps travelling along a belt from x0 to x1 (whole cycles per loop: seamless); the belts are run empty at shutdown
	if STATE == "shutdown":
		return
	for k in n:
		var u = fposmod(PH * float(speed) + (k + seed * 0.37) / float(n), 1.0)
		var x = lerpf(x0, x1, u)
		if x - 0.04 < x0 + 0.03 or x + 0.04 > x1 - 0.03:   # at the belt ends it has gone into (or not yet out of) the machine
			continue
		var dy = 0.06 * sin(k * 2.3 + seed)
		bx(pt, x - 0.04, x + 0.04, y + dy - 0.04, y + dy + 0.04, z, z + 0.12, col)


static func belt(pt: Dictionary, x0: float, x1: float, y: float, z := 0.9) -> void:
	conveyor(pt, x0, x1, y, 1.2, z)


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	var ph0 = PH
	if not running():
		PH = PH_STOP
	_machines(S)
	PH = ph0
	emergency_st(S)
	shutdown_st(S)
	wall_services(S, [[10, 11], [14, 15]], [[2, 3], [8, 9]], false)
	_labels_st()


static func _machines(S: Array) -> void:
	hopper(S)
	crushing(S)
	metal(S)
	overhead(S)
	bunkers(S)
	baler(S)
	cage(S)
	store(S)
	staging(S)
	weigh(S)
	skip_handler(S)
	forklift(S)
	rock_breaker(S)
	line_kit(S)
	sampler_run(S)
	valuables_run(S)
	loader(S)
	floor_safety(S)
	dispatch_extras(S)


static func _labels_st() -> void:
	mark(1, 7.0, 2.2, 3.6, "SKIP TIPPING HOPPER - GRIZZLY - APRON FEEDER")
	mark(2, 11.1, 2.2, 3.6, "CRUSHING + SCREENING - JAW + CONE CRUSHERS")
	mark(3, 17.0, 2.2, 3.6, "METAL RECOVERY - MAGNET - EDDY CURRENT - PICKING CABIN")
	mark(4, 18.9, 10.3, 3.4, "AGGREGATE BUNKERS - THREE SIZES")
	mark(5, 15.9, 8.5, 2.8, "BALER + SALVAGE BINS")
	mark(6, 15.9, 12.1, 2.8, "SECURE SALVAGE CAGE")
	mark(7, 6.0, 10.6, 10.6, "HIGH-BAY STORE - STACKER CRANES")
	mark(8, 12.4, 8.5, 2.4, "SHIPMENT STAGING - STRETCH WRAPPER")
	mark(9, 12.4, 12.1, 2.2, "WEIGH + PACK")
	mark(10, 17.0, 5.5, 6.0, "OVERHEAD CONVEYORS (5 M)")
	mark(11, 10.5, -0.5, 4.2, "DUST FILTER PLANT")
	mark(12, 14.5, -0.5, 4.2, "ASSAY LAB")
	mark(13, -0.5, 2.5, 4.2, "BELT + SPARES STORE")
	mark(14, -0.5, 8.5, 4.2, "LINE CONTROL + WELFARE")
	mark(15, 7.6, 1.6, 4.6, "HYDRAULIC ROCK BREAKER ON THE GRIZZLY - DUST SPRAYS")
	mark(16, 8.5, 2.3, 1.8, "TRAMP METAL DETECTOR")
	mark(17, 13.6, 2.8, 2.0, "BELT SCALE - PULL-CORD E-STOPS")
	mark(18, 16.35, 2.3, 1.8, "CROSS-BELT SAMPLER -> ASSAY LAB")
	mark(19, 18.9, 6.2, 3.0, "SKID-STEER LOADS AGGREGATE INTO A SKIP")
	mark(20, 14.4, 8.0, 2.2, "VALUABLES RUN TO THE VAULT")


# ------------------------------------------------------------------ hopper, apron feeder
static func hopper(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, HOP[0], HOP[1], HOP[2], HOP[3], 0.0, 0.02, Color8(118, 114, 106))
	bx(pt, 6.3, 8.1, 1.3, 3.2, 0.0, 2.6, Color8(120, 124, 126))            # hopper body
	for k in 9:   # grizzly bars over the top
		ln(pt, Vector3(6.35 + k * 0.2, 1.35, 2.62), Vector3(6.35 + k * 0.2, 3.15, 2.62), Color8(60, 60, 60))
	bx(pt, 6.45, 7.95, 1.5, 3.0, 2.55, 2.6, Color8(110, 100, 88))   # rock in the hopper
	belt(pt, 8.1, 9.05, LINE_Y, 0.9)   # apron feeder to the line
	rocks(pt, 8.1, 9.05, LINE_Y, 0.92, 3, 6, C_ROCK, 1)
	bx(pt, 5.8, 6.2, 1.05, 1.5, 0.0, 2.4, Color8(80, 88, 96))   # operator booth (window to the hopper)
	pg(pt, [Vector3(6.201, 1.1, 1.2), Vector3(6.201, 1.45, 1.2), Vector3(6.201, 1.45, 2.0), Vector3(6.201, 1.1, 2.0)], Color(0.6, 0.8, 0.9, 0.5), Vector3(1, 0, 0))
	crew(S, OPER, 5.95, 1.6, 2, "act_0" if PH >= 0.26 and PH < 0.4 else "idle")
	lamp(pt, 8.1, 3.25, 2.7, true, not (PH >= 0.2 and PH < 0.44))   # red while a skip is tipping


# ------------------------------------------------------------------ crushing + screening
static func crushing(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, CRUSH[0], CRUSH[1], CRUSH[2], CRUSH[3], 0.0, 0.02, Color8(118, 114, 106))
	var vib = 0.015 * sin(TAU * PH * 32.0)
	# scalping screen (vibrating deck on springs)
	for lx in [9.15, 9.95]:
		bx(pt, lx - 0.04, lx + 0.04, 1.95, 2.65, 0.0, 1.0, STEEL_D)
	bx(pt, 9.1 + vib, 10.0 + vib, 1.9, 2.7, 1.0, 1.5, Color8(90, 120, 90))
	rocks(pt, 9.1, 10.0, LINE_Y, 1.52, 3, 6, C_ROCK, 2)
	# jaw crusher with its flywheel
	bx(pt, 10.15, 10.9, 1.8, 2.8, 0.0, 2.2, Color8(60, 64, 66))
	bx(pt, 10.37, 10.67, 1.74, 1.78, 0.8, 1.8, Color8(40, 40, 40))   # flywheel on the jaw's side
	var fa = TAU * PH * 8.0
	ln(pt, Vector3(10.52, 1.739, 1.3), Vector3(10.52 + 0.12 * cos(fa), 1.739, 1.3 + 0.45 * sin(fa)), YEL, Vector3(0, -1, 0))
	belt(pt, 10.9, 11.4, LINE_Y, 0.9)
	rocks(pt, 10.9, 11.4, LINE_Y, 0.92, 2, 6, C_MID, 3)
	# cone crusher
	cz(pt, 11.95, LINE_Y, 0.0, 1.8, 2.2, Color8(70, 110, 140), 16)
	cz(pt, 11.95, LINE_Y, 1.8, 2.5, 1.2, Color8(60, 64, 66), 12, 0.6)
	# sizing screen (three decks) with its three outlet chutes, the dust hoods and ducts
	for lx in [12.62, 13.17]:
		bx(pt, lx - 0.04, lx + 0.04, 1.65, 2.95, 0.0, 1.2, STEEL_D)
	for dk in 3:
		bx(pt, 12.56 - vib, 13.22 - vib, 1.6, 3.0, 1.2 + dk * 0.25, 1.28 + dk * 0.25, Color8(90, 120, 90))
	rocks(pt, 12.56, 13.22, LINE_Y, 1.82, 3, 8, C_FINE, 4)
	for hx in [10.52, 11.95, 12.8]:
		rod(pt, Vector3(hx, 1.25, 2.6), Vector3(hx, 1.25, 6.0), 0.12, Color8(150, 156, 160))
		ln(pt, Vector3(hx, 1.25, 6.0), Vector3(hx, 0.2, 6.0), Color8(150, 156, 160))
	belt(pt, 13.25, 14.0, LINE_Y, 0.9)
	rocks(pt, 13.25, 14.0, LINE_Y, 0.92, 3, 6, C_MID, 5)
	bx(pt, 9.05, 9.6, 1.05, 1.45, 0.0, 2.4, Color8(80, 88, 96))   # crusher operator's booth
	crew(S, OPER, 9.8, 1.25, 2, "act_0" if int(PH * 32.0) % 6 < 2 else "idle")


# ------------------------------------------------------------------ metal recovery + picking cabin
static func metal(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, METAL[0], METAL[1], METAL[2], METAL[3], 0.0, 0.02, Color8(118, 114, 106))
	belt(pt, 14.1, 15.6, LINE_Y, 0.9)   # magnet belt, then the separator drum, then the picking belt
	rocks(pt, 14.1, 15.6, LINE_Y, 0.92, 4, 6, C_MID, 6)
	belt(pt, 16.2, 19.55, LINE_Y, 0.9)
	rocks(pt, 16.2, 19.55, LINE_Y, 0.92, 8, 4, C_MID, 7)
	# overband magnet: its own belt carries the steel off sideways into the FE bin
	bx(pt, 14.4, 15.2, 1.85, 2.75, 1.7, 2.2, Color8(60, 100, 170))
	for k in (4 if STATE != "shutdown" else 0):
		var u = fposmod(PH * 8.0 + k * 0.25, 1.0)
		var py = lerpf(2.3, 1.95, u)   # carried under the magnet's belt to its discharge end
		bx(pt, 14.75, 14.85, py - 0.04, py + 0.04, 1.55, 1.65, C_FE)
	for d in [-0.06, 0.06]:   # discharge chute down into the FE bin
		ln(pt, Vector3(14.8 + d, 1.9, 1.6), Vector3(14.8 + d, 1.45, 0.95), STEEL_L)
	bx(pt, 14.5, 15.1, 1.1, 1.5, 0.0, 0.9, Color8(170, 70, 50))   # FE bin
	# eddy-current separator: the drum throws the non-ferrous metal forward into the NF bin
	bx(pt, 15.6, 16.2, 1.95, 2.65, 0.55, 1.15, Color8(200, 160, 40))
	for k in (3 if running() else 0):   # (stopped: nothing in flight)
		var u2 = fposmod(PH * 8.0 + k / 3.0, 1.0)
		var px = 15.9 + 0.3 * u2
		var pz = 1.2 + 0.5 * sin(PI * u2)
		bx(pt, px - 0.03, px + 0.03, 1.6 - 0.3 * u2 - 0.03, 1.6 - 0.3 * u2 + 0.03, pz, pz + 0.06, C_NF)
	bx(pt, 15.9, 16.5, 1.1, 1.3, 0.0, 0.9, Color8(150, 150, 160))   # NF bin
	# picking cabin (glass box over the belt), three pickers, the valuables chute
	for e in [[16.6, 1.7, 18.6, 1.7], [16.6, 2.9, 18.6, 2.9]]:
		bx(pt, e[0], e[2], e[1] - 0.03, e[1] + 0.03, 0.0, 1.0, Color8(200, 204, 206))
		pg(pt, [Vector3(e[0], e[1], 1.0), Vector3(e[2], e[1], 1.0), Vector3(e[2], e[1], 3.0), Vector3(e[0], e[1], 3.0)], Color(0.6, 0.8, 0.9, 0.18), Vector3(0, 1, 0))
	pg(pt, [Vector3(16.6, 1.7, 3.0), Vector3(18.6, 1.7, 3.0), Vector3(18.6, 2.9, 3.0), Vector3(16.6, 2.9, 3.0)], Color(0.6, 0.8, 0.9, 0.15))   # glass roof
	for e in [[16.6, 1.7, 18.6, 1.7], [18.6, 1.7, 18.6, 2.9], [16.6, 2.9, 18.6, 2.9], [16.6, 1.7, 16.6, 2.9]]:
		ln(pt, Vector3(e[0], e[1], 3.0), Vector3(e[2], e[3], 3.0), STEEL_L)
	for i in 3:
		var px2 = 16.9 + i * 0.6
		crew(S, OPER, px2, 1.92, 4, "act_0" if int(PH * 32.0 + i * 2.0) % 4 < 2 else "idle")
	bx(pt, 18.75, 19.1, 3.0, 3.35, 0.0, 0.9, Color8(200, 160, 40))   # valuables bin (south side: the runner takes it to the cage)
	crew(S, OPER, 15.5, 3.2, 0, "act_0" if int(PH * 32.0) % 8 < 2 else "idle")   # separator tech
	# transfer tower at the head of the line: splits to the two overhead conveyors
	bx(pt, 19.55, 19.95, 1.9, 2.7, 0.0, 2.2, Color8(120, 124, 126))


# ------------------------------------------------------------------ overhead conveyors (5 m) over the aisle
static func overhead(S: Array) -> void:
	var pt = M.part(S, 1)
	for c in [[18.5, 3.2, 7.6], [15.75, 3.2, 7.7]]:
		var x = c[0]
		var y0 = c[1]
		var y1 = c[2]
		# incline up out of the line, level span, drop at the far end
		ln(pt, Vector3(x - 0.12, y0, 1.8), Vector3(x - 0.12, y0 + 0.4, 5.0), STEEL_D)
		ln(pt, Vector3(x + 0.12, y0, 1.8), Vector3(x + 0.12, y0 + 0.4, 5.0), STEEL_D)
		bx(pt, x - 0.12, x + 0.12, y0 + 0.4, y1, 4.8, 5.0, Color8(90, 96, 100))
		for k in int((y1 - y0 - 0.4) / 0.3):
			var yy = y0 + 0.4 + k * 0.3
			ln(pt, Vector3(x - 0.12, yy, 4.8), Vector3(x - 0.12, yy + 0.15, 4.3), STEEL_D)   # truss
			ln(pt, Vector3(x + 0.12, yy, 4.8), Vector3(x + 0.12, yy + 0.15, 4.3), STEEL_D)
		ln(pt, Vector3(x - 0.12, y0 + 0.4, 4.3), Vector3(x - 0.12, y1, 4.3), STEEL_D)
		ln(pt, Vector3(x + 0.12, y0 + 0.4, 4.3), Vector3(x + 0.12, y1, 4.3), STEEL_D)
		for k in (8 if STATE != "shutdown" else 0):
			var u = fposmod(PH * 4.0 + k / 8.0, 1.0)
			var yy2 = lerpf(y0 + 0.4, y1, u)
			ln(pt, Vector3(x, yy2, 5.02), Vector3(x, yy2 + 0.08, 5.02), C_MID if x > 17.0 else C_FE)
		bx(pt, x - 0.15, x + 0.15, y1 - 0.15, y1 + 0.15, 0.0, 4.8, Color8(220, 170, 40))   # support tower at the far end


# ------------------------------------------------------------------ aggregate bunkers
static func bunkers(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, BUNK[0], BUNK[1], BUNK[2], BUNK[3], 0.0, 0.02, Color8(130, 126, 116))
	for wx in [18.5, 19.25]:   # push walls between the bays
		bx(pt, wx - 0.05, wx + 0.05, 7.9, 13.4, 0.0, 2.6, Color8(170, 166, 156))
	bx(pt, BUNK[0], BUNK[1], 13.35, 13.45, 0.0, 2.6, Color8(170, 166, 156))
	var cols = [C_FINE, C_MID, C_COARSE]
	for i in 3:   # piles (stepped)
		var cx = 18.1 + i * 0.75
		for st in 4:
			var hw = 0.3 - st * 0.06
			bx(pt, cx - hw, cx + hw, 9.0 + st * 0.2, 13.2 - st * 0.4, st * 0.5, st * 0.5 + 0.5, cols[i])
	# shuttle conveyor across the bay heads, its head visits each bay; the stream falls on that pile
	bx(pt, 17.9, 19.9, 7.75, 7.95, 4.5, 4.7, Color8(90, 96, 100))
	var bay = int(PH * 3.0) % 3
	var hx = 18.1 + bay * 0.75
	bx(pt, hx - 0.15, hx + 0.15, 7.7, 8.0, 4.2, 4.5, Color8(220, 170, 40))
	for k in (5 if running() else 0):
		var dz = fposmod(PH * 24.0 + k / 5.0, 1.0)
		bx(pt, hx - 0.04, hx + 0.04, 8.3 - 0.03, 8.3 + 0.03, 4.1 - 2.4 * dz, 4.2 - 2.4 * dz, cols[bay])
	bx(pt, 17.76, 17.88, 7.75, 7.95, 0.0, 4.5, STEEL_D)


# ------------------------------------------------------------------ baler + salvage bins
static func baler(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, BALER[0], BALER[1], BALER[2], BALER[3], 0.0, 0.02, Color8(118, 114, 106))
	bx(pt, 15.0, 16.8, 8.4, 8.9, 0.0, 1.6, Color8(60, 110, 160))     # channel baler
	bx(pt, 15.55, 15.95, 8.35, 8.95, 1.6, 2.6, Color8(60, 110, 160))  # infeed hopper under the conveyor drop
	var ram = 15.05 + 0.35 * maxf(0.0, sin(TAU * PH * 2.0))   # stops short of the infeed hopper
	bx(pt, ram, ram + 0.08, 8.45, 8.85, 1.6, 1.75, Color8(200, 200, 196))
	if PH >= 0.45 and PH < 0.55:   # a fresh bale pushed out of the chamber end
		var bx0 = lerpf(16.5, 16.8, ss(0.45, 0.55, PH))
		bx(pt, bx0, bx0 + 0.25, 8.95, 9.2, 0.0, 0.6, C_FE)
	for b in 3:   # bales stacked by the baler
		bx(pt, 15.1 + b * 0.32, 15.38 + b * 0.32, 9.25, 9.6, 0.0, 0.65, C_FE)
	for b2 in 2:
		bx(pt, 15.1 + b2 * 0.32, 15.38 + b2 * 0.32, 9.25, 9.6, 0.65, 1.3, C_NF)
	for sb in [[15.0, 15.45], [16.2, 16.75]]:   # salvage bins either side of the conveyor drop
		bx(pt, sb[0], sb[1], 7.2, 7.75, 0.0, 0.9, Color8(80, 120, 80))
	crew(S, OPER, 16.5, 8.15, 4, "act_0" if sin(TAU * PH * 2.0) > 0.5 else "idle")


# ------------------------------------------------------------------ secure salvage cage
static func cage(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, CAGE[0], CAGE[1], CAGE[2], CAGE[3], 0.0, 0.02, Color8(110, 112, 118))
	var x0 = CAGE[0] + 0.05
	var x1 = CAGE[1] - 0.05
	var y0 = CAGE[2] + 0.05
	var y1 = CAGE[3] - 0.05
	for px in [x0, x1]:
		for py in [y0, y1]:
			bx(pt, px - 0.03, px + 0.03, py - 0.03, py + 0.03, 0.0, 3.0, Color8(90, 96, 100))
	for k in 12:   # mesh (north and east faces drawn; the vault door in the west face)
		ln(pt, Vector3(x0 + k * (x1 - x0) / 12.0, y0, 0.0), Vector3(x0 + k * (x1 - x0) / 12.0, y0, 3.0), Color8(150, 156, 160), Vector3(0, -1, 0))
		ln(pt, Vector3(x1, y0 + k * (y1 - y0) / 12.0, 0.0), Vector3(x1, y0 + k * (y1 - y0) / 12.0, 3.0), Color8(150, 156, 160), Vector3(1, 0, 0))
		ln(pt, Vector3(x0 + k * (x1 - x0) / 12.0, y1, 0.0), Vector3(x0 + k * (x1 - x0) / 12.0, y1, 3.0), Color8(150, 156, 160), Vector3(0, 1, 0))
	bx(pt, x0 - 0.06, x0 + 0.02, 11.7, 12.6, 0.0, 2.4, Color8(120, 126, 130))   # vault door
	cz(pt, x0 - 0.07, 12.15, 1.1, 1.2, 0.3, Color8(200, 200, 196), 10)
	for py2 in [11.2, 12.9]:   # pallets of recovered metal ingots
		for px3 in [15.4, 16.2]:
			bx(pt, px3 - 0.25, px3 + 0.25, py2 - 0.18, py2 + 0.18, 0.0, 0.15, Color8(150, 120, 80))
			bx(pt, px3 - 0.22, px3 + 0.22, py2 - 0.15, py2 + 0.15, 0.15, 0.55, Color8(210, 190, 120))
	bx(pt, x1 - 0.1, x1 - 0.02, y0 + 0.1, y0 + 0.2, 2.6, 2.75, Color8(40, 44, 48))   # camera
	fig(S, GUARD, 14.45, 13.1, 2, "idle")


# ------------------------------------------------------------------ high-bay store, stacker cranes
static func crane_pose(aisle: int) -> Dictionary:
	var u = fposmod(PH + aisle * 0.5, 1.0) if STATE != "shutdown" else 0.8   # shutdown: both cranes home at the front
	var front = RACK_Y[0] + 0.1
	var slot_y = 12.4 - aisle * 2.0
	var slot_z = 4.2 + aisle * 2.0
	var y = front
	var z = 0.6
	var load = false
	if u < 0.2:
		y = lerpf(front, slot_y, ss(0.0, 0.2, u))
		z = lerpf(0.6, slot_z, ss(0.05, 0.2, u))
	elif u < 0.35:
		y = slot_y
		z = slot_z
		load = u >= 0.3
	elif u < 0.55:
		y = lerpf(slot_y, front, ss(0.35, 0.55, u))
		z = lerpf(slot_z, 0.6, ss(0.35, 0.5, u))
		load = true
	elif u < 0.6:
		load = u < 0.58
	return {"y": y, "z": z, "load": load, "slot_y": slot_y, "slot_z": slot_z, "u": u}


static func store(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, STORE[0], STORE[1], STORE[2], STORE[3], 0.0, 0.02, Color8(126, 130, 136))
	# racking: uprights every bay, beams at five levels, pallets (gaps at the slots the cranes work)
	for rk in RACKS:
		var y = RACK_Y[0]
		while y <= RACK_Y[1] + 0.01:
			for rx in [rk[0], rk[1]]:
				bx(pt, rx - 0.02, rx + 0.02, y - 0.02, y + 0.02, 0.0, 10.0, Color8(60, 100, 170))
			y += 0.6
		for lv in 5:
			var bz = 0.15 + lv * 2.0
			bx(pt, rk[0], rk[1], RACK_Y[0], RACK_Y[1], bz, bz + 0.06, Color8(230, 120, 40))
	for rk in RACKS:
		var yb = RACK_Y[0] + 0.3
		while yb < RACK_Y[1]:
			for lv in 5:
				var bz2 = 0.21 + lv * 2.0
				var skip = false
				for ai in 2:
					var cp = crane_pose(ai)
					if absf(yb - float(cp.slot_y)) < 0.25 and absf(bz2 - float(cp.slot_z)) < 0.5 and absf((rk[0] + rk[1]) * 0.5 - (AISLES[ai] + 0.85 * (1 if ai == 0 else -1))) < 0.7:
						skip = not (float(cp.u) < 0.3)
				if not skip:
					bx(pt, rk[0] + 0.05, rk[1] - 0.05, yb - 0.22, yb + 0.22, bz2, bz2 + 1.3, Color8(150, 120, 80) if (int(yb * 3.0) + lv) % 3 else Color8(90, 110, 140))
			yb += 0.6
	# the two stacker cranes: floor rail, top rail, mast and carriage; in/out conveyors at the aisle fronts
	for ai in 2:
		var ax = AISLES[ai]
		bx(pt, ax - 0.03, ax + 0.03, RACK_Y[0], RACK_Y[1], 0.0, 0.08, STEEL_D)
		ln(pt, Vector3(ax, RACK_Y[0], 10.2), Vector3(ax, RACK_Y[1], 10.2), STEEL_D)
		var c = crane_pose(ai)
		var cy: float = c.y
		bx(pt, ax - 0.1, ax + 0.1, cy - 0.15, cy + 0.15, 0.08, 0.5, Color8(230, 190, 40))
		bx(pt, ax - 0.05, ax + 0.05, cy - 0.06, cy + 0.06, 0.5, 10.1, Color8(230, 190, 40))
		bx(pt, ax - 0.2, ax + 0.2, cy + 0.07, cy + 0.27, float(c.z) - 0.1, float(c.z), Color8(200, 200, 196))
		if bool(c.load):
			bx(pt, ax - 0.2, ax + 0.2, cy + 0.07, cy + 0.27, float(c.z), float(c.z) + 1.2, Color8(150, 120, 80))
		belt(pt, ax - 0.25, ax + 0.25, 7.45, 0.6)
	# out-feed conveyor to the aisle (pallets wait at its end for the forklift)
	conveyor(pt, 8.2, 9.6, 7.45, 1.6, 0.6)
	bx(pt, 9.1, 9.5, 7.05, 7.25, 0.0, 0.6, STEEL_D)
	if PH >= 0.9 or PH < 0.05:
		bx(pt, 9.1, 9.5, 7.25, 7.65, 0.6, 1.6, Color8(150, 120, 80))
	crew(S, WORKER, 8.6, 8.0, 0, "act_0" if int(PH * 32.0) % 6 < 2 else "idle")   # store controller at the P&D


# ------------------------------------------------------------------ shipment staging, stretch wrapper
static func staging(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, STAGE[0], STAGE[1], STAGE[2], STAGE[3], 0.0, 0.02, Color8(126, 128, 122))
	for ly in [7.3, 8.6]:   # staged pallets, wrapped
		for k in 2:
			var px = 11.1 + k * 0.6
			bx(pt, px - 0.25, px + 0.25, ly + 0.15, ly + 0.55, 0.0, 0.15, Color8(150, 120, 80))
			bx(pt, px - 0.23, px + 0.23, ly + 0.17, ly + 0.53, 0.15, 1.35, Color8(200, 205, 215))
	# wrapper: turntable, mast with the film carriage rising and falling while it wraps (.26-.38)
	cz(pt, WRAP.x, WRAP.y, 0.0, 0.15, 0.7, STEEL_D, 14)
	bx(pt, WRAP.x + 0.35, WRAP.x + 0.45, WRAP.y - 0.05, WRAP.y + 0.05, 0.0, 2.6, Color8(220, 170, 40))
	var wrapping = PH >= 0.26 and PH < 0.38
	var fz = 0.4 + 1.0 * (0.5 - 0.5 * cos(TAU * ss(0.26, 0.38, PH))) if wrapping else 0.4
	bx(pt, WRAP.x + 0.28, WRAP.x + 0.35, WRAP.y - 0.06, WRAP.y + 0.06, fz, fz + 0.2, Color8(230, 230, 236))
	var on_table = PH >= 0.26 and PH < 0.42
	if on_table:
		var wrapped = ss(0.26, 0.38, PH)
		bx(pt, WRAP.x - 0.25, WRAP.x + 0.25, WRAP.y - 0.2, WRAP.y + 0.2, 0.15, 0.3, Color8(150, 120, 80))
		bx(pt, WRAP.x - 0.23, WRAP.x + 0.23, WRAP.y - 0.18, WRAP.y + 0.18, 0.3, 1.5, Color8(150, 120, 80).lerp(Color8(200, 205, 215), wrapped))
	crew(S, WORKER, 13.3, 8.6, 6, "act_0" if wrapping else "idle")
	cabinet(pt, 13.6, 13.9, 7.2, 7.5, 1.4, Color8(80, 88, 96))   # label printer / dispatch terminal


static func weigh(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, WEIGH[0], WEIGH[1], WEIGH[2], WEIGH[3], 0.0, 0.02, Color8(120, 116, 108))
	bx(pt, 11.0, 11.8, 11.1, 11.9, 0.0, 0.1, STEEL_D)   # pallet scale
	bx(pt, 11.05, 11.75, 11.15, 11.85, 0.1, 0.25, Color8(150, 120, 80))
	bx(pt, 11.05, 11.75, 11.15, 11.85, 0.25, 1.2, Color8(200, 205, 215))
	bx(pt, 11.95, 12.05, 11.3, 11.45, 0.0, 1.6, Color8(60, 66, 72))   # scale display post
	pg(pt, [Vector3(12.051, 11.31, 1.3), Vector3(12.051, 11.44, 1.3), Vector3(12.051, 11.44, 1.55), Vector3(12.051, 11.31, 1.55)], Color8(120, 240, 160), Vector3(1, 0, 0))
	for bxx in [12.6, 13.4]:   # packing benches
		bx(pt, bxx - 0.3, bxx + 0.3, 12.8, 13.2, 0.85, 0.92, Color8(170, 160, 140))
		bx(pt, bxx - 0.3, bxx + 0.3, 12.8, 13.2, 0.0, 0.85, Color8(120, 110, 96))
	bx(pt, 11.0, 11.9, 12.9, 13.4, 0.0, 2.4, Color8(170, 176, 180))   # manifest office
	crew(S, WORKER, 12.6, 12.45, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	crew(S, WORKER, 12.2, 11.6, 6, "act_0" if int(PH * 32.0 + 3.0) % 8 < 3 else "idle")


# ------------------------------------------------------------------ skip handler
static func skip_pose() -> Dictionary:
	if STATE == "shutdown":
		return {"p": SKIP_PARK, "yaw": 0.0, "full": false, "lift": 0.0, "tip": 0.0}
	var out = [LIFT_SKIP, Vector2(LIFT_SKIP.x, 5.6), Vector2(HOP_FACE.x, 5.6), HOP_FACE]
	var u = PH
	if u < 0.06:
		return {"p": LIFT_SKIP, "yaw": -PI * 0.5, "full": true, "lift": 0.0, "tip": 0.0}
	if u < 0.20:
		var q = along(out, ss(0.06, 0.20, u))
		return {"p": q.p, "yaw": q.yaw, "full": true, "lift": 0.0, "tip": 0.0}
	if u < 0.44:
		var lift = ss(0.20, 0.28, u) - ss(0.38, 0.44, u)
		var tip = ss(0.28, 0.32, u) - ss(0.35, 0.38, u)
		return {"p": HOP_FACE, "yaw": -PI * 0.5, "full": u < 0.33, "lift": lift, "tip": tip}
	if u < 0.60:
		var b = out.duplicate()
		b.reverse()
		var q2 = along(b, ss(0.44, 0.60, u))
		return {"p": q2.p, "yaw": q2.yaw, "full": false, "lift": 0.0, "tip": 0.0}
	return {"p": LIFT_SKIP, "yaw": -PI * 0.5, "full": u >= 0.66, "lift": 0.0, "tip": 0.0}


static func skip_handler(S: Array) -> void:
	var a = skip_pose()
	var p: Vector2 = a.p
	var T2 = M.sub(_T, w(Vector3(p.x, p.y, 0.0)), float(a.yaw))
	var pt = M.part(S, 1)
	L.bx(pt, T2, -1.4, 1.4, -0.8, 0.8, 0.3, 1.2, L.rp(Color8(230, 170, 40)))   # chassis
	L.bx(pt, T2, -1.4, -0.4, -0.8, 0.8, 1.2, 2.3, L.rp(Color8(60, 66, 72)))     # cab
	var lz = 1.2 + 1.8 * float(a.lift)
	var tip = float(a.tip)
	L.bx(pt, T2, 0.0, 1.9, -0.75, 0.75, lz, lz + 1.0 + 0.4 * tip, L.rp(Color8(110, 110, 100)))   # the skip
	if bool(a.full):
		L.bx(pt, T2, 0.1, 1.8, -0.65, 0.65, lz + 1.0, lz + 1.15, L.rp(C_ROCK))
	if tip > 0.3 and running():
		var pf = M.part(S, 1)
		for k in 5:
			var dz = fposmod(PH * 20.0 + k / 5.0, 1.0)
			bx(pf, p.x - 0.05, p.x + 0.05, 3.35, 3.45, 3.6 - 1.0 * dz, 3.7 - 1.0 * dz, C_ROCK)


# ------------------------------------------------------------------ forklift
static func fork_pose() -> Dictionary:
	if STATE == "shutdown":
		return {"p": FORK_PARK, "yaw": 0.0, "load": false}
	var u = PH
	var to_wrap = [Vector2(OUTFEED.x, 6.5), Vector2(WRAP.x, 6.5), Vector2(WRAP.x, 7.45)]
	var to_lift = [Vector2(WRAP.x, 7.45), Vector2(WRAP.x, 6.5), Vector2(LIFT_FORK.x, 6.5), LIFT_FORK]
	var back = [LIFT_FORK, Vector2(LIFT_FORK.x, 6.5), Vector2(OUTFEED.x, 6.5)]
	if u < 0.08:
		return {"p": Vector2(OUTFEED.x, 6.5), "yaw": PI * 0.5, "load": u >= 0.05}
	if u < 0.26:
		var q = along(to_wrap, ss(0.08, 0.26, u))
		return {"p": q.p, "yaw": q.yaw, "load": u < 0.24}
	if u < 0.40:
		var q1 = along([Vector2(WRAP.x, 7.45), Vector2(WRAP.x, 6.9)], ss(0.26, 0.32, u))
		return {"p": q1.p, "yaw": PI * 0.5, "load": false}
	if u < 0.46:
		var q2 = along([Vector2(WRAP.x, 6.9), Vector2(WRAP.x, 7.45)], ss(0.40, 0.44, u))
		return {"p": q2.p, "yaw": PI * 0.5, "load": u >= 0.44}
	if u < 0.62:
		var q3 = along(to_lift, ss(0.46, 0.62, u))
		return {"p": q3.p, "yaw": q3.yaw if u > 0.5 else PI * 0.5, "load": true}
	if u < 0.68:
		return {"p": LIFT_FORK, "yaw": -PI * 0.5, "load": u < 0.66}
	if u < 0.90:
		var q4 = along(back, ss(0.68, 0.90, u))
		return {"p": q4.p, "yaw": q4.yaw, "load": false}
	return {"p": Vector2(OUTFEED.x, 6.5), "yaw": PI * 0.5, "load": false}


static func forklift(S: Array) -> void:
	var a = fork_pose()
	var p: Vector2 = a.p
	var T2 = M.sub(_T, w(Vector3(p.x, p.y, 0.0)), float(a.yaw))
	var pt = M.part(S, 1)
	L.bx(pt, T2, -1.3, 0.4, -0.55, 0.55, 0.2, 1.1, L.rp(Color8(230, 170, 40)))
	L.bx(pt, T2, -1.1, 0.1, -0.55, 0.55, 1.1, 2.1, L.rp(Color8(60, 66, 72)))
	L.bx(pt, T2, 0.4, 0.55, -0.5, 0.5, 0.0, 2.4, L.rp(STEEL_D))   # mast
	if bool(a.load):
		L.bx(pt, T2, 0.6, 1.7, -0.55, 0.55, 0.2, 1.4, L.rp(Color8(150, 120, 80)))


# ------------------------------------------------------------------ back rooms through their doors
static func _peek_dust(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 10.0, 11.0, -3.0, -1.0, -0.02, 0.0, Color8(100, 104, 100))
	for k in 3:
		cz(pt, 10.2 + k * 0.3, -2.4, 0.0, 2.8, 0.5, Color8(180, 186, 190), 10)


static func _peek_assay(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, 14.0, 15.0, -3.0, -1.0, -0.02, 0.0, Color8(176, 186, 196))
	bx(pt, 14.2, 14.8, -2.6, -2.2, 0.0, 0.9, Color8(214, 216, 208))
	crew(S, WORKER, 14.5, -1.8, 0, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


static func _peek_spares(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 2.0, 3.0, -0.02, 0.0, Color8(110, 104, 92))
	for k in 3:
		cz(pt, -2.6 + k * 0.5, 2.5, 0.0, 1.0, 0.7, Color8(40, 40, 40), 12)


static func _peek_control(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 8.0, 9.0, -0.02, 0.0, Color8(120, 110, 96))
	cabinet(pt, -2.8, -2.4, 8.1, 8.9, 1.2, Color8(60, 66, 72))
	fig(S, WORKER, -2.0, 8.5, 6, "idle")   # the control room is manned in every state



# ================================================================== detail pass (2026-12-11)
static func rock_breaker(S: Array) -> void:
	# pedestal-mounted hydraulic breaker at the grizzly: folded until the skip has tipped, then breaks the oversize
	# block (.40-.56); dust-suppression sprays mist along the tipping edge while a skip tips (.26-.42)
	var pt = M.part(S, 1)
	cz(pt, 8.2, 1.15, 0.0, 1.8, 0.35, Color8(220, 170, 40), 10)
	var work = PH >= 0.40 and PH < 0.56
	var tip = Vector3(7.95, 1.45, 3.5)   # parked over the hopper corner
	if work:
		tip = Vector3(7.2 + 0.08 * sin(TAU * PH * 6.0), 2.2, 3.02 + 0.2 * maxf(0.0, sin(TAU * PH * 24.0)))
	elif PH >= 0.36 and PH < 0.40:
		tip = Vector3(7.95, 1.45, 3.5).lerp(Vector3(7.2, 2.2, 3.1), ss(0.36, 0.40, PH))
	elif PH >= 0.56 and PH < 0.60:
		tip = Vector3(7.2, 2.2, 3.1).lerp(Vector3(7.95, 1.45, 3.5), ss(0.56, 0.60, PH))
	var elbow = Vector3(7.9, 1.5, 4.6)
	for d in [-0.03, 0.03]:
		ln(pt, Vector3(8.2 + d, 1.15, 1.8), elbow + Vector3(d, 0.0, 0.0), Color8(220, 170, 40))
		ln(pt, elbow + Vector3(d, 0.0, 0.0), tip + Vector3(d, 0.0, 0.45), Color8(220, 170, 40))
	bx(pt, tip.x - 0.06, tip.x + 0.06, tip.y - 0.06, tip.y + 0.06, tip.z, tip.z + 0.45, Color8(60, 64, 66))
	if PH >= 0.38 and PH < 0.56:   # the oversize block, broken down through the bars
		var top = 2.95 - 0.33 * ss(0.42, 0.56, PH)
		bx(pt, 7.05, 7.35, 2.05, 2.35, 2.6, top, C_COARSE)
		if work and int(PH * 64.0) % 2 == 0:
			glow(pt, Vector3(7.2, 2.2, 2.9), 0.6, Color(0.85, 0.8, 0.7, 0.45))
	ln(pt, Vector3(6.4, 3.22, 2.7), Vector3(8.0, 3.22, 2.7), STEEL_L)   # spray bar
	if PH >= 0.26 and PH < 0.42:
		for k in 5:
			glow(pt, Vector3(6.6 + k * 0.35, 3.1, 2.4), 0.7, Color(0.85, 0.92, 1.0, 0.3))


static func line_kit(S: Array) -> void:
	var pt = M.part(S, 1)
	# tramp metal detector on the apron feeder (protects the jaw); flags tramp steel once a loop
	bx(pt, 8.45, 8.6, 2.04, 2.09, 0.6, 1.3, Color8(200, 60, 50))
	bx(pt, 8.45, 8.6, 2.51, 2.56, 0.6, 1.3, Color8(200, 60, 50))
	bx(pt, 8.45, 8.6, 2.04, 2.56, 1.3, 1.38, Color8(200, 60, 50))
	lamp(pt, 8.52, 2.3, 1.38, true, not (PH >= 0.6 and PH < 0.64))
	# pull-cord emergency stops along every belt run (posts at the ends, the cord at hip height)
	for seg in [[8.1, 9.05], [10.9, 11.4], [13.25, 14.0], [14.1, 15.6], [16.2, 19.55]]:
		for px in [seg[0] + 0.05, seg[1] - 0.05]:
			rod(pt, Vector3(px, 2.62, 0.0), Vector3(px, 2.62, 1.15), 0.03, YEL)
		ln(pt, Vector3(seg[0] + 0.05, 2.62, 1.1), Vector3(seg[1] - 0.05, 2.62, 1.1), Color8(230, 60, 40))
		bx(pt, seg[0] + 0.03, seg[0] + 0.07, 2.6, 2.64, 1.15, 1.3, Color8(230, 60, 40))   # e-stop switch box
	# belt scale on the product belt, its display post reading the tonnage (digits tick)
	bx(pt, 13.55, 13.65, 2.75, 2.85, 0.0, 1.6, Color8(60, 66, 72))
	pg(pt, [Vector3(13.56, 2.749, 1.3), Vector3(13.64, 2.749, 1.3), Vector3(13.64, 2.749, 1.55), Vector3(13.56, 2.749, 1.55)],
		Color8(120, 240, 160) if int(PH * 16.0) % 2 == 0 else Color8(90, 200, 130), Vector3(0, -1, 0))
	# inspection platform at the sizing screen: deck, posts, rail, stair; a fitter greases the bearings
	bx(pt, 12.45, 13.3, 3.05, 3.35, 1.5, 1.58, Color8(150, 150, 146))
	for px in [12.47, 13.28]:
		rod(pt, Vector3(px, 3.33, 0.0), Vector3(px, 3.33, 1.5), 0.04, STEEL_D)
		rod(pt, Vector3(px, 3.07, 0.0), Vector3(px, 3.07, 1.5), 0.04, STEEL_D)
	ln(pt, Vector3(12.45, 3.35, 2.6), Vector3(13.3, 3.35, 2.6), YEL)
	ln(pt, Vector3(13.3, 3.05, 2.6), Vector3(13.3, 3.35, 2.6), YEL)
	for st in 6:
		ln(pt, Vector3(12.45 - 0.08 * st, 3.25, 1.5 - 0.25 * st), Vector3(12.45 - 0.08 * st, 3.35, 1.5 - 0.25 * st), STEEL_L)
	crew(S, MECH_ST, 12.95, 3.2, 4, "act_0" if int(PH * 32.0) % 4 < 2 else "idle", 1.58)
	# picking cabin: chutes to sorted bins on its north side, air conditioning unit on the roof
	var bc = [Color8(70, 130, 200), Color8(200, 160, 40), Color8(90, 170, 90)]
	for i in 3:
		var bxc = 16.9 + i * 0.6
		bx(pt, bxc - 0.15, bxc + 0.15, 1.25, 1.6, 0.0, 0.75, bc[i])
		ln(pt, Vector3(bxc, 1.72, 1.0), Vector3(bxc, 1.5, 0.78), STEEL_L)
	bx(pt, 18.15, 18.5, 1.85, 2.25, 3.0, 3.45, Color8(200, 204, 206))
	var fa = TAU * PH * 10.0
	for bl in 3:
		ln(pt, Vector3(18.32, 2.05, 3.46), Vector3(18.32 + 0.1 * cos(fa + TAU * bl / 3.0), 2.05 + 0.1 * sin(fa + TAU * bl / 3.0), 3.46), Color8(30, 30, 30))
	# the line supervisor walks the crusher frontage with a tablet
	var sx = 9.2 + 4.2 * (0.5 - 0.5 * cos(TAU * PH))
	crew(S, SUPER_ST, sx, 3.78, 2 if sin(TAU * PH) > 0.0 else 6, "walk_%d" % (int(PH * 64.0) % 6))


static func sampler_run(S: Array) -> void:
	# cross-belt sampler cuts the stream four times a loop; the courier takes the sample bucket to the assay lab
	# hatch (.10-.22 out, .22-.28 hands it in, .28-.40 back, .40-.45 sets an empty bucket under the chute)
	var pt = M.part(S, 1)
	bx(pt, 16.28, 16.42, 2.04, 2.09, 0.6, 1.4, STEEL_D)
	bx(pt, 16.28, 16.42, 2.51, 2.56, 0.6, 1.4, STEEL_D)
	bx(pt, 16.28, 16.42, 2.04, 2.56, 1.4, 1.48, STEEL_D)
	var cut = fposmod(PH * 4.0, 1.0)
	var ya = 2.12 if cut > 0.12 else lerpf(2.12, 2.48, sin(PI * cut / 0.12))
	bx(pt, 16.3, 16.4, ya - 0.03, ya + 0.03, 1.05, 1.2, Color8(220, 170, 40))
	ln(pt, Vector3(16.35, 2.05, 1.0), Vector3(16.35, 1.5, 0.5), STEEL_L)   # sample chute
	var home = PH < 0.10 or PH >= 0.45
	if home:
		cz(pt, 16.35, 1.45, 0.0, 0.45, 0.2, Color8(230, 230, 230), 8)
	var pts = [Vector2(16.5, 1.75), Vector2(14.4, 1.75), Vector2(14.4, 0.55)]   # north of the separator's throw
	var p = pts[0]
	var k = 2
	var mode = "idle"
	if PH >= 0.10 and PH < 0.22:
		var q = along(pts, ss(0.10, 0.22, PH))
		p = q.p
		k = face_k(float(q.yaw))
		mode = "walk_%d" % (int(PH * 64.0) % 6)
	elif PH >= 0.22 and PH < 0.28:
		p = pts[2]
		k = 4
		mode = "act_0"
	elif PH >= 0.28 and PH < 0.40:
		var rb = pts.duplicate()
		rb.reverse()
		var q2 = along(rb, ss(0.28, 0.40, PH))
		p = q2.p
		k = face_k(float(q2.yaw))
		mode = "walk_%d" % (int(PH * 64.0) % 6)
	elif (PH >= 0.05 and PH < 0.10) or (PH >= 0.40 and PH < 0.45):
		mode = "act_0"
	crew(S, WORKER, p.x, p.y, k, mode)
	if not home:
		cz(pt, p.x - 0.1, p.y, 0.5, 0.9, 0.2, Color8(230, 230, 230), 8)   # carried on the west side, clear of the bins


static func valuables_run(S: Array) -> void:
	# the runner takes the valuables box from the picking line to the vault: picks .50-.53, walks .53-.70, hands it in
	# at the vault door .70-.76 (its lamp green while open), walks back .76-.93
	var pt = M.part(S, 1)
	var pts = [Vector2(18.9, 3.65), Vector2(14.4, 3.72), Vector2(14.4, 12.15)]
	var p = pts[0]
	var k = 4
	var mode = "idle"
	var carry = false
	if PH >= 0.50 and PH < 0.53:
		mode = "act_0"
		carry = PH >= 0.52
	elif PH >= 0.53 and PH < 0.70:
		var q = along(pts, ss(0.53, 0.70, PH))
		p = q.p
		k = face_k(float(q.yaw))
		mode = "walk_%d" % (int(PH * 64.0) % 6)
		carry = true
	elif PH >= 0.70 and PH < 0.76:
		p = pts[2]
		k = 2
		mode = "act_0"
		carry = PH < 0.73
	elif PH >= 0.76 and PH < 0.93:
		var rb = pts.duplicate()
		rb.reverse()
		var q2 = along(rb, ss(0.76, 0.93, PH))
		p = q2.p
		k = face_k(float(q2.yaw))
		mode = "walk_%d" % (int(PH * 64.0) % 6)
	crew(S, WORKER, p.x, p.y, k, mode)
	if carry:
		bx(pt, p.x + 0.06, p.x + 0.16, p.y - 0.05, p.y + 0.05, 0.8, 1.05, Color8(200, 160, 40))
	lamp(pt, CAGE[0] - 0.02, 11.6, 2.5, true, PH >= 0.70 and PH < 0.76)   # vault door: green while open for the hand-in


static func loader_pose() -> Dictionary:
	var dig = Vector2(18.875, 8.5)
	var turn = Vector2(18.875, 6.8)
	var dump = Vector2(18.875, 6.15)
	var u = PH if STATE != "shutdown" else 0.0   # shutdown: parked at the bunker face, bucket down
	if u < 0.15 or u >= 0.85:
		return {"p": dig, "yaw": PI * 0.5, "bucket": 0.0}
	if u < 0.30:
		return {"p": dig.lerp(turn, ss(0.15, 0.30, u)), "yaw": PI * 0.5, "bucket": 0.3}
	if u < 0.36:
		return {"p": turn, "yaw": lerp_angle(PI * 0.5, -PI * 0.5, ss(0.30, 0.36, u)), "bucket": 0.3}
	if u < 0.42:
		return {"p": turn.lerp(dump, ss(0.36, 0.42, u)), "yaw": -PI * 0.5, "bucket": ss(0.36, 0.42, u)}
	if u < 0.52:
		return {"p": dump, "yaw": -PI * 0.5, "bucket": 1.0}
	if u < 0.60:
		return {"p": dump.lerp(turn, ss(0.52, 0.60, u)), "yaw": -PI * 0.5, "bucket": 1.0 - ss(0.52, 0.60, u)}
	if u < 0.66:
		return {"p": turn, "yaw": lerp_angle(-PI * 0.5, PI * 0.5, ss(0.60, 0.66, u)), "bucket": 0.0}
	return {"p": turn.lerp(dig, ss(0.66, 0.85, u)), "yaw": PI * 0.5, "bucket": 0.0}


static func loader(S: Array) -> void:
	# skid-steer loader digs aggregate from bunker bay 2 and dumps it into the outbound skip in the aisle
	var pt = M.part(S, 1)
	bx(pt, 18.65, 19.1, 5.2, 5.6, 0.0, 1.1, Color8(110, 110, 100))   # outbound skip
	bx(pt, 18.7, 19.05, 5.25, 5.55, 1.1, 1.2, C_MID)
	var a = loader_pose()
	var p: Vector2 = a.p
	var T2 = M.sub(_T, w(Vector3(p.x, p.y, 0.0)), float(a.yaw))
	var pl = M.part(S, 1)
	L.bx(pl, T2, -1.3, 0.9, -0.8, 0.8, 0.2, 1.2, L.rp(Color8(230, 170, 40)))
	L.bx(pl, T2, -1.1, 0.3, -0.7, 0.7, 1.2, 2.1, L.rp(Color8(60, 66, 72)))
	var bz = 0.1 + 1.8 * float(a.bucket)
	L.bx(pl, T2, 1.1, 1.8, -0.8, 0.8, bz, bz + 0.6, L.rp(Color8(200, 160, 40)))
	if float(a.bucket) > 0.95 and PH >= 0.44 and PH < 0.52:
		for k in 4:
			var dz = fposmod(PH * 24.0 + k / 4.0, 1.0)
			bx(pt, 18.83, 18.92, 5.38, 5.46, 1.9 - 0.7 * dz, 2.0 - 0.7 * dz, C_MID)


static func floor_safety(S: Array) -> void:
	var pt = M.part(S, 1)
	# pedestrian barrier rails along the line frontage (open where the skip handler, the runner and the loader cross)
	for seg in [[9.3, 13.8], [15.0, 18.2]]:
		var x = seg[0]
		while x <= seg[1] + 0.01:
			rod(pt, Vector3(x, 4.95, 0.0), Vector3(x, 4.95, 1.1), 0.05, YEL)
			x += 0.9
		bx(pt, seg[0], seg[1], 4.93, 4.97, 1.05, 1.1, YEL)
		bx(pt, seg[0], seg[1], 4.93, 4.97, 0.5, 0.55, YEL)
	# crossing pole at the south lane: convex mirror and a traffic light (red while a vehicle crosses)
	rod(pt, Vector3(14.92, 4.9, 0.0), Vector3(14.92, 4.9, 3.0), 0.06, STEEL_D)
	cz(pt, 14.88, 4.9, 2.6, 2.9, 0.25, Color8(200, 210, 220), 10)
	var veh = (PH >= 0.06 and PH < 0.2) or (PH >= 0.46 and PH < 0.62)
	bx(pt, 14.95, 15.03, 4.86, 4.94, 2.0, 2.4, Color8(30, 30, 30))
	cz(pt, 15.04, 4.9, 2.25 if veh else 2.05, 2.33 if veh else 2.13, 0.06, Color8(230, 60, 40) if veh else Color8(80, 220, 120), 6)
	# fire extinguishers on stands
	for ex in [[8.75, 3.3], [16.0, 3.35], [10.4, 6.9], [17.3, 13.3]]:
		cz(pt, ex[0], ex[1], 0.0, 0.7, 0.15, Color8(210, 40, 30), 8)
		bx(pt, ex[0] - 0.05, ex[0] + 0.05, ex[1] + 0.05, ex[1] + 0.07, 0.0, 1.4, Color8(210, 40, 30))


static func dispatch_extras(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, 13.4, 13.9, 9.3, 9.8, 0.0, 1.2, Color8(150, 120, 80))   # empty pallet stack
	for k in 8:
		ln(pt, Vector3(13.4, 9.8, 0.15 * k), Vector3(13.9, 9.8, 0.15 * k), Color8(110, 86, 56), Vector3(0, 1, 0))
	# strapping machine at weigh + pack: table, arch, a strap running round the pallet now and then
	bx(pt, 13.2, 13.8, 11.3, 11.7, 0.0, 0.4, STEEL_D)
	for ax in [13.22, 13.73]:
		bx(pt, ax, ax + 0.05, 11.3, 11.7, 0.4, 1.7, Color8(60, 110, 170))
	bx(pt, 13.22, 13.78, 11.3, 11.7, 1.7, 1.78, Color8(60, 110, 170))
	bx(pt, 13.3, 13.7, 11.35, 11.65, 0.4, 0.55, Color8(150, 120, 80))
	bx(pt, 13.31, 13.69, 11.36, 11.64, 0.55, 1.4, Color8(200, 205, 215))
	if int(PH * 8.0) % 4 == 0:
		ln(pt, Vector3(13.25, 11.5, 1.45), Vector3(13.75, 11.5, 1.45), Color8(240, 200, 60))
	crew(S, WORKER, 13.4, 12.45, 4, "act_0" if int(PH * 32.0 + 5.0) % 6 < 3 else "idle")   # second packer


# ================================================================== EMERGENCY (belt fire in the picking cabin)
static func strobe(pt: Dictionary, x: float, y: float, z: float) -> void:
	cz(pt, x, y, z, z + 0.15, 0.1, Color8(200, 30, 20), 8)
	var on = 0.5 + 0.5 * cos(TAU * (PH * 8.0 + x * 0.13 + y * 0.07))
	glow(pt, Vector3(x, y, z + 0.1), 1.4, Color(1.0, 0.15, 0.1, 0.12 + 0.3 * on))


static func emergency_st(S: Array) -> void:
	if STATE != "emergency":
		return
	var pt = M.part(S, 1)
	for sp in [[3.0, 0.15, 5.6], [10.0, 0.15, 5.6], [17.0, 0.15, 5.6], [0.15, 6.0, 5.6], [0.15, 11.0, 5.6], [19.85, 6.5, 5.6], [12.4, 13.85, 3.0]]:
		strobe(pt, sp[0], sp[1], sp[2])
	# the hall's crew at the muster point (operators, pickers, store, dispatch, courier, runner): 13 in four rows
	var kits = [OPER, OPER, OPER, OPER, OPER, OPER, WORKER, WORKER, WORKER, WORKER, WORKER, WORKER, WORKER]
	var i = 0
	for ry in [5.35, 5.85, 6.35, 6.85]:
		for rx in [10.5, 11.05, 11.6, 12.15]:
			if i < kits.size():
				fig(S, kits[i], rx, ry, 6, "idle" if (i + int(PH * 16.0)) % 7 != 0 else "act_0")
			i += 1
	var wy = 5.25 + 1.6 * (0.5 - 0.5 * cos(TAU * PH))   # the supervisor walks the rows and counts
	fig(S, WARDEN_ST, 12.7, wy, 4 if sin(TAU * PH) > 0.0 else 0, "walk_%d" % (int(PH * 64.0) % 6))
	# fire team at the picking cabin with the extinguisher trolley; deluge on the belt; smoke under the glass roof
	fig(S, WARDEN_ST, 16.95, 3.45, 0, "act_0")
	fig(S, MECH_ST, 17.55, 3.45, 0, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	bx(pt, 16.3, 16.55, 3.35, 3.55, 0.0, 1.0, RED)
	for k in 12:
		var u = fposmod(PH * 4.0 + k / 12.0, 1.0)
		var gx = 16.75 + 1.7 * fposmod(k * 0.381, 1.0)
		glow(pt, Vector3(gx, 2.3 + 0.25 * sin(k * 1.7), 2.8 - 1.6 * u), 0.6, Color(0.8, 0.9, 1.0, 0.35 * (1.0 - u)))
	for k in 6:
		var u2 = fposmod(PH * 2.0 + k / 6.0, 1.0)
		glow(pt, Vector3(17.9 + 0.3 * sin(TAU * (u2 + k * 0.2)), 2.3, 1.2 + 1.7 * u2), 0.9 + 0.6 * u2, Color(0.25, 0.24, 0.23, 0.35 * (1.0 - u2)))
	for ex in [[16.6, 1.7], [18.6, 1.7], [16.6, 2.9], [18.6, 2.9]]:   # deluge heads under the roof
		cz(pt, ex[0] + (0.08 if ex[0] < 17.0 else -0.08), ex[1] + (0.08 if ex[1] < 2.0 else -0.08), 2.85, 2.95, 0.06, Color8(200, 40, 30), 6)
	mark(21, 11.6, 6.0, 2.6, "BELT FIRE - LINE STOPPED BY PULL-CORD - MUSTER POINT, HEAD COUNT")
	mark(22, 17.6, 2.3, 4.2, "DELUGE ON THE PICKING BELT - FIRE TEAM AT THE CABIN")
	mark(23, 15.9, 12.1, 3.4, "THE GUARD HOLDS THE VAULT")


# ================================================================== SHUTDOWN (end of shift)
static func shutdown_st(S: Array) -> void:
	if STATE != "shutdown":
		return
	var pt = M.part(S, 1)
	for sp in [[3.0, 0.15, 5.6], [17.0, 0.15, 5.6], [0.15, 11.0, 5.6]]:
		cz(pt, sp[0], sp[1], sp[2], sp[2] + 0.15, 0.1, Color8(220, 150, 30), 8)
		glow(pt, Vector3(sp[0], sp[1], sp[2] + 0.1), 1.2, Color(1.0, 0.65, 0.15, 0.1 + 0.15 * (0.5 + 0.5 * cos(TAU * PH * 2.0))))
	# lockout tags: apron feeder, jaw and cone crushers, baler, both stacker cranes (each just proud of its face)
	for t in [[8.105, 8.14, 2.6, 2.75, 1.0, 1.3], [10.4, 10.55, 2.805, 2.84, 1.0, 1.3], [11.9, 12.0, 2.86, 2.89, 0.8, 1.1],
			[15.2, 15.35, 8.905, 8.94, 0.8, 1.1], [AISLES[0] - 0.05, AISLES[0] + 0.05, 7.81, 7.845, 0.2, 0.45],
			[AISLES[1] - 0.05, AISLES[1] + 0.05, 7.81, 7.845, 0.2, 0.45]]:
		bx(pt, t[0], t[1], t[2], t[3], t[4], t[5], RED)
	# the fitter hangs the last lock on the jaw crusher's isolator
	fig(S, MECH_ST, 10.5, 1.5, 4, "act_0")
	# ride-on floor scrubber works the drive aisle west -> east and back (south of the parked machines)
	var sx = 1.8 + 17.4 * (0.5 - 0.5 * cos(TAU * PH))
	var east = sin(TAU * PH) > 0.0
	bx(pt, sx - 0.25, sx + 0.25, 6.35, 6.65, 0.15, 1.0, Color8(60, 120, 200))
	bx(pt, sx - 0.3, sx + 0.3, 6.3, 6.7, 0.0, 0.15, Color8(40, 40, 40))
	var tail = sx - (0.3 if east else -0.3)
	pg(pt, [Vector3(tail - 0.9 * (1 if east else -1), 6.35, 0.012), Vector3(tail, 6.35, 0.012), Vector3(tail, 6.65, 0.012),
		Vector3(tail - 0.9 * (1 if east else -1), 6.65, 0.012)], Color(0.6, 0.7, 0.8, 0.35))
	# the supervisor's checklist round along the line frontage and back
	var cx = 6.2 + 12.4 * (0.5 - 0.5 * cos(TAU * PH))
	fig(S, SUPER_ST, cx, 3.8, 2 if sin(TAU * PH) > 0.0 else 6, "walk_%d" % (int(PH * 64.0) % 6))
	mark(21, 11.0, 2.3, 4.2, "LINE RUN EMPTY - CRUSHERS, FEEDER, BALER AND CRANES LOCKED OUT")
	mark(22, 11.8, 6.0, 2.6, "SKIP HANDLER AND FORKLIFT PARKED - FLOOR SCRUBBER - CHECKLIST ROUND")
