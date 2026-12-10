extends "res://tools/art/g13_floor_gryphon.gd"
## G13 air wing: the GRYPHON STORAGE HANGAR, drawn ATTACHED to the live Gryphon floor (owner 2026-12-08: "every
## attached room must be seen ATTACHED to the LIVE main floor in the same picture, at its real door position").
## fl-gryphon-5 (owner 2026-12-09): the garage is set back so the weapons lift room fits behind door [5, 7]. A taxi
## tunnel 12.8 m wide x 19 m (x 9.8-13.0, y -4.75-0) runs from the roll-up blast door (x 10-13) to the garage
## (x -0.2-13.0, y -14.6 to -4.75, 53 x 39 m). The camera frame (screen x = 900 + 32(x - y)) stops anything at
## x - y > 27.6, so the garage cannot go further east; it goes north instead. Six bays at 8.8 m, tails to the back
## wall, wings swept to 7.9 m; a lane at y -7.9; a turntable at the tunnel head; a wash and inspection arch. The floor runs live: deck story (main loop) and the production line (the
## build script's line), whose output is towed in through the door.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=gryphon_hangar --frames=0-47 --out=<abs dir>
##
## ---- LOOP (96 frames = two 48-frame cycles; PH below is the phase in a cycle). One in, one out, per cycle;
## bays 5 and 4 take turns (BAYP, _bay); the turntable is at the tunnel head (11.5, -6.65). By age u:
##  u .06-.93 line station 3 tests | .93-1.00 line tug pulls it west | 1.00-1.05 pivots on the apron | 1.05-1.17
##  pushed tail first through the roll door and up the TUNNEL onto the turntable | line tug backs out 1.17-1.25 |
##  turntable turns it west 1.185-1.22 | tug 2 tows it to the bay mouth 1.25-1.30, pivots it 1.30-1.34, pushes it
##  tail first into the bay 1.34-1.41 | chargers couple 1.42 | stored | 1.97-2.03 tug 1 draws it out | pivots west
##  2.03-2.07 | to the wash arch 2.07-2.15 | washed and inspected 2.18-2.38 | pushed east onto the turntable 2.45-2.53
##  | turned to face the tunnel 2.53-2.56 | the floor tug tows it down the TUNNEL to the deck .57-.76 (main loop).
##  Roll door: shut .25-.29, open .44-.49. Bays 1-4 and 6 hold Gryphons on charge the whole loop.
## ---------------------------------------------------------------------------------------------------------
const BS = preload("res://tools/art/g13_floor_gryphon_build.gd")
const GX0 := -0.2
const GX1 := 13.0
const GY0 := -14.6
const GY1 := -4.75
const TNX := [9.8, 13.0]              # taxi tunnel walls (x); it runs y -4.75 .. 0 (the roll door)
const TT := Vector2(11.5, -6.65)      # turntable at the tunnel head: a turning Gryphon (r 2.35 tiles) clears bay 6
                                      # nose by 2 m, the lift room by 2.6 m and sweeps the bulge x 13-13.9
const LANE := -7.9
const BYC := -11.85                   # bay centre y (fin 0.05 tile off the back wall)
const BXS := [0.9, 3.1, 5.3, 7.5, 9.7, 11.9]
const A := 4                          # bay 5 (bays 5 and 4 take turns: BAYP)
const BAYP := [4, 3]                  # the two working bays, alternate cycles
static var CYC := 0                   # which of the two cycles of the 96-frame loop (set by _cin)
static var _PHS := 0.0
const WASH := Vector2(2.6, -7.9)      # wash and inspection arch
const P1 := Vector2(4.1, -5.45)       # tug 1 park
const P2 := Vector2(5.2, -5.45)       # tug 2 park
const F_PULL := [Vector2(17.2, 7.0), Vector2(13.6, 7.0), Vector2(11.5, 4.9)]
static var TW_H := 7.35               # tunnel west wall height (the lift view cuts it low to show the lift room)


static func spec() -> Dictionary:
	ATT = true
	HP_Y0 = TT.y
	HP_X = TT.x
	HDOOR_FN = _gdoor
	LINE_FN = BS._line_build
	var s := _main_spec()
	s.name = "UA-02 GRYPHON FLOOR WITH ITS STORAGE HANGAR"
	s.file = "floor_gryphon_hangar"
	s.frames = 96
	s.key = 12
	s.sub = "SIX-BAY GARAGE UP A TAXI TUNNEL FROM THE ROLL-UP DOOR - FLOOR AND LINE LIVE - 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	var tb: Array = s.tubes
	tb[1] = {"kind": "shaft", "axis": "n", "rect": [GX0, GX1, GY0, GY1], "gate": [], "deep": false,
		"build": _g_build, "cross": _g_cross}
	tunnel_tubes(tb)
	var hall: Callable = s.hall
	s.hall = func(S: Array) -> void:
		hall.call(S)
		_g_open(S)
		_g_labels()
	_two_cycles(s)
	s.closeups = [
		{"at": [5.5, -11.0, 2.5], "size": [430, 260], "frame": 15, "title": "SIX BAYS - WINGS SWEPT - GROUND POWER AND BATTERY REELS COUPLED"},
		{"at": [2.8, -7.6, 2.5], "size": [430, 260], "frame": 13, "title": "WASH AND INSPECTION ARCH - EACH GRYPHON CHECKED BEFORE IT GOES OUT"},
		{"at": [11.3, -5.6, 2.0], "size": [430, 260], "frame": 26, "title": "TURNTABLE AT THE TUNNEL HEAD - TURNED TO FACE THE TUNNEL - THE FLOOR TUG TAKES IT"},
		{"at": [11.5, 0.5, 2.0], "size": [430, 260], "frame": 5, "title": "THE NEW GRYPHON PUSHED TAIL FIRST THROUGH THE ROLL DOOR INTO THE TAXI TUNNEL"},
	]
	s.strip_at = [8.0, -6.0, 2.0]
	s.strip = [
		{"frame": 1, "text": "THE NEXT GRYPHON IS DRAWN OUT OF BAY 5 BY ITS TUG", "at": [8.5, -9.0, 2.0]},
		{"frame": 6, "text": "THE NEW ONE FROM THE LINE GOES UP THE TAXI TUNNEL TAIL FIRST", "at": [11.5, -2.5, 2.0]},
		{"frame": 15, "text": "TURNED ON THE TURNTABLE - PUSHED TAIL FIRST INTO BAY 4 - THE OTHER IS WASHED", "at": [6.0, -8.5, 2.0]},
		{"frame": 26, "text": "INSPECTED - TURNED TO FACE THE TUNNEL - THE FLOOR TUG COMES UP FOR IT", "at": [11.0, -5.5, 2.0]},
		{"frame": 31, "text": "TOWED DOWN THE TAXI TUNNEL TO THE DECK - BAY 5 STANDS EMPTY - BAY 4 CHARGING", "at": [11.0, -1.5, 2.0]},
		{"frame": 49, "text": "NEXT PASS - THE GRYPHON STOWED IN BAY 4 IS DRAWN OUT IN ITS TURN", "at": [7.5, -9.0, 2.0]},
		{"frame": 63, "text": "THE NEXT NEW ONE IS PUSHED INTO THE EMPTY BAY 5 - CHARGERS COUPLE", "at": [8.5, -9.0, 2.0]},
		{"frame": 79, "text": "DOWN THE TUNNEL TO THE DECK - BAY 4 STANDS EMPTY - THE TWO BAYS TAKE TURNS", "at": [11.0, -1.5, 2.0]},
	]
	return s


static func _gdoor(ph: float) -> float:
	return float(trk([[0.25, 1.0], [0.29, 0.0], [0.44, 0.0], [0.49, 1.0]], false, ph))


## The taxi tunnel and the turntable bulge: open rock (ramp tubes draw no walls; _g_build draws them).
static func tunnel_tubes(tb: Array) -> void:
	tb.append({"kind": "ramp", "axis": "n", "rect": [TNX[0], TNX[1], GY1, 0.0], "gate": [10, 13]})
	tb.append({"kind": "ramp", "axis": "n", "rect": [GX1, 14.0, -8.0, -5.0], "gate": []})


# ================================================================== motion by airframe age u (see the table)
static func _ac(u: float) -> Dictionary:
	if u < 0.06 or u >= 2.56:
		return {}
	var p := Vector2(17.2, 7.0)
	var yaw := PI
	var z := 0.0
	var bx_a: float = BXS[_bay(u)]
	if u < 0.93:
		z = lerpf(0.55, 0.0, ss(0.06, 0.09, u))
	elif u < 1.0:
		var t := float(trk([[0.93, 0.0], [0.94, 0.05], [0.99, 0.95], [1.0, 1.0]], true, u))
		p = along(F_PULL, t).p
		yaw = lerpf(PI, PI * 1.25, clampf((t - 0.55) / 0.45, 0.0, 1.0))
	elif u < 1.05:
		p = F_PULL[2]
		yaw = lerpf(PI * 1.25, PI * 0.5, ss(1.0, 1.05, u))
	elif u < 1.17:   # up the taxi tunnel, tail first
		p = Vector2(TT.x, lerpf(4.9, TT.y, float(trk([[1.05, 0.0], [1.06, 0.04], [1.16, 0.96], [1.17, 1.0]], true, u))))
		yaw = PI * 0.5
	elif u < 1.25:
		p = TT
		yaw = lerpf(PI * 0.5, PI, ss(1.185, 1.22, u))
	elif u < 1.30:
		p = TT.lerp(Vector2(bx_a, LANE), ss(1.25, 1.30, u))
	elif u < 1.34:
		p = Vector2(bx_a, LANE)
		yaw = lerpf(PI, PI * 0.5, ss(1.30, 1.34, u))
	elif u < 1.97:
		p = Vector2(bx_a, lerpf(LANE, BYC, ss(1.34, 1.41, u)))
		yaw = PI * 0.5
	elif u < 2.07:
		p = Vector2(bx_a, lerpf(BYC, LANE, ss(1.97, 2.03, u)))
		yaw = lerpf(PI * 0.5, PI, ss(2.03, 2.07, u))
	elif u < 2.40:
		p = Vector2(lerpf(bx_a, WASH.x, ss(2.07, 2.15, u)), LANE)
	elif u < 2.53:
		p = Vector2(WASH.x, LANE).lerp(TT, ss(2.45, 2.53, u))
	else:
		p = TT
		yaw = lerpf(PI, PI * 0.5, ss(2.53, 2.56, u))
	return {"p": p, "yaw": yaw, "z": z, "u": u}


static func _nose_tug(f: Dictionary) -> Dictionary:
	var fy := float(f.yaw)
	return {"p": (f.p as Vector2) + Vector2(cos(fy), sin(fy)) * 2.6, "yaw": fy + PI, "on": true}


## A tug driving a path (reversing along the first leg when rev): its pose.
static func _drive(pts: Array, t: float, rev := false) -> Dictionary:
	var q := along(pts, t)
	var yaw := float(q.yaw)
	if rev and t * plen(pts) < plen(pts, 1):
		yaw += PI
	return {"p": q.p, "yaw": yaw, "on": false}


static func _lt() -> Dictionary:   # line tug (the build line's), brings the new Gryphon in
	for u: float in [PH, PH + 1.0]:
		if u >= 0.88 and u < 0.93:
			return _drive(BS.LT_IN, ss(0.88, 0.93, u))
		if u >= 0.93 and u < 1.17:
			return _nose_tug(_ac(u))
		if u >= 1.17 and u < 1.25:   # backs down the tunnel
			return {"p": Vector2(TT.x, lerpf(TT.y + 2.6, 1.5, ss(1.17, 1.25, u))), "yaw": -PI * 0.5, "on": false}
		if u >= 1.25 and u < 1.30:
			return _drive([Vector2(TT.x, 1.5), Vector2(13.0, 3.2), BS.LT_PARK], ss(1.25, 1.30, u))
	return {"p": BS.LT_PARK, "yaw": PI * 0.25, "on": false}


static func _gt2() -> Dictionary:   # garage tug 2: turntable -> bay 5
	var u := PH + 1.0
	if u >= 1.20 and u < 1.25:
		return _drive([P2, Vector2(TT.x - 2.6, -5.6), Vector2(TT.x - 2.6, TT.y)], ss(1.20, 1.25, u))
	if u >= 1.25 and u < 1.41:
		return _nose_tug(_ac(u))
	var bq: float = BXS[_bay(u)]
	if u >= 1.41 and u < 1.46:
		return _drive([Vector2(bq, BYC + 2.6), Vector2(bq, -5.6), P2], ss(1.41, 1.46, u), true)
	return {"p": P2, "yaw": PI * 0.9, "on": false}


static func _gt1() -> Dictionary:   # garage tug 1: bay 5 -> wash arch -> turntable
	for u: float in [PH + 1.0, PH + 2.0]:
		var bq: float = BXS[_bay(u)]
		if u >= 1.92 and u < 1.97:
			return _drive([P1, Vector2(bq, -5.6), Vector2(bq, BYC + 2.6)], ss(1.92, 1.97, u))
		if u >= 1.97 and u < 2.53:
			return _nose_tug(_ac(u))
		if u >= 2.53 and u < 2.57:
			return _drive([Vector2(TT.x - 2.6, TT.y), Vector2(6.0, -5.6), P1], ss(2.53, 2.57, u), true)
	return {"p": P1, "yaw": -PI * 0.4, "on": false}


# ================================================================== drawing
static func _stored(S: Array, x: float, y: float) -> void:
	plane(S, GR, _cold(), x, y, 0.0, PI * 0.5)


## Ground power and battery-conditioning reel beside bay x (under the swept wing), its lines to the side port.
static func _pedestal(pt: Dictionary, bxx: float, ext: float) -> void:
	var x := bxx + 1.15
	var y := BYC + 0.75
	cabinet(pt, x - 0.12, x + 0.12, y - 0.16, y + 0.16, 1.3, Color8(60, 80, 110), Color8(120, 180, 240))
	cz(pt, x, y, 1.3, 1.55, 0.2, YEL, 12)
	var a := Vector3(x - 0.1, y, 1.4)
	var port := Vector3(bxx + 0.6, BYC + 0.5, 1.5)
	if ext < 0.02:
		return
	var tip := a.lerp(port, ext)
	var mid := (a + tip) * 0.5 - Vector3(0, 0, 0.5 * ext)
	rod(pt, a, mid, 0.05, HAZ_K)
	rod(pt, mid, tip, 0.05, HAZ_K)
	rod(pt, a + Vector3(0, 0.05, 0.12), mid + Vector3(0, 0.05, 0.1), 0.03, BLUE)
	rod(pt, mid + Vector3(0, 0.05, 0.1), tip + Vector3(0, 0.05, 0.12), 0.03, BLUE)
	if ext > 0.95:
		glow(pt, port, 0.3, Color(0.5, 0.75, 1.0, 0.35 + 0.15 * osc(8.0, bxx * 0.1)))


## Reel extension at bay j: coupled while an airframe stands in it (age 1.37-1.97 of the one that bay holds).
static func _bay_ext(j: int) -> float:
	var e := 0.0
	for u: float in [PH, PH + 1.0, PH + 2.0]:
		if _bay(u) == j:
			e = maxf(e, ss(1.42, 1.45, u) - ss(1.94, 1.97, u))
	return e


## The bay an airframe of age u uses: born in cycle CYC - floor(u), it takes BAYP[born mod 2] (in at 1.29, out 1.97).
static func _bay(u: float) -> int:
	return int(BAYP[posmod(CYC - int(floor(u)), 2)])


## Things wholly inside the garage: floor, paint, the five bays that hold the whole loop, reels, arch, gauge, foam.
static func _g_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	bx(pt, GX0, GX1, GY0, GY1, -0.3, 0.0, CONC_FLOOR, Vector3.ZERO, {"edge": false})
	for i in BXS.size():
		var x: float = BXS[i]
		var r := [x - 1.1, x + 1.1, BYC - 2.7, BYC + 2.55]
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[1], r[3], r[0], r[3]], [r[0], r[3], r[0], r[2]]]:
			ln(pt, Vector3(e[0], e[1], 0.01), Vector3(e[2], e[3], 0.01), YEL, Vector3(0, 0, 1))
		haz(pt, Vector3(x - 0.5, BYC + 2.55, 0.02), Vector3(x + 0.5, BYC + 2.55, 0.02), 4, Vector3(0, 0, 1))
		mark_floor(pt, x, BYC + 2.2, i + 1)
	for k in 12:   # lane centreline, bays to the turntable
		var x0 := 0.3 + k * 0.9
		ln(pt, Vector3(x0, LANE, 0.01), Vector3(x0 + 0.45, LANE, 0.01), WHITE, Vector3(0, 0, 1))
	cz(pt, TT.x, TT.y, -0.05, 0.04, 2.0, STEEL_D, 24)   # turntable
	cz(pt, TT.x, TT.y, 0.04, 0.06, 1.9, Color8(70, 74, 76), 24)
	var tp := M.part(S, 1)
	for i in BXS.size():
		_pedestal(tp, BXS[i], 1.0 if not BAYP.has(i) else _bay_ext(i))
		if not BAYP.has(i):
			_stored(S, BXS[i], BYC)
	for x: float in [2.0, 4.2, 6.4, 8.6, 10.8]:   # foam monitors on the back wall, ring main
		cz(pt, x, GY0 + 0.15, 6.0, 6.5, 0.12, RED, 8)
	ln(pt, Vector3(GX0 + 0.3, GY0 + 0.05, 6.8), Vector3(GX1 - 0.3, GY0 + 0.05, 6.8), RED, Vector3(0, 1, 0))
	platform(tp, 0.0, 0.8, -5.6, -5.15, 2.2)   # maintenance stand
	bx(tp, 1.2, 1.8, -5.6, -5.2, 0.2, 0.9, Color8(70, 90, 70))   # pod and gun-belt top-up cart
	bx(tp, 1.25, 1.75, -5.55, -5.25, 0.9, 1.3, OLIVE)
	cz(tp, 1.35, -5.4, 0.0, 0.2, 0.08, HAZ_K, 8)
	cz(tp, 1.65, -5.4, 0.0, 0.2, 0.08, HAZ_K, 8)
	for x: float in [TNX[0] + 0.15, TNX[1] - 0.15]:   # wing-sweep gauge posts at the tunnel head
		bx(tp, x - 0.08, x + 0.08, -4.1, -3.9, 0.0, 7.0, YEL)
		haz(tp, Vector3(x - 0.08, -3.9, 0.5), Vector3(x - 0.08, -3.9, 6.5), 12, Vector3(0, 1, 0))
	bx(tp, TNX[0] + 0.05, TNX[1] - 0.05, -4.08, -3.92, 6.85, 7.05, STEEL_D)
	for s: float in [-1.0, 1.0]:   # wash and inspection arch over the lane
		bx(tp, WASH.x - 0.12, WASH.x + 0.12, LANE + s * 1.3 - 0.1, LANE + s * 1.3 + 0.1, 0.0, 7.2, STEEL)
	bx(tp, WASH.x - 0.12, WASH.x + 0.12, LANE - 1.4, LANE + 1.4, 7.2, 7.5, STEEL_D)
	_tunnel(pt, tp)
	_g_crew(S)


## Taxi tunnel: floor, west wall with lamps and the fire main, kerbs, centreline; the turntable bulge floor.
static func _tunnel(pt: Dictionary, tp: Dictionary) -> void:
	bx(pt, TNX[0], TNX[1], GY1 - 0.05, 0.0, -0.3, 0.0, CONC_FLOOR, Vector3.ZERO, {"edge": false})
	bx(pt, GX1 - 0.05, 14.0, -8.0, -5.0, -0.3, 0.0, CONC_FLOOR, Vector3.ZERO, {"edge": false})
	bx(pt, TNX[0] - 0.3, TNX[0], GY1, 0.0, 0.0, TW_H, LINING, Vector3.ZERO, {"edge": false})
	for k in 8:
		var y := -0.4 - k * 0.55
		ln(pt, Vector3(TT.x, y, 0.01), Vector3(TT.x, y - 0.28, 0.01), WHITE, Vector3(0, 0, 1))
		if k % 2 == 0 and TW_H > 6.0:
			pg(pt, [Vector3(TNX[0] + 0.01, y - 0.12, 5.6), Vector3(TNX[0] + 0.01, y + 0.12, 5.6),
				Vector3(TNX[0] + 0.01, y + 0.12, 5.9), Vector3(TNX[0] + 0.01, y - 0.12, 5.9)], LAMP, Vector3(1, 0, 0))
	for x: float in [TNX[0] + 0.05, TNX[1] - 0.2]:   # guide kerbs: 2 m clear of a swept wingtip each side
		bx(tp, x, x + 0.15, GY1, -0.3, 0.0, 0.2, YEL)
	var fz := minf(TW_H, 1.1) - 0.1   # fire main along the west wall, hose boxes
	rod(tp, Vector3(TNX[0] + 0.08, -0.2, fz), Vector3(TNX[0] + 0.08, GY1, fz), 0.07, RED)
	for y: float in [-1.4, -3.6]:
		bx(tp, TNX[0] + 0.02, TNX[0] + 0.2, y - 0.2, y + 0.2, 0.3, minf(1.0, fz), Color8(196, 40, 36))


static func mark_floor(pt: Dictionary, x: float, y: float, n: int) -> void:
	for k in n:
		bx(pt, x - 0.3 + k * 0.12, x - 0.24 + k * 0.12, y - 0.1, y + 0.1, 0.0, 0.02, WHITE)


static func _ac_draw(S: Array, f: Dictionary) -> void:
	var u := float(f.u)
	var a := _cold()
	var fp: Vector2 = f.p
	if u < 0.93:   # line station 3 tests (as the build script)
		a.sweep = float(trk([[0.12, 1.0], [0.20, 0.42], [0.24, 0.42], [0.30, 1.0]], false, u))
		a.thr = float(trk([[0.32, 0.0], [0.36, 0.3], [0.44, 0.3], [0.48, 0.0]], false, u))
		a.fan = u * 24.0
		a.ramp = float(trk([[0.50, 0.0], [0.54, 0.6], [0.57, 0.6], [0.60, 0.0]], false, u))
		var pt := M.part(S, 1)
		if u >= 0.09 and u < 0.74:
			for q: Vector2 in [Vector2(16.4, 6.2), Vector2(16.4, 7.8), Vector2(18.2, 6.3), Vector2(18.2, 7.7)]:
				bx(pt, q.x - 0.08, q.x + 0.08, q.y - 0.08, q.y + 0.08, 0.0, 0.08, HAZ_K)
				ln(pt, Vector3(q.x, q.y, 0.08), Vector3(lerpf(q.x, 17.2, 0.25), lerpf(q.y, 7.0, 0.55), 1.3), YEL)
		if a.thr > 0.1:
			for r: float in [1.4, 2.3]:
				glow(pt, Vector3(17.2, 7.0, 0.05), r + fposmod(u * 24.0, 1.0) * 0.6, Color(0.75, 0.88, 1.0, 0.12))
	plane(S, GR, a, fp.x, fp.y, float(f.z), float(f.yaw))
	if u >= 0.70:
		_markings(S, fp.x, fp.y, float(f.z), float(f.yaw))


static func _markings(S: Array, x: float, y: float, z: float, yaw: float) -> void:
	var T: Dictionary = M.sub(_T, w(Vector3(x, y, z)), yaw)
	for s: float in [-1.0, 1.0]:
		M.dpoly(M.part(S, 1), T, [Vector3(-3.0, s * 2.03, 2.2), Vector3(-1.2, s * 2.03, 2.2), Vector3(-1.2, s * 2.03, 2.7),
			Vector3(-3.0, s * 2.03, 2.7)], WHITE, Vector3(0, s, 0))


static func _g_cross(S: Array) -> void:
	var tg := _tug()   # the floor's own hangar tug (main loop)
	ttug(S, tg.p, float(tg.yaw), float(tg.z), bool(tg.on))
	for t: Dictionary in [_lt(), _gt1(), _gt2()]:
		ttug(S, t.p, float(t.yaw), 0.0, bool(t.on))
	for u: float in [PH, PH + 1.0, PH + 2.0]:
		var f := _ac(u)
		if not f.is_empty():
			_ac_draw(S, f)
	if PH >= 0.56:   # handed to the floor: exactly the main loop's hangar-to-deck move
		var h := _hp()
		var a := _cold()
		a.ramp = float(trk([[0.97, 0.0], [1.0, 1.0]]))
		a.launch = float(trk([[0.97, 0.0], [1.0, 0.4]]))
		var hp: Vector2 = h.p
		plane(S, GR, a, hp.x, hp.y, float(h.z), float(h.yaw))
		_markings(S, hp.x, hp.y, float(h.z), float(h.yaw))
	var pt := M.part(S, 1)
	var wet := ss(0.18, 0.20, PH) - ss(0.30, 0.32, PH)
	if wet > 0.05:   # wash: spray bars down both posts and from the beam
		for k in 9:
			var y := LANE - 1.2 + k * 0.3
			ln(pt, Vector3(WASH.x, y, 7.15), Vector3(WASH.x + 0.1 * osc(16.0, k * 0.1), y, 4.4), Color(0.75, 0.88, 1.0, 0.55 * wet))
		for s: float in [-1.0, 1.0]:
			for k in 5:
				var z := 0.8 + k * 1.1
				ln(pt, Vector3(WASH.x, LANE + s * 1.2, z), Vector3(WASH.x, LANE + s * 0.9, z - 0.4), Color(0.75, 0.88, 1.0, 0.5 * wet))
		glow(pt, Vector3(WASH.x, LANE, 0.02), 1.6, Color(0.6, 0.8, 1.0, 0.18 * wet))
	var rot := ss(0.185, 0.22, PH) * (1.0 - ss(0.22, 0.23, PH)) + ss(0.53, 0.56, PH) * (1.0 - ss(0.56, 0.57, PH))
	if rot > 0.02:
		glow(pt, Vector3(TT.x, TT.y, 0.07), 2.0, Color(1.0, 0.8, 0.3, 0.12))


static func _g_crew(S: Array) -> void:
	if PH >= 0.30 and PH < 0.40:   # inspectors along the washed airframe
		fig(S, WORKER, WASH.x - 1.0, LANE + 1.55, 1, "act_0" if osc(6.0) > 0.0 else "act_1")
		fig(S, WORKER, WASH.x + 1.6, LANE + 1.55, 1, "act_1" if osc(6.0) > 0.0 else "act_0")
	if PH >= 0.41 and PH < 0.47:   # couples bay 5's reels
		fig(S, WORKER, BXS[_bay(PH + 1.0)] + 1.45, BYC + 1.3, 2, "act_0")
	fig(S, WORKER, 1.5, -5.0, 3, "act_0" if osc(4.0, 0.3) > 0.0 else "act_1")   # at the top-up cart
	fig(S, WORKER, 0.4, -5.38, 1, "idle", 2.2)   # on the maintenance stand
	walk(S, WORKER, [Vector2(TNX[0] + 0.35, -0.6), Vector2(TNX[0] + 0.35, -4.4)], 0.5 + 0.5 * osc(1.0))   # tunnel walker


static func _g_labels() -> void:
	var seen := {}
	var keep: Array = []
	for l: Dictionary in _labels:
		if not seen.has(int(l.n)) and int(l.n) != 18:
			seen[int(l.n)] = true
			keep.append(l)
	_labels = keep
	mark(18, 17.2, 7.0, 4.6, "LINE STATION 3 TEST - WING SWING - POD RUN-UP - RAMP CYCLE - MARKINGS - THEN TOWED INTO THE HANGAR")
	mark(30, 6.4, BYC, 7.6, "STORAGE HANGAR - SIX BAYS - TAILS TO THE BACK WALL - WINGS SWEPT - BAYS 4 AND 5 TAKE TURNS IN AND OUT")
	mark(31, BXS[2] + 1.15, BYC + 0.75, 1.8, "GROUND POWER AND BATTERY-CONDITIONING REEL AT EVERY BAY")
	mark(32, TT.x + 1.6, TT.y + 0.6, 0.3, "TURNTABLE AT THE HEAD OF THE TAXI TUNNEL - TURNS EACH GRYPHON IN PLACE")
	mark(33, WASH.x, LANE - 1.3, 7.5, "WASH AND INSPECTION ARCH - EVERY GRYPHON WASHED AND CHECKED BEFORE IT GOES OUT")
	mark(34, P2.x, P2.y, 1.2, "TWO GARAGE TUGS - TOWBARLESS - ONE STOWS THE NEW GRYPHON - ONE BRINGS THE NEXT OUT")
	mark(35, TNX[0] + 0.15, -4.0, 7.2, "WING-SWEEP GAUGE AT THE TUNNEL HEAD - RED IF THE WINGS ARE NOT SWEPT")
	mark(36, 1.5, -5.4, 1.4, "POD AND GUN-BELT TOP-UP CART")
	mark(37, 0.4, -5.38, 2.4, "MAINTENANCE STAND")
	mark(38, 10.8, GY0 + 0.15, 6.6, "FOAM MONITORS ON THE BACK WALL - RING MAIN")
	mark(39, TNX[0] + 0.2, -2.6, 5.0, "TAXI TUNNEL 13 X 19 M - ROLL-UP BLAST DOOR TO THE GARAGE - KERBS - CENTRELINE - LAMPS - FIRE MAIN")
	_labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))


# ================================================================== two cycles a loop (fl-gryphon-4, owner fix 1)
## The 96-frame loop runs the floor's 48-frame story twice; bays 5 and 4 take turns, so over one loop both are used
## and the bay states meet again at the seam. Every callable is wrapped: PH is the phase inside the cycle.
static func _cin() -> void:
	_PHS = PH
	CYC = mini(int(PH * 2.0), 1)
	PH = fposmod(PH * 2.0, 1.0)


static func _cout() -> void:
	PH = _PHS


static func _w1(f: Callable) -> Callable:
	return func(S: Array) -> void:
		_cin()
		f.call(S)
		_cout()


static func _w2(f: Callable) -> Callable:
	return func(S: Array, t: Dictionary) -> void:
		_cin()
		f.call(S, t)
		_cout()


static func _two_cycles(s: Dictionary) -> void:
	s.hall = _w1(s.hall)
	for t: Dictionary in s.tubes:
		if t.has("build"):
			t.build = _w2(t.build)
		if t.has("cross"):
			t.cross = _w1(t.cross)


# ================================================================== the garage laid open (owner fix 2)
## The tube layer only shows what the opening at wall height lets through, so the east strip and the strip by the
## rock rim were hidden. The garage is drawn a second time in the hall layer, cut by the slanted plane through the
## top edge of the hall's north wall (screen-above the wall top): the rock over it is cut away, the wall stays.
static func _g_open(S: Array) -> void:
	var Sg: Array = []
	_g_build(Sg, {})
	_g_cross(Sg)
	var pt := M.part(Sg, 0)
	var rk := Color8(66, 60, 52)   # cut rock edges: garage east (around the turntable bulge) and south, tunnel east
	bx(pt, GX1, GX1 + 0.35, GY0 - 0.3, -8.0, -1.4, 0.1, rk)
	bx(pt, 14.0, 14.35, -8.0, -5.0, -1.4, 0.1, rk)
	bx(pt, TNX[1], TNX[1] + 0.35, -5.0, -0.5, -1.4, 0.1, rk)
	bx(pt, GX0, TNX[0], GY1, GY1 + 0.3, -1.4, 0.1, rk)
	S.append_array(open_cut(Sg))


## Keeps the part of a scene that lies screen-above the hall's north wall top (world metres: Y < 1.225 Z - 9).
static func open_cut(Sg: Array) -> Array:
	SHO = 9.0
	_shear(Sg)
	var out := clip_scene(Sg, 1)
	_shear(out)
	return out


static var SHO := 9.0   # shear offset: 9 = the hall wall top, 0 = the hall floor's north edge


## Keeps the part of a scene that lies screen-above the hall floor's north edge (Y < 1.225 Z): a room behind a
## wall cut low, without its deep shaft painting over the hall floor in front.
static func floor_cut(Sg: Array) -> Array:
	SHO = 0.0
	_shear(Sg)
	var out := clip_scene(Sg, 1)
	_shear(out)
	SHO = 9.0
	return out


## Y -> 1.225 Z - SHO - Y (its own inverse), applied in place to faces, sums, decals.
static func _shear(S: Array) -> void:
	for p in S:
		var n := float(p.get("n", 1))
		var sm: Vector3 = p.sum
		p.sum = Vector3(sm.x, 1.225 * sm.z - SHO * n - sm.y, sm.z)
		if p.has("draw"):
			continue
		for fc in p.f:
			fc.w = _shv(fc.w)
			var c: Vector3 = fc.c
			fc.c = Vector3(c.x, 1.225 * c.z - SHO - c.y, c.z)
		for dc in p.dec:
			for k: String in ["a", "b"]:
				if dc.has(k):
					var v: Vector3 = dc[k]
					dc[k] = Vector3(v.x, 1.225 * v.z - SHO - v.y, v.z)
			if dc.has("w"):
				dc.w = _shv(dc.w)


static func _shv(wv: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for v: Vector3 in wv:
		o.append(Vector3(v.x, 1.225 * v.z - SHO - v.y, v.z))
	return o
