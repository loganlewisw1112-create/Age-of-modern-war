extends "res://tools/art/g13_floor_furies.gd"
## G13 air wing, UA-05 FURIES: the CANISTER STORE behind the roll door (north wall x 16..19), laid open to the view and
## attached to the live Furies floor at its real door (owner: rooms are seen attached to the live main floor, never as
## a separate picture). The main floor is g13_floor_furies.gd running as usual; the store is a 40 x 26 m room behind
## the north wall (rect [9.5, 19.5, -7.5, -1], the 1-tile rock rim y -1..0 is the door passage), open-topped like the
## central tube so its whole floor shows. Layout (tiles):
##   east  x 16.85..17.3 cart lane from the door to the dock at the far end; x 17.75 the MAIN STACKER aisle (the one
##         in the story); racks x 18.5 / 19.2 east of it, rack x 16.49 west of it (its east face holds SLOT)
##   west  three more rack blocks back to back (15.54 | 13.66 12.71 | 10.83 9.88) with two AISLE STACKERS at x 14.6
##         and 11.77 that serve both faces of their aisle (racks lie along y, 6 levels, caps face the aisle)
##   north cross aisle y -7.1..-5.5: conditioning wall on the far wall, cart dock, inspection bench, type boards and
##         foam generator on the west wall
## LOOP (same 32-frame clock as the floor, timings in MAIN: store_door, stacker, store_cart):
##   .02-.08 door up | .00-.26 cart in with a fresh canister | .03-.08 main stacker pulls the order out of SLOT
##   .08-.24 runs to the dock | .27-.34 swaps (order onto the cart, fresh one off) | .37-.53 back | .56-.6 racks it
##   .40-.64 cart out with the order | .56-.62 door down | aisle stackers run their own picks on osc() all loop
const MAIN = preload("res://tools/art/g13_floor_furies.gd")
const SR := [9.5, 19.5, -7.5, -1.0]
const RACKS := [[16.49, false], [15.54, true], [13.66, false], [12.71, true], [10.83, false], [9.88, false]]
const AISLES := [14.6, 11.77]
static var STORE_MARKS := true


static func spec() -> Dictionary:
	var sp: Dictionary = MAIN.spec()
	MAIN.LABELS = false
	MAIN.NCUT = [SR[0], 20.0]
	MAIN.STORE_Y0 = float(SR[2])
	sp.name = "UA-05 FURIES - CANISTER STORE BEHIND THE ROLL DOOR"
	sp.file = "floor_furies_store"
	sp.sub = "THE STORE LAID OPEN AT ITS REAL DOOR - THE LIVE FURIES FLOOR BESIDE IT - 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	var tubes: Array = sp.tubes
	# the room is laid open in the HALL layer (as the Wyvern hangar view): rock and wall in front are cut away
	tubes[2] = {"kind": "room", "axis": "n", "rect": SR, "gate": [16, 19], "hd": 5.0}
	var h0: Callable = sp.hall
	sp.hall = func(S: Array) -> void:
		h0.call(S)
		_store_open(S, {})
		MAIN._store_cross(S)
	sp.key = 10
	sp.closeups = [
		{"at": [12.4, -3.2, 1.6], "size": [860, 330], "frame": 10, "title": "THE STORE - FOUR RACK BLOCKS - THREE STACKER CRANES - CART LANE AND DOCK - CONDITIONING WALL"},
		{"at": [17.3, -5.9, 1.8], "size": [430, 260], "frame": 10, "title": "MAIN STACKER AT THE DOCK - SWAPS THE ORDER ONTO THE CART"},
		{"at": [16.9, 0.6, 1.2], "size": [430, 260], "frame": 4, "title": "HAND-OFF AT THE ROLL DOOR - THE CART COMES IN FROM THE FLOOR"},
		{"at": [13.4, -3.6, 2.2], "size": [430, 260], "frame": 14, "title": "AISLE STACKER BETWEEN TWO RACK FACES - SIX LEVELS"},
		{"at": [16.9, -3.0, 2.2], "size": [430, 260], "frame": 18, "title": "MAIN STACKER RACKS THE FRESH CANISTER IN THE SLOT"},
	]
	sp.strip_at = [16.6, -3.6, 2.0]
	sp.strip = [
		{"frame": 1, "text": "1 A FRESH CANISTER LEAVES CANISTERING ON THE STORE CART", "at": [16.0, 5.0, 1.0]},
		{"frame": 5, "text": "2 THE ROLL DOOR RISES - THE CART DRIVES THROUGH THE PASSAGE UP THE LANE", "at": [17.2, -1.6, 1.4]},
		{"frame": 2, "text": "3 THE MAIN STACKER PULLS THE NEXT ORDER OUT OF ITS SLOT"},
		{"frame": 10, "text": "4 AT THE DOCK IT SETS THE ORDER ON THE CART AND LIFTS THE FRESH CANISTER OFF", "at": [17.2, -5.6, 1.6]},
		{"frame": 15, "text": "5 IT RUNS BACK DOWN THE AISLE AND RACKS THE FRESH ONE IN THE SAME SLOT"},
		{"frame": 17, "text": "6 THE CART LEAVES WITH THE ORDER - THE DOOR SHUTS BEHIND IT", "at": [17.0, 0.5, 1.5]},
		{"frame": 19, "text": "7 THE ORDER GOES TO THE MAGAZINE LOAD STATION", "at": [13.0, 4.8, 1.5]},
		{"frame": 26, "text": "8 THE CART RETURNS TO CANISTERING FOR THE NEXT ONE", "at": [15.5, 6.0, 1.0]},
	]
	return sp


## Aisle stacker k (0, 1): two puts and two picks a loop, each at a rack slot (6 levels, 0.16-tile slot pitch). It
## parks, runs the fork out to the slot (+ east face, - west face), lets go or lifts, runs it in, then travels:
##   u .00-.05 fork in from pick A (west) | .05-.15 to B | .15-.25 put east | .25-.45 to C | .45-.55 pick west
##   .55-.70 to D | .70-.80 put east | .80-.95 to A | .95-1.0 fork out to pick A    (u = PH + 0.37 k, wraps)
static func astack(k: int) -> Dictionary:
	var u := fposmod(PH + 0.37 * k, 1.0)
	var y := float(trk([[0.05, -4.94], [0.15, -3.66], [0.25, -3.66], [0.45, -2.38], [0.55, -2.38], [0.7, -4.3], [0.8, -4.3], [0.95, -4.94]], false, u))
	var z := float(trk([[0.05, 1.27], [0.15, 2.51], [0.25, 2.51], [0.45, 0.65], [0.55, 0.65], [0.7, 1.89], [0.8, 1.89], [0.95, 1.27]], false, u))
	var f := float(trk([[0.0, 0.62], [0.05, 0.0], [0.15, 0.0], [0.2, 0.62], [0.25, 0.0], [0.45, 0.0], [0.5, 0.62], [0.55, 0.0], [0.7, 0.0], [0.75, 0.62], [0.8, 0.0], [0.95, 0.0], [1.0, 0.62]], false, u))
	var east := (u >= 0.1 and u < 0.3) or (u >= 0.65 and u < 0.85)
	return {"y": y, "z": z, "fork": f if east else -f, "has": u < 0.2 or (u >= 0.5 and u < 0.75)}


## A stacker crane drawn large enough to read: floor rail, bottom carriage with drive and cab, twin mast to the top
## guide rail, lifting carriage, telescopic fork (fx tiles, + east), the canister on it.
static func crane(pt: Dictionary, gm: Dictionary, x: float, y: float, z: float, fx: float, has: bool, g: int, ya: float, yb: float) -> void:
	pg(gm, [Vector3(x - 0.05, ya, 0.0), Vector3(x + 0.05, ya, 0.0), Vector3(x + 0.05, yb, 0.0), Vector3(x - 0.05, yb, 0.0)], STEEL_L)
	bx(pt, x - 0.06, x + 0.06, ya, yb, 5.1, 5.3, GUN)                       # top guide rail
	bx(pt, x - 0.17, x + 0.17, y - 0.32, y + 0.32, 0.0, 0.42, ORANGE)        # bottom carriage, wheels on the rail
	bx(pt, x - 0.15, x + 0.15, y + 0.2, y + 0.34, 0.42, 1.2, Color8(60, 70, 80))   # drive cabinet
	for s: float in [-0.2, 0.2]:
		bx(pt, x - 0.05, x + 0.05, y + s - 0.04, y + s + 0.04, 0.42, 5.1, YEL)    # twin mast
	bx(pt, x - 0.07, x + 0.07, y - 0.26, y + 0.26, 4.9, 5.1, YEL)            # head frame on the guide rail
	bx(pt, x - 0.16, x + 0.16, y - 0.17, y + 0.17, z - 0.3, z + 0.02, ORANGE)  # lifting carriage
	bx(pt, minf(x, x + fx), maxf(x, x + fx), y - 0.09, y + 0.09, z - 0.04, z + 0.02, STEEL_L)   # fork
	ln(pt, Vector3(x, y - 0.12, 5.1), Vector3(x, y - 0.12, z + 0.02), HAZ_K)   # hoist belt
	if has:
		can(pt, Vector3(x + fx, y, z + 0.27), 0.0, 0.0, g)


static func _store_open(S: Array, _t: Dictionary) -> void:
	var x0 := float(SR[0])
	var x1 := float(SR[1])
	var y0 := float(SR[2])
	var y1 := float(SR[3])
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	var p0 := M.part(S, 0)
	bx(p0, x0, x1, y0, 0.0, -0.6, 0.0, Color8(92, 96, 94), Vector3.ZERO, {"edge": false})
	bx(p0, x1, x1 + 0.4, y0 - 0.4, 0.0, -1.4, 0.15, Color8(66, 60, 52))      # cut rock edge, east
	bx(p0, x0 - 0.4, x0, y0 - 0.4, 0.0, 0.0, 6.6, Color8(104, 108, 102))     # west wall
	bx(p0, x0, x1, y0 - 0.4, y0, 0.0, 6.6, Color8(112, 114, 108))            # north wall
	for k in 6:
		ln(p0, Vector3(x0 + 0.01, y0 + 1.3 * k, 0.0), Vector3(x0 + 0.01, y0 + 1.3 * k, 6.6), STEEL_D, Vector3(1, 0, 0))
	for k in 11:
		ln(p0, Vector3(x0 + k * 1.0, y0 + 0.01, 0.0), Vector3(x0 + k * 1.0, y0 + 0.01, 6.6), STEEL_D, Vector3(0, 1, 0))
	ln(p0, Vector3(x0 + 0.01, y0, 1.0), Vector3(x0 + 0.01, 0.0, 1.0), YEL, Vector3(1, 0, 0))
	ln(p0, Vector3(x0, y0 + 0.01, 1.0), Vector3(x1, y0 + 0.01, 1.0), YEL, Vector3(0, 1, 0))
	for xa: Array in [[x0, 16.0], [19.0, x1]]:   # the hall wall cut down to its footing in front of the store
		bx(p0, float(xa[0]), float(xa[1]), -0.05, 0.25, 0.0, 0.7, Color8(120, 122, 116))
		ln(p0, Vector3(float(xa[0]), 0.25, 0.7), Vector3(float(xa[1]), 0.25, 0.7), Color8(70, 66, 60), Vector3(0, 0, 1))
	for k in 5:
		glow(pt, Vector3(x0 + 1.0 + k * 2.2, y0 + 0.05, 5.9), 0.5, Color(1.0, 0.9, 0.6, 0.5))
	# cart lane from the passage to the dock, hazard edge
	pg(gm, [Vector3(16.85, y0 + 0.4, 0.0), Vector3(17.3, y0 + 0.4, 0.0), Vector3(17.3, 0.0, 0.0), Vector3(16.85, 0.0, 0.0)], Color8(84, 88, 86))
	haz(gm, Vector3(17.3, y0 + 0.4, 0.01), Vector3(17.3, 0.0, 0.01), int(-y0 * 3.0), Vector3(0, 0, 1))
	# cross aisle walk lines
	ln(gm, Vector3(x0 + 0.2, y0 + 1.95, 0.01), Vector3(16.8, y0 + 1.95, 0.01), PAINT, Vector3(0, 0, 1))
	ln(gm, Vector3(x0 + 0.2, y0 + 0.5, 0.01), Vector3(16.8, y0 + 0.5, 0.01), PAINT, Vector3(0, 0, 1))
	var ry0 := y0 + 2.0
	var ry1 := y1 - 0.4
	for r: Array in RACKS:
		if float(r[0]) < x1 - 0.25:
			_can_rack(pt, float(r[0]), ry0, ry1, bool(r[1]))
	# east staging bay (kept low so the cart lane and the main stacker stay in sight): two buffer pallets of canisters
	# for the next magazine orders, a spare cart on its charger
	for py: float in [-4.6, -3.0]:
		bx(pt, 18.2, 19.2, py - 0.55, py + 0.55, 0.0, 0.18, Color8(150, 120, 70))
		for i in 6:
			can(pt, Vector3(18.7, py - 0.42 + i * 0.17, 0.34), 0.0, 0.0, [0, 1, 2, 3, 4, 7][i])
	amr(S, 18.7, -1.9, 0.0)
	cabinet(pt, 19.2, 19.45, -2.15, -1.65, 1.2, Color8(70, 92, 110), Color8(120, 190, 240))
	# main stacker (the story's), aisle x 17.75 from the dock to the passage
	var st := MAIN.stacker()
	crane(pt, gm, 17.75, float(st.y), float(st.z), float(st.fork), bool(st.has), int(st.g), y0 + 0.5, y1)
	# two aisle stackers serve the west blocks
	for k in 2:
		var a := astack(k)
		crane(pt, gm, float(AISLES[k]), float(a.y), float(a.z), float(a.fork), bool(a.has), 1 + 3 * k, y0 + 1.6, y1)
	# cart dock at the far end of the lane: bumper, lamps
	bx(pt, 16.75, 17.35, y0 + 0.4, y0 + 0.5, 0.0, 0.5, YEL)
	haz(pt, Vector3(16.75, y0 + 0.5, 0.3), Vector3(17.35, y0 + 0.5, 0.3), 4, Vector3(0, 1, 0))
	var dl := Color8(80, 200, 110) if (PH > 0.24 and PH < 0.37) else Color8(200, 60, 50)
	bx(pt, 16.7, 16.8, y0 + 0.4, y0 + 0.48, 1.2, 1.45, dl)
	glow(pt, Vector3(16.75, y0 + 0.6, 1.3), 0.8, Color(dl.r, dl.g, dl.b, 0.3))
	# climate and battery-conditioning wall on the far wall: air handlers, chargers, ducts up to the plenum
	for i in int((x1 - x0) / 0.9):
		var cx := x0 + 0.2 + i * 0.9
		cabinet(pt, cx, cx + 0.7, y0 + 0.05, y0 + 0.38, 2.6 if i % 2 == 0 else 2.0, Color8(70, 80, 92) if i % 2 == 0 else Color8(80, 90, 80))
	bx(pt, x0 + 0.1, x1 - 0.1, y0 + 0.06, y0 + 0.36, 3.2, 3.6, STEEL)
	for x: float in [x0 + 1.0, x0 + 3.7, x0 + 6.4, x1 - 1.0]:
		rod(pt, Vector3(x, y0 + 0.25, 3.6), Vector3(x, y0 + 0.25, 6.6), 0.25, STEEL)
	# fire foam: sprinkler mains over each aisle, generator high on the west wall
	for x: float in [AISLES[0], AISLES[1], 17.3]:
		rod(pt, Vector3(x, y0 + 0.5, 5.7), Vector3(x, y1 - 0.3, 5.7), 0.06, FOAMC)
	rod(pt, Vector3(x0 + 0.3, y0 + 0.6, 5.7), Vector3(17.3, y0 + 0.6, 5.7), 0.06, FOAMC)
	bx(pt, x0 + 0.02, x0 + 0.32, y0 + 0.6, y0 + 1.3, 3.4, 4.3, FOAMC)
	# type and count boards on the west wall (bar = stock of each type)
	for b in 3:
		var by := y0 + 0.5 + b * 0.5
		bx(pt, x0 + 0.02, x0 + 0.06, by, by + 0.42, 2.2, 2.9, Color8(24, 28, 30))
		bx(pt, x0 + 0.065, x0 + 0.07, by + 0.04, by + 0.04 + 0.34 * [0.8, 0.45, 0.55][b], 2.4, 2.65, [C_HARPY, C_STRIX, C_HALO][b])
	# inspection bench in the cross aisle: an opened canister, battery tester, two crew
	bx(pt, x0 + 0.7, x0 + 1.9, y0 + 0.75, y0 + 1.1, 0.0, 0.9, STEEL_D)
	can(pt, Vector3(x0 + 1.25, y0 + 0.92, 1.15), 0.0, 0.0, 5)
	cabinet(pt, x0 + 1.95, x0 + 2.25, y0 + 0.75, y0 + 1.05, 1.2, Color8(70, 80, 92))
	fig(S, WORKER, x0 + 1.2, y0 + 1.35, 6, "act_%d" % (int(PH * 16.0) % 2))
	fig(S, WORKER, x0 + 2.1, y0 + 1.35, 7, "act_%d" % (int(PH * 16.0 + 1.0) % 2))
	fig(S, WORKER, 14.0, y0 + 0.6, 0, "act_0")
	walk(S, WORKER, [Vector2(x0 + 2.6, y0 + 1.6), Vector2(16.5, y0 + 1.6)], 0.5 + 0.5 * osc(1.0))
	for x: float in [AISLES[1], AISLES[0], 17.75]:
		glow(pt, Vector3(x, -3.4, 0.02), 2.2, Color(1.0, 0.88, 0.6, 0.1))
	_slot_can(S)
	if STORE_MARKS:
		_store_marks()


static func _store_marks() -> void:
	mark(1, 17.6, -1.2, 1.2, "ROLL DOOR AND PASSAGE - THE HAND-OFF - CARTS IN FROM CANISTERING AND OUT TO THE MAGAZINE")
	mark(2, 17.05, -6.8, 0.8, "CART LANE AND DOCK AT THE FAR END - THE MAIN STACKER SWAPS THE LOAD HERE - DOCK LAMP")
	mark(3, 17.75, -4.2, 5.4, "MAIN STACKER CRANE - FLOOR RAIL AND TOP GUIDE - TWIN MAST - LIFTING CARRIAGE - TELESCOPIC FORK")
	mark(4, 18.7, -3.8, 1.0, "STAGING BAY - BUFFER PALLETS FOR THE NEXT MAGAZINE ORDERS - SPARE CART ON ITS CHARGER")
	mark(5, 16.0, -2.4, 4.4, "CANISTER RACKS - SIX LEVELS - CAP COLOUR SHOWS THE DRONE - ABOUT 1000 IN STORE")
	mark(6, 14.6, -5.0, 5.6, "TWO AISLE STACKERS - EACH SERVES THE RACK FACES ON BOTH SIDES OF ITS AISLE")
	mark(7, 12.7, -2.6, 4.0, "WEST RACK BLOCKS - BACK TO BACK - CAPS FACE THE AISLE THEY ARE PICKED FROM")
	mark(8, 13.0, -7.4, 3.2, "CLIMATE AND BATTERY-CONDITIONING WALL - AIR HANDLERS - DUCTS - TRICKLE CHARGERS")
	mark(9, 10.6, -6.6, 1.4, "INSPECTION BENCH - A CANISTER OPENED FOR A SEAL AND BATTERY CHECK - TWO CREW")
	mark(10, 9.55, -6.2, 3.6, "TYPE AND COUNT BOARDS - HARPY - STRIX - HALO - FIRE FOAM GENERATOR AND SPRINKLER MAINS")
	mark(11, 8.6, 7.0, 7.3, "THE LIVE FURIES FLOOR - CHAIN MAGAZINE - REVOLVERS - RECOVERY LINE - SEE THE FLOOR SHEET")
