extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5 air wing: UA-01 WYVERN FLOOR WITH ITS WEAPONS LIFT ROOM (owner: "i didnt see where that second room
## next to the hangar storage door leads to - need it in depth full art"). The live Wyvern floor (its spec, hall and
## tubes, merged from g13_floor_wyvern.gd) with the room behind its north-wall door [5, 7] drawn as an attached room
## laid open (roof off): rect x -3..7, y -13..-1.5 (40 x 46 m, 7.35 m high; owner option A 2026-12-09: moved west so
## it clears the storage hangar, x 8, by 1 tile of rock; its east end is the door [5, 7], which did not move), 1.5 tiles
## of rock rim to the hall with the door passage. The hall's north wall (7.35 m) hides the strip of room floor nearest
## it except what shows through the open door.
##   lift shaft     pit x -2.5..0.1, y -8..-5.4 (10.4 m square) at the west wall, down to the magazine floor and up
##                  through a roof hatch to the floors above (the lift serves every floor); clear of the lower store
##                  (racks x 1..14, y -13.6..-9.45; aisle x 1..17.8, y -9.4..-5.0) and of the west launch tube
##   out lane       transfer rollers along y -6.0 from the head (x 2.4) east to the turntable shuttle (5.6, -6.0):
##                  packs ride broadside; head, scanner arch, two buffer slots; the shuttle turns the pack across, runs
##                  it south to the handover cradle (5.6, -0.6) where the Wyvern floor's runner cart picks it up
##
## LOOP (PH 0..1, 32 frames, locked to the Wyvern floor: its door opens .14-.20 and shuts .30-.36, its runner lifts the
## pack off the handover cradle .25-.27). Interlock: the floor hatch over the shaft (inner shutter) and the door are
## never open together.
##   floor hatch    opens .36-.40, shuts .66-.72; opens .80-.84, shuts .94-.99
##   platform       up from -14 with two packs .38-.48, locks .48-.50; unlocks .58; pack B rides on up through the roof
##                  hatch .60-.68; back down from above with a spent rack .78-.84, through and down to -14 .84-.96
##   roof hatch     opens .56-.60, shuts .68-.72; opens .74-.78, shuts .86-.90
##   crane          pack A platform -> lane head .50-.57
##   out lane       indexes one slot .38-.48 (the end pack onto the turntable)
##   turntable      turns 90 deg .50-.56, shuttles to the cradle .56-.64, sets down .64-.66, back .66-.74, turns back .74-.78
const WYF = preload("res://tools/art/g13_floor_wyvern.gd")
const RX0 := -3.0
const RX1 := 7.0
const RY0 := -13.0
const RY1 := -1.5
const PIT := [-2.5, 0.1, -8.0, -5.4]
const PC := Vector2(-1.2, -6.7)       # platform centre
const PA := Vector2(-1.6, -6.7)       # platform pack slot A (crane side) and B
const PB := Vector2(-0.8, -6.7)
const LY := -6.0                      # out lane line (along x)
const HX := 2.4                       # lane head
const TT := Vector2(5.6, -6.0)        # turntable home (lane end)
const HO := Vector2(5.6, -0.6)        # handover cradle, in the door passage where the opening shows it
const RS := Vector2(4.3, -2.2)        # spent-rack return stand (the runner drops the empty rack from the hall here)
const TP := Vector2(1.0, -8.6)        # tug stop under the crane (the crane lifts the empty rack off here)
const TW := 1.0                       # tug lane x (between the shaft and the lane head)
const PACK_N := 4
const PACK_L := 3.6
const PACK_R := 0.11
const ROOMF := Color8(92, 96, 92)
const LMP_OK := Color8(110, 220, 120)
const LMP_ST := Color8(230, 60, 40)
const LMP_OFF := Color8(50, 56, 54)


static func spec() -> Dictionary:
	var s: Dictionary = WYF.spec()
	var tubes: Array = []
	for t in s.tubes:
		if Array(t.rect) == [5.0, 7.0, -2.5, 0.0]:
			continue
		tubes.append(t)
	tubes.append({"kind": "shaft", "axis": "n", "rect": [RX0, RX1, RY0, RY1], "gate": [5, 7], "deep": false,
		"build": _room_build, "cross": _room_cross})
	s.tubes = tubes
	s.name = "UA-01 WYVERN FLOOR - WEAPONS LIFT ROOM BEHIND THE NORTH DOOR"
	s.file = "floor_wyvern_lift"
	s["sub"] = "THE LIVE WYVERN FLOOR WITH THE WEAPONS LIFT ROOM BEHIND ITS NORTH DOOR LAID OPEN - ROOM 40 X 46 M - SAME 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	s.key = 14
	s.hall = _lhall
	s.closeups = [
		{"at": [-1.6, -6.0, -0.5], "size": [430, 260], "frame": 14, "title": "LIFT SHAFT - PLATFORM COMES UP ON THE LINEAR-MOTOR STATORS - FLOOR HATCH OPEN - LANDING LIGHTS"},
		{"at": [0.4, -6.6, 1.5], "size": [430, 260], "frame": 17, "title": "PLATFORM LOCKED - CRANE LIFTS PACK A - PACK B STAYS ON FOR THE FLOOR ABOVE"},
		{"at": [4.0, -6.2, 1.0], "size": [430, 260], "frame": 18, "title": "LANE HEAD - SCANNER ARCH - BUFFER ON EARTHING REELS - TURNTABLE TURNS THE END PACK"},
		{"at": [2.6, -9.4, 1.5], "size": [430, 260], "frame": 12, "title": "ARMOURER BEHIND THE BLAST SCREEN - LIFT DRIVES AND REGEN BRAKE - JETTISON CHUTE"},
	]
	s.strip = [
		{"frame": 8, "text": "DOOR OPEN - RUNNER DROPS AN EMPTY RACK FROM THE HALL - LIFTS THE CHECKED PACK OFF THE CRADLE", "at": [5.4, -1.0, 1.0]},
		{"frame": 12, "text": "DOOR SHUT - INTERLOCK LAMPS GREEN - FLOOR HATCH OPENS", "at": [-0.6, -6.8, 1.0]},
		{"frame": 14, "text": "PLATFORM COMES UP THE SHAFT WITH TWO RED-BAND PACKS - LANE INDEXES ONE SLOT", "at": [-0.4, -6.4, -1.0]},
		{"frame": 17, "text": "PLATFORM LOCKED - CRANE LIFTS PACK A", "at": [-0.6, -7.0, 1.5]},
		{"frame": 18, "text": "PACK A SET ON THE LANE HEAD - TURNTABLE TURNS THE END PACK ACROSS", "at": [3.4, -6.2, 1.5]},
		{"frame": 20, "text": "CRANE SETS THE HALL'S EMPTY RACK ON THE PLATFORM - IT GOES ON UP WITH PACK B", "at": [0.0, -7.2, 2.5]},
		{"frame": 26, "text": "PLATFORM COMES BACK DOWN FROM ABOVE WITH A SPENT RACK", "at": [-1.2, -6.7, 2.5]},
		{"frame": 29, "text": "SPENT RACK GOES DOWN TO THE MAGAZINE FLOOR - FLOOR HATCH SHUTS", "at": [-1.2, -6.7, -2.0]},
	]
	s.strip_at = [1.6, -6.6, 3.0]
	return s


static func _pack_at(S: Array, x: float, y: float, z0: float, band: Color, yaw := PI * 0.5) -> void:
	pack(M.part(S, 1), M.sub(_T, w(Vector3(x, y, 0.0)), yaw), PACK_N, PACK_L, PACK_R, band, z0)


## Room floor slab with the shaft hole left open, and the shaft walls below it.
static func _room_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	bx(pt, RX0, RX1, RY0, PIT[2], -0.4, 0.0, ROOMF, Vector3.ZERO, {"edge": false})
	bx(pt, RX0, RX1, PIT[3], RY1, -0.4, 0.0, ROOMF, Vector3.ZERO, {"edge": false})
	bx(pt, RX0, PIT[0], PIT[2], PIT[3], -0.4, 0.0, ROOMF, Vector3.ZERO, {"edge": false})
	bx(pt, PIT[1], RX1, PIT[2], PIT[3], -0.4, 0.0, ROOMF, Vector3.ZERO, {"edge": false})
	shaft(S)
	lplatform(S)
	hatches(S)
	crane(S)
	lane(S)
	scanner(S)
	turntable(S)
	floor_marks(S)
	drives(S)
	desk(S)
	safety(S)
	walker(S)


static func plat_z() -> float:
	return float(trk([[0.0, -14.0], [0.38, -14.0], [0.48, 0.0], [0.635, 0.0], [0.69, 9.0], [0.78, 9.0], [0.84, 0.0], [0.96, -14.0]]))


static func plat_lock() -> float:
	return float(trk([[0.48, 0.0], [0.50, 1.0], [0.62, 1.0], [0.63, 0.0]]))


static func hatch_open() -> float:
	return float(trk([[0.36, 0.0], [0.40, 1.0], [0.66, 1.0], [0.72, 0.0], [0.80, 0.0], [0.84, 1.0], [0.94, 1.0], [0.99, 0.0]]))


static func roof_open() -> float:
	return float(trk([[0.56, 0.0], [0.60, 1.0], [0.70, 1.0], [0.73, 0.0], [0.74, 0.0], [0.78, 1.0], [0.86, 1.0], [0.90, 0.0]]))


static func door_open() -> float:   # the Wyvern floor's own door timing
	return float(trk([[0.14, 0.0], [0.20, 1.0], [0.30, 1.0], [0.36, 0.0]]))


## The shaft below the room floor: walls darkening with depth, guide columns with linear-motor stator rails on the
## two far walls, green landing lights every 3 m, a dark bottom (the magazine floor 14 m down).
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
	for xx in [PC.x - 0.75, PC.x + 0.75]:   # north wall: guide columns with stator rails (blue coil sections)
		bx(pq, xx - 0.1, xx + 0.1, y0, y0 + 0.14, -14.5, 0.0, STEEL_L)
		bx(pq, xx - 0.05, xx + 0.05, y0 + 0.14, y0 + 0.2, -14.5, -0.05, BLUE.darkened(0.2))
		for k in 9:
			ln(pq, Vector3(xx - 0.05, y0 + 0.21, -13.5 + k * 1.5), Vector3(xx + 0.05, y0 + 0.21, -13.5 + k * 1.5), BLUE.lightened(0.3), Vector3(0, 1, 0))
	for yy in [PC.y - 0.7, PC.y + 0.7]:   # west wall: roller guide columns
		bx(pq, x0, x0 + 0.14, yy - 0.1, yy + 0.1, -14.5, 0.0, STEEL_L)
	for k in 4:
		var z := -1.6 - k * 3.0
		var c := Color8(120, 230, 150).darkened(0.18 * k)
		pg(pq, [Vector3(x0 + 0.01, PC.y - 0.15, z), Vector3(x0 + 0.01, PC.y + 0.15, z), Vector3(x0 + 0.01, PC.y + 0.15, z + 0.2), Vector3(x0 + 0.01, PC.y - 0.15, z + 0.2)], c, Vector3(1, 0, 0))
		pg(pq, [Vector3(PC.x - 0.15, y0 + 0.01, z), Vector3(PC.x + 0.15, y0 + 0.01, z), Vector3(PC.x + 0.15, y0 + 0.01, z + 0.2), Vector3(PC.x - 0.15, y0 + 0.01, z + 0.2)], c, Vector3(0, 1, 0))
	glow(pq, Vector3(PC.x, PC.y, -14.4), 5.0, Color(0.4, 0.9, 0.5, 0.12))


## Lift platform: deck of powered rollers, pack locks, linear-motor movers riding the stator rails, sill lock bolts.
## Above the roof line it is out of the room (on its way to the floors above) and is not drawn.
static func lplatform(S: Array) -> void:
	var z := plat_z()
	if z > WHM - 0.2:
		return   # inside the hoistway casing, on its way to the floor above
	var pt := M.part(S, 1)
	var x0: float = PIT[0]
	var y0: float = PIT[2]
	var y1: float = PIT[3]
	lift_platform(S, x0 + 0.15, PIT[1] - 0.15, y0 + 0.15, y1 - 0.15, z)
	for xx in [PC.x - 0.75, PC.x + 0.75]:
		bx(pt, xx - 0.2, xx + 0.2, y0 + 0.2, y0 + 0.32, z - 1.7, z - 0.2, BLUE)   # movers (magnets) on the stators
	bx(pt, PC.x - 0.8, PC.x + 0.8, y0 + 0.4, y1 - 0.4, z - 2.0, z - 0.35, STEEL_D.darkened(0.25))   # under-frame
	for k in 10:
		var xx := x0 + 0.3 + k * 0.22
		ln(pt, Vector3(xx, y0 + 0.3, z + 0.06), Vector3(xx, y1 - 0.3, z + 0.06), STEEL_L)
	var lk := plat_lock()
	for xx in [PC.x - 0.6, PC.x + 0.6]:   # sill lock bolts shot out into the south sill
		bx(pt, xx - 0.06, xx + 0.06, y1 - 0.15, y1 - 0.15 + 0.25 * lk, z - 0.3, z - 0.15, YEL)
	for p in [Vector2(PA.x, y0 + 0.45), Vector2(PB.x, y0 + 0.45), Vector2(PA.x, y1 - 0.45), Vector2(PB.x, y1 - 0.45)]:   # pack locks
		bx(pt, p.x - 0.12, p.x + 0.12, p.y - 0.05, p.y + 0.05, z, z + 0.35 + 0.15 * lk, YEL.darkened(0.1))
	if PH < 0.515:
		_pack_at(S, PA.x, PA.y, z + 0.35, RED)
	if PH < 0.70:
		_pack_at(S, PB.x, PB.y, z + 0.35, RED)
	elif PH >= 0.74:
		_rack_at(S, PB.x, PB.y, z + 0.35)   # the spent rack from the floor above
	if PH >= 0.62 or PH < 0.38:
		_rack_at(S, PA.x, PA.y, z + 0.35)   # the empty rack from the Wyvern hall


## Floor blast hatch over the shaft (the inner shutter): two armoured leaves sliding apart in x on racked floor rails
## into pockets, gear motors at the pocket ends. Roof hatch: a headframe on four columns at the pit corners with two
## leaves at the roof line that open for the platform going on up to the floors above.
static func hatches(S: Array) -> void:
	var pt := M.part(S, 1)
	var o := hatch_open() * 1.3
	var xa: float = PIT[0] - 0.08
	var xb: float = PIT[1] + 0.08
	for side in [-1.0, 1.0]:   # leaves slide in y: north leaf into the north pocket, south leaf into the south pocket
		var ya: float = (PIT[2] - 1.35 if side < 0.0 else PIT[3])
		var yb: float = (PIT[2] if side < 0.0 else PIT[3] + 1.35)
		bx(pt, xa, xa + 0.12, ya, yb, 0.0, 0.1, STEEL_D)   # racked floor rails (pocket sides)
		bx(pt, xb - 0.12, xb, ya, yb, 0.0, 0.1, STEEL_D)
		haz(pt, Vector3(xb + 0.01, ya, 0.1), Vector3(xb + 0.01, yb, 0.1), 6, Vector3(1, 0, 0))
		var ym: float = (PIT[2] - 1.5 if side < 0.0 else PIT[3] + 1.35)
		bx(pt, xb - 0.9, xb - 0.4, ym, ym + 0.15, 0.0, 0.75, GUN)   # rack-and-pinion gear motor at the pocket end
		cz(pt, xb - 0.65, ym + 0.075, 0.75, 0.9, 0.08, YEL, 6)
		var l0: float = (PIT[2] - o if side < 0.0 else PC.y + o)
		bx(pt, xa + 0.02, xb - 0.02, l0, l0 + 1.3, 0.1, 0.45, Color8(84, 92, 86))
		haz(pt, Vector3(xb - 0.01, l0, 0.32), Vector3(xb - 0.01, l0 + 1.3, 0.32), 5, Vector3(1, 0, 0))
		for k in 3:
			ln(pt, Vector3(xa + 0.1, l0 + 0.3 + k * 0.35, 0.46), Vector3(xb - 0.1, l0 + 0.3 + k * 0.35, 0.46), Color8(60, 66, 62))
	# headframe and roof hatch: a ring at the roof line (above the crane), hung from the hoistway casing
	var zr := WHM - 0.3
	var hx0: float = PIT[0] - 0.2
	var hx1: float = PIT[1] + 0.2
	var hy0: float = PIT[2] - 0.2
	var hy1: float = PIT[3] + 0.2
	for yy in [hy0, hy1]:
		bx(pt, hx0, hx1, yy - 0.12, yy + 0.12, zr, WHM, STEEL)
	for xx in [hx0, hx1]:
		bx(pt, xx - 0.12, xx + 0.12, hy0, hy1, zr, WHM, STEEL)
	# hoistway casing: the shaft's continuation up through the rock to the floor above, cut at the view's roof line
	var cc := LINING.darkened(0.25)
	bx(pt, hx0, hx1, hy0 - 0.12, hy0 + 0.08, WHM, WHM + 1.4, cc)
	bx(pt, hx0, hx1, hy1 - 0.08, hy1 + 0.12, WHM, WHM + 1.4, cc)
	bx(pt, hx0 - 0.12, hx0 + 0.08, hy0, hy1, WHM, WHM + 1.4, cc)
	bx(pt, hx1 - 0.08, hx1 + 0.12, hy0, hy1, WHM, WHM + 1.4, cc)
	haz(pt, Vector3(hx0, hy1 + 0.13, WHM + 0.2), Vector3(hx1, hy1 + 0.13, WHM + 0.2), 10, Vector3(0, 1, 0))


## Overhead bridge crane (the pack handler): runway beams on wall brackets along x at y -12.7 and -8.3 (6.0 m),
## end trucks, a bridge girder along y, a hoist trolley and a pack spreader with four twist hooks.
static func crane_at() -> Vector3:
	var park := Vector3(0.8, -7.6, 3.6)
	var a := Vector3(PA.x, PA.y, 3.6)
	var b := Vector3(HX, LY, 3.6)
	return trk([[0.0, park], [0.48, park], [0.50, a], [0.51, Vector3(a.x, a.y, 0.95)], [0.515, Vector3(a.x, a.y, 0.95)],
		[0.525, a], [0.55, b], [0.556, Vector3(b.x, b.y, 0.95)], [0.565, Vector3(b.x, b.y, 0.95)], [0.572, b],
		[0.584, Vector3(TP.x, TP.y, 3.6)], [0.59, Vector3(TP.x, TP.y, 1.16)], [0.60, Vector3(TP.x, TP.y, 1.16)],
		[0.605, Vector3(TP.x, TP.y, 3.6)], [0.613, a], [0.617, Vector3(a.x, a.y, 0.95)], [0.62, Vector3(a.x, a.y, 0.95)],
		[0.624, a], [0.635, park]])


const CRY := [-9.2, -4.4]   # crane runway lines (y), each on three columns
static func crane(S: Array) -> void:
	var pt := M.part(S, 1)
	var c := crane_at()
	for yy in CRY:
		beam(pt, Vector3(RX0 + 0.3, yy, 6.0), Vector3(RX1 - 0.3, yy, 6.0), 0.3, 0.4, YEL.darkened(0.15))
		for xx in [RX0 + 0.2, 3.0, RX1 - 0.3]:
			bx(pt, xx - 0.07, xx + 0.07, yy - 0.07, yy + 0.07, 0.0, 5.8, STEEL_D)   # runway column
		bx(pt, c.x - 0.35, c.x + 0.35, yy - 0.18, yy + 0.18, 6.2, 6.55, ORANGE.darkened(0.2))   # end truck
	bx(pt, c.x - 0.14, c.x + 0.14, CRY[0] - 0.05, CRY[1] + 0.05, 6.55, 7.0, YEL)   # bridge girder
	haz(pt, Vector3(c.x + 0.14, CRY[0] - 0.05, 6.8), Vector3(c.x + 0.14, CRY[1] + 0.05, 6.8), 14, Vector3(1, 0, 0))
	bx(pt, c.x - 0.22, c.x + 0.22, c.y - 0.2, c.y + 0.2, 6.0, 6.55, STEEL)   # trolley
	for e in [-0.06, 0.06]:
		ln(pt, Vector3(c.x + e, c.y, 6.0), Vector3(c.x + e, c.y, c.z + 0.45), HAZ_K)
	bx(pt, c.x - 0.14, c.x + 0.14, c.y - 0.5, c.y + 0.5, c.z + 0.3, c.z + 0.45, ORANGE)   # spreader (along the pack)
	for e in [-0.45, 0.45]:
		rod(pt, Vector3(c.x, c.y + e, c.z + 0.3), Vector3(c.x, c.y + e, c.z - 0.05), 0.04, STEEL_D)
	if PH >= 0.515 and PH < 0.565:
		_pack_at(S, c.x, c.y, c.z - 0.6, RED)
	if PH >= 0.60 and PH < 0.62:   # the empty rack from the hall, tug -> platform
		_rack_at(S, c.x, c.y, c.z - 0.6)


## Out lane slot j (0 head, 1 scanner arch, 2..3 buffer, 4 turntable) -> x.
static func lane_x(j: float) -> float:
	if j <= 3.0:
		return HX + 0.8 * j
	return lerpf(HX + 2.4, TT.x, j - 3.0)


static func lane_idx() -> float:
	return float(trk([[0.38, 0.0], [0.48, 1.0]]))


## Out lane: a transfer roller conveyor along x at y LY (rollers across it, deck 0.35 m, legs, drive motor); packs
## lie along y and ride broadside from the head east to the turntable.
static func lane(S: Array) -> void:
	var pt := M.part(S, 1)
	var run := PH > 0.38 and PH < 0.48
	var xa := HX - 0.45
	var xb := TT.x - 0.5
	for yy in [LY - 0.52, LY + 0.48]:
		bx(pt, xa, xb, yy, yy + 0.04, 0.2, 0.35, STEEL_D)
	var n := int((xb - xa) / 0.12)
	for k in n:
		var x := xa + 0.06 + k * 0.12
		ln(pt, Vector3(x, LY - 0.48, 0.34), Vector3(x, LY + 0.48, 0.34), STEEL if (k + (2 if run and int(PH * 64.0) % 2 == 0 else 0)) % 4 == 0 else STEEL_L)
	var lx := xa + 0.2
	while lx < xb:
		bx(pt, lx - 0.03, lx + 0.03, LY - 0.51, LY - 0.47, 0.0, 0.2, GUN)
		bx(pt, lx - 0.03, lx + 0.03, LY + 0.47, LY + 0.51, 0.0, 0.2, GUN)
		lx += 0.8
	bx(pt, xa, xa + 0.3, LY + 0.52, LY + 0.76, 0.05, 0.4, ORANGE.darkened(0.3))   # drive motor
	haz(pt, Vector3(xa, LY + 0.53, 0.3), Vector3(xb, LY + 0.53, 0.3), int((xb - xa) * 3.0), Vector3(0, 1, 0))
	var li := lane_idx()
	for a in range(-1, 4):   # pack a sits in slot a + index; -1 is this loop's pack A, set on the head at .565
		if a == -1 and PH < 0.565:
			continue
		var j := float(a) + li
		if j >= 3.999 and PH >= 0.48:
			continue   # on the turntable (drawn there)
		_pack_at(S, lane_x(j), LY, 0.35, RED)


## Scanner arch over lane slot 1: X-ray and fusing-safe check (each pack sits in it a whole loop); green lamp = safe.
static func scanner(S: Array) -> void:
	var pt := M.part(S, 1)
	var x := lane_x(1.0)
	for yy in [LY - 0.62, LY + 0.62]:
		bx(pt, x - 0.2, x + 0.2, yy - 0.06, yy + 0.06, 0.0, 2.3, WHITE.darkened(0.15))
	bx(pt, x - 0.22, x + 0.22, LY - 0.68, LY + 0.68, 2.3, 2.65, WHITE.darkened(0.15))
	haz(pt, Vector3(x - 0.22, LY + 0.69, 2.5), Vector3(x + 0.22, LY + 0.69, 2.5), 3, Vector3(0, 1, 0))
	var on := not (PH > 0.37 and PH < 0.49)
	if on:
		var sx := x + 0.15 * osc(8.0)
		pg(pt, [Vector3(sx, LY - 0.5, 0.4), Vector3(sx, LY + 0.5, 0.4), Vector3(sx, LY + 0.5, 2.25), Vector3(sx, LY - 0.5, 2.25)], Color(0.4, 1.0, 0.7, 0.25), Vector3(1, 0, 0))
	bx(pt, x - 0.08, x + 0.08, LY + 0.68, LY + 0.7, 1.8, 2.1, LMP_OK if PH > 0.62 or PH < 0.37 else Color8(240, 170, 50))
	cabinet(pt, x - 0.35, x + 0.35, LY - 1.05, LY - 0.75, 1.4, Color8(80, 88, 96))


## Turntable on a shuttle carriage: takes the end pack off the lane, turns it across, runs it to the handover cradle
## in the door passage and sets it down for the Wyvern floor's runner cart.
static func turntable(S: Array) -> void:
	var pt := M.part(S, 1)
	var yaw := float(trk([[0.50, PI * 0.5], [0.56, 0.0], [0.74, 0.0], [0.78, PI * 0.5]]))
	var ty := float(trk([[0.56, TT.y], [0.64, HO.y], [0.66, HO.y], [0.74, TT.y]]))
	var lift := float(trk([[0.48, 0.0], [0.50, 1.0], [0.64, 1.0], [0.66, 0.0]]))
	for xx in [TT.x - 0.1, TT.x + 0.1]:   # floor channel rails
		bx(pt, xx - 0.03, xx + 0.03, TT.y - 0.4, HO.y + 0.25, 0.0, 0.05, STEEL_L)
	bx(pt, TT.x - 0.14, TT.x + 0.14, ty - 0.3, ty + 0.3, 0.05, 0.3, YEL.darkened(0.1))   # carriage
	cz(pt, TT.x, ty, 0.3, 0.3 + 0.27 * lift, 0.1, STEEL_L, 8)   # lift column and slew ring
	var T2 := M.sub(_T, w(Vector3(TT.x, ty, 0.0)), yaw)
	L.cylz(pt, T2, 0.0, 0.0, 0.3 + 0.27 * lift, 0.35 + 0.27 * lift, 0.55, L.rp(STEEL_D), 10)
	L.bx(pt, T2, -1.5, 1.5, -0.12, 0.12, 0.3 + 0.27 * lift, 0.35 + 0.27 * lift, L.rp(ORANGE))   # deck arm
	var has := (PH >= 0.48 and PH < 0.66)
	if has:
		pack(M.part(S, 1), T2, PACK_N, PACK_L, PACK_R, RED, 0.35 + 0.27 * lift)
	# handover cradle: two stands either side of the runner's path; pack waits on them from .66 to the runner's lift
	for xx in [HO.x - 0.42, HO.x + 0.42]:
		bx(pt, xx - 0.1, xx + 0.1, HO.y - 0.12, HO.y + 0.12, 0.0, 0.55, YEL)
	for xx in [RS.x - 0.42, RS.x + 0.42]:   # return stand
		bx(pt, xx - 0.1, xx + 0.1, RS.y - 0.12, RS.y + 0.12, 0.0, 0.55, YEL.darkened(0.3))
	if PH >= 0.215 and PH < 0.32:
		_rack_at(S, RS.x, RS.y, 0.55)
	if PH >= 0.66 or PH < 0.25:
		_pack_at(S, HO.x, HO.y, 0.55, RED, 0.0)


static func lift_runs() -> bool:
	return (PH > 0.38 and PH < 0.48) or (PH > 0.635 and PH < 0.69) or (PH > 0.78 and PH < 0.96)


## Floor: slab joints, painted walkways and keep-out hatching (drawn on the slab, z 0.01).
static func floor_marks(S: Array) -> void:
	var pt := M.part(S, 0)
	var c := Color8(80, 84, 80)
	for k in range(1, 10):   # slab joints stop at the shaft hole
		var x := RX0 + k * 1.0
		if x > PIT[0] and x < PIT[1]:
			ln(pt, Vector3(x, RY0, 0.01), Vector3(x, PIT[2], 0.01), c)
			ln(pt, Vector3(x, PIT[3], 0.01), Vector3(x, RY1, 0.01), c)
		else:
			ln(pt, Vector3(x, RY0, 0.01), Vector3(x, RY1, 0.01), c)
	for k in range(1, 12):
		var y := RY0 + k * 1.0
		if y > PIT[2] and y < PIT[3]:
			ln(pt, Vector3(PIT[1], y, 0.01), Vector3(RX1, y, 0.01), c)
		else:
			ln(pt, Vector3(RX0, y, 0.01), Vector3(RX1, y, 0.01), c)
	var p := Color(0.86, 0.68, 0.24, 0.9)
	var keep := [[HX - 0.6, LY - 0.7, TT.x + 0.6, LY + 0.85, 0.25], [TT.x - 0.6, LY + 0.85, TT.x + 0.6, RY1, 0.25],
		[PIT[0] - 0.2, PIT[2] - 1.45, PIT[1] + 0.25, PIT[3] + 1.45, 0.0]]   # lane, shuttle and shaft keep-outs
	for r in keep:
		for s in rect_segs(r[0], r[1], r[2], r[3], p, r[4]):
			ln(pt, Vector3(s[0].x, s[0].y, 0.02), Vector3(s[1].x, s[1].y, 0.02), p)
	var g := Color(0.42, 0.72, 0.5, 0.9)
	for r in [[TW - 0.4, TP.y - 0.4, TW + 0.75, -3.75], [TW - 0.4, -3.75, RS.x + 0.5, -2.75]]:   # walkways
		for s in rect_segs(r[0], r[1], r[2], r[3], g, 0.3):
			ln(pt, Vector3(s[0].x, s[0].y, 0.02), Vector3(s[1].x, s[1].y, 0.02), g)


## Lift drive (inverter cabinets for the stator sections) and regenerative brake (choppers, resistor bank) on the
## north wall, fed by a bus duct from the air wing energy bank in the Wyvern hall (it comes through the rock at the
## room's east end); lift energy on the way down goes back to the bank.
static func drives(S: Array) -> void:
	var pt := M.part(S, 1)
	var run := lift_runs()
	for i in 4:
		var x0 := -2.4 + i * 0.6
		cabinet(pt, x0, x0 + 0.55, RY0, RY0 + 0.55, 2.3, Color8(80, 88, 96), SCREEN if run else SCREEN.darkened(0.5))
	for i in 2:
		var x0 := 0.0 + i * 0.35
		bx(pt, x0, x0 + 0.32, RY0, RY0 + 0.55, 0.0, 2.3, Color8(150, 96, 52))
		bx(pt, x0 + 0.06, x0 + 0.26, RY0 + 0.56, RY0 + 0.57, 1.6, 2.0, LMP_OK if run else LMP_OFF)
	bx(pt, -2.4, 0.7, RY0, RY0 + 0.5, 2.3, 2.8, STEEL_D)   # brake resistor bank, louvres glow on a run
	for k in 12:
		ln(pt, Vector3(-2.3 + k * 0.25, RY0 + 0.51, 2.4), Vector3(-2.3 + k * 0.25, RY0 + 0.51, 2.7), Color8(190, 70, 40) if run else HAZ_K, Vector3(0, 1, 0))
	var dc := Color8(60, 70, 90)
	beam(pt, Vector3(RX1, RY0 + 0.3, 5.2), Vector3(-0.9, RY0 + 0.3, 5.2), 0.35, 0.3, dc)   # bus duct
	beam(pt, Vector3(-0.9, RY0 + 0.3, 5.2), Vector3(-0.9, RY0 + 0.3, 2.8), 0.35, 0.3, dc)
	for k in 5:
		ln(pt, Vector3(0.2 + k * 1.6, RY0 + 0.48, 5.05), Vector3(0.2 + k * 1.6, RY0 + 0.48, 5.35), YEL, Vector3(0, 1, 0))
	bx(pt, -1.5, 0.7, RY0 + 0.6, RY0 + 0.9, 0.0, 0.12, STEEL_D)   # covered cable trench to the stators
	bx(pt, -1.5, -1.3, RY0 + 0.9, PIT[2] - 1.55, 0.0, 0.12, STEEL_D)


## The armourer's control desk in a booth behind a blast screen (thick glass in a steel frame), between the crane's
## north runway and the walkway (fl-wyvern-14: moved here from the north-east corner, which the full view cuts open
## over the lower store's rack row); the screen faces the lane head and the shaft.
static func desk(S: Array) -> void:
	var pt := M.part(S, 1)
	var gy := -7.95   # blast screen line (along x)
	bx(pt, 3.3, 5.8, gy, gy + 0.3, 0.0, 1.0, STEEL_D)   # blast screen: steel sill, thick glass, frame
	pg(pt, [Vector3(3.3, gy + 0.3, 1.0), Vector3(5.8, gy + 0.3, 1.0), Vector3(5.8, gy + 0.3, 2.8), Vector3(3.3, gy + 0.3, 2.8)], Color(0.45, 0.7, 0.8, 0.45), Vector3(0, 1, 0))
	for xx in [3.3, 4.55, 5.8]:
		bx(pt, xx - 0.08, xx + 0.08, gy, gy + 0.3, 0.0, 3.0, STEEL_D)
	bx(pt, 3.3, 5.8, gy, gy + 0.3, 2.8, 3.0, STEEL_D)
	bx(pt, 3.5, 5.5, -9.05, -8.55, 0.0, 0.9, Color8(70, 76, 82))   # desk with screens and the interlock key panel
	for i in 3:
		bx(pt, 3.6 + i * 0.65, 4.1 + i * 0.65, -8.65, -8.6, 0.9, 1.4, SCREEN.darkened(0.1 * i))
	bx(pt, 5.2, 5.4, -8.55, -8.5, 1.0, 1.25, LMP_ST if hatch_open() > 0.02 else LMP_OK)
	bx(pt, 4.9, 5.1, -8.55, -8.5, 1.0, 1.25, LMP_ST if door_open() > 0.02 else LMP_OK)
	fig(S, WORKER, 4.5, -8.25, face_k(-PI * 0.5), "act_0")


## Ordnance safety: blow-out vent panels high on the west wall, deluge main with spray heads and two foam monitors,
## earthing reels at the buffer, the misfire jettison chute (lid over a chute down to the blast sump), hazard beacons
## and the interlock lamp posts (red = open).
static func safety(S: Array) -> void:
	var pt := M.part(S, 1)
	for k in 3:   # blow-out panels: light panels in a red frame, held by shear bolts, vent into a relief duct
		var y := -12.4 + k * 1.3
		bx(pt, RX0, RX0 + 0.06, y, y + 1.0, 4.4, 6.6, Color8(180, 70, 56))
		bx(pt, RX0 + 0.06, RX0 + 0.09, y + 0.08, y + 0.92, 4.5, 6.5, Color8(170, 172, 164))
	var fm := FOAMC
	beam(pt, Vector3(RX0 + 0.25, RY0 + 0.3, 6.7), Vector3(RX0 + 0.25, -2.0, 6.7), 0.18, 0.18, fm)   # deluge main (west)
	beam(pt, Vector3(RX0 + 0.25, RY0 + 0.3, 6.7), Vector3(RX1 - 0.3, RY0 + 0.3, 6.7), 0.18, 0.18, fm)   # (north)
	for k in 6:
		var y := -12.0 + k * 1.8
		rod(pt, Vector3(RX0 + 0.25, y, 6.6), Vector3(RX0 + 0.6, y, 6.3), 0.05, fm)
		cz(pt, RX0 + 0.62, y, 6.15, 6.3, 0.09, STEEL_L, 6, 0.14)
	for p in [Vector2(6.4, -8.0), Vector2(-2.3, -10.8)]:   # foam monitors on risers
		cz(pt, p.x, p.y, 0.0, 1.3, 0.12, fm, 8)
		rod(pt, Vector3(p.x, p.y, 1.35), Vector3(p.x - 0.35, p.y - 0.25, 1.6), 0.07, fm)
		bx(pt, p.x - 0.15, p.x + 0.15, p.y - 0.15, p.y + 0.15, 0.0, 0.15, STEEL_D)
	for k in 2:   # earthing reels clipped to the buffer packs
		var x := lane_x(2.0 + k)
		bx(pt, x - 0.1, x + 0.1, LY - 0.95, LY - 0.75, 0.0, 0.9, STEEL_D)
		cz(pt, x, LY - 0.85, 0.9, 1.0, 0.16, Color8(40, 120, 60), 8)
		ln(pt, Vector3(x, LY - 0.8, 0.95), Vector3(x, LY - 0.4, 0.5), Color8(60, 170, 80))
	var jx := 2.3
	var jy := -8.5
	bx(pt, jx - 0.35, jx + 0.35, jy - 0.35, jy + 0.35, 0.0, 0.7, Color8(110, 60, 48))   # jettison chute collar
	haz(pt, Vector3(jx - 0.35, jy + 0.36, 0.5), Vector3(jx + 0.35, jy + 0.36, 0.5), 4, Vector3(0, 1, 0))
	haz(pt, Vector3(jx + 0.36, jy - 0.35, 0.5), Vector3(jx + 0.36, jy + 0.35, 0.5), 4, Vector3(1, 0, 0))
	bx(pt, jx - 0.32, jx + 0.32, jy - 0.32, jy + 0.32, 0.7, 0.8, STEEL_D)   # lid on its hinge (north edge)
	cz(pt, jx, jy - 0.34, 0.75, 0.85, 0.05, YEL, 6)
	bx(pt, jx + 0.36, jx + 0.5, jy - 0.1, jy + 0.1, 0.0, 1.0, STEEL)   # lid ram
	var on := lift_runs()
	for p in [Vector2(-2.85, -9.6), Vector2(-2.85, -4.75), Vector2(0.45, -9.6)]:
		beacon(pt, p.x, p.y, 2.2, on)
		bx(pt, p.x - 0.04, p.x + 0.04, p.y - 0.04, p.y + 0.04, 0.0, 2.1, STEEL_D)
	interlock(pt, 0.5, -10.2)


## Interlock lamp post: upper lamp the floor hatch, lower lamp the hall door (red while open; never both).
static func interlock(pt: Dictionary, x: float, y: float) -> void:
	bx(pt, x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.0, 2.6, STEEL_D)
	var hs := hatch_open() > 0.02
	var ds := door_open() > 0.02
	bx(pt, x - 0.1, x + 0.1, y - 0.1, y + 0.1, 2.9, 3.15, LMP_ST if hs else LMP_OK)
	bx(pt, x - 0.1, x + 0.1, y - 0.1, y + 0.1, 2.6, 2.85, LMP_ST if ds else LMP_OK)


## A spent bay rack (the empty pack frame, missiles fired) along y.
static func _rack_at(S: Array, x: float, y: float, z0: float) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), PI * 0.5)
	L.bx(pt, T2, -1.8, 1.8, -0.5, 0.5, z0, z0 + 0.12, L.rp(YEL.darkened(0.35)))
	for e in [-1.0, 1.0]:
		L.bx(pt, T2, e * 1.37 - 0.06, e * 1.37 + 0.06, -0.5, 0.5, z0 + 0.12, z0 + 0.52, L.rp(YEL.darkened(0.35)))


static func _room_cross(S: Array) -> void:
	_runner(S)
	_tug(S)


## The runner cart in this view: comes in from the hall with an empty rack (.17-.215), drops it on the return stand,
## swings north of the cradle (.225-.25), lifts the checked pack (.25-.27) and leaves before the door shuts, then
## runs the main floor's route to the check station, the ready rack slot and its rest (same times as the main floor).
static func _runner(S: Array) -> void:
	var rest := Vector2(5.7, 3.7)
	var p := rest
	var pack := 0.0
	var rack := 0.0
	if PH >= 0.17 and PH < 0.215:
		p = along([rest, Vector2(6.4, 1.0), Vector2(6.4, RS.y), RS], ss(0.17, 0.215, PH)).p
		rack = 1.0
	elif PH >= 0.215 and PH < 0.225:
		p = RS
		rack = 1.0 - ss(0.215, 0.222, PH)
	elif PH >= 0.225 and PH < 0.25:
		p = along([RS, Vector2(HO.x, RS.y), HO], ss(0.225, 0.25, PH)).p
	elif PH >= 0.25 and PH < 0.27:
		p = HO
		pack = ss(0.25, 0.27, PH)
	elif PH >= 0.27 and PH < 0.36:
		p = along([HO, Vector2(HO.x, 1.0), Vector2(6.0, 2.4), Vector2(8.0, 2.4)], ss(0.27, 0.36, PH)).p
		pack = 1.0
	elif PH >= 0.36 and PH < 0.48:
		p = Vector2(8.0, 2.4)
		pack = 1.0
	elif PH >= 0.48 and PH < 0.53:
		p = along([Vector2(8.0, 2.4), Vector2(8.0, 3.6), Vector2(WYF.SLOT.x, 3.6), WYF.SLOT], ss(0.48, 0.53, PH)).p
		pack = 1.0
	elif PH >= 0.53 and PH < 0.62:
		pack = 1.0 - ss(0.53, 0.54, PH)
		p = along([WYF.SLOT, Vector2(WYF.SLOT.x, 3.6), rest], ss(0.54, 0.62, PH)).p
	elif PH >= 0.62 or PH < 0.17:
		rack = 1.0   # waits at rest with the next empty rack from the reload line
	amr(S, p.x, p.y, 0.0)
	if pack > 0.0:
		WYF._pack_at(S, p.x, p.y, 0.5 + 0.06 * pack, RED)
	if rack > 0.0:
		_rack_at(S, p.x, p.y, 0.5 + 0.06 * rack)


## The rack tug: waits north of the return stand, lifts the empty rack off it (.30-.33), runs it up the walkway edge to
## the crane stop (.33-.50); the crane takes it to the platform (.59-.62); the tug goes back (.64-.80).
static func _tug(S: Array) -> void:
	var wait := Vector2(RS.x, -3.3)
	var route := [RS, wait, Vector2(TW, wait.y), TP]
	var p := wait
	var load := 0.0
	if PH >= 0.28 and PH < 0.30:
		p = wait.lerp(RS, ss(0.28, 0.30, PH))
	elif PH >= 0.30 and PH < 0.33:
		p = RS
		load = ss(0.31, 0.32, PH)
	elif PH >= 0.33 and PH < 0.50:
		p = along(route, ss(0.33, 0.50, PH)).p
		load = 1.0
	elif PH >= 0.50 and PH < 0.64:
		p = TP
		load = 1.0 if PH < 0.60 else 0.0
	elif PH >= 0.64 and PH < 0.80:
		p = along([TP, Vector2(TW, wait.y), wait], ss(0.64, 0.80, PH)).p
	amr(S, p.x, p.y, 0.0)
	if load > 0.0:
		_rack_at(S, p.x, p.y, 0.5 + 0.06 * load)


## The inspection armourer's round: along the walkway, round the scanner and the buffer, back (a full loop).
static func walker(S: Array) -> void:
	var pts := [Vector2(1.5, -4.0), Vector2(1.5, -7.4), Vector2(5.0, -7.4), Vector2(1.5, -7.4), Vector2(1.5, -4.0)]
	walk(S, WORKER, pts, float(trk([[0.0, 0.0], [1.0, 1.0]], true)))


## The legend of this view: the Wyvern floor's own labels are dropped (its sheet has them) so the room's fit.
static func room_labels() -> void:
	_labels.clear()
	mark(1, PC.x, PC.y, 2.0, "WEAPONS LIFT SHAFT - 10 M SQUARE - FROM THE MAGAZINE FLOOR UP THROUGH EVERY FLOOR")
	mark(2, PC.x - 0.75, PIT[2] + 0.1, -3.0, "LINEAR-MOTOR STATOR RAILS ON GUIDE COLUMNS - MOVERS ON THE PLATFORM RIDE THEM - GREEN LANDING LIGHTS")
	mark(3, PIT[1] - 0.3, PIT[3] - 0.3, 0.8, "PLATFORM - ROLLER DECK - PACK LOCKS - SILL LOCK BOLTS HOLD IT LEVEL WITH THE FLOOR")
	mark(4, PC.x, PIT[2] - 0.7, 0.6, "FLOOR BLAST HATCH (INNER SHUTTER) - TWO LEAVES ON RACKED RAILS - GEAR MOTORS")
	mark(5, PIT[1] + 0.2, PIT[2] - 0.2, 7.2, "HEADFRAME AT THE ROOF LINE - THE SHAFT GOES ON UP THROUGH THE ROOF TO THE FLOORS ABOVE")
	mark(6, 3.0, -9.2, 6.6, "BRIDGE CRANE - RUNWAYS ON COLUMNS - HOIST AND PACK SPREADER")
	mark(7, -0.9, -12.8, 3.0, "LIFT DRIVES AND REGENERATIVE BRAKE - FED BY BUS DUCT FROM THE ENERGY BANK - BRAKING ENERGY GOES BACK")
	mark(8, lane_x(0.0), LY, 1.2, "OUT LANE - TRANSFER ROLLERS CARRY FULL PACKS BROADSIDE TOWARD THE DOOR")
	mark(9, lane_x(1.0), LY, 3.0, "SCANNER ARCH - X-RAY AND FUSING-SAFE CHECK - GREEN LAMP MEANS SAFE")
	mark(10, lane_x(2.5), LY - 0.85, 1.4, "BUFFER - CHECKED PACKS WAIT - EARTHING REELS CLIPPED ON")
	mark(11, TT.x, TT.y, 1.2, "TURNTABLE SHUTTLE - TURNS THE PACK ACROSS - RUNS IT TO THE HANDOVER CRADLE AT THE DOOR")
	mark(12, 6.0, 0.0, 5.0, "BLAST DOOR TO THE WYVERN HALL - RUNNER CART FETCHES THE PACK FOR WEAPONS PREP")
	mark(13, 4.5, -8.6, 3.2, "ARMOURER AT THE CONTROL DESK BEHIND A BLAST SCREEN - KEY INTERLOCK PANEL")
	mark(14, 0.5, -10.2, 3.4, "INTERLOCK LAMPS - FLOOR HATCH AND HALL DOOR ARE NEVER OPEN TOGETHER")
	mark(15, RX0, -11.2, 6.8, "BLOW-OUT VENT PANELS - DELUGE MAIN AND SPRAY HEADS - FOAM MONITORS")
	mark(16, 2.3, -8.5, 1.0, "MISFIRE JETTISON CHUTE - A BAD PACK GOES DOWN IT TO THE BLAST SUMP")
	mark(17, 8.0, 2.4, 1.6, "WYVERN FLOOR WEAPONS PREP - CHECK STATION - READY STORE - SWAP ROBOT")
	mark(18, RS.x, RS.y, 1.2, "RACK RETURN - RUNNER BRINGS AN EMPTY RACK FROM THE HALL - TUG TAKES IT TO THE CRANE")


static func _lhall(S: Array) -> void:
	WYF._hall_build(S)
	room_labels()
