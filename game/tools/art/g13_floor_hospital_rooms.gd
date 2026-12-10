extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5 air wing: UA-04 HOSPITAL FLOOR WITH ITS SERVICES LIFT LANDING, MEDICAL STORE AND GAS PLANT. The live
## hospital floor (its spec and hall, from g13_floor_hospital.gd, all its loops running) with the rooms behind its
## rolling north door [5, 7] drawn attached and laid open (roof off), joined through the 1-tile rock rim and the door
## passage, the way g13_floor_wyvern_lift.gd shows the Wyvern lift room. The medical services lift is its own shaft
## (pit x 7.2..9.8, y -11.8..-9.2), separate from the Wyvern weapons lift: medicine plant and stores up to the Seraph
## flight floor.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=hospital_rooms --frames=0-31 --out=<abs dir>
##
## ROOMS (tiles; 1 tile = 4 m; rooms 7.35 m high). The hall's north wall hides room floor south of y -3.25 (and low
## things south of about y -3); the strip y -3.25..-1 holds only the cart lane to the door.
##   SERVICES LANDING AND MEDICAL STORE  x 2..10, y -13..-1 (32 x 48 m). Flow from the lift (north) to the door (south):
##     lift pit [7.2, 9.8, -11.8, -9.2] | IN lane x 9.15 and OUT lane x 7.85 (y -9.2..-5.3) | pallet gantry over the
##     whole south half (runways y -9.0 / -4.0) | cold-chain cells x 2.7..5.4 at y -6.6 | clean supplies racking (north
##     west) | waste hold x 5.9..7.3 beside the OUT lane | cart dock (6.0, -4.5) on the line of the door
##   MEDICAL GAS PLANT  x 10..14, y -13..-1 (16 x 48 m), wall to wall with the lift shaft (cylinders come up on it):
##     oxygen manifold (duty and standby banks) on the north wall, full and empty cylinder cages, vacuum pumps, medical
##     air compressors, alarm and valve panels; the three gas risers run along the dividing wall to the hall's gas main.
##
## LOOP (PH 0..1, 32 frames, locked to the hospital floor: its blood bank robot unloads the cart .32-.78)
##   rolling door      opens .10-.22 | shuts .85-.97 (several frames each way)
##   robot cart        dock -> blood bank .15-.30 | there .30-.79 (boxes unloaded) | back .79-.90 to the OUT lane foot
##                     | rolls the empty pallet onto the lane .90-.93 | to the dock .93-.97 | blood loaded .99-1.12
##   lift platform     up from -14 m .16-.26 with a cold-chain pallet SP | level .26-.42 | down .42-.52 with the waste
##                     pallet WP (hidden below, the next SP is put on it at the stores floor)
##   landing gate      lifts .26-.28 | drops .40-.42 (only while the platform is level: interlock)
##   IN lane           SP platform -> lane foot .28-.38
##   OUT lane          WP lane foot -> platform .29-.40
##   waste robot       loads four bins onto the empty pallet .95-.20
##   gantry            SP lane foot -> cold cell C4 .41-.61 | ordered blood C4 -> cart .93-1.14
##   casualty lifts    the hospital floor's own cars (A away .58-.88, B away .92-1.06); counterweights move opposite
const H = preload("res://tools/art/g13_floor_hospital.gd")
const R1 := [1.0, 15.0, -12.0, -1.0]
const R2 := [10.0, 15.0, -12.0, -1.0]   # the gas plant end of the room (its own floor)
const PIT := [7.2, 9.8, -11.8, -9.2]
const LIN := 9.15            # IN lane x
const LOUT := 7.85           # OUT lane x
const LFOOT := -5.6          # pallet place at the lane foot
const PLY := -10.5           # pallet place on the platform
const DOCK := Vector2(6.0, -4.5)
const OSTAND := Vector2(7.85, -4.55)   # cart stands here to roll the empty pallet onto the OUT lane
const C4 := Vector2(5.05, -6.6)        # the cold cell the gantry serves
const CELLX := [2.95, 3.65, 4.35, 5.05]
const BB := Vector2(6.0, 1.05)         # the cart's stop at the blood bank (the hospital floor's own)
const ROOMF := Color8(110, 114, 110)
const GASF := Color8(104, 110, 108)
const COLD := Color8(226, 232, 236)
const SHARPS := Color8(236, 196, 40)
const CLIN := Color8(214, 110, 40)
const O2W := Color8(232, 234, 230)
const LMP_OK := Color8(110, 220, 120)
const LMP_ST := Color8(230, 60, 40)
const LMP_OFF := Color8(50, 56, 54)


static func spec() -> Dictionary:
	var s: Dictionary = H.spec()
	var tubes: Array = []
	for t in s.tubes:
		if String(t.get("kind", "")) == "room":
			continue   # the stub lift room: replaced by the attached rooms
		var t2: Dictionary = t.duplicate()
		t2["build"] = _pit_a_build if Array(t.rect) == H.LIFT_A else _pit_b_build
		tubes.append(t2)
	tubes.append({"kind": "shaft", "axis": "n", "rect": R1, "gate": [5, 7], "deep": false, "build": _r1_build, "cross": _r1_cross})
	s.tubes = tubes
	s.name = "UA-04 HOSPITAL FLOOR - SERVICES LIFT LANDING - MEDICAL STORE - GAS PLANT"
	s.file = "floor_hospital_rooms"
	s["sub"] = "THE LIVE HOSPITAL FLOOR WITH THE ROOMS BEHIND ITS ROLLING DOOR LAID OPEN - STORE 32 X 48 M - GAS PLANT 16 X 48 M - 4 M TILE - 1.8 M SOLDIER = 18 PX"
	s.key = 11
	s.hall = _lhall
	s.closeups = _closeups()
	s.strip = _strip()
	s.strip_at = [7.0, -6.5, 2.0]
	s.strip_size = [434, 280]
	return s


static func _pit_a_build(S: Array, _t: Dictionary) -> void:
	pit_buffers(S, H.LIFT_A)


static func _pit_b_build(S: Array, _t: Dictionary) -> void:
	pit_buffers(S, H.LIFT_B)


static func _closeups() -> Array:
	return [
		{"at": [8.3, -9.4, 0.0], "size": [430, 260], "frame": 7, "title": "SERVICES LIFT - THE LINEAR-MOTOR PLATFORM RISES WITH A COLD-CHAIN PALLET - LANDING GATE DOWN"},
		{"at": [5.2, -5.6, 1.6], "size": [430, 260], "frame": 2, "title": "PALLET GANTRY - ORDERED BLOOD FROM COLD CELL C4 TO THE ROBOT CART AT ITS CHARGER"},
		{"at": [10.9, -8.4, 1.4], "size": [430, 260], "frame": 11, "title": "MEDICAL GAS PLANT - OXYGEN MANIFOLD - CYLINDER CAGES - VACUUM - MEDICAL AIR"},
		{"at": [4.6, 11.0, 2.2], "size": [430, 260], "frame": 22, "title": "CASUALTY LIFT A UP AT THE FLIGHT FLOOR - COUNTERWEIGHT DOWN - GATES SHUT - LAMPS RED"},
	]


static func _strip() -> Array:
	return [
		{"frame": 7, "text": "THE MEDICAL SERVICES LIFT BRINGS A COLD-CHAIN PALLET UP FROM THE STORES ON ITS LINEAR MOTOR", "at": [8.5, -9.5, 0.0]},
		{"frame": 10, "text": "THE LANDING GATE LIFTS - POWERED ROLLERS RUN THE PALLET DOWN THE IN LANE", "at": [8.5, -7.5, 0.5]},
		{"frame": 17, "text": "THE GANTRY SETS IT IN COLD CELL C4 - THE LID SLIDES SHUT", "at": [5.6, -6.6, 1.5]},
		{"frame": 1, "text": "AN ORDER COMES IN - THE GANTRY LIFTS BLOOD OUT OF C4 ONTO THE ROBOT CART", "at": [5.6, -5.5, 1.5]},
		{"frame": 8, "text": "THE DOOR HAS ROLLED UP OVER FOUR FRAMES - THE CART DRIVES OUT INTO THE HOSPITAL", "at": [6.0, -1.2, 1.0]},
		{"frame": 16, "text": "AT THE BLOOD BANK THE ROBOT ARM FILLS THE FRIDGES FROM THE CART", "at": [6.0, 1.5, 1.0]},
		{"frame": 29, "text": "THE CART BRINGS THE EMPTY PALLET BACK AND ROLLS IT ONTO THE OUT LANE", "at": [7.0, -4.2, 1.0]},
		{"frame": 12, "text": "WASTE BINS LOADED BY THE ROBOT - THE PALLET RIDES THE OUT LANE AND GOES DOWN THE LIFT", "at": [8.0, -8.0, 0.5]},
	]
# ================================================================== tracks
static func door_open() -> float:
	return float(trk([[0.10, 0.0], [0.22, 1.0], [0.85, 1.0], [0.97, 0.0]]))


static func plat_z() -> float:
	return float(trk([[0.16, -14.0], [0.26, 0.0], [0.42, 0.0], [0.52, -14.0]]))


static func lgate() -> float:   # landing gate on the lane side of the pit: up only while the platform is level
	return float(trk([[0.26, 0.0], [0.28, 1.0], [0.40, 1.0], [0.42, 0.0]]))


## Gantry: Vector3(x, y tiles, z of the bottom of the pallet in the clamp, metres).
static func gantry_at() -> Vector3:
	var park := Vector3(6.9, -7.0, 2.6)
	var inh := Vector3(LIN, LFOOT, 2.6)
	var c4 := Vector3(C4.x, C4.y, 2.6)
	var dk := Vector3(DOCK.x, DOCK.y, 2.6)
	var lo3 := Vector3(0, 0, 2.3)
	var lo1 := Vector3(0, 0, 2.1)
	return trk([[0.36, park], [0.41, inh], [0.44, inh - lo3], [0.46, inh - lo3], [0.49, inh], [0.53, c4], [0.56, c4 - lo3],
		[0.58, c4 - lo3], [0.61, c4], [0.66, park], [0.93, park], [0.965, c4], [0.99, c4 - lo3], [1.01, c4 - lo3], [1.04, c4],
		[1.08, dk], [1.10, dk - lo1], [1.12, dk - lo1], [1.14, dk], [1.18, park]])


## The robot cart: {p, yaw, load} (load 0 none, 1 full blood pallet, 2 empty pallet deck).
static func cart_at() -> Dictionary:
	var u := PH
	if u >= 0.15 and u < 0.30:
		var q := along([DOCK, BB], ss(0.15, 0.30, u))
		return {"p": q.p, "yaw": PI * 0.5, "load": 1}
	if u >= 0.30 and u < 0.79:
		return {"p": BB, "yaw": PI * 0.5, "load": 1}
	if u >= 0.79 and u < 0.90:
		var q2 := along([BB, Vector2(6.0, -3.3), Vector2(7.2, -3.6), Vector2(7.85, -4.0), OSTAND], ss(0.79, 0.90, u))
		return {"p": q2.p, "yaw": float(q2.yaw) + PI, "load": 2}
	if u >= 0.90 and u < 0.93:
		return {"p": OSTAND, "yaw": PI * 0.5, "load": 0}
	if u >= 0.93 and u < 0.97:
		var q3 := along([OSTAND, Vector2(7.2, -4.1), Vector2(6.5, -4.2), DOCK], ss(0.93, 0.97, u))
		return {"p": q3.p, "yaw": float(q3.yaw), "load": 0}
	return {"p": DOCK, "yaw": PI * 0.5, "load": 0 if (u >= 0.97 or u < 0.11) else 1}


# ================================================================== the live hall (the hospital floor's, door re-timed)
static func _lhall(S: Array) -> void:
	_shell(S)
	H.theatre(S, 7.7, 11.1, 9.25, 1.0, 0.0)
	H.theatre(S, 11.1, 14.5, 12.15, 1.0 if (PH >= 0.88 or PH < 0.36) else 0.0, 0.31)
	H.theatre(S, 14.5, 17.5, 15.65, 1.0, 0.67)
	H.blood_pharmacy(S)
	H.quarantine(S, PH < 0.04 or PH >= 0.51, ss(0.0, 0.04, PH) if PH < 0.5 else 0.0)
	H.airlock(S)
	H.unload_arm(S)
	H.walkers(S)
	H.main_lift(S)
	H.triage(S, ss(0.02, 0.1, PH))
	H.recovery(S, 1 if PH < 0.06 else (2 if PH >= 0.34 else 0), ss(0.0, 0.06, PH) if PH < 0.06 else 0.0,
		1 if (PH < 0.03 or PH >= 0.16) else 0, ss(0.0, 0.03, PH) if PH < 0.03 else 0.0)
	H.prosthetics(S)
	H.morgue(S, float(trk([[0.02, 0.0], [0.06, 1.0], [0.12, 1.0], [0.16, 0.0]])), PH >= 0.09 and PH < 0.16)
	H.relay(S)
	H.resus(S)
	H.icu(S, PH < 0.08 or PH >= 0.58)
	var tri := 4 if (PH < 0.72 or PH >= 0.88) else 3
	var res := 3 if (PH < 0.68 or PH >= 0.86) else 2
	var th := 3 if (PH >= 0.88 or PH < 0.36) else 2
	var iu := 6 if (PH < 0.08 or PH >= 0.58) else 5
	var rec := 12 - (1 if (PH >= 0.03 and PH < 0.16) else 0) - (1 if (PH >= 0.06 and PH < 0.34) else 0)
	var qn := 2 if (PH < 0.04 or PH >= 0.51) else 1
	var mg := 4 if (PH >= 0.09 and PH < 0.9) else 3
	H.status_board(M.part(S, 1), 7.45, 9.7, [[4, tri], [4, res], [3, th], [6, iu], [12, rec], [2, qn], [1, 1], [9, mg]])
	H.oxygen_plant(S)
	casualty_machinery(S)
	room_labels()


## The hospital floor's _shell with the rolling door on this view's timing (it rolls up and down over four frames).
static func _shell(S: Array) -> void:
	wall_services(S, [[5, 7]], [], false)
	door(S, "n", 5.0, 7.0, door_open(), 4.5, Color8(206, 210, 204), RED)
	H.lift_frame(S, H.LIFT_A)
	H.lift_frame(S, H.LIFT_B)
	var pt := M.part(S, 1)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(0, 1, 0))
	H.wally(pt, 5.3, 0.3, 4.4)
	H.wallx(pt, 4.4, 5.3, 7.7, [[5.5, 6.3]])
	for xw in [7.7, 11.1, 14.5]:
		H.wally(pt, xw, 0.3, 4.4, [], 2.7)
	H.wallx(pt, 4.4, 7.7, 17.5, [[8.9, 9.6], [11.8, 12.5], [15.3, 16.0]], 2.7)
	H.wally(pt, 17.55, 0.3, 4.4, [], 2.9)
	H.wally(pt, 19.95, 0.3, 4.4, [], 2.9)
	H.wallx(pt, 2.9, 17.55, 19.95, [[17.9, 18.8]], 2.9)
	H.wallx(pt, 4.4, 17.55, 19.95, [[17.9, 18.8]], 2.9)
	H.wally(pt, 17.9, 2.9, 4.4, [], 2.9)
	H.wally(pt, 18.8, 2.9, 4.4, [], 2.9)
	H.wallx(pt, 5.2, 5.2, 13.6, [[5.45, 6.0], [12.6, 13.2]])
	H.wally(pt, 5.2, 5.2, 9.1, [[6.85, 7.6]])
	H.wally(pt, 13.6, 5.2, 9.1, [[6.85, 7.6]])
	H.wallx(pt, 9.1, 5.2, 13.6, [[6.3, 8.05]])
	H.wallx(pt, 5.2, 14.6, 19.95)
	H.wally(pt, 14.6, 5.2, 9.1, [[7.4, 8.2]])
	H.wallx(pt, 9.1, 14.6, 19.95, [[15.6, 16.3]])
	H.wallx(pt, 9.6, 7.3, 10.5, [[9.0, 10.0]])
	H.wally(pt, 7.3, 9.6, 13.8, [[12.5, 13.45]])
	H.wally(pt, 10.5, 9.6, 13.8, [[11.2, 12.2]])
	H.wallx(pt, 9.6, 10.5, 14.7, [[13.85, 14.5]])
	H.wally(pt, 14.7, 9.6, 13.8, [], 2.4)
	H.wallx(pt, 9.6, 14.7, 19.95, [[15.1, 15.8]], 2.4)
	H.wally(pt, 3.0, 5.3, 8.7, [[6.55, 7.45]])
	H.wallx(pt, 5.3, 0.3, 3.0)
	H.wallx(pt, 8.7, 0.3, 3.0)


# ================================================================== the attached rooms
## Store floor slab with the shaft hole left open, the dividing wall's foot, floor marks; then the machines.
static func _r1_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	var e := {"edge": false}
	bx(pt, R1[0], R2[0], R1[2], PIT[2], -0.4, 0.0, ROOMF, Vector3.ZERO, e)
	bx(pt, R1[0], R2[0], PIT[3], R1[3], -0.4, 0.0, ROOMF, Vector3.ZERO, e)
	bx(pt, R1[0], PIT[0], PIT[2], PIT[3], -0.4, 0.0, ROOMF, Vector3.ZERO, e)
	bx(pt, PIT[1], R2[0], PIT[2], PIT[3], -0.4, 0.0, ROOMF, Vector3.ZERO, e)
	floor_marks(S)
	_r2_build(S, _t)
	shaft(S)
	lplatform(S)
	headframe(S)
	lanes(S)
	pallet_gantry(S)
	cold_store(S)
	waste_hold(S)
	store_misc(S)


## Cold-chain store: four insulated pallet cells (2.4 m, white panels) along x at y -6.6 with sliding lids, a
## condensing unit with a turning fan, a temperature panel. The gantry serves cell C4 (nearest the dock).
static func cold_store(S: Array) -> void:
	var pt := M.part(S, 1)
	var y0 := C4.y - 0.35
	var y1 := C4.y + 0.35
	var x0: float = CELLX[0] - 0.33
	var x1: float = CELLX[3] + 0.33
	bx(pt, x0, x1, y0, y0 + 0.05, 0.0, 1.9, COLD)
	for i in 5:
		var xw := x0 + i * 0.7
		bx(pt, xw - 0.03, xw + 0.03, y0, y1, 0.0, 1.9, Color8(200, 208, 214))
	bx(pt, x0, x1, y1 - 0.04, y1, 0.0, 0.35, COLD)   # kick plate on the open (south) face
	var u := PH
	var lid4 := maxf(float(trk([[0.50, 0.0], [0.53, 1.0], [0.60, 1.0], [0.63, 0.0]])), float(trk([[0.93, 0.0], [0.96, 1.0], [1.03, 1.0], [1.06, 0.0]])))
	for i in 4:
		var cx: float = CELLX[i]
		bx(pt, cx - 0.3, cx + 0.3, y0 + 0.05, y1, 0.0, 0.06, Color8(60, 80, 96))
		var has := i != 3 or (u >= 0.57 and u < 0.995)
		if has:
			pallet_at(pt, cx, C4.y, 0.3, 6)
		var lid := lid4 if i == 3 else 0.0
		var lx := cx + 0.62 * lid
		bx(pt, lx - 0.31, lx + 0.31, y0, y1, 1.9, 2.0, Color8(214, 222, 228))
		bx(pt, cx - 0.1, cx + 0.1, y1 + 0.001, y1 + 0.01, 1.5, 1.62, Color8(70, 190, 230) if lid < 0.5 else Color8(236, 180, 40))
	bx(pt, x0, x1 + 0.7, y0 - 0.06, y0, 1.95, 2.05, STEEL)   # lid rail (lid parks east over the next cell)
	bx(pt, 2.08, 2.55, y0, y1, 0.0, 1.5, Color8(170, 178, 182))   # condensing unit
	var fc := Vector3(2.32, y1 + 0.005, 0.8)
	for k in 3:
		var a := TAU * (PH * 12.0 + k / 3.0)
		ln(pt, fc, fc + Vector3(cos(a) * 0.15, 0.0, sin(a) * 0.5), STEEL_D, Vector3(0, 1, 0))
	rod(pt, Vector3(2.3, y0 + 0.1, 1.5), Vector3(2.3, y0 + 0.1, 2.2), 0.04, WHITE)
	rod(pt, Vector3(2.3, y0 + 0.1, 2.2), Vector3(x1, y0 + 0.1, 2.2), 0.04, WHITE)


## Waste hold beside the OUT lane: a mesh cage of sealed sharps and clinical-waste bins (from the wards), a gravity
## roller that feeds one bin at a time to the pick point, and the robot arm that loads them onto the empty pallet.
static func waste_hold(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 5.9, 7.3, -8.85, -6.35, 0.0, 0.05, STEEL_D)
	for xc in [5.9, 7.3]:
		bx(pt, xc - 0.02, xc + 0.02, -8.85, -6.35, 0.0, 2.2, STEEL)
	bx(pt, 5.9, 7.3, -8.87, -8.83, 0.0, 2.2, STEEL)
	for i in 2:
		for j in 6:
			var cx := 6.25 + i * 0.55
			var cy := -8.55 + j * 0.36
			var col := SHARPS if (i + j) % 2 == 0 else CLIN
			bx(pt, cx - 0.14, cx + 0.14, cy - 0.12, cy + 0.12, 0.05, 1.0, col)
			bx(pt, cx - 0.15, cx + 0.15, cy - 0.13, cy + 0.13, 1.0, 1.07, col.darkened(0.3))
	var xm := 5.95
	while xm < 7.3:   # mesh on the open south face, a gap where the roller leaves
		if xm < 6.55 or xm > 6.95:
			ln(pt, Vector3(xm, -6.35, 0.05), Vector3(xm, -6.35, 2.2), Color8(150, 156, 156), Vector3(0, 1, 0))
		xm += 0.12
	bx(pt, 5.9, 7.3, -6.37, -6.33, 2.15, 2.2, STEEL)
	bed_rollers(pt, 6.75, -6.4, -5.45, 0.0, false)   # gravity roller to the pick point
	var u := PH if PH >= 0.9 else PH + 1.0
	if bins_on() < 4:
		bx(pt, 6.61, 6.89, -5.72, -5.48, 0.32, 1.27, SHARPS if bins_on() % 2 == 0 else CLIN)
	var s := 0.0
	var carrying := false
	for t in [0.99, 1.06, 1.13, 1.19]:
		var b := ss(t - 0.035, t, u) * (1.0 - ss(t, t + 0.03, u))
		if b > s:
			s = b
			carrying = u < t
	var tip := robot2(pt, 7.3, -5.6, lerpf(PI, 0.0, s), 1.3, 0.2 - 0.4 * s)
	if carrying and s > 0.05:
		bx(pt, tip.x - 0.07, tip.x + 0.07, tip.y - 0.06, tip.y + 0.06, tip.z - 0.95, tip.z, SHARPS)


## Clean supplies racking, the pick table, the cart dock and charger, the store console, fire foam, the lift drives.
static func store_misc(S: Array) -> void:
	var pt := M.part(S, 1)
	var sup := [WHITE, MINT, Color8(120, 150, 210), Color8(200, 80, 70)]
	rack(pt, 1.2, 5.15, -11.9, -11.45, 4.4, sup, 3)
	rack(pt, 1.2, 5.6, -10.75, -10.3, 4.4, sup, 5)
	rack(pt, 1.2, 5.6, -9.6, -9.15, 3.4, sup, 7)
	# pick table: totes made up to the ward orders; the store tech picks, a second tech walks the aisles
	bx(pt, 3.0, 4.6, -7.75, -7.35, 0.0, 0.9, STEEL_L)
	for i in 4:
		bx(pt, 3.1 + i * 0.38, 3.4 + i * 0.38, -7.7, -7.4, 0.9, 1.15, Color8(60, 140, 200) if i % 2 == 0 else Color8(220, 200, 90))
	fig(S, WORKER, 3.8, -7.15, 6, "act_%d" % (int(PH * 16.0) % 2))
	var t := fposmod(PH * 2.0, 1.0)
	var aisle := [Vector2(5.5, -11.1), Vector2(1.6, -11.1), Vector2(1.6, -9.95), Vector2(5.5, -9.95)]
	walk(S, WORKER, aisle if t < 0.5 else H._rev(aisle), ss(0.02, 0.45, t) if t < 0.5 else ss(0.52, 0.95, t))
	# cart dock: floor contacts and a charger pillar; its lamp pulses while the cart charges
	bx(pt, DOCK.x - 0.42, DOCK.x - 0.3, DOCK.y - 0.12, DOCK.y + 0.12, 0.0, 1.3, Color8(90, 100, 110))
	bx(pt, DOCK.x - 0.3, DOCK.x - 0.27, DOCK.y - 0.06, DOCK.y + 0.06, 0.25, 0.4, YEL)
	var on := PH >= 0.97 or PH < 0.15
	bx(pt, DOCK.x - 0.4, DOCK.x - 0.32, DOCK.y + 0.12, DOCK.y + 0.13, 1.0, 1.18,
		Color8(70, 190, 90).lerp(Color8(150, 255, 160), 0.5 + 0.5 * osc(8.0)) if on else Color8(60, 70, 66))
	# store console: lift calls, cell temperatures, the gantry and cart jobs
	cabinet(pt, 2.4, 3.5, -4.85, -4.5, 1.1, Color8(80, 90, 96))
	for i in 3:
		bx(pt, 2.5 + i * 0.33, 2.78 + i * 0.33, -4.62, -4.58, 1.1, 1.5, SCREEN.darkened(0.15 * i))
	fig(S, WORKER, 2.95, -4.2, 6, "act_%d" % (int(PH * 8.0) % 2))
	# roll cages of picked ward orders waiting for the porters, and a stack of spare empty pallets
	for i in 3:
		var rx := 3.9 + i * 0.45
		bx(pt, rx - 0.17, rx + 0.17, -4.85, -4.45, 0.05, 1.7, Color8(150, 156, 156))
		bx(pt, rx - 0.15, rx + 0.15, -4.8, -4.5, 0.15, 1.4, [WHITE, MINT, Color8(120, 150, 210)][i])
		bx(pt, rx - 0.18, rx + 0.18, -4.86, -4.44, 0.0, 0.08, STEEL_D)
	for k in 6:
		bx(pt, 1.3, 1.6, -6.1, -5.85, k * 0.15, k * 0.15 + 0.12, Color8(150, 120, 80))
	# fire: deluge main and spray heads on the west and north walls, a foam monitor, a hose reel and extinguisher
	beam(pt, Vector3(1.25, -11.75, 6.7), Vector3(1.25, -1.2, 6.7), 0.18, 0.18, FOAMC)
	beam(pt, Vector3(1.25, -11.75, 6.7), Vector3(6.8, -11.75, 6.7), 0.18, 0.18, FOAMC)
	for k in 6:
		var y := -11.2 + k * 1.6
		rod(pt, Vector3(1.25, y, 6.6), Vector3(1.6, y, 6.3), 0.05, FOAMC)
		cz(pt, 1.62, y, 6.15, 6.3, 0.09, STEEL_L, 6, 0.14)
	cz(pt, 2.45, -5.7, 0.0, 1.3, 0.12, FOAMC, 8)
	rod(pt, Vector3(2.45, -5.7, 1.35), Vector3(2.85, -5.4, 1.6), 0.07, FOAMC)
	bx(pt, 2.3, 2.6, -5.85, -5.55, 0.0, 0.15, STEEL_D)
	bx(pt, 1.0, 1.12, -7.9, -7.3, 0.6, 1.8, Color8(190, 50, 40))
	cz(pt, 1.14, -7.6, 1.0, 1.4, 0.14, Color8(220, 70, 50), 8)
	cz(pt, 1.2, -7.1, 0.0, 0.7, 0.08, Color8(200, 40, 36), 6)
	# lift drives on the north wall behind the shaft: inverters for the stator sections, regen brake, bus duct
	var run := (PH >= 0.16 and PH < 0.26) or (PH >= 0.42 and PH < 0.52)
	for i in 4:
		var xc := 5.3 + i * 0.42
		cabinet(pt, xc, xc + 0.4, -11.98, -11.5, 2.3, Color8(80, 88, 96), SCREEN if run else SCREEN.darkened(0.5))
	bx(pt, 5.3, 6.98, -11.98, -11.55, 2.3, 2.8, STEEL_D)
	for k in 9:
		ln(pt, Vector3(5.4 + k * 0.18, -11.54, 2.4), Vector3(5.4 + k * 0.18, -11.54, 2.7), Color8(190, 70, 40) if run else HAZ_K, Vector3(0, 1, 0))
	beam(pt, Vector3(6.95, -11.8, 5.2), Vector3(5.3, -11.8, 5.2), 0.35, 0.3, Color8(60, 70, 90))
	fig(S, WORKER, 9.85, -7.4, 5, "act_%d" % (int(PH * 8.0 + 1) % 2))


## The shaft below the landing: walls darkening with depth, the linear-motor stators on the north wall, guide columns
## on the west wall, green landing lights every 3 m, a dark bottom (the stores floor, 14 m down).
static func shaft(S: Array) -> void:
	var pt := M.part(S, 0)
	var x0: float = PIT[0]
	var x1: float = PIT[1]
	var y0: float = PIT[2]
	var y1: float = PIT[3]
	for b in [[0.0, -4.0, 0.62], [-4.0, -8.0, 0.42], [-8.0, -14.5, 0.22]]:
		var col: Color = LINING.darkened(1.0 - float(b[2]))
		bx(pt, x0 - 0.2, x0, y0 - 0.2, y1, b[1], b[0], col, Vector3.ZERO, {"edge": false})
		bx(pt, x0, x1, y0 - 0.2, y0, b[1], b[0], col, Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y0, y1, -14.8, -14.5, Color8(16, 18, 20), Vector3.ZERO, {"edge": false})
	var pq := M.part(S, 1)
	for xx in [7.75, 9.25]:   # stator rails: blue coil sections on a steel column
		bx(pq, xx - 0.1, xx + 0.1, y0, y0 + 0.14, -14.5, 0.0, STEEL_L)
		bx(pq, xx - 0.05, xx + 0.05, y0 + 0.14, y0 + 0.2, -14.5, -0.05, BLUE.darkened(0.2))
		for k in 9:
			ln(pq, Vector3(xx - 0.05, y0 + 0.21, -13.5 + k * 1.5), Vector3(xx + 0.05, y0 + 0.21, -13.5 + k * 1.5), BLUE.lightened(0.3), Vector3(0, 1, 0))
	for yy in [-11.2, -9.8]:
		bx(pq, x0, x0 + 0.14, yy - 0.1, yy + 0.1, -14.5, 0.0, STEEL_L)
	for k in 4:
		var z := -1.6 - k * 3.0
		var c := Color8(120, 230, 150).darkened(0.18 * k)
		pg(pq, [Vector3(x0 + 0.01, -10.65, z), Vector3(x0 + 0.01, -10.35, z), Vector3(x0 + 0.01, -10.35, z + 0.2), Vector3(x0 + 0.01, -10.65, z + 0.2)], c, Vector3(1, 0, 0))
		pg(pq, [Vector3(8.35, y0 + 0.01, z), Vector3(8.65, y0 + 0.01, z), Vector3(8.65, y0 + 0.01, z + 0.2), Vector3(8.35, y0 + 0.01, z + 0.2)], c, Vector3(0, 1, 0))


## Platform: deck, linear-motor movers on the stators, under-frame, a powered roller bed under each lane, sill bolts.
static func lplatform(S: Array) -> void:
	var z := plat_z()
	var pt := M.part(S, 1)
	lift_platform(S, 7.3, 9.7, -11.7, -9.3, z, Color8(70, 76, 80))
	for xx in [7.75, 9.25]:
		bx(pt, xx - 0.2, xx + 0.2, -11.65, -11.52, z - 1.7, z - 0.2, BLUE)
	bx(pt, 7.7, 9.3, -11.4, -9.6, z - 2.0, z - 0.35, STEEL_D.darkened(0.25))
	var run := (PH >= 0.28 and PH < 0.40)
	for lx in [LOUT, LIN]:
		bed_rollers(pt, lx, -11.6, -9.35, z, run)
	var lk := float(trk([[0.26, 0.0], [0.27, 1.0], [0.41, 1.0], [0.42, 0.0]]))
	for xx in [7.6, 9.4]:
		bx(pt, xx - 0.06, xx + 0.06, -9.3, -9.3 + 0.22 * lk, z - 0.3, z - 0.15, YEL)
	if PH < 0.28 or PH >= 0.52:
		pallet_at(pt, LIN, PLY, z + 0.3, 6)
	if PH >= 0.40 and PH < 0.52:
		pallet_at(pt, LOUT, PLY, z + 0.3, 0, 4)


## A powered roller bed along y at x (0.35 tiles wide), tops at z + 0.3; the dashes step along while it runs.
static func bed_rollers(pt: Dictionary, x: float, y0: float, y1: float, z: float, run := false) -> void:
	for s in [-1.0, 1.0]:
		bx(pt, x + s * 0.175 - 0.012, x + s * 0.175 + 0.012, y0, y1, z + 0.18, z + 0.32, YEL)
	var y := y0 + 0.06
	var k := 0
	while y < y1 - 0.03:
		ln(pt, Vector3(x - 0.16, y, z + 0.3), Vector3(x + 0.16, y, z + 0.3), STEEL if run and (k + int(PH * 64.0)) % 3 == 0 else STEEL_L)
		y += 0.1
		k += 1
	var yl := y0 + 0.2
	while yl < y1:
		bx(pt, x - 0.15, x + 0.15, yl - 0.02, yl + 0.02, z, z + 0.18, STEEL_D)
		yl += 0.9


## Headframe over the pit (four columns, ring beams at the roof line) and the hoistway casing going on up to the floors
## above; guard rails round three sides of the pit; the landing gate on the lane side (lifts only with the platform level).
static func headframe(S: Array) -> void:
	var pt := M.part(S, 1)
	for p in [Vector2(7.0, -12.0), Vector2(10.0, -12.0), Vector2(7.0, -9.0), Vector2(10.0, -9.0)]:
		bx(pt, p.x - 0.1, p.x + 0.1, p.y - 0.1, p.y + 0.1, 0.0, WHM, STEEL)
	bx(pt, 7.0, 10.0, -12.12, -11.88, WHM - 0.6, WHM, STEEL)   # head beam (the near ring beams are left off to keep the pit in view)
	var cc := LINING.darkened(0.25)
	bx(pt, 7.0, 10.0, -12.12, -11.92, WHM, WHM + 1.4, cc)
	haz(pt, Vector3(7.0, -11.91, WHM + 0.2), Vector3(10.0, -11.91, WHM + 0.2), 10, Vector3(0, 1, 0))
	for e in [[Vector3(7.05, -11.95, 1.1), Vector3(7.05, -9.05, 1.1)], [Vector3(7.05, -11.95, 1.1), Vector3(9.95, -11.95, 1.1)],
			[Vector3(9.95, -11.95, 1.1), Vector3(9.95, -9.05, 1.1)]]:
		ln(pt, e[0], e[1], YEL)
		ln(pt, e[0] - Vector3(0, 0, 0.55), e[1] - Vector3(0, 0, 0.55), YEL)
	var g := lgate()
	var zl := 1.6 * g
	for xp in [7.08, 9.86]:   # gate posts with the interlock lamps
		bx(pt, xp, xp + 0.06, -9.0, -8.94, 0.0, 3.0, YEL)
		bx(pt, xp - 0.02, xp + 0.08, -8.93, -8.9, 2.6, 2.85, LMP_OK if (plat_z() > -0.02) else LMP_ST)
	bx(pt, 7.08, 9.92, -9.0, -8.94, 2.9, 3.0, YEL)
	bx(pt, 7.15, 9.85, -8.98, -8.96, zl + 0.1, zl + 0.16, STEEL)
	bx(pt, 7.15, 9.85, -8.98, -8.96, zl + 1.2, zl + 1.26, STEEL)
	var xs := 7.25
	while xs < 9.8:
		ln(pt, Vector3(xs, -8.95, zl + 0.16), Vector3(xs, -8.95, zl + 1.2), STEEL_L, Vector3(0, 1, 0))
		xs += 0.12


static func _r2_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	bx(pt, R2[0], R2[1], R2[2], R2[3], -0.4, 0.0, GASF, Vector3.ZERO, {"edge": false})
	var c := Color8(120, 126, 124)
	for k in range(1, 5):
		ln(pt, Vector3(R2[0] + k, R2[2], 0.01), Vector3(R2[0] + k, R2[3], 0.01), c)
	for k in range(1, 11):
		ln(pt, Vector3(R2[0], R2[2] + k, 0.01), Vector3(R2[1], R2[2] + k, 0.01), c)


	gas_plant(S)


## A medical cylinder (J size: 0.26 m across, 1.6 m) at (x, y): body, shoulder colour, valve.
static func cyl(pt: Dictionary, x: float, y: float, body: Color, shoulder: Color, h := 1.6) -> void:
	cz(pt, x, y, 0.05, h - 0.25, 0.13, body, 8)
	cz(pt, x, y, h - 0.25, h - 0.05, 0.13, shoulder, 8, 0.07)
	cz(pt, x, y, h - 0.05, h + 0.08, 0.04, Color8(70, 74, 76), 6)


## Medical gas plant: oxygen manifold (duty and standby banks, header, auto changeover), full and empty cylinder
## cages, the doorway to the lift landing, vacuum pumps and receiver, medical air compressors and dryers, the alarm and
## valve panel; three risers (oxygen, air, vacuum) run along the dividing wall to the hall's gas main.
static func gas_plant(S: Array) -> void:
	var pt := M.part(S, 1)
	var duty_a := PH < 0.5
	for b in 2:
		var x0 := 10.15 + b * 1.65
		for row in 2:
			var yy := -11.85 + row * 0.25
			for i in 12:
				cyl(pt, x0 + 0.05 + i * 0.1, yy, O2W, O2W.darkened(0.08) if b == 0 else O2W)
		for zr in [0.8, 1.3]:
			bx(pt, x0, x0 + 1.2, -11.47, -11.43, zr, zr + 0.05, STEEL)
		for xr in [x0, x0 + 1.17]:
			bx(pt, xr, xr + 0.04, -11.98, -11.43, 0.0, 1.4, STEEL_D)
		rod(pt, Vector3(x0, -11.93, 1.95), Vector3(x0 + 1.2, -11.93, 1.95), 0.05, Color8(200, 150, 70))
		for i in 7:
			rod(pt, Vector3(x0 + 0.1 + i * 0.17, -11.85, 1.7), Vector3(x0 + 0.1 + i * 0.17, -11.93, 1.95), 0.015, Color8(200, 150, 70))
		var live := (b == 0) == duty_a
		bx(pt, x0 + 0.45, x0 + 0.75, -11.43, -11.41, 1.6, 1.8, LMP_OK if live else Color8(236, 180, 40))
	cabinet(pt, 11.39, 11.76, -11.98, -11.55, 2.1, Color8(206, 210, 204), Color8(90, 200, 120))   # auto changeover
	rod(pt, Vector3(11.57, -11.9, 2.1), Vector3(11.57, -11.9, 6.6), 0.05, O2W)
	rod(pt, Vector3(11.57, -11.9, 6.6), Vector3(10.1, -11.9, 6.6), 0.05, O2W)
	# the three gas risers on a pipe bridge along the partition to the hall's gas main (through the rock rim)
	for yp in [-11.5, -7.5, -5.5, -3.5, -1.5]:
		bx(pt, 10.06, 10.14, yp - 0.04, yp + 0.04, 0.0, 6.75, STEEL_D)
	for r in [[6.6, O2W], [6.3, Color8(236, 200, 50)], [6.0, Color8(40, 44, 46)]]:   # oxygen, vacuum, medical air
		rod(pt, Vector3(10.1, -11.9, float(r[0])), Vector3(10.1, -1.0, float(r[0])), 0.06, r[1])
	H.wally(pt, 10.0, -11.98, -1.1, [[-9.0, -8.0]], 2.6)   # partition between the store and the gas plant
	# full cylinder cage (new cylinders come up the services lift) and empty cage (they go back down)
	cage(pt, 10.3, 12.7, -11.0, -9.75)
	for row in 3:
		for i in 23:
			cyl(pt, 10.4 + i * 0.1, -10.88 + row * 0.27 + (0.04 if i % 2 == 1 else 0.0), O2W, O2W if (i + row) % 6 != 0 else Color8(40, 44, 46))
	cage(pt, 11.2, 12.7, -9.45, -8.0)
	for row in 3:
		for i in 14:
			if (i * 7 + row * 3) % 9 != 0:
				cyl(pt, 11.3 + i * 0.1, -9.3 + row * 0.42, Color8(170, 172, 168), O2W.darkened(0.2))
	# the cylinder trolley run from the lift landing through the partition gap to the cages
	var tt := fposmod(PH * 2.0, 1.0)
	var run := [Vector2(9.6, -8.5), Vector2(10.75, -8.5), Vector2(10.75, -9.55)]
	var tq := ss(0.05, 0.42, tt) if tt < 0.5 else 1.0 - ss(0.55, 0.92, tt)
	var q := along(run, tq)
	var qp: Vector2 = q.p
	bx(pt, qp.x - 0.1, qp.x + 0.1, qp.y - 0.08, qp.y + 0.08, 0.0, 0.2, STEEL_D)
	bx(pt, qp.x + 0.08, qp.x + 0.1, qp.y - 0.08, qp.y + 0.08, 0.2, 1.4, STEEL)
	for e in [-0.035, 0.035]:
		cyl(pt, qp.x, qp.y + e, O2W if tt < 0.5 else Color8(170, 172, 168), O2W, 1.6)
	walk(S, WORKER, run if tt < 0.5 else H._rev(run), tq if tt < 0.5 else 1.0 - tq)
	gas_machines(S)


## Vacuum pumps (two, taking turns) with bacteria filters and a receiver; medical air compressors (two) with twin
## desiccant dryers and an air receiver; the gas alarm and area valve panel; the plant technician.
static func gas_machines(S: Array) -> void:
	var pt := M.part(S, 1)
	var alt := fposmod(PH * 2.0, 1.0) < 0.5
	for i in 2:
		var px := 10.6 + i * 0.75
		bx(pt, px - 0.3, px + 0.3, -7.6, -6.6, 0.0, 0.15, STEEL_D)
		bx(pt, px - 0.25, px + 0.1, -7.5, -6.7, 0.15, 1.0, Color8(70, 120, 90))
		cz(pt, px + 0.2, -7.1, 0.15, 0.9, 0.22, Color8(90, 100, 110), 10)
		var on := (i == 0) == alt
		var fa := TAU * PH * 16.0 * (1.0 if on else 0.0)
		for k in 3:
			var a := fa + TAU * k / 3.0
			ln(pt, Vector3(px - 0.07, -6.69, 0.58), Vector3(px - 0.07 + cos(a) * 0.08, -6.69, 0.58 + sin(a) * 0.3), STEEL_L, Vector3(0, 1, 0))
		bx(pt, px - 0.2, px - 0.1, -6.69, -6.68, 0.85, 0.95, LMP_OK if on else LMP_OFF)
		cz(pt, px - 0.15, -7.75, 0.0, 1.5, 0.12, WHITE, 8)   # bacteria filter
	cz(pt, 12.3, -7.1, 0.0, 2.6, 0.55, Color8(200, 206, 200), 12, 0.35)   # vacuum receiver
	rod(pt, Vector3(10.45, -7.75, 1.5), Vector3(12.3, -7.75, 1.5), 0.04, Color8(236, 200, 50))
	rod(pt, Vector3(12.3, -7.1, 2.6), Vector3(12.3, -7.1, 6.3), 0.05, Color8(236, 200, 50))
	rod(pt, Vector3(12.3, -7.1, 6.3), Vector3(10.1, -7.1, 6.3), 0.05, Color8(236, 200, 50))
	cyl_bank_floor(pt)
	for i in 2:   # medical air compressors (scroll units in acoustic cases)
		var px := 10.7 + i * 0.85
		bx(pt, px - 0.35, px + 0.35, -5.9, -4.9, 0.0, 1.3, Color8(96, 120, 150))
		for k in 5:
			ln(pt, Vector3(px - 0.3 + k * 0.15, -4.89, 0.3), Vector3(px - 0.3 + k * 0.15, -4.89, 1.1), Color8(70, 90, 110), Vector3(0, 1, 0))
		bx(pt, px + 0.1, px + 0.25, -4.89, -4.88, 1.0, 1.15, LMP_OK if (i == 0) != alt else LMP_OFF)
	for k in 2:   # twin desiccant dryers: towers take turns, the lit one dries
		cz(pt, 12.2, -5.65 + k * 0.5, 0.0, 2.2, 0.18, Color8(190, 196, 196), 10, 0.12)
		bx(pt, 12.15, 12.25, -5.6 + k * 0.5, -5.59 + k * 0.5, 1.7, 1.85, LMP_OK if (k == 0) == alt else LMP_OFF)
	cz(pt, 12.6, -5.4, 0.0, 2.4, 0.35, Color8(96, 120, 150), 12, 0.22)   # air receiver
	rod(pt, Vector3(10.7, -5.4, 1.3), Vector3(12.6, -5.4, 1.6), 0.04, Color8(40, 44, 46))
	rod(pt, Vector3(12.6, -5.4, 2.4), Vector3(12.6, -5.4, 6.0), 0.05, Color8(40, 44, 46))
	rod(pt, Vector3(12.6, -5.4, 6.0), Vector3(10.1, -5.4, 6.0), 0.05, Color8(40, 44, 46))
	cabinet(pt, 12.3, 12.7, -4.5, -3.7, 2.0, Color8(206, 210, 204), Color8(90, 200, 120))   # alarm and valve panel
	fig(S, WORKER, 11.7, -6.3, 4, "act_%d" % (int(PH * 8.0) % 2))


## Spare cylinders on a floor rack at the south end (nitrous oxide and air for the theatres).
static func cyl_bank_floor(pt: Dictionary) -> void:
	bx(pt, 10.25, 12.1, -4.35, -3.75, 0.0, 0.05, STEEL_D)
	for i in 8:
		for j in 2:
			var blue := i < 4
			cyl(pt, 10.4 + i * 0.22, -4.2 + j * 0.3, Color8(60, 90, 170) if blue else Color8(40, 44, 46), O2W if not blue else Color8(60, 90, 170))
	bx(pt, 10.25, 12.1, -3.77, -3.73, 0.8, 0.86, STEEL)


static func cage(pt: Dictionary, x0: float, x1: float, y0: float, y1: float) -> void:
	bx(pt, x0, x1, y0, y1, 0.0, 0.05, STEEL_D)
	for xc in [x0, x1]:
		bx(pt, xc - 0.02, xc + 0.02, y0, y1, 0.0, 2.0, STEEL)
	bx(pt, x0, x1, y1 - 0.02, y1 + 0.02, 1.95, 2.0, STEEL)
	bx(pt, x0, x1, y1 - 0.02, y1 + 0.02, 0.0, 0.1, STEEL)
	var xm := x0 + 0.2
	while xm < x1:
		ln(pt, Vector3(xm, y1 + 0.025, 0.1), Vector3(xm, y1 + 0.025, 1.95), Color8(150, 156, 156), Vector3(0, 1, 0))
		xm += 0.3


## Floor: slab joints, the cart lane to the door, keep-out round the pit, walkways.
static func floor_marks(S: Array) -> void:
	var pt := M.part(S, 0)
	var c := Color8(132, 138, 134)
	for k in range(1, 9):
		ln(pt, Vector3(R1[0] + k, R1[2], 0.01), Vector3(R1[0] + k, R1[3], 0.01), c)
	for k in range(1, 11):
		ln(pt, Vector3(R1[0], R1[2] + k, 0.01), Vector3(R2[0], R1[2] + k, 0.01), c)
	var p := Color(0.86, 0.68, 0.24, 0.9)
	for s in rect_segs(PIT[0] - 0.3, PIT[2] - 0.3, PIT[1] + 0.15, PIT[3] + 0.3, p):
		ln(pt, Vector3(s[0].x, s[0].y, 0.02), Vector3(s[1].x, s[1].y, 0.02), p)
	var g := Color(0.42, 0.72, 0.5, 0.9)
	for s in rect_segs(5.45, -4.95, 6.55, -0.9, g, 0.25):   # cart lane to the door
		ln(pt, Vector3(s[0].x, s[0].y, 0.02), Vector3(s[1].x, s[1].y, 0.02), g)
	for s in rect_segs(DOCK.x - 0.4, DOCK.y - 0.3, DOCK.x + 0.4, DOCK.y + 0.3, p):
		ln(pt, Vector3(s[0].x, s[0].y, 0.02), Vector3(s[1].x, s[1].y, 0.02), p)


## Waste bins on the waste pallet: the robot sets one on at .99, .06, .13 and .19.
static func bins_on() -> int:
	var u := PH if PH >= 0.9 else PH + 1.0
	var n := 0
	for t in [0.99, 1.06, 1.13, 1.19]:
		if u >= t:
			n += 1
	return n


## The IN and OUT roller lanes from the pit's south sill to the lane feet, drive motors, and the pallets on them.
static func lanes(S: Array) -> void:
	var pt := M.part(S, 1)
	var u := PH
	bed_rollers(pt, LIN, -9.15, -5.25, 0.0, u >= 0.28 and u < 0.38)
	bed_rollers(pt, LOUT, -9.15, -5.25, 0.0, u >= 0.29 and u < 0.40)
	for lx in [LOUT, LIN]:
		bx(pt, lx + 0.18, lx + 0.3, -6.2, -5.95, 0.0, 0.32, Color8(70, 90, 120))   # drive motor
		bx(pt, lx - 0.2, lx + 0.2, -5.3, -5.22, 0.0, 0.5, YEL)   # end stop
		bx(pt, lx + 0.2, lx + 0.24, -5.75, -5.7, 0.0, 0.6, STEEL_D)   # photo-eye post at the foot
		bx(pt, lx + 0.19, lx + 0.21, -5.72, -5.71, 0.55, 0.6, LMP_OK if (u >= 0.38 and u < 0.45) and lx == LIN else LMP_OFF)
	# SP: off the platform along the IN lane to its foot; waits there for the gantry
	if u >= 0.28 and u < 0.45:
		pallet_at(pt, LIN, float(trk([[0.28, PLY], [0.38, LFOOT]])), 0.3, 6)
	# WP: the empty pallet rolled off the cart at the OUT lane foot, bins loaded, then up the lane onto the platform
	if u >= 0.93 or u < 0.40:
		var y := LFOOT
		if u >= 0.29 and u < 0.40:
			y = float(trk([[0.29, LFOOT], [0.40, PLY]]))
		pallet_at(pt, LOUT, y, 0.3, 0, bins_on())
	elif u >= 0.90:
		var f := ss(0.90, 0.93, u)
		pallet_at(pt, LOUT, lerpf(OSTAND.y, LFOOT, f), lerpf(0.5, 0.3, f), 0)


## Pallet gantry robot: two runway beams along x (y -9.0 and -4.0, 5 m up) on columns, a bridge on end trucks, a
## trolley, hoist ropes and a four-arm pallet clamp. It serves the IN lane foot, the cold cells and the cart dock.
static func pallet_gantry(S: Array) -> void:
	var pt := M.part(S, 1)
	var g := gantry_at()
	for yb in [-7.6, -4.0]:
		bx(pt, 2.4, 9.8, yb - 0.05, yb + 0.05, 4.7, 5.0, YEL)
		bx(pt, 2.4, 9.8, yb - 0.01, yb + 0.01, 5.0, 5.05, STEEL)
		for xp in [2.45, 5.75, 9.75]:
			if yb > -5.0 and xp > 6.0 and xp < 7.5:
				continue
			bx(pt, xp - 0.05, xp + 0.05, yb - 0.05, yb + 0.05, 0.0, 4.7, YEL)
			bx(pt, xp - 0.09, xp + 0.09, yb - 0.09, yb + 0.09, 0.0, 0.06, STEEL_D)
		for xl in [4.0, 8.4]:
			bx(pt, xl - 0.14, xl + 0.14, yb - 0.03, yb + 0.03, 4.55, 4.7, Color8(230, 232, 220))
	bx(pt, g.x - 0.08, g.x + 0.08, -7.65, -3.95, 5.05, 5.4, Color8(230, 186, 60))   # bridge
	for yb in [-7.6, -4.0]:
		bx(pt, g.x - 0.2, g.x + 0.2, yb - 0.07, yb + 0.07, 5.0, 5.25, ORANGE)
	bx(pt, g.x - 0.14, g.x + 0.14, g.y - 0.12, g.y + 0.12, 4.75, 5.05, ORANGE.darkened(0.15))   # trolley
	var top := g.z + 1.25
	for d in [Vector2(-0.08, -0.06), Vector2(0.08, 0.06)]:
		ln(pt, Vector3(g.x + d.x, g.y + d.y, 4.75), Vector3(g.x + d.x, g.y + d.y, top + 0.15), HAZ_K)
	bx(pt, g.x - 0.19, g.x + 0.19, g.y - 0.15, g.y + 0.15, top, top + 0.15, ORANGE)
	var u := PH
	var carry := (u >= 0.45 and u < 0.57) or (u >= 1.0 - 1.0 and u < 0.11) or u >= 0.995
	var reach := 0.165 if carry else 0.21
	for sx in [-1.0, 1.0]:
		bx(pt, g.x + sx * reach - 0.015, g.x + sx * reach + 0.015, g.y - 0.11, g.y + 0.11, g.z + 0.05, top, STEEL_D)
	if carry:
		pallet_at(pt, g.x, g.y, g.z, 6)


static func _r1_cross(S: Array) -> void:
	cart(S)


## The robot cart (the hospital floor's AMR): blood pallet out to the blood bank, empty pallet back.
static func cart(S: Array) -> void:
	var c := cart_at()
	var p: Vector2 = c.p
	var T2 := amr(S, p.x, p.y, float(c.yaw))
	var pt := M.part(S, 1)
	for k in 5:   # roller top (transfers pallets on and off by itself)
		M.dline(pt, T2, Vector3(-0.7 + k * 0.35, -0.45, 0.505), Vector3(-0.7 + k * 0.35, 0.45, 0.505), STEEL_L)
	var ld := int(c.load)
	if ld == 1:
		var n := 6
		if PH >= 0.32 and PH < 0.8:
			n = 6 - clampi(int((PH - 0.32) / 0.46 * 6.0), 0, 6)
		pallet_pose(pt, T2, 0.5, n)
	elif ld == 2:
		pallet_pose(pt, T2, 0.5, 0)


## A cold-chain pallet in a pose (the hospital floor's: 1.2 x 1.0 m deck, up to six insulated boxes, red band).
static func pallet_pose(pt: Dictionary, T2: Dictionary, zb: float, n := 6, waste := 0) -> void:
	L.bx(pt, T2, -0.6, 0.6, -0.5, 0.5, zb, zb + 0.14, L.rp(Color8(150, 120, 80)))
	for i in n:
		var cx := -0.35 + (i % 3) * 0.35
		var cy := -0.22 + int(i / 3) * 0.44
		L.bx(pt, T2, cx - 0.15, cx + 0.15, cy - 0.18, cy + 0.18, zb + 0.14, zb + 0.5, L.rp(WHITE if i % 2 == 0 else Color8(120, 160, 210)))
		M.dline(pt, T2, Vector3(cx - 0.15, cy + 0.185, zb + 0.32), Vector3(cx + 0.15, cy + 0.185, zb + 0.32), RED, Vector3(0, 1, 0))
	for i in waste:   # sealed waste bins: yellow sharps, orange clinical
		var bxp := -0.3 + (i % 2) * 0.6
		var byp := -0.24 + int(i / 2) * 0.48
		var col := SHARPS if i % 2 == 0 else CLIN
		L.bx(pt, T2, bxp - 0.26, bxp + 0.26, byp - 0.22, byp + 0.22, zb + 0.14, zb + 0.95, L.rp(col))
		L.bx(pt, T2, bxp - 0.27, bxp + 0.27, byp - 0.23, byp + 0.23, zb + 0.95, zb + 1.02, L.rp(col.darkened(0.3)))


static func pallet_at(pt: Dictionary, x: float, y: float, zb: float, n := 6, waste := 0) -> void:
	pallet_pose(pt, M.sub(_T, w(Vector3(x, y, 0.0)), 0.0), zb, n, waste)


# ================================================================== casualty lifts (on the live floor)
## Spring buffers on the pit floor under the car (seen while the car is up at the flight floor).
static func pit_buffers(S: Array, r: Array) -> void:
	var pt := M.part(S, 1)
	var cy := (float(r[2]) + float(r[3])) * 0.5
	for cx in [float(r[0]) + 0.6, float(r[1]) - 0.6]:
		cz(pt, cx, cy, -5.0, -4.7, 0.22, STEEL_D, 8)
		var z := -4.7
		while z < -3.9:
			cz(pt, cx, cy, z, z + 0.07, 0.17, YEL, 8)
			z += 0.13
		cz(pt, cx, cy, -3.9, -3.8, 0.2, HAZ_K, 8)


static func gate_a() -> float:
	return float(trk([[0.55, 1.0], [0.575, 0.0], [0.88, 0.0], [0.895, 1.0]]))


static func gate_b() -> float:
	return float(trk([[0.915, 1.0], [0.925, 0.0], [1.06, 0.0], [1.075, 1.0]]))


## The casualty lifts' machinery, added in place on the live floor: a counterweight on its own rails beside each car
## (it runs up into its own trunk as the car comes down), a gearless traction machine and drive cabinet at floor level
## beside each hoistway (ropes up to the deflector sheaves at the trunk head), and landing gates with interlock lamps.
static func casualty_machinery(S: Array) -> void:
	var pt := M.part(S, 1)
	var za := H.car_a()
	var zb := H.car_b()
	counterweight(pt, 2.8, za)
	counterweight(pt, 7.15, zb)
	traction(pt, 2.42, 11.65, za, 1.0)
	traction(pt, 7.12, 11.85, zb, -1.0)
	cabinet(pt, 2.2, 2.62, 12.02, 12.3, 1.9, Color8(80, 90, 100), SCREEN if (za > 0.02 and za < 5.5) else SCREEN.darkened(0.5))
	cabinet(pt, 6.88, 7.24, 12.4, 12.62, 1.9, Color8(80, 90, 100), SCREEN if (zb > 0.02 and zb < 5.5) else SCREEN.darkened(0.5))
	lgate_c(pt, 3.0, 5.0, 9.93, gate_a(), za < 0.02)
	lgate_c(pt, 3.0, 5.0, 12.07, gate_a(), za < 0.02)
	lgate_c(pt, 5.0, 7.0, 9.93, gate_b(), zb < 0.02)


## Counterweight frame of steel weights between two rails; bottom at 6.7 m minus the car height (1:1 roping), so it
## is up inside its trunk while the car is down here and stands at 1.1 m while the car is up at the flight floor.
static func counterweight(pt: Dictionary, x: float, carz: float) -> void:
	for yy in [10.72, 11.24]:
		bx(pt, x - 0.03, x + 0.03, yy, yy + 0.04, 0.0, H.CEIL, STEEL_L)
	bx(pt, x - 0.12, x + 0.12, 10.68, 11.32, H.CEIL, H.CEIL + 0.45, Color8(150, 156, 150))   # its trunk collar
	pg(pt, [Vector3(x - 0.1, 10.7, H.CEIL + 0.44), Vector3(x + 0.1, 10.7, H.CEIL + 0.44), Vector3(x + 0.1, 11.3, H.CEIL + 0.44), Vector3(x - 0.1, 11.3, H.CEIL + 0.44)], Color(0.03, 0.04, 0.05, 0.85))
	cz(pt, x, 11.0, 0.0, 0.5, 0.14, YEL, 8)   # buffer
	var z0 := 6.7 - carz
	H.cbx(pt, x - 0.08, x + 0.08, 10.78, 11.22, z0, z0 + 2.0, Color8(80, 86, 90))
	var k := 0.25
	while k < 2.0:
		if z0 + k < H.CEIL:
			ln(pt, Vector3(x + 0.081, 10.8, z0 + k), Vector3(x + 0.081, 11.2, z0 + k), STEEL_D, Vector3(1, 0, 0))
		k += 0.25
	H.cbx(pt, x - 0.09, x + 0.09, 10.76, 11.24, z0 + 2.0, z0 + 2.15, YEL)
	if z0 + 2.15 < H.CEIL:
		ln(pt, Vector3(x, 11.0, z0 + 2.15), Vector3(x, 11.0, H.CEIL), HAZ_K)


## Gearless traction machine on a bedplate: motor, brake, a drive sheave that turns with the car, ropes up the trunk.
static func traction(pt: Dictionary, x: float, y: float, carz: float, s: float) -> void:
	bx(pt, x - 0.16, x + 0.16, y - 0.22, y + 0.22, 0.0, 0.25, YEL)
	bx(pt, x - 0.12, x + 0.12, y - 0.2, y - 0.02, 0.25, 0.95, Color8(70, 90, 120))   # motor
	bx(pt, x - 0.13, x + 0.13, y - 0.02, y + 0.03, 0.3, 0.9, Color8(190, 60, 48))   # brake
	var c := Vector3(x, y + 0.1, 0.75)
	var ring: Array = []
	for i in 12:
		var a := TAU * i / 12.0
		ring.append(c + Vector3(cos(a) * 0.11, 0.0, sin(a) * 0.45))
	pg(pt, ring, Color8(160, 166, 168), Vector3(0, 1, 0))
	for k in 3:
		var a2 := carz * 1.2 * s + TAU * k / 3.0
		ln(pt, c + Vector3(0, 0.002, 0), c + Vector3(cos(a2) * 0.11, 0.002, sin(a2) * 0.45), STEEL_D, Vector3(0, 1, 0))
	for d in [-0.05, 0.05]:
		ln(pt, Vector3(x + d, y + 0.1, 1.2), Vector3(x + d, y + 0.1, H.CEIL), HAZ_K)
	bx(pt, x - 0.1, x + 0.1, y + 0.05, y + 0.15, H.CEIL, H.CEIL + 0.3, Color8(150, 156, 150))   # rope gland


## Landing gate across one side of a casualty lift pit: posts, a mesh leaf that rises clear (2.2 m) only while the
## car is level; the interlock lamp on the post is green with the car level, red while it is away.
static func lgate_c(pt: Dictionary, x0: float, x1: float, y: float, open: float, level: bool) -> void:
	for xp in [x0 + 0.04, x1 - 0.1]:
		bx(pt, xp, xp + 0.06, y - 0.03, y + 0.03, 0.0, 3.4, YEL)
	bx(pt, x0 + 0.04, x1 - 0.04, y - 0.03, y + 0.03, 3.34, 3.4, YEL)
	var zl := 2.2 * open
	bx(pt, x0 + 0.12, x1 - 0.12, y - 0.012, y + 0.012, zl + 0.05, zl + 0.1, STEEL)
	bx(pt, x0 + 0.12, x1 - 0.12, y - 0.012, y + 0.012, zl + 1.1, zl + 1.15, STEEL)
	var xs := x0 + 0.2
	while xs < x1 - 0.12:
		ln(pt, Vector3(xs, y + 0.015, zl + 0.1), Vector3(xs, y + 0.015, zl + 1.1), STEEL_L, Vector3(0, 1, 0))
		xs += 0.14
	bx(pt, x1 - 0.12, x1 - 0.02, y + 0.03, y + 0.07, 1.4, 1.62, LMP_OK if level else LMP_ST)


static func room_labels() -> void:
	_labels.clear()
	mark(1, 8.5, -10.5, 1.0, "MEDICAL SERVICES LIFT - OWN 10 M SHAFT - MEDICINE PLANT AND STORES UP TO THE SERAPH FLIGHT FLOOR")
	mark(2, 7.75, -11.7, -3.0, "LINEAR-MOTOR STATORS ON THE SHAFT WALL - PLATFORM MOVERS RIDE THEM - NO ROPES - LANDING LIGHTS")
	mark(3, 9.4, -9.6, 0.6, "PLATFORM - ROLLER BED UNDER EACH LANE - SILL BOLTS HOLD IT LEVEL WITH THE FLOOR")
	mark(4, 10.0, -12.0, 8.0, "HEADFRAME AND HOISTWAY CASING - THE SHAFT GOES ON UP TO THE SERAPH FLIGHT FLOOR")
	mark(5, 7.1, -8.95, 3.0, "LANDING GATE - LIFTS ONLY WITH THE PLATFORM LEVEL - INTERLOCK LAMPS ON THE POSTS")
	mark(6, 8.5, -6.8, 0.6, "IN LANE (EAST) BRINGS SUPPLIES OFF THE LIFT - OUT LANE (WEST) TAKES WASTE AND EMPTY PALLETS DOWN")
	mark(7, 5.75, -7.6, 5.2, "PALLET GANTRY - BRIDGE ON TWO RUNWAYS - TROLLEY - HOIST - FOUR-ARM CLAMP - LANE TO CELL TO CART")
	mark(8, 3.65, -6.6, 2.1, "COLD-CHAIN CELLS AT 4 C - BLOOD AND MEDICINE PALLETS - SLIDING LIDS - CONDENSING UNIT")
	mark(9, 3.4, -10.5, 4.6, "CLEAN SUPPLIES RACKING - DRESSINGS - FLUIDS - INSTRUMENT TRAYS - PICK TABLE FOR WARD ORDERS")
	mark(10, 6.6, -7.6, 2.4, "WASTE HOLD BY THE OUT LANE - SEALED SHARPS AND CLINICAL BINS - ROBOT LOADS THEM ON THE EMPTY PALLET")
	mark(11, 5.6, -4.5, 1.5, "ROBOT CART DOCK AND CHARGER ON THE DOOR LINE - THE CART TAKES BLOOD TO THE BLOOD BANK")
	mark(12, 2.95, -4.7, 1.7, "STORE CONSOLE - LIFT CALLS - CELL TEMPERATURES - GANTRY AND CART JOBS - FOAM MONITOR AND DELUGE")
	mark(13, 6.1, -11.75, 3.0, "LIFT DRIVES - INVERTERS FOR THE STATOR SECTIONS - REGENERATIVE BRAKE - BUS DUCT")
	mark(14, 11.57, -11.6, 2.2, "OXYGEN MANIFOLD - DUTY AND STANDBY BANKS - AUTO CHANGEOVER - RISER TO THE GAS MAIN")
	mark(15, 11.5, -9.75, 2.1, "CYLINDER CAGES - FULL ONES COME UP THE SERVICES LIFT - EMPTIES GO BACK DOWN - TROLLEY THROUGH THE GAP")
	mark(16, 11.0, -7.1, 1.2, "MEDICAL VACUUM - TWO PUMPS TAKE TURNS - BACTERIA FILTERS - RECEIVER")
	mark(17, 11.1, -5.4, 1.5, "MEDICAL AIR - TWO COMPRESSORS - TWIN DRYERS - RECEIVER - SPARE NITROUS AND AIR CYLINDERS")
	mark(18, 10.1, -3.0, 6.7, "GAS RISERS ON THE PIPE BRIDGE - OXYGEN - VACUUM - AIR - THROUGH THE ROCK TO THE HALL GAS MAIN")
	mark(19, 6.0, 0.0, 4.9, "ROLLING DOOR - ROLLS UP AND DOWN OVER FOUR FRAMES FOR THE CART")
	mark(20, 2.8, 11.0, 3.2, "CASUALTY LIFT COUNTERWEIGHTS - OWN RAILS AND TRUNK - DOWN WHEN THE CAR IS UP")
	mark(21, 2.42, 11.65, 1.1, "GEARLESS TRACTION MACHINES AND DRIVES BESIDE EACH HOISTWAY - ROPES UP TO THE TRUNK HEAD")
	mark(22, 4.0, 9.93, 3.5, "CASUALTY LIFT LANDING GATES - OPEN ONLY WITH THE CAR LEVEL - INTERLOCK LAMPS")
# PART4
