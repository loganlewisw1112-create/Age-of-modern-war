extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5 air wing, round 2: UA-04 HOSPITAL FLOOR (lower floor of the two-floor medical complex, answers 13, 14).
## Brief: .plan/g13/vtol/floors/briefs/hospital.md. Ward chain = sim/systems/hospital71.gd (triage tags red / yellow /
## green / black, quarantine first for contaminated, prosthetics for lost limbs, bed limits per ward).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=hospital --frames=0-31 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 32 frames). The patient relay hands each patient on to the next state so 1.0 = 0.0:
##   casualty lift A car   at floor .88 -> .58 | up into its trunk .58-.66 | hidden (new stretcher loaded) | down .80-.88
##   G4 (lift A gurney)    parked by ICU bed I | P4 onto it .04-.08 | ICU -> recovery bed RC .08-.32 | P4 to bed .34
##                         | team A wheels it empty RC -> lift A .36-.55 | up .58 | down .80-.88 with P0 | -> triage .88-1.0
##   G1 (triage bay T)     tag scanned .02-.10 (white -> red) | team D: triage -> resus bay R .72-.86
##   G2 (resus bay R)      team C: resus -> theatre 2 .68-.86 | P2 onto the table .88
##   G3 (parked theatre 2) P3 off the table .36 | team C: theatre -> ICU bed I .36-.56 | P3 to bed .58 (G3 parks by bed I)
##   P5 (recovery bed RC)  sits up .00-.06 | walks onto the main lift deck .10-.50 | waits there with YW and Y
##   main lift deck        sinks with P5 YW Y .66-.80 (gone below) | comes back up empty .86-.96 | flush .96-.66
##   lift B car            down .00-.06 with E + yellow and F + pod | at floor .06-.92 | up .92-.98 | hidden swap
##   E (yellow)            lift B -> recovery bed RY .06-.14 | to bed .16 | back to the car .18-.26 | helps on the
##                         mass-casualty beds .30-.80 | back on the car .80-.90
##   YW (old yellow, RY)   gets up .00-.05 | walks to the main lift .07-.45 (walking wounded back early)
##   F (hazmat, iso pod)   lift B -> quarantine airlock .06-.36 | outer shut .37-.39 | mist .39-.44 | inner open .44
##                         | pod to bed Q1 .46-.50 | X to bed .51 | back .52-.56 | mist .58-.61 | out and to lift B .63-.92
##   Y (cleared, Q1)       stands .00-.04 | through the airlock .05-.10, mist .12-.17 | out .19 | to the main lift .19-.62
##   M (black tag)         lift A -> morgue .90-1.06 | drawer open .02-.06 | body in .09 | drawer shut .12-.16
##                         | trolley back to the car .18-.36 | rides up .58 with the car, down .88 with a new body
##   services lift         platform up .06-.16 | door .08-.20 | AMR pallet out .20-.30 | robot unloads .32-.78
##                         | AMR back .80-.88 | door shut .88-1.0 | platform down .92-1.0 (pallet refilled below)
##   theatre 2             surgery .88 -> .34 | UV robot cleans .42-.80 | theatres 1 and 3 operate all loop

const CEIL := 6.4               # underside of the casualty-lift collars (the ceiling of this floor)
const LIFT_A := [3.0, 5.0, 10.0, 12.0]
const LIFT_B := [5.0, 7.0, 10.0, 12.0]
const WALLC := Color8(200, 206, 200)
const WALLT := Color8(150, 186, 168)
const SKIN := Color8(196, 160, 130)
const BLANK := Color8(120, 140, 160)
const SHEET := Color8(226, 228, 222)
const TAG_R := Color8(220, 50, 40)
const TAG_Y := Color8(236, 200, 40)
const TAG_G := Color8(70, 190, 90)
const TAG_W := Color8(240, 240, 236)
const CART_R := Color8(160, 48, 44)
const HAZ := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(222, 196, 60),
	"plate": Color8(230, 210, 90), "helm": Color8(230, 210, 90), "visor": Color8(90, 150, 170), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(200, 60, 50)}
const NURSE := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(90, 130, 180),
	"plate": Color8(200, 204, 198), "helm": Color8(200, 204, 198), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(90, 130, 180)}
const SURG := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(70, 140, 130),
	"plate": Color8(70, 140, 130), "helm": Color8(90, 160, 150), "visor": Color8(60, 66, 60), "boot": Color8(60, 60, 58),
	"head": "open", "bulk": 2.0, "web": Color8(70, 140, 130)}


static func spec() -> Dictionary:
	var paint: Array = []
	var red := Color(0.86, 0.24, 0.2, 0.9)
	# ward outlines
	paint += rect_segs(7.3, 9.6, 10.45, 13.8, GREENP)
	paint += rect_segs(10.6, 9.6, 14.6, 13.8, GREENP)
	paint += rect_segs(14.8, 9.6, 19.9, 13.8, GREENP)
	paint += rect_segs(0.3, 5.3, 3.0, 8.7, PAINT_DIM, 0.3)
	# mass-casualty beds: the south row of the recovery ward, a red border round each
	for bxp in [6.0, 7.3, 8.6, 9.9, 11.2, 12.5]:
		paint += rect_segs(bxp - 0.4, 7.95, bxp + 0.4, 8.95, red)
	# floor lines (real hospital wayfinding): red to resus and theatre, yellow to recovery, green back to duty
	paint += _pl([Vector2(4.25, 12.2), Vector2(4.25, 13.15), Vector2(8.9, 13.15), Vector2(8.9, 11.9), Vector2(12.9, 11.9)], red)
	paint += _pl([Vector2(14.0, 9.45), Vector2(14.0, 4.95), Vector2(12.3, 4.95)], red)
	paint += _pl([Vector2(6.25, 9.9), Vector2(6.25, 9.3)], Color(0.9, 0.78, 0.2, 0.9))
	paint += _pl([Vector2(5.1, 7.45), Vector2(4.6, 7.45), Vector2(4.6, 5.15)], Color(0.42, 0.78, 0.5, 0.9))
	paint += hatch_segs(17.85, 4.42, 18.85, 5.3, PAINT, 0.3)
	return {
		"name": "UA-04 HOSPITAL FLOOR", "file": "floor_hospital", "frames": 32, "key": 11, "paint": paint, "hall": _hall_build,
		"sub": "FIXED 20 X 14 HALL - 4 M TILE - 1.8 M SOLDIER = 18 PX - LOWER FLOOR OF THE TWO-FLOOR MEDICAL COMPLEX - ALL OF IT COMES WITH THE FLOOR",
		"tubes": [
			{"kind": "pit", "rect": LIFT_A, "depth": 5.0, "cross": _lift_a},
			{"kind": "pit", "rect": LIFT_B, "depth": 5.0, "cross": _lift_b},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "cross": _svc_cross},
		],
		"closeups": [
			{"at": [12.4, 2.3, 1.4], "size": [430, 260], "frame": 6, "title": "THEATRE 2 - SURGICAL ROBOT AT WORK - SURGEON AT THE CONSOLE"},
			{"at": [6.6, 11.6, 1.6], "size": [430, 260], "frame": 29, "title": "CASUALTY LIFTS AND TRIAGE - A NEW STRETCHER ROLLS OFF LIFT A"},
			{"at": [10.0, 8.0, 1.0], "size": [430, 260], "frame": 11, "title": "MASS-CASUALTY BEDS - MONITOR ARMS DOWN - CRASH CARTS DOCKED"},
			{"at": [6.2, 1.9, 1.6], "size": [430, 260], "frame": 16, "title": "BLOOD BANK AND PHARMACY - ROBOT FILLS THE FRIDGES FROM THE PALLET"},
			{"at": [18.6, 3.0, 1.4], "size": [430, 260], "frame": 13, "title": "QUARANTINE - THE SEALED POD IN THE AIRLOCK - DECON MIST"},
			{"at": [17.4, 7.0, 1.2], "size": [430, 260], "frame": 10, "title": "PROSTHETICS - PRINTER - SCANNER - FITTING CHAIR - WALKING RAIL"},
		],
		"strip_at": [10.0, 7.0, 1.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 29, "text": "LIFT A BRINGS A STRETCHER DOWN FROM THE FLIGHT FLOOR - A MEDIC PAIR WHEELS IT OUT", "at": [5.6, 11.6, 2.0]},
			{"frame": 2, "text": "TRIAGE - THE TAG IS SCANNED AND TURNS RED - THE STATUS BOARD SHOWS FREE BEDS", "at": [8.9, 11.6, 1.2]},
			{"frame": 25, "text": "RESUSCITATION - A RED TAG IS STABILISED THEN WHEELED ON TO A THEATRE", "at": [12.4, 11.4, 1.2]},
			{"frame": 6, "text": "THEATRE - THE SURGEON DRIVES THE FOUR-ARM ROBOT FROM THE CONSOLE", "at": [12.3, 2.3, 1.5]},
			{"frame": 16, "text": "INTENSIVE CARE - THE PATIENT LEAVES THEATRE FOR A VENTILATED BED", "at": [15.4, 10.2, 1.2]},
			{"frame": 6, "text": "RECOVERY - AN ICU PATIENT MOVES TO A BED - MASS-CASUALTY BEDS IN USE", "at": [9.4, 7.6, 1.0]},
			{"frame": 10, "text": "PROSTHETICS - A NEW LEG IS PRINTED - FITTED - TRIED ON THE WALKING RAIL", "at": [17.4, 7.0, 1.2]},
			{"frame": 23, "text": "RETURN TO DUTY - RECOVERED TROOPS RIDE THE MAIN LIFT DECK DOWN TO THEIR UNITS", "at": [3.6, 4.0, 1.0]},
		],
	}


static func _pl(pts: Array, col: Color) -> Array:
	var out: Array = []
	for i in pts.size() - 1:
		out.append([pts[i], pts[i + 1], col])
	return out


# ================================================================== small helpers (this floor only)
## Low partition along x at y (1.2 m), gaps [[a, b]]; glass above to gh metres if gh > 0.
static func wallx(pt: Dictionary, y: float, x0: float, x1: float, gaps := [], gh := 0.0) -> void:
	for s in _segs(x0, x1, gaps):
		bx(pt, s.x, s.y, y - 0.03, y + 0.03, 0.0, 1.2, WALLC)
		bx(pt, s.x, s.y, y - 0.035, y + 0.035, 1.2, 1.28, WALLT)
		if gh > 1.3:
			pg(pt, [Vector3(s.x, y + 0.03, 1.28), Vector3(s.y, y + 0.03, 1.28), Vector3(s.y, y + 0.03, gh), Vector3(s.x, y + 0.03, gh)],
				Color(0.55, 0.78, 0.85, 0.2), Vector3(0, 1, 0))
			ln(pt, Vector3(s.x, y + 0.03, gh), Vector3(s.y, y + 0.03, gh), STEEL_L)
			bx(pt, s.x, s.x + 0.04, y - 0.02, y + 0.02, 1.28, gh, STEEL_L)
			bx(pt, s.y - 0.04, s.y, y - 0.02, y + 0.02, 1.28, gh, STEEL_L)


static func wally(pt: Dictionary, x: float, y0: float, y1: float, gaps := [], gh := 0.0) -> void:
	for s in _segs(y0, y1, gaps):
		bx(pt, x - 0.03, x + 0.03, s.x, s.y, 0.0, 1.2, WALLC)
		bx(pt, x - 0.035, x + 0.035, s.x, s.y, 1.2, 1.28, WALLT)
		if gh > 1.3:
			pg(pt, [Vector3(x + 0.03, s.x, 1.28), Vector3(x + 0.03, s.y, 1.28), Vector3(x + 0.03, s.y, gh), Vector3(x + 0.03, s.x, gh)],
				Color(0.55, 0.78, 0.85, 0.2), Vector3(1, 0, 0))
			ln(pt, Vector3(x + 0.03, s.x, gh), Vector3(x + 0.03, s.y, gh), STEEL_L)
			bx(pt, x - 0.02, x + 0.02, s.x, s.x + 0.04, 1.28, gh, STEEL_L)
			bx(pt, x - 0.02, x + 0.02, s.y - 0.04, s.y, 1.28, gh, STEEL_L)


static func _segs(a: float, b: float, gaps: Array) -> Array:
	var out: Array = []
	var c := a
	for g in gaps:
		if float(g[0]) > c:
			out.append(Vector2(c, float(g[0])))
		c = maxf(c, float(g[1]))
	if c < b:
		out.append(Vector2(c, b))
	return out


## A lying patient in a local pose, mattress top at z0, head toward +f; tag colour on the chest; sit lifts the torso.
static func patient(pt: Dictionary, T2: Dictionary, z0: float, tag: Color, sit := 0.0, blanket := BLANK) -> void:
	L.bx(pt, T2, -0.8, 0.35, -0.22, 0.22, z0, z0 + 0.2, L.rp(blanket))
	L.bx(pt, T2, 0.25, 0.6, -0.2, 0.2, z0, z0 + 0.22 + 0.45 * sit, L.rp(Color8(170, 190, 200)))
	L.cylz(pt, T2, 0.72 - 0.25 * sit, 0.0, z0 + 0.05 + 0.5 * sit, z0 + 0.28 + 0.55 * sit, 0.12, L.rp(SKIN), 8)
	if tag.a > 0.0:
		L.bx(pt, T2, 0.05, 0.2, -0.1, 0.1, z0 + 0.2, z0 + 0.24, L.rp(tag))


## Stretcher trolley along yaw (head +f): kind 0 empty, 1 patient, 2 covered body (black tag), 3 sealed isolation pod.
static func stretcher(S: Array, x: float, y: float, yaw: float, kind := 1, tag := TAG_R, z := 0.0) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -1.0, 1.0, -0.33, 0.33, 0.72, 0.84, L.rp(STEEL_L))
	L.bx(pt, T2, -0.95, 0.95, -0.3, 0.3, 0.84, 0.92, L.rp(WHITE))
	for p in [Vector2(-0.85, -0.25), Vector2(0.85, -0.25), Vector2(-0.85, 0.25), Vector2(0.85, 0.25)]:
		L.bx(pt, T2, p.x - 0.03, p.x + 0.03, p.y - 0.03, p.y + 0.03, 0.1, 0.72, L.rp(STEEL))
		L.bx(pt, T2, p.x - 0.07, p.x + 0.07, p.y - 0.05, p.y + 0.05, 0.0, 0.1, L.rp(HAZ_K))
	L.bx(pt, T2, -0.6, 0.6, -0.05, 0.05, 0.3, 0.36, L.rp(STEEL))   # undershelf (oxygen bottle)
	L.cylf(pt, T2, -0.5, 0.4, 0.08, 0.45, L.rp(Color8(80, 150, 90)), 6)
	L.bx(pt, T2, 1.0, 1.08, -0.3, 0.3, 0.84, 1.05, L.rp(STEEL))   # push bar
	if kind == 1:
		patient(pt, T2, 0.92, tag)
	elif kind == 2:
		L.bx(pt, T2, -0.9, 0.9, -0.25, 0.25, 0.92, 1.15, L.rp(SHEET))
		L.bx(pt, T2, 0.55, 0.85, -0.2, 0.2, 1.15, 1.25, L.rp(SHEET))
		L.bx(pt, T2, -0.2, -0.05, -0.12, 0.12, 1.15, 1.19, L.rp(HAZ_K))
	elif kind == 3:
		patient(pt, T2, 0.92, TAG_R)
		L.bx(pt, T2, -0.95, 0.95, -0.3, 0.3, 0.92, 0.98, L.rp(Color8(80, 90, 96)))
		for e in [-0.95, 0.95]:
			L.bx(pt, T2, e - 0.03, e + 0.03, -0.3, 0.3, 0.92, 1.55, L.rp(Color8(200, 60, 50)))
		M.dpoly(pt, T2, [Vector3(-0.95, 0.31, 0.98), Vector3(0.95, 0.31, 0.98), Vector3(0.95, 0.31, 1.55), Vector3(-0.95, 0.31, 1.55)],
			Color(0.7, 0.85, 0.9, 0.4), Vector3(0, 1, 0))
		M.dpoly(pt, T2, [Vector3(-0.95, -0.31, 1.55), Vector3(0.95, -0.31, 1.55), Vector3(0.95, 0.31, 1.55), Vector3(-0.95, 0.31, 1.55)],
			Color(0.7, 0.85, 0.9, 0.4), Vector3(0, 0, 1))
		L.bx(pt, T2, -0.9, -0.6, -0.3, -0.12, 0.45, 0.7, L.rp(Color8(60, 66, 70)))   # pod filter pack


## Hospital bed along yaw (head +f) at tile (x, y): frame, castors, raised head section, headboard; occ = a patient.
static func bed(S: Array, x: float, y: float, yaw: float, occ := true, tag := Color(0, 0, 0, 0), sit := 0.0, blanket := BLANK) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, -1.05, 1.05, -0.48, 0.48, 0.38, 0.5, L.rp(STEEL_L))
	L.bx(pt, T2, -1.0, 1.0, -0.45, 0.45, 0.5, 0.64, L.rp(SHEET))
	L.bx(pt, T2, 1.05, 1.12, -0.48, 0.48, 0.38, 1.05, L.rp(Color8(150, 170, 176)))
	L.bx(pt, T2, -1.12, -1.05, -0.48, 0.48, 0.38, 0.85, L.rp(Color8(150, 170, 176)))
	L.bx(pt, T2, -0.3, 0.3, -0.12, 0.12, 0.12, 0.38, L.rp(STEEL))
	for p in [Vector2(-0.9, -0.38), Vector2(0.9, -0.38), Vector2(-0.9, 0.38), Vector2(0.9, 0.38)]:
		L.bx(pt, T2, p.x - 0.05, p.x + 0.05, p.y - 0.04, p.y + 0.04, 0.0, 0.14, L.rp(HAZ_K))
	if occ:
		patient(pt, T2, 0.64, tag, sit, blanket)


## Bedside monitor at (x, y) on a pole, screen facing +y (fy) or +x; the trace scrolls with the loop.
static func monitor(pt: Dictionary, x: float, y: float, h := 1.7, fx := false, hot := false) -> void:
	rod(pt, Vector3(x, y, 0.0), Vector3(x, y, h), 0.03, STEEL_L)
	cz(pt, x, y, 0.0, 0.06, 0.1, STEEL_D, 6)
	var hw := 0.07
	if fx:
		bx(pt, x - 0.03, x + 0.03, y - hw, y + hw, h - 0.1, h + 0.25, GUN)
		pg(pt, [Vector3(x + 0.035, y - hw + 0.01, h - 0.07), Vector3(x + 0.035, y + hw - 0.01, h - 0.07), Vector3(x + 0.035, y + hw - 0.01, h + 0.22),
			Vector3(x + 0.035, y - hw + 0.01, h + 0.22)], Color8(20, 30, 28), Vector3(1, 0, 0))
	else:
		bx(pt, x - hw, x + hw, y - 0.03, y + 0.03, h - 0.1, h + 0.25, GUN)
		pg(pt, [Vector3(x - hw + 0.01, y + 0.035, h - 0.07), Vector3(x + hw - 0.01, y + 0.035, h - 0.07), Vector3(x + hw - 0.01, y + 0.035, h + 0.22),
			Vector3(x - hw + 0.01, y + 0.035, h + 0.22)], Color8(20, 30, 28), Vector3(0, 1, 0))
	# the trace: a pulse that walks across the screen (whole turns per loop, so it loops)
	var n := 6
	var ph := fposmod(PH * 8.0 + x * 0.37 + y * 0.21, 1.0)
	var prev := Vector3.ZERO
	for i in n + 1:
		var u := float(i) / n
		var spike := 0.09 if absf(u - ph) < 0.09 else 0.0
		var zz := h + 0.06 + spike
		var p := Vector3(x + 0.036, y - hw + 0.02 + u * (hw * 2.0 - 0.04), zz) if fx else Vector3(x - hw + 0.02 + u * (hw * 2.0 - 0.04), y + 0.036, zz)
		if i > 0:
			ln(pt, prev, p, Color8(255, 120, 90) if hot else SCREEN, Vector3(1, 0, 0) if fx else Vector3(0, 1, 0))
		prev = p


# ================================================================== casualty lifts (answer 14) and the services lift
## Casualty lift car height of its floor above this floor (0 = here; >= 5.2 = up inside its trunk, hidden).
static func car_a() -> float:
	return float(trk([[0.58, 0.0], [0.66, 5.6], [0.80, 5.6], [0.88, 0.0]]))


static func car_b() -> float:
	return float(trk([[0.92, 0.0], [0.98, 5.6], [1.0, 5.6], [1.06, 0.0]]))


## The car: open cage on its four corner guides; deck flush with the hall floor when it is here. Sides open north / south.
static func car(S: Array, r: Array, z: float) -> void:
	var pt := M.part(S, 1)
	var x0 := float(r[0]) + 0.08
	var x1 := float(r[1]) - 0.08
	var y0 := float(r[2]) + 0.08
	var y1 := float(r[3]) - 0.08
	cbx(pt, x0, x1, y0, y1, z - 0.45, z, STEEL_D)
	cbx(pt, x0 + 0.3, x1 - 0.3, y0 + 0.3, y1 - 0.3, z - 0.9, z - 0.45, GUN)   # underframe, sits in the pit
	if z < CEIL - 0.3:
		haz(pt, Vector3(x0, y1, z - 0.2), Vector3(x1, y1, z - 0.2), 10, Vector3(0, 1, 0))
	for p in [Vector2(x0, y0), Vector2(x1 - 0.06, y0), Vector2(x0, y1 - 0.06), Vector2(x1 - 0.06, y1 - 0.06)]:
		cbx(pt, p.x, p.x + 0.06, p.y, p.y + 0.06, z, z + 3.0, YEL)
	for xx in [x0, x1 - 0.06]:
		cbx(pt, xx, xx + 0.06, y0, y1, z + 1.0, z + 1.08, YEL)
		cbx(pt, xx, xx + 0.06, y0, y1, z + 2.94, z + 3.0, YEL)
	cbx(pt, x0, x1, y0, y0 + 0.06, z + 2.94, z + 3.0, YEL)
	cbx(pt, x0, x1, y1 - 0.06, y1, z + 2.94, z + 3.0, YEL)
	# hoist ropes from the crosshead up into the trunk
	var xc := (x0 + x1) * 0.5
	var yc := (y0 + y1) * 0.5
	cbx(pt, xc - 0.12, xc + 0.12, y0, y1, z + 3.0, z + 3.2, STEEL)
	for d in [-0.25, 0.25]:
		if z + 3.2 < CEIL:
			ln(pt, Vector3(xc, yc + d, z + 3.2), Vector3(xc, yc + d, CEIL), HAZ_K)


## Fixed parts of a casualty lift: guide rails at the four corners from the pit floor to the trunk, and the trunk (the
## shaft from the flight floor above, hung from the ceiling) the car rises into.
static func lift_frame(S: Array, r: Array) -> void:
	var pt := M.part(S, 1)
	for p in [Vector2(r[0], r[2]), Vector2(r[1] - 0.07, r[2]), Vector2(r[0], r[3] - 0.07), Vector2(r[1] - 0.07, r[3] - 0.07)]:
		bx(pt, p.x, p.x + 0.07, p.y, p.y + 0.07, 0.0, CEIL, STEEL_L)
	# the shaft mouth in the ceiling: a ring of beams the car rises through (the car is cut off at CEIL)
	bx(pt, r[0], r[1], r[2], r[2] + 0.1, CEIL, CEIL + 0.45, Color8(150, 156, 150))
	bx(pt, r[0], r[1], r[3] - 0.1, r[3], CEIL, CEIL + 0.45, Color8(150, 156, 150))
	bx(pt, r[0], r[0] + 0.1, r[2], r[3], CEIL, CEIL + 0.45, Color8(150, 156, 150))
	bx(pt, r[1] - 0.1, r[1], r[2], r[3], CEIL, CEIL + 0.45, Color8(150, 156, 150))
	pg(pt, [Vector3(r[0] + 0.1, r[2] + 0.1, CEIL + 0.44), Vector3(r[1] - 0.1, r[2] + 0.1, CEIL + 0.44), Vector3(r[1] - 0.1, r[3] - 0.1, CEIL + 0.44),
		Vector3(r[0] + 0.1, r[3] - 0.1, CEIL + 0.44)], Color(0.03, 0.04, 0.05, 0.85))
	haz(pt, Vector3(r[0], r[3], CEIL + 0.15), Vector3(r[1], r[3], CEIL + 0.15), 12, Vector3(0, 1, 0))
	haz(pt, Vector3(r[1], r[2], CEIL + 0.15), Vector3(r[1], r[3], CEIL + 0.15), 12, Vector3(1, 0, 0))
	var lc := Color8(70, 190, 90) if true else RED
	bx(pt, r[1] - 0.3, r[1] - 0.1, r[3], r[3] + 0.04, CEIL - 0.35, CEIL - 0.05, lc)


## A box clipped under the ceiling collar (the car going up into its shaft).
static func cbx(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> void:
	if z0 < CEIL:
		bx(pt, x0, x1, y0, y1, z0, minf(z1, CEIL), col)


static func _lift_a(S: Array) -> void:
	var z := car_a()
	car(S, LIFT_A, z)
	_lift_a_load(S, z)


static func _lift_b(S: Array) -> void:
	var z := car_b()
	car(S, LIFT_B, z)
	_lift_b_load(S, z)


static func _lift_a_load(S: Array, z: float) -> void:
	_lift_a_load2(S, z)


static func _lift_b_load(S: Array, z: float) -> void:
	_lift_b_load2(S, z)


static func _svc_cross(S: Array) -> void:
	var z := float(trk([[0.06, -5.0], [0.16, 0.0], [0.92, 0.0], [1.0, -5.0]]))
	lift_platform(S, 5.1, 6.9, -2.3, -0.15, z)
	_svc_cross2(S)


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	_shell(S)
	theatre(S, 7.7, 11.1, 9.25, 1.0, 0.0)
	theatre(S, 11.1, 14.5, 12.15, 1.0 if (PH >= 0.88 or PH < 0.36) else 0.0, 0.31)
	theatre(S, 14.5, 17.5, 15.65, 1.0, 0.67)
	blood_pharmacy(S)
	quarantine(S, PH < 0.04 or PH >= 0.51, ss(0.0, 0.04, PH) if PH < 0.5 else 0.0)
	airlock(S)
	unload_arm(S)
	walkers(S)
	main_lift(S)
	triage(S, ss(0.02, 0.1, PH))
	recovery(S, 1 if PH < 0.06 else (2 if PH >= 0.34 else 0), ss(0.0, 0.06, PH) if PH < 0.06 else 0.0,
		1 if (PH < 0.03 or PH >= 0.16) else 0, ss(0.0, 0.03, PH) if PH < 0.03 else 0.0)
	prosthetics(S)
	morgue(S, float(trk([[0.02, 0.0], [0.06, 1.0], [0.12, 1.0], [0.16, 0.0]])), PH >= 0.09 and PH < 0.16)
	relay(S)
	resus(S)
	icu(S, PH < 0.08 or PH >= 0.58)
	# the board follows the relay: triage, resus, theatres, ICU, recovery, quarantine, prosthetics chair, morgue drawers
	var tri := 4 if (PH < 0.72 or PH >= 0.88) else 3
	var res := 3 if (PH < 0.68 or PH >= 0.86) else 2
	var th := 3 if (PH >= 0.88 or PH < 0.36) else 2
	var iu := 6 if (PH < 0.08 or PH >= 0.58) else 5
	var rec := 12 - (1 if (PH >= 0.03 and PH < 0.16) else 0) - (1 if (PH >= 0.06 and PH < 0.34) else 0)
	var qn := 2 if (PH < 0.04 or PH >= 0.51) else 1
	var mg := 4 if (PH >= 0.09 and PH < 0.9) else 3
	status_board(M.part(S, 1), 7.45, 9.7, [[4, tri], [4, res], [3, th], [6, iu], [12, rec], [2, qn], [1, 1], [9, mg]])
	oxygen_plant(S)
	_labels_hosp()


## Medical oxygen plant in the strip west of the main lift: a compressor, two adsorber towers that take turns (the
## lit valve lamp shows which one is making oxygen while the other purges), a receiver tank and a riser to the gas main.
static func oxygen_plant(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 0.2, 0.9, 0.35, 0.95, 0.0, 0.9, Color8(120, 136, 150))   # compressor skid
	for k in 4:
		ln(pt, Vector3(0.91, 0.42 + k * 0.13, 0.2), Vector3(0.91, 0.42 + k * 0.13, 0.75), STEEL_D, Vector3(1, 0, 0))
	var fa := TAU * PH * 8.0
	var fc := Vector3(0.905, 0.65, 0.55)
	for k in 2:
		var a := fa + PI * k
		ln(pt, fc, fc + Vector3(0.0, cos(a) * 0.12, sin(a) * 0.12), STEEL_L, Vector3(1, 0, 0))
	var on_a := fposmod(PH * 4.0, 1.0) < 0.5
	for i in 2:
		var y := 1.25 + i * 0.42
		cz(pt, 0.55, y, 0.0, 0.08, 0.2, STEEL_D, 8)
		cz(pt, 0.55, y, 0.08, 2.4, 0.15, Color8(214, 220, 222), 10, 0.12)
		bx(pt, 0.62, 0.72, y - 0.05, y + 0.05, 2.0, 2.12, Color8(70, 190, 90) if (on_a == (i == 0)) else Color8(60, 70, 66))
		rod(pt, Vector3(0.55, y, 2.4), Vector3(0.55, y, 2.7), 0.025, STEEL)
	rod(pt, Vector3(0.55, 1.25, 2.7), Vector3(0.55, 2.45, 2.7), 0.025, STEEL)
	cz(pt, 0.55, 2.3, 0.0, 1.9, 0.16, Color8(236, 238, 236), 10, 0.14)   # receiver (oxygen white)
	bx(pt, 0.7, 0.74, 2.2, 2.36, 1.2, 1.36, Color8(30, 40, 40))
	ln(pt, Vector3(0.745, 2.28, 1.28), Vector3(0.745, 2.24 + 0.08 * (0.5 + 0.5 * osc(4.0)), 1.34), Color8(255, 120, 90), Vector3(1, 0, 0))
	rod(pt, Vector3(0.55, 2.3, 1.9), Vector3(0.55, 2.3, 4.6), 0.03, Color8(236, 238, 236))
	rod(pt, Vector3(0.55, 2.3, 4.6), Vector3(0.12, 2.3, 4.6), 0.03, Color8(236, 238, 236))
	rod(pt, Vector3(0.55, 0.65, 0.9), Vector3(0.55, 1.25, 0.3), 0.025, STEEL)


static func _labels_hosp() -> void:
	mark(1, 4.0, 11.0, 3.6, "CASUALTY LIFT A - RED TAGS COME DOWN FROM THE SERAPH FLIGHT FLOOR - CAR ON FOUR GUIDE RAILS")
	mark(2, 6.0, 11.0, 3.6, "CASUALTY LIFT B - YELLOW TAGS AND SEALED ISOLATION PODS - THE CAR RISES INTO ITS TRUNK")
	mark(3, 9.0, 11.8, 1.4, "TRIAGE - FOUR ASSESSMENT BAYS - THE TAG SCANNER DESK SETS RED YELLOW GREEN OR BLACK")
	mark(4, 8.15, 9.7, 2.9, "WARD STATUS BOARD - ONE ROW PER WARD - A LAMP PER BED - GREEN FREE - RED TAKEN")
	mark(5, 12.5, 11.7, 1.6, "RESUSCITATION - FOUR BAYS - EACH WITH MONITOR - VENTILATOR - INFUSION STAND - CRASH CART")
	mark(6, 17.4, 11.75, 1.8, "INTENSIVE CARE - SIX BEDS ON VENTILATORS - THE NURSE STATION REPEATS EVERY MONITOR")
	mark(7, 9.4, 2.1, 3.0, "OPERATING THEATRES (3) - TABLE UNDER A LAMP ARM - ANAESTHESIA MACHINE - SCRUB SINK AT THE DOOR")
	mark(8, 12.6, 2.1, 3.0, "SURGICAL ROBOT - FOUR ARMS ON ONE BOOM OVER THE TABLE - DRIVEN FROM THE SURGEON CONSOLE")
	mark(9, 11.6, 3.6, 1.6, "SURGEON CONSOLE AND VISION CART - A UV ROBOT CLEANS EACH THEATRE BETWEEN CASES")
	mark(10, 5.55, 2.4, 2.4, "BLOOD BANK - COLD FRIDGES - A ROBOT ARM FILLS THEM FROM THE PALLET")
	mark(11, 6.7, 3.8, 3.0, "PHARMACY - PICKING ROBOT RUNS ON A RAIL ALONG THE DRUG SHELVES - CHUTE TO THE WARD HATCH")
	mark(12, 6.0, 0.0, 4.9, "SERVICES LIFT - BLOOD MEDICINE AND SUPPLIES FROM THE MEDICINE PLANT - A ROBOT CART BRINGS THE PALLET")
	mark(13, 18.8, 1.3, 2.6, "QUARANTINE - SEALED GLASS ROOM - TWO BEDS - OWN FILTER UNIT KEEPS IT BELOW HALL PRESSURE")
	mark(14, 18.35, 3.65, 2.9, "DECONTAMINATION AIRLOCK - TWO SLIDING GLASS DOORS - A MIST SHOWER BETWEEN THEM")
	mark(15, 9.2, 5.95, 1.4, "RECOVERY WARD - SIX RECOVERY BEDS - POST-OPERATION AND YELLOW-TAG PATIENTS")
	mark(16, 11.2, 8.45, 2.0, "MASS-CASUALTY MODE - RED-BORDERED BEDS BECOME RESUS BEDS - MONITOR ARM FOLDS DOWN - CRASH CART DOCKED")
	mark(17, 19.2, 5.8, 2.3, "LIMB PRINTER - THE PRINT HEAD RUNS ON A GANTRY - SOCKETS PRINTED TO THE LIMB SCAN")
	mark(18, 15.8, 5.5, 2.4, "LIMB RACK AND SCANNER - A RING TURNS ROUND THE RESIDUAL LIMB")
	mark(19, 15.85, 7.1, 1.5, "FITTING CHAIR - A TECHNICIAN FITS THE NEW LEG")
	mark(20, 18.0, 8.3, 1.3, "WALKING RAIL - THE SOLDIER TRIES HIS NEW LEG BESIDE A PHYSIO")
	mark(21, 0.6, 7.0, 2.4, "MORGUE - COLD DRAWERS SLIDE OUT ON RUNNERS - BLACK TAGS COME IN UNDER A SHEET")
	mark(22, 1.6, 13.1, 2.2, "NURSE AND WARD CONTROL BOOTH")
	mark(23, 3.0, 3.0, 0.6, "MAIN LIFT - RECOVERED TROOPS WALK THE GREEN LINE ONTO THE DECK AND RIDE IT DOWN BACK TO DUTY")
	mark(24, 0.55, 1.5, 2.9, "OXYGEN PLANT - COMPRESSOR - TWO ADSORBER TOWERS TAKE TURNS - RECEIVER FEEDS THE MEDICAL GAS MAIN")


static func _shell(S: Array) -> void:
	wall_services(S, [[5, 7]], [], false)
	door(S, "n", 5.0, 7.0, float(trk([[0.08, 0.0], [0.2, 1.0], [0.88, 1.0], [1.0, 0.0]])), 4.5, Color8(206, 210, 204), RED)
	lift_frame(S, LIFT_A)
	lift_frame(S, LIFT_B)
	var pt := M.part(S, 1)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(0, 1, 0))
	# blood bank and pharmacy
	wally(pt, 5.3, 0.3, 4.4)
	wallx(pt, 4.4, 5.3, 7.7, [[5.5, 6.3]])
	# theatres (glass above the low walls), doors on the corridor side
	for xw in [7.7, 11.1, 14.5]:
		wally(pt, xw, 0.3, 4.4, [], 2.7)
	wallx(pt, 4.4, 7.7, 17.5, [[8.9, 9.6], [11.8, 12.5], [15.3, 16.0]], 2.7)
	# quarantine: sealed glass room, airlock in the south strip
	wally(pt, 17.55, 0.3, 4.4, [], 2.9)
	wally(pt, 19.95, 0.3, 4.4, [], 2.9)
	wallx(pt, 2.9, 17.55, 19.95, [[17.9, 18.8]], 2.9)
	wallx(pt, 4.4, 17.55, 19.95, [[17.9, 18.8]], 2.9)
	wally(pt, 17.9, 2.9, 4.4, [], 2.9)
	wally(pt, 18.8, 2.9, 4.4, [], 2.9)
	# recovery ward and prosthetics
	wallx(pt, 5.2, 5.2, 13.6, [[5.45, 6.0], [12.6, 13.2]])
	wally(pt, 5.2, 5.2, 9.1, [[6.85, 7.6]])
	wally(pt, 13.6, 5.2, 9.1, [[6.85, 7.6]])
	wallx(pt, 9.1, 5.2, 13.6, [[6.3, 8.05]])
	wallx(pt, 5.2, 14.6, 19.95)
	wally(pt, 14.6, 5.2, 9.1, [[7.4, 8.2]])
	wallx(pt, 9.1, 14.6, 19.95, [[15.6, 16.3]])
	# lower wards
	wallx(pt, 9.6, 7.3, 10.5, [[9.0, 10.0]])
	wally(pt, 7.3, 9.6, 13.8, [[12.5, 13.45]])
	wally(pt, 10.5, 9.6, 13.8, [[11.2, 12.2]])
	wallx(pt, 9.6, 10.5, 14.7, [[13.85, 14.5]])
	wally(pt, 14.7, 9.6, 13.8, [], 2.4)
	wallx(pt, 9.6, 14.7, 19.95, [[15.1, 15.8]], 2.4)
	# morgue
	wally(pt, 3.0, 5.3, 8.7, [[6.55, 7.45]])
	wallx(pt, 5.3, 0.3, 3.0)
	wallx(pt, 8.7, 0.3, 3.0)


# ================================================================== north band: theatres, blood bank, pharmacy, quarantine
## Operating theatre between x0 and x1 (y 0.3..4.4): table along y under a lamp arm, a surgical robot (patient cart,
## one boom, four arms over the table), surgeon console, vision cart, anaesthesia machine, scrub sink at the door.
## busy 0..1: a patient on the table and the robot arms working (0 = arms parked high).
static func theatre(S: Array, x0: float, x1: float, door_x: float, busy: float, ph0: float) -> void:
	var pt := M.part(S, 1)
	var xc := (x0 + x1) * 0.5
	var yc := 2.1
	# operating table: pedestal, top, arm boards
	bx(pt, xc - 0.06, xc + 0.06, yc - 0.15, yc + 0.15, 0.0, 0.75, STEEL)
	bx(pt, xc - 0.12, xc + 0.12, yc - 0.3, yc + 0.3, 0.0, 0.08, STEEL_D)
	bx(pt, xc - 0.08, xc + 0.08, yc - 0.3, yc + 0.3, 0.75, 0.95, Color8(70, 96, 104))
	bx(pt, xc - 0.22, xc + 0.22, yc - 0.12, yc - 0.08, 0.85, 0.9, Color8(70, 96, 104))
	if busy > 0.5:
		var T2 := M.sub(_T, w(Vector3(xc, yc, 0.0)), -PI * 0.5)
		patient(pt, T2, 0.95, Color(0, 0, 0, 0), 0.0, Color8(70, 140, 150))
	# ceiling lamp on a floor column by the west wall, arm out over the table
	var lx := x0 + 0.25
	cz(pt, lx, 0.7, 0.0, 3.0, 0.07, STEEL_L, 8)
	cz(pt, lx, 0.7, 0.0, 0.1, 0.16, STEEL_D, 8)
	rod(pt, Vector3(lx, 0.7, 2.95), Vector3(xc - 0.1, yc - 0.3, 2.85), 0.04, STEEL_L)
	rod(pt, Vector3(xc - 0.1, yc - 0.3, 2.85), Vector3(xc, yc - 0.05, 2.45), 0.035, STEEL_L)
	cz(pt, xc, yc - 0.05, 2.3, 2.45, 0.16, WHITE, 12, 0.08)
	if busy > 0.5:
		glow(pt, Vector3(xc, yc, 1.0), 1.6, Color(0.95, 1.0, 1.0, 0.25))
	# surgical robot patient cart: base on castors east of the table, column, boom over the table, four arms
	var rx := xc + 0.85
	bx(pt, rx - 0.2, rx + 0.2, yc - 0.25, yc + 0.25, 0.05, 0.6, WHITE)
	for p in [Vector2(rx - 0.17, yc - 0.22), Vector2(rx + 0.17, yc - 0.22), Vector2(rx - 0.17, yc + 0.22), Vector2(rx + 0.17, yc + 0.22)]:
		bx(pt, p.x - 0.03, p.x + 0.03, p.y - 0.03, p.y + 0.03, 0.0, 0.07, HAZ_K)
	cz(pt, rx, yc, 0.6, 2.7, 0.08, WHITE, 8)
	beam(pt, Vector3(rx, yc, 2.7), Vector3(xc + 0.15, yc, 2.7), 0.3, 0.3, WHITE)
	bx(pt, xc + 0.05, xc + 0.25, yc - 0.45, yc + 0.45, 2.55, 2.75, Color8(176, 182, 180))   # boom head (orienting platform)
	for i in 4:
		var by := yc - 0.36 + i * 0.24
		var mv := osc(4.0, ph0 + i * 0.23) * busy
		var top := Vector3(xc + 0.15, by, 2.55)
		var elb := Vector3(xc + 0.42 + 0.05 * mv, by + 0.05 * (i - 1.5), 2.0 + 0.12 * mv)
		var tip := Vector3(xc + 0.05 + 0.03 * mv, yc - 0.1 + (by - yc) * 0.35, lerpf(1.9, 1.15 + 0.06 * mv, busy))
		beam(pt, top, elb, 0.14, 0.14, WHITE)
		beam(pt, elb, tip + Vector3(0.05, 0, 0.35), 0.11, 0.11, WHITE)
		rod(pt, tip + Vector3(0.05, 0, 0.35), tip, 0.02, STEEL_D)
		bx(pt, elb.x - 0.04, elb.x + 0.04, elb.y - 0.04, elb.y + 0.04, elb.z - 0.08, elb.z + 0.08, Color8(90, 150, 200))
	# surgeon console (separate, by the door) and vision cart with its screen
	var cx := x0 + 0.5
	bx(pt, cx - 0.22, cx + 0.22, 3.45, 3.8, 0.0, 0.95, Color8(70, 78, 84))
	bx(pt, cx - 0.2, cx + 0.2, 3.45, 3.62, 0.95, 1.45, Color8(56, 62, 66))
	bx(pt, cx - 0.12, cx + 0.12, 3.6, 3.68, 1.25, 1.38, Color8(20, 24, 26))
	var vx := x1 - 0.35
	bx(pt, vx - 0.18, vx + 0.18, 3.45, 3.75, 0.0, 1.3, WHITE)
	bx(pt, vx - 0.2, vx + 0.2, 3.58, 3.64, 1.4, 1.95, GUN)
	pg(pt, [Vector3(vx - 0.18, 3.645, 1.43), Vector3(vx + 0.18, 3.645, 1.43), Vector3(vx + 0.18, 3.645, 1.92), Vector3(vx - 0.18, 3.645, 1.92)],
		Color8(200, 110, 110).lerp(Color8(230, 140, 130), 0.5 + 0.5 * osc(8.0, ph0)) if busy > 0.5 else Color8(40, 60, 70), Vector3(0, 1, 0))
	# anaesthesia machine at the head of the table: cart, monitor, bellows that rise and fall, gas bottles
	var ax := xc - 0.55
	bx(pt, ax - 0.2, ax + 0.2, 0.75, 1.05, 0.0, 1.1, Color8(176, 184, 186))
	bx(pt, ax - 0.2, ax + 0.2, 0.75, 1.05, 1.1, 1.14, STEEL)
	var bh := 0.35 + (0.2 * (0.5 + 0.5 * osc(10.0)) if busy > 0.5 else 0.0)
	cz(pt, ax - 0.08, 1.0, 1.14, 1.14 + bh, 0.05, Color8(120, 170, 200), 8)
	monitor(pt, ax + 0.1, 0.95, 1.5, false, true)
	for k in 3:
		cz(pt, ax - 0.25 - k * 0.07, 0.8, 0.0, 1.0, 0.035, [Color8(80, 150, 90), WHITE, BLUE][k], 6)
	rod(pt, Vector3(ax, 1.05, 1.0), Vector3(xc, yc - 0.5, 1.05), 0.015, Color8(120, 170, 200))
	# scrub sink just inside the door, and an instrument trolley
	bx(pt, door_x - 0.75, door_x - 0.2, 4.15, 4.35, 0.0, 0.95, STEEL_L)
	bx(pt, door_x - 0.72, door_x - 0.23, 4.15, 4.3, 0.95, 1.0, STEEL)
	for k in 2:
		rod(pt, Vector3(door_x - 0.6 + k * 0.25, 4.33, 1.0), Vector3(door_x - 0.6 + k * 0.25, 4.25, 1.35), 0.015, STEEL_L)
	bx(pt, xc - 0.5, xc - 0.3, yc + 0.45, yc + 0.75, 0.85, 0.9, STEEL_L)
	rod(pt, Vector3(xc - 0.4, yc + 0.6, 0.0), Vector3(xc - 0.4, yc + 0.6, 0.85), 0.02, STEEL)
	# crew: surgeon at the console, bedside assistant, anaesthetist
	fig(S, SURG, cx, 3.95, 6, "act_0" if busy > 0.5 else "idle")
	if busy > 0.5:
		fig(S, SURG, xc - 0.35, yc + 0.2, 0, "act_%d" % (int(PH * 16.0 + ph0 * 4.0) % 2))
	fig(S, SURG, ax + 0.05, 1.35, 1, "idle")


## Blood bank and pharmacy (x 5.3..7.7, y 0.3..4.4) in front of the services lift door.
static func blood_pharmacy(S: Array) -> void:
	var pt := M.part(S, 1)
	# blood fridges along the west partition, glass fronts facing the room, bags on the shelves
	for i in 3:
		var y0 := 1.6 + i * 0.85
		bx(pt, 5.35, 5.75, y0, y0 + 0.8, 0.0, 2.1, Color8(214, 218, 214))
		pg(pt, [Vector3(5.755, y0 + 0.05, 0.2), Vector3(5.755, y0 + 0.75, 0.2), Vector3(5.755, y0 + 0.75, 1.95), Vector3(5.755, y0 + 0.05, 1.95)],
			Color8(40, 56, 66), Vector3(1, 0, 0))
		for sh in 4:
			var z := 0.35 + sh * 0.4
			for k in 5:
				var yy := y0 + 0.1 + k * 0.13
				ln(pt, Vector3(5.76, yy, z), Vector3(5.76, yy + 0.08, z), Color8(170, 30, 36) if (sh + k + i) % 4 != 0 else Color8(220, 200, 90), Vector3(1, 0, 0))
				ln(pt, Vector3(5.76, yy, z + 0.06), Vector3(5.76, yy + 0.08, z + 0.06), Color8(150, 24, 30), Vector3(1, 0, 0))
		bx(pt, 5.72, 5.76, y0 + 0.3, y0 + 0.5, 2.0, 2.06, Color8(70, 190, 230))   # temperature lamp
	# plasma thawer / blood warmer bench
	bx(pt, 5.4, 6.0, 0.45, 0.85, 0.0, 0.95, STEEL_L)
	cz(pt, 5.7, 0.65, 0.95, 1.2, 0.12, Color8(120, 170, 200), 8)
	# drug shelving (pharmacy) with a dispensing robot: a mast that runs on a floor rail along the shelves and a gripper
	# carriage that rides up and down the mast; picks drop into a chute to the hatch on the corridor
	rack(pt, 5.9, 7.5, 3.3, 3.6, 2.6, [WHITE, MINT, Color8(200, 80, 70), Color8(120, 150, 210)], 5)
	bx(pt, 5.9, 7.5, 3.78, 3.86, 0.0, 0.05, YEL)
	bx(pt, 5.9, 7.5, 3.78, 3.86, 2.75, 2.82, STEEL)
	for xr in [5.9, 7.46]:
		bx(pt, xr, xr + 0.04, 3.78, 3.86, 0.0, 2.8, STEEL)
	var mx := 6.7 + 0.65 * osc(3.0)
	var mz := 1.4 + 0.95 * osc(5.0, 0.2)
	bx(pt, mx - 0.05, mx + 0.05, 3.76, 3.88, 0.05, 2.75, ORANGE)
	bx(pt, mx - 0.12, mx + 0.12, 3.66, 3.9, mz - 0.1, mz + 0.12, ORANGE.darkened(0.2))
	bx(pt, mx - 0.06, mx + 0.06, 3.62, 3.68, mz - 0.04, mz + 0.06, STEEL_L)
	if osc(5.0, 0.2) < 0.0:
		bx(pt, mx - 0.05, mx + 0.05, 3.7, 3.8, mz + 0.12, mz + 0.22, WHITE)
	bx(pt, 7.1, 7.45, 3.95, 4.3, 0.0, 1.0, Color8(190, 196, 192))   # chute to the hatch
	bx(pt, 6.6, 7.6, 4.45, 4.7, 0.0, 1.0, Color8(190, 196, 192))   # hatch counter on the corridor
	bx(pt, 6.75, 7.05, 4.5, 4.65, 1.0, 1.15, Color8(60, 140, 200))   # a tote waiting for the ward runner
	fig(S, NURSE, 6.4, 4.05, 2, "act_%d" % (int(PH * 8.0) % 2))


## Quarantine (x 17.55..19.95, y 0.3..4.4): sealed glass room, two beds, own filter unit; airlock x 17.9..18.8.
static func quarantine(S: Array, q1_occ: bool, q1_sit: float) -> void:
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	pg(gm, [Vector3(17.6, 0.3, 0.0), Vector3(19.95, 0.3, 0.0), Vector3(19.95, 2.9, 0.0), Vector3(17.6, 2.9, 0.0)], Color(0.6, 0.15, 0.12, 0.12))
	bed(S, 19.35, 1.3, -PI * 0.5, q1_occ, TAG_R, q1_sit)
	bed(S, 18.15, 1.3, -PI * 0.5, true, TAG_R, 0.3)
	for bxp in [18.15, 19.35]:
		monitor(pt, bxp + 0.32, 0.75, 1.7)
		cabinet(pt, bxp - 0.45, bxp - 0.22, 0.45, 0.65, 1.1, Color8(176, 184, 186))
	# filter unit: HEPA box with a fan, a riser duct up to the extract main along the north wall
	bx(pt, 18.95, 19.85, 3.05, 4.3, 0.0, 2.2, Color8(170, 176, 172))
	for k in 6:
		ln(pt, Vector3(19.0, 4.305, 0.4 + k * 0.25), Vector3(19.8, 4.305, 0.4 + k * 0.25), STEEL_D, Vector3(0, 1, 0))
	var fa := TAU * PH * 6.0
	var fc := Vector3(19.4, 4.31, 1.85)
	for k in 3:
		var a := fa + TAU * k / 3.0
		ln(pt, fc, fc + Vector3(cos(a) * 0.12, 0.0, sin(a) * 0.3), STEEL_L, Vector3(0, 1, 0))
	cz(pt, 19.4, 3.6, 2.2, 6.3, 0.12, Color8(170, 176, 172), 8)
	rod(pt, Vector3(19.4, 3.6, 6.25), Vector3(19.4, 0.15, 6.25), 0.12, Color8(170, 176, 172))
	bx(pt, 19.0, 19.3, 4.3, 4.34, 1.3, 1.6, Color8(30, 40, 40))   # pressure gauge: room held below the hall
	ln(pt, Vector3(19.15, 4.345, 1.45), Vector3(19.2, 4.345, 1.55), Color8(255, 120, 90), Vector3(0, 1, 0))
	fig(S, HAZ, 18.75, 1.6, 3, "act_%d" % (int(PH * 8.0) % 2))


# ================================================================== bedside kit
static func vent(pt: Dictionary, x: float, y: float, on := true) -> void:
	bx(pt, x - 0.1, x + 0.1, y - 0.08, y + 0.08, 0.0, 1.0, Color8(186, 194, 196))
	pg(pt, [Vector3(x - 0.08, y + 0.085, 0.75), Vector3(x + 0.08, y + 0.085, 0.75), Vector3(x + 0.08, y + 0.085, 0.95), Vector3(x - 0.08, y + 0.085, 0.95)],
		SCREEN if on else Color8(40, 60, 60), Vector3(0, 1, 0))
	var bh := 0.2 + (0.18 * (0.5 + 0.5 * osc(12.0, x * 0.3)) if on else 0.0)
	cz(pt, x + 0.04, y, 1.0, 1.0 + bh, 0.04, Color8(120, 170, 200), 6)
	for k in 2:
		cz(pt, x - 0.06 + k * 0.05, y + 0.12, 0.05, 0.4, 0.03, HAZ_K, 6)


static func drip(pt: Dictionary, x: float, y: float) -> void:
	rod(pt, Vector3(x, y, 0.0), Vector3(x, y, 2.0), 0.02, STEEL_L)
	for d in [-0.06, 0.06]:
		bx(pt, x + d - 0.025, x + d + 0.025, y - 0.01, y + 0.01, 1.6, 1.85, Color8(220, 230, 236))
	bx(pt, x - 0.04, x + 0.04, y - 0.03, y + 0.03, 1.1, 1.3, Color8(210, 214, 210))   # infusion pump
	cz(pt, x, y, 0.0, 0.05, 0.08, STEEL_D, 5)


static func crash_cart(pt: Dictionary, x: float, y: float) -> void:
	bx(pt, x - 0.08, x + 0.08, y - 0.06, y + 0.06, 0.08, 0.95, CART_R)
	for k in 4:
		ln(pt, Vector3(x - 0.07, y + 0.061, 0.25 + k * 0.18), Vector3(x + 0.07, y + 0.061, 0.25 + k * 0.18), Color8(120, 24, 24), Vector3(0, 1, 0))
	bx(pt, x - 0.05, x + 0.05, y - 0.04, y + 0.04, 0.95, 1.08, Color8(70, 74, 74))   # defibrillator
	pg(pt, [Vector3(x - 0.04, y + 0.042, 0.98), Vector3(x + 0.04, y + 0.042, 0.98), Vector3(x + 0.04, y + 0.042, 1.06), Vector3(x - 0.04, y + 0.042, 1.06)], SCREEN, Vector3(0, 1, 0))
	bx(pt, x - 0.08, x + 0.08, y - 0.06, y + 0.06, 0.0, 0.08, HAZ_K)


## Ward status board (triage): one row per ward, a lamp per bed - green free, red taken. Counts follow the relay.
static func status_board(pt: Dictionary, x0: float, y: float, rows: Array) -> void:
	var x1 := x0 + 1.4
	bx(pt, x0, x1, y - 0.03, y + 0.03, 0.0, 2.7, Color8(40, 46, 50))
	for r in rows.size():
		var z := 2.5 - r * 0.17
		var cap := int(rows[r][0])
		var used := int(rows[r][1])
		ln(pt, Vector3(x0 + 0.05, y + 0.035, z), Vector3(x0 + 0.22, y + 0.035, z), Color8(200, 200, 190), Vector3(0, 1, 0))
		for i in cap:
			var xx := x0 + 0.28 + i * 0.09
			ln(pt, Vector3(xx, y + 0.035, z), Vector3(xx + 0.05, y + 0.035, z), Color8(220, 60, 50) if i < used else Color8(80, 220, 110), Vector3(0, 1, 0))


# ================================================================== the lower wards
static func triage(S: Array, t_scan: float) -> void:
	var pt := M.part(S, 1)
	for b in [[9.75, 12.95, TAG_Y], [8.15, 10.6, TAG_G], [9.75, 10.6, TAG_R]]:
		stretcher(S, b[0], b[1], 0.0, 1, b[2])
		monitor(pt, b[0] + 0.55, b[1] - 0.3, 1.6)
	monitor(pt, 8.7, 12.65, 1.6)
	# tag scanner desk with its screen; the nurse scans the new arrival's tag
	bx(pt, 7.4, 7.75, 11.4, 12.3, 0.0, 1.0, Color8(186, 194, 190))
	bx(pt, 7.42, 7.5, 11.6, 12.1, 1.0, 1.45, GUN)
	pg(pt, [Vector3(7.505, 11.63, 1.05), Vector3(7.505, 12.07, 1.05), Vector3(7.505, 12.07, 1.42), Vector3(7.505, 11.63, 1.42)],
		TAG_R.lerp(SCREEN, 0.3) if t_scan > 0.5 else SCREEN, Vector3(1, 0, 0))
	fig(S, NURSE, 8.0, 12.55, 1, "act_%d" % (int(PH * 16.0) % 2) if t_scan > 0.05 and t_scan < 0.95 else "idle")
	fig(S, MEDIC, 9.4, 10.95, 2, "act_1")
	fig(S, NURSE, 10.15, 12.6, 3, "idle")


static func resus(S: Array) -> void:
	var pt := M.part(S, 1)
	for b in [[11.55, 10.45, true], [13.35, 10.45, false], [11.55, 13.0, true], [13.35, 13.0, true]]:
		var x: float = b[0]
		var y: float = b[1]
		var n := y < 12.0
		var ey := 10.02 if n else 13.43
		monitor(pt, x + 0.3, ey, 1.75, false, true)
		vent(pt, x - 0.15, ey)
		drip(pt, x + 0.65, ey + (0.1 if n else -0.1))
		crash_cart(pt, x - 0.25 + (0.0 if n else 0.0), y + (0.42 if n else -0.42))
		if b[2]:
			stretcher(S, x, y, 0.0, 1, TAG_R)
			fig(S, MEDIC, x + 0.2, y + (0.4 if n else -0.4), 6 if n else 2, "act_%d" % (int(PH * 16.0 + x) % 2))
	# mobile X-ray on its castors, and an ultrasound cart
	bx(pt, 14.0, 14.4, 11.6, 12.0, 0.0, 1.2, Color8(214, 216, 210))
	rod(pt, Vector3(14.2, 11.8, 1.2), Vector3(14.2, 11.8, 2.1), 0.05, Color8(214, 216, 210))
	rod(pt, Vector3(14.2, 11.8, 2.05), Vector3(13.8, 11.8, 1.9), 0.04, Color8(214, 216, 210))
	bx(pt, 13.62, 13.85, 11.7, 11.9, 1.7, 1.95, Color8(180, 184, 180))
	bx(pt, 10.8, 11.0, 11.4, 11.6, 0.0, 1.1, Color8(200, 204, 200))
	monitor(pt, 10.9, 11.5, 1.2)


static func icu(S: Array, i_occ: bool) -> void:
	var pt := M.part(S, 1)
	var k := 0
	for row in [[10.45, -PI * 0.5, 10.0], [12.95, PI * 0.5, 13.4]]:
		for x in [16.0, 17.4, 18.8]:
			var occ: bool = i_occ if k == 0 else true
			bed(S, x, row[0], row[1], occ, TAG_R, 0.15 if k % 2 == 1 else 0.0)
			monitor(pt, x + 0.35, row[2], 1.8, false, occ)
			vent(pt, x - 0.38, row[2], occ and k != 4)
			drip(pt, x + 0.38, row[2] + (0.25 if k < 3 else -0.25))
			k += 1
	# central nurse station: desk island, screens repeating every bedside monitor
	bx(pt, 16.6, 18.2, 11.55, 11.95, 0.0, 1.05, Color8(186, 194, 190))
	for i in 4:
		var xx := 16.75 + i * 0.38
		bx(pt, xx, xx + 0.28, 11.68, 11.74, 1.1, 1.4, GUN)
		pg(pt, [Vector3(xx + 0.02, 11.745, 1.13), Vector3(xx + 0.26, 11.745, 1.13), Vector3(xx + 0.26, 11.745, 1.37), Vector3(xx + 0.02, 11.745, 1.37)], SCREEN, Vector3(0, 1, 0))
	fig(S, NURSE, 17.2, 12.15, 6, "act_0")
	fig(S, NURSE, 18.6, 11.3, 2, "act_%d" % (int(PH * 8.0) % 2))
	var t := float(trk([[0.0, 0.0], [0.45, 1.0], [0.55, 1.0], [1.0, 0.0]]))
	walk(S, NURSE, [Vector2(15.6, 11.35), Vector2(19.4, 11.35)], t)


## Recovery ward (x 5.2..13.6, y 5.2..9.1): north row of six recovery beds; south row of six red-bordered mass-casualty
## beds, each with a fold-down monitor arm on a bed-head column and a crash cart docked beside it (answer 13).
static func recovery(S: Array, rc: int, rc_sit: float, ry: int, ry_sit: float) -> void:
	var pt := M.part(S, 1)
	var xs := [6.0, 7.3, 8.6, 9.9, 11.2, 12.5]
	for i in 6:
		var x: float = xs[i]
		bed(S, x, 5.95, -PI * 0.5, i != 2, TAG_Y if i % 2 == 0 else TAG_G, [0.0, 0.6, 0.0, 0.3, 0.0, 0.6][i])
		cabinet(pt, x + 0.33, x + 0.55, 5.4, 5.62, 0.9, Color8(176, 184, 186))
		drip(pt, x - 0.38, 5.55)
	for i in 6:
		var x: float = xs[i]
		var conv := i >= 3
		var occ := true
		var sit := 0.0
		var tag := TAG_R if conv else TAG_Y
		if i == 0:
			occ = ry > 0
			sit = ry_sit
		elif i == 1:
			occ = rc > 0
			sit = rc_sit
			tag = TAG_R
		bed(S, x, 8.45, PI * 0.5, occ, tag, sit)
		# bed-head column with the fold-down monitor arm (down and lit when converted)
		var cx := x + 0.3
		bx(pt, cx - 0.05, cx + 0.05, 8.88, 8.98, 0.0, 2.3, Color8(186, 194, 196))
		bx(pt, cx - 0.06, cx + 0.06, 8.86, 8.99, 1.0, 1.25, Color8(90, 160, 110))   # gas outlets
		var tip := Vector3(x + 0.05, 8.55, 1.55) if conv else Vector3(cx, 8.9, 3.0)
		rod(pt, Vector3(cx, 8.9, 2.25), tip, 0.03, STEEL_L)
		bx(pt, tip.x - 0.09, tip.x + 0.09, tip.y - 0.03, tip.y + 0.03, tip.z - 0.2, tip.z + 0.05, GUN)
		if conv:
			monitor(pt, x - 0.35, 8.05, 1.5, false, true)
			vent(pt, x + 0.42, 8.25)
			fig(S, MEDIC, x - 0.35, 8.55, 6, "act_%d" % (int(PH * 16.0 + i) % 2))
		crash_cart(pt, x - 0.3, 7.88)
	fig(S, NURSE, 10.5, 6.45, 1, "act_%d" % (int(PH * 8.0) % 2))
	var t := float(trk([[0.1, 0.0], [0.45, 1.0], [0.6, 1.0], [0.95, 0.0]]))
	walk(S, NURSE, [Vector2(6.6, 6.45), Vector2(9.2, 6.45)], t)


## Prosthetics bay (x 14.6..19.95, y 5.2..9.1): limb printer, limb rack, scanner, fitting chair, walking rail.
static func prosthetics(S: Array) -> void:
	var pt := M.part(S, 1)
	# limb printer: glass cabinet, a gantry print head that runs over the bed, a socket half printed
	bx(pt, 18.6, 19.8, 5.35, 6.25, 0.0, 0.9, Color8(176, 184, 186))
	for p in [Vector2(18.6, 5.35), Vector2(19.76, 5.35), Vector2(18.6, 6.21), Vector2(19.76, 6.21)]:
		bx(pt, p.x, p.x + 0.04, p.y, p.y + 0.04, 0.9, 2.1, STEEL)
	bx(pt, 18.6, 19.8, 5.35, 6.25, 2.05, 2.15, STEEL_D)
	var hx := 19.2 + 0.45 * osc(4.0)
	var hy := 5.8 + 0.3 * osc(3.0, 0.25)
	bx(pt, 18.64, 19.76, hy - 0.04, hy + 0.04, 1.75, 1.85, ORANGE)
	bx(pt, hx - 0.07, hx + 0.07, hy - 0.07, hy + 0.07, 1.45, 1.8, ORANGE.darkened(0.2))
	cz(pt, 19.0, 5.8, 0.9, 1.25, 0.1, Color8(220, 200, 170), 8)
	cz(pt, 19.4, 5.8, 0.9, 1.1, 0.06, Color8(220, 200, 170), 8)
	pg(pt, [Vector3(18.6, 6.25, 0.9), Vector3(19.8, 6.25, 0.9), Vector3(19.8, 6.25, 2.05), Vector3(18.6, 6.25, 2.05)], Color(0.6, 0.8, 0.85, 0.22), Vector3(0, 1, 0))
	pg(pt, [Vector3(19.8, 5.35, 0.9), Vector3(19.8, 6.25, 0.9), Vector3(19.8, 6.25, 2.05), Vector3(19.8, 5.35, 2.05)], Color(0.6, 0.8, 0.85, 0.22), Vector3(1, 0, 0))
	# rack of finished limbs: sockets, pylons and feet hung on two rails
	bx(pt, 15.0, 16.6, 5.4, 5.5, 0.0, 2.2, Color8(120, 130, 136))
	for r in 2:
		var z := 0.9 + r * 1.05
		bx(pt, 15.0, 16.6, 5.5, 5.58, z + 0.6, z + 0.66, STEEL)
		for i in 7:
			var xx := 15.12 + i * 0.21
			cz(pt, xx, 5.62, z + 0.32, z + 0.6, 0.05, Color8(210, 190, 160), 6)
			rod(pt, Vector3(xx, 5.62, z + 0.32), Vector3(xx, 5.62, z), 0.015, STEEL_L)
			bx(pt, xx - 0.03, xx + 0.06, 5.58, 5.66, z - 0.06, z, HAZ_K)
	# limb scanner: a ring that turns round the residual limb on a stand
	cz(pt, 17.3, 6.0, 0.0, 0.08, 0.25, STEEL_D, 10)
	rod(pt, Vector3(17.3, 6.0, 0.08), Vector3(17.3, 6.0, 0.6), 0.03, STEEL)
	var a := TAU * PH * 4.0
	var c := Vector3(17.3, 6.0, 0.85)
	for k in 8:
		var a0 := a + TAU * k / 8.0
		var a1 := a + TAU * (k + 1) / 8.0
		ln(pt, c + Vector3(cos(a0) * 0.08, sin(a0) * 0.08, 0.0), c + Vector3(cos(a1) * 0.08, sin(a1) * 0.08, 0.0), Color8(90, 200, 230) if k == 0 else STEEL_L)
	# fitting chair: a soldier sits with a new leg fitted; the technician kneels at it
	bx(pt, 15.6, 16.0, 6.9, 7.3, 0.0, 0.5, Color8(80, 110, 130))
	bx(pt, 15.6, 15.68, 6.9, 7.3, 0.5, 1.2, Color8(80, 110, 130))
	bx(pt, 15.68, 15.98, 6.98, 7.22, 0.5, 1.15, OLIVE)
	cz(pt, 15.82, 7.1, 1.15, 1.42, 0.06, SKIN, 8)
	bx(pt, 15.95, 16.25, 6.98, 7.08, 0.45, 0.55, OLIVE)
	rod(pt, Vector3(16.24, 7.17, 0.5), Vector3(16.3, 7.17, 0.05), 0.02, STEEL_L)
	bx(pt, 16.22, 16.36, 7.13, 7.21, 0.0, 0.06, HAZ_K)
	fig(S, NURSE, 16.55, 7.3, 5, "act_%d" % (int(PH * 8.0) % 2))
	bx(pt, 18.9, 19.8, 6.9, 7.4, 0.0, 0.95, STEEL_L)   # socket bench
	cz(pt, 19.2, 7.15, 0.95, 1.2, 0.06, Color8(210, 190, 160), 6)
	# walking rail: two bars; the soldier walks up and down on his new leg, a physio beside him
	for yy in [8.12, 8.48]:
		bx(pt, 16.6, 19.4, yy - 0.015, yy + 0.015, 0.92, 0.97, STEEL_L)
		for xx in [16.6, 18.0, 19.37]:
			bx(pt, xx, xx + 0.03, yy - 0.015, yy + 0.015, 0.0, 0.92, STEEL)
	var gm := M.part(S, -1)
	pg(gm, [Vector3(16.6, 8.15, 0.0), Vector3(19.4, 8.15, 0.0), Vector3(19.4, 8.45, 0.0), Vector3(16.6, 8.45, 0.0)], Color8(60, 90, 120))
	var t := float(trk([[0.0, 0.0], [0.47, 1.0], [0.5, 1.0], [0.97, 0.0]]))
	walk(S, TROOP, [Vector2(16.9, 8.3), Vector2(19.1, 8.3)] if PH < 0.5 else [Vector2(19.1, 8.3), Vector2(16.9, 8.3)], t if PH < 0.5 else 1.0 - t)
	var q := along([Vector2(16.9, 8.3), Vector2(19.1, 8.3)], t)
	fig(S, NURSE, (q.p as Vector2).x - 0.1, 8.75, 1 if PH < 0.5 else 5, "walk_%d" % (int(PH * 32.0) % 6))


## Morgue (x 0.3..3.0, y 5.3..8.7): a bank of cold drawers on the west wall (one slides out on its runners in the loop),
## a steel post-mortem table, body-bag shelf.
static func morgue(S: Array, drawer: float, body_in_tray: bool) -> void:
	var pt := M.part(S, 1)
	bx(pt, 0.3, 0.85, 5.6, 8.4, 0.0, 2.15, Color8(170, 178, 180))
	for c in 3:
		for r in 3:
			var y0 := 5.65 + c * 0.92
			var z0 := 0.12 + r * 0.68
			pg(pt, [Vector3(0.855, y0, z0), Vector3(0.855, y0 + 0.86, z0), Vector3(0.855, y0 + 0.86, z0 + 0.6), Vector3(0.855, y0, z0 + 0.6)],
				Color8(196, 202, 204), Vector3(1, 0, 0))
			ln(pt, Vector3(0.86, y0 + 0.3, z0 + 0.3), Vector3(0.86, y0 + 0.56, z0 + 0.3), STEEL_D, Vector3(1, 0, 0))
			bx(pt, 0.85, 0.87, y0 + 0.05, y0 + 0.15, z0 + 0.45, z0 + 0.55, Color8(80, 190, 220))
	# the moving drawer (column 2, middle tier): tray on runners, out to the trolley and back in
	var out := 0.85 + 0.62 * drawer
	if drawer > 0.02:
		bx(pt, 0.85, out, 6.58, 7.48, 0.8, 0.86, STEEL_L)
		bx(pt, out - 0.03, out, 6.58, 7.48, 0.8, 1.42, Color8(196, 202, 204))
		if body_in_tray:
			bx(pt, 0.9, out - 0.08, 6.82, 7.24, 0.86, 1.1, SHEET)
	bx(pt, 1.5, 2.3, 5.85, 6.15, 0.75, 0.85, STEEL_L)
	bx(pt, 1.85, 1.95, 5.95, 6.05, 0.0, 0.75, STEEL)
	rack(pt, 1.4, 2.6, 8.35, 8.6, 1.6, [Color8(30, 30, 30), Color8(40, 40, 44)], 3)


# ================================================================== the patient relay (timings in the table at the top)
const P_IR := [Vector2(15.45, 10.6), Vector2(15.45, 9.35), Vector2(14.05, 9.35), Vector2(14.05, 7.2), Vector2(7.75, 7.2), Vector2(7.75, 8.45)]
const P_RL := [Vector2(7.75, 8.45), Vector2(7.75, 9.35), Vector2(4.35, 9.35), Vector2(4.35, 11.0)]
const P_LT := [Vector2(4.35, 11.0), Vector2(4.35, 12.95), Vector2(8.15, 12.95)]
const P_TR := [Vector2(8.15, 12.95), Vector2(8.9, 12.95), Vector2(8.9, 11.7), Vector2(12.7, 11.7), Vector2(12.7, 10.45), Vector2(13.35, 10.45)]
const P_RT := [Vector2(13.35, 10.45), Vector2(14.05, 10.45), Vector2(14.05, 4.85), Vector2(12.15, 4.85), Vector2(12.15, 2.5)]
const P_TI := [Vector2(12.15, 2.5), Vector2(12.15, 4.85), Vector2(14.05, 4.85), Vector2(14.05, 9.35), Vector2(15.45, 9.35), Vector2(15.45, 10.6)]
const P_TRC := [Vector2(8.6, 12.5), Vector2(9.5, 11.8), Vector2(9.5, 9.35), Vector2(7.95, 9.35), Vector2(7.95, 8.9)]
const P_YB := [Vector2(5.6, 11.0), Vector2(5.6, 9.35), Vector2(6.65, 9.35), Vector2(6.65, 8.45)]
const P_FQ := [Vector2(6.4, 11.0), Vector2(6.4, 9.35), Vector2(14.4, 9.35), Vector2(14.4, 4.85), Vector2(18.35, 4.85), Vector2(18.35, 3.65)]
const P_AQ := [Vector2(18.35, 3.65), Vector2(18.35, 2.55), Vector2(18.85, 2.55), Vector2(18.85, 1.45)]
const P_M := [Vector2(3.6, 11.0), Vector2(3.6, 7.35), Vector2(1.9, 7.35)]
const P_ED := [Vector2(5.9, 10.4), Vector2(5.9, 9.35), Vector2(7.1, 9.35), Vector2(7.1, 7.65), Vector2(9.45, 7.65)]


static func _rev(pts: Array) -> Array:
	var o := pts.duplicate()
	o.reverse()
	return o


## Place a moving stretcher on a path: {p, yaw}; rev = pushed feet first (the head keeps its old heading).
static func on_path(pts: Array, t: float, rev := false) -> Dictionary:
	var q := along(pts, t)
	return {"p": q.p, "yaw": float(q.yaw) + (PI if rev else 0.0), "mv": t > 0.0 and t < 1.0}


## Two medics at the two ends of a stretcher, walking when it moves.
static func pair(S: Array, kit: Dictionary, g: Dictionary, z := 0.0, fwd := 1.0) -> void:
	if z > CEIL - 1.9:
		return
	var d := Vector2(cos(float(g.yaw)), sin(float(g.yaw)))
	var k := face_k(float(g.yaw) + (0.0 if fwd > 0.0 else PI))
	var fr := "walk_%d" % (int(PH * 64.0) % 6) if g.mv else "idle"
	for s in [-1.0, 1.0]:
		var p: Vector2 = (g.p as Vector2) + d * 0.42 * s
		fig(S, kit, p.x, p.y, k, fr, z)


static func g_draw(S: Array, g: Dictionary, kind: int, tag: Color, z := 0.0) -> void:
	if z > CEIL - 1.6:
		return
	stretcher(S, (g.p as Vector2).x, (g.p as Vector2).y, float(g.yaw), kind, tag, z)


static func relay(S: Array) -> void:
	var u := PH
	# G4: parked by ICU bed I -> recovery -> lift A (empty) -> (car) -> triage
	var g: Dictionary
	if u < 0.08:
		g = on_path(P_IR, 0.0)
		g_draw(S, g, 1 if u >= 0.06 else 0, TAG_R)
		pair(S, MEDIC, g)
	elif u < 0.36:
		g = on_path(P_IR, ss(0.08, 0.32, u))
		g_draw(S, g, 1 if u < 0.34 else 0, TAG_R)
		pair(S, MEDIC, g)
		_team_a(S, u)
	elif u < 0.55:
		g = on_path(P_RL, ss(0.36, 0.55, u))
		g_draw(S, g, 0, TAG_R)
		pair(S, MEDIC, g)
		var tb := ss(0.36, 0.62, u)
		_walk2(S, MEDIC, _rev(P_IR), tb)
	elif u < 0.88:
		var tb2 := ss(0.36, 0.62, u)
		_walk2(S, MEDIC, _rev(P_IR), tb2)
	else:
		_walk2(S, MEDIC, _rev(P_IR), 1.0)
	# G1: triage bay T -> resus bay R (team D)
	if u < 0.72:
		g = on_path(P_TR, 0.0)
		g_draw(S, g, 1, TAG_R if ss(0.02, 0.1, u) > 0.5 else TAG_W)
		_team_a(S, u)
	else:
		g = on_path(P_TR, ss(0.72, 0.86, u))
		g_draw(S, g, 1, TAG_R)
	_team_d(S, u, g)
	# G2: resus bay R -> theatre 2 (team C); P2 onto the table at .88
	if u < 0.68:
		g = on_path(P_RT, 0.0)
		g_draw(S, g, 1, TAG_R)
		fig(S, MEDIC, 13.55, 10.85, 6, "act_%d" % (int(PH * 16.0) % 2))
	else:
		g = on_path(P_RT, ss(0.68, 0.86, u))
		g_draw(S, g, 1 if u < 0.88 else 0, TAG_R)
		pair(S, MEDIC, g)
	# G3: parked in theatre 2 -> ICU bed I (team C, feet first out of the theatre)
	if u < 0.36:
		g = on_path(P_TI, 0.0, true)
		g_draw(S, g, 1 if u >= 0.34 else 0, TAG_R)
		pair(S, MEDIC, g)
	elif u < 0.58:
		g = on_path(P_TI, ss(0.36, 0.56, u), true)
		g_draw(S, g, 1, TAG_R)
		pair(S, MEDIC, g, 0.0, -1.0)
	else:
		g = on_path(P_TI, 1.0, true)
		g_draw(S, g, 0, TAG_R)
		if u < 0.68:
			_walk2(S, MEDIC, [Vector2(15.45, 10.1), Vector2(15.0, 9.35), Vector2(13.0, 9.35), Vector2(12.9, 10.0)], ss(0.58, 0.67, u))


## Team A: delivers G4 to triage, waits, walks to recovery bed RC, wheels G4 back to lift A, rides it.
static func _team_a(S: Array, u: float) -> void:
	if u < 0.1:
		pair(S, MEDIC, on_path(P_LT, 1.0))
	elif u < 0.36:
		_walk2(S, MEDIC, P_TRC, ss(0.1, 0.34, u))


## Team D: works at bay T2 until .6, takes G1 to resus .72-.86, walks back.
static func _team_d(S: Array, u: float, g: Dictionary) -> void:
	if u < 0.6:
		fig(S, MEDIC, 9.55, 12.55, 6, "act_%d" % (int(PH * 16.0) % 2))
		fig(S, MEDIC, 10.25, 12.95, 4, "act_%d" % (int(PH * 16.0 + 1) % 2))
	elif u < 0.72:
		_walk2(S, MEDIC, [Vector2(9.55, 12.55), Vector2(8.6, 12.5), Vector2(8.15, 12.6)], ss(0.6, 0.7, u))
	elif u < 0.88:
		pair(S, MEDIC, g)
	else:
		_walk2(S, MEDIC, [Vector2(12.7, 11.4), Vector2(10.0, 11.7), Vector2(9.55, 12.55)], ss(0.88, 0.98, u))


## Two people walking side by side along a path.
static func _walk2(S: Array, kit: Dictionary, pts: Array, t: float, z := 0.0) -> void:
	walk(S, kit, pts, t, z)
	var off: Array = []
	for p in pts:
		off.append((p as Vector2) + Vector2(0.22, 0.22))
	walk(S, kit, off, clampf(t - 0.03, 0.0, 1.0), z)


# ================================================================== lift loads (drawn in the pit cross: they ride the cars)
static func _lift_a_load2(S: Array, z: float) -> void:
	var u := PH
	# G4 and team A on the car .55-.88 (loaded with the next red casualty while hidden up the shaft)
	if u >= 0.55 and u < 0.88:
		var g := on_path(P_RL, 1.0)
		g_draw(S, g, 1 if u > 0.7 else 0, TAG_W, z)
		pair(S, MEDIC, g, z)
	elif u >= 0.88:
		var g2 := on_path(P_LT, ss(0.88, 1.0, u))
		g_draw(S, g2, 1, TAG_W)
		pair(S, MEDIC, g2)
	# M: the black-tag trolley and its attendant
	var m := PH + 1.0 if PH < 0.5 else PH
	var gm: Dictionary
	var kind := 0
	if m < 0.88:
		gm = on_path(P_M, 0.0)
		kind = 2 if m > 0.7 else 0
	elif m < 1.06:
		gm = on_path(P_M, ss(0.9, 1.06, m))
		kind = 2
	elif m < 1.18:
		gm = on_path(P_M, 1.0)
		kind = 2 if m < 1.09 else 0
	else:
		gm = on_path(_rev(P_M), ss(1.18, 1.36, m), true)
	var zm := z if (m < 0.9 or m >= 1.36) else 0.0
	g_draw(S, gm, kind, TAG_W, zm)
	if zm < CEIL - 1.9:
		var d := Vector2(cos(float(gm.yaw)), sin(float(gm.yaw)))
		var p: Vector2 = (gm.p as Vector2) - d * 0.42
		fig(S, WORKER, p.x, p.y, face_k(float(gm.yaw)), "walk_%d" % (int(PH * 64.0) % 6) if gm.mv else "idle", zm)


static func _lift_b_load2(S: Array, z: float) -> void:
	var u := PH
	# E: the yellow casualty to recovery bed RY and the stretcher back onto the car
	var gy: Dictionary
	var zy := 0.0
	var ky := 1
	if u < 0.06 or u >= 0.92:
		gy = on_path(P_YB, 0.0)
		zy = z
		ky = 1 if (u < 0.06 or u > 0.985) else 0
	elif u < 0.14:
		gy = on_path(P_YB, ss(0.06, 0.14, u))
	elif u < 0.18:
		gy = on_path(P_YB, 1.0)
		ky = 1 if u < 0.16 else 0
	elif u < 0.26:
		gy = on_path(_rev(P_YB), ss(0.18, 0.26, u), true)
		ky = 0
	else:
		gy = on_path(P_YB, 0.0)
		ky = 0
	g_draw(S, gy, ky, TAG_Y, zy)
	if u < 0.28 or u >= 0.9:
		pair(S, MEDIC, gy, zy)
	elif u < 0.4:
		_walk2(S, MEDIC, P_ED, ss(0.28, 0.4, u))
	elif u < 0.78:
		fig(S, MEDIC, 9.45, 7.65, 3, "act_%d" % (int(PH * 16.0) % 2))
		fig(S, MEDIC, 10.6, 7.7, 3, "act_%d" % (int(PH * 16.0 + 1) % 2))
	else:
		_walk2(S, MEDIC, _rev(P_ED), ss(0.78, 0.9, u))
	# F: the sealed isolation pod (hazmat pair) to the quarantine airlock and back
	var gp: Dictionary
	var kp := 3
	var zp := 0.0
	if u < 0.06 or u >= 0.92:
		gp = on_path(P_FQ, 0.0)
		zp = z
		kp = 3 if (u < 0.06 or u > 0.985) else 4
	elif u < 0.46:
		gp = on_path(P_FQ, ss(0.06, 0.36, u))
	elif u < 0.52:
		gp = on_path(P_AQ, ss(0.46, 0.5, u))
		kp = 3 if u < 0.51 else 4
	elif u < 0.63:
		gp = on_path(_rev(P_AQ), ss(0.52, 0.56, u), true)
		kp = 4
	else:
		gp = on_path(_rev(P_FQ), ss(0.63, 0.92, u), true)
		kp = 4
	if zp < CEIL - 1.6:
		if kp == 4:
			stretcher(S, (gp.p as Vector2).x, (gp.p as Vector2).y, float(gp.yaw), 3, TAG_R, zp)
		else:
			stretcher(S, (gp.p as Vector2).x, (gp.p as Vector2).y, float(gp.yaw), 3, TAG_R, zp)
	pair(S, HAZ, gp, zp, -1.0 if (u >= 0.52 and u < 0.92) else 1.0)


# ================================================================== the services lift load, walkers, runners
static func _svc_cross2(S: Array) -> void:
	var z := float(trk([[0.06, -5.0], [0.16, 0.0], [0.92, 0.0], [1.0, -5.0]]))
	var y := float(trk([[0.2, -1.2], [0.3, 1.05], [0.8, 1.05], [0.88, -1.2]]))
	var on_lift := y < -0.15
	var T2 := amr(S, 6.0, y, PI * 0.5) if not on_lift else _amr_z(S, 6.0, y, z)
	var pt := M.part(S, 1)
	var zb := 0.5 + (z if on_lift else 0.0)
	L.bx(pt, T2, -0.6, 0.6, -0.5, 0.5, zb, zb + 0.14, L.rp(Color8(150, 120, 80)))
	var n := 6 - clampi(int((PH - 0.32) / 0.46 * 6.0), 0, 6) if (PH >= 0.32 and PH < 0.8) else (0 if (PH >= 0.8 and PH < 0.95) else 6)
	for i in n:
		var cx := -0.35 + (i % 3) * 0.35
		var cy := -0.22 + int(i / 3) * 0.44
		L.bx(pt, T2, cx - 0.15, cx + 0.15, cy - 0.18, cy + 0.18, zb + 0.14, zb + 0.5, L.rp(WHITE if i % 2 == 0 else Color8(120, 160, 210)))
		M.dline(pt, T2, Vector3(cx - 0.15, cy + 0.185, zb + 0.32), Vector3(cx + 0.15, cy + 0.185, zb + 0.32), RED, Vector3(0, 1, 0))


static func _amr_z(S: Array, x: float, y: float, z: float) -> Dictionary:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), PI * 0.5)
	L.bx(pt, T2, -0.9, 0.9, -0.6, 0.6, 0.1, 0.42, L.rp(ORANGE))
	L.bx(pt, T2, -0.75, 0.75, -0.5, 0.5, 0.42, 0.5, L.rp(STEEL_D))
	return M.sub(_T, w(Vector3(x, y, z - z)), PI * 0.5) if false else T2


## The robot arm that fills the blood fridges from the pallet (turns between them five times while unloading).
static func unload_arm(S: Array) -> void:
	var pt := M.part(S, 1)
	var s := 0.0
	if PH >= 0.32 and PH < 0.78:
		s = 0.5 - 0.5 * cos(TAU * 5.0 * (PH - 0.32) / 0.46)
	var yaw := lerpf(-2.03, -3.8, s)
	var tip := robot2(pt, 6.25, 1.65, yaw, 1.2, -0.3 + 0.5 * s)
	var carrying := PH >= 0.32 and PH < 0.78 and sin(TAU * 5.0 * (PH - 0.32) / 0.46) > 0.0
	if carrying:
		bx(pt, tip.x - 0.06, tip.x + 0.06, tip.y - 0.06, tip.y + 0.06, tip.z - 0.3, tip.z, WHITE)


static func walkers(S: Array) -> void:
	var u := PH
	# P5 (recovered, from bed RC), YW (walking wounded, from bed RY), Y (cleared from quarantine) -> the main lift
	# they stop at the back of the main lift deck; from .66 the deck carries them down (main_lift draws them then)
	if u >= 0.06 and u < ML_GO:
		walk(S, TROOP, P_P5, ss(0.1, 0.5, u))
	if u >= 0.03 and u < ML_GO:
		walk(S, TROOP, P_YW, ss(0.07, 0.45, u))
	if u >= 0.04 and u < ML_GO:
		if u < 0.19:
			walk(S, TROOP, [Vector2(19.0, 1.7), Vector2(18.85, 2.6), Vector2(18.35, 2.6), Vector2(18.35, 3.65)], ss(0.05, 0.1, u))
		else:
			walk(S, TROOP, P_Y, ss(0.19, 0.62, u))
	# medicine runner: a small robot cart loops from the pharmacy hatch round the recovery ward all loop
	var q := along([Vector2(7.1, 4.8), Vector2(12.9, 4.8), Vector2(12.9, 6.75), Vector2(5.7, 6.75), Vector2(5.7, 4.8), Vector2(7.1, 4.8)], PH)
	var T2 := amr(S, (q.p as Vector2).x, (q.p as Vector2).y, float(q.yaw))
	L.bx(M.part(S, 1), T2, -0.5, 0.5, -0.35, 0.35, 0.5, 0.85, L.rp(Color8(60, 140, 200)))
	# UV disinfection robot cleans theatre 2 while its table is empty
	var uv := 0.0 if (PH < 0.42 or PH > 0.8) else 1.0
	var up := along([Vector2(13.9, 0.7), Vector2(13.3, 1.4), Vector2(13.3, 3.0), Vector2(12.3, 3.2), Vector2(13.3, 3.0), Vector2(13.3, 1.4), Vector2(13.9, 0.7)], ss(0.42, 0.8, PH))
	var pt := M.part(S, 1)
	var ux: float = (up.p as Vector2).x
	var uy: float = (up.p as Vector2).y
	cz(pt, ux, uy, 0.0, 0.35, 0.12, WHITE, 8)
	cz(pt, ux, uy, 0.35, 1.7, 0.06, Color8(160, 120, 220) if uv > 0.5 else Color8(90, 80, 110), 8)
	if uv > 0.5:
		glow(pt, Vector3(ux, uy, 0.05), 1.8, Color(0.6, 0.4, 1.0, 0.22))


## RETURN TO DUTY. The main lift deck (kit sprite, x 1..5, y 1..5) is a platform over a dark shaft. The three
## recovered soldiers stand at the back of the deck; at ML_GO the deck sinks with them into the shaft (seen through
## the opening: far walls, the deck, a darker band of air every 1.4 m), is gone below at .80 and comes back up empty
## .86-.96. What is drawn below the floor is cut to the part of the shaft the camera sees (a point d metres down
## shows at the floor point 0.306 d tiles further toward the camera), so nothing spills past the near rim.
const ML_GO := 0.66
const ML_RIDE := [Vector2(2.4, 1.5), Vector2(1.5, 2.4), Vector2(1.95, 1.95)]   # P5, YW, Y on the deck
const P_P5 := [Vector2(7.3, 7.8), Vector2(6.8, 7.45), Vector2(5.0, 7.25), Vector2(4.4, 7.2), Vector2(4.4, 4.9), Vector2(3.6, 3.9), Vector2(2.4, 1.5)]
const P_YW := [Vector2(5.6, 8.0), Vector2(5.6, 7.45), Vector2(4.75, 7.3), Vector2(4.75, 5.0), Vector2(3.1, 3.4), Vector2(1.5, 2.4)]
const P_Y := [Vector2(18.35, 3.65), Vector2(18.35, 4.95), Vector2(5.0, 4.95), Vector2(4.0, 3.2), Vector2(1.95, 1.95)]


static func ml_depth() -> float:
	return float(trk([[ML_GO, 0.0], [0.8, 8.4], [0.86, 8.4], [0.96, 0.0]]))


static func main_lift(S: Array) -> void:
	var d := ml_depth()
	if d < 0.02:
		return
	var pt := M.part(S, 1)
	var a := 1.0
	var b := 5.0
	var e := b - 0.306 * d   # far edge of what is seen of anything at depth d
	var wc := Color8(72, 76, 74)
	pg(pt, [Vector3(a, a, 0.0), Vector3(a, b, 0.0), Vector3(a, e, -d), Vector3(a, a, -d)], wc, Vector3(1, 0, 0))
	pg(pt, [Vector3(a, a, 0.0), Vector3(a, a, -d), Vector3(e, a, -d), Vector3(b, a, 0.0)], wc.darkened(0.12), Vector3(0, 1, 0))
	# guide rails on the far walls (the deck's linear-motor guides) and a lamp in each
	for k in 3:
		var c := 1.8 + k * 1.2
		var cz2 := minf(d, (b - c) / 0.306)
		ln(pt, Vector3(a + 0.01, c, 0.0), Vector3(a + 0.01, c, -cz2), STEEL_L, Vector3(1, 0, 0))
		ln(pt, Vector3(c, a + 0.01, 0.0), Vector3(c, a + 0.01, -cz2), STEEL_L, Vector3(0, 1, 0))
	# the deck at depth d: the part the camera sees, grid plate, hazard edge along its far sides
	pg(pt, [Vector3(a, a, -d), Vector3(e, a, -d), Vector3(e, e, -d), Vector3(a, e, -d)], Color8(96, 102, 106).darkened(clampf(0.04 + 0.07 * d, 0.0, 0.6)))
	# the same tread plate as the deck sprite (a stud every 0.125 tile), so the deck does not change look as it sinks
	for i in 32:
		var sx := a + 0.06 + 0.125 * i
		for j in 32:
			var sy := a + 0.06 + 0.125 * j
			if sx + 0.04 < e and sy < e:
				ln(pt, Vector3(sx, sy, -d), Vector3(sx + 0.031, sy - 0.031, -d), Color8(134, 139, 139).darkened(clampf(0.04 + 0.07 * d, 0.0, 0.6)))
	haz(pt, Vector3(a, a + 0.03, -d + 0.01), Vector3(e, a + 0.03, -d + 0.01), 10, Vector3(0, 0, 1))
	haz(pt, Vector3(a + 0.03, a, -d + 0.01), Vector3(a + 0.03, e, -d + 0.01), 10, Vector3(0, 0, 1))
	# the near rim of the shaft (hazard band at floor level) stays in front of everything below it
	for k in 3:
		var r2 := 4.92 + 0.03 * k
		haz(pt, Vector3(a, r2, 0.01), Vector3(b, r2, 0.01), 16, Vector3(0, 0, 1))
		haz(pt, Vector3(r2, a, 0.01), Vector3(r2, b, 0.01), 16, Vector3(0, 0, 1))
	# the near corner post of the deck frame stands in front of the open shaft: drawn again over it
	bx(pt, 4.69, 4.81, 4.69, 4.81, 0.0, 6.3, Color8(46, 50, 54))
	bx(pt, 4.68, 4.82, 4.68, 4.82, 5.4, 6.0, Color8(200, 150, 40))
	bx(pt, 4.7, 4.8, 4.7, 4.8, 6.3, 6.45, Color8(150, 154, 156))
	# the riders, until they are deep in the dark
	if PH >= ML_GO and PH < 0.8 and d < 8.0:
		for i in 3:
			var r: Vector2 = ML_RIDE[i]
			glow(pt, Vector3(r.x + 0.12, r.y - 0.04, -d + 0.01), 0.55, Color(0.0, 0.0, 0.0, 0.28))   # its shadow on the deck
			fig(S, TROOP, r.x, r.y, face_k(float(along([P_P5, P_YW, P_Y][i], 1.0).yaw)), "idle", -d)
	# the shaft darkens with depth: a band of dim air every 1.4 m above the deck
	var f := 1.4
	while f < d:
		var ef := b - 0.306 * f
		pg(pt, [Vector3(a, a, -f), Vector3(ef, a, -f), Vector3(ef, ef, -f), Vector3(a, ef, -f)], Color(0.02, 0.03, 0.03, 0.4))
		f += 1.4


## Quarantine airlock doors (sliding glass) and decontamination mist.
static func airlock(S: Array) -> void:
	var pt := M.part(S, 1)
	var outer := float(trk([[0.17, 0.0], [0.19, 1.0], [0.37, 1.0], [0.39, 0.0], [0.61, 0.0], [0.63, 1.0], [0.66, 1.0], [0.68, 0.0]]))
	var inner := float(trk([[0.04, 0.0], [0.06, 1.0], [0.1, 1.0], [0.12, 0.0], [0.44, 0.0], [0.46, 1.0], [0.56, 1.0], [0.58, 0.0]]))
	for d in [[4.4, outer], [2.9, inner]]:
		var y: float = d[0]
		var o: float = d[1]
		var lw := 0.45 * (1.0 - o)
		for side in [[17.9, 1.0], [18.8, -1.0]]:
			var x0: float = side[0]
			var x1: float = x0 + side[1] * maxf(lw, 0.04)
			bx(pt, minf(x0, x1), maxf(x0, x1), y - 0.02, y + 0.02, 0.0, 2.3, Color(0.6, 0.8, 0.85, 0.35) if lw > 0.05 else STEEL_L)
		bx(pt, 17.9, 18.8, y - 0.03, y + 0.03, 2.3, 2.9, STEEL_L)
	var mist := PH >= 0.12 and PH < 0.17 or PH >= 0.39 and PH < 0.44 or PH >= 0.58 and PH < 0.61
	for k in 3:
		cz(pt, 18.0 + k * 0.4, 3.0, 2.3, 2.6, 0.04, STEEL_L, 6)
	if mist:
		for k in 3:
			var c := Vector3(18.1 + k * 0.33, 3.65, 0.0)
			pg(pt, [c + Vector3(-0.12, 0, 2.3), c + Vector3(0.12, 0, 2.3), c + Vector3(0.2, 0, 0.1), c + Vector3(-0.2, 0, 0.1)], Color(0.85, 0.95, 1.0, 0.35), Vector3(0, 1, 0))
		glow(pt, Vector3(18.35, 3.65, 0.05), 2.4, Color(0.85, 0.95, 1.0, 0.3))
