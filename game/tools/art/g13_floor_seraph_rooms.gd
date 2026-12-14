extends "res://tools/art/g13_floor_seraph.gd"
## G13 slice 5 air wing: UA-04 SERAPH FLIGHT FLOOR - ATTACHED ROOMS. The live flight floor (the Seraph script, same loop)
## with what is behind its doors laid open at the real places: the services lift shaft behind door [4, 6] (opened up
## from above, linear-motor lift running down to the stores floor) and the cradle tube's machinery (hoist ropes over
## sheaves to the winch gallery, the platform locks at the floor ledge, the portal frame at the top of the tube).
## The roll door [7, 10] stays locked: the build module behind it is a separate purchase (floor seraph_module).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=seraph_rooms --frames=0-47 --out=<abs dir>
##
## SHAFT (tiles): services lift x 4.5..7.5, y -3.0..-0.2 (12 x 11 m, open down to the stores floor). Timings are the
## Seraph script's: services platform up .18-.26, door .26-.31, AMR out .31-.48 and back .66-.82, door shut .82-.87,
## platform down .88-.96. Cradle tube platform locks: pins out while the platform is at the floor (z < 0.1).
const SVC := [4.5, 7.5, -3.0, -0.2]   # (the old shaft strip; fl-seraph-7 draws the whole room instead, see below)
const SM = preload("res://tools/art/g13_floor_seraph_module.gd")   # svc_room(): the services lift room laid open
const GAL_Y := -8.2       # winch gallery along the tube's north wall
const SHV_Z := 10.5       # sheave beam height


static func spec() -> Dictionary:
	MODE = 2
	HIDE_Z = 7.0
	SVC_CUT = true   # fl-seraph-7 (owner 2026-12-09): the services lift room behind door [4, 6] drawn whole and laid open
	SVC_PATH = [Vector2(5.0, SM.SVC_Y), Vector2(5.0, 0.25), Vector2(5.4, 0.6), Vector2(5.4, 8.7), Vector2(6.3, 9.2)]
	SM.SVC_LN = 1
	var tubes: Array = [
		{"kind": "shaft", "axis": "n", "rect": OPEN, "gate": [12, 18], "deep": false, "build": _tube_build_r, "cross": _tube_cross_r},
		{"kind": "pit", "rect": LIFT_A, "depth": 5.0, "cross": _lift_a},
		{"kind": "pit", "rect": LIFT_B, "depth": 5.0, "cross": _lift_b},
		# fl-seraph-8: one wall gap x 3..12 (a room tube 0.05 m tall, nothing of it shows); the hall layer draws the wall
		# and the locked roll door cut low (parent svc_cut_wall), the services room and the sealed roll-door mouth
		{"kind": "room", "axis": "n", "rect": [2.0, 12.0, -0.3, 0.0], "gate": [2, 12], "hd": 0.05},
		SM.svc_pit(),   # fl-seraph-9: services shaft clipped to its opening (its deep lining painted over the hall)
	]
	return {
		"name": "UA-04 SERAPH FLIGHT FLOOR - ATTACHED ROOMS", "file": "floor_seraph_rooms", "frames": 48, "canvas_w": 2180, "key": 20, "paint": paint_segs(),
		"hall": _hall_r,
		"sub": "THE LIVE FLIGHT FLOOR - SERVICES LIFT ROOM AND CRADLE TUBE LAID OPEN AT THEIR REAL PLACES - 4 M TILE",
		"tubes": tubes,
		"closeups": [
			{"at": [4.1, -1.8, 0.8], "size": [430, 260], "frame": 15, "title": "MEDICAL SERVICES LIFT ROOM - SHAFT - GATE - ROLLER LANES - CART DOCK - COLD CHAIN"},
			{"at": [23.2, -7.0, 3.0], "size": [430, 260], "frame": 20, "title": "ROPE TENSION GALLERY - FOUR WINCHES - HOIST ROPES - RIM SHEAVES"},
			{"at": [22.2, -4.6, 0.5], "size": [430, 260], "frame": 20, "title": "PLATFORM LOCKS - PINS OUT OVER THE PLATFORM EDGE WHILE A SERAPH ROLLS ON"},
		],
		"strip_size": [434, 280], "strip_at": [10.0, -3.0, 3.0],
		"strip": [
			{"frame": 12, "text": "THE SERVICES LIFT PLATFORM ARRIVES ON ITS LINEAR MOTOR WITH THE AMR AND A TOTE", "at": [4.6, -2.0, 1.0]},
			{"frame": 16, "text": "GATE AND DOOR UP - THE AMR TAKES THE PALLET OUT - THE TOTE ROLLS TO THE CART DOCK", "at": [4.6, -1.4, 1.0]},
			{"frame": 44, "text": "THE AMR AND THE EMPTY TOTE ARE BACK - THE PLATFORM GOES DOWN TO THE MEDICINE PLANT", "at": [4.6, -2.2, 0.5]},
			{"frame": 14, "text": "THE TUBE PLATFORM COMES DOWN EMPTY - THE DRUMS PAY OUT THE HOIST ROPES", "at": [24.0, -5.0, 6.0]},
			{"frame": 20, "text": "AT THE FLOOR THE LOCK PINS SHOOT OUT - THE QUEUED SERAPH ROLLS ON", "at": [20.0, -3.0, 2.0]},
			{"frame": 28, "text": "PINS IN - THE DRUMS WIND IN AND THE PLATFORM RISES UP THE TUBE", "at": [24.0, -5.0, 6.0]},
			{"frame": 32, "text": "IT COMES BACK DOWN WITH THE RETURNING SERAPH", "at": [24.0, -5.0, 6.0]},
			{"frame": 40, "text": "THE FLIGHT FLOOR RUNS ON - CASUALTIES OFF - THE QUEUE TURNS OVER", "at": [14.0, 4.0, 2.0]},
		],
	}


static func rmk(n: int, x: float, y: float, z: float, text: String) -> void:
	_mk(100 + n, x, y, z, text)


static func _hall_r(S: Array) -> void:
	shifted(TSHIFT, func(): portal_top(S))
	SM.svc_room(S)
	mouth(S)
	rmk(9, 14.0, 4.0, 7.6, "THE LIVE FLIGHT FLOOR - THE QUEUE RUNS AS ON THE MAIN VIEW - ROLL DOOR LOCKED UNTIL BOUGHT")
	_hall_build(S)
	var keep: Array = []
	for l in _labels:
		if int(l.n) >= 100:
			l.n = int(l.n) - 100
			keep.append(l)
	keep.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p.n) < int(q.n))
	_labels.clear()
	_labels.append_array(keep)


# ================================================================== the cradle tube machinery
const PORTAL_Z := 4.6      # winch gallery deck under the tube rim (the portal itself is far above, out of this view)


## Ropes from the platform's guide shoes up to the winch gallery under the portal; the portal frame with its blast
## leaves open in their pockets; guide rails on the lining.
static func _tube_build_r(S: Array, t: Dictionary) -> void:
	bay_build(S)
	shifted(TSHIFT, func(): _tube_build_r0(S, t))


static func _tube_build_r0(S: Array, _t: Dictionary) -> void:
	tube_floor(S)
	var pt := M.part(S, 1)
	var z := plat_z()
	var drum := fposmod(PH * 6.0, 1.0)
	for k in 6:
		var yy := lerpf(-8.4, -1.6, k / 5.0)
		ln(pt, Vector3(11.8, yy, z), Vector3(11.8, yy, z + 30.0), HAZ_K)
		bx(pt, 11.52, 11.8, yy - 0.15, yy + 0.15, z - 0.2, z + 0.25, YEL)
		bx(pt, 11.5, 11.9, yy - 0.2, yy + 0.2, 6.4, 6.8, STEEL_L)                              # rope guide sheave on the rim
	for k in 5:
		var xx := lerpf(11.8, 18.2, k / 4.0)
		ln(pt, Vector3(xx, -8.7, z), Vector3(xx, -8.7, z + 30.0), HAZ_K)
		ln(pt, Vector3(xx, -8.7, PORTAL_Z + 0.6), Vector3(xx, -8.78, PORTAL_Z + 0.6), STEEL_L)
		bx(pt, xx - 0.15, xx + 0.15, -9.0, -8.72, z - 0.2, z + 0.25, YEL)
	# winch gallery along the north wall just under the portal: four drums with motors and disc brakes
	bx(pt, 11.5, 19.0, -9.0, -8.55, PORTAL_Z - 0.3, PORTAL_Z, STEEL_D)
	for xx in [11.7, 15.0, 18.8]:
		bx(pt, xx - 0.08, xx + 0.08, -9.0, -8.6, 0.0, PORTAL_Z - 0.3, STEEL)
	for k in 4:
		var x0 := 11.9 + k * 1.8
		rod(pt, Vector3(x0, -8.78, PORTAL_Z + 0.6), Vector3(x0 + 1.2, -8.78, PORTAL_Z + 0.6), 0.16, Color8(80, 86, 90))
		var a := TAU * (drum + k * 0.25)
		ln(pt, Vector3(x0 + 0.6, -8.78 + cos(a) * 0.17, PORTAL_Z + 0.6 + sin(a) * 0.6), Vector3(x0 + 1.15, -8.78 + cos(a) * 0.17, PORTAL_Z + 0.6 + sin(a) * 0.6), YEL)
		bx(pt, x0 + 1.25, x0 + 1.7, -8.95, -8.6, PORTAL_Z, PORTAL_Z + 1.0, Color8(60, 90, 120))   # motor
		cz(pt, x0 - 0.1, -8.78, PORTAL_Z + 0.1, PORTAL_Z + 1.1, 0.06, RED, 8)                     # disc brake
	rmk(5, 11.8, -5.0, 12.0, "HOIST ROPES - 6 WEST AND 5 NORTH - FROM THE PLATFORM SHOES UP TO THE HOIST HOUSE AT THE PORTAL")
	rmk(6, 13.0, -8.4, PORTAL_Z + 1.4, "ROPE TENSION GALLERY - FOUR WINCHES WITH MOTORS AND DISC BRAKES KEEP THE ROPES EVEN")


## Platform locks: hydraulic cylinders at the floor ledge on the west and north lining; pins shoot out under the
## platform while it stands at the floor and pull back before it moves. Spring buffers on the tube floor.
static func _tube_cross_r(S: Array) -> void:
	_tube_cross(S)
	shifted(TSHIFT, func(): _locks0(S))


static func _locks0(S: Array) -> void:
	var pt := M.part(S, 1)
	var z := plat_z()
	var out := 1.0 - ss(0.0, 0.3, z)
	for yy in [-7.7, -5.0, -2.3]:
		bx(pt, 11.25, 11.7, yy - 0.25, yy + 0.25, 0.0, 0.5, Color8(60, 90, 120))
		bx(pt, 11.7, 11.7 + 0.45 * out, yy - 0.1, yy + 0.1, 0.12, 0.32, YEL)
		cz(pt, 11.48, yy, 0.5, 0.62, 0.06, Color8(60, 200, 90) if out > 0.9 else RED, 6)
	for xx in [12.6, 14.2, 17.4]:
		bx(pt, xx - 0.25, xx + 0.25, -9.2, -8.75, 0.0, 0.5, Color8(60, 90, 120))
		bx(pt, xx - 0.1, xx + 0.1, -8.75, -8.75 + 0.45 * out, 0.12, 0.32, YEL)
		cz(pt, xx, -8.98, 0.5, 0.62, 0.06, Color8(60, 200, 90) if out > 0.9 else RED, 6)
	rmk(7, 11.6, -4.5, 0.2, "PLATFORM LOCKS - HYDRAULIC PINS SHOOT OUT UNDER THE PLATFORM AT THE FLOOR - LAMP GREEN")


# ================================================================== the services lift shaft
## The far walls carry the linear motor's stator (a long coil strip, no ropes) and two guide columns; the shaft runs
## on down to the stores floor (the deep lining) and up to the floors above.
static func _svc_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	bx(pt, 5.7, 6.3, -2.75, -2.55, -40.0, WHM, Color8(70, 74, 78))                      # stator strip
	for i in 60:
		var zz := -40.0 + i * 0.8
		bx(pt, 5.72, 6.28, -2.55, -2.54, zz, zz + 0.35, Color8(176, 110, 60))              # copper coil bands
	for gx in [5.05, 6.95]:
		bx(pt, gx - 0.07, gx + 0.07, -2.75, -2.6, -40.0, WHM, YEL)                          # guide columns
	# drive gallery high on the north wall (it is what shows over the hall wall): motor converter cabinets with
	# screens, a braking resistor bank, cable trays to the stator, a chain-hoist beam across the shaft for shaft work,
	# a technician at the panels; landing marks on the west wall for the hospital floor and the medicine plant below
	var gc := Color8(70, 74, 78)
	bx(pt, 4.55, 7.45, -3.0, -2.3, 3.6, 3.8, gc)                                                   # gallery deck
	for gx2 in [4.7, 6.0, 7.3]:
		bx(pt, gx2 - 0.04, gx2 + 0.04, -2.36, -2.3, 3.8, 4.8, YEL)
	ln(pt, Vector3(4.55, -2.33, 4.8), Vector3(7.45, -2.33, 4.8), YEL)
	for i in 3:
		var cx0: float = 4.65 + i * 0.95
		bx(pt, cx0, cx0 + 0.75, -3.0, -2.7, 3.8, 5.6, Color8(70, 84, 96))
		pg(pt, [Vector3(cx0 + 0.15, -2.69, 4.7), Vector3(cx0 + 0.6, -2.69, 4.7), Vector3(cx0 + 0.6, -2.69, 5.3), Vector3(cx0 + 0.15, -2.69, 5.3)],
			SCREEN if (int(PH * 48.0) + i) % 3 != 0 else Color8(220, 200, 90), Vector3(0, 1, 0))
	bx(pt, 4.5, 4.8, -2.2, -0.6, 2.4, 3.4, Color8(120, 70, 50))                                 # braking resistors
	for k in 6:
		ln(pt, Vector3(4.81, -2.1 + k * 0.28, 2.45), Vector3(4.81, -2.1 + k * 0.28, 3.35), Color8(200, 120, 70), Vector3(1, 0, 0))
	bx(pt, 4.5, 4.62, -2.9, -2.2, -40.0, 3.6, Color8(60, 62, 64))                                # cable tray down the shaft
	bx(pt, 4.5, 7.5, -1.62, -1.48, 6.7, 7.0, YEL)                                               # chain-hoist beam
	var hx := 5.2 + 1.2 * (0.5 + 0.5 * osc(1))
	bx(pt, hx - 0.15, hx + 0.15, -1.7, -1.4, 6.3, 6.7, ORANGE)
	ln(pt, Vector3(hx, -1.55, 6.3), Vector3(hx, -1.55, 5.2), HAZ_K)
	bx(pt, hx - 0.08, hx + 0.08, -1.6, -1.5, 5.0, 5.2, STEEL_L)
	fig(S, WORKER, 6.9, -2.5, 6, "act_%d" % (int(PH * 48.0) % 2), 3.8)
	for lz in [-6.0, -13.0]:                                                                    # landings below
		bx(pt, 4.5, 4.6, -2.3, -0.2, lz, lz + 0.25, YEL)
		bx(pt, 4.5, 4.6, -2.3, -2.1, lz, lz + 4.5, STEEL_D)
	rmk(1, 4.6, -2.8, 6.0, "MEDICAL SERVICES LIFT - ITS OWN SHAFT FROM THE MEDICINE PLANT AND STORES UP TO THIS FLOOR ONLY")
	rmk(2, 6.0, -2.6, 2.0, "LINEAR MOTOR - COIL STATOR ON THE SHAFT WALL - MOVER ON THE PLATFORM - NO ROPES - GUIDE COLUMNS")
	rmk(3, 5.4, -2.8, 5.9, "DRIVE GALLERY - MOTOR CONVERTERS - BRAKE RESISTORS - CHAIN-HOIST BEAM FOR SHAFT WORK")


static func _svc_cross_r(S: Array) -> void:
	_svc_cross(S)
	var pt := M.part(S, 1)
	var z := svc_z()
	bx(pt, 5.75, 6.25, -2.55, -2.3, z - 0.6, z + 0.9, ORANGE)                               # mover
	for gx in [5.05, 6.95]:
		bx(pt, gx - 0.12, gx + 0.12, -2.6, -2.3, z - 0.5, z + 0.2, STEEL_D)                 # guide shoes
	if (PH > 0.18 and PH < 0.26) or (PH > 0.88 and PH < 0.96):
		glow(pt, Vector3(6.0, -2.4, z), 1.2, Color(1.0, 0.6, 0.3, 0.4))
	rmk(4, 6.9, -0.4, 1.2, "SUPPLIES PLATFORM AT THE LANDING - THE AMR DRIVES A PALLET OF DRESSINGS BLOOD AND DRUGS TO TRIAGE")


# ================================================================== the portal at the top of the tube (z 16)
const PZ := 16.0          # platform top at the portal stop


## Clamshell leaves: shut over the parked platform, open for every run (open 0..1).
static func leaves_open() -> float:
	return float(trk([[0.0, 0.0], [0.18, 0.0], [0.27, 1.0], [0.86, 1.0], [0.95, 0.0], [1.0, 0.0]]))


## One quad seen from both sides (a leaf turns from flat to upright).
static func _q2(pt: Dictionary, q: Array, col: Color, nl: Vector3) -> void:
	pg(pt, q, col, nl)
	pg(pt, [q[3], q[2], q[1], q[0]], col.darkened(0.15), -nl)


## The tube above the rock line laid open up to the portal: the far linings (west and north) with the guide rails,
## the collar frame round the opening, two clamshell blast leaves hinged on the west and east collar beams, the two
## hoist houses (rope drums and motors) on the west and north collar, approach lamps on the corners. The platform and
## its Seraph are drawn here (not in the tube) while they are above the rock line.
static func portal_top(S: Array) -> void:
	var pt := M.part(S, 1)
	var lin := Color8(116, 118, 112)
	bx(pt, 11.3, 11.5, -9.0, -1.0, WHM, PZ - 1.0, lin)
	bx(pt, 11.5, 19.0, -9.2, -9.0, WHM, PZ - 1.0, lin.lightened(0.05))
	for yy in [-7.0, -3.0]:
		bx(pt, 11.5, 11.62, yy - 0.1, yy + 0.1, WHM, PZ, Color8(150, 150, 140))
	for xx in [13.0, 17.0]:
		bx(pt, xx - 0.1, xx + 0.1, -9.0, -8.88, WHM, PZ, Color8(150, 150, 140))
	var cb := Color8(64, 68, 70)
	bx(pt, 11.1, 11.5, -9.4, -0.6, PZ - 1.0, PZ, cb)
	bx(pt, 11.5, 19.0, -9.4, -9.0, PZ - 1.0, PZ, cb)
	bx(pt, 19.0, 19.4, -9.4, -0.6, PZ - 1.0, PZ, cb)
	bx(pt, 11.5, 19.0, -1.0, -0.6, PZ - 0.5, PZ, cb)
	haz(pt, Vector3(11.5, -0.59, PZ - 0.25), Vector3(19.0, -0.59, PZ - 0.25), 24, Vector3(0, 1, 0))
	# hoist houses on the west and north collar: rope drums turning while the platform moves
	var mv := absf(plat_at(PH + 0.005) - plat_at(PH - 0.005)) > 0.01
	bx(pt, 10.9, 19.6, -11.2, -9.6, PZ - 1.0, PZ + 1.6, Color8(92, 98, 100))                  # hoist house
	bx(pt, 10.9, 19.6, -11.2, -9.6, PZ + 1.6, PZ + 1.8, Color8(70, 74, 76))
	ln(pt, Vector3(11.6, -1.6, PZ + 0.1), Vector3(11.6, -9.6, PZ + 0.1), HAZ_K)              # west ropes led to the house
	for k in 3:
		var x0 := 12.0 + k * 2.3
		rod(pt, Vector3(x0, -10.4, PZ + 2.3), Vector3(x0 + 1.6, -10.4, PZ + 2.3), 0.35, Color8(80, 86, 90))
		bx(pt, x0 + 1.7, x0 + 2.1, -10.7, -10.1, PZ + 1.8, PZ + 2.8, Color8(60, 90, 120))
		if mv:
			glow(pt, Vector3(x0 + 0.8, -10.4, PZ + 2.3), 0.8, Color(1.0, 0.8, 0.3, 0.3))
	var z := plat_z()
	for k in 6:   # ropes above the rock line, up to the west sheaves
		var yy := lerpf(-8.4, -1.6, k / 5.0)
		ln(pt, Vector3(11.8, yy, maxf(z, WHM)), Vector3(11.8, yy, PZ), HAZ_K)
		cz(pt, 11.6, yy, PZ - 0.2, PZ + 0.1, 0.22, STEEL_L, 8)
	for k in 5:
		var xx := lerpf(11.8, 18.2, k / 4.0)
		ln(pt, Vector3(xx, -8.7, maxf(z, WHM)), Vector3(xx, -8.7, PZ), HAZ_K)
	_upper(S, z)
	_leaves(pt)
	var o := leaves_open()
	for c in [Vector2(11.3, -9.2), Vector2(19.2, -9.2), Vector2(19.2, -0.8), Vector2(11.3, -0.8)]:
		var lc := Color8(60, 220, 90) if o > 0.98 else Color8(230, 40, 30)
		var on := o > 0.98 or o < 0.02 or int(PH * 48.0) % 2 == 0
		cz(pt, c.x, c.y, PZ, PZ + 0.5, 0.12, lc if on else lc.darkened(0.6), 8)
		if on:
			glow(pt, Vector3(c.x, c.y, PZ + 0.3), 1.2, Color(lc.r, lc.g, lc.b, 0.35))
	rmk(8, 11.3, -0.8, PZ + 0.8, "PORTAL AT THE TOP OF THE TUBE - COLLAR - SLIDING BLAST LEAVES - HOIST HOUSE - LAMPS")


## Two sliding blast leaves, 16 x 32 m each, meeting on the centre line (x 15) when shut; they roll apart on rails
## along the north and south collar out over pockets in the rock (west to x 7..11, east to x 19..23).
static func _leaves(pt: Dictionary) -> void:
	var o := leaves_open()
	var col := Color8(84, 90, 92)
	for ry in [-9.25, -0.75]:
		bx(pt, 7.8, 23.0, ry - 0.12, ry + 0.12, PZ, PZ + 0.15, STEEL_D)                    # leaf rails
	for pk in [[7.8, 11.5], [19.0, 23.2]]:
		bx(pt, pk[0], pk[1], -9.4, -9.1, PZ - 1.0, PZ + 0.1, Color8(58, 60, 60))           # pocket kerbs
	for cx in [8.0, 23.0]:   # the pocket ends stand on the rock on columns, with a cross beam
		for cy in [-9.25, -0.75]:
			if cx < 10.0 and cy > -1.0:
				continue   # fl-seraph-8: no south column at x 7 - it stood in front of the services lift shaft
			bx(pt, cx - 0.2, cx + 0.2, cy - 0.2, cy + 0.2, WHM, PZ, STEEL_D)
			bx(pt, cx - 0.35, cx + 0.35, cy - 0.35, cy + 0.35, WHM, WHM + 0.3, Color8(96, 98, 94))
		bx(pt, cx - 0.15, cx + 0.15, -9.25, -0.75, PZ - 0.5, PZ, STEEL_D)
	bx(pt, 8.0, 11.1, -0.95, -0.55, PZ - 0.45, PZ, STEEL_D)   # the west pocket's south rail girder, cantilevered off the collar
	for k in 5:   # its web stiffeners (kept shallow: it clears the services lift frame below by about 10 m)
		var gx := lerpf(8.3, 10.7, k / 4.0)
		bx(pt, gx - 0.04, gx + 0.04, -0.56, -0.54, PZ - 0.42, PZ - 0.03, Color8(96, 98, 94))
	for sd in [-1.0, 1.0]:
		var w: float = 3.5 if sd < 0.0 else 4.0   # fl-seraph-10: the west leaf 14 m (the tube opening starts at x 11.5)
		var x0: float = (11.5 - 3.5 * o) if sd < 0.0 else (15.0 + 4.0 * o)
		var x1: float = x0 + w
		bx(pt, x0, x1, -9.3, -0.7, PZ + 0.15, PZ + 0.75, col)
		for k in 5:
			var xx: float = x0 + 0.4 + k * (w - 0.8) / 4.0
			bx(pt, xx - 0.06, xx + 0.06, -9.3, -0.7, PZ + 0.75, PZ + 0.85, col.darkened(0.25))   # ribs
		var ex: float = x1 if sd < 0.0 else x0
		haz(pt, Vector3(ex, -0.69, PZ + 0.45), Vector3(ex, -0.69, PZ + 0.45), 1, Vector3(0, 1, 0))
		haz(pt, Vector3(x0, -0.69, PZ + 0.45), Vector3(x1, -0.69, PZ + 0.45), 10, Vector3(0, 1, 0))
		for wy in [-9.25, -0.75]:
			for wx in [x0 + 0.5, x1 - 0.5]:
				cz(pt, wx, wy, PZ + 0.1, PZ + 0.3, 0.18, HAZ_K, 8)                           # leaf wheels
		bx(pt, x0 + 1.4, x1 - 1.4, -5.6, -4.4, PZ + 0.85, PZ + 0.9, WHITE if sd < 0.0 else RED)


## The platform and its Seraph while they are above the rock line (z >= HIDE_Z): drawn here whole.
static func _upper(S: Array, z: float) -> void:
	if z >= HIDE_Z:
		var pt := M.part(S, 1)
		bx(pt, 11.75, 18.75, -8.75, -1.15, z - 0.9, z, STEEL_D)
		haz(pt, Vector3(11.75, -1.15, z - 0.1), Vector3(18.75, -1.15, z - 0.1), 30, Vector3(0, 1, 0))
		for rx in RX:
			bx(pt, rx - 0.09, rx + 0.09, -8.6, -1.15, z, z + 0.05, HAZ_K)
	for t in [PH, PH + 1.0]:
		var Lv := life(t)
		if not Lv.is_empty() and float(Lv.z) >= HIDE_Z and float(Lv.x) > 11.5 - 3.5:
			air_draw(S, Lv)


## Behind the locked roll door (module not bought): the 1-tile mouth through the rock rim, laid open like the services
## room - floor, cut-low side walls and a cut-low blank end wall where the taxi tunnel would be bored; cut rock round it.
static func mouth(S: Array) -> void:
	var sl := M.part(S, 0)
	var rock := Color8(66, 60, 52)
	var wl := Color8(96, 100, 96)
	bx(sl, 7.0, 10.0, -0.75, 0.0, -0.6, 0.0, Color8(78, 82, 78), Vector3.ZERO, {"edge": false})
	bx(sl, 6.75, 7.0, -1.0, -0.3, -1.4, 0.4, wl)
	bx(sl, 10.0, 10.25, -1.0, -0.3, -1.4, 0.4, wl)
	bx(sl, 6.75, 10.25, -1.0, -0.75, -1.4, 0.4, wl)
	bx(sl, 6.6, 10.98, -4.6, -1.0, -1.4, 0.15, rock)   # (x 11.0 on: the cradle tube's west lining, fl-seraph-10)
	bx(sl, 10.25, 12.0, -1.0, -0.02, -1.4, 0.15, rock)
	bx(sl, 10.0, 10.25, -0.3, -0.02, -1.4, 0.15, rock)
	var pm := M.part(S, -1)
	haz(pm, Vector3(7.0, -0.74, 0.02), Vector3(10.0, -0.74, 0.02), 12, Vector3(0, 0, 1))

