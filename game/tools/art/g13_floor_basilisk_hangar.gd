extends "res://tools/art/g13_floor_basilisk.gd"
## G13 slice 5 air wing: UA-03 BASILISK STORAGE HANGAR (owner: "the storage hangar should still use stacking racks and
## mobile (tracked) stacker crane that grabs interceptors off stacking racks (if on top) and either puts them on lower
## level of rack OR directly in queue to depart the storage hangar to the loading the carousel (this would allow up to
## 24 interceptors to be stored after they are built)"). One big single-level room laid open as the floor you look at,
## same 4 m tile and camera as the Basilisk floor. Everything here is the Basilisk floor moved by (+2.5, +13) tiles:
## the hangar is floor x 3..17.5, y -13..-3 (view x 5.4..20, y 0..10), north of the ramp tube's foot (the ramp climbs
## over its roof) and of the weapons lift shaft (both in the rock block at view x 5.4..14, y 10..14). A door bay
## (view x 14..20, y 10..13) leads to the floor's north wall roll-up door [14, 17] (view x 16.5..19.5 at y 13); one
## tile of the Basilisk hall's apron shows beyond it. The near walls (east, south) are left out as the bunker view
## leaves out the hall's.
##
## RACKS: two rows of six bays (1.5 tiles = 6 m wide, 2.5 tiles = 10 m deep), each bay two cradles high, aircraft
## nose to the aisle: 24 cradles. The tracked stacker crane runs on crawler units in two floor guide rails along the
## aisle (y 3.9) and reaches into a bay with three-stage telescoping forks that slide under the belly between the
## cradle pads and lift the airframe 15 cm. At the aisle's east end it serves the departure queue's tail cart (south,
## x 17.25) and the arrival station (north, x 18.75), the same reach as a rack bay.
##
## LOOP TIMING (PH 0..1, 48 frames). U1 = the north row's bay 3 upper cradle (x 11.25).
##   crane    U1 plug and locks off .00-.03; forks out north .03-.08, lift .08-.10, in .10-.15; travel east to the
##            queue tail and carriage down .15-.30; forks out south .30-.35, set down .35-.38, in .38-.43; travel to
##            the arrival station .43-.48; forks out north .48-.53, lift .53-.56, in .56-.62; travel west and carriage
##            up .62-.80; forks out north .80-.86, set down on U1 .86-.89, in .89-.95; U1 locks and plug on .91-.96
##   door     rolls up .16-.24, down .64-.72
##   queue    head C out of the door .24-.40; B to C .30-.44; A to B .44-.56 (A got its interceptor at .38)
##   arrival  new airframe on its cart in through the door to the arrival station .24-.46; empty cart crabs to the
##            queue tail (slot A) .70-.88 once the crane has gone west
const HX := 5.4            # hangar west wall (rock face)
const HSY := 10.0          # hangar south wall line (rock block west of the door bay)
const BX0 := 14.0          # door bay west wall
const HDOOR := 13.0        # the floor's north wall line (door)
const DX0 := 16.5
const DX1 := 19.5
const RK0 := 6.0           # first rack upright
const BAYW := 1.5
const NROW := 1.55         # north row aircraft centre y
const SROW := 6.25         # south row aircraft centre y
const AYC := 3.9           # aisle centre (crane)
const REACH := 2.35        # fork reach (tiles) from the aisle centre to a bay centre
const ZUP := 3.5           # upper level base (m)
const RA := 0.6            # aircraft rest alt above a level base (cradle)
const CART_Z := 0.55
const QX := 17.25          # departure lane
const AX := 18.75          # arrival lane
const QA := 6.25
const QB := 8.85
const QC := 11.45
const U1 := 3              # bay the crane works this loop (north row, upper)
const ROCKC := Color8(62, 58, 51)
const WALLC := Color8(112, 114, 108)
const LMP_OK := Color8(110, 220, 120)
const LMP_MV := Color8(240, 170, 50)
const LMP_OFF := Color8(50, 56, 54)


static func spec() -> Dictionary:
	FOCUS = "hangar"
	var sp: Dictionary = preload("res://tools/art/g13_floor_basilisk.gd").spec()
	sp.name = "UA-03 BASILISK STORAGE HANGAR - 24 INTERCEPTORS ON STACKING RACKS - ATTACHED TO THE LIVE FLOOR"
	sp.file = "floor_basilisk_hangar"
	sp.key = 11
	sp.sub = "THE HANGAR BEHIND THE BASILISK FLOOR NORTH WALL - OPEN FROM ABOVE - 58 X 40 M - SAME 4 M TILE - SOLDIER 18 PX"
	sp.closeups = [
		{"at": [8.75, -10.2, 4.0], "size": [430, 260], "frame": 2, "title": "STACKER CRANE - FORKS SLIDE UNDER AN UPPER INTERCEPTOR - PLUG AND LOCKS OFF"},
		{"at": [6.2, -7.2, 3.0], "size": [430, 260], "frame": 20, "title": "RACK BAYS - TWO CRADLES HIGH - LOCKS - UMBILICALS - STATUS LAMPS - WALKWAY"},
		{"at": [15.2, -7.2, 1.5], "size": [430, 260], "frame": 17, "title": "AISLE END - QUEUE TAIL AND ARRIVAL STATION - CRANE LIFTS A NEW AIRFRAME"},
		{"at": [14.6, -1.0, 2.0], "size": [430, 260], "frame": 12, "title": "DOOR BAY AND THE FLOOR NORTH WALL DOOR - LINE CART BRINGS A NEW AIRFRAME IN"},
	]
	sp.strip_at = [11.0, -7.0, 3.0]
	sp.strip = [
		{"frame": 2, "text": "PLUG AND LOCKS OFF - FORKS SLIDE UNDER AN UPPER INTERCEPTOR", "at": [8.75, -10.0, 4.0]},
		{"frame": 7, "text": "CRANE CARRIES IT DOWN THE AISLE ON ITS FORKS", "at": [11.5, -9.0, 3.0]},
		{"frame": 11, "text": "SETS IT ON THE QUEUE TAIL CART", "at": [14.8, -7.2, 1.5]},
		{"frame": 15, "text": "QUEUE MOVES UP INTO THE DOOR BAY - A NEW AIRFRAME ARRIVES", "at": [15.3, -5.0, 1.5]},
		{"frame": 17, "text": "CRANE LIFTS THE NEW AIRFRAME OFF ITS CART", "at": [15.5, -7.4, 1.5]},
		{"frame": 23, "text": "CARRIES IT UP THE AISLE - CARRIAGE CLIMBS TO THE UPPER LEVEL", "at": [11.0, -9.0, 4.0]},
		{"frame": 28, "text": "RACKS IT ON THE FREE UPPER CRADLE", "at": [8.75, -10.0, 4.0]},
		{"frame": 31, "text": "LOCKS AND PLUG ON - MONORAIL LIFTS THE QUEUE HEAD OUT TO THE CAROUSEL", "at": [13.0, -7.5, 2.5]},
	]
	return sp


# ================================================================== crane and cart timing
## Crane state at u: x, level base z of the load (m), fork reach fe (tiles, - north / + south), lift, load on forks.
static func _cr(u: float) -> Dictionary:
	var x := float(trk([[0.15, _bx(U1)], [0.30, QX], [0.43, QX], [0.48, AX], [0.62, AX], [0.80, _bx(U1)]], false, u))
	var zb := float(trk([[0.17, ZUP], [0.29, CART_Z], [0.64, CART_Z], [0.78, ZUP]], false, u))
	var fe := float(trk([[0.03, 0.0], [0.08, -REACH], [0.10, -REACH], [0.15, 0.0], [0.30, 0.0], [0.35, REACH], [0.38, REACH],
		[0.43, 0.0], [0.48, 0.0], [0.53, REACH], [0.56, REACH], [0.62, 0.0], [0.80, 0.0], [0.86, -REACH], [0.89, -REACH],
		[0.95, 0.0]], false, u))
	var lf := float(trk([[0.08, 0.0], [0.10, 0.15], [0.35, 0.15], [0.38, 0.0], [0.53, 0.0], [0.56, 0.15], [0.86, 0.15], [0.89, 0.0]], false, u))
	var load := (u >= 0.08 and u < 0.38) or (u >= 0.53 and u < 0.89)
	var moving := (u > 0.15 and u < 0.30) or (u > 0.43 and u < 0.48) or (u > 0.62 and u < 0.80)
	return {"x": x, "zb": zb, "fe": fe, "lf": lf, "load": load, "moving": moving}


static func _bx(j: int) -> float:
	return RK0 + BAYW * (float(j) + 0.5)


## U1 plug and cradle locks: 1 = on (locked, plugged), 0 = off.
static func _u1_on() -> float:
	return float(trk([[0.0, 1.0], [0.03, 0.0], [0.91, 0.0], [0.96, 1.0]], false))


## Which cradles hold an interceptor (besides U1, which the loop handles). Row 0 north, 1 south; level 0 lower, 1 upper.
static func _full(row: int, j: int, lv: int) -> bool:
	if row == 0 and j == 5 and lv == 0:
		return false   # a free lower cradle
	if row == 1 and j == 1 and lv == 1:
		return false
	if row == 1 and j == 4 and lv == 0:
		return false
	return true


# ================================================================== the racks
## A folded interceptor resting on its cradle at a level base (x, y tiles, zb m), nose along yaw.
static func _rest(S: Array, x: float, y: float, zb: float, yaw: float, lf := 0.0) -> void:
	_plane(S, _ba({"alt": RA + lf}), x, y, zb, yaw)


## The cradle of a bay level: two cradle rails, lug post and chine pads, the two lock clamps (closed when lk = 1).
static func _rcradle(pt: Dictionary, x: float, y: float, zb: float, yaw: float, lk: float) -> void:
	var T := M.sub(_T, w(Vector3(x, y, zb)), yaw)
	_cradle(pt, T, 0.0, RA)
	for r in [-0.6, 0.6]:
		L.bx(pt, T, -1.9, 1.5, r - 0.08, r + 0.08, -0.25, 0.0, L.rp(STEEL_D))
		var o: float = 0.32 * (1.0 - lk) * signf(r)
		L.bx(pt, T, -1.4, -1.1, r + o - 0.1, r + o + 0.1, RA + 0.5, RA + 0.62, L.rp(YEL))
		L.bx(pt, T, -1.4, -1.1, r * 1.35 + o - 0.05, r * 1.35 + o + 0.05, RA + 0.1, RA + 0.62, L.rp(YEL))


## One rack row: blue uprights, orange level beams, cradle rails, two cradles per bay, umbilicals, status lamps,
## ladders at both ends. row 0 north (backs to the north wall), 1 south (backs to the inspection walkway).
static func _rack_row(S: Array, row: int) -> void:
	var pt := M.part(S, 1)
	var yc: float = NROW if row == 0 else SROW
	var y0 := yc - 1.25
	var y1 := yc + 1.25
	var yaw := PI * 0.5 if row == 0 else -PI * 0.5
	var fy := y1 if row == 0 else y0          # the aisle (front) side
	var by := y0 if row == 0 else y1          # the back side
	var xe := RK0 + BAYW * 6.0
	for k in 7:
		var x := RK0 + BAYW * k
		for yy in [y0 + 0.05, y1 - 0.05]:
			bx(pt, x - 0.04, x + 0.04, yy - 0.04, yy + 0.04, 0.0, 7.0, BLUE)
		ln(pt, Vector3(x, y0 + 0.05, 0.3), Vector3(x, y1 - 0.05, 3.2), BLUE.darkened(0.3), Vector3(1, 0, 0))   # bracing
		ln(pt, Vector3(x, y0 + 0.05, 3.6), Vector3(x, y1 - 0.05, 6.6), BLUE.darkened(0.3), Vector3(1, 0, 0))
	for yy in [y0 + 0.05, y1 - 0.05]:
		bx(pt, RK0, xe, yy - 0.05, yy + 0.05, ZUP - 0.35, ZUP - 0.05, ORANGE)
		bx(pt, RK0, xe, yy - 0.04, yy + 0.04, 6.8, 7.0, ORANGE)
	# fire foam deluge pipe along the rack top with a nozzle over each bay
	rod(pt, Vector3(RK0, yc, 7.15), Vector3(xe, yc, 7.15), 0.07, FOAMC)
	for lv in 2:
		var zb := 0.0 if lv == 0 else ZUP
		# ground power and conditioning tray along the back of the level
		bx(pt, RK0, xe, by - 0.06, by + 0.06, zb + 2.3, zb + 2.45, YEL)
		for j in 6:
			var x := _bx(j)
			var u1 := row == 0 and j == U1 and lv == 1
			var on := 1.0
			var occ := _full(row, j, lv)
			if u1:
				on = _u1_on()
				occ = PH < 0.08 or PH >= 0.89
			_rcradle(pt, x, yc, zb, yaw, on if occ else 0.0)
			if occ and not (u1 and PH >= 0.08 and PH < 0.89):
				_rest(S, x, yc, zb, yaw)
			# umbilical: power cable and chilled-air hose from the tray to the airframe's side behind the wing
			var top := Vector3(x + 0.3, by, zb + 2.3)
			var sock := Vector3(x + 0.2, lerpf(yc, by, 0.35), zb + RA + 1.2)
			var plug := on if occ else 0.0
			var end := top.lerp(sock, plug)
			var mid := (top + end) * 0.5 - Vector3(0, 0, 0.3 * plug)
			rod(pt, top, mid, 0.04, HAZ_K)
			rod(pt, mid, end, 0.04, HAZ_K)
			rod(pt, top + Vector3(-0.12, 0, 0), mid + Vector3(-0.1, 0, 0), 0.05, Color8(120, 170, 210))
			rod(pt, mid + Vector3(-0.1, 0, 0), end + Vector3(-0.08, 0, 0), 0.05, Color8(120, 170, 210))
			# status lamp on the front upright: green ready and warm, amber unplugged or moving, dark empty
			var lc := LMP_OFF
			if occ:
				lc = LMP_OK if plug > 0.9 else LMP_MV
			var lx := RK0 + BAYW * j + 0.06
			bx(pt, lx, lx + 0.06, fy - 0.03, fy + 0.03, zb + 2.0, zb + 2.25, lc)
			if lc != LMP_OFF:
				glow(pt, Vector3(lx + 0.03, fy, zb + 2.12), 0.5, Color(lc.r, lc.g, lc.b, 0.3))
	for x in [RK0 - 0.12, xe + 0.12]:   # ladders on both end frames, aisle side
		for s in [-0.08, 0.08]:
			rod(pt, Vector3(x, fy + s * (-1.0 if row == 0 else 1.0) - (0.15 if row == 0 else -0.15), 0.0), Vector3(x, fy + s - (0.15 if row == 0 else -0.15), 6.9), 0.025, YEL)
		var z := 0.3
		while z < 6.9:
			ln(pt, Vector3(x, fy - 0.23 if row == 0 else fy + 0.07, z), Vector3(x, fy - 0.07 if row == 0 else fy + 0.23, z), YEL)
			z += 0.35


# ================================================================== the stacker crane
## Floor guide rails for the crawler units along the aisle, buffer stops at both ends.
static func _rails(S: Array) -> void:
	var gm := M.part(S, -1)
	var pt := M.part(S, 1)
	for ry in [AYC - 0.85, AYC + 0.85]:
		pg(gm, [Vector3(HX + 0.2, ry - 0.09, 0.0), Vector3(19.9, ry - 0.09, 0.0), Vector3(19.9, ry + 0.09, 0.0), Vector3(HX + 0.2, ry + 0.09, 0.0)], HAZ_K)
		ln(gm, Vector3(HX + 0.2, ry, 0.01), Vector3(19.9, ry, 0.01), STEEL_L, Vector3(0, 0, 1))
		for x in [HX + 0.25, 19.75]:
			bx(pt, x - 0.1, x + 0.1, ry - 0.15, ry + 0.15, 0.0, 0.6, YEL)
			haz(pt, Vector3(x - 0.1, ry + 0.151, 0.45), Vector3(x + 0.1, ry + 0.151, 0.45), 3, Vector3(0, 1, 0))
	var x := HX + 0.6
	while x < 19.8:   # position code marks the crane reads
		ln(gm, Vector3(x, AYC - 0.05, 0.01), Vector3(x, AYC + 0.05, 0.01), STEEL_L, Vector3(0, 0, 1))
		x += 0.5


## Tracked stacker crane: four crawler units on the guide rails, two bogie beams, twin masts with a top tie, a hoisted
## carriage between the masts with three-stage telescoping forks along y, control cabinet, beacon while it moves.
static func _crane(S: Array, st: Dictionary) -> void:
	var pt := M.part(S, 1)
	var cx: float = st.x
	var fz: float = float(st.zb) + RA + 0.5 + float(st.lf)   # fork top (the belly line)
	var fe: float = st.fe
	var lp := fposmod(cx * 6.0, 1.0)
	for sx in [-0.72, 0.72]:
		for ry in [AYC - 0.85, AYC + 0.85]:   # crawler unit: tread band, sprocket ends, moving tread links
			bx(pt, cx + sx - 0.34, cx + sx + 0.34, ry - 0.12, ry + 0.12, 0.05, 0.42, Color8(44, 46, 46))
			for e in [-0.3, 0.3]:
				cz(pt, cx + sx + e, ry + 0.125, 0.08, 0.38, 0.05, STEEL, 6)
			for k in 6:
				var tx: float = cx + sx - 0.32 + (float(k) + lp) * 0.11
				ln(pt, Vector3(tx, ry + 0.125, 0.06), Vector3(tx, ry + 0.125, 0.41), STEEL_L, Vector3(0, 1, 0))
		bx(pt, cx + sx - 0.14, cx + sx + 0.14, AYC - 1.0, AYC + 1.0, 0.42, 0.62, YEL)
		haz(pt, Vector3(cx + sx - 0.14, AYC + 1.0, 0.52), Vector3(cx + sx + 0.14, AYC + 1.0, 0.52), 3, Vector3(0, 1, 0))
		bx(pt, cx + sx - 0.1, cx + sx + 0.1, AYC - 0.16, AYC + 0.16, 0.62, 7.3, YEL)   # mast
		ln(pt, Vector3(cx + sx + 0.101, AYC - 0.06, 0.7), Vector3(cx + sx + 0.101, AYC - 0.06, 7.2), STEEL_D, Vector3(1, 0, 0))
		# carriage side plate on the mast, hoist chains from the mast head
		bx(pt, cx + sx * 0.78 - 0.06, cx + sx * 0.78 + 0.06, AYC - 0.3, AYC + 0.3, fz - 0.55, fz + 0.2, ORANGE)
		ln(pt, Vector3(cx + sx * 0.78, AYC - 0.2, 7.1), Vector3(cx + sx * 0.78, AYC - 0.2, fz + 0.2), HAZ_K)
		ln(pt, Vector3(cx + sx * 0.78, AYC + 0.2, 7.1), Vector3(cx + sx * 0.78, AYC + 0.2, fz + 0.2), HAZ_K)
	bx(pt, cx - 0.82, cx + 0.82, AYC - 0.18, AYC + 0.18, 7.3, 7.6, YEL)              # top tie and hoist drum
	cz(pt, cx, AYC, 7.6, 7.85, 0.12, GUN, 8)
	for ry in [AYC - 0.25, AYC + 0.25]:   # carriage cross members under the forks
		bx(pt, cx - 0.62, cx + 0.62, ry - 0.06, ry + 0.06, fz - 0.42, fz - 0.24, ORANGE)
	for s in [-0.075, 0.075]:   # forks: stage 1 fixed in the carriage, stage 2 at half reach, stage 3 at full reach
		bx(pt, cx + s - 0.04, cx + s + 0.04, AYC - 1.0, AYC + 1.0, fz - 0.24, fz - 0.14, STEEL_D)
		bx(pt, cx + s - 0.035, cx + s + 0.035, AYC - 1.0 + fe * 0.5, AYC + 1.0 + fe * 0.5, fz - 0.14, fz - 0.07, STEEL)
		bx(pt, cx + s - 0.03, cx + s + 0.03, AYC - 1.05 + fe, AYC + 1.05 + fe, fz - 0.07, fz, STEEL_L)
	bx(pt, cx + 0.86, cx + 1.02, AYC + 0.45, AYC + 0.95, 0.42, 1.8, Color8(80, 88, 96))   # control cabinet
	pg(pt, [Vector3(cx + 1.021, AYC + 0.55, 1.2), Vector3(cx + 1.021, AYC + 0.85, 1.2), Vector3(cx + 1.021, AYC + 0.85, 1.6),
		Vector3(cx + 1.021, AYC + 0.55, 1.6)], SCREEN, Vector3(1, 0, 0))
	beacon(pt, cx + 0.72, AYC, 7.6, bool(st.moving) or absf(fe) > 0.05, 8.0)
	if bool(st.load):
		_rest(S, cx, AYC + fe, float(st.zb), PI * 0.5, float(st.lf))


## A cart (omni-wheel AGV, 6 x 2.6 m) along y with a cradle on its deck, and its interceptor if `occ`.
static func _qcart(S: Array, x: float, y: float, occ: bool) -> void:
	agv(S, x, y, PI * 0.5)
	_cradle(M.part(S, 1), M.sub(_T, w(Vector3(x, y, CART_Z)), PI * 0.5), 0.0, RA)
	if occ:
		_rest(S, x, y, CART_Z, PI * 0.5)


# ================================================================== cut at the front lip (as the Wyvern hangar view)
static func _hcp(wv: PackedVector3Array, ym: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := wv.size()
	for i in n:
		var a := wv[i]
		var b := wv[(i + 1) % n]
		var da := ym - a.y
		var db := ym - b.y
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## Keep the part of a scene north of y = yt tiles (the apron's front edge: past it is the transit lane, out of view).


static func _hclip(S: Array, yt: float) -> Array:
	var ym := yt * 4.0
	var out: Array = []
	for p in S:
		if p.has("draw"):
			if (p.sum as Vector3).y <= ym:
				out.append(p)
			continue
		var q := {"f": [], "layer": p.layer, "bias": p.bias, "dec": [], "sum": Vector3.ZERO, "n": 0}
		if p.has("obj"):
			q["obj"] = p.obj
		for fc in p.f:
			var w2 := _hcp(fc.w, ym)
			if w2.size() < 3:
				continue
			var f2: Dictionary = (fc as Dictionary).duplicate()
			var cen := Vector3.ZERO
			for v in w2:
				cen += v
			cen /= float(w2.size())
			f2.w = w2
			f2.c = cen
			q.f.append(f2)
			q.sum += cen
			q.n += 1
		for d in p.dec:
			match String(d.k):
				"px":
					if (d.a as Vector3).y <= ym:
						q.dec.append(d)
				"line":
					var a: Vector3 = d.a
					var b: Vector3 = d.b
					if a.y > ym and b.y > ym:
						continue
					var d2: Dictionary = (d as Dictionary).duplicate()
					if a.y > ym:
						d2.a = b.lerp(a, (ym - b.y) / (a.y - b.y))
					elif b.y > ym:
						d2.b = a.lerp(b, (ym - a.y) / (b.y - a.y))
					q.dec.append(d2)
				"poly":
					var w3 := _hcp(d.w, ym)
					if w3.size() >= 3:
						var d3: Dictionary = (d as Dictionary).duplicate()
						d3.w = w3
						q.dec.append(d3)
		if q.n == 0 and q.dec.size() > 0:
			q.sum = p.sum
			q.n = p.n
		if q.f.size() > 0 or q.dec.size() > 0:
			out.append(q)
	return out



# ================================================================== shell, door, plant, crew
static func _shell(S: Array) -> void:
	var pt := M.part(S, 0)
	bx(pt, -0.6, HX, -0.6, 14.0, 0.0, WHM, ROCKC, Vector3.ZERO, {"edge": false})        # rock west of the hangar
	bx(pt, HX, BX0, HSY, 14.0, 0.0, WHM, ROCKC, Vector3.ZERO, {"edge": false})          # rock round the shafts
	bx(pt, BX0, DX0, HDOOR, 14.0, 0.0, WHM, ROCKC, Vector3.ZERO, {"edge": false})       # door jambs in the wall line
	bx(pt, DX1, 20.0, HDOOR, 14.0, 0.0, WHM, ROCKC, Vector3.ZERO, {"edge": false})
	pg(pt, [Vector3(HX + 0.01, 0.0, 0.0), Vector3(HX + 0.01, HSY, 0.0), Vector3(HX + 0.01, HSY, WHM), Vector3(HX + 0.01, 0.0, WHM)], WALLC, Vector3(1, 0, 0))
	pg(pt, [Vector3(BX0 + 0.01, HSY, 0.0), Vector3(BX0 + 0.01, HDOOR, 0.0), Vector3(BX0 + 0.01, HDOOR, WHM), Vector3(BX0 + 0.01, HSY, WHM)], WALLC, Vector3(1, 0, 0))
	pg(pt, [Vector3(DX0 + 0.01, HDOOR, 0.0), Vector3(DX0 + 0.01, 14.0, 0.0), Vector3(DX0 + 0.01, 14.0, WHM), Vector3(DX0 + 0.01, HDOOR, WHM)], WALLC, Vector3(1, 0, 0))
	for k in 10:
		var y := 0.5 + k * 1.0
		ln(pt, Vector3(HX + 0.02, y, 0.0), Vector3(HX + 0.02, y, WHM), WALLC.darkened(0.2), Vector3(1, 0, 0))
	for k in 4:   # high-bay lamps on the west wall
		var y := 1.2 + k * 2.4
		pg(pt, [Vector3(HX + 0.03, y - 0.2, 6.2), Vector3(HX + 0.03, y + 0.2, 6.2), Vector3(HX + 0.03, y + 0.2, 6.5), Vector3(HX + 0.03, y - 0.2, 6.5)], LAMP, Vector3(1, 0, 0))
	ln(pt, Vector3(HX + 0.03, 0.0, 6.9), Vector3(HX + 0.03, HSY, 6.9), FOAMC, Vector3(1, 0, 0))
	wall_services(S, [], [])
	_rock_tex(S, -0.6, HX, -0.6, 14.0)
	_rock_tex(S, HX, BX0, HSY, 14.0)


## The floor's north wall roll-up blast door seen from the hangar side: posts, lintel, drum housing, the leaf.
static func _door(S: Array, open: float) -> void:
	var pt := M.part(S, 1)
	var hd := 5.0
	var zb := hd * clampf(open, 0.0, 1.0)
	bx(pt, DX0, DX0 + 0.2, HDOOR - 0.3, HDOOR + 0.1, 0.0, hd + 0.5, STEEL_D)
	bx(pt, DX1 - 0.2, DX1, HDOOR - 0.3, HDOOR + 0.1, 0.0, hd + 0.5, STEEL_D)
	bx(pt, DX0, DX1, HDOOR - 0.3, HDOOR + 0.1, hd, hd + 0.5, STEEL_D)
	bx(pt, DX0 + 0.2, DX1 - 0.2, HDOOR - 0.75, HDOOR - 0.3, hd + 0.1, hd + 0.9, Color8(76, 82, 78))
	rod(pt, Vector3(DX0 + 0.25, HDOOR - 0.52, hd + 0.5), Vector3(DX1 - 0.25, HDOOR - 0.52, hd + 0.5), 0.25 + 0.25 * open, Color8(70, 76, 72))
	if zb < hd - 0.05:
		bx(pt, DX0 + 0.2, DX1 - 0.2, HDOOR - 0.08, HDOOR + 0.04, zb, hd, Color8(82, 90, 84))
		haz(pt, Vector3(DX0 + 0.2, HDOOR + 0.05, zb + 0.3), Vector3(DX1 - 0.2, HDOOR + 0.05, zb + 0.3), 12, Vector3(0, 1, 0))
	cz(pt, DX0 + 0.1, HDOOR + 0.2, hd + 0.5, hd + 0.8, 0.12, Color8(230, 60, 40) if open > 0.02 else Color8(80, 160, 90), 6)


## Power and conditioning plant on the north wall: 400 Hz ground power and chilled-air units feeding the rack trays.
static func _plant(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in 3:
		cabinet(pt, HX + 0.05, HX + 0.5, 0.3 + i * 0.8, 1.0 + i * 0.8, 2.4, Color8(80, 88, 96) if i % 2 == 0 else Color8(70, 110, 140), Color8(120, 190, 240))
	bx(pt, HX + 0.2, HX + 0.3, 0.25, 6.0, 7.4, 7.5, Color8(150, 120, 70))   # tray over the aisle end to both racks
	bx(pt, HX + 0.2, RK0, 1.5, 1.6, 7.3, 7.4, Color8(150, 120, 70))
	bx(pt, HX + 0.2, RK0, 6.2, 6.3, 7.3, 7.4, Color8(150, 120, 70))
	# fire station: foam monitor, hose reel, foam tank
	cz(pt, 15.6, 5.6, 0.0, 1.3, 0.1, FOAMC, 6)
	rod(pt, Vector3(15.6, 5.6, 1.3), Vector3(15.2, 5.2, 1.7), 0.06, FOAMC)
	bx(pt, 12.9, 13.4, 8.8, 9.7, 0.0, 1.6, FOAMC)
	cz(pt, 14.0, 9.2, 0.0, 1.8, 0.35, Color8(200, 200, 196), 10)
	# inspection walkway along the south rack's back at the upper cradle level
	bx(pt, RK0, RK0 + 9.0, SROW + 1.3, SROW + 1.8, 3.15, 3.3, STEEL_D)
	for k in 10:
		var x := RK0 + k * 1.0
		bx(pt, x, x + 0.04, SROW + 1.76, SROW + 1.8, 3.3, 4.35, YEL)
	ln(pt, Vector3(RK0, SROW + 1.8, 4.35), Vector3(RK0 + 9.0, SROW + 1.8, 4.35), YEL, Vector3(0, 1, 0))
	ln(pt, Vector3(RK0, SROW + 1.8, 3.8), Vector3(RK0 + 9.0, SROW + 1.8, 3.8), YEL, Vector3(0, 1, 0))


## Departure queue (slots A, B, C on the departure lane) and the arrival cart. Drawn into Sx and cut at the front lip.
## Queue carts (view tiles). Two carts circulate; a cart's life e runs 0..2 (cart k has e = PH + k):
##   .00-.29  cold line (behind the north wall, west of the door) -> side lane x 15.9 -> queue tail A
##   .29-.56  at A (the stacker sets the next warm interceptor on it .35-.38), then up to the queue head C
##   .56-.97  at C; the transfer monorail lifts it off .93-1.01 (PH)
##   1.05-1.15 empty to the drop slot D at the door; 1.84-1.87 the monorail sets the returner on it
##   1.89-1.98 turns and crabs into the cold line behind the wall (the returner goes on from there out of sight)
const SL := Vector2(15.2, 12.45)   # cold-line spot (floor 12.7, -0.55: hidden by the north wall)
const SIDE := 15.9


static func _qc_state(e: float) -> Dictionary:
	var p := Vector2(SL.x, SL.y)
	var yaw := 0.0
	var occ := false
	if e < 0.29:
		p = trk([[0.02, SL], [0.05, Vector2(SIDE, SL.y)], [0.2, Vector2(SIDE, 7.1)], [0.23, Vector2(SIDE, 7.1)], [0.29, Vector2(QX, QA)]], false, e)
		yaw = float(trk([[0.2, 0.0], [0.23, PI * 0.5]], false, e))
	elif e < 1.89:
		p = Vector2(QX, float(trk([[0.44, QA], [0.56, QB], [1.05, QB], [1.15, QC]], false, e)))
		yaw = PI * 0.5
		occ = (e >= 0.38 and e < 0.97) or e >= 1.87
	else:
		p = trk([[1.92, Vector2(QX, QC)], [1.98, SL]], false, e)
		yaw = float(trk([[1.89, PI * 0.5], [1.92, 0.0]], false, e))
		occ = e < 1.985
	return {"p": p, "yaw": yaw, "occ": occ}


static func _qc_draw(S: Array, st: Dictionary) -> void:
	var p: Vector2 = st.p
	agv(S, p.x, p.y, float(st.yaw))
	_cradle(M.part(S, 1), M.sub(_T, w(Vector3(p.x, p.y, CART_Z)), float(st.yaw)), 0.0, RA)
	if bool(st.occ):
		_rest(S, p.x, p.y, CART_Z, float(st.yaw))


static func _movers(Sx: Array) -> void:
	for k in 2:
		_qc_draw(Sx, _qc_state(PH + float(k)))


static func _crew(S: Array) -> void:
	var o := Vector2(OX, OY)
	walk(S, WORKER, [Vector2(6.3, SROW + 1.55) + o, Vector2(14.6, SROW + 1.55) + o], 0.5 - 0.5 * osc(1.0), 3.3)   # rack inspector
	_hf(S, 6.2, 2.0, 1, "act_0")                                                             # plant technician
	walk(S, WORKER, [Vector2(19.7, 7.0) + o, Vector2(19.7, 5.3) + o, Vector2(19.4, 5.0) + o], float(trk([[0.40, 0.0], [0.46, 1.0], [0.58, 1.0], [0.64, 0.0]])))
	_hf(S, 14.6, 7.6, 3, "idle")                                                              # fire watch
	walk(S, WORKER, [Vector2(5.9, 3.3) + o, Vector2(5.9, 4.6) + o], 0.5 + 0.5 * osc(1.0, 0.6))  # crane watch at the aisle end
	_hf(S, 16.2, 4.4, 2, "act_0")                                                            # queue check


static func _hg_marks() -> void:
	var c := _cr(PH)
	if FOCUS != "hangar":
		_hm(26, _bx(1), NROW, 7.2, "STORAGE HANGAR - TWO-HIGH STACKING RACKS - 24 INTERCEPTORS - SEE THE HANGAR SHEET")
		_hm(27, float(c.x), AYC, 7.6, "TRACKED STACKER CRANE - RACKS NEW AIRFRAMES - FETCHES THE NEXT ONE TO THE DEPARTURE QUEUE")
		return
	_hm(1, _bx(1), NROW, 7.2, "STACKING RACKS - TWO ROWS OF SIX BAYS - TWO CRADLES HIGH - 24 INTERCEPTORS - 12 LOWER 12 UPPER")
	_hm(2, float(c.x), AYC, 7.6, "TRACKED STACKER CRANE - CRAWLER UNITS IN FLOOR GUIDE RAILS - TWIN MASTS - HOISTED CARRIAGE")
	_hm(3, float(c.x) + 0.6, AYC + float(c.fe), float(c.zb) + 1.2, "TELESCOPING FORKS - THREE STAGES - SLIDE UNDER THE BELLY BETWEEN THE CRADLE PADS - LIFT 15 CM")
	_hm(4, _bx(4), SROW, ZUP + 2.6, "UPPER CRADLES - CRANE TAKES ONE DOWN TO A FREE LOWER CRADLE OR STRAIGHT TO THE QUEUE")
	_hm(5, _bx(5), NROW, 0.6, "FREE LOWER CRADLE - THE LOWER LEVEL HOLDS THE NEXT ONES OUT")
	_hm(6, _bx(2), SROW - 0.6, RA + 0.6, "CRADLE LOCKS - CLAMP THE CHINE PADS - OPEN ONLY WHILE THE CRANE LIFTS")
	_hm(7, _bx(0), NROW - 1.25, ZUP + 2.4, "GROUND POWER AND CHILLED-AIR UMBILICAL TO EVERY CRADLE - KEPT WARM READY TO LAUNCH")
	_hm(8, RK0 + 0.06, NROW + 1.25, ZUP + 2.1, "STATUS LAMP PER CRADLE - GREEN READY AND WARM - AMBER UNPLUGGED OR MOVING - DARK EMPTY")
	_hm(9, QX, QA, 2.6, "DEPARTURE QUEUE TAIL - CRANE SETS THE NEXT ONE HERE - THE QUEUE RUNS ON THROUGH THE DOOR BAY")
	_hm(10, AX, QA, 3.2, "ARRIVAL STATION - LINE CART BACKS IN WITH A NEW AIRFRAME - CRANE LIFTS IT OFF - CART GOES BACK")
	_hm(11, HX + 0.3, 1.5, 2.6, "POWER AND CONDITIONING PLANT - 400 HZ GROUND POWER AND CHILLED AIR - TRAYS TO EVERY RACK LEVEL")
	_hm(12, 9.0, SROW + 1.55, 4.4, "INSPECTION WALKWAY AT THE UPPER LEVEL - LADDERS ON EVERY RACK END")
	_hm(13, 14.9, 6.0, 1.8, "FIRE STATION - FOAM MONITOR - HOSE REEL - DELUGE PIPE OVER EACH RACK - FOAM GENERATORS ON THE WALL")
	_hm(14, 12.0, AYC + 0.85, 0.1, "CRANE GUIDE RAILS - BUFFER STOPS - POSITION MARKS")
	_hm(15, 16.0, 11.6, 1.4, "DOOR BAY - LAID OPEN - QUEUE HEAD AND DROP SLOT - COLD LINE BEHIND THE WALL WEST OF THE DOOR")
	_hm(17, QX, 10.0, 5.3, "TRANSFER MONORAIL - LIFTS THE QUEUE HEAD OUT TO THE CAROUSEL - BRINGS THE RETURNER BACK")
	_hm(16, 13.0, 10.0, 7.35, "ROCK RIM - HANGAR IS 58 X 40 M BEHIND THE NORTH WALL - THE RAMP TUBE CLIMBS OVER ITS ROOF")


static func _hg_hall(S: Array) -> void:
	_shell(S)
	_rails(S)
	_rack_row(S, 0)
	_rack_row(S, 1)
	_crane(S, _cr(PH))
	_door(S, float(trk([[0.16, 0.0], [0.24, 1.0], [0.64, 1.0], [0.72, 0.0]])))
	_plant(S)
	_crew(S)
	var Sx: Array = []
	_movers(Sx)
	S.append_array(_hclip(Sx, 14.0))
	var c := _cr(PH)
	mark(1, _bx(1), NROW, 7.2, "STACKING RACKS - TWO ROWS OF SIX BAYS - TWO CRADLES HIGH - 24 INTERCEPTORS - 12 LOWER 12 UPPER")
	mark(2, float(c.x), AYC, 7.9, "TRACKED STACKER CRANE - CRAWLER UNITS IN FLOOR GUIDE RAILS - TWIN MASTS - HOISTED CARRIAGE")
	mark(3, float(c.x) + 0.6, AYC + float(c.fe), float(c.zb) + 1.2, "TELESCOPING FORKS - THREE STAGES - SLIDE UNDER THE BELLY BETWEEN THE CRADLE PADS - LIFT 15 CM")
	mark(4, _bx(4), SROW, ZUP + 2.6, "UPPER CRADLES - CRANE TAKES ONE DOWN TO A FREE LOWER CRADLE OR STRAIGHT TO THE QUEUE")
	mark(5, _bx(5), NROW, 0.6, "FREE LOWER CRADLE - LOWER LEVEL HOLDS THE NEXT ONES OUT")
	mark(6, _bx(2), SROW - 0.6, RA + 0.6, "CRADLE LOCKS - CLAMP THE CHINE PADS - OPEN ONLY WHILE THE CRANE LIFTS")
	mark(7, _bx(0), SROW + 1.25, 2.4, "GROUND POWER AND CHILLED-AIR UMBILICAL TO EVERY CRADLE - KEPT WARM READY TO LAUNCH")
	mark(8, RK0 + 0.06, SROW - 1.25, 2.1, "STATUS LAMP PER CRADLE - GREEN READY AND WARM - AMBER UNPLUGGED OR MOVING - DARK EMPTY")
	mark(9, QX, QB, 2.6, "DEPARTURE QUEUE - THREE CARTS - ONE LEAVES PER SHOT FOR THE CAROUSEL LOADER")
	mark(10, AX, 9.0, 0.6, "ARRIVAL LANE - NEW FOLDED AIRFRAMES FROM THE PULSE LINE TEST AND FOLD STATION")
	mark(11, AX, NROW - 1.0, 0.7, "ARRIVAL STATION - CRANE LIFTS THE NEW AIRFRAME OFF ITS CART - THE CART BECOMES THE NEXT QUEUE TAIL")
	mark(12, 18.0, HDOOR, 5.6, "ROLL-UP BLAST DOOR IN THE FLOOR NORTH WALL - DOOR 14-17 - THE CAROUSEL LOADER IS BEYOND")
	mark(13, 16.5, 0.4, 2.6, "POWER AND CONDITIONING PLANT - 400 HZ GROUND POWER AND CHILLED AIR - TRAYS TO EVERY RACK LEVEL")
	mark(14, 9.0, SROW + 1.55, 4.4, "INSPECTION WALKWAY AT THE UPPER LEVEL - LADDERS ON EVERY RACK END")
	mark(15, 15.0, 7.5, 1.8, "FIRE STATION - FOAM MONITOR - HOSE REEL - FOAM DELUGE PIPE OVER EACH RACK - GENERATORS ON THE WALLS")
	mark(16, 15.0, 10.9, 2.4, "CRANE CONTROL ROOM - CRANE RUNS ITSELF - CONTROLLER WATCHES AND HOLDS")
	mark(17, 9.5, 12.0, 7.35, "ROCK - THE WEAPONS LIFT SHAFT AND THE RAMP TUBE FOOT - THE RAMP CLIMBS OVER THE HANGAR ROOF")
	mark(18, 10.0, AYC + 0.85, 0.1, "CRANE GUIDE RAILS - BUFFER STOPS - POSITION MARKS")


## Cut-rock texture on the top of the rock blocks (as the rock round the hall).
static func _rock_tex(S: Array, x0: float, x1: float, y0: float, y1: float) -> void:
	var gm := M.part(S, 1)
	var n := int((x1 - x0) * (y1 - y0) * 5.0)
	for i in n:
		var hx := fposmod(sin(float(i) * 12.9898 + x0) * 43758.5453, 1.0)
		var hy := fposmod(sin(float(i) * 78.233 + y0) * 12543.1234, 1.0)
		var p := Vector3(lerpf(x0, x1, hx), lerpf(y0, y1, hy), WHM + 0.02)
		var c := Color8(84, 78, 68) if i % 3 == 0 else (Color8(38, 35, 31) if i % 3 == 1 else Color8(66, 62, 54))
		ln(gm, p, p + Vector3(0.18 + 0.2 * hx, 0.0, 0.0), c, Vector3(0, 0, 1))
		ln(gm, p + Vector3(0, 0.04, 0), p + Vector3(0.1 + 0.15 * hy, 0.04, 0.0), c, Vector3(0, 0, 1))


# ================================================================== attached to the live Basilisk floor
## The hangar drawn in the Basilisk floor's own coordinates (floor = view - (2.5, 13)): an open tube behind the north
## wall, rect [2.9, 20, -13, -3] (seen over the rock rim, which hides its south 2.25 tiles at floor level), and the
## door bay [11.5, 17.5, -3, 0] as a roofed room seen through the floor's north wall door [14, 17].
const OX := -2.5
const OY := -13.0


static func _hm(n: int, x: float, y: float, z: float, text: String) -> void:
	mark(n + (100 if FOCUS == "hangar" else 0), x + OX, y + OY, z, text)


static func _hf(S: Array, x: float, y: float, k: int, fr := "idle", z := 0.0) -> void:
	fig(S, WORKER, x + OX, y + OY, k, fr, z)


static func hg_build(S: Array, _t: Dictionary) -> void:
	var T0 := _T
	_T = M.sub(T0, Vector3(OX * 4.0, OY * 4.0, 0.0))
	var pt := M.part(S, 0)
	bx(pt, HX, 22.5, 0.0, 10.0, -0.5, 0.0, Color8(96, 100, 96), Vector3.ZERO, {"edge": false})
	# the door bay laid open right up to the floor's north wall (view y 13), the cold line behind the wall west of the door
	bx(pt, BX0, 22.5, 10.0, 13.0, -0.5, 0.0, Color8(96, 100, 96), Vector3.ZERO, {"edge": false})
	var gd := M.part(S, -1)
	pg(gd, [Vector3(BX0 + 0.1, 11.9, 0.01), Vector3(16.4, 11.9, 0.01), Vector3(16.4, 12.95, 0.01), Vector3(BX0 + 0.1, 12.95, 0.01)], Color8(70, 92, 118))
	for q in [[QX - 0.5, QX + 0.5, QB - 0.9, QB + 0.9], [QX - 0.5, QX + 0.5, QC - 0.9, QC + 0.9], [AX - 0.5, AX + 0.5, 10.2, 13.0]]:
		for e2 in [[q[0], q[2], q[1], q[2]], [q[1], q[2], q[1], q[3]], [q[1], q[3], q[0], q[3]], [q[0], q[3], q[0], q[2]]]:
			ln(gd, Vector3(e2[0], e2[1], 0.01), Vector3(e2[2], e2[3], 0.01), YEL, Vector3(0, 0, 1))
	# the rock block round the weapons lift shaft and the ramp tube foot (left open over the ramp mouth)
	for rb in [[HX, 10.5, 10.0, 13.0], [13.5, BX0, 10.0, 13.0], [10.5, 13.5, 10.0, 10.94], [10.5, 13.5, 12.0, 13.0]]:
		bx(pt, rb[0], rb[1], rb[2], rb[3], 0.0, WHM, ROCKC, Vector3.ZERO, {"edge": false})
		_rock_tex(S, rb[0], rb[1], rb[2], rb[3])
	pg(pt, [Vector3(BX0 + 0.01, 10.0, 0.0), Vector3(BX0 + 0.01, 13.0, 0.0), Vector3(BX0 + 0.01, 13.0, WHM), Vector3(BX0 + 0.01, 10.0, WHM)], WALLC, Vector3(1, 0, 0))
	pg(pt, [Vector3(HX, 10.01, 0.0), Vector3(BX0, 10.01, 0.0), Vector3(BX0, 10.01, WHM), Vector3(HX, 10.01, WHM)], WALLC, Vector3(0, -1, 0))
	bx(pt, HX - 0.3, HX, -0.3, 10.0, 0.0, WHM, WALLC, Vector3.ZERO, {"edge": false})
	bx(pt, HX - 0.3, 22.5, -0.3, 0.0, 0.0, WHM, WALLC, Vector3.ZERO, {"edge": false})
	var gm := M.part(S, -1)
	for k in 15:   # floor slab joints
		ln(gm, Vector3(HX + k * 1.0, 0.0, 0.01), Vector3(HX + k * 1.0, 10.0, 0.01), Color8(84, 88, 84), Vector3(0, 0, 1))
	for k in 6:
		pg(pt, [Vector3(6.5 + k * 2.4, 0.01, 5.9), Vector3(6.9 + k * 2.4, 0.01, 5.9), Vector3(6.9 + k * 2.4, 0.01, 6.2), Vector3(6.5 + k * 2.4, 0.01, 6.2)], LAMP, Vector3(0, 1, 0))
		ln(pt, Vector3(HX + 0.01, 0.5 + k * 1.6, 0.0), Vector3(HX + 0.01, 0.5 + k * 1.6, WHM), WALLC.darkened(0.2), Vector3(1, 0, 0))
	ln(pt, Vector3(HX, 0.02, 6.9), Vector3(20.0, 0.02, 6.9), FOAMC, Vector3(0, 1, 0))
	ln(pt, Vector3(HX, 0.02, 6.6), Vector3(20.0, 0.02, 6.6), FUELC, Vector3(0, 1, 0))
	for x in [8.0, 12.0, 16.0]:
		foam_gen(pt, "n", x)
	_rails(S)
	_rack_row(S, 0)
	_rack_row(S, 1)
	_crane(S, _cr(PH))
	_plant(S)
	_movers(S)
	_crew(S)
	_T = T0
	_hg_marks()


## Door bay contents seen through the floor's north wall door (the main floor's hangar room calls this).
static func hg_bay(S: Array) -> void:
	pass
