extends "res://tools/art/g13_floor_kit.gd"
## G13 UNDERSTRIKE - LAB FLOOR (bunker floor 14, directly above the maglev terminal). Layout v1.1 (owner approved v1
## 2026-12-11): docs/g13/lab/layout_lab_v1_1.json, tools/art/g13_lab_wireframe.py. 4 m tiles, the standard 20 x 14
## hall; the containment suite (behind the north wall) and the exposure test cell (behind the west wall) are drawn in
## g13_floor_lab_rooms.gd; this view shows them through their doors.
## What it does (game: the PACKAGE LAB card - counter-nanite packages, lab tiers, airlock bays, the lab path):
## research and make counter-nanite packages next to the magazine (deep stores above) and the trains (maglev below).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=lab --frames=0-31 --out=<abs dir>
##
## LOOP (PH 0..1, 32 frames; every actor hands over to the next so 1.0 = 0.0)
##   fill-and-seal line   packages run east all loop (fixed spacing); filler head dips at each, sealer presses, QC
##                        camera flashes; the case packer drops one full case through the outlet hatch a loop (.90)
##   shift change         IN: off the main lift .00 -> badge gate -> gowning room .12 (coverall on .12-.24) -> air
##                        shower .26-.34 (jets) -> hall -> clean-room airlock .44-.54 -> reactor station .70 (takes
##                        over) | OUT: station .70 -> clean-room airlock .76-.78 -> hall -> gowning exit door .84
##                        (coverall off .84-.90) -> lobby -> main lift 1.0
##   dispatch AMR         outlet hatch .02-.08 (case on) -> dispatch rack slot S .16-.22 (put) | rack slot S .52-.56
##                        (take, the case from the half before) -> main lift south landing .72 (case handed in) ->
##                        back to the hatch 1.0
##   autoclave            cycle lamp red .00-.48, green .48-.56; hall door opens .52-.56; technician pulls the rack
##                        onto the waste cart .56-.62, wheels it to the decon waste bin .62-.72, tips it .72-.78, back
##                        .78-.90; door shuts .90-.94
##   cold store robot     runs its rail along the freezer row, opens freezer 3 (vapour) .30-.40 and 6 .70-.80
##   compute room         rack LEDs blink by frame; in-row coolers

const CLEAN := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(222, 226, 228),
	"plate": Color8(236, 238, 240), "helm": Color8(236, 238, 240), "visor": Color8(120, 170, 200), "boot": Color8(200, 204, 206),
	"head": "open", "bulk": 2.0, "web": Color8(200, 204, 206)}
const SCI := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(226, 228, 222),
	"plate": Color8(70, 84, 104), "helm": Color8(90, 70, 50), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(70, 84, 104)}
const SUIT := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(70, 120, 200),
	"plate": Color8(90, 140, 220), "helm": Color8(90, 140, 220), "visor": Color8(180, 210, 230), "boot": Color8(220, 200, 60),
	"head": "open", "bulk": 2.4, "web": Color8(220, 200, 60)}
const WARDEN := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(220, 70, 50),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 200, 40), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}   # fire warden: red coverall, yellow hi-vis
const WALLC := Color8(206, 210, 206)
const WALLT := Color8(150, 170, 186)
const CLEANF := Color8(196, 204, 206)
const NANO := Color8(150, 90, 220)
const PKG := Color8(70, 120, 200)
const CASE := Color8(60, 66, 72)
const LMP_OK := Color8(110, 220, 120)
const LMP_ST := Color8(230, 60, 40)
const LMP_OFF := Color8(50, 56, 54)
# rooms (tiles)
const CR := [10.0, 19.0, 2.0, 7.5]          # package clean room
const CRG := [8.5, 10.0, 5.75, 7.5]         # clean-room gowning airlock
const LOBBY := [5.0, 7.0, 1.0, 5.0]
const GOWN := [7.0, 8.5, 1.0, 3.5]
const ASH := [7.0, 8.5, 3.5, 5.0]           # air shower
const PASSB := [9.5, 10.0, 2.5, 3.5]
const DISP := [15.0, 19.0, 8.5, 10.5]
const COLDS := [5.0, 9.0, 9.0, 13.0]
const COMP := [10.0, 14.0, 9.0, 13.0]
const OFFICE := [15.0, 19.0, 11.5, 13.0]
const LINE_Y := 6.6                         # fill-and-seal conveyor (y)
const HATCH := Vector2(18.4, 7.5)           # case outlet hatch in the clean room's south wall
const SLOT := Vector2(16.0, 9.1)            # dispatch rack slot S
const LIFT_LAND := Vector2(3.0, 5.4)        # main lift south landing
const STATION := Vector2(12.5, 4.6)         # reactor operator station
const AUTOC := [13.0, 14.5]                 # autoclave hall door (x)
const BIN := Vector2(16.4, 0.9)             # decon waste bin
const AMR_DOCK := Vector2(15.6, 10.05)       # AMR charger (parked there in emergency and shutdown)
const AMR_LAND := Vector2(4.0, 5.9)         # where the AMR hands a case into the main lift (east of the reagent bay)
const BAY := [1.0, 3.0, 6.2, 8.2]           # reagent and utility bay (layout v1.1: x 4-12, y 24.8-32.8 m)
const BAY_FACE := Vector2(3.35, 7.0)        # the stores tech's post at the bay
const PB_FACE := Vector2(9.1, 3.0)          # hall side of the material pass box
const PIPE_Y := 5.5                         # overhead pipe rack from the bay to the clean room
const C_REAG := Color8(210, 130, 60)
const C_WATER := Color8(70, 130, 210)
const C_N2 := Color8(110, 180, 110)


## Floor state (2026-12-11): "run" normal operation, "emergency" containment alarm (evacuate the hall to the muster
## point, suit-lab staff out through the chemical shower, lines stopped, doors locked, strobes), "shutdown" planned
## end of operations (lines locked out, hot lab fumigated, a shutdown crew doing its round). The variant views
## (g13_floor_lab_emergency.gd, g13_floor_lab_shutdown.gd, ..._rooms_...) set it in their spec().
static var STATE := "run"
const MUSTER := [5.2, 7.9, 5.6, 8.0]       # emergency muster point (hall, between the lift landing and the cold store)


static func running() -> bool:
	return STATE == "run"


static func spec() -> Dictionary:
	STATE = "run"
	var paint: Array = []
	paint += rect_segs(LOBBY[0] + 0.1, LOBBY[2] + 0.1, LOBBY[1] - 0.1, LOBBY[3] - 0.1, PAINT_DIM, 0.3)
	paint += rect_segs(DISP[0], DISP[2], DISP[1], DISP[3], PAINT)
	paint += hatch_segs(BIN.x - 0.6, 0.25, BIN.x + 0.6, 1.55, Color(0.86, 0.3, 0.24, 0.6), 0.3)
	# AMR route (dashed blue) and the walkway lines
	var blue = Color(0.35, 0.6, 0.95, 0.7)
	paint += _pl([Vector2(18.4, 8.1), Vector2(4.0, 8.1), AMR_LAND], blue)
	paint += hatch_segs(BAY[0], BAY[2], BAY[1], BAY[3], Color(0.9, 0.7, 0.2, 0.5), 0.35)   # bund
	paint += hatch_segs(0.05, 5.35, 0.75, 6.05, Color(0.3, 0.8, 0.4, 0.6), 0.2)           # keep the safety shower clear
	paint += _pl([Vector2(8.9, 0.5), Vector2(8.9, 5.3)], Color(0.42, 0.72, 0.5, 0.7))
	return {
		"name": "LAB FLOOR - COUNTER-NANITE RESEARCH AND PACKAGE PRODUCTION", "file": "floor_lab", "frames": 32, "key": 11,
		"paint": paint, "hall": _hall_build, "bunker_fixtures": true,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - BUNKER FLOOR 14 (ABOVE THE MAGLEV TERMINAL) - LAYOUT V1.1 - CONTAINMENT SUITE AND TEST CELL THROUGH THEIR DOORS",
		"tubes": [
			{"kind": "room", "axis": "n", "rect": [8.0, 10.0, -3.0, -1.0], "gate": [8, 10], "hd": 4.0, "build": _change_peek},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 7.0, 10.0], "gate": [7, 10], "hd": 4.0, "build": _cell_peek},
		],
		"closeups": [
			{"at": [14.5, 5.5, 1.2], "size": [430, 260], "frame": 11, "title": "PACKAGE CLEAN ROOM - REACTORS - FILL-AND-SEAL LINE - QC CAMERA"},
			{"at": [7.4, 3.2, 1.2], "size": [430, 260], "frame": 9, "title": "PERSONNEL ENTRY - BADGE GATE - GOWNING - AIR SHOWER JETS"},
			{"at": [16.0, 9.0, 0.8], "size": [430, 260], "frame": 6, "title": "DISPATCH - THE AMR PUTS A CASE OF PACKAGES IN THE RACK"},
			{"at": [14.6, 0.8, 1.2], "size": [430, 260], "frame": 21, "title": "DOUBLE-DOOR AUTOCLAVE - STERILISED RACK OUT TO THE DECON WASTE BIN"},
			{"at": [7.0, 11.0, 1.0], "size": [430, 260], "frame": 11, "title": "SAMPLE COLD STORE - -80 C FREEZERS - LN2 DEWARS - INVENTORY ROBOT"},
			{"at": [12.0, 11.0, 1.2], "size": [430, 260], "frame": 4, "title": "COMPUTE ROOM - MODELLING RACKS - IN-ROW COOLING - UPS"},
			{"at": [2.6, 6.6, 1.6], "size": [430, 260], "frame": 15, "title": "REAGENT + UTILITY BAY - DOSING PUMPS FEED THE REACTORS OVERHEAD"},
			{"at": [9.6, 3.6, 1.2], "size": [430, 260], "frame": 6, "title": "MATERIAL PASS BOX - STOCK IN, INTERLOCKED DOORS, CLEAN SIDE TAKES IT"},
		],
		"strip_at": [10.0, 7.0, 1.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 1, "text": "A SCIENTIST COMES OFF THE MAIN LIFT - BADGE GATE", "at": [6.0, 3.0, 1.0]},
			{"frame": 6, "text": "GOWNING - COVERALL ON - THEN THE AIR SHOWER BLOWS HIM DOWN", "at": [7.75, 3.0, 1.2]},
			{"frame": 15, "text": "INTO THE CLEAN ROOM THROUGH ITS OWN AIRLOCK", "at": [9.25, 6.6, 1.2]},
			{"frame": 22, "text": "HE TAKES OVER THE REACTOR STATION - THE LAST SHIFT WALKS OUT", "at": [12.5, 4.6, 1.2]},
			{"frame": 11, "text": "THE FILL-AND-SEAL LINE FILLS, SEALS AND CHECKS EACH PACKAGE", "at": [15.0, LINE_Y, 1.0]},
			{"frame": 4, "text": "A FULL CASE DROPS THROUGH THE HATCH - THE AMR RACKS IT FOR DISPATCH", "at": [17.0, 8.6, 0.8]},
			{"frame": 21, "text": "THE AMR TAKES THE OLDEST CASE TO THE MAIN LIFT - SURFACE OR MAGLEV", "at": [4.0, 6.0, 0.8]},
			{"frame": 19, "text": "THE AUTOCLAVE OPENS - THE STERILISED RACK GOES TO THE DECON WASTE BIN", "at": [14.5, 0.8, 1.0]},
			{"frame": 3, "text": "THE STORES TECH TAKES A TOTE OF RAW STOCK TO THE PASS BOX", "at": [6.0, 5.5, 1.0]},
			{"frame": 9, "text": "INTERLOCK: HALL DOOR SHUT - THE CLEAN SIDE TAKES THE TOTE IN", "at": [9.8, 3.0, 1.2]},
			{"frame": 15, "text": "DOSING PUMPS SEND REAGENT, WATER AND NITROGEN OVERHEAD TO THE REACTORS", "at": [6.0, 5.5, 5.0]},
		],
	}


static func _pl(pts: Array, col: Color) -> Array:
	var out: Array = []
	for i in pts.size() - 1:
		out.append([pts[i], pts[i + 1], col])
	return out


# ================================================================== helpers
static func _segs(a: float, b: float, gaps: Array) -> Array:
	var out: Array = []
	var c = a
	for g in gaps:
		if float(g[0]) > c:
			out.append(Vector2(c, float(g[0])))
		c = maxf(c, float(g[1]))
	if c < b:
		out.append(Vector2(c, b))
	return out


## Partition along x at y: solid to 1.1 m, glass above to gh (clean-room style), gaps [[a, b]] for doors.
static func wallx(pt: Dictionary, y: float, x0: float, x1: float, gaps := [], gh := 0.0, col := WALLC) -> void:
	for s in _segs(x0, x1, gaps):
		bx(pt, s.x, s.y, y - 0.03, y + 0.03, 0.0, 1.1, col)
		bx(pt, s.x, s.y, y - 0.035, y + 0.035, 1.1, 1.18, WALLT)
		if gh > 1.2:
			pg(pt, [Vector3(s.x, y + 0.03, 1.18), Vector3(s.y, y + 0.03, 1.18), Vector3(s.y, y + 0.03, gh), Vector3(s.x, y + 0.03, gh)],
				Color(0.62, 0.82, 0.9, 0.18), Vector3(0, 1, 0))
			ln(pt, Vector3(s.x, y + 0.03, gh), Vector3(s.y, y + 0.03, gh), STEEL_L)
			var k = s.x
			while k <= s.y + 0.01:
				bx(pt, k - 0.02, k + 0.02, y - 0.02, y + 0.02, 1.18, gh, STEEL_L)
				k += 1.0


static func wally(pt: Dictionary, x: float, y0: float, y1: float, gaps := [], gh := 0.0, col := WALLC) -> void:
	for s in _segs(y0, y1, gaps):
		bx(pt, x - 0.03, x + 0.03, s.x, s.y, 0.0, 1.1, col)
		bx(pt, x - 0.035, x + 0.035, s.x, s.y, 1.1, 1.18, WALLT)
		if gh > 1.2:
			pg(pt, [Vector3(x + 0.03, s.x, 1.18), Vector3(x + 0.03, s.y, 1.18), Vector3(x + 0.03, s.y, gh), Vector3(x + 0.03, s.x, gh)],
				Color(0.62, 0.82, 0.9, 0.18), Vector3(1, 0, 0))
			ln(pt, Vector3(x + 0.03, s.x, gh), Vector3(x + 0.03, s.y, gh), STEEL_L)
			var k = s.x
			while k <= s.y + 0.01:
				bx(pt, x - 0.02, x + 0.02, k - 0.02, k + 0.02, 1.18, gh, STEEL_L)
				k += 1.0


static func lamp(pt: Dictionary, x: float, y: float, z: float, on: bool, ok := true) -> void:
	cz(pt, x, y, z, z + 0.12, 0.08, (LMP_OK if ok else LMP_ST) if on else LMP_OFF, 6)


## A case of packages (crate 1.2 x 0.8 x 0.6 m) at tile (x, y), z metres.
static func pcase(pt: Dictionary, x: float, y: float, z: float) -> void:
	bx(pt, x - 0.15, x + 0.15, y - 0.1, y + 0.1, z, z + 0.6, CASE)
	bx(pt, x - 0.15, x + 0.15, y - 0.1, y + 0.1, z + 0.6, z + 0.64, PKG)
	ln(pt, Vector3(x - 0.15, y + 0.101, z + 0.3), Vector3(x + 0.15, y + 0.101, z + 0.3), YEL, Vector3(0, 1, 0))


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	entry(S)
	clean_room(S)
	dispatch(S)
	autoclave(S)
	cold_store(S)
	compute(S)
	office(S)
	utilities(S)
	pass_box_run(S)
	safety(S)
	shift_change(S)
	staff(S)
	emergency_hall(S)
	shutdown_hall(S)
	wall_services(S, [[8, 10]], [[7, 10]], false)
	_lab_labels()


static func _lab_labels() -> void:
	mark(1, 6.0, 2.0, 2.6, "ENTRY LOBBY - BADGE GATES - LOCKERS - PRESSURE MONITOR")
	mark(2, 7.75, 4.2, 3.2, "GOWNING + AIR SHOWER")
	mark(3, 14.5, 3.0, 3.6, "PACKAGE CLEAN ROOM (ISO 7) - REACTORS - FILL-AND-SEAL LINE - QC")
	mark(4, 17.0, 9.5, 2.2, "DISPATCH RACK")
	mark(5, 7.0, 11.0, 2.4, "SAMPLE COLD STORE")
	mark(6, 12.0, 11.0, 2.8, "COMPUTE ROOM")
	mark(7, 17.0, 12.2, 2.0, "RESEARCH OFFICE")
	mark(8, 13.75, 0.3, 3.0, "DOUBLE-DOOR AUTOCLAVE (FROM THE HOT LAB)")
	mark(9, 9.0, -0.4, 4.4, "OUTER CHANGE - TO THE SUIT LAB")
	mark(10, -0.6, 8.5, 4.4, "EXPOSURE TEST CELL")
	mark(11, 2.0, 7.2, 3.2, "REAGENT + UTILITY BAY - DOSING PUMPS - PROCESS WATER - NITROGEN - CHILLER")
	mark(12, 0.4, 5.7, 3.0, "SAFETY SHOWER + EYEWASH - SPILL KIT")
	mark(13, 9.75, 3.0, 2.2, "MATERIAL PASS BOX (INTERLOCKED)")


# ------------------------------------------------------------------ entry: lobby, gowning, air shower
static func air_on() -> bool:
	return PH >= 0.26 and PH < 0.34


static func entry(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, LOBBY[0], ASH[1], LOBBY[2], LOBBY[3], 0.0, 0.02, Color8(150, 156, 160))
	# lobby: badge gates (two turnstiles), lockers along the north wall, BAS pressure monitor
	for gy in [2.4, 3.2]:
		bx(pt, 6.1, 6.3, gy - 0.05, gy + 0.05, 0.0, 1.0, STEEL_L)
		bx(pt, 6.05, 6.35, gy - 0.08, gy + 0.08, 1.0, 1.05, STEEL_D)
		lamp(pt, 6.2, gy, 1.06, true, not (PH >= 0.06 and PH < 0.1 and gy < 3.0))
	for lk in 6:
		bx(pt, 5.1 + lk * 0.3, 5.38 + lk * 0.3, 1.05, 1.3, 0.0, 2.0, Color8(80, 96, 110))
		ln(pt, Vector3(5.24 + lk * 0.3, 1.301, 1.7), Vector3(5.24 + lk * 0.3, 1.301, 1.9), STEEL_L, Vector3(0, 1, 0))
	cabinet(pt, 5.1, 5.35, 4.3, 4.9, 1.8, Color8(80, 88, 96))
	wally(pt, LOBBY[1], LOBBY[2], LOBBY[3], [[1.6, 2.2]])
	wallx(pt, LOBBY[3], LOBBY[0], ASH[1], [[5.0, 5.0]])
	# gowning room: bench, shoe cleaner, sticky mat, coverall racks; door to the lobby (x 7, y 1.6-2.2) and the exit door
	# from the hall (y 1.0, x 7.9-8.4); air shower: two glass doors, jet columns, interlock lamps
	wallx(pt, GOWN[2], GOWN[0], GOWN[1], [[7.9, 8.4]], 2.4)
	wally(pt, GOWN[1], GOWN[2], ASH[3], [[3.7, 4.3]], 2.4)
	bx(pt, 7.15, 7.95, 2.1, 2.3, 0.0, 0.45, Color8(110, 140, 170))
	bx(pt, 7.15, 7.95, 2.1, 2.3, 0.45, 0.5, STEEL_L)
	bx(pt, 8.0, 8.4, 2.7, 2.9, 0.0, 0.25, Color8(60, 64, 66))   # shoe cleaner
	pg(pt, [Vector3(7.1, 3.0, 0.03), Vector3(8.4, 3.0, 0.03), Vector3(8.4, 3.45, 0.03), Vector3(7.1, 3.45, 0.03)], Color8(170, 200, 230))
	for ck in 4:
		bx(pt, 7.15 + ck * 0.3, 7.35 + ck * 0.3, 1.08, 1.2, 0.0, 1.8, CLEAN.suit)
	# air shower enclosure (stainless, two glass doors), jet nozzle columns, interlock lamps both sides
	bx(pt, ASH[0], ASH[0] + 0.08, ASH[2], ASH[3], 0.0, 2.6, STEEL_L)
	bx(pt, ASH[1] - 0.08, ASH[1], ASH[2], ASH[3], 0.0, 2.6, STEEL_L)
	bx(pt, ASH[0], ASH[1], ASH[2], ASH[3], 2.6, 2.75, STEEL_L)
	bx(pt, ASH[0] + 0.2, ASH[1] - 0.2, ASH[2] + 0.2, ASH[3] - 0.2, 2.75, 3.0, Color8(150, 156, 160))   # filter / blower module
	for jy in [3.8, 4.2, 4.6]:
		for jz in [0.6, 1.2, 1.8]:
			var jcol = Color8(200, 230, 255) if air_on() and int(PH * 64.0 + jz * 3.0) % 2 == 0 else STEEL_D
			ln(pt, Vector3(ASH[0] + 0.09, jy, jz), Vector3(ASH[0] + 0.25 if air_on() else ASH[0] + 0.12, jy, jz - 0.1), jcol)
			ln(pt, Vector3(ASH[1] - 0.09, jy, jz), Vector3(ASH[1] - 0.25 if air_on() else ASH[1] - 0.12, jy, jz - 0.1), jcol)
	lamp(pt, 7.5, ASH[2] - 0.05, 2.3, true, not air_on())
	lamp(pt, ASH[1] + 0.05, 4.0, 2.3, true, not air_on())


# ------------------------------------------------------------------ package clean room
static func clean_room(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, CR[0], CR[1], CR[2], CR[3], 0.0, 0.02, CLEANF)
	bx(pt, CRG[0], CRG[1], CRG[2], CRG[3], 0.0, 0.02, CLEANF)
	# glass walls to 3.2 m, the fan filter unit grid at 3.4 m (frames only, so the room stays visible)
	wallx(pt, CR[2], CR[0], CR[1], [], 3.2)
	wallx(pt, CR[3], CR[0], CR[1], [[HATCH.x - 0.3, HATCH.x + 0.3]], 3.2)
	wally(pt, CR[0], CR[2], CR[3], [[2.7, 3.3], [6.3, 6.9]], 3.2)
	wally(pt, CR[1], CR[2], CR[3], [], 3.2)
	wallx(pt, CRG[2], CRG[0], CRG[1], [], 3.2)
	wallx(pt, CRG[3], CRG[0], CRG[1], [], 3.2)
	wally(pt, CRG[0], CRG[2], CRG[3], [[6.3, 6.9]], 3.2)
	var gx = CR[0]
	while gx <= CR[1] + 0.01:
		ln(pt, Vector3(gx, CR[2], 3.4), Vector3(gx, CR[3], 3.4), STEEL_L)
		gx += 1.0
	var gy = CR[2]
	while gy <= CR[3] + 0.01:
		ln(pt, Vector3(CR[0], gy, 3.4), Vector3(CR[1], gy, 3.4), STEEL_L)
		gy += 1.0
	for fx in [11.5, 13.5, 15.5, 17.5]:   # FFU housings over the line and reactors
		bx(pt, fx - 0.3, fx + 0.3, 3.3, 3.9, 3.2, 3.55, Color8(220, 224, 226))
		bx(pt, fx - 0.3, fx + 0.3, 5.7, 6.3, 3.2, 3.55, Color8(220, 224, 226))
	# material pass box (interlocked doors both sides)
	bx(pt, PASSB[0], PASSB[1] + 0.05, PASSB[2], PASSB[3], 0.8, 1.6, STEEL_L)
	lamp(pt, PASSB[0] - 0.02, 3.0, 1.65, true)
	# two reactor skids: jacketed vessels with agitator motors, load cells, piping to the filler
	for rx in [11.6, 13.6]:
		bx(pt, rx - 0.55, rx + 0.55, 3.0, 4.0, 0.0, 0.3, STEEL_D)
		cz(pt, rx, 3.5, 0.3, 2.3, 0.42, Color8(206, 210, 212), 14)
		cz(pt, rx, 3.5, 2.3, 2.5, 0.38, Color8(186, 190, 192), 14)
		cz(pt, rx, 3.5, 2.5, 2.95, 0.12, Color8(60, 120, 200), 8)
		rod(pt, Vector3(rx, 3.5, 2.6), Vector3(rx + 0.5, 3.5, 2.6), 0.06, STEEL_L)
		rod(pt, Vector3(rx + 0.5, 3.5, 2.6), Vector3(rx + 0.5, LINE_Y - 0.4, 2.6), 0.06, STEEL_L)
		bx(pt, rx - 0.5, rx - 0.3, 4.05, 4.15, 0.9, 1.5, Color8(40, 44, 48))   # HMI
		pg(pt, [Vector3(rx - 0.49, 4.151, 1.0), Vector3(rx - 0.31, 4.151, 1.0), Vector3(rx - 0.31, 4.151, 1.4), Vector3(rx - 0.49, 4.151, 1.4)], SCREEN, Vector3(0, 1, 0))
		ln(pt, Vector3(rx - 0.4, 3.08, 1.2 + 0.4 * sin(TAU * PH * 4.0 + rx)), Vector3(rx + 0.4, 3.08, 1.2 + 0.4 * sin(TAU * PH * 4.0 + rx)), NANO, Vector3(0, -1, 0))
	rod(pt, Vector3(12.1, LINE_Y - 0.4, 2.6), Vector3(14.1, LINE_Y - 0.4, 2.6), 0.06, STEEL_L)
	rod(pt, Vector3(13.0, LINE_Y - 0.4, 2.6), Vector3(13.0, LINE_Y, 2.2), 0.05, STEEL_L)
	# fill-and-seal line: conveyor x 10.6-18.6, packages east; filler (x 13), sealer (15), QC camera (17), case packer (18.2)
	conveyor(pt, 10.6, 18.6, LINE_Y, 0.25, 0.85)
	var spd = 8.0 if running() else 0.0   # the line stands still in emergency and shutdown
	var n = 16
	for i in n:
		var px = 10.7 + fposmod(float(i) * 0.5 + PH * spd, 7.4)
		if px > 17.88:   # into the case packer
			continue
		var filled = px > 13.0
		var sealed = px > 15.0
		bx(pt, px - 0.05, px + 0.05, LINE_Y - 0.05, LINE_Y + 0.05, 0.85, 1.05, PKG if filled else Color8(180, 190, 200))
		if sealed:
			bx(pt, px - 0.055, px + 0.055, LINE_Y - 0.055, LINE_Y + 0.055, 1.05, 1.08, Color8(220, 200, 60))
	var dip = 0.15 * (0.5 + 0.5 * cos(TAU * PH * spd * 2.0))
	bx(pt, 12.85, 13.15, LINE_Y - 0.25, LINE_Y + 0.25, 1.4 - dip, 2.0, STEEL_L)
	bx(pt, 12.7, 13.3, LINE_Y - 0.35, LINE_Y + 0.35, 2.0, 2.2, STEEL_D)
	bx(pt, 14.85, 15.15, LINE_Y - 0.25, LINE_Y + 0.25, 1.35 - dip * 0.6, 1.9, Color8(220, 200, 60))
	bx(pt, 14.7, 15.3, LINE_Y - 0.35, LINE_Y + 0.35, 1.9, 2.1, STEEL_D)
	bx(pt, 16.9, 17.1, LINE_Y + 0.25, LINE_Y + 0.35, 0.0, 1.7, STEEL_D)
	bx(pt, 16.85, 17.15, LINE_Y - 0.05, LINE_Y + 0.3, 1.6, 1.75, Color8(40, 44, 48))
	if running() and int(PH * 64.0) % 4 == 0:
		glow(pt, Vector3(17.0, LINE_Y, 1.2), 0.5, Color(0.8, 0.9, 1.0, 0.35))
	# case packer at the line end, the full case drops through the hatch (.0 and .5)
	bx(pt, 18.0, 18.8, LINE_Y - 0.4, LINE_Y + 0.4, 0.0, 1.5, STEEL_L)
	bx(pt, HATCH.x - 0.3, HATCH.x + 0.3, HATCH.y - 0.05, HATCH.y + 0.25, 0.0, 0.3, STEEL_D)   # outlet hatch chute
	# QC reject bin, gowned operators: reactor station (shift change hands it over), QC
	bx(pt, 17.2, 17.6, LINE_Y + 0.45, LINE_Y + 0.75, 0.0, 0.7, RED)
	if running():
		fig(S, CLEAN, 16.6, 5.9, 3, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
		fig(S, CLEAN, 14.0, 5.6, 2, "idle")
		# QC tech walking the line between the sealer and the camera (checks samples off the line)
		var qx = 15.2 + 1.5 * (0.5 - 0.5 * cos(TAU * PH))
		fig(S, CLEAN, qx, 7.2, 2 if sin(TAU * PH) > 0.0 else 6, "walk_%d" % (int(PH * 64.0) % 6))
	elif STATE == "shutdown":
		# lockout / tagout: a gowned operator hangs padlocks and tags on both reactor HMIs (.0-.5 reactor 1, .5-1 reactor 2)
		var rx = 11.6 if PH < 0.5 else 13.6
		var u = fposmod(PH * 2.0, 1.0)
		var p = Vector2(rx - 0.4, 4.45)
		if u < 0.2 and PH >= 0.5:
			p = Vector2(11.2, 4.45).lerp(Vector2(13.2, 4.45), ss(0.0, 0.2, u))
		elif u < 0.2:
			p = Vector2(13.2, 4.45).lerp(Vector2(11.2, 4.45), ss(0.0, 0.2, u))
		fig(S, CLEAN, p.x, p.y, 2 if u >= 0.2 else (6 if PH < 0.5 else 2), "act_0" if u >= 0.3 and u < 0.7 else ("walk_%d" % (int(PH * 64.0) % 6) if u < 0.2 else "idle"))
		for lx in [11.6, 13.6]:   # both HMIs carry padlock + danger tag; the operator re-checks each in turn
			bx(pt, lx - 0.42, lx - 0.38, 4.16, 4.2, 1.05, 1.2, RED)


# ------------------------------------------------------------------ dispatch rack and AMR
static func amr_pose() -> Dictionary:
	var pts_out = [Vector2(18.4, 8.2), Vector2(18.4, 8.1), Vector2(16.0, 8.1)]
	var pts_lift = [Vector2(16.0, 8.1), Vector2(4.0, 8.1), AMR_LAND]
	var u = PH
	if u < 0.02:
		return {"p": Vector2(18.4, 8.2), "yaw": -PI * 0.5, "load": false}
	if u < 0.08:   # pick pose: nose up to the case at the chute
		return {"p": Vector2(18.4, 8.2), "yaw": -PI * 0.5, "load": u >= 0.05}
	if u < 0.16:
		var q = along(pts_out, ss(0.08, 0.16, u))
		return {"p": q.p, "yaw": q.yaw, "load": true}
	if u < 0.22:
		return {"p": Vector2(16.0, 8.1), "yaw": -PI * 0.5, "load": u < 0.19}
	if u < 0.52:
		return {"p": Vector2(16.0, 8.1), "yaw": -PI * 0.5, "load": false}
	if u < 0.56:
		return {"p": Vector2(16.0, 8.1), "yaw": -PI * 0.5, "load": u >= 0.54}
	if u < 0.72:
		var q2 = along(pts_lift, ss(0.56, 0.72, u))
		return {"p": q2.p, "yaw": q2.yaw, "load": true}
	if u < 0.76:
		return {"p": AMR_LAND, "yaw": -PI * 0.5, "load": u < 0.74}
	var back = [AMR_LAND, Vector2(4.0, 8.1), Vector2(17.6, 8.1), Vector2(17.9, 8.2), Vector2(18.4, 8.2)]   # lines up beside the case, not into it
	var q3 = along(back, ss(0.76, 1.0, u))
	return {"p": q3.p, "yaw": q3.yaw, "load": false}


static func dispatch(S: Array) -> void:
	var pt = M.part(S, 1)
	# rack: two levels of case slots along the north edge of the dispatch area
	for lv in 2:
		var z = 0.25 + lv * 0.9
		bx(pt, 15.2, 18.8, 8.75, 9.45, z - 0.06, z, ORANGE)
	for e in [15.2, 16.4, 17.6, 18.8]:
		bx(pt, e - 0.03, e + 0.03, 8.75, 8.8, 0.0, 2.1, BLUE)
		bx(pt, e - 0.03, e + 0.03, 9.4, 9.45, 0.0, 2.1, BLUE)
	for i in 6:
		var cx = 15.5 + i * 0.6
		for lv2 in 2:
			if lv2 == 0 and absf(cx - SLOT.x) < 0.2:
				continue
			pcase(pt, cx, 9.1, 0.25 + lv2 * 0.9)
	if (PH >= 0.19 and PH < 0.54) or not running():
		pcase(pt, SLOT.x, SLOT.y, 0.25)
	var a = amr_pose() if running() else {"p": AMR_DOCK, "yaw": 0.0, "load": false}
	if not running():   # parked on its charger
		bx(pt, AMR_DOCK.x - 0.05, AMR_DOCK.x + 0.05, AMR_DOCK.y + 0.18, AMR_DOCK.y + 0.24, 0.0, 0.6, Color8(60, 66, 72))
		lamp(pt, AMR_DOCK.x, AMR_DOCK.y + 0.17, 0.65, true)
	var T2 = amr(S, (a.p as Vector2).x, (a.p as Vector2).y, float(a.yaw))
	if bool(a.load):
		var pa = M.part(S, 1)
		L.bx(pa, T2, -0.6, 0.6, -0.4, 0.4, 0.5, 1.1, L.rp(CASE))
		L.bx(pa, T2, -0.6, 0.6, -0.4, 0.4, 1.1, 1.14, L.rp(PKG))
	if running() and PH >= 0.74 and PH < 0.8:
		pcase(pt, AMR_LAND.x, AMR_LAND.y - 0.5 - 0.3 * ss(0.74, 0.8, PH), 0.0)
	# the case packer drops one full case a loop through the hatch (.90); it waits there for the AMR (.05)
	if (PH >= 0.9 or PH < 0.05) and running():
		pcase(pt, HATCH.x, HATCH.y + 0.36, 0.0)   # on the floor in front of the chute
	cabinet(pt, 18.85, 19.0, 9.6, 10.2, 1.6, Color8(80, 88, 96))   # dispatch terminal
	if STATE != "emergency":
		fig(S, WORKER, 18.3, 10.0, 5, "act_0" if running() and PH > 0.14 and PH < 0.22 else "idle")


# ------------------------------------------------------------------ autoclave (hall door of the double-door unit)
static func autoclave(S: Array) -> void:
	var pt = M.part(S, 1)
	var x0 = AUTOC[0]
	var x1 = AUTOC[1]
	bx(pt, x0, x1, 0.0, 0.35, 0.0, 2.6, STEEL_L)
	bx(pt, x0 + 0.1, x1 - 0.1, 0.0, 0.36, 2.6, 2.9, Color8(150, 156, 160))
	var open = float(trk([[0.52, 0.0], [0.56, 1.0], [0.9, 1.0], [0.94, 0.0]])) if running() else 0.0
	var dz = 1.6 * open   # the door rises into its housing
	bx(pt, x0 + 0.15, x1 - 0.15, 0.36, 0.42, 0.4 + dz, 2.2 + dz * 0.2, Color8(180, 186, 190))
	if open > 0.3:
		pg(pt, [Vector3(x0 + 0.2, 0.365, 0.45), Vector3(x1 - 0.2, 0.365, 0.45), Vector3(x1 - 0.2, 0.365, 1.9), Vector3(x0 + 0.2, 0.365, 1.9)], Color8(40, 44, 48), Vector3(0, 1, 0))
	var cyc = PH < 0.48 if running() else true   # emergency: locked shut; shutdown: the last cycle runs
	lamp(pt, x1 + 0.2, 0.18, 2.0, true, not cyc)   # on the cabinet, clear of the rising door
	cabinet(pt, x1 + 0.05, x1 + 0.35, 0.05, 0.3, 1.7, Color8(80, 88, 96))
	# technician and waste cart: rack out .56-.62, to the bin .62-.72, tip .72-.78, back .78-.90
	var dock = Vector2((x0 + x1) * 0.5, 0.9)
	var cart_p = dock
	if not running():
		bx(pt, dock.x - 0.25, dock.x + 0.25, dock.y - 0.15, dock.y + 0.15, 0.2, 0.75, STEEL_L)
		bx(pt, BIN.x - 0.45, BIN.x + 0.45, BIN.y - 0.4, BIN.y + 0.4, 0.0, 1.0, Color8(200, 60, 50))
		bx(pt, BIN.x - 0.47, BIN.x + 0.47, BIN.y - 0.42, BIN.y + 0.42, 1.0, 1.06, Color8(160, 40, 34))
		return
	if PH >= 0.62 and PH < 0.72:
		cart_p = dock.lerp(BIN + Vector2(-0.9, 0.1), ss(0.62, 0.72, PH))
	elif PH >= 0.72 and PH < 0.78:
		cart_p = BIN + Vector2(-0.9, 0.1)
	elif PH >= 0.78 and PH < 0.9:
		cart_p = (BIN + Vector2(-0.9, 0.1)).lerp(dock, ss(0.78, 0.9, PH))
	bx(pt, cart_p.x - 0.25, cart_p.x + 0.25, cart_p.y - 0.15, cart_p.y + 0.15, 0.2, 0.75, STEEL_L)
	var loaded = PH >= 0.6 and PH < 0.74
	if loaded:
		bx(pt, cart_p.x - 0.2, cart_p.x + 0.2, cart_p.y - 0.12, cart_p.y + 0.12, 0.75, 1.3, Color8(200, 204, 206))
		for k in 3:
			ln(pt, Vector3(cart_p.x - 0.2, cart_p.y + 0.121, 0.9 + k * 0.15), Vector3(cart_p.x + 0.2, cart_p.y + 0.121, 0.9 + k * 0.15), STEEL_D, Vector3(0, 1, 0))
	elif PH >= 0.56 and PH < 0.6:
		var ry = lerpf(0.2, 0.9, ss(0.56, 0.6, PH))
		bx(pt, dock.x - 0.2, dock.x + 0.2, ry - 0.12, ry + 0.12, 0.75, 1.3, Color8(200, 204, 206))
	# decon waste bin (lid lifts while it is tipped in)
	bx(pt, BIN.x - 0.45, BIN.x + 0.45, BIN.y - 0.4, BIN.y + 0.4, 0.0, 1.0, Color8(200, 60, 50))
	var lid = ss(0.7, 0.73, PH) - ss(0.78, 0.8, PH)
	bx(pt, BIN.x - 0.47, BIN.x + 0.47, BIN.y - 0.42, BIN.y + 0.42, 1.0 + lid * 0.4, 1.06 + lid * 0.4, Color8(160, 40, 34))
	haz(pt, Vector3(BIN.x - 0.45, BIN.y + 0.41, 0.6), Vector3(BIN.x + 0.45, BIN.y + 0.41, 0.6), 6, Vector3(0, 1, 0))
	var tech = cart_p + Vector2(0.0, 0.35)
	fig(S, SCI, tech.x, tech.y, 1 if PH >= 0.62 and PH < 0.72 else (5 if PH >= 0.78 and PH < 0.9 else 6), "walk_%d" % (int(PH * 64.0) % 6) if (PH >= 0.62 and PH < 0.72) or (PH >= 0.78 and PH < 0.9) else "idle")


# ------------------------------------------------------------------ sample cold store
static func cold_store(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, COLDS[0], COLDS[1], COLDS[2], COLDS[3], 0.0, 0.02, Color8(140, 148, 156))
	wallx(pt, COLDS[2], COLDS[0], COLDS[1], [[6.8, 7.4]], 2.6)
	wally(pt, COLDS[1], COLDS[2], COLDS[3], [], 2.6)
	# a row of -80 C upright freezers on the north side, LN2 dewars on the south side, robot rail between
	for i in 7:
		var fx = 5.35 + i * 0.52
		bx(pt, fx - 0.22, fx + 0.22, 9.15, 9.6, 0.0, 2.0, Color8(226, 230, 232))
		pg(pt, [Vector3(fx - 0.12, 9.601, 1.5), Vector3(fx + 0.12, 9.601, 1.5), Vector3(fx + 0.12, 9.601, 1.75), Vector3(fx - 0.12, 9.601, 1.75)], SCREEN, Vector3(0, 1, 0))
		lamp(pt, fx + 0.15, 9.61, 1.85, true)
	for d in 5:
		var dx = 5.5 + d * 0.7
		cz(pt, dx, 12.4, 0.0, 1.3, 0.25, Color8(190, 196, 200), 12)
		cz(pt, dx, 12.4, 1.3, 1.45, 0.12, STEEL_D, 8)
		if (d + int(PH * 16.0)) % 5 == 0:
			glow(pt, Vector3(dx, 12.4, 1.55), 0.4, Color(0.9, 0.95, 1.0, 0.3))
	bx(pt, 5.2, 8.8, 10.15, 10.25, 0.0, 0.08, STEEL_L)   # robot floor rail
	var rx = 5.35 + 0.52 * float(trk([[0.0, 0.0], [0.25, 3.0], [0.4, 3.0], [0.6, 6.0], [0.8, 6.0], [1.0, 0.0]])) if running() else 5.35
	bx(pt, rx - 0.2, rx + 0.2, 10.05, 10.35, 0.08, 0.5, ORANGE)
	var arm_up = running() and ((PH >= 0.3 and PH < 0.4) or (PH >= 0.7 and PH < 0.8))
	rod(pt, Vector3(rx, 10.2, 0.5), Vector3(rx, 9.8 if arm_up else 10.1, 1.4), 0.05, ORANGE)
	for fz in [[0.3, 0.4, 3], [0.7, 0.8, 6]]:
		if running() and PH >= float(fz[0]) and PH < float(fz[1]):
			var fx2 = 5.35 + int(fz[2]) * 0.52
			pg(pt, [Vector3(fx2 - 0.22, 9.6, 0.1), Vector3(fx2 - 0.22, 10.0, 0.1), Vector3(fx2 - 0.22, 10.0, 1.95), Vector3(fx2 - 0.22, 9.6, 1.95)], Color8(200, 204, 206), Vector3(-1, 0, 0))
			glow(pt, Vector3(fx2, 9.8, 1.0), 0.6, Color(0.9, 0.95, 1.0, 0.35))
	if STATE != "emergency":
		fig(S, SCI, 8.4, 11.4, 4, "act_0" if int(PH * 32.0) % 6 < 3 else "idle")   # inventory check (also the last one at shutdown)
	if running():   # a second tech logs a sample rack in
		fig(S, SCI, 6.0, 10.8, 0, "act_0" if int(PH * 32.0 + 3.0) % 8 < 4 else "idle")


# ------------------------------------------------------------------ compute room
static func compute(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, COMP[0], COMP[1], COMP[2], COMP[3], 0.0, 0.02, Color8(90, 96, 104))
	wallx(pt, COMP[2], COMP[0], COMP[1], [[11.4, 12.0]], 2.8)
	wally(pt, COMP[0], COMP[2], COMP[3], [], 2.8)
	wally(pt, COMP[1], COMP[2], COMP[3], [], 2.8)
	for row in [10.0, 11.4]:
		for i in 6:
			var x = 10.35 + i * 0.6
			bx(pt, x - 0.15, x + 0.15, row, row + 0.3, 0.0, 2.2, Color8(36, 40, 44) if i != 2 else Color8(90, 110, 130))
			if i != 2:
				for led in 5:
					var on = (int(PH * 32.0) * 7 + i * 3 + led * 5 + int(row)) % 4 != 0
					ln(pt, Vector3(x - 0.12, row + 0.301, 0.4 + led * 0.35), Vector3(x - 0.02, row + 0.301, 0.4 + led * 0.35),
						Color8(80, 220, 120) if on else Color8(30, 60, 40), Vector3(0, 1, 0))
	bx(pt, 10.1, 13.9, 12.6, 12.9, 0.0, 0.9, Color8(60, 64, 66))   # cooling distribution unit
	if STATE != "emergency":
		fig(S, SCI, 12.8, 12.2, 3, "idle")
	if running():
		fig(S, SCI, 10.6, 12.35, 1, "act_0" if int(PH * 32.0) % 6 < 2 else "idle")


# ------------------------------------------------------------------ research office
static func office(S: Array) -> void:
	var pt = M.part(S, 1)
	bx(pt, OFFICE[0], OFFICE[1], OFFICE[2], OFFICE[3], 0.0, 0.02, Color8(120, 110, 96))
	wallx(pt, OFFICE[2], OFFICE[0], OFFICE[1], [[16.8, 17.4]], 2.4)
	for dx in [15.6, 16.6, 18.0]:
		bx(pt, dx - 0.35, dx + 0.35, 12.3, 12.6, 0.72, 0.78, Color8(170, 160, 140))
		bx(pt, dx - 0.15, dx + 0.15, 12.55, 12.6, 0.78, 1.15, Color8(40, 44, 48))
		pg(pt, [Vector3(dx - 0.13, 12.549, 0.82), Vector3(dx + 0.13, 12.549, 0.82), Vector3(dx + 0.13, 12.549, 1.12), Vector3(dx - 0.13, 12.549, 1.12)], SCREEN, Vector3(0, -1, 0))
	bx(pt, 18.9, 19.0, 11.6, 12.9, 0.8, 2.4, Color8(30, 34, 38))   # review wall
	pg(pt, [Vector3(18.89, 11.7, 0.9), Vector3(18.89, 12.8, 0.9), Vector3(18.89, 12.8, 2.3), Vector3(18.89, 11.7, 2.3)], Color8(60, 110, 170), Vector3(-1, 0, 0))
	if running():
		fig(S, SCI, 15.6, 12.0, 4, "idle")
		fig(S, SCI, 16.6, 12.0, 4, "act_0" if int(PH * 32.0 + 5.0) % 10 < 3 else "idle")
	if STATE != "emergency":
		fig(S, SCI, 18.0, 12.0, 4, "act_0" if int(PH * 32.0) % 8 < 4 else "idle")   # shutdown: the coordinator's checklist


# ------------------------------------------------------------------ shift change (IN and OUT walkers)
static func legs(S: Array, plan: Array, kit_of: Callable) -> void:
	# plan: [[t0, t1, [points]], ...] in time order; between legs the walker stands at the last point of the leg before
	var last: Vector2 = (plan[0][2] as Array)[0]
	var face = 2
	for lg in plan:
		var t0: float = lg[0]
		var t1: float = lg[1]
		var pts: Array = lg[2]
		if PH < t0:
			fig(S, kit_of.call(PH), last.x, last.y, face, "act_0" if int(PH * 64.0) % 4 < 2 else "idle")
			return
		if PH < t1:
			walk(S, kit_of.call(PH), pts, ss(t0, t1, PH))
			return
		last = pts[pts.size() - 1]
		var q = along(pts, 0.999)
		face = face_k(float(q.yaw))
	fig(S, kit_of.call(PH), last.x, last.y, face, "idle")


static func shift_change(S: Array) -> void:
	if not running():
		return
	# IN: off the lift, badge gate, round the gowning bench, air shower, through the clean-room airlock (its door at
	# x 8.5, y 6.3-6.9), waits beside the station (.69-.72) while the last shift's operator leaves, then takes over
	var wait = STATION + Vector2(0.35, 0.15)
	if PH < 0.74:
		legs(S, [[0.0, 0.12, [Vector2(4.6, 2.8), Vector2(6.0, 2.8), Vector2(7.0, 1.9), Vector2(7.6, 2.0)]],
			[0.22, 0.26, [Vector2(7.6, 2.0), Vector2(8.1, 2.0), Vector2(8.1, 2.45), Vector2(7.75, 2.6), Vector2(7.75, 3.3), Vector2(7.75, 4.2)]],
			[0.34, 0.44, [Vector2(7.75, 4.2), Vector2(8.9, 4.0), Vector2(8.9, 5.45), Vector2(8.25, 5.6), Vector2(8.25, 6.6), Vector2(9.25, 6.6)]],
			[0.54, 0.69, [Vector2(9.25, 6.6), Vector2(10.6, 6.6), Vector2(11.0, 4.8), wait]],
			[0.72, 0.74, [wait, STATION]]],
			func(u): return WORKER if u < 0.18 else CLEAN)
	if PH >= 0.7:
		legs(S, [[0.7, 0.76, [STATION, Vector2(11.0, 4.8), Vector2(10.6, 6.6), Vector2(9.25, 6.6)]],
			[0.78, 0.84, [Vector2(9.25, 6.6), Vector2(8.25, 6.6), Vector2(8.25, 5.6), Vector2(8.9, 5.45), Vector2(8.9, 0.6), Vector2(8.15, 0.6), Vector2(8.15, 1.7)]],
			[0.9, 1.0, [Vector2(8.15, 1.7), Vector2(7.2, 1.9), Vector2(6.0, 2.8), Vector2(4.6, 2.8)]]],
			func(u): return CLEAN if u < 0.87 else WORKER)
	# the station operator (the last shift's until .70, the new one from .74)
	if PH < 0.7 or PH >= 0.74:
		fig(S, CLEAN, STATION.x, STATION.y, 2, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")


# ------------------------------------------------------------------ rooms seen through their doors
static func _change_peek(S: Array, _t: Dictionary) -> void:
	# v1.1: the north door opens on the 12 m change corridor; the outer change door is at its far end
	var pt = M.part(S, 0)
	bx(pt, 8.0, 9.5, -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
	bx(pt, 8.3, 9.2, -3.05, -2.95, 0.0, 2.2, Color8(110, 120, 128))
	bx(pt, 8.6, 8.9, -2.94, -2.9, 2.25, 2.35, Color8(80, 230, 120))
	fig(S, SCI, 8.9, -1.6, 2, "idle")


static func _cell_peek(S: Array, _t: Dictionary) -> void:
	# v1.1: the west door opens on the corridor to the test cell's airlock (the cell sits 12 m behind the wall)
	var pt = M.part(S, 0)
	bx(pt, -3.0, -1.0, 7.4, 9.6, -0.02, 0.0, Color8(150, 156, 160))
	bx(pt, -3.05, -2.95, 7.6, 9.4, 0.0, 2.6, Color8(110, 116, 120))
	bx(pt, -2.94, -2.9, 8.3, 8.7, 2.65, 2.75, Color8(230, 80, 60))



# ------------------------------------------------------------------ reagent + utility bay, overhead pipe rack, dosing
static func dosing() -> bool:
	return running() and PH >= 0.40 and PH < 0.56


static func utilities(S: Array) -> void:
	var pt = M.part(S, 1)
	# bunded floor (spill containment kerb)
	bx(pt, BAY[0], BAY[1], BAY[2], BAY[3], 0.0, 0.03, Color8(120, 116, 100))
	for e in [[BAY[0], BAY[2], BAY[1], BAY[2]], [BAY[0], BAY[3], BAY[1], BAY[3]], [BAY[1], BAY[2], BAY[1], BAY[3]]]:
		bx(pt, minf(e[0], e[2]) - 0.03, maxf(e[0], e[2]) + 0.03, minf(e[1], e[3]) - 0.03, maxf(e[1], e[3]) + 0.03, 0.0, 0.25, YEL)
	# two IBC totes (white tank in a steel cage on a pallet) and a drum pallet
	for ib in [[1.25, 7.65], [1.85, 7.65]]:
		bx(pt, ib[0] - 0.25, ib[0] + 0.25, ib[1] - 0.25, ib[1] + 0.25, 0.03, 0.18, Color8(150, 120, 80))
		bx(pt, ib[0] - 0.22, ib[0] + 0.22, ib[1] - 0.22, ib[1] + 0.22, 0.18, 1.2, Color8(232, 230, 220))
		for c in [-0.22, 0.0, 0.22]:
			ln(pt, Vector3(ib[0] + c, ib[1] + 0.225, 0.2), Vector3(ib[0] + c, ib[1] + 0.225, 1.2), STEEL_L, Vector3(0, 1, 0))
			ln(pt, Vector3(ib[0] + 0.225, ib[1] + c, 0.2), Vector3(ib[0] + 0.225, ib[1] + c, 1.2), STEEL_L, Vector3(1, 0, 0))
		var lvl = 0.25 + 0.75 * (1.0 - 0.15 * ss(0.4, 0.56, PH))   # level drops a little while dosing
		ln(pt, Vector3(ib[0] - 0.1, ib[1] + 0.226, lvl), Vector3(ib[0] + 0.1, ib[1] + 0.226, lvl), C_REAG, Vector3(0, 1, 0))
	for dr in 4:
		cz(pt, 2.45 + (dr % 2) * 0.24, 7.55 + (dr / 2) * 0.24, 0.03, 0.9, 0.42, Color8(40, 90, 160), 10)
	# dosing pump skid: two pumps, pulsation dampers, flow meter, panel; the pump lamp and stroke while dosing
	bx(pt, 1.15, 2.2, 6.45, 6.95, 0.03, 0.2, STEEL_D)
	for pp in [1.4, 1.9]:
		cz(pt, pp, 6.7, 0.2, 0.55, 0.2, Color8(60, 120, 190), 8)
		var stroke = 0.08 * sin(TAU * PH * 24.0 + pp) if dosing() else 0.0
		bx(pt, pp - 0.06, pp + 0.06, 6.62, 6.78, 0.55, 0.75 + stroke, STEEL_L)
		cz(pt, pp + 0.15, 6.55, 0.55, 0.95, 0.1, STEEL_L, 8)
	lamp(pt, 2.15, 6.44, 1.3, true, dosing())
	if STATE == "shutdown":   # pump skid locked out: hasp with padlocks and tags
		bx(pt, 1.55, 1.75, 6.42, 6.45, 0.5, 0.75, RED)
	cabinet(pt, 2.3, 2.9, 6.3, 6.5, 1.7, Color8(80, 88, 96))
	# process-water skid (RO + storage tank), nitrogen generator (twin towers), chiller (fan on top)
	cz(pt, 2.65, 6.95, 0.03, 2.1, 0.55, Color8(214, 218, 220), 14)
	bx(pt, 2.3, 2.95, 7.25, 7.35, 0.03, 1.5, Color8(60, 120, 200))
	for tw in [1.15, 1.4]:
		cz(pt, tw, 7.1, 0.03, 1.9, 0.22, C_N2.darkened(0.2), 10)
	bx(pt, 2.15, 2.95, 7.95, 8.15, 0.03, 1.2, Color8(170, 176, 180))   # chiller
	var fa = TAU * PH * 8.0 if STATE != "shutdown" else 0.3
	for bl in 3:
		ln(pt, Vector3(2.55, 8.05, 1.21), Vector3(2.55 + 0.15 * cos(fa + TAU * bl / 3.0), 8.05 + 0.08 * sin(fa + TAU * bl / 3.0), 1.21), Color8(30, 30, 30))
	# risers to the overhead rack, the rack along y = PIPE_Y to the clean room, drops to the reactors
	var cols = [C_REAG, C_WATER, C_N2]
	for k in 3:
		var zk = 5.2 + k * 0.25
		var xk = 1.6 + k * 0.35
		rod(pt, Vector3(xk, 6.5, 1.0), Vector3(xk, 6.5, zk), 0.05, cols[k])
		rod(pt, Vector3(xk, 6.5, zk), Vector3(xk, PIPE_Y, zk), 0.05, cols[k])
		rod(pt, Vector3(xk, PIPE_Y, zk), Vector3(10.2, PIPE_Y, zk), 0.05, cols[k])
		rod(pt, Vector3(10.2, PIPE_Y, zk), Vector3(10.2 + k * 0.2, 3.5, zk), 0.05, cols[k])
		rod(pt, Vector3(10.2 + k * 0.2, 3.5, zk), Vector3(11.6 + (k - 1) * 0.15, 3.5, 3.05), 0.04, cols[k])
	var hx = 2.5
	while hx < 10.1:   # hangers to the roof steel
		rod(pt, Vector3(hx, PIPE_Y, 5.1), Vector3(hx, PIPE_Y, 7.2), 0.02, STEEL_D)
		bx(pt, hx - 0.03, hx + 0.03, PIPE_Y - 0.12, PIPE_Y + 0.12, 5.05, 5.12, STEEL_D)
		hx += 1.5
	if dosing():   # flow: bright dashes travel along the reagent line
		for d in 6:
			var u = fposmod(PH * 20.0 + d / 6.0, 1.0)
			var x = lerpf(1.6, 10.2, u)
			ln(pt, Vector3(x, PIPE_Y + 0.07, 5.2), Vector3(minf(x + 0.3, 10.2), PIPE_Y + 0.07, 5.2), Color8(255, 210, 140), Vector3(0, 1, 0))
		glow(pt, Vector3(11.6, 3.5, 3.0), 0.5, Color(1.0, 0.7, 0.4, 0.3))
	# the stores tech at the bay (walks the tote to the pass box .04-.30, see pass_box_run)


# ------------------------------------------------------------------ the material pass box run
static func tech_pose() -> Dictionary:
	var out_pts = [BAY_FACE, Vector2(4.6, 5.65), Vector2(8.75, 5.45), Vector2(8.85, 3.0), PB_FACE]
	if PH >= 0.04 and PH < 0.14:
		var q = along(out_pts, ss(0.04, 0.14, PH))
		return {"p": q.p, "k": 1, "walk": true, "tote": true}
	if PH >= 0.14 and PH < 0.2:
		return {"p": PB_FACE, "k": 2, "walk": false, "tote": PH < 0.17}
	if PH >= 0.2 and PH < 0.3:
		var back = out_pts.duplicate()
		back.reverse()
		var q2 = along(back, ss(0.2, 0.3, PH))
		return {"p": q2.p, "k": 5, "walk": true, "tote": false}
	return {"p": BAY_FACE, "k": 3, "walk": false, "tote": false}


static func pass_box_run(S: Array) -> void:
	var pt = M.part(S, 1)
	if not running():
		bx(pt, PASSB[0] - 0.04, PASSB[0] - 0.01, PASSB[2] + 0.05, PASSB[3] - 0.05, 0.85, 1.55, Color8(200, 206, 210))
		bx(pt, PASSB[1] + 0.05, PASSB[1] + 0.08, PASSB[2] + 0.05, PASSB[3] - 0.05, 0.85, 1.55, Color8(200, 206, 210))
		lamp(pt, PASSB[0] - 0.02, 2.55, 1.75, true, false)   # locked
		bx(pt, 10.15, 10.75, 2.15, 2.45, 0.0, 0.8, STEEL_L)
		if STATE == "shutdown":   # UV lamp decontaminates the empty box
			glow(pt, Vector3(9.75, 3.0, 1.2), 0.5, Color(0.6, 0.4, 1.0, 0.45 + 0.1 * sin(TAU * PH * 4.0)))
		_gauges(pt)
		return
	var tp = tech_pose()
	var p: Vector2 = tp.p
	fig(S, WORKER, p.x, p.y, int(tp.k), ("walk_%d" % (int(PH * 64.0) % 6)) if bool(tp.walk) else ("act_0" if PH >= 0.14 and PH < 0.2 else "idle"))
	if bool(tp.tote):
		bx(pt, p.x + 0.05, p.x + 0.35, p.y - 0.12, p.y + 0.12, 0.7, 0.95, C_REAG)
	# the pass box doors: hall door open .15-.18, clean door open .27-.31; the interlock lamp red while either is open
	var hall_open = PH >= 0.15 and PH < 0.18
	var clean_open = PH >= 0.27 and PH < 0.31
	var hd = 0.6 * (1.0 if hall_open else 0.0)
	bx(pt, PASSB[0] - 0.04, PASSB[0] - 0.01, PASSB[2] + 0.05, PASSB[3] - 0.05 - hd, 0.85, 1.55, Color8(200, 206, 210))
	var cd = 0.6 * (1.0 if clean_open else 0.0)
	bx(pt, PASSB[1] + 0.05, PASSB[1] + 0.08, PASSB[2] + 0.05 + cd, PASSB[3] - 0.05, 0.85, 1.55, Color8(200, 206, 210))
	lamp(pt, PASSB[0] - 0.02, 2.55, 1.75, true, not (hall_open or clean_open))
	if PH >= 0.17 and PH < 0.3:   # tote inside the box
		bx(pt, 9.6, 9.9, 2.85, 3.15, 0.85, 1.1, C_REAG)
	# clean side: the reactor charger takes it to the shelf (.30-.88), then empties it into reactor 1 (.86-.9)
	var act_c = (PH >= 0.27 and PH < 0.32) or (PH >= 0.84 and PH < 0.9)
	fig(S, CLEAN, 10.45, 3.15, 6 if PH < 0.6 else 2, "act_0" if act_c else "idle")
	bx(pt, 10.15, 10.75, 2.15, 2.45, 0.0, 0.8, STEEL_L)   # clean-side shelf
	if PH >= 0.31 and PH < 0.88:
		bx(pt, 10.3, 10.6, 2.18, 2.42, 0.8, 1.05, C_REAG)
	_gauges(pt)


static func _gauges(pt: Dictionary) -> void:
	# differential pressure gauges at the clean doors (needle steady: room positive; emergency: needle swings)
	for g in [[PASSB[0] - 0.02, 3.6, 1.8], [CRG[0] - 0.02, 6.1, 1.8], [ASH[1] + 0.02, 3.6, 1.8]]:
		bx(pt, g[0] - 0.02, g[0] + 0.02, g[1] - 0.09, g[1] + 0.09, g[2] - 0.09, g[2] + 0.09, Color8(236, 236, 230))
		var a = 0.6 + (0.04 if STATE != "emergency" else 0.5) * sin(TAU * PH * 3.0 + g[1])
		ln(pt, Vector3(g[0] - 0.025, g[1], g[2]), Vector3(g[0] - 0.025, g[1] + 0.07 * cos(a), g[2] + 0.07 * sin(a)), RED, Vector3(-1, 0, 0))


# ------------------------------------------------------------------ safety: emergency shower + eyewash, spill kit, UPS, O2 monitor
static func safety(S: Array) -> void:
	var pt = M.part(S, 1)
	# safety shower + eyewash on the west wall south of the lift (green pole, head, pull rod, bowl, sign)
	rod(pt, Vector3(0.35, 5.7, 0.0), Vector3(0.35, 5.7, 2.4), 0.05, Color8(60, 170, 80))
	rod(pt, Vector3(0.35, 5.7, 2.4), Vector3(0.55, 5.7, 2.4), 0.04, Color8(60, 170, 80))
	cz(pt, 0.6, 5.7, 2.25, 2.35, 0.18, YEL, 10)
	rod(pt, Vector3(0.6, 5.7, 2.3), Vector3(0.6, 5.7, 1.6), 0.01, YEL)
	cz(pt, 0.45, 5.7, 1.0, 1.05, 0.15, YEL, 10)
	bx(pt, 0.02, 0.05, 5.5, 5.9, 2.6, 2.9, Color8(60, 170, 80))
	pg(pt, [Vector3(0.051, 5.58, 2.68), Vector3(0.051, 5.82, 2.68), Vector3(0.051, 5.82, 2.82), Vector3(0.051, 5.58, 2.82)], WHITE, Vector3(1, 0, 0))
	# spill kit (yellow wheelie bin) at the bay
	bx(pt, 0.2, 0.55, 8.35, 8.7, 0.0, 0.9, YEL)
	bx(pt, 0.18, 0.57, 8.33, 8.72, 0.9, 0.96, Color8(60, 60, 60))
	# compute room UPS + battery cabinets, O2 depletion monitor in the cold store (green beacon; amber while the
	# inventory robot opens a freezer and the LN2 vents)
	for u in 3:
		bx(pt, 13.2 + u * 0.22, 13.4 + u * 0.22, 9.15, 9.55, 0.0, 2.0, Color8(52, 58, 64))
		lamp(pt, 13.3 + u * 0.22, 9.56, 1.8, true)
	var vent = running() and ((PH >= 0.3 and PH < 0.4) or (PH >= 0.7 and PH < 0.8))
	bx(pt, 8.85, 8.98, 12.3, 12.6, 1.4, 1.75, Color8(236, 236, 230))
	cz(pt, 8.9, 12.45, 2.4, 2.55, 0.08, Color8(240, 170, 40) if vent else Color8(80, 220, 120), 8)
	if vent:
		glow(pt, Vector3(8.9, 12.45, 2.5), 0.5, Color(1.0, 0.7, 0.2, 0.35))



# ------------------------------------------------------------------ more staff (run): lobby guard
static func staff(S: Array) -> void:
	if running():
		fig(S, WORKER, 5.6, 3.6, 3, "act_0" if int(PH * 32.0) % 12 < 2 else "idle")   # lobby guard at the badge gates


# ------------------------------------------------------------------ EMERGENCY (containment alarm)
static func strobe(pt: Dictionary, x: float, y: float, z: float, col := Color(1.0, 0.15, 0.1)) -> void:
	cz(pt, x, y, z, z + 0.15, 0.1, Color8(200, 30, 20), 8)
	var on = 0.5 + 0.5 * cos(TAU * (PH * 8.0 + x * 0.13 + y * 0.07))
	glow(pt, Vector3(x, y, z + 0.1), 1.4, Color(col.r, col.g, col.b, 0.12 + 0.3 * on))


static func emergency_hall(S: Array) -> void:
	if STATE != "emergency":
		return
	var pt = M.part(S, 1)
	for sp in [[3.0, 0.15, 5.6], [10.0, 0.15, 5.6], [17.0, 0.15, 5.6], [0.15, 4.0, 5.6], [0.15, 11.0, 5.6], [11.0, 6.5, 3.3], [19.85, 6.0, 5.6]]:
		strobe(pt, sp[0], sp[1], sp[2])
	# muster point: everyone from the hall and the clean room, in rows; the warden counts heads along the rows
	var slots = []
	for ry in [6.0, 6.5, 7.0, 7.5]:
		for rx in [5.6, 6.1, 6.6, 7.1]:
			slots.append(Vector2(rx, ry))
	var kits = [CLEAN, CLEAN, CLEAN, CLEAN, CLEAN, WORKER, WORKER, SCI, SCI, SCI, SCI, SCI, WORKER]
	for i in kits.size():
		var sl: Vector2 = slots[i]
		fig(S, kits[i], sl.x, sl.y, 2, "idle" if (i + int(PH * 16.0)) % 7 != 0 else "act_0")
	var wy = 5.8 + 2.0 * (0.5 - 0.5 * cos(TAU * PH))
	fig(S, WARDEN, 7.65, wy, 4 if sin(TAU * PH) > 0.0 else 0, "walk_%d" % (int(PH * 64.0) % 6))
	cabinet(pt, 5.25, 5.45, 5.65, 5.85, 1.7, Color8(60, 170, 80))   # muster board
	# an exposed worker under the safety shower, a colleague holding the pull rod and timing the 15 minutes
	fig(S, SCI, 0.55, 5.7, 2, "idle")
	fig(S, CLEAN, 0.85, 6.05, 6, "act_0")
	for k in 6:
		var dz = fposmod(PH * 12.0 + k / 6.0, 1.0)
		ln(pt, Vector3(0.5 + 0.04 * k, 5.65, 2.25 - 2.0 * dz), Vector3(0.5 + 0.04 * k, 5.65, 2.05 - 2.0 * dz), Color8(150, 200, 255))
	# every clean door and the north / west doors show the lock lamp red (pass box, autoclave, airlocks)
	for lp in [[7.5, ASH[2] - 0.05, 2.3], [ASH[1] + 0.05, 4.0, 2.3], [CRG[0] - 0.05, 6.6, 2.6]]:
		lamp(pt, lp[0], lp[1], lp[2], true, false)
	mark(14, 6.4, 6.8, 2.6, "EMERGENCY MUSTER POINT - WARDEN HEAD COUNT")
	mark(15, 0.7, 5.8, 3.2, "SAFETY SHOWER IN USE - EXPOSED WORKER")


# ------------------------------------------------------------------ SHUTDOWN (planned end of operations)
static func crew_pose() -> Dictionary:
	# the shutdown crew lead's round: office door -> reagent bay (valves) -> pass box -> autoclave -> back; checklist
	var pts = [Vector2(17.1, 11.0), Vector2(14.5, 11.0), Vector2(14.5, 8.35), Vector2(4.6, 8.35), Vector2(4.6, 7.2),
		Vector2(4.6, 8.35), Vector2(8.25, 8.35), Vector2(8.25, 5.4), Vector2(8.9, 5.4), Vector2(8.9, 1.2), Vector2(12.8, 1.2),
		Vector2(8.9, 1.2), Vector2(8.9, 5.4), Vector2(8.25, 5.4), Vector2(8.25, 8.35), Vector2(14.5, 8.35), Vector2(14.5, 11.0), Vector2(17.1, 11.0)]
	var q = along(pts, PH)
	return {"p": q.p, "yaw": q.yaw}


static func shutdown_hall(S: Array) -> void:
	if STATE != "shutdown":
		return
	var pt = M.part(S, 1)
	for sp in [[3.0, 0.15, 5.6], [17.0, 0.15, 5.6], [0.15, 11.0, 5.6]]:   # amber status beacons, slow
		cz(pt, sp[0], sp[1], sp[2], sp[2] + 0.15, 0.1, Color8(220, 150, 30), 8)
		glow(pt, Vector3(sp[0], sp[1], sp[2] + 0.1), 1.2, Color(1.0, 0.65, 0.15, 0.1 + 0.15 * (0.5 + 0.5 * cos(TAU * PH * 2.0))))
	var c = crew_pose()
	var cp: Vector2 = c.p
	var stop = absf(cp.x - 4.6) < 0.05 and cp.y < 7.4 or absf(cp.x - 12.8) < 0.05
	fig(S, WORKER, cp.x, cp.y, face_k(float(c.yaw)), "act_0" if stop else "walk_%d" % (int(PH * 64.0) % 6))
	bx(pt, 3.25, 3.3, 7.0, 7.4, 1.0, 1.4, RED)   # bay isolation valve: closed and tagged
	mark(14, 12.0, 4.45, 2.8, "LOCKOUT / TAGOUT ON BOTH REACTORS")
	mark(15, 9.75, 3.0, 2.6, "PASS BOX: UV DECONTAMINATION")
	mark(16, 10.0, 8.35, 1.8, "SHUTDOWN CREW ROUND - CHECKLIST")
