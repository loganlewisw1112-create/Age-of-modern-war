extends "res://tools/art/g13_floor_furies_store.gd"
## G13 air wing, UA-05 FURIES: the floor's full layout in one view. The live Furies floor (g13_floor_furies.gd), the
## canister store behind the roll door 16-19 (g13_floor_furies_store.gd, unchanged) and the NEW WEAPONS LIFT ROOM behind
## the lift door 5-7, both laid open (roof off) and attached at their real doors. The lift room: x 2.0..7.8, y -4.8..0
## (west and north walls 0.3 thick, inside 22 x 18 m), the deep shaft is the floor's own lift spot x 5.1..6.9,
## y -2.3..-0.2 straight behind the door. Rock between the lift room and the store: x 7.8..9.1 (5.2 m). The hall north
## wall is cut to a 0.7 m hazard-topped footing from x 2 to 20 in this view only (the real wall is 7.35 m); the mains end
## on blind flanges at x 2. Same linear-motor lift family as the Gryphon and Wyvern lift rooms.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=furies_lift --frames=0-31 --out=<abs dir>
##
## ---- LOOP TIMING (PH 0..1, 32 frames, the floor's own clock; the cart is the floor's lift cart, its hall run is
## ---- the main floor's: out .26-.48, back .56-.78, door .20-.26 / .52-.58)
##  landing shutter   shut .97-1.00 | opens .02-.05 (two leaves slide into floor pockets on racked rails)
##  platform          up 16 m from the magazine with the cart and a full pack .05-.13 | locked at the floor |
##                    down with the empty frame .86-.97
##  bridge crane      park | over the platform .10-.13 | pack up .14-.15 | to the lane head .15-.165 | down .17
##                    | to the buffer .18-.20 | picks it .205-.215 | to the cart on the landing .215-.235 | sets it .245
##                    | park .28 (parked .28-.10)
##  check lane        the pack rolls from the lane head through the scanner arch into the buffer .175-.20
##  lift cart         rides the platform (the floor's shared clock, wcart()): down with the empty frame .86-.97,
##                    the pack swapped at the magazine, up with a full pack .05-.13 | out (main path) .26-.78
##  armourer          reads the scan behind the blast screen .16-.22
## -------------------------------------------------------------------------------------------------------------------
const ST = preload("res://tools/art/g13_floor_furies_store.gd")
const HG = preload("res://tools/art/g13_floor_gryphon_hangar.gd")
const LX0 := 2.3            # room inside
const LX1 := 7.8
const LY0 := -4.5
const WT := 0.3
const PT := [5.1, 6.9, -2.3, -0.2]   # deep shaft = the floor's weapons lift spot
const PC := Vector2(6.0, -1.2)       # landing spot (the main cart path starts here)
const LY := -3.5                     # check lane line
const HEAD := 7.0
const SCAN := 4.9
const BUF := 3.3
const PK := Vector3(7.3, -2.7, 4.6)  # crane park
const FL := Color8(92, 96, 94)
const ROCK := Color8(66, 60, 52)
static var LIFT_MARKS := true


static func spec() -> Dictionary:
	var sp: Dictionary = ST.spec()
	MAIN.LIFTVIEW = true
	MAIN.NCUT = [LX0 - WT, 20.0]
	sp.name = "UA-05 FURIES - WEAPONS LIFT ROOM AND CANISTER STORE"
	sp.file = "floor_furies_lift"
	sp.sub = "THE LIVE FLOOR - THE WEAPONS LIFT ROOM BEHIND ITS DOOR 5-7 - THE CANISTER STORE BEHIND THE ROLL DOOR - 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	var tubes: Array = sp.tubes
	tubes[1] = {"kind": "room", "axis": "n", "rect": [LX0 - WT, LX1, LY0 - WT, 0.0], "gate": [2, 10], "hd": 0.7}
	var h0: Callable = sp.hall
	sp.hall = func(S: Array) -> void:
		h0.call(S)
		_lift_hall(S)
	sp.key = 6
	sp.closeups = [
		{"at": [6.0, -1.6, 0.0], "size": [430, 260], "frame": 3, "title": "LIFT LANDING - THE CART RIDES UP THE 16 M SHAFT - CORNER STATORS - SHUTTER LEAVES IN POCKETS"},
		{"at": [4.6, -3.0, 1.4], "size": [430, 260], "frame": 6, "title": "CHECK POINT - THE PACK THROUGH THE SCANNER ARCH - ARMOURER BEHIND THE BLAST SCREEN"},
		{"at": [5.6, -0.2, 1.0], "size": [430, 260], "frame": 9, "title": "DOOR HAND-OFF - THE CART TAKES THE CHECKED PACK OUT THROUGH THE DOOR 5-7"},
		{"at": [17.3, -5.9, 1.8], "size": [430, 260], "frame": 10, "title": "STORE DOCK - THE MAIN STACKER SWAPS THE ORDER ONTO THE STORE CART"},
	]
	sp.strip_at = [5.4, -2.0, 1.5]
	sp.strip = [
		{"frame": 2, "text": "1 THE LANDING SHUTTER OPENS - THE CART RIDES THE PLATFORM UP FROM THE MAGAZINE"},
		{"frame": 4, "text": "2 THE CART COMES UP ON THE CORNER STATORS WITH A FULL NOSE AND CHARGE PACK"},
		{"frame": 5, "text": "3 THE CRANE LIFTS THE PACK OFF THE CART ONTO THE LANE HEAD"},
		{"frame": 6, "text": "4 PACK THROUGH THE SCANNER ARCH INTO THE BUFFER - THE ARMOURER READS THE SCAN"},
		{"frame": 7, "text": "5 THE CRANE SETS THE CHECKED PACK BACK ON THE CART"},
		{"frame": 9, "text": "6 THE DOOR IS UP - THE CART TAKES THE PACK OUT TO THE FLOOR", "at": [6.0, 0.4, 1.0]},
		{"frame": 25, "text": "7 THE CART COMES BACK WITH THE EMPTY FRAME AND STOPS ON THE PLATFORM"},
		{"frame": 28, "text": "8 THE CART RIDES DOWN WITH THE EMPTY FRAME - THE SHUTTER SHUTS ABOVE IT"},
	]
	return sp


# ================================================================== timing
static func shutter() -> float:   # landing shutter 0 shut .. 1 open
	return float(trk([[0.0, 0.0], [0.02, 0.0], [0.05, 1.0], [0.97, 1.0], [1.0, 0.0]]))


static func pz() -> float:   # platform deck height, m
	return _wlz()   # the floor's one lift clock (g13_floor_furies.gd)


## Crane trolley (x, y) and hook height above the room floor (a hung pack's base is 1.1 m below the hook).
static func lcrane() -> Vector3:
	var pd := Vector3(PC.x, PC.y, 0.0)
	var hd := Vector3(HEAD, LY, 0.0)
	var bf := Vector3(BUF, LY, 0.0)
	var k := [[0.0, PK], [0.10, PK], [0.13, pd + Vector3(0, 0, 4.6)], [0.14, pd + Vector3(0, 0, 1.6)],
		[0.15, pd + Vector3(0, 0, 4.6)], [0.165, hd + Vector3(0, 0, 4.6)], [0.172, hd + Vector3(0, 0, 1.76)],
		[0.18, hd + Vector3(0, 0, 4.6)], [0.20, bf + Vector3(0, 0, 4.6)], [0.205, bf + Vector3(0, 0, 1.76)],
		[0.215, bf + Vector3(0, 0, 4.6)], [0.235, pd + Vector3(0, 0, 4.6)], [0.245, pd + Vector3(0, 0, 1.6)],
		[0.255, pd + Vector3(0, 0, 4.6)], [0.28, PK]]
	return trk(k)


## The nose and charge pack: base position and full or empty. It rides the cart (on the lift and out on the floor)
## except while the crane has it (.14-.172, .205-.245) and while it rolls down the check lane (.172-.205).
static func lpack() -> Dictionary:
	var c := lcrane()
	var w2 := wcart()
	var cv: Vector2 = w2.p
	if PH >= 0.14 and PH < 0.172 or PH >= 0.205 and PH < 0.245:
		return {"p": Vector3(c.x, c.y, c.z - 1.1), "full": true, "cart": false}
	if PH >= 0.172 and PH < 0.205:
		return {"p": Vector3(lerpf(HEAD, BUF, ss(0.178, 0.198, PH)), LY, 0.66), "full": true, "cart": false}
	return {"p": Vector3(cv.x, cv.y, float(w2.z) + 0.5), "full": bool(w2.full), "cart": true}


# ================================================================== the room (slab, walls, shaft, fixed plant)
static func _lroom(S: Array) -> void:
	var p0 := M.part(S, 0)
	var e := {"edge": false}
	bx(p0, LX0, LX1, LY0, PT[2], -0.4, 0.0, FL, Vector3.ZERO, e)                # floor slab round the shaft
	bx(p0, LX0, LX1, PT[3], 0.0, -0.4, 0.0, FL, Vector3.ZERO, e)
	bx(p0, LX0, PT[0] - 0.9, PT[2], PT[3], -0.4, 0.0, FL, Vector3.ZERO, e)
	for xa: Array in [[PT[0] - 0.9, PT[0]], [PT[1], PT[1] + 0.9]]:              # shutter leaf pockets, 0.12 deep
		bx(p0, float(xa[0]), float(xa[1]), PT[2], PT[3], -0.4, -0.12, FL.darkened(0.35), Vector3.ZERO, e)
	bx(p0, LX0 - WT, LX0, LY0 - WT, 0.0, 0.0, WHM, LINING, Vector3.ZERO, e)       # west wall
	bx(p0, LX0, LX1, LY0 - WT, LY0, 0.0, WHM, LINING, Vector3.ZERO, e)            # north wall
	bx(p0, LX1, 9.1, LY0 - WT, 0.0, -1.4, 0.15, ROCK)                            # rock between the room and the store
	for k in 4:
		ln(p0, Vector3(LX0 + 0.01, LY0 + 1.12 * k, 0.0), Vector3(LX0 + 0.01, LY0 + 1.12 * k, WHM), STEEL_D, Vector3(1, 0, 0))
	for k in 6:
		ln(p0, Vector3(LX0 + k * 1.1, LY0 + 0.01, 0.0), Vector3(LX0 + k * 1.1, LY0 + 0.01, WHM), STEEL_D, Vector3(0, 1, 0))
	ln(p0, Vector3(LX0, LY0 + 0.01, 1.0), Vector3(LX1, LY0 + 0.01, 1.0), YEL, Vector3(0, 1, 0))
	ln(p0, Vector3(LX0 + 0.01, LY0, 1.0), Vector3(LX0 + 0.01, 0.0, 1.0), YEL, Vector3(1, 0, 0))
	for b in [[0.0, -6.0, 0.55], [-6.0, -16.5, 0.3]]:   # shaft walls (north and west faces seen), dark sump
		var col: Color = LINING.darkened(1.0 - float(b[2]))
		bx(p0, PT[0] - 0.2, PT[0], PT[2] - 0.2, PT[3], b[1], b[0], col, Vector3.ZERO, e)
		bx(p0, PT[0], PT[1], PT[2] - 0.2, PT[2], b[1], b[0], col, Vector3.ZERO, e)
	bx(p0, PT[0], PT[1], PT[2], PT[3], -16.8, -16.5, Color8(16, 18, 20), Vector3.ZERO, e)
	var pt := M.part(S, 1)
	for c: Vector2 in [Vector2(PT[0], PT[2]), Vector2(PT[1], PT[2]), Vector2(PT[0], PT[3]), Vector2(PT[1], PT[3])]:
		var sx := 1.0 if c.x < 6.0 else -1.0     # corner stator columns: guide column, blue linear-motor coil strip
		var sy := 1.0 if c.y < -1.0 else -1.0
		var cx := c.x + sx * 0.1
		var cy := c.y + sy * 0.1
		bx(pt, cx - 0.1, cx + 0.1, cy - 0.1, cy + 0.1, -16.5, 3.1 if c.y < -1.0 else 0.0, STEEL_L)   # the door-side pair stops at the floor
		bx(pt, cx + sx * 0.1 - 0.04, cx + sx * 0.1 + 0.04, cy - 0.06, cy + 0.06, -16.5, -0.05, BLUE.darkened(0.2))
		for k in 10:
			var z := -15.5 + k * 1.5
			ln(pt, Vector3(cx + sx * 0.15, cy - 0.06, z), Vector3(cx + sx * 0.15, cy + 0.06, z), BLUE.lightened(0.3), Vector3(sx, 0, 0))
	# headframe: a portal on the far stator pair, open on the door side so the cart and the crane come and go
	bx(pt, PT[0], PT[1], PT[2] - 0.01, PT[2] + 0.11, 2.8, 3.1, YEL)
	for x: float in [PT[0] + 0.2, PT[1] - 0.2]:   # overtravel buffers under the portal beam
		bx(pt, x - 0.07, x + 0.07, PT[2] + 0.12, PT[2] + 0.3, 2.5, 2.8, Color8(40, 40, 40))
	for k in 5:   # landing lights every 3 m down the west face
		var z2 := -1.6 - k * 3.0
		pg(pt, [Vector3(PT[0] + 0.01, -1.4, z2), Vector3(PT[0] + 0.01, -1.1, z2), Vector3(PT[0] + 0.01, -1.1, z2 + 0.2),
			Vector3(PT[0] + 0.01, -1.4, z2 + 0.2)], Color8(120, 230, 150).darkened(0.15 * k), Vector3(1, 0, 0))
	var gm := M.part(S, -1)
	for xr: float in [PT[0] - 0.85, PT[1] + 0.05]:   # racked shutter rails in the pockets
		for yr: float in [PT[2] + 0.2, PT[3] - 0.2]:
			pg(gm, [Vector3(xr, yr - 0.04, -0.11), Vector3(xr + 0.8, yr - 0.04, -0.11), Vector3(xr + 0.8, yr + 0.04, -0.11), Vector3(xr, yr + 0.04, -0.11)], STEEL_L)
	_lplant(pt)


static func _lplant(pt: Dictionary) -> void:
	for x: float in [LX0 + 0.2, LX1 - 0.2]:   # crane runway: four columns, rails along x
		for y: float in [LY0 + 0.2, -0.4]:
			bx(pt, x - 0.1, x + 0.1, y - 0.1, y + 0.1, 0.0, 5.6, STEEL_D)
	for y2: float in [LY0 + 0.2, -0.4]:
		bx(pt, LX0 + 0.1, LX1 - 0.1, y2 - 0.12, y2 + 0.12, 5.6, 6.0, YEL)
	for i in 17:   # powered roller check lane: lane head -> scanner -> buffer -> on to the jettison chute
		cz(pt, HEAD + 0.15 - i * 0.22, LY, 0.6, 0.66, 0.35, STEEL_L, 6)
	for s: float in [-1.0, 1.0]:
		bx(pt, LX0 + 0.15, HEAD + 0.25, LY + s * 0.36 - 0.04, LY + s * 0.36 + 0.04, 0.0, 0.62, STEEL_D)
		bx(pt, SCAN - 0.12, SCAN + 0.12, LY + s * 0.5 - 0.08, LY + s * 0.5 + 0.08, 0.0, 3.0, Color8(80, 86, 96))   # scanner arch
		cz(pt, BUF, LY + s * 0.5, 0.0, 0.5, 0.1, YEL, 8)   # buffer earthing reels
	bx(pt, SCAN - 0.14, SCAN + 0.14, LY - 0.58, LY + 0.58, 3.0, 3.4, Color8(80, 86, 96))
	glow(pt, Vector3(SCAN, LY, 1.6), 1.0, Color(0.5, 0.8, 1.0, 0.16))
	bx(pt, BUF - 0.04, BUF + 0.04, LY - 0.42, LY + 0.42, 0.66, 0.9, YEL)   # buffer stop gate
	# misfire jettison chute: armoured flap in the west wall at the end of the lane, a blast pit in the rock behind
	bx(pt, LX0, LX0 + 0.12, LY - 0.45, LY + 0.45, 0.0, 1.5, Color8(70, 74, 70))
	bx(pt, LX0 + 0.12, LX0 + 0.14, LY - 0.35, LY + 0.35, 0.4, 1.3, Color8(40, 30, 26))
	haz(pt, Vector3(LX0 + 0.14, LY - 0.45, 1.5), Vector3(LX0 + 0.14, LY + 0.45, 1.5), 4, Vector3(1, 0, 0))
	# armourer behind the blast screen: screen, console showing the scan, bench
	bx(pt, LX0 + 0.1, 4.3, -2.95, -2.85, 0.0, 2.4, Color8(96, 100, 92))
	pg(pt, [Vector3(3.3, -2.84, 1.2), Vector3(4.0, -2.84, 1.2), Vector3(4.0, -2.84, 1.8), Vector3(3.3, -2.84, 1.8)], Color8(150, 210, 230, 160), Vector3(0, 1, 0))
	cabinet(pt, 2.45, 3.05, -2.8, -2.5, 1.3, Color8(70, 80, 92))
	bx(pt, 2.45, 3.05, -2.45, -2.1, 0.0, 0.9, STEEL_D)
	# lift drives and regenerative-brake cabinets in the north-east corner, bus duct to the stators
	for i in 2:
		cabinet(pt, 5.95 + i * 0.8, 6.65 + i * 0.8, LY0 + 0.02, LY0 + 0.45, 2.2, Color8(80, 88, 96) if i == 0 else Color8(92, 84, 70))
	bx(pt, 6.2, 7.5, LY0 + 0.1, LY0 + 0.3, 2.4, 2.65, STEEL)   # bus duct along the wall
	bx(pt, 7.3, 7.5, LY0 + 0.1, PT[2] - 0.3, 2.4, 2.65, STEEL)
	bx(pt, PT[1] - 0.1, 7.5, PT[2] - 0.5, PT[2] - 0.3, 2.4, 2.65, STEEL)
	# interlock panel on the north wall: red = platform off the top, green = locked at the floor (the door may rise)
	bx(pt, 5.0, 5.7, LY0, LY0 + 0.08, 1.2, 2.4, Color8(60, 64, 66))
	var z := pz()
	cz(pt, 5.2, LY0 + 0.1, 2.0, 2.15, 0.08, Color8(230, 60, 40) if z < -0.05 else Color8(50, 56, 54), 6)
	cz(pt, 5.5, LY0 + 0.1, 2.0, 2.15, 0.08, Color8(110, 220, 120) if z >= -0.05 else Color8(50, 56, 54), 6)
	# blow-out panels high in the north wall (they vent a blast up the relief duct), extract vents
	for x2: float in [3.0, 4.5]:
		bx(pt, x2, x2 + 1.0, LY0, LY0 + 0.06, 4.2, 6.4, Color8(150, 140, 110))
		haz(pt, Vector3(x2, LY0 + 0.07, 4.25), Vector3(x2 + 1.0, LY0 + 0.07, 4.25), 5, Vector3(0, 1, 0))
		haz(pt, Vector3(x2, LY0 + 0.07, 6.35), Vector3(x2 + 1.0, LY0 + 0.07, 6.35), 5, Vector3(0, 1, 0))
	bx(pt, LX0, LX0 + 0.25, -2.0, -1.4, 5.8, 6.6, STEEL_D)
	# deluge main along the walls, spray heads over the shaft, the lane and the bay
	bx(pt, LX0 + 0.1, LX0 + 0.2, LY0 + 0.1, -0.2, 6.8, 6.95, RED)
	bx(pt, LX0 + 0.1, LX1 - 0.1, LY0 + 0.1, LY0 + 0.2, 6.8, 6.95, RED)
	for k in 5:
		bx(pt, 2.83 + k * 1.1, 2.87 + k * 1.1, LY0 + 0.1, -0.6, 6.77, 6.83, RED)
	for k in 3:
		glow(pt, Vector3(3.2 + k * 2.0, LY0 + 0.05, 5.2), 0.5, Color(1.0, 0.9, 0.6, 0.5))


# ================================================================== moving parts
static func _lmove(S: Array, Sd: Array) -> void:
	var pt := M.part(S, 1)
	var z := pz()
	if z > -16.4:   # platform on its four corner movers
		_deck(S, PT[0] + 0.25, PT[1] - 0.25, PT[2] + 0.25, PT[3] - 0.25, z)
		for c: Vector2 in [Vector2(5.33, -2.07), Vector2(6.67, -2.07), Vector2(5.33, -0.43), Vector2(6.67, -0.43)]:
			bx(pt, c.x - 0.09, c.x + 0.09, c.y - 0.09, c.y + 0.09, z - 0.9, z - 0.05, Color8(60, 90, 130))
	var hw := 0.9 * shutter()   # landing blast shutter: two leaves slide apart into their floor pockets
	var lv := M.part(S, 0)   # flush leaves in the floor layer, so the cart that rolls over them is drawn on top
	bx(lv, PT[0] - hw, 6.0 - hw, PT[2], PT[3], -0.12, 0.0, Color8(74, 80, 78))
	bx(lv, 6.0 + hw, PT[1] + hw, PT[2], PT[3], -0.12, 0.0, Color8(74, 80, 78))
	haz(lv, Vector3(6.0 - hw, PT[3], 0.005), Vector3(6.0 - hw, PT[2], 0.005), 6, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:   # leaf gear motors at the pocket ends
		bx(pt, 6.0 + s * 1.85 - 0.12, 6.0 + s * 1.85 + 0.12, PT[3] - 0.4, PT[3] - 0.1, 0.0, 0.3, Color8(60, 64, 66))
	var c := lcrane()
	bx(pt, c.x - 0.15, c.x + 0.15, LY0 + 0.1, -0.3, 6.0, 6.4, YEL)   # bridge
	bx(pt, c.x - 0.25, c.x + 0.25, c.y - 0.25, c.y + 0.25, 5.7, 6.0, STEEL_D)   # trolley
	ln(pt, Vector3(c.x, c.y, 5.7), Vector3(c.x, c.y, c.z + 0.3), STEEL_L)
	bx(pt, c.x - 0.32, c.x + 0.32, c.y - 0.08, c.y + 0.08, c.z + 0.1, c.z + 0.3, STEEL_L)   # spreader
	# the cart and the pack, painted after the deck they stand on. Down the shaft the hall floor edge hides them below
	# z < 3.27 m per tile back from the wall: the cart's near edge is 1.05 tiles back, so it shows down to -3.4 m and
	# is left out deeper (no frame of the loop falls between -3 m and -6 m, so it never pops in view)
	var cp := wcart()
	var cv: Vector2 = cp.p
	var cz2 := float(cp.z)
	var deep := cz2 < -3.0
	var Sc: Array = []
	amr_z(Sc, cv.x, cv.y, cz2, float(cp.yaw))
	var pk := lpack()
	var p: Vector3 = pk.p
	var Sp: Array = []
	_nosepack(M.part(Sp, 1), p.x, p.y, p.z, bool(pk.full))
	if bool(pk.cart):
		Sc.append_array(Sp)
	else:
		Sd.append_array(Sp)
	for q: Dictionary in Sc:
		q.bias = 1.0
	if not deep:
		Sd.append_array(Sc)
	var aw := PH >= 0.16 and PH < 0.22
	fig(S, WORKER, 2.75, -1.75, 1, ("act_0" if osc(16.0) > 0.0 else "act_1") if aw else "idle")   # armourer
	fig(S, WORKER, 5.8, LY0 + 0.32, 2, "act_0" if (PH > 0.04 and PH < 0.14 or PH > 0.85 and PH < 0.97) else "idle")   # lift operator
	walk(S, WORKER, [Vector2(LX1 - 0.4, -2.75), Vector2(3.4, -2.75)], 0.5 + 0.5 * osc(1.0))   # loader on the walkway


## The lift door 5-7 and the hall north wall in front of the room, cut to a 0.7 m footing with a hazard top; the
## interlock lamps on the jambs (green: platform locked at the floor).
static func _lwall(S: Array) -> void:
	var pt := M.part(S, 1)
	var dz := 0.7 * (1.0 - MAIN.lift_door())
	for q in [[LX0 - WT, 4.75, Color8(120, 122, 116)], [7.25, 9.5, Color8(120, 122, 116)], [4.75, 5.0, STEEL_D], [7.0, 7.25, STEEL_D], [5.0, 7.0, Color8(82, 90, 84)]]:
		var lf := float(q[0]) == 5.0
		var top := dz if lf else 0.7
		if top < 0.03:
			continue
		bx(pt, q[0], q[1], -0.15 if lf else -0.05, 0.08 if lf else 0.25, 0.0, top, q[2])
		pg(pt, [Vector3(q[0], -0.05, top + 0.01), Vector3(q[1], -0.05, top + 0.01), Vector3(q[1], 0.25, top + 0.01), Vector3(q[0], 0.25, top + 0.01)], HAZ_K)
		haz(pt, Vector3(q[0], 0.1, top + 0.02), Vector3(q[1], 0.1, top + 0.02), maxi(2, int((float(q[1]) - float(q[0])) * 4.0)), Vector3(0, 0, 1))
	var ok := pz() >= -0.05
	for x: float in [4.87, 7.13]:
		bx(pt, x - 0.06, x + 0.06, 0.1, 0.22, 0.7, 0.86, Color8(110, 220, 120) if ok else Color8(230, 60, 40))


# ================================================================== the view: room into the hall layer, marks
static func _lift_hall(S: Array) -> void:
	var Sg: Array = []
	_lroom(Sg)
	_lmove(Sg, S)
	S.append_array(HG.floor_cut(Sg))
	_lwall(S)
	if LIFT_MARKS:
		_lift_marks()
	_labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))


static func _lift_marks() -> void:
	mark(12, LX0 + 1.0, -0.4, 6.0, "WEAPONS LIFT ROOM - BEHIND THE LIFT DOOR 5-7 - 22 X 18 M - ROOF OFF IN THIS VIEW")
	mark(13, PT[0], -1.8, -6.0, "16 M SHAFT TO THE MAGAZINE - FOUR CORNER STATOR COLUMNS - LINEAR-MOTOR COILS - LANDING LIGHTS")
	mark(14, 6.6, -1.2, 0.4, "LIFT PLATFORM - 16 M SHAFT - THE CART RIDES IT UP WITH A FULL NOSE AND CHARGE PACK - DOWN EMPTY")
	mark(15, PT[1] + 0.5, -0.4, 0.2, "LANDING BLAST SHUTTER - TWO LEAVES ON RACKED RAILS SLIDE INTO FLOOR POCKETS - GEAR MOTORS")
	mark(16, 6.0, -2.25, 3.1, "HEADFRAME PORTAL OVER THE SHAFT - STATOR HEADS AND OVERTRAVEL BUFFERS - OPEN ON THE DOOR SIDE")
	mark(17, LX1 - 0.2, LY0 + 0.2, 6.2, "BRIDGE CRANE ON ITS RUNWAY - MOVES EVERY PACK AND EMPTY FRAME")
	mark(18, SCAN, LY - 0.6, 3.4, "CHECK POINT - SCANNER ARCH ON THE ROLLER LANE - X-RAY AND FUSE-SAFE CHECK OF EVERY PACK")
	mark(19, BUF, LY + 0.5, 0.9, "BUFFER ON EARTHING REELS - THE CHECKED PACK WAITS AT THE STOP GATE FOR THE CRANE")
	mark(20, LX0, LY, 1.5, "MISFIRE JETTISON CHUTE - A BAD PACK ROLLS ON THROUGH THE ARMOURED FLAP INTO A BLAST PIT")
	mark(21, 3.6, -2.9, 2.4, "ARMOURER BEHIND THE BLAST SCREEN - READS EACH SCAN AT THE CONSOLE")
	mark(22, 6.6, LY0, 2.2, "LIFT DRIVES AND REGENERATIVE-BRAKE CABINETS - BUS DUCT TO THE STATORS - LIFT OPERATOR")
	mark(23, 5.35, LY0, 2.4, "INTERLOCK PANEL AND JAMB LAMPS - THE DOOR RISES ONLY WITH THE PLATFORM LOCKED AT THE FLOOR")
	mark(24, 4.0, LY0, 6.4, "BLOW-OUT PANELS - DELUGE MAIN AND SPRAY HEADS - EXTRACT VENT")
	mark(25, 6.0, 0.3, 1.0, "LIFT DOOR 5-7 - THE HAND-OFF - CHECKED PACK OUT ON THE CART - EMPTY FRAME BACK")
	mark(26, 3.0, 0.15, 0.9, "HALL NORTH WALL CUT LOW 2-20 IN THIS VIEW TO SHOW BOTH ROOMS - THE REAL WALL IS 7.35 M HIGH - MAINS END ON BLIND FLANGES")


## The lift platform deck (the kit's lift_platform, but the deck in the floor layer so the cart on it is drawn on top;
## the guard rail only on the north edge: the cart drives on from the west and off to the south).
static func _deck(S: Array, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	bx(M.part(S, 0), x0, x1, y0, y1, z - 0.35, z, STEEL_D)
	var pt := M.part(S, 1)
	haz(pt, Vector3(x0, y1, z - 0.15), Vector3(x1, y1, z - 0.15), maxi(3, int((x1 - x0) * 4.0)), Vector3(0, 1, 0))
	haz(pt, Vector3(x1, y0, z - 0.15), Vector3(x1, y1, z - 0.15), maxi(3, int((y1 - y0) * 4.0)), Vector3(1, 0, 0))
	for x: float in [x0 + 0.04, x1 - 0.08]:
		bx(pt, x, x + 0.04, y0 + 0.04, y0 + 0.08, z, z + 1.0, YEL)
	ln(pt, Vector3(x0 + 0.06, y0 + 0.06, z + 1.0), Vector3(x1 - 0.06, y0 + 0.06, z + 1.0), YEL)
