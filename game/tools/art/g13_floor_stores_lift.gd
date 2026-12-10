extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5 air wing: DEEP STORES FLOOR WITH THE WEAPONS LIFT LOADING STATION (owner: "deep stores floor -- looks
## phenomenal in full - just need to see the weapons lift in full art"). The live deep stores floor (its spec, hall and
## tubes, from g13_floor_stores.gd) with the bottom station of the weapons lift attached behind its north-wall door
## [5, 7], laid open (roof off). Relaid 2026-12-09 (owner option A, board fact wyvern.lift_geometry): the shaft moved
## west with the Wyvern floor's weapons lift room, so the station is L-shaped round the stores floor's blast vent shaft
## (x 1..4, y -4..-1): shaft bay W x -3..1 y -10.8..-1, buffer bay N x 1..4.5 y -10.8..-4.5, in-feed bay E
## x 4.5..10.5 y -10.8..-1 (the door). Roof girders at x 1 and x 4.5 mark the bay lines; a 2 m blast wall (x 0.5..1)
## stands between the shaft bay and the vent shaft. The shaft is the same one the
## Wyvern floor's room shows (g13_floor_wyvern_lift.gd): pit x -2.5..0.1, y -8..-5.4 (10.4 m square), linear-motor
## stators on guide columns, platform with roller deck and four pack locks.
##
## LOOP (PH 0..1, 32 frames, locked to the stores floor: its lift door is open .40-.94, cart 1 drives in .46-.52,
## lowers the pack onto the in-feed cradle .52-.535 and backs out .55-.60; its energy gauge dips .60-.66)
##   in-feed        pack P waits on the cradle .535-.56, rolls north .56-.645 to the scanner (y -7.6), scanned
##                  .645-.70, rolls on to the transfer car .70-.745
##   transfer car   x 6.0 -> 2.1 (Wyvern lane) .745-.82, P rolls onto the lane tail .82-.87, car back .87-.95
##   buffer lane 1  head pack rolls south onto the loader shuttle .13-.17, the lane indexes one slot .13-.17
##   loader shuttle x 0.55 (sill) -> 4.95 (return lane) .00-.05, rack off .05-.09, -> 2.1 .09-.13, pack on .13-.17,
##                  -> sill .17-.23, pack rolls west onto the platform .23-.29, parks at 3.3 .29-.35, back .92-.96
##   platform       locks .30-.34; landing shutter shuts .46-.52; roof hatch opens .54-.58; platform up .60-.70 out of
##                  sight (the stores floor's own lift timing); roof hatch shuts .70-.74, opens .76-.80; platform down
##                  with a spent rack .80-.88; roof hatch shuts .88-.92; locks off .92-.95; shutter opens .92-.96;
##                  rack rolls onto the shuttle .96-.995
##   return lane    rack on at slot 0 .05-.09, indexes .10-.16 (slot 2 onto the refurbish bench), robot strips the
##                  rack .18-.80, the empty frame rolls south .82-.90, waits, slides east onto the cradle .57-.59
const STF = preload("res://tools/art/g13_floor_stores.gd")
const WX0 := -3.0         # shaft bay west wall
const NX0 := 1.0          # girder between the shaft bay and the buffer bay
const QX0 := 4.5          # girder / in-feed bay west wall
const QX1 := 10.5
const QY0 := -10.8        # north wall
const QY1 := -1.0
const NY1 := -4.5         # buffer bay south edge (the blast vent shaft is south of it)
const PIT := [-2.5, 0.1, -8.0, -5.4]
const PCX := -1.2
const PCY := -6.7
const HF := [-2.7, 0.3, -8.2, -5.2]   # headframe (pit + 0.2)
const LIN := 6.0          # in-feed lane line (x)
const SCY := -7.6         # scanner arch (y)
const TCY := -10.3        # transfer car rail (y)
const SHY := -6.7         # loader shuttle rail (y) = platform centre line
const SILL := 0.55        # shuttle stop at the platform
const PARK := 3.3
const RETX := 4.95        # return lane line (x)
const LANES := [1.2, 2.1, 3.0, 3.9, 4.8]
const LSLOT := [-7.6, -8.2, -8.8]
const RSLOT := [-6.05, -5.55, -5.05, -4.45]
const DZ := 0.42          # conveyor deck height (m), the cart's cradle height
const ROOMF := Color8(92, 96, 92)
const LMP_OK := Color8(110, 220, 120)
const LMP_ST := Color8(230, 60, 40)
const LMP_OFF := Color8(50, 56, 54)
const DUCT := Color8(128, 92, 70)
const BANDS := [Color8(40, 110, 200), Color8(176, 52, 40), Color8(92, 150, 70), Color8(220, 220, 210), Color8(212, 112, 40)]


static func spec() -> Dictionary:
	STF.DECK_CUT = true   # fl-stores-5: this view only (the stores view leaves it off)
	var s: Dictionary = STF.spec()
	var tubes: Array = []
	for t in s.tubes:
		var r := Array(t.rect)
		if r == [4.5, 7.0, -2.5, 0.0] or (float(r[2]) == -3.7 and float(r[1]) <= 20.0 and float(r[0]) >= 4.0 and t.kind == "shaft"):
			continue   # the lift-room stub and the vent header pieces inside the station's span
		tubes.append(t)
	tubes.append({"kind": "ramp", "axis": "n", "rect": [WX0, NX0, QY0, QY1], "gate": [], "build": _room_build})
	tubes.append({"kind": "ramp", "axis": "n", "rect": [NX0, QX0, QY0, NY1], "gate": [], "build": _room_build})
	tubes.append({"kind": "ramp", "axis": "n", "rect": [QX0, QX1, QY0, QY1], "gate": [5, 7], "build": _room_build, "cross": _room_cross})
	tubes.append({"kind": "shaft", "axis": "n", "rect": [11.0, 20.0, -3.7, -0.5], "gate": [], "deep": false, "build": STF._vent_header})
	s.tubes = tubes
	s.name = "AIR WING DEEP STORES FLOOR - WEAPONS LIFT LOADING STATION BEHIND THE NORTH DOOR"
	s.file = "floor_stores_lift"
	s["sub"] = "THE LIVE DEEP STORES FLOOR WITH THE WEAPONS LIFT LOADING STATION LAID OPEN - SHAFT BAY WEST OF THE VENT SHAFT - 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	s.key = 17
	s.closeups = [
		{"at": [-0.3, -6.4, 1.5], "size": [430, 260], "frame": 9, "title": "BOTTOM STATION - THE SHUTTLE DRIVES THE PACK ONTO THE PLATFORM - STATORS ON THE CORNER COLUMNS"},
		{"at": [PCX, PCY + 0.2, 0.0], "size": [430, 260], "frame": 22, "title": "PLATFORM GONE UP - LANDING SHUTTER SHUT - LIT PIT WITH SPRING BUFFERS - HATCH LAMPS RED"},
		{"at": [LIN, SCY + 0.6, 1.0], "size": [430, 260], "frame": 21, "title": "CHECK POINT - THE PACK FROM CART 1 IN THE SCANNER ARCH - JETTISON CHUTE - TRANSFER CAR"},
		{"at": [3.2, -7.4, 1.0], "size": [430, 260], "frame": 26, "title": "MARSHALLING BUFFER - ORDER BOARD - LOADER SHUTTLE - RETURN LANE - REFURBISH ROBOT"},
	]
	s.strip_at = [2.5, -7.0, 1.5]
	s.strip = [
		{"frame": 1, "text": "SHUTTLE TAKES LAST TRIP SPENT RACK TO THE RETURN LANE", "at": [3.0, -6.4, 1.0]},
		{"frame": 5, "text": "WYVERN LANE HEAD PACK ROLLS ONTO THE SHUTTLE - LANE INDEXES - RACKS INDEX TO THE BENCH", "at": [2.6, -7.0, 1.0]},
		{"frame": 9, "text": "SHUTTLE DRIVES THE PACK ONTO THE PLATFORM ROLLER DECK", "at": [-0.3, -6.4, 1.5]},
		{"frame": 15, "text": "PACK LOCKED - LANDING SHUTTER COMES DOWN - CART 1 AT THE DOOR", "at": [1.5, -5.6, 1.5]},
		{"frame": 17, "text": "CART 1 SETS THE NEXT PACK ON THE IN-FEED CRADLE - SHUTTER SHUT", "at": [5.0, -4.2, 1.5]},
		{"frame": 21, "text": "PLATFORM GOES UP THE SHAFT - NEW PACK CHECKED IN THE SCANNER ARCH", "at": [2.4, -7.0, 1.5]},
		{"frame": 25, "text": "TRANSFER CAR RUNS THE PACK TO THE WYVERN LANE OF THE BUFFER", "at": [3.8, -9.0, 1.0]},
		{"frame": 30, "text": "PLATFORM BACK DOWN WITH A SPENT RACK - SHUTTER OPENS - LOCKS OFF", "at": [-0.6, -6.5, 1.5]},
	]
	s.hall = _shall
	return s


static func _shall(S: Array) -> void:
	STF._hall_build(S)
	_open(S)
	_station_labels()


static func _room_cross(S: Array) -> void:
	STF._wlift_cross(S)


## A packed load lying along x on its pallet (pallet bottom at z), in the band colour of its air floor.
static func _pk(S: Array, x: float, y: float, z: float, band: Color) -> void:
	var pt := M.part(S, 1)
	bx(pt, x - 0.4, x + 0.4, y - 0.19, y + 0.19, z, z + 0.12, Color8(74, 70, 60))
	pack(pt, M.sub(_T, w(Vector3(x, y, z + 0.12)), 0.0), 3, 3.4, 0.15, band, 0.0)


## A spent rack (the pack frame back from an air floor, rounds fired) along x; `stubs` = the fired tube stubs still on.
static func _rk(S: Array, x: float, y: float, z: float, stubs := true) -> void:
	var pt := M.part(S, 1)
	var c := YEL.darkened(0.35)
	bx(pt, x - 0.42, x + 0.42, y - 0.19, y + 0.19, z, z + 0.12, c)
	for e in [-0.32, 0.32]:
		bx(pt, x + e - 0.02, x + e + 0.02, y - 0.19, y + 0.19, z + 0.12, z + 0.55, c)
	if stubs:
		for k in 3:
			var yy := y + (k - 1) * 0.11
			rod(pt, Vector3(x - 0.3, yy, z + 0.35), Vector3(x - 0.12, yy, z + 0.35), 0.13, Color8(70, 70, 66))


# ------------------------------------------------------------------ timing (see the table at the top)
static func plat_z() -> float:
	return float(trk([[0.60, 0.0], [0.70, 9.0], [0.80, 9.0], [0.88, 0.0]]))


static func plat_lock() -> float:
	return float(trk([[0.30, 0.0], [0.34, 1.0], [0.92, 1.0], [0.95, 0.0]]))


static func shutter_open() -> float:
	return float(trk([[0.46, 1.0], [0.52, 0.0], [0.92, 0.0], [0.96, 1.0]]))


static func roof_open() -> float:
	return float(trk([[0.54, 0.0], [0.58, 1.0], [0.70, 1.0], [0.74, 0.0], [0.76, 0.0], [0.80, 1.0], [0.88, 1.0], [0.92, 0.0]]))


static func lift_runs() -> bool:
	return (PH > 0.60 and PH < 0.70) or (PH > 0.80 and PH < 0.88)


static func shuttle_x() -> float:
	return float(trk([[0.0, SILL], [0.05, RETX], [0.09, RETX], [0.13, LANES[1]], [0.17, LANES[1]], [0.23, SILL], [0.29, SILL],
		[0.35, PARK], [0.92, PARK], [0.96, SILL]]))


# ------------------------------------------------------------------ the room (three bays, each tube draws all of it)
static func _room_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	var f := {"edge": false}
	bx(pt, QX0, QX1, QY0, VHY0 - 0.1, -0.4, 0.0, ROOMF, Vector3.ZERO, f)   # in-feed bay (fl-stores-5: split by the header trench)
	bx(pt, QX0, QX1, VHY1 + 0.1, QY1, -0.4, 0.0, ROOMF, Vector3.ZERO, f)
	bx(pt, 9.5, QX1, VHY0 - 0.1, VHY1 + 0.1, -0.4, 0.0, ROOMF, Vector3.ZERO, f)
	bx(pt, NX0, QX0, QY0, NY1, -0.4, 0.0, ROOMF, Vector3.ZERO, f)          # buffer bay
	bx(pt, WX0, NX0, QY0, PIT[2], -0.4, 0.0, ROOMF, Vector3.ZERO, f)       # shaft bay round the pit
	bx(pt, WX0, NX0, PIT[3], QY1, -0.4, 0.0, ROOMF, Vector3.ZERO, f)
	bx(pt, WX0, PIT[0], PIT[2], PIT[3], -0.4, 0.0, ROOMF, Vector3.ZERO, f)
	bx(pt, PIT[1], NX0, PIT[2], PIT[3], -0.4, 0.0, ROOMF, Vector3.ZERO, f)
	bx(pt, 5.0, 7.0, QY1, 0.0, -0.4, 0.0, ROOMF, Vector3.ZERO, f)   # door passage through the rock rim
	bx(pt, 0.5, NX0, NY1, QY1, 0.0, WHM, LINING.darkened(0.1), Vector3.ZERO, f)   # blast wall to the vent shaft
	bx(pt, 0.5, NX0, NY1, NY1 + 0.04, 0.3, WHM - 0.3, LINING.darkened(0.3))
	_wall_x(S, WX0, QY0 - 0.5, QY1)
	_wall_y(S, QY0, WX0, QX1)
	_stub(S)   # fl-stores-4: the in-feed bay's west wall and the vent shaft rim are cut low (see _stub)
	for gx in [NX0, QX0]:   # roof girders on the bay lines (the roof is off; its girders stay; slim so the landing reads)
		var g0: float = gx - 0.12
		bx(pt, g0, g0 + 0.24, QY0, NY1, WHM - 0.3, WHM, STEEL)
		bx(pt, g0 - 0.04, g0 + 0.28, QY0, NY1, WHM - 0.34, WHM - 0.3, STEEL_D)
	_spit(S)
	_columns(S)
	_lplat(S)
	_headframe(S)
	_infeed(S)
	_tcar(S)
	_buffer(S)
	_shuttle(S)
	_returns(S)
	_drives(S)
	_booth(S)
	_safety(S)
	_vhead(S)
	_marks(S)


## A far wall of the station along y at x (lining, floor ledge, a yellow line, hazard edge, ribs, lamps), the way the
## kit draws a tube's lining; _wall_y the same along x at y.
static func _wall_x(S: Array, x: float, ya: float, yb: float) -> void:
	var pt := M.part(S, 0)
	bx(pt, x - 0.5, x, ya, yb, 0.0, WHM, LINING, Vector3.ZERO, {"edge": false})
	bx(pt, x, x + 0.35, maxf(ya, QY0), yb, -0.3, 0.0, STEEL_D)
	ln(pt, Vector3(x + 0.01, maxf(ya, QY0), 1.0), Vector3(x + 0.01, yb, 1.0), YEL, Vector3(1, 0, 0))
	haz(pt, Vector3(x, maxf(ya, QY0), 0.05), Vector3(x, yb, 0.05), int((yb - ya) * 2.0), Vector3(1, 0, 0))
	var n := int(yb - ya)
	for i in n + 1:
		var y := lerpf(maxf(ya, QY0) + 0.3, yb - 0.3, float(i) / maxf(1.0, n))
		ln(pt, Vector3(x + 0.01, y, -0.3), Vector3(x + 0.01, y, WHM), STEEL_D, Vector3(1, 0, 0))
		if i % 3 == 1:
			pg(pt, [Vector3(x + 0.02, y - 0.1, 5.0), Vector3(x + 0.02, y + 0.1, 5.0), Vector3(x + 0.02, y + 0.1, 5.35),
				Vector3(x + 0.02, y - 0.1, 5.35)], LAMP, Vector3(1, 0, 0))


static func _wall_y(S: Array, y: float, xa: float, xb: float) -> void:
	var pt := M.part(S, 0)
	bx(pt, xa, xb, y - 0.5, y, 0.0, WHM, LINING, Vector3.ZERO, {"edge": false})
	bx(pt, xa, xb, y, y + 0.35, -0.3, 0.0, STEEL_D)
	ln(pt, Vector3(xa, y + 0.01, 1.0), Vector3(xb, y + 0.01, 1.0), YEL, Vector3(0, 1, 0))
	haz(pt, Vector3(xa, y, 0.05), Vector3(xb, y, 0.05), int((xb - xa) * 2.0), Vector3(0, 1, 0))
	var n := int(xb - xa)
	for i in n + 1:
		var x := lerpf(xa + 0.3, xb - 0.3, float(i) / maxf(1.0, n))
		ln(pt, Vector3(x, y + 0.01, -0.3), Vector3(x, y + 0.01, WHM), STEEL_D, Vector3(0, 1, 0))
		if i % 3 == 1:
			pg(pt, [Vector3(x - 0.1, y + 0.02, 5.6), Vector3(x + 0.1, y + 0.02, 5.6), Vector3(x + 0.1, y + 0.02, 5.95),
				Vector3(x - 0.1, y + 0.02, 5.95)], LAMP, Vector3(0, 1, 0))


## fl-stores-4: the in-feed bay's west wall (x 4..4.5, to the blast vent shaft) and the vent shaft's north rim in front
## of the buffer bay (y -4.5..-4) are cut low to a footing with a hazard top (2.6 m: it carries the damper deck), so the buffer bay's south half
## (loader shuttle, lane heads, return lane foot) is seen from the floor up. The tube layers still clip at wall height,
## so _open redraws the buffer bay, the vent shaft and this footing in the hall layer over the rock that hid them.
const CUTZ := 2.6        # west footing top: just over the vent shaft's upper damper deck (2.0-2.5 m), which it carries
const CUTN := 0.7        # fl-stores-5: north rim footing (and its corner) top; the damper deck's north strip is trimmed
## (STF.DECK_CUT) and carried on its own edge beam and posts, so nothing rests on this footing
const VHY0 := -3.55      # vent header duct (y): floor trench and riser
const VHY1 := -3.05
const VTZ := -1.5        # header duct bottom in the floor trench (trench floor -1.6)
static func _stub(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, NX0, QX0, NY1, NY1 + 0.5, 0.0, CUTN, LINING)              # fl-stores-5: vent shaft rim footing and its corner, 0.7 m
	for yr in [[NY1 + 0.5, VHY0], [VHY1, QY1]]:         # in-feed bay west wall footing, split by the header riser
		bx(pt, QX0 - 0.5, QX0, yr[0], yr[1], 0.0, CUTZ, LINING)
		haz(pt, Vector3(QX0 - 0.25, yr[0], CUTZ + 0.01), Vector3(QX0 - 0.25, yr[1], CUTZ + 0.01), int((yr[1] - yr[0]) * 5.0), Vector3(0, 0, 1))
		ln(pt, Vector3(QX0 + 0.01, yr[0], CUTZ - 0.12), Vector3(QX0 + 0.01, yr[1], CUTZ - 0.12), YEL, Vector3(1, 0, 0))
	haz(pt, Vector3(NX0, NY1 + 0.25, CUTN + 0.01), Vector3(QX0, NY1 + 0.25, CUTN + 0.01), 14, Vector3(0, 0, 1))
	ln(pt, Vector3(NX0, NY1 + 0.51, CUTN - 0.12), Vector3(QX0 - 0.5, NY1 + 0.51, CUTN - 0.12), YEL, Vector3(0, 1, 0))
	ln(pt, Vector3(QX0 + 0.01, NY1, CUTN - 0.12), Vector3(QX0 + 0.01, NY1 + 0.5, CUTN - 0.12), YEL, Vector3(1, 0, 0))
	bx(pt, QX0, QX0 + 0.35, NY1, QY1, -0.3, 0.0, STEEL_D)             # floor ledge on the in-feed side


## Hall-layer redraw (the Gryphon hangar's open_cut idea): the whole station (with its cut footing) and the vent shaft
## (its north rim above the floor dropped) drawn again in the hall layer, whose depth buffer sorts them, clipped only by
## the four rock rims round the station opening (x -3..10.5, y -10.8..-1 at wall height): the rock that lay over the
## cut wall is gone, the rest of the view is unchanged.
static func _open(S: Array) -> void:
	var Sg: Array = []
	_room_build(Sg, {})
	var Sv: Array = []
	var vt := {"kind": "shaft", "axis": "n", "rect": [1.0, 4.0, -4.0, -1.0], "gate": [], "deep": true}
	_shaft(Sv, vt)
	STF._vent_shaft(Sv, vt)
	_drop_rim(Sv)
	Sg.append_array(Sv)
	var h := 1.225 * WHM
	Sg = _pclip(Sg, Vector3(0, 1, -1.225), -4.0 * QY0 + h)    # north rim
	Sg = _pclip(Sg, Vector3(0, -1, 1.225), 4.0 * QY1 - h)     # south rim (the hall rock rim)
	Sg = _pclip(Sg, Vector3(-1, 0, 1.225), 4.0 * QX1 - h)     # east rim
	S.append_array(_pclip(Sg, Vector3(1, 0, -1.225), -4.0 * WX0 + h))   # west rim


## Drops the vent shaft's north lining above the floor (x 1..4, y -4.5..-4: cut to the footing) and its lamps and ribs.
static func _drop_rim(S: Array) -> void:
	for p in S:
		if p.has("draw"):
			continue
		var keep: Array = []
		for fc in p.f:
			if not _on_rim(fc.w):
				keep.append(fc)
		p.f = keep
		var kd: Array = []
		for dc in p.dec:
			var pts := PackedVector3Array()
			for key: String in ["a", "b"]:
				if dc.has(key):
					pts.append(dc[key])
			if dc.has("w"):
				pts.append_array(dc.w)
			var lo := INF
			for v: Vector3 in pts:
				lo = minf(lo, v.z)
			if dc.has("a") and dc.has("b") and not dc.has("w") and lo < 0.0 and _on_rim(PackedVector3Array([Vector3(pts[0].x, pts[0].y, 0.0), Vector3(pts[1].x, pts[1].y, 0.0)]), 0.4):
				var a: Vector3 = dc.a
				var b: Vector3 = dc.b
				if a.z > 0.0:
					dc.a = b.lerp(a, -b.z / (a.z - b.z))   # a rib on the cut rim: keep it below the floor only
				elif b.z > 0.0:
					dc.b = a.lerp(b, -a.z / (b.z - a.z))
			var ring := pts.size() == 2 and absf(pts[0].z - 1.0) < 0.01 and absf(pts[1].z - 1.0) < 0.01 and pts[0].y < -14.0 and pts[1].y < -14.0
			if not ((_on_rim(pts, 0.4) and lo > -1.0) or ring):
				kd.append(dc)
		p.dec = kd


static func _on_rim(wv: PackedVector3Array, tol := 0.01) -> bool:
	for v: Vector3 in wv:
		if v.x < 3.99 or v.x > 16.01 or v.y > -16.0 + tol or v.y < -18.01 or v.z < -0.01:
			return false
	return wv.size() > 0
## Keeps the part of a scene where a.v + b >= 0 (world metres: x, y = 4 x tiles, z metres): the kit's axis clip run
## on a sheared copy and sheared back.
static func _pclip(Sg: Array, a: Vector3, b: float) -> Array:
	var k := 1 if absf(a.y) > 0.001 else 0
	_amap(Sg, a, b, k, false)
	var out := clip_scene(Sg, k)
	_amap(out, a, b, k, true)
	return out


static func _av(v: Vector3, a: Vector3, b: float, k: int, inv: bool, n := 1.0) -> Vector3:
	var o := v
	if inv:
		var s: float = v[k] - b * n
		for j in 3:
			if j != k:
				s -= a[j] * v[j]
		o[k] = s / a[k]
	else:
		o[k] = a.dot(v) + b * n
	return o


static func _amap(S: Array, a: Vector3, b: float, k: int, inv: bool) -> void:
	for p in S:
		p.sum = _av(p.sum, a, b, k, inv, float(p.get("n", 1)))
		if p.has("draw"):
			continue
		for fc in p.f:
			var o := PackedVector3Array()
			for v: Vector3 in fc.w:
				o.append(_av(v, a, b, k, inv))
			fc.w = o
			fc.c = _av(fc.c, a, b, k, inv)
		for dc in p.dec:
			for key: String in ["a", "b"]:
				if dc.has(key):
					dc[key] = _av(dc[key], a, b, k, inv)
			if dc.has("w"):
				var o2 := PackedVector3Array()
				for v: Vector3 in dc.w:
					o2.append(_av(v, a, b, k, inv))
				dc.w = o2


## Pit under the platform (2.5 m): the two far walls, the floor and four buffers (spring cans with red caps).
static func _spit(S: Array) -> void:
	var pt := M.part(S, 0)
	var x0: float = PIT[0]
	var x1: float = PIT[1]
	var y0: float = PIT[2]
	var y1: float = PIT[3]
	bx(pt, x0 - 0.2, x0, y0 - 0.2, y1, -2.5, 0.0, LINING.darkened(0.45), Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y0 - 0.2, y0, -2.5, 0.0, LINING.darkened(0.45), Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y0, y1, -2.8, -2.5, Color8(30, 32, 34), Vector3.ZERO, {"edge": false})
	var pq := M.part(S, 1)
	for p in [Vector2(PCX - 0.7, PCY - 0.8), Vector2(PCX + 0.7, PCY - 0.8), Vector2(PCX - 0.7, PCY + 0.05), Vector2(PCX + 0.7, PCY + 0.05)]:
		bx(pq, p.x - 0.36, p.x + 0.36, p.y - 0.3, p.y + 0.3, -2.5, -2.35, STEEL_D)   # buffer base plate
		cz(pq, p.x, p.y, -2.35, -1.9, 1.1, YEL, 12)   # spring buffer: the platform frame (bottom -1.6) seats on it
		cz(pq, p.x, p.y, -1.9, -1.65, 0.8, Color8(230, 60, 40), 12)   # bright striker cap
		glow(pq, Vector3(p.x, p.y, -1.6), 1.2, Color(1.0, 0.9, 0.6, 0.22))
	for p in [Vector2(PIT[0] + 0.02, PCY), Vector2(PCX, PIT[2] + 0.02)]:   # pit lamps on the far walls
		glow(pq, Vector3(p.x, p.y, -1.0), 2.2, Color(1.0, 0.9, 0.6, 0.18))
	haz(pq, Vector3(x0 + 0.01, y0, -0.15), Vector3(x0 + 0.01, y1, -0.15), 8, Vector3(1, 0, 0))
	haz(pq, Vector3(x0, y0 + 0.01, -0.15), Vector3(x1, y0 + 0.01, -0.15), 8, Vector3(0, 1, 0))


## Four corner guide columns from the pit floor up through the headframe, each with a linear-motor stator strip
## (blue coil sections) facing the platform.
static func _columns(S: Array) -> void:
	var pt := M.part(S, 1)
	for p in [Vector2(PIT[0], PIT[2]), Vector2(PIT[1] - 0.2, PIT[2]), Vector2(PIT[0], PIT[3] - 0.2), Vector2(PIT[1] - 0.2, PIT[3] - 0.2)]:
		bx(pt, p.x, p.x + 0.2, p.y, p.y + 0.2, -2.5, WHM, STEEL_L)
		var sx: float = p.x + (0.2 if p.x < PCX else -0.05)
		bx(pt, sx, sx + 0.05, p.y + 0.05, p.y + 0.15, -2.5, WHM - 0.6, BLUE.darkened(0.2))
		for k in 7:
			var z := -2.0 + k * 1.2
			ln(pt, Vector3(sx + 0.05, p.y + 0.05, z), Vector3(sx + 0.05, p.y + 0.15, z), BLUE.lightened(0.35), Vector3(1, 0, 0))


## The platform: deck, under-frame, corner movers on the stators, raised roller bed (deck height DZ), four pack locks.
static func _lplat(S: Array) -> void:
	var z := plat_z()
	if z > WHM - 1.2:
		return   # in the hoistway, on its way to the air floors
	var pt := M.part(S, 1)
	lift_platform(S, PIT[0] + 0.2, PIT[1] - 0.2, PIT[2] + 0.2, PIT[3] - 0.2, z)
	bx(pt, PCX - 0.9, PCX + 0.9, PCY - 0.9, PCY + 0.9, z - 1.6, z - 0.35, STEEL_D.darkened(0.25))
	for p in [Vector2(PIT[0] + 0.2, PIT[2] + 0.2), Vector2(PIT[1] - 0.4, PIT[2] + 0.2), Vector2(PIT[0] + 0.2, PIT[3] - 0.4), Vector2(PIT[1] - 0.4, PIT[3] - 0.4)]:
		bx(pt, p.x, p.x + 0.2, p.y, p.y + 0.2, z - 1.4, z - 0.1, BLUE)   # mover (magnet carriage)
	for yy in [PCY - 0.35, PCY + 0.35]:
		bx(pt, PIT[0] + 0.35, PIT[1] - 0.18, yy - 0.06, yy + 0.06, z, z + DZ, STEEL)   # roller bed side frames
	for k in 14:
		var xx: float = PIT[0] + 0.45 + k * 0.14
		ln(pt, Vector3(xx, PCY - 0.3, z + DZ), Vector3(xx, PCY + 0.3, z + DZ), STEEL_L)
	var lk := plat_lock()
	for p in [Vector2(PCX - 0.5, PCY - 0.28), Vector2(PCX + 0.5, PCY - 0.28), Vector2(PCX - 0.5, PCY + 0.28), Vector2(PCX + 0.5, PCY + 0.28)]:
		bx(pt, p.x - 0.07, p.x + 0.07, p.y - 0.05, p.y + 0.05, z + DZ - 0.1, z + DZ + 0.06 + 0.16 * lk, YEL.darkened(0.1))
	if PH >= 0.23 and PH < 0.70:
		_pk(S, lerpf(SILL, PCX, ss(0.23, 0.29, PH)), PCY, z + DZ, BANDS[1])
	elif PH >= 0.80:
		_rk(S, lerpf(PCX, SILL, ss(0.96, 0.995, PH)), PCY, z + DZ)


## Headframe: four columns over the pit corners (the guide columns carried up), the top frame at the roof line with
## the roof blast hatch (two leaves sliding apart in x), the hoistway casing going on up to the air floors (cut at the
## view's roof line), guard rails on the south face and the landing blast shutter on the east (loading) face: a
## roll-down armoured leaf in side guides.
static func _headframe(S: Array) -> void:
	var pt := M.part(S, 1)
	var x0: float = HF[0]
	var x1: float = HF[1]
	var y0: float = HF[2]
	var y1: float = HF[3]
	var zr := WHM - 0.6
	for p in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x0, y1), Vector2(x1, y1)]:
		bx(pt, p.x - 0.12, p.x + 0.12, p.y - 0.12, p.y + 0.12, 0.0, WHM, STEEL)
	for yy in [y0, y1]:
		bx(pt, x0, x1, yy - 0.12, yy + 0.12, zr, WHM, STEEL)
	for xx in [x0, x1]:
		bx(pt, xx - 0.12, xx + 0.12, y0, y1, zr, WHM, STEEL)
	# the roof blast hatch is in the hoistway just above the view's roof line (two leaves on racked rails): its gear
	# motors and rack rails show on the frame, its state on the two lamps (red = open)
	for yy in [y0 + 0.3, y1 - 0.3]:
		bx(pt, WX0, x1 + 0.08, yy - 0.05, yy + 0.05, WHM - 0.08, WHM, STEEL_L)
	var rl := LMP_ST if roof_open() > 0.02 else LMP_OK
	for p in [Vector2(x1 + 0.3, y1 + 0.2), Vector2(x1 + 0.3, y0 - 0.2)]:
		bx(pt, p.x - 0.12, p.x + 0.12, p.y - 0.08, p.y + 0.08, WHM - 0.9, WHM - 0.6, rl)
	for yy in [y0 + 1.2, y1 - 1.8]:
		bx(pt, x1 + 0.2, x1 + 0.35, yy, yy + 0.6, zr - 0.4, zr, GUN)   # hatch gear motors
	var cc := LINING.darkened(0.25)
	bx(pt, x0, x1, y0 - 0.12, y0 + 0.08, WHM, WHM + 1.4, cc)   # far casing faces (north, west): solid
	bx(pt, x0 - 0.12, x0 + 0.08, y0, y1, WHM, WHM + 1.4, cc)
	# fl-stores-4: the near casing faces (south, east) are ghosted (a faint glaze in a solid rim, corner post and sill)
	# so the platform, its roller deck and the pack on it read at the landing
	var gz := Color(cc.r, cc.g, cc.b, 0.2)
	pg(pt, [Vector3(x0, y1 + 0.12, WHM + 0.12), Vector3(x1, y1 + 0.12, WHM + 0.12), Vector3(x1, y1 + 0.12, WHM + 1.26),
		Vector3(x0, y1 + 0.12, WHM + 1.26)], gz, Vector3(0, 1, 0))
	pg(pt, [Vector3(x1 + 0.12, y0, WHM + 0.12), Vector3(x1 + 0.12, y1, WHM + 0.12), Vector3(x1 + 0.12, y1, WHM + 1.26),
		Vector3(x1 + 0.12, y0, WHM + 1.26)], gz, Vector3(1, 0, 0))
	for zz in [WHM, WHM + 1.26]:
		bx(pt, x0, x1 + 0.12, y1 - 0.08, y1 + 0.12, zz, zz + 0.14, cc)
		bx(pt, x1 - 0.08, x1 + 0.12, y0, y1, zz, zz + 0.14, cc)
	bx(pt, x1 - 0.08, x1 + 0.12, y1 - 0.08, y1 + 0.12, WHM, WHM + 1.4, cc)
	haz(pt, Vector3(x0, y1 + 0.13, WHM + 1.33), Vector3(x1, y1 + 0.13, WHM + 1.33), 10, Vector3(0, 1, 0))
	bx(pt, x0, x1 - 0.12, y1 - 0.03, y1 + 0.03, 1.05, 1.15, YEL)   # guard rails on the south face (open so the pit reads)
	bx(pt, x0, x1 - 0.12, y1 - 0.03, y1 + 0.03, 0.5, 0.56, YEL)
	for xx in [PCX - 0.75, PCX, PCX + 0.75]:
		bx(pt, xx - 0.03, xx + 0.03, y1 - 0.03, y1 + 0.03, 0.0, 1.15, YEL)
	# landing blast shutter on the east face: side guides, head box, the leaf rolls down to the floor
	bx(pt, x1 - 0.05, x1 + 0.05, y0 + 0.12, y1 - 0.12, 4.6, 5.2, STEEL_D)
	var zb := 4.6 * shutter_open()
	if zb < 4.55:
		bx(pt, x1 - 0.04, x1 + 0.04, y0 + 0.14, y1 - 0.14, zb, 4.6, Color8(88, 94, 92))
		haz(pt, Vector3(x1 + 0.05, y0 + 0.14, zb + 0.3), Vector3(x1 + 0.05, y1 - 0.14, zb + 0.3), 10, Vector3(1, 0, 0))
		for k in 5:
			var zz := zb + 0.5 + k * 0.8
			if zz < 4.5:
				ln(pt, Vector3(x1 + 0.05, y0 + 0.2, zz), Vector3(x1 + 0.05, y1 - 0.2, zz), Color8(66, 72, 70), Vector3(1, 0, 0))


static func _station_labels() -> void:
	_labels.clear()
	mark(1, PCX, PCY, 6.0, "WEAPONS LIFT SHAFT - 10 M SQUARE - BOTTOM STATION - THE SAME SHAFT RUNS UP TO EVERY AIR FLOOR")
	mark(2, PIT[0] + 0.1, PIT[2] + 0.1, 3.8, "LINEAR-MOTOR STATORS ON FOUR CORNER GUIDE COLUMNS - MOVERS AT THE PLATFORM CORNERS RIDE THEM")
	mark(3, PCX - 0.6, PIT[3] - 0.4, 0.8, "PLATFORM - ROLLER DECK - FOUR PACK LOCKS - RESTS ON THE PIT BUFFERS")
	mark(4, HF[1], HF[2], WHM, "HEADFRAME AND HOISTWAY UP TO THE AIR FLOORS - ROOF BLAST HATCH JUST ABOVE")
	mark(5, HF[1] + 0.05, PCY, 4.9, "LANDING BLAST SHUTTER - SHUT BEFORE THE PLATFORM MOVES")
	mark(6, 0.65, -8.5, 3.3, "INTERLOCK LAMPS - ROOF HATCH AND LANDING SHUTTER ARE NEVER OPEN TOGETHER")
	mark(7, -1.6, QY0, 2.8, "LIFT DRIVES AND REGEN BRAKE - BUS DUCT FROM THE ENERGY BANK - BRAKING ENERGY GOES BACK")
	mark(8, LIN, -1.2, 1.2, "IN-FEED CRADLE - CART 1 SETS THE PACK ON IT AND TAKES A SPENT FRAME BACK OUT")
	mark(9, LIN, SCY, 3.0, "CHECK POINT - SCANNER ARCH - X-RAY AND FUSING-SAFE CHECK")
	mark(10, 6.95, SCY + 0.75, 0.8, "MISFIRE JETTISON CHUTE - A BAD PACK IS PUSHED OFF DOWN TO THE BLAST SUMP")
	mark(11, _tc_x(), TCY, 0.9, "TRANSFER CAR - RUNS THE CHECKED PACK TO ITS FLOOR LANE")
	mark(12, 3.0, -8.8, 1.6, "MARSHALLING BUFFER - A ROLLER LANE PER AIR FLOOR - PACKS QUEUE IN ORDER - EARTHING REELS")
	mark(13, 3.1, QY0, 3.9, "ORDER BOARD - A ROW PER AIR FLOOR - THE ROW BEING SERVED BLINKS")
	mark(14, shuttle_x(), SHY, 1.3, "LOADER SHUTTLE - TAKES THE LANE-HEAD PACK AND DRIVES IT ONTO THE PLATFORM")
	mark(15, RETX, RSLOT[1], 1.3, "RETURN LANE - SPENT RACKS FROM THE AIR FLOORS ROLL TO THE REFURBISH BENCH")
	mark(16, 4.05, -4.9, 2.6, "REFURBISH ROBOT STRIPS THE FIRED STUBS - THE LANE RUNS EMPTY FRAMES ON TO THE DOOR")
	mark(17, 8.6, -8.4, 3.2, "ARMOURERS BEHIND THE BLAST SCREEN - LIFT CONTROL DESK - KEY INTERLOCK PANEL")
	mark(18, 8.3, QY0, 6.6, "BLOW-OUT VENT PANELS - RELIEF DUCT - DELUGE MAINS AND SPRAY HEADS - FOAM MONITORS")
	mark(19, 9.15, -3.3, 5.8, "VENT HEADER OF THE MAGAZINE CELLS - DOWN INTO A GRATED FLOOR TRENCH - UP INTO THE SHAFT MOUTH")
	mark(20, 6.0, 0.0, 5.0, "LIFT DOOR TO THE STORES HALL - OPEN WHILE CART 1 DELIVERS")
	mark(21, NX0, -7.6, WHM,"ROOF GIRDERS ON THE BAY LINES - SHAFT BAY WEST OF THE BLAST VENT SHAFT - BUFFER AND IN-FEED BAYS")
	mark(22, 2.6, NY1 + 0.25, CUTN, "WALL CUT LOW TO SHOW THE BUFFER BAY - 0.7 M HAZARD-TOPPED FOOTING - DAMPER DECK EDGE ON BEAM AND POSTS")


## Two roller rails (pallet ends) along y at x +- hw, from ya to yb, deck DZ, legs every tile, rollers across.
static func _rlane(pt: Dictionary, x: float, ya: float, yb: float, hw := 0.34, run := false) -> void:
	for e in [-hw, hw]:
		bx(pt, x + e - 0.05, x + e + 0.05, ya, yb, DZ - 0.12, DZ, STEEL_D)
		var ly := ya + 0.2
		while ly < yb:
			bx(pt, x + e - 0.03, x + e + 0.03, ly - 0.03, ly + 0.03, 0.0, DZ - 0.12, GUN)
			ly += 1.0
		var n := int((yb - ya) / 0.12)
		for k in n:
			var y := ya + 0.06 + k * 0.12
			var c := STEEL if run and (k + int(PH * 64.0)) % 3 == 0 else STEEL_L
			ln(pt, Vector3(x + e - 0.05, y, DZ + 0.01), Vector3(x + e + 0.05, y, DZ + 0.01), c)


static func _p_y() -> float:
	return float(trk([[0.56, -1.25], [0.645, SCY], [0.70, SCY], [0.745, TCY]]))


## In-feed: cradle rails from the door (the cart lowers the pack onto them and backs out between them) north to the
## transfer car; scanner arch at y SCY (X-ray and fusing-safe check); a reject pusher (west) and the misfire jettison
## chute (east).
static func _infeed(S: Array) -> void:
	var pt := M.part(S, 1)
	_rlane(pt, LIN, TCY + 0.3, -0.3, 0.38, (PH > 0.56 and PH < 0.645) or (PH > 0.70 and PH < 0.745))
	bx(pt, LIN + 0.5, LIN + 0.75, -0.9, -0.5, 0.0, 0.9, Color8(80, 88, 96))   # in-feed drive and reader post
	bx(pt, LIN + 0.52, LIN + 0.73, -0.49, -0.48, 0.5, 0.75, SCREEN, Vector3(0, 1, 0))
	if PH >= 0.535 and PH < 0.745:
		_pk(S, LIN, _p_y(), DZ, BANDS[1])
	var y := SCY
	for xx in [LIN - 0.55, LIN + 0.55]:
		bx(pt, xx - 0.07, xx + 0.07, y - 0.22, y + 0.22, 0.0, 2.4, WHITE.darkened(0.15))
	bx(pt, LIN - 0.62, LIN + 0.62, y - 0.24, y + 0.24, 2.4, 2.75, WHITE.darkened(0.15))
	haz(pt, Vector3(LIN - 0.62, y + 0.25, 2.6), Vector3(LIN + 0.62, y + 0.25, 2.6), 6, Vector3(0, 1, 0))
	var scan := PH > 0.645 and PH < 0.70
	if scan:
		var sy := y + 0.18 * osc(10.0)
		pg(pt, [Vector3(LIN - 0.47, sy, 0.5), Vector3(LIN + 0.47, sy, 0.5), Vector3(LIN + 0.47, sy, 2.35), Vector3(LIN - 0.47, sy, 2.35)], Color(0.4, 1.0, 0.7, 0.28), Vector3(0, 1, 0))
	bx(pt, LIN + 0.62, LIN + 0.65, y - 0.1, y + 0.1, 1.9, 2.2, Color8(240, 170, 50) if scan else LMP_OK)
	cabinet(pt, LIN + 0.8, LIN + 1.15, y - 0.4, y + 0.4, 1.5, Color8(80, 88, 96))
	bx(pt, LIN - 0.56, LIN - 0.44, y + 0.4, y + 0.8, DZ - 0.1, DZ + 0.5, GUN)   # reject pusher ram (west of the lane)
	bx(pt, LIN - 0.44, LIN - 0.3, y + 0.45, y + 0.75, DZ + 0.05, DZ + 0.45, YEL)
	var jx := 6.95
	var jy := y + 0.75
	bx(pt, jx - 0.38, jx + 0.38, jy - 0.3, jy + 0.3, 0.0, DZ, Color8(110, 60, 48))   # jettison chute collar
	haz(pt, Vector3(jx - 0.38, jy + 0.31, DZ - 0.15), Vector3(jx + 0.38, jy + 0.31, DZ - 0.15), 4, Vector3(0, 1, 0))
	bx(pt, jx - 0.34, jx + 0.34, jy - 0.27, jy + 0.27, DZ, DZ + 0.06, STEEL_D)   # chute lid (flush, pack slides over)


static func _tc_x() -> float:
	return float(trk([[0.745, LIN], [0.82, LANES[1]], [0.87, LANES[1]], [0.95, LIN]]))


## Transfer car on a floor rail along x at y TCY (under the north wall): a roller deck that takes the checked pack off
## the in-feed and runs it to the tail of its floor's buffer lane.
static func _tcar(S: Array) -> void:
	var pt := M.part(S, 1)
	for e in [-0.14, 0.14]:
		bx(pt, LANES[0] - 0.2, LIN + 0.5, TCY + e - 0.03, TCY + e + 0.03, 0.0, 0.06, STEEL_L)
	var x := _tc_x()
	bx(pt, x - 0.45, x + 0.45, TCY - 0.3, TCY + 0.3, 0.06, DZ - 0.08, YEL.darkened(0.1))
	haz(pt, Vector3(x - 0.45, TCY + 0.31, 0.2), Vector3(x + 0.45, TCY + 0.31, 0.2), 6, Vector3(0, 1, 0))
	for e in [-0.3, 0.3]:
		bx(pt, x + e - 0.05, x + e + 0.05, TCY - 0.3, TCY + 0.3, DZ - 0.08, DZ, STEEL_L)
	if PH >= 0.745 and PH < 0.87:
		var py := lerpf(TCY, LSLOT[2], ss(0.82, 0.87, PH))
		_pk(S, x if PH < 0.82 else LANES[1], py, DZ, BANDS[1])


## Marshalling buffer: one roller lane per air floor, fed at the north tail by the transfer car; packs queue in
## floor-order sequence and the head pack (south end) rolls onto the loader shuttle; an earthing reel clipped to each
## lane; the order board (a row per air floor, lit for the floor being served) hangs on the north wall over the tails.
static func _buffer(S: Array) -> void:
	var pt := M.part(S, 1)
	var fill := [[0, 1], [0, 1, 2], [0, 1, 2], [0], [0, 1]]
	for i in 5:
		var x: float = LANES[i]
		_rlane(pt, x, TCY + 0.32, LSLOT[0] + 0.35, 0.3, i == 1 and ((PH > 0.13 and PH < 0.17) or (PH > 0.82 and PH < 0.87)))
		bx(pt, x + 0.36, x + 0.42, LSLOT[0] + 0.25, LSLOT[0] + 0.33, 0.0, 0.9, STEEL_D)   # earthing reel post and reel
		cz(pt, x + 0.39, LSLOT[0] + 0.29, 0.9, 1.0, 0.13, Color8(40, 120, 60), 8)
		ln(pt, Vector3(x + 0.39, LSLOT[0] + 0.29, 0.95), Vector3(x + 0.2, LSLOT[0], DZ + 0.3), Color8(60, 170, 80))
		if i == 1:
			continue
		for j in fill[i]:
			_pk(S, x, LSLOT[j], DZ, BANDS[i])
	var u := ss(0.13, 0.17, PH)
	if PH < 0.13 or PH >= 0.17:
		var n := 2 if (PH >= 0.17 and PH < 0.87) else 3
		for j in n:
			_pk(S, LANES[1], LSLOT[j], DZ, BANDS[1])
	else:
		_pk(S, LANES[1], lerpf(LSLOT[0], SHY, u), DZ, BANDS[1])
		for j in [1, 2]:
			_pk(S, LANES[1], lerpf(LSLOT[j], LSLOT[j - 1], u), DZ, BANDS[1])
	_board(pt)


## Order board on the north wall over the lane tails: five rows (an air floor each, its band colour chip), lamps for
## the packs ordered, the row being served blinks.
static func _board(pt: Dictionary) -> void:
	var y := QY0
	for xx in [1.0, 5.2]:
		bx(pt, xx - 0.05, xx + 0.05, y, y + 0.1, 1.8, 3.7, STEEL_D)   # wall brackets
	bx(pt, 1.0, 5.2, y, y + 0.06, 1.9, 3.6, Color8(30, 34, 36))
	for r in 5:
		var z := 3.35 - r * 0.33
		bx(pt, 1.15, 1.45, y + 0.06, y + 0.07, z, z + 0.2, BANDS[r])
		for k in 8:
			var lit: bool = k < int([2, 3, 3, 1, 2][r])
			var c := LMP_OK if lit else LMP_OFF
			if r == 1 and k < 3 and int(PH * 32.0) % 2 == 0:
				c = Color8(255, 220, 90)
			bx(pt, 1.7 + k * 0.4, 1.95 + k * 0.4, y + 0.06, y + 0.07, z + 0.03, z + 0.17, c)


## Loader shuttle on a floor rail along x at y SHY (the platform's centre line): takes the lane-head pack (the lane
## rolls it on), runs it west to the platform sill and its rollers drive it across onto the platform's roller deck;
## takes the spent rack off east to the return lane. It parks clear of the landing shutter while the platform runs.
static func _shuttle(S: Array) -> void:
	var pt := M.part(S, 1)
	for e in [-0.14, 0.14]:
		bx(pt, PIT[1] + 0.05, RETX + 0.45, SHY + e - 0.03, SHY + e + 0.03, 0.0, 0.06, STEEL_L)
	var x := shuttle_x()
	bx(pt, x - 0.45, x + 0.45, SHY - 0.3, SHY + 0.3, 0.06, DZ - 0.08, ORANGE.darkened(0.15))
	haz(pt, Vector3(x - 0.45, SHY + 0.31, 0.2), Vector3(x + 0.45, SHY + 0.31, 0.2), 6, Vector3(0, 1, 0))
	for k in 7:
		var xx := x - 0.39 + k * 0.13
		ln(pt, Vector3(xx, SHY - 0.28, DZ), Vector3(xx, SHY + 0.28, DZ), STEEL_L)
	bx(pt, x + 0.45, x + 0.56, SHY - 0.07, SHY + 0.07, 0.06, DZ + 0.5, STEEL_D)   # control mast with lidar (east end)
	cz(pt, x + 0.5, SHY, DZ + 0.5, DZ + 0.6, 0.06, HAZ_K, 6)
	if PH < 0.05:
		_rk(S, x, SHY, DZ)
	elif PH < 0.09:
		_rk(S, RETX, lerpf(SHY, RSLOT[0], ss(0.05, 0.09, PH)), DZ)
	elif PH >= 0.17 and PH < 0.23:
		_pk(S, x, SHY, DZ, BANDS[1])
	elif PH >= 0.995:
		_rk(S, x, SHY, DZ)


## Return side: the return lane along x RETX (south of the shuttle rail) carries spent racks south one slot a loop to
## the refurbish bench, where a robot strips the fired stubs off; the empty frame rolls on south, behind the hall wall,
## to the in-feed cradle at the door, and slides across onto it for cart 1 to take out to the frame stack.
static func _returns(S: Array) -> void:
	var pt := M.part(S, 1)
	_rlane(pt, RETX, SHY + 0.35, RSLOT[3] - 0.35, 0.34, PH > 0.10 and PH < 0.16)
	_rlane(pt, RETX, RSLOT[3] + 0.35, -1.45, 0.34, PH > 0.82 and PH < 0.90)
	for e in [-0.15, 0.15]:   # frame transfer rails from the lane foot east to the in-feed cradle (powered rollers)
		bx(pt, RETX + 0.3, LIN - 0.4, -1.25 + e - 0.04, -1.25 + e + 0.04, DZ - 0.12, DZ, STEEL_D)
	bx(pt, RETX - 0.42, RETX + 0.45, RSLOT[3] - 0.35, RSLOT[3] + 0.35, 0.0, DZ, STEEL_D)   # refurbish bench
	haz(pt, Vector3(RETX - 0.42, RSLOT[3] + 0.36, DZ - 0.1), Vector3(RETX + 0.45, RSLOT[3] + 0.36, DZ - 0.1), 6, Vector3(0, 1, 0))
	var u := ss(0.10, 0.16, PH)
	if PH < 0.10:
		for j in [1, 2]:
			_rk(S, RETX, RSLOT[j], DZ)
		if PH >= 0.09:
			_rk(S, RETX, RSLOT[0], DZ)
	else:
		for j in [0, 1, 2]:
			if j == 2 and PH >= 0.82:
				continue   # this frame is on its way to the door now
			_rk(S, RETX, lerpf(RSLOT[j], RSLOT[j + 1], u), DZ, not (j == 2 and PH > 0.5))
	if PH >= 0.82 and PH < 0.90:   # the stripped frame rides south to the door, waits, slides onto the cradle .57-.59
		STF._frame(pt, RETX, lerpf(RSLOT[3], -1.25, ss(0.82, 0.90, PH)), DZ)
	elif PH >= 0.90 or PH < 0.57:
		STF._frame(pt, RETX, -1.25, DZ)
	elif PH < 0.59:
		STF._frame(pt, lerpf(RETX, LIN, ss(0.57, 0.59, PH)), -1.25, DZ)
	var work := PH > 0.18 and PH < 0.80
	var yaw := 0.45 + (0.5 * osc(6.0) if work else 0.0)
	robot2(pt, 4.05, -4.9, yaw, 2.2, -0.3 if work and int(PH * 24.0) % 2 == 0 else 0.2)
	bx(pt, 3.45, 3.8, -5.75, -5.4, 0.0, 0.5, Color8(70, 76, 72))   # bin of stripped stubs


## Lift drive (inverter cabinets for the stator sections) and regenerative brake (choppers and a resistor bank whose
## louvres glow on a run) on the north wall of the shaft bay, fed by the bus duct from the stores floor's energy bank:
## it comes through the rock rim at the in-feed bay's south-west corner, runs up its west wall, along the girder and
## the north wall; braking energy goes back to the bank. A cable tray carries the stator feeds to the headframe.
static func _drives(S: Array) -> void:
	var pt := M.part(S, 1)
	var run := lift_runs()
	for i in 4:
		var x0 := -2.85 + i * 0.6
		cabinet(pt, x0, x0 + 0.55, QY0, QY0 + 0.55, 2.3, Color8(80, 88, 96), SCREEN if run else SCREEN.darkened(0.5))
	for i in 2:
		var x0 := -0.4 + i * 0.36
		bx(pt, x0, x0 + 0.32, QY0, QY0 + 0.55, 0.0, 2.3, Color8(150, 96, 52))   # brake choppers
		bx(pt, x0 + 0.06, x0 + 0.26, QY0 + 0.56, QY0 + 0.57, 1.6, 2.0, LMP_OK if run else LMP_OFF)
	bx(pt, -2.85, 0.3, QY0, QY0 + 0.5, 2.3, 2.8, STEEL_D)   # brake resistor bank
	for k in 12:
		ln(pt, Vector3(-2.7 + k * 0.25, QY0 + 0.51, 2.4), Vector3(-2.7 + k * 0.25, QY0 + 0.51, 2.7), Color8(190, 70, 40) if run else HAZ_K, Vector3(0, 1, 0))
	var dc := Color8(140, 86, 56).darkened(0.35)   # bus duct (copper, as on the stores floor)
	bx(pt, QX0, QX0 + 0.3, QY0 + 0.3, NY1 - 0.3, 5.0, 5.3, dc)   # along the girder on hangers
	bx(pt, QX0 - 0.4, QX0 + 0.3, NY1 - 0.3, NY1, 5.0, 5.3, dc)    # fl-stores-5: elbow kept low (the header no longer crosses)
	bx(pt, QX0 - 0.4, QX0 - 0.1, NY1, VHY0 - 0.2, 5.0, 5.3, dc)   # over the cut wall to the rock rim
	bx(pt, QX0 - 0.4, QX0 - 0.1, VHY1 + 0.2, QY1, 5.0, 5.3, dc)
	for yh in [VHY0 - 0.2, VHY1 + 0.1]:   # a short hump over the vent header riser, resting on its top
		bx(pt, QX0 - 0.4, QX0 - 0.1, yh, yh + 0.1, 5.0, 5.9, dc)
	bx(pt, QX0 - 0.4, QX0 - 0.1, VHY0 - 0.2, VHY1 + 0.2, 5.6, 5.9, dc)
	for yy in [-4.2, -2.4, -1.35]:   # posts set in the wall footing carry it
		bx(pt, QX0 - 0.35, QX0 - 0.15, yy - 0.08, yy + 0.08, CUTN if yy < NY1 + 0.5 else CUTZ, 5.0, STEEL_D)
	bx(pt, -2.85, QX0 + 0.3, QY0, QY0 + 0.3, 5.0, 5.3, dc)
	bx(pt, -2.85, -2.55, QY0, QY0 + 0.3, 2.8, 5.0, dc)
	for k in 6:   # hangers to the girder
		var hy := -10.2 + k * 1.1
		bx(pt, QX0 + 0.1, QX0 + 0.14, hy, hy + 0.06, 5.3, WHM - 0.34, YEL)
	bx(pt, PCX - 0.15, PCX + 0.15, QY0 + 0.55, HF[2] - 0.12, 5.0, 5.08, STEEL_D)   # stator cable tray to the headframe
	for k in 3:
		bx(pt, PCX - 0.13, PCX + 0.13, QY0 + 0.7 + k * 0.6, QY0 + 0.75 + k * 0.6, 5.08, 5.12, Color8(40, 40, 40))


## The armourers' booth behind a blast screen (thick glass in a steel frame) on the west side of the in-feed bay,
## looking west over the check point and the buffer to the shaft: the lift control desk with the interlock key panel,
## the station supervisor and an armourer.
static func _booth(S: Array) -> void:
	var pt := M.part(S, 1)
	var bx0 := 7.6
	bx(pt, bx0, bx0 + 0.3, -9.9, -7.1, 0.0, 1.0, STEEL_D)
	pg(pt, [Vector3(bx0 + 0.3, -9.9, 1.0), Vector3(bx0 + 0.3, -7.1, 1.0), Vector3(bx0 + 0.3, -7.1, 2.8), Vector3(bx0 + 0.3, -9.9, 2.8)], Color(0.45, 0.7, 0.8, 0.45), Vector3(1, 0, 0))
	for yy in [-9.9, -8.5, -7.1]:
		bx(pt, bx0, bx0 + 0.3, yy - 0.08, yy + 0.08, 0.0, 3.0, STEEL_D)
	bx(pt, bx0, bx0 + 0.3, -9.9, -7.1, 2.8, 3.0, STEEL_D)
	bx(pt, bx0, 9.8, -10.2, -9.9, 0.0, 3.0, STEEL_D)   # booth side wall (north), door at its east end
	bx(pt, bx0 + 0.35, bx0 + 0.8, -9.6, -7.6, 0.0, 0.9, Color8(70, 76, 82))   # desk under the screen
	for i in 3:
		bx(pt, bx0 + 0.75, bx0 + 0.8, -9.4 + i * 0.6, -8.95 + i * 0.6, 0.9, 1.4, SCREEN.darkened(0.1 * i))
	bx(pt, bx0 + 0.7, bx0 + 0.75, -7.95, -7.75, 1.0, 1.25, LMP_ST if roof_open() > 0.02 else LMP_OK)
	bx(pt, bx0 + 0.7, bx0 + 0.75, -8.25, -8.05, 1.0, 1.25, LMP_ST if shutter_open() < 0.98 else LMP_OK)
	fig(S, WORKER, bx0 + 1.1, -8.6, face_k(PI), "act_0")
	fig(S, WORKER, bx0 + 1.6, -9.4, face_k(PI), "idle")


## Ordnance safety: blow-out panels high on the north wall venting into a relief duct, the deluge main and spray heads
## over the station, foam monitors, hazard beacons on the headframe that turn while the lift runs, the interlock lamp
## post (upper lamp the roof hatch, lower the landing shutter: red while open; never both red).
static func _safety(S: Array) -> void:
	var pt := M.part(S, 1)
	for k in 3:
		var x := 6.6 + k * 1.2
		bx(pt, x, x + 1.0, QY0, QY0 + 0.06, 4.4, 6.6, Color8(180, 70, 56))
		bx(pt, x + 0.08, x + 0.92, QY0 + 0.06, QY0 + 0.09, 4.5, 6.5, Color8(170, 172, 164))
	bx(pt, 6.4, 10.2, QY0, QY0 + 0.3, 6.7, 7.1, DUCT)   # relief duct over the panels
	var fm := FOAMC
	beam(pt, Vector3(-2.5, QY0 + 0.4, 6.4), Vector3(QX1 - 0.3, QY0 + 0.4, 6.4), 0.18, 0.18, fm)
	beam(pt, Vector3(2.55, QY0 + 0.4, 6.4), Vector3(2.55, -5.0, 6.4), 0.18, 0.18, fm)
	for k in 8:   # spray heads hanging from the north main and its branch over the buffer
		cz(pt, -2.0 + k * 1.6, QY0 + 0.4, 6.05, 6.3, 0.08, STEEL_L, 6, 0.13)
	for k in 6:
		cz(pt, 2.55, -9.6 + k * 0.9, 6.05, 6.3, 0.08, STEEL_L, 6, 0.13)
	for yy in [-9.2, -7.4, -5.4]:   # fl-stores-4: the branch hangs from cross ties between the bay girders (no roof)
		bx(pt, NX0 + 0.12, QX0 - 0.12, yy - 0.04, yy + 0.04, WHM - 0.4, WHM - 0.34, STEEL_D)
		bx(pt, 2.53, 2.57, yy - 0.02, yy + 0.02, 6.49, WHM - 0.4, YEL)
	for p in [Vector2(7.2, -5.6), Vector2(-1.0, -3.4)]:
		cz(pt, p.x, p.y, 0.0, 1.3, 0.12, fm, 8)
		rod(pt, Vector3(p.x, p.y, 1.35), Vector3(p.x - 0.35, p.y - 0.3, 1.6), 0.07, fm)
		bx(pt, p.x - 0.15, p.x + 0.15, p.y - 0.15, p.y + 0.15, 0.0, 0.15, STEEL_D)
	var on := lift_runs()
	for p in [Vector2(HF[0], HF[3] + 0.25), Vector2(HF[1], HF[3] + 0.25)]:
		beacon(pt, p.x, p.y, 3.2, on)
	var ix := 0.65
	var iy := -8.5
	bx(pt, ix - 0.05, ix + 0.05, iy - 0.05, iy + 0.05, 0.0, 2.6, STEEL_D)
	bx(pt, ix - 0.1, ix + 0.1, iy - 0.1, iy + 0.1, 2.9, 3.15, LMP_ST if roof_open() > 0.02 else LMP_OK)
	bx(pt, ix - 0.1, ix + 0.1, iy - 0.1, iy + 0.1, 2.6, 2.85, LMP_ST if shutter_open() > 0.02 else LMP_OK)


## The stores floor's vent header crosses the in-feed bay's south end in its armoured duct on saddles (from the blast
## vent shaft through the rock to the west); cell A's outlet comes through the rock rim from the hall wall and drops in.
static func _vhead(S: Array) -> void:
	var pt := M.part(S, 1)
	var t0 := VHY0 - 0.1   # fl-stores-5: the header no longer crosses the bay overhead (it hid the refurbish robot and the
	var t1 := VHY1 + 0.1   # return lane): from the east wall it drops down a riser into a grated floor trench, runs west
	var rx0 := 8.85        # under the lanes and rises in the west wall footing into the vent shaft's header mouth
	var rx1 := 9.45
	bx(pt, rx1, QX1, VHY0, VHY1, 3.0, 5.6, DUCT)   # from the east wall (the header behind it) at its own height
	bx(pt, 10.0, 10.12, t0 + 0.05, t1 - 0.05, 0.0, 3.0, STEEL_D)   # saddle
	bx(pt, 10.0, 10.1, t0 + 0.05, t1 - 0.05, 2.9, 5.7, STEEL_D)    # flange
	bx(pt, rx0, rx1, VHY0 - 0.05, VHY1 + 0.05, VTZ, 5.6, DUCT.darkened(0.06))   # riser down into the trench
	for z in [0.9, 3.4]:
		bx(pt, rx0 - 0.04, rx1 + 0.04, VHY0 - 0.09, VHY1 + 0.09, z, z + 0.1, STEEL_D)
	bx(pt, QX0, rx1 + 0.05, t0, t1, -1.7, -1.6, Color8(40, 42, 44), Vector3.ZERO, {"edge": false})   # trench floor
	bx(pt, QX0, rx1 + 0.05, t0 - 0.05, t0, -1.6, 0.0, LINING.darkened(0.45), Vector3.ZERO, {"edge": false})
	bx(pt, rx1, rx1 + 0.05, t0, t1, -1.6, 0.0, LINING.darkened(0.45), Vector3.ZERO, {"edge": false})
	bx(pt, QX0 - 0.5, rx0, VHY0, VHY1, VTZ, -0.45, DUCT)   # the header in the trench
	for x in [5.6, 7.0, 8.2]:
		bx(pt, x, x + 0.12, t0 + 0.02, t1 - 0.02, -1.6, VTZ, STEEL_D)     # saddle
		bx(pt, x, x + 0.1, VHY0 - 0.04, VHY1 + 0.04, VTZ - 0.04, -0.41, STEEL_D)   # flange
	var gx := QX0 + 0.12
	while gx < rx0 - 0.05:   # grating bars over the trench (the duct shows between them)
		bx(pt, gx, gx + 0.05, t0, t1, -0.06, 0.0, STEEL_D)
		gx += 0.2
	for e in [[t0, t0 + 0.04], [t1 - 0.04, t1]]:
		bx(pt, QX0, rx0, e[0], e[1], -0.06, 0.0, YEL)   # grating frame angles
	bx(pt, QX0 - 0.5, QX0, VHY0, VHY1, VTZ, 5.6, DUCT)   # riser in the west footing up into the header mouth
	bx(pt, QX0 - 0.54, QX0 + 0.04, VHY0 - 0.04, VHY1 + 0.04, CUTZ - 0.05, CUTZ + 0.05, STEEL_D)
	bx(pt, QX0 - 0.5, QX0 - 0.42, VHY0 - 0.05, VHY1 + 0.05, 2.9, 5.7, STEEL_D)   # flange at the mouth
	for i in 3:
		var xc: float = STF._xc(i)
		bx(pt, xc - 0.3, xc + 0.3, -3.3, QY1, 6.0, 6.7, DUCT.lightened(0.1))
		bx(pt, xc - 0.3, xc + 0.3, -3.4, -3.0, 5.6, 6.0, DUCT.lightened(0.1))
		bx(pt, xc - 0.33, xc + 0.33, -2.2, -2.1, 5.95, 6.75, STEEL_D)


static func _seg_lines(pt: Dictionary, segs: Array, c: Color) -> void:
	for s in segs:
		ln(pt, Vector3(s[0].x, s[0].y, 0.02), Vector3(s[1].x, s[1].y, 0.02), c)


static func _marks(S: Array) -> void:
	var pt := M.part(S, 0)
	var c := Color8(80, 84, 80)
	for k in range(-2, 11):   # floor joints, tile grid, each bay
		var x := float(k)
		if x > NX0 and x < QX0:
			ln(pt, Vector3(x, QY0, 0.01), Vector3(x, NY1, 0.01), c)
		elif x < NX0:
			ln(pt, Vector3(x, QY0, 0.01), Vector3(x, PIT[2] - 0.25, 0.01), c)
			ln(pt, Vector3(x, PIT[3] + 0.25, 0.01), Vector3(x, QY1, 0.01), c)
		elif x > QX0:
			ln(pt, Vector3(x, QY0, 0.01), Vector3(x, QY1, 0.01), c)
	for k in range(-10, -1):
		var y := float(k)
		var xa := WX0 if (y > NY1 or y < PIT[2] - 0.25) else WX0
		ln(pt, Vector3(xa, y, 0.01), Vector3(PIT[0] - 0.25, y, 0.01), c)
		if y < NY1:
			ln(pt, Vector3(PIT[1] + 0.25, y, 0.01), Vector3(QX1, y, 0.01), c)
		else:
			ln(pt, Vector3(PIT[1] + 0.25, y, 0.01), Vector3(NX0, y, 0.01), c)
			ln(pt, Vector3(QX0, y, 0.01), Vector3(QX1, y, 0.01), c)
	var p := Color(0.86, 0.68, 0.24, 0.9)
	_seg_lines(pt, rect_segs(HF[0] - 0.2, HF[2] - 0.2, HF[1] + 0.2, HF[3] + 0.2, p), p)   # shaft keep-out line
	_seg_lines(pt, rect_segs(LIN - 0.6, TCY + 0.3, LIN + 0.6, -1.0, p, 0.25), p)            # in-feed lane
	var g := Color(0.42, 0.72, 0.5, 0.9)
	_seg_lines(pt, rect_segs(-2.8, -4.4, 0.3, -3.0, g, 0.3), g)                               # walkway in the shaft bay
	var pts := [Vector2(0.65, -9.8), Vector2(-2.55, -9.8), Vector2(-2.55, -9.55), Vector2(0.65, -9.55), Vector2(0.65, -9.8)]   # fl-stores-4: north of the lamp post, so the walker never reads as standing on it
	walk(S, WORKER, pts, float(trk([[0.0, 0.0], [1.0, 1.0]], true)))
	fig(S, WORKER, -1.8, -3.8, face_k(-PI * 0.5), "idle")   # shaft bay checker watching the platform
