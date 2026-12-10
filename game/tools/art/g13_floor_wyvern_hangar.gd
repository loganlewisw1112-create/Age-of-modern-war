extends "res://tools/art/g13_floor_wyvern.gd"
## G13 slice 5 air wing: UA-01 WYVERN FLOOR - STORAGE HANGAR (8 JETS), round 2 (fl-wyvern-9; owner 2026-12-09: the
## hangar must NOT wrap round the main floor: ONE compact rectangle going straight back from its real door).
## The LIVE strike floor (its own loop) with the hangar behind its north-wall door [12, 16] laid open (roof off, near
## rock cut down to the floor) and drawn in the hall layer; the hall's north wall is redrawn there as a solid.
##   hangar   one rectangle x 8.0..17.8, y -9.4..0 (39 x 38 m). Frame: screen x = 900 + 32 (x - y) <= 1800, so the
##            far east corner needs x1 - y0 <= 27.6 (17.8 + 9.8 with the wall). Two rows of nose-to-door places at
##            y -2.6 and -7.0 (the strike floor carts' near and deep spots), columns 1.7 tiles (6.8 m) apart for
##            6 m folded wings: x 8.9 10.6 12.3 14.0 = the 8 bays; the cart lane x 14.75..16.05 runs clear from the
##            door to the back wall; column x 16.8 = crane transfer spot (near row) and the hangar lift (deep row).
##   mover    25 t overhead bridge crane on wall runways at 12 m: lifts any jet over the others to any bay, the
##            transfer spot or the lift; the strike floor's carts take the door column out; the line's AGV (F)
##            brings the finished jet in and then rides the lift down under jet C.
##   lift     x 16.05..17.55, y -9.05..-4.95, two-way, 10 m down to the store level (floor wyvern_store).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=wyvern_hangar --frames=0-47 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 48 frames; strike floor: door .20-.26 / .69-.75, carts .24-.66, finished jet in .62-.71)
##   lift     bottom at the seam | up with X .25-.33 | down empty .40-.47 | up with Y .57-.65 | down with C on F .88-.94
##   crane    X lift -> transfer spot .34-.39 | Y lift -> deep spot .66-.72 | C bay C -> lift .80-.86 |
##            X transfer spot -> bay C .885-.965 | park over the lane .965-1.0
##   AGV F    out from under the finished jet .75-.78 | up the lane .78-.83 | under C on the lift deck .86-.875
##   bays     8 full at the seam; transfer spot clear; store timings in g13_floor_wyvern_store.gd

const MAINS = preload("res://tools/art/g13_floor_wyvern.gd")
const HZ0 := -13.0                 # store level floor (m) - fl-wyvern-14: was -10; every stacker top now 1.1 m under a 1 m slab under the weapons room and hangar
const R1 := -2.6
const R2 := -7.0
const HX0 := 8.0
const HX1 := 17.8
const HY0 := -9.4
const BCOL := [8.9, 10.6, 12.3, 14.0]
const TSPOT := Vector2(16.8, -2.6)
const LIFTC := Vector2(16.8, -7.0)
const CBAY := Vector2(12.3, -7.0)
const DPS := Vector2(14.0, -7.0)
const NPS := Vector2(14.0, -2.6)
const CPARK := Vector2(15.4, -4.8)
const LANEX := 15.4
const LX0 := 16.05
const LX1 := 17.55
const LY0 := -9.05
const LY1 := -4.95
const CRZ := 12.0
const ROCKC := Color8(62, 58, 51)
const WALLC := Color8(112, 114, 108)
const FLOORC := Color8(88, 92, 88)
const HWALLC := Color8(122, 124, 118)


static func _tubes() -> Array:
	var tubes: Array = []
	for t: Dictionary in MAINS.spec().tubes:
		var g := Array(t.get("gate", []))
		if g == [12, 16] and String(t.get("axis", "")) == "n":
			# fl-wyvern-10: one wall gap x 8..18 (a room tube 0.05 m tall, nothing of it shows): the kit draws no wall
			# tiles there; the hall layer draws the wall cut low (parent _cut_wall) and the hangar behind it.
			tubes.append({"kind": "room", "axis": "n", "rect": [8.0, 18.0, -0.3, 0.0], "gate": [8, 18], "hd": 0.05})
		else:
			tubes.append(t)
	return tubes


static func spec() -> Dictionary:
	var sp: Dictionary = MAINS.spec()
	NCUT = [8.0, 18.0]   # fl-wyvern-10: the hall north wall cut low along the hangar's span (parent _cut_wall)
	sp.tubes = _tubes()
	sp.hall = _hall_h
	sp.name = "UA-01 WYVERN FLOOR - STORAGE HANGAR 8 JETS - OWN TWO-WAY LIFT TO 16 MORE BELOW"
	sp.file = "floor_wyvern_hangar"
	sp.frames = 48
	sp.key = 16
	sp["sub"] = "THE LIVE STRIKE FLOOR - ITS HANGAR LAID OPEN BEHIND THE REAL DOOR - ONE ROOM 39 X 38 M - SAME 4 M TILE"
	sp.closeups = [
		{"at": [14.6, -5.6, 6.0], "size": [430, 260], "frame": 17, "title": "OVERHEAD CRANE - SPREADER ON FOUR HOIST POINTS - LIFTS JET X OFF THE LIFT TO THE TRANSFER SPOT"},
		{"at": [16.8, -7.0, 2.0], "size": [430, 260], "frame": 41, "title": "HANGAR LIFT - AGV F DRIVES UNDER JET C ON THE DECK - DECK LOCKED - GATE BAR UP"},
		{"at": [16.8, -7.0, -2.0], "size": [430, 260], "frame": 43, "title": "THE DECK GOES DOWN THE WELL WITH C ON AGV F - RACK DRIVES ON FOUR GUIDE COLUMNS"},
		{"at": [14.0, -1.6, 1.2], "size": [430, 260], "frame": 33, "title": "HAND-OFF AT THE DOOR - AGV F SETS THE FINISHED JET ON THE NEAR SPOT - WALL CUT LOW TO SHOW IT"},
	]
	sp.strip_at = [13.6, -5.0, 3.0]
	sp.strip_size = [470, 300]
	sp.strip = [
		{"frame": 2, "text": "SEAM - 8 BAYS FULL - THE LIFT DECK IS DOWN AT THE STORE LEVEL"},
		{"frame": 14, "text": "LIFT BRINGS JET X UP FROM THE STORE - CARTS COME IN THROUGH THE DOOR"},
		{"frame": 17, "text": "CRANE LIFTS X OVER THE BAYS TO THE TRANSFER SPOT - CARTS LIFT THE READY PAIR"},
		{"frame": 28, "text": "READY PAIR GONE TO THE DECK - LIFT WENT DOWN EMPTY - NOW BRINGS UP JET Y"},
		{"frame": 33, "text": "CRANE SETS Y ON THE DEEP SPOT - THE FINISHED JET COMES IN TO THE NEAR SPOT"},
		{"frame": 38, "text": "AGV F LEAVES THE NEW JET - CRANE TAKES JET C FROM ITS BAY TO THE LIFT"},
		{"frame": 42, "text": "F DRIVES UNDER C ON THE DECK AND JACKS IT - CRANE GOES FOR X"},
		{"frame": 45, "text": "C GOES DOWN ON F - X INTO BAY C - ALL 8 BAYS FULL AGAIN"},
	]
	return sp


## Bay places (8) in a fixed order: near row west to east, then deep row.
static func _places() -> Array:
	var out: Array = []
	for r: float in [R1, R2]:
		for x: float in BCOL:
			out.append(Vector2(x, r))
	return out


## The hangar laid open: floor slab round the lift well, far walls (west, north) with lamps and panel lines, a low cut
## rock rim on the open east side, the hall's north wall redrawn solid either side of the door, bay marks, ground power.
static func _hroom(S: Array) -> void:
	var pt := M.part(S, 0)
	var gm := M.part(S, -1)
	var ed := {"edge": false}
	bx(pt, HX0, HX1, LY1, 0.0, -0.8, 0.0, FLOORC, Vector3.ZERO, ed)
	bx(pt, HX0, LX0 - 0.15, HY0, LY1, -0.8, 0.0, FLOORC, Vector3.ZERO, ed)
	bx(pt, LX1 + 0.15, HX1, HY0, LY1, -0.8, 0.0, FLOORC, Vector3.ZERO, ed)
	bx(pt, LX0 - 0.15, LX1 + 0.15, HY0, LY0 - 0.15, -0.8, 0.0, FLOORC, Vector3.ZERO, ed)
	bx(pt, HX1, HX1 + 0.2, HY0 - 0.4, -0.4, -7.0, 0.05, ROCKC)                     # cut rock rim, east (open side)
	if NCUT.is_empty():
		for sg: Array in [[HX0 - 0.4, 12.0], [16.0, HX1 + 0.2]]:                      # hall north wall, solid
			bx(pt, sg[0], sg[1], -0.4, 0.0, 0.0, WHM, HWALLC)
		bx(pt, 12.0, 16.0, -0.4, 0.0, 6.0, WHM, HWALLC)                               # lintel over the door
	bx(pt, HX0 - 0.4, HX0, HY0 - 0.4, -0.4, 0.0, CRZ + 1.0, WALLC.darkened(0.08))      # west wall
	bx(pt, HX0, HX1, HY0 - 0.4, HY0, 0.0, CRZ + 1.0, WALLC)                           # north wall
	for k in 9:
		var y := HY0 + k * 1.1
		ln(pt, Vector3(HX0 + 0.01, y, 0.0), Vector3(HX0 + 0.01, y, CRZ + 1.0), STEEL_D, Vector3(1, 0, 0))
	for k in 10:
		var x := HX0 + k * 1.0
		ln(pt, Vector3(x, HY0 + 0.01, 0.0), Vector3(x, HY0 + 0.01, CRZ + 1.0), STEEL_D, Vector3(0, 1, 0))
	ln(pt, Vector3(HX0 + 0.01, HY0, 1.0), Vector3(HX0 + 0.01, -0.4, 1.0), YEL, Vector3(1, 0, 0))
	ln(pt, Vector3(HX0, HY0 + 0.01, 1.0), Vector3(HX1, HY0 + 0.01, 1.0), YEL, Vector3(0, 1, 0))
	for k in 4:   # high-bay lamps
		glow(pt, Vector3(HX0 + 0.1, -8.0 + k * 2.2, CRZ - 1.0), 0.7, Color(1.0, 0.9, 0.6, 0.45))
		glow(pt, Vector3(9.5 + k * 2.2, HY0 + 0.1, CRZ - 1.0), 0.7, Color(1.0, 0.9, 0.6, 0.45))
	var lane := Color(0.86, 0.68, 0.24, 0.6)   # the cart lane edges, door to back wall
	for x: float in [14.78, 16.0]:
		ln(gm, Vector3(x, HY0 + 0.1, 0.01), Vector3(x, -0.45, 0.01), lane, Vector3(0, 0, 1))
	for p: Vector2 in _places() + [TSPOT]:
		var c := YEL if p != TSPOT else Color8(110, 220, 120)
		for s: float in [-0.78, 0.78]:
			ln(gm, Vector3(p.x + s, p.y - 2.1, 0.01), Vector3(p.x + s, p.y + 2.05, 0.01), Color(c.r, c.g, c.b, 0.55), Vector3(0, 0, 1))
		ln(gm, Vector3(p.x - 0.78, p.y + 2.05, 0.01), Vector3(p.x + 0.78, p.y + 2.05, 0.01), Color(c.r, c.g, c.b, 0.55), Vector3(0, 0, 1))
		if p != TSPOT:   # ground power pedestal behind the tail, cable to the jet
			cabinet(pt, p.x + 0.35, p.x + 0.6, p.y - 2.3, p.y - 2.1, 1.1, Color8(70, 92, 110), Color8(120, 190, 240))
			ln(pt, Vector3(p.x + 0.45, p.y - 2.1, 0.6), Vector3(p.x + 0.3, p.y - 1.6, 0.9), HAZ_K)
	# fire protection: deluge main along the far walls at 9 m, two high-expansion foam generators, two foam monitors
	rod(pt, Vector3(HX0 + 0.1, HY0 + 0.1, 9.0), Vector3(HX0 + 0.1, -0.5, 9.0), 0.16, FOAMC)
	rod(pt, Vector3(HX0 + 0.1, HY0 + 0.1, 9.0), Vector3(HX1 - 0.1, HY0 + 0.1, 9.0), 0.16, FOAMC)
	for x: float in [10.0, 13.6]:
		bx(pt, x - 0.35, x + 0.35, HY0, HY0 + 0.3, 7.0, 7.8, Color8(196, 200, 196))
		bx(pt, x - 0.3, x + 0.3, HY0 + 0.3, HY0 + 0.32, 7.1, 7.7, FOAMC)
	for m: Vector2 in [Vector2(HX0 + 0.3, -4.8), Vector2(HX1 - 0.3, -0.8)]:
		cz(pt, m.x, m.y, 0.0, 1.3, 0.1, FOAMC, 6)
		rod(pt, Vector3(m.x, m.y, 1.3), Vector3(m.x + 0.3, m.y + 0.3, 1.6), 0.06, FOAMC)


static func _hstow(S: Array, p: Vector2, z := 0.0) -> void:
	wy(S, wy_pose(1.0, 0.0, 0.0, 0.0, 1.0), p.x, p.y, z, PI * 0.5)


## Parked jets: five bays never move; the near and deep spots (the ready pair), bay C, the transfer spot.
static func _hjets(S: Array) -> void:
	var pl := _places()
	for i: int in [0, 1, 2, 4, 5]:
		_hstow(S, pl[i])
	if PH < 0.40 or PH >= 0.71:
		_hstow(S, NPS)
	if PH < 0.40 or PH >= 0.72:
		_hstow(S, DPS)
	if PH < 0.80 or PH >= 0.965:
		_hstow(S, CBAY)
	if PH >= 0.39 and PH < 0.885:
		_hstow(S, TSPOT)


## The strike floor's two airframe carts and the ready pair they carry out (its own timings), drawn whole here.
static func _carts(S: Array) -> void:
	for lane in 2:
		var st := _cart_state(lane)
		var p: Vector2 = st.p
		cart(S, p.x, p.y, float(st.z), float(st.yaw), float(st.load))
		if PH >= 0.40 and PH < 0.99:
			var bay := 0.5 * ss(0.88, 0.91, PH) if lane == 1 else 0.0
			var jz := float(st.z) + 0.55 * float(st.load) if PH < 0.87 else 2.0
			var jp := p if PH < 0.87 else Vector2(XF if lane == 0 else XR, YC)
			wy(S, wy_pose(1.0, 0.12 * ss(0.96, 1.0, PH), 0.0, 0.0, 1.0, bay), jp.x, jp.y, jz, float(st.yaw) if PH < 0.87 else PI, PH > 0.97)


static func _hall_h(S: Array) -> void:
	_hall_build(S)
	_hroom(S)
	_hlift(S)
	_hcrane(S)
	_hjets(S)
	_deckjets(S)
	_carts(S)
	_fin(S)
	_hlabels()
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))


## Hangar lift deck height (m): bottom at the seam, up with X, down empty, up with Y, down with C on AGV F.
static func _lz() -> float:
	return float(trk([[0.0, HZ0], [0.25, HZ0], [0.33, 0.0], [0.40, 0.0], [0.47, HZ0], [0.57, HZ0], [0.65, 0.0], [0.88, 0.0],
		[0.94, HZ0], [1.0, HZ0]]))


## fl-wyvern-10: the four guide columns stand just beyond the deck ends (16.6 m clear between them) so a 16 m jet
## crosses between them onto the deck from the lane side without touching one.
## The hangar's own two-way jet lift: an open well in the hangar floor down to the store level, four guide columns
## with drive racks and pinion drive units, a girder deck with cradle pads, a gate bar on the lane side, locking
## bolts at the top landing, interlock lamps on the head frame (green: deck here and locked, red flashing: moving).
static func _hlift(S: Array, deep := false) -> void:
	var pt := M.part(S, 0)
	var z := _lz()
	var zb := HZ0 if deep else -0.8
	for e: Array in [[LX0 - 0.15, LX0, LY0 - 0.15, LY1], [LX0 - 0.15, LX1 + 0.15, LY0 - 0.15, LY0]]:
		bx(pt, e[0], e[1], e[2], e[3], -0.8 if deep else -6.0, 0.0, Color8(70, 72, 70))   # well lining (far faces)
	for k in (0 if deep else 2):   # landing marks down the well
		ln(pt, Vector3(LX0 + 0.01, LY0, -1.5 - k * 2.2), Vector3(LX0 + 0.01, LY1, -1.5 - k * 2.2), YEL.darkened(0.3), Vector3(1, 0, 0))
	var pc := M.part(S, 1)
	for c: Vector2 in [Vector2(LX0 + 0.1, LY0 - 0.12), Vector2(LX1 - 0.1, LY0 - 0.12), Vector2(LX0 + 0.1, LY1 + 0.12), Vector2(LX1 - 0.1, LY1 + 0.12)]:
		bx(pc, c.x - 0.1, c.x + 0.1, c.y - 0.1, c.y + 0.1, zb, 9.5, YEL)          # guide column with its drive rack
		for k in 15:
			var kz := 9.0 - k * 1.3
			if kz > zb:
				ln(pc, Vector3(c.x + 0.101, c.y - 0.06, kz), Vector3(c.x + 0.101, c.y + 0.06, kz + 0.3), HAZ_K, Vector3(1, 0, 0))
		if z > zb + 0.9:
			bx(pc, c.x - 0.18, c.x + 0.18, c.y - 0.18, c.y + 0.18, z - 0.9, z + 0.05, STEEL)   # pinion drive unit
	for e: Array in [[LX0 - 0.05, LX1 + 0.05, LY0 - 0.22, LY0 - 0.02], [LX0 - 0.05, LX1 + 0.05, LY1 + 0.02, LY1 + 0.22],
			[LX0 - 0.05, LX0 + 0.1, LY0 - 0.22, LY1 + 0.22], [LX1 - 0.1, LX1 + 0.05, LY0 - 0.22, LY1 + 0.22]]:
		bx(pc, e[0], e[1], e[2], e[3], 9.5, 9.9, YEL)                              # head frame
	if z > (HZ0 + 0.8 if deep else -6.0):
		bx(pc, LX0 + 0.2, LX1 - 0.2, LY0 + 0.2, LY1 - 0.2, z - 0.8, z, Color8(80, 86, 84))   # deck (girder box)
		haz(pc, Vector3(LX0 + 0.2, LY1 - 0.19, z - 0.4), Vector3(LX1 - 0.2, LY1 - 0.19, z - 0.4), 8, Vector3(0, 1, 0))
		for dy: float in [-1.1, 1.1]:   # cradle pads under the main gear
			bx(pc, LIFTC.x - 0.25, LIFTC.x + 0.25, LIFTC.y + dy - 0.15, LIFTC.y + dy + 0.15, z, z + 0.12, PADC)
	var lk := 1.0 - ss(0.0, 0.05, absf(z))
	for c: Vector2 in [Vector2(LX0 + 0.1, LIFTC.y), Vector2(LX1 - 0.1, LIFTC.y)]:   # locking bolts at the top landing
		bx(pc, c.x - 0.05 - 0.15 * lk, c.x + 0.05 + 0.15 * lk, c.y - 0.08, c.y + 0.08, -0.5, -0.3, STEEL_L)
	var up := absf(z) < 0.05
	bx(pc, LX0 - 0.1, LX0 - 0.02, LY0 + 0.3, LY1 - 0.3, 0.9, 1.0, YEL if not up else Color8(120, 110, 60))  # gate bar
	for y: float in [LY0 + 0.3, LY1 - 0.3]:
		bx(pc, LX0 - 0.1, LX0 - 0.02, y - 0.05, y + 0.05, 0.0, 1.0, YEL)
	for k in 2:
		glow(pc, Vector3(LX0 + 0.3 + k * 0.9, LY1, 9.7), 0.2, Color(0.4, 1.0, 0.5, 0.9) if up else Color(1.0, 0.25, 0.15, 0.9 * float(int(PH * 64.0 + k) % 2)))


## Crane moves [pick, lifted, arrived, set]: X lift -> transfer spot, Y lift -> deep spot, C bay C -> lift,
## X transfer spot -> bay C. Hook point keys (tiles) include the empty approaches.
const CMOV := [[0.34, 0.35, 0.38, 0.39], [0.66, 0.67, 0.71, 0.72], [0.78, 0.79, 0.83, 0.84], [0.875, 0.89, 0.955, 0.965]]


static func _crs() -> Dictionary:
	var p: Vector2 = trk([[0.0, CPARK], [0.31, CPARK], [0.335, LIFTC], [0.35, LIFTC], [0.38, TSPOT], [0.63, TSPOT], [0.655, LIFTC],
		[0.67, LIFTC], [0.71, DPS], [0.73, DPS], [0.765, CBAY], [0.79, CBAY], [0.83, LIFTC], [0.845, LIFTC], [0.87, TSPOT],
		[0.89, TSPOT], [0.955, CBAY], [0.97, CBAY], [1.0, CPARK]])
	var load := false
	var jz := 0.0
	var low := 0.0
	for m: Array in CMOV:
		if PH >= float(m[0]) and PH < float(m[3]):
			load = true
			jz = 4.8 * ss(float(m[0]), float(m[1]), PH) * (1.0 - ss(float(m[2]), float(m[3]), PH))
		low = maxf(low, ss(float(m[0]) - 0.015, float(m[0]), PH) * (1.0 - ss(float(m[3]), float(m[3]) + 0.015, PH)))
	var sz := jz + 4.3 if load else 9.0 - 4.7 * low
	return {"p": p, "jz": jz, "sz": sz, "load": load}


## Overhead bridge crane: runways along y on west-wall corbels and on an east column line (x 17.65, columns between
## the rows so the lift and the transfer spot stay clear), box girder along x, crab with the hoist, spreader beam and
## four slings to the jet's hoist points; amber lamp flashing while it carries.
static func _hcrane(S: Array) -> void:
	var pt := M.part(S, 1)
	var c := _crs()
	var cp: Vector2 = c.p
	for x: float in [HX0 + 0.15, HX1 - 0.15]:
		bx(pt, x - 0.12, x + 0.12, HY0 + 0.1, -0.5, CRZ - 0.5, CRZ, YEL)
	for y: float in [-8.9, -4.8, -0.7]:
		bx(pt, HX1 - 0.27, HX1 - 0.03, y - 0.12, y + 0.12, 0.0, CRZ - 0.5, STEEL_D)
		bx(pt, HX0 + 0.02, HX0 + 0.28, y - 0.1, y + 0.1, CRZ - 1.2, CRZ - 0.5, STEEL_D)
	bx(pt, HX0 + 0.1, HX1 - 0.1, cp.y - 0.3, cp.y + 0.3, CRZ, CRZ + 0.7, YEL)                # bridge girder
	haz(pt, Vector3(HX0 + 0.1, cp.y + 0.31, CRZ + 0.35), Vector3(HX1 - 0.1, cp.y + 0.31, CRZ + 0.35), 20, Vector3(0, 1, 0))
	bx(pt, cp.x - 0.35, cp.x + 0.35, cp.y - 0.35, cp.y + 0.35, CRZ + 0.7, CRZ + 1.2, STEEL)    # crab and hoist
	var sz := float(c.sz)
	for s: float in [-0.08, 0.08]:
		ln(pt, Vector3(cp.x + s, cp.y, CRZ), Vector3(cp.x + s, cp.y, sz + 0.25), HAZ_K)
	bx(pt, cp.x - 0.12, cp.x + 0.12, cp.y - 1.6, cp.y + 1.6, sz, sz + 0.25, YEL)               # spreader beam
	for e: Vector2 in [Vector2(-0.35, -1.3), Vector2(0.35, -1.3), Vector2(-0.35, 1.0), Vector2(0.35, 1.0)]:
		ln(pt, Vector3(cp.x, cp.y + e.y, sz), Vector3(cp.x + e.x, cp.y + e.y, sz - 1.6), HAZ_K)
	var on := bool(c.load)
	glow(pt, Vector3(cp.x, cp.y, CRZ - 0.1), 0.25, Color(1.0, 0.6, 0.2, 0.5 + 0.4 * float(int(PH * 64.0) % 2)) if on else Color(0.4, 0.9, 0.5, 0.4))
	if on:
		_hstow(S, cp, float(c.jz))


## AGV F (the line's AGV): after it sets the finished jet down on the near spot (.69-.71, the main floor's _fin) it
## crabs out from under it into the lane, runs up the lane, drives under jet C on the lift deck, jacks it and rides
## down (.88-.94); in the store view it racks C and leaves by the store door.
static func _fpos() -> Dictionary:
	var p: Vector2 = trk([[0.75, NPS], [0.78, Vector2(LANEX, R1)], [0.83, Vector2(LANEX, R2)], [0.845, Vector2(LANEX, R2)], [0.86, LIFTC]], true)
	var z := _lz() if PH >= 0.86 else 0.0
	return {"p": p, "z": z, "up": ss(0.86, 0.865, PH)}


## The jets on the lift deck (X, Y, C) and AGV F with C, wherever the deck is.
static func _deckjets(S: Array) -> void:
	var z := _lz()
	# fl-wyvern-10: below 6 m down the deck is out of sight in the well (as the deck itself), so its load is too
	if ((PH >= 0.225 and PH < 0.34) or (PH >= 0.555 and PH < 0.66) or (PH >= 0.84 and PH < 0.86)) and z > -6.0:
		_hstow(S, LIFTC, z + 0.12)
	if PH >= 0.75 and PH < 0.94 and (PH < 0.86 or z > -6.0):
		var f := _fpos()
		var fp: Vector2 = f.p
		_agv(S, fp.x, fp.y, HOME, float(f.z))
		if PH >= 0.86:
			_hstow(S, LIFTC, float(f.z) + 0.12 + 0.55 * float(f.up))


static func _hlabels() -> void:
	_mk(14, 10.6, -7.0, 4.6, "STORAGE HANGAR - ONE ROOM 39 X 38 M BEHIND THE DOOR - 8 WYVERNS IN MARKED BAYS - WINGS FOLDED")
	_mk(15, 17.4, 4.4, 1.0, "AIRFRAME CARTS - CRAB UNDER THE READY PAIR AT THE DOOR - LIFT THEM - CARRY THEM TO THE DECK")
	_mk(16, 15.4, YC, 2.6, "TRANSFER LIFT - SCISSOR TABLE RAISES THE CARTS AND JETS TO DECK HEIGHT")
	_mk(28, 14.0, -7.0, 4.2, "NEAR AND DEEP SPOTS - THE READY PAIR WAITS NOSE TO THE DOOR FOR THE CARTS")
	_mk(29, LANEX, -6.0, 0.2, "CART LANE - KEPT CLEAR FROM THE DOOR TO THE BACK WALL - CARTS AND AGVS RUN HERE")
	_mk(30, 8.9, -9.3, 1.1, "BAY - CRADLE MARKS - GROUND POWER PEDESTAL WITH COOLING BEHIND EVERY TAIL")
	_mk(31, 9.6, -4.8, CRZ + 0.6, "OVERHEAD BRIDGE CRANE - 25 T - SPREADER BEAM - LIFTS ANY JET OVER THE OTHERS")
	_mk(32, TSPOT.x, TSPOT.y - 1.0, 0.2, "CRANE TRANSFER SPOT - A JET WAITS HERE WHILE THE CRANE SWAPS BAYS")
	_mk(33, LIFTC.x, LIFTC.y, 9.9, "HANGAR LIFT - TWO-WAY - ONE FOLDED JET - 13 M TO THE STORE LEVEL - FOUR RACK-DRIVEN COLUMNS")
	_mk(34, LX0, LY1 - 0.4, 1.0, "LIFT GATE AND LOCKING BOLTS - INTERLOCK LAMPS GREEN WHEN THE DECK IS LOCKED AT A LANDING")
	_mk(36, 9.0, -0.2, 0.75, "HALL NORTH WALL CUT LOW HERE TO SHOW THE HANGAR - DOOR AND MAINS STOP AT THE CUT")
	_mk(35, 13.6, HY0, 7.8, "FIRE - HIGH-EXPANSION FOAM GENERATORS - DELUGE MAIN - FOAM MONITORS")
