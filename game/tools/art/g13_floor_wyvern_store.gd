extends "res://tools/art/g13_floor_wyvern_hangar.gd"
## G13 slice 5 air wing: UA-01 WYVERN FLOOR - LOWER STORE HANGAR (16 JETS), 13 m below the storage hangar (fl-wyvern-14: was 10 m) (fl-wyvern-9,
## owner 2026-12-09: the hangar and the store level did not both fit one picture legibly, so this is the second view).
## The same LIVE strike floor; the storage hangar above is cut away to a ghost outline (its floor edge, walls and bay
## marks as lines) and the store level is laid open below it, joined by the hangar lift's four guide columns.
##   store    aisle x 1.0..17.8, y -9.4..-5.0 (it runs under the hangar and on west under the rock); rack row x 1.0..14.0,
##            y -13.6..-9.45 beyond the hangar's back wall (the row sits where the hall's north wall does not hide it:
##            the frame needs x - y <= 27.6 at the far corner, 14.0 + 13.9). AGV niche x 14.2..15.9 off the aisle.
##   racks    8 two-high pit stackers (6.5 m pitch, 16 cells): a steel frame with two decks on four posts; the frame
##            sinks 5.2 m into a pit so the UPPER deck comes to the aisle floor, so every cell is reached on its own.
##            Jets roll in nose first on AGVs that crab under them and jack them (as in automatic car parks).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=wyvern_store --frames=0-47 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 48 frames; lift and crane as in the hangar script)
##   AGV F    comes down on the lift under C .88-.94 | to stack 7 .94-.99 | into its upper deck .99-1.03 | sets C down
##            .03-.035 | backs out .035-.07 | out by the store door .07-.17
##   stack 7  (upper cell Q) sinks .30-.38, stays down for Y out and C in, rises .07-.15
##   AGV S    (lives in the niche) X out of stack 8 lower cell P .08-.155, onto the lift deck .225 | Y out of Q .36-.445,
##            onto the deck .53 | back in the niche .57
##   AGV G    brings Z from the stores floor through the store door .62-.74, into P .74-.78, out by the door .78-.94
##   door     open .05-.09 shut .17-.21 | open .58-.62 shut .94-.98
##   cells    15 jets at the seam (Q holds C from .035 to .44); all 16 cells drawn

const HG = preload("res://tools/art/g13_floor_wyvern_hangar.gd")
const RX := [1.81, 3.43, 5.05, 6.67, 8.29, 9.91, 11.53, 13.15]
const RYC := -11.5          # rack cell centre line (y)
const AYC := -7.0           # aisle centre line (y)
const SX0 := 1.0            # store west wall face
const RYN := -13.6          # store north wall face
const PITZ := 5.4           # pit depth below the store floor (m)
const UPZ := 5.2            # upper deck height (m)
const NICHE := Vector2(15.05, -10.3)
const DOORY := [-8.4, -5.6]
const STK_Q := 6
const STK_P := 7
const CGZ := HZ0 + 4.4      # fl-wyvern-10: back lift columns solid to here, ghost outline above (in front of stacker 8)


static func spec() -> Dictionary:
	var sp: Dictionary = HG.spec()
	sp.hall = _hall_s
	sp.name = "UA-01 WYVERN FLOOR - LOWER STORE HANGAR 16 JETS - 13 M BELOW THE STORAGE HANGAR - JOINED BY ITS LIFT"
	sp.file = "floor_wyvern_store"
	sp.key = 21
	sp["sub"] = "THE LIVE STRIKE FLOOR - THE HANGAR ABOVE CUT AWAY TO A GHOST OUTLINE - THE STORE LEVEL LAID OPEN BELOW IT"
	sp.closeups = [
		{"at": [11.53, -10.5, -9.0], "size": [430, 260], "frame": 1, "title": "PIT STACKER 7 SUNK 5.2 M - ITS UPPER DECK AT THE AISLE - AGV F ROLLS JET C IN"},
		{"at": [13.15, -9.5, -11.0], "size": [430, 260], "frame": 7, "title": "AGV S CRABS UNDER JET X IN A LOWER CELL AND JACKS IT OFF ITS WHEELS"},
		{"at": [16.0, -7.0, -11.0], "size": [430, 260], "frame": 25, "title": "LIFT LOWER LANDING - S DRIVES JET Y ONTO THE DECK - FOUR GUIDE COLUMNS GO UP TO THE HANGAR"},
		{"at": [3.0, -7.5, -10.0], "size": [430, 260], "frame": 31, "title": "STORE DOOR - AGV G BRINGS JET Z IN FROM THE STORES FLOOR"},
	]
	sp.strip_at = [9.5, -9.0, -9.0]
	sp.strip_size = [560, 330]
	sp.strip = [
		{"frame": 0, "text": "SEAM - AGV F BRINGS JET C OFF THE LIFT TO STACK 7 - ITS FRAME IS SUNK SO THE UPPER DECK MEETS THE AISLE"},
		{"frame": 3, "text": "F SETS C ON THE UPPER DECK AND BACKS OUT - IT GOES HOME TO THE LINE BY THE STORE DOOR"},
		{"frame": 7, "text": "STACK 7 RISES - AGV S LEAVES ITS NICHE AND JACKS JET X IN THE LOWER CELL OF STACK 8"},
		{"frame": 10, "text": "S CARRIES X ONTO THE LIFT DECK - THE LIFT TAKES X UP TO THE HANGAR"},
		{"frame": 23, "text": "STACK 7 SANK AGAIN - S CARRIES JET Y FROM ITS UPPER DECK TO THE LIFT"},
		{"frame": 33, "text": "Y HAS GONE UP - AGV G BRINGS JET Z IN FROM THE STORES FLOOR THROUGH THE STORE DOOR"},
		{"frame": 37, "text": "G PUTS Z IN THE EMPTY LOWER CELL OF STACK 8 - THEN LEAVES BY THE DOOR"},
		{"frame": 44, "text": "C COMES DOWN THE LIFT ON F - 15 JETS IN THE 16 CELLS AT THE SEAM"},
	]
	return sp


## Piecewise-linear track on an unwrapped time u (keys need not be loop-aware).
static func _pw(keys: Array, u: float) -> Variant:
	if u <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if u <= float(keys[i][0]):
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var t := (u - float(a[0])) / maxf(0.0001, float(b[0]) - float(a[0]))
			return lerp(a[1], b[1], t)
	return keys[keys.size() - 1][1]


## Stack sink (m, 0 or -UPZ) for stack i.
static func _sink(i: int) -> float:
	if i != STK_Q:
		return 0.0
	return float(trk([[0.0, -UPZ], [0.07, -UPZ], [0.15, 0.0], [0.30, 0.0], [0.38, -UPZ], [1.0, -UPZ]]))


## The store level laid open: aisle slab, the pit trench under the rack row, far walls (west with the store door,
## north) up to the rock surface, the AGV niche, low cut rock on the open sides, sprinkler mains, aisle lamps.
static func _sroom(S: Array) -> void:
	var pt := M.part(S, 0)
	var z0 := HZ0
	var ed := {"edge": false}
	bx(pt, SX0, HX1, -9.4, -5.0, z0 - 0.8, z0, FLOORC.darkened(0.1), Vector3.ZERO, ed)                 # aisle slab
	bx(pt, SX0, 14.0, RYN, -9.4, z0 - PITZ - 0.8, z0 - PITZ, FLOORC.darkened(0.3), Vector3.ZERO, ed)    # pit floor
	bx(pt, 14.2, 15.9, -11.2, -9.4, z0 - 0.8, z0, FLOORC.darkened(0.1), Vector3.ZERO, ed)              # niche floor
	bx(pt, 14.0, HX1, RYN - 0.3, -9.4, z0 - 0.8, z0 + 1.0, ROCKC)                                       # cut rock NE
	bx(pt, 14.2, 15.9, -11.2, -9.4, z0 - 0.8, z0 + 1.01, FLOORC.darkened(0.1))                         # (niche cut in it)
	bx(pt, SX0, HX1, -5.0, -4.8, z0 - 1.4, z0 + 0.1, ROCKC)                                            # cut rim, south
	if not NCUT.is_empty():   # fl-wyvern-10: hall wall cut low - the rock between the levels cut down to a trench bed
		bx(pt, 7.6, HX1 + 0.2, -4.8, -0.4, z0 - 1.6, z0 - 1.4, ROCKC.darkened(0.35))
	bx(pt, HX1, HX1 + 0.2, -9.4, -4.8, z0 - 1.4, z0 + 0.1, ROCKC)                                      # cut rim, east
	var wc := WALLC.darkened(0.12)
	bx(pt, SX0 - 0.4, SX0, RYN - 0.3, float(DOORY[0]), z0 - PITZ, WHM, wc)                             # west wall
	bx(pt, SX0 - 0.4, SX0, float(DOORY[1]), -5.0, z0, WHM, wc)
	bx(pt, SX0 - 0.4, SX0, float(DOORY[0]), float(DOORY[1]), z0 + 5.5, WHM, wc)                        # door lintel
	bx(pt, SX0 - 0.4, 14.0, RYN - 0.3, RYN, z0 - PITZ, WHM, WALLC.darkened(0.05))                     # north wall
	for k in 14:
		var x := SX0 + k * 1.0
		ln(pt, Vector3(x, RYN + 0.01, z0 - PITZ), Vector3(x, RYN + 0.01, WHM), STEEL_D, Vector3(0, 1, 0))
	for k in 9:
		var y := RYN + k * 1.0
		ln(pt, Vector3(SX0 + 0.01, y, z0), Vector3(SX0 + 0.01, y, WHM), STEEL_D, Vector3(1, 0, 0))
	ln(pt, Vector3(SX0, RYN + 0.01, z0 + 1.0), Vector3(14.0, RYN + 0.01, z0 + 1.0), YEL, Vector3(0, 1, 0))
	var dr := float(trk([[0.0, 0.0], [0.05, 0.0], [0.09, 1.0], [0.17, 1.0], [0.21, 0.0], [0.58, 0.0], [0.62, 1.0], [0.94, 1.0], [0.98, 0.0]]))
	bx(pt, SX0 - 0.35, SX0 - 0.25, float(DOORY[0]), float(DOORY[1]), z0 + 5.4 * dr, z0 + 5.5, Color8(82, 90, 84))   # roll door
	haz(pt, Vector3(SX0 - 0.24, float(DOORY[0]), z0 + 5.4 * dr + 0.15), Vector3(SX0 - 0.24, float(DOORY[1]), z0 + 5.4 * dr + 0.15), 10, Vector3(1, 0, 0))
	glow(pt, Vector3(SX0 + 0.05, float(DOORY[1]) + 0.2, z0 + 6.0), 0.2, Color(1.0, 0.3, 0.2, 0.9) if dr > 0.05 else Color(0.4, 1.0, 0.5, 0.8))
	var gm := M.part(S, -1)   # AGV guide line down the aisle and into every cell mouth
	ln(gm, Vector3(SX0 + 0.2, AYC, z0 + 0.01), Vector3(LX0, AYC, z0 + 0.01), Color(0.86, 0.68, 0.24, 0.8), Vector3(0, 0, 1))
	for x: float in RX + [NICHE.x]:
		ln(gm, Vector3(x, AYC, z0 + 0.01), Vector3(x, -9.4, z0 + 0.01), Color(0.86, 0.68, 0.24, 0.8), Vector3(0, 0, 1))
	var pc := M.part(S, 1)
	for y: float in [-9.55, -13.45]:   # in-rack sprinkler mains laid on the stackers' top frames, a head over every cell
		rod(pc, Vector3(SX0 + 0.1, y, z0 + 10.6), Vector3(13.95, y, z0 + 10.6), 0.12, FOAMC)
		for x: float in RX:
			cz(pc, x + 0.4, y, z0 + 10.3, z0 + 10.6, 0.06, FOAMC, 5)
	for x: float in [3.0, 7.0, 11.0]:   # aisle lamps on the north side
		glow(pc, Vector3(x, -9.3, z0 + 7.5), 0.6, Color(1.0, 0.9, 0.6, 0.35))
	cz(pc, SX0 + 0.3, -5.3, z0, z0 + 1.3, 0.1, FOAMC, 6)   # foam monitor by the door
	rod(pc, Vector3(SX0 + 0.3, -5.3, z0 + 1.3), Vector3(SX0 + 0.6, -5.6, z0 + 1.6), 0.06, FOAMC)


## 8 two-high pit stackers: four posts from the pit floor, a top frame with the hoist motor and chains, a lower and
## an upper deck (orange side beams, cradle pads); a power plug with a lamp and a light at every cell; the jets.
static func _racks(S: Array) -> void:
	var pc := M.part(S, 1)
	var z0 := HZ0
	for i in 8:
		var x: float = RX[i]
		var dz := _sink(i)
		for sx: float in [-0.79, 0.79]:
			for y: float in [-9.55, -13.45]:
				bx(pc, x + sx - 0.06, x + sx + 0.06, y - 0.06, y + 0.06, z0 - PITZ, z0 + 10.4, YEL)
		bx(pc, x - 0.85, x + 0.85, -9.62, -9.48, z0 + 10.2, z0 + 10.45, YEL)          # top frame, front
		bx(pc, x - 0.85, x + 0.85, -13.52, -13.38, z0 + 10.2, z0 + 10.45, YEL)        # top frame, back
		bx(pc, x - 0.3, x + 0.3, -9.75, -9.48, z0 + 10.45, z0 + 10.9, STEEL)          # hoist motor
		for l in 2:
			var zd := z0 + dz + UPZ * l
			if l == 0 and dz > -0.01:
				bx(pc, x - 0.76, x + 0.76, -13.5, -9.5, zd - 0.12, zd, Color8(96, 100, 96))   # lower deck = cell floor
			else:
				bx(pc, x - 0.76, x + 0.76, -13.5, -9.5, zd - 0.3, zd, Color8(80, 86, 84))
			for sx: float in [-0.76, 0.76]:
				bx(pc, x + sx - 0.05, x + sx + 0.05, -13.5, -9.5, zd - 0.3, zd + 0.06, Color8(214, 120, 50))
			if l == 1:
				for c: Vector2 in [Vector2(x - 0.7, -9.55), Vector2(x + 0.7, -9.55), Vector2(x - 0.7, -13.45), Vector2(x + 0.7, -13.45)]:
					ln(pc, Vector3(c.x, c.y, z0 + 10.2), Vector3(c.x, c.y, zd), HAZ_K)       # hoist chains
			if zd > z0 - 0.5:
				bx(pc, x - 0.86, x - 0.74, -9.7, -9.58, zd + 0.6, zd + 1.0, Color8(70, 92, 110))   # cell power plug
				glow(pc, Vector3(x - 0.8, -9.66, zd + 1.1), 0.12, Color(0.47, 0.75, 0.95, 0.9))
				glow(pc, Vector3(x, -11.5, zd + 4.6), 0.5, Color(1.0, 0.9, 0.6, 0.22))
		var full_lo := i != STK_P or PH < 0.15 or PH >= 0.78
		var full_up := i != STK_Q or (PH >= 0.035 and PH < 0.44)
		if full_lo:
			_hstow(S, Vector2(x, RYC), z0 + dz)
		if full_up:
			_hstow(S, Vector2(x, RYC), z0 + dz + UPZ)


## One AGV with its load: p, carried (bool), jack height 0..1.
static func _sagv(S: Array, p: Vector2, load: bool, up: float) -> void:
	if p.x < 0.75:
		return
	_agv(S, p.x, p.y, HOME, HZ0)
	if load:
		_hstow(S, p, HZ0 + 0.55 * up)


static func _agvs(S: Array) -> void:
	var u := PH + 1.0 if PH < 0.5 else PH
	if u >= 0.94 and u < 1.17:   # F with C
		var fp: Vector2 = _pw([[0.94, LIFTC], [0.99, Vector2(RX[STK_Q], AYC)], [1.03, Vector2(RX[STK_Q], RYC)], [1.035, Vector2(RX[STK_Q], RYC)],
			[1.07, Vector2(RX[STK_Q], AYC)], [1.17, Vector2(0.2, AYC)]], u)
		_sagv(S, fp, u < 1.035, 1.0 - ss(1.03, 1.035, u))
	var sk := [[0.0, NICHE], [0.08, NICHE], [0.10, Vector2(NICHE.x, AYC)], [0.11, Vector2(RX[STK_P], AYC)], [0.15, Vector2(RX[STK_P], RYC)],
		[0.155, Vector2(RX[STK_P], RYC)], [0.19, Vector2(RX[STK_P], AYC)], [0.22, LIFTC], [0.23, LIFTC], [0.245, Vector2(NICHE.x, AYC)],
		[0.265, NICHE], [0.36, NICHE], [0.38, Vector2(NICHE.x, AYC)], [0.40, Vector2(RX[STK_Q], AYC)], [0.44, Vector2(RX[STK_Q], RYC)],
		[0.445, Vector2(RX[STK_Q], RYC)], [0.48, Vector2(RX[STK_Q], AYC)], [0.525, LIFTC], [0.535, LIFTC], [0.55, Vector2(NICHE.x, AYC)],
		[0.57, NICHE], [1.0, NICHE]]
	var sp: Vector2 = _pw(sk, PH)
	var sx := PH >= 0.15 and PH < 0.225
	var sy := PH >= 0.44 and PH < 0.53
	_sagv(S, sp, sx or sy, ss(0.15, 0.155, PH) * (1.0 - ss(0.22, 0.225, PH)) if sx else ss(0.44, 0.445, PH) * (1.0 - ss(0.525, 0.53, PH)))
	if PH >= 0.62 and PH < 0.94:   # G with Z from the stores floor
		var gp: Vector2 = _pw([[0.62, Vector2(0.2, AYC)], [0.74, Vector2(RX[STK_P], AYC)], [0.78, Vector2(RX[STK_P], RYC)],
			[0.785, Vector2(RX[STK_P], RYC)], [0.82, Vector2(RX[STK_P], AYC)], [0.94, Vector2(0.2, AYC)]], PH)
		_sagv(S, gp, PH < 0.78, 1.0 - ss(0.775, 0.78, PH))


## The storage hangar above as a ghost outline: its floor edge at the hall floor level, the corners and tops of its
## far walls, the bay marks and the lift well; the hall's north wall stays solid (it is the hall's own).
static func _ghost(S: Array) -> void:
	var pt := M.part(S, 1)
	var g := Color(0.78, 0.84, 0.9, 0.55)
	var fl := [Vector3(HX0, -0.4, 0.0), Vector3(HX0, HY0, 0.0), Vector3(HX1, HY0, 0.0), Vector3(HX1, -0.4, 0.0)]
	for k in 3:
		ln(pt, fl[k], fl[k + 1], g)
	for c: Vector2 in [Vector2(HX0, -0.4), Vector2(HX0, HY0), Vector2(HX1, HY0)]:
		ln(pt, Vector3(c.x, c.y, 0.0), Vector3(c.x, c.y, CRZ + 1.0), g)
	ln(pt, Vector3(HX0, -0.4, CRZ + 1.0), Vector3(HX0, HY0, CRZ + 1.0), g)
	ln(pt, Vector3(HX0, HY0, CRZ + 1.0), Vector3(HX1, HY0, CRZ + 1.0), g)
	var w := [Vector3(LX0 - 0.15, LY1, 0.0), Vector3(LX0 - 0.15, LY0 - 0.15, 0.0), Vector3(LX1 + 0.15, LY0 - 0.15, 0.0), Vector3(LX1 + 0.15, LY1, 0.0), Vector3(LX0 - 0.15, LY1, 0.0)]
	for k in 4:
		ln(pt, w[k], w[k + 1], g)
	if NCUT.is_empty():
		bx(pt, HX0 - 0.4, 12.0, -0.4, 0.0, 0.0, WHM, HWALLC)   # the hall's north wall either side of the door, solid
		bx(pt, 16.0, HX1 + 0.2, -0.4, 0.0, 0.0, WHM, HWALLC)
		bx(pt, 12.0, 16.0, -0.4, 0.0, 6.0, WHM, HWALLC)


## Lift deck loads in the store view: X, Y, C on the deck; F under C on the way down.
static func _sdeck(S: Array) -> void:
	var z := _lz()
	if (PH >= 0.225 and PH < 0.34) or (PH >= 0.53 and PH < 0.66) or (PH >= 0.84 and PH < 0.86):
		_hstow(S, LIFTC, z + 0.12)
	if PH >= 0.86 and PH < 0.94:
		_agv(S, LIFTC.x, LIFTC.y, HOME, z)
		_hstow(S, LIFTC, z + 0.12 + 0.55 * ss(0.86, 0.865, PH))


static func _slabels() -> void:
	_mk(14, 9.0, -4.0, 0.2, "STORAGE HANGAR ABOVE - CUT AWAY TO A GHOST OUTLINE HERE - 8 BAYS - ITS OWN VIEW SHOWS IT")
	_mk(15, 17.4, 4.4, 1.0, "AIRFRAME CARTS - CRAB UNDER THE READY PAIR AT THE DOOR - LIFT THEM - CARRY THEM TO THE DECK")
	_mk(16, 15.4, YC, 2.6, "TRANSFER LIFT - SCISSOR TABLE RAISES THE CARTS AND JETS TO DECK HEIGHT")
	_mk(33, LX1, LY1, -3.0, "HANGAR LIFT - TWO-WAY - ONE FOLDED JET - FOUR RACK-DRIVEN COLUMNS JOIN THE TWO LEVELS")
	_mk(36, 3.43, RYN, HZ0 + 10.0, "LOWER STORE HANGAR 13 M DOWN - 16 CELLS - 8 TWO-HIGH PIT STACKERS - LIGHTING AT EVERY CELL")
	_mk(37, RX[STK_Q], -9.5, HZ0 + 1.0, "PIT STACKER - THE FRAME SINKS 5.2 M SO ITS UPPER DECK MEETS THE AISLE - EVERY CELL REACHED ALONE")
	_mk(38, LIFTC.x, LY1, HZ0 + 0.3, "LIFT LOWER LANDING - AGVS DRIVE ONTO THE DECK FROM THE AISLE")
	_mk(39, RX[1], -9.6, HZ0 + 1.2, "CELL POWER PLUG AND LAMP AT EVERY CELL - SPRINKLER MAINS OVER THE RACKS - FOAM MONITOR")
	_mk(40, NICHE.x, NICHE.y, HZ0 + 0.7, "STORE AGV S - LIVES IN ITS NICHE - CRABS UNDER A JET - JACKS IT - CARRIES IT CELL TO LIFT")
	_mk(42, 9.0, -0.2, 0.75, "HALL NORTH WALL CUT LOW HERE TO SHOW THE LEVELS BEHIND IT - DOOR AND MAINS STOP AT THE CUT")
	_mk(41, SX0, -7.0, HZ0 + 5.6, "STORE DOOR - AGVS COME AND GO FROM THE STORES FLOOR - F GOES HOME TO THE LINE THIS WAY")


static func _hall_s(S: Array) -> void:
	_hall_build(S)
	_sroom(S)
	_racks(S)
	_slift(S)
	_sdeck(S)
	_agvs(S)
	_ghost(S)
	var A: Array = []   # carts and the finished jet: cut at the door plane (the hangar beyond is a ghost here)
	_carts(A)
	_fin(A)
	S.append_array(clip_scene(A, 1))
	_slabels()
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))


## The hangar lift in the store view: four guide columns with drive racks, solid from the store floor up to the
## hangar floor (the shaft), ghost lines above it (inside the ghost hangar); the deck with its cradle pads and drive
## units; interlock lamps and a gate bar at the lower landing (aisle side).
static func _slift(S: Array) -> void:
	var pc := M.part(S, 1)
	var z := _lz()
	var g := Color(0.78, 0.84, 0.9, 0.55)
	for c: Vector2 in [Vector2(LX0 + 0.1, LY0 - 0.12), Vector2(LX1 - 0.1, LY0 - 0.12), Vector2(LX0 + 0.1, LY1 + 0.12), Vector2(LX1 - 0.1, LY1 + 0.12)]:
		# fl-wyvern-10: the two back columns stand in front of stacker 8 on screen above the aisle; they are drawn solid
		# only up to CGZ and as a ghost outline above it, so the stacker reads whole behind them (nothing drawn through).
		var top := CGZ if c.y < LIFTC.y else 0.0
		bx(pc, c.x - 0.1, c.x + 0.1, c.y - 0.1, c.y + 0.1, HZ0, top, YEL)
		for k in 7:
			if HZ0 + 0.9 + k * 1.3 < top:
				ln(pc, Vector3(c.x + 0.101, c.y - 0.06, HZ0 + 0.6 + k * 1.3), Vector3(c.x + 0.101, c.y + 0.06, HZ0 + 0.9 + k * 1.3), HAZ_K, Vector3(1, 0, 0))
		if top < 0.0:
			for e: Vector2 in [Vector2(-0.1, 0.1), Vector2(0.1, 0.1), Vector2(0.1, -0.1)]:
				ln(pc, Vector3(c.x + e.x, c.y + e.y, top), Vector3(c.x + e.x, c.y + e.y, 0.0), Color(0.95, 0.82, 0.3, 0.6))
		ln(pc, Vector3(c.x, c.y, 0.0), Vector3(c.x, c.y, 9.5), g)
		if z < -0.9:
			bx(pc, c.x - 0.18, c.x + 0.18, c.y - 0.18, c.y + 0.18, z - 0.9, z + 0.05, STEEL)
	var hf := [Vector3(LX0, LY0 - 0.22, 9.7), Vector3(LX1, LY0 - 0.22, 9.7), Vector3(LX1, LY1 + 0.22, 9.7), Vector3(LX0, LY1 + 0.22, 9.7), Vector3(LX0, LY0 - 0.22, 9.7)]
	for k in 4:
		ln(pc, hf[k], hf[k + 1], g)
	bx(pc, LX0 + 0.2, LX1 - 0.2, LY0 + 0.2, LY1 - 0.2, z - 0.8, z, Color8(80, 86, 84))
	haz(pc, Vector3(LX0 + 0.2, LY1 - 0.19, z - 0.4), Vector3(LX1 - 0.2, LY1 - 0.19, z - 0.4), 8, Vector3(0, 1, 0))
	for dy: float in [-1.1, 1.1]:
		bx(pc, LIFTC.x - 0.25, LIFTC.x + 0.25, LIFTC.y + dy - 0.15, LIFTC.y + dy + 0.15, z, z + 0.12, PADC)
	var down := absf(z - HZ0) < 0.05
	bx(pc, LX0 - 0.1, LX0 - 0.02, LY0 + 0.3, LY1 - 0.3, HZ0 + 0.9, HZ0 + 1.0, YEL if not down else Color8(120, 110, 60))
	for y: float in [LY0 + 0.3, LY1 - 0.3]:
		bx(pc, LX0 - 0.1, LX0 - 0.02, y - 0.05, y + 0.05, HZ0, HZ0 + 1.0, YEL)
		glow(pc, Vector3(LX0 - 0.06, y, HZ0 + 1.3), 0.18, Color(0.4, 1.0, 0.5, 0.9) if down else Color(1.0, 0.25, 0.15, 0.9 * float(int(PH * 64.0) % 2)))
