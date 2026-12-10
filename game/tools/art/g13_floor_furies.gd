extends "res://tools/art/g13_floor_kit.gd"
## G13 air wing, UA-05 FURIES DRONE FLOOR, round 3 (owner: "the layout isnt well thought out + the loading/launching
## system is cheesy/generic needs a more advanced feel and tactile realistic launching mechanism (revolver style)").
## One planned flow, numbered in order on the sheet:
##   1 production cells (south band) -> 2 canistering (east end of the chain) -> 3 canister store behind the roll door
##   (north wall x 16..19) -> 4 magazine load station -> 5 chain magazine -> 6 transfer gantry -> 7..9 twin revolver
##   launchers in front of the west gate -> 10 launch barrels into the central tube -> 13 recovery cell (north wall) ->
##   14 recovery line -> 15 re-canistering -> cart back to 4. Spent shells: ejection chute -> 11 conveyor -> 2.
## Aisles: east-west y 8.5..9.4, north-south cart lane x 16..18.4, north aisle y 4.3..4.9.
## Reference notes: .plan/g13/vtol/floors/tmp/fl-furies-4/research.md (revolver cannon, Geneva drive, carousel
## loaders, Mk 41 canisters, Coyote pneumatic tube launch). No single machine copied.
##
## LOOP TIMING (PH, 32 frames). One revolver BEAT = 0.25 (8 frames); revolver B runs half a beat behind A.
##   beat u (0..1)  .00-.25 index: Geneva crank turns once, drum steps 36 deg (pawl lifted .00-.25, drops .25-.32)
##                  .30-.42 breech block swings shut, lugs turn in .42-.48
##                  .50     FIRE: fast valve, gas flash at the breech and the vent, cap blows off, drone leaves
##                  .50-.56 recoil into the buffers, run out .56-.75
##                  .55-.58 lugs out, breech swings open .58-.70
##                  .35-.65 rammer pushes the next canister into the bottom chamber; the spent shell goes out the front
##                  .65-.72 ejector clears the shell onto the ejection cradle, .72-.90 it rolls down the chute
##   drone flight   one beat from the shot: out of the muzzle, arms / wings open, climbs out over the tube rim
##   transfer       window j = 0..7 starts at TW0 + j / 8; even j serves A, odd j serves B; in window v (0..1):
##                  at the chain .00-.10, pull out west .10-.25, turn .25-.40, across to the tray .40-.55,
##                  lower .55-.65, release .65-.70, home .70-1.00; the chain steps one pitch .20-.90 (8 a loop)
##   spent shells   land on the conveyor at u .90, ride east at SPV tiles a loop into canistering
##   recovery       drone drops into the funnel .02-.08, chute to the belt head .08-.14; belt indexes .62-.72
##   retool         cell 4 Harpy -> Halo .18-.42 and back .70-.94 (a cart swaps the fixture)
##   carts          production -> canistering, canistering -> store, store -> load station, re-canistering -> load
##   weapons lift   16 m shaft (shared with the furies_lift view): the cart rides it up with a full nose and charge
##                  pack .05-.13 and down with the empty frame .86-.97; door .20-.26 / .52-.58; cart out .26-.48,
##                  back .56-.78

const BEAT := 0.25
const TW0 := 0.175
const YA := 6.1            # revolver A axis, tiles
const YB := 7.9            # revolver B axis
const DX0 := 1.875         # drum front (west) face
const DX1 := 2.525         # drum breech (east) face
const DXM := 2.2           # drum centre x
const ZC := 4.1            # drum axle height, m
const RCH := 1.5           # chamber pitch radius, m
const RDR := 1.88          # drum outer radius, m
const ZFEED := 2.6         # bottom (feed) chamber and feed tray, m
const ZTOP := 5.6          # top (firing) chamber and barrel, m
const BMZ := -2.4          # muzzle x (in the central tube)
const NCH := 12
const HC := 6               # feed chamber index (bottom); a canister fires HC beats after it is rammed
const TRAYX := 3.95        # canister centre waiting on the feed tray
const YL := 7.0            # chain plane
const CX0 := 4.95          # chain column 0 (pickup) x
const NCOL := 14
const CSP := 0.5
const ZT := 6.2
const ZB := 2.9
const ZR := 2.0
const NCAR := 48
const CANL := 2.3
const CANR := 0.25
const SPV := 5.6           # spent conveyor speed, tiles a loop
const C_HARPY := Color8(226, 182, 50)
const C_STRIX := Color8(196, 60, 48)
const C_HALO := Color8(70, 150, 220)
const CAN_C := Color8(112, 132, 70)
const GAS := Color8(90, 150, 96)
## Loadouts along the chain, period 8 (8 shots a loop keeps the colours seamless): [drone, mode].
const PAT := [["harpy", 0], ["halo", 0], ["harpy", 2], ["strix", 0], ["harpy", 1], ["strix", 2], ["harpy", 0], ["halo", 2]]

static var _path: Array = []
static var _plen := 0.0
static var _nload := -1
## Hooks for the per-type launch loops (g13_floor_furies_life.gd): the featured canister serial and its drone.
static var FEAT_G := -9999
static var FEAT_KIND := "harpy"
static var FEAT_MODE := 0
static var PROD_X := 7.2          # the production cell the cart serves (cell 2, Strix)
static var PROD_KIND := "strix"
static var LABELS := true
static var NCUT: Array = []
static var NGAPS: Array = [[5, 7], [7, 8], [16, 19]]   # north-wall runs the wall services skip (the store view cuts 9..20)


static func spec() -> Dictionary:
	var paint: Array = []
	paint += rect_segs(0.9, 5.4, 4.6, 8.6, GREENP)                 # launcher bay
	paint += hatch_segs(1.1, 6.75, 4.5, 7.25, PAINT_DIM)
	paint += rect_segs(4.6, 6.4, 12.4, 7.6, PAINT_DIM, 0.5)        # chain magazine
	paint += rect_segs(0.6, 8.6, 16.0, 9.4, PAINT, 0.6)            # east-west aisle
	paint += rect_segs(16.0, 0.2, 18.4, 13.8, PAINT, 0.6)          # cart lane to the store
	paint += rect_segs(7.0, 4.3, 16.0, 4.9, PAINT_DIM, 0.6)        # north aisle
	paint += rect_segs(4.6, 9.6, 15.9, 11.6, PAINT_DIM, 0.5)       # production band
	paint += rect_segs(12.6, 5.7, 15.8, 8.4, PAINT_DIM, 0.5)       # canistering
	return {
		"name": "UA-05 FURIES DRONE FLOOR", "file": "floor_furies", "frames": 32, "key": 13, "paint": paint, "hall": _hall_build,
		"tubes": [
			{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _barrels},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _wlift, "cross": _wlift_cross},
			{"kind": "room", "axis": "n", "rect": [16.0, 19.0, -5.0, 0.0], "gate": [16, 19], "hd": 5.0, "build": _store, "cross": _store_cross},
		],
		"closeups": [
			{"at": [1.6, 7.0, 5.0], "size": [860, 330], "frame": 13, "title": "TWIN REVOLVER LAUNCHERS - A FIRES WHILE B INDEXES - GENEVA STAR - PAWL - BREECH - RAMMER - BARRELS INTO THE TUBE"},
			{"at": [4.4, 7.0, 3.6], "size": [430, 260], "frame": 22, "title": "TRANSFER GANTRY - CHAIN TO FEED TRAY"},
			{"at": [8.6, 1.6, 2.4], "size": [430, 260], "frame": 3, "title": "RECOVERY CELL - FUNNEL - RECOVERY LINE"},
			{"at": [14.0, 8.4, 1.4], "size": [430, 260], "frame": 9, "title": "CANISTERING - CARTS TO THE STORE AND BACK"},
			{"at": [10.0, 10.6, 1.4], "size": [430, 260], "frame": 9, "title": "MOVABLE ROBOT CELLS - ONE RETOOLED TO HALO"},
		],
		"strip_at": [2.4, 7.0, 4.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 22, "text": "1 TRANSFER GANTRY PULLS A CANISTER OFF THE CHAIN - TURNS IT - LAYS IT ON THE FEED TRAY", "at": [4.2, 6.6, 3.4]},
			{"frame": 13, "text": "2 RAMMER PUSHES IT INTO THE BOTTOM CHAMBER - THE SPENT SHELL GOES OUT THE FRONT"},
			{"frame": 17, "text": "3 GENEVA CRANK TURNS THE DRUM ONE CHAMBER - PAWL LIFTED"},
			{"frame": 19, "text": "4 PAWL DROPS IN - BREECH BLOCK SWINGS SHUT AND THE LUGS LOCK"},
			{"frame": 20, "text": "5 FAST VALVE OPENS - COLD GAS - CAP BLOWS OFF - THE DRONE LEAVES THE BARREL"},
			{"frame": 22, "text": "6 OUT IN THE CENTRAL TUBE IT OPENS ITS ARMS AND CLIMBS AWAY", "at": [-2.5, 6.0, 9.0]},
			{"frame": 23, "text": "7 BREECH OPENS - SPENT SHELL ROLLS DOWN THE CHUTE TO THE CONVEYOR BACK TO CANISTERING"},
			{"frame": 4, "text": "8 A DRONE COMES HOME DOWN THE RECOVERY CELL ONTO THE RECOVERY LINE", "at": [8.6, 1.4, 2.6]},
		],
	}


# ================================================================== types, canisters, timing
static func skind(g: int) -> String:
	return FEAT_KIND if g == FEAT_G else String(PAT[posmod(g, 8)][0])


static func smode(g: int) -> int:
	return FEAT_MODE if g == FEAT_G else int(PAT[posmod(g, 8)][1])


static func kcol(k: String) -> Color:
	return C_HARPY if k == "harpy" else (C_STRIX if k == "strix" else C_HALO)


static func mcol(m: int) -> Color:
	return [OLIVE, RED, Color8(150, 240, 255)][clampi(m, 0, 2)]


## A canister centred at c (tiles, m) along yaw / pitch: green tube, type-coloured cap on +f with a loadout dot.
## cap = false draws a spent shell (cap blown off, dark open mouth).
static func can(pt: Dictionary, c: Vector3, yaw: float, pit: float, g: int, cap := true) -> void:
	var T2 := M.sub(_T, w(c), yaw, pit)
	L.cylf(pt, T2, -CANL * 0.5, CANL * 0.5, CANR, 0.0, L.rp(CAN_C if cap else Color8(84, 96, 60)), 8)
	L.cylf(pt, T2, -CANL * 0.5 - 0.04, -CANL * 0.5, CANR + 0.02, 0.0, L.rp(STEEL_D), 8)
	if cap:
		L.cylf(pt, T2, CANL * 0.5, CANL * 0.5 + 0.06, CANR + 0.05, 0.0, L.rp(kcol(skind(g))), 8)
		L.cylf(pt, T2, CANL * 0.5 + 0.06, CANL * 0.5 + 0.09, 0.12, 0.0, L.rp(mcol(smode(g))), 6)
		if g == FEAT_G:
			glow(pt, c + Vector3(cos(yaw) * 0.3, sin(yaw) * 0.3, 0.0), 0.7, Color(1.0, 1.0, 0.85, 0.35))
	else:
		L.cylf(pt, T2, CANL * 0.5 - 0.02, CANL * 0.5 + 0.01, CANR - 0.04, 0.0, L.rp(Color8(24, 26, 24)), 8)


static func bu(R: int) -> float:
	var v := PH / BEAT - 0.5 * R
	return v - floor(v)


static func bc(R: int) -> int:
	return int(floor(PH / BEAT - 0.5 * R))


static func ry(R: int) -> float:
	return YA if R == 0 else YB


## Serial rammed into revolver R at its beat c (it fires 5 beats later).
static func ram_g(R: int, c: int) -> int:
	return 2 * (c - 1) + R


static func recoil(R: int) -> float:
	var u := bu(R)
	return ss(0.5, 0.53, u) * (1.0 - ss(0.56, 0.75, u))


static func swing(R: int) -> float:   # breech block 0 shut .. 1 open
	var u := bu(R)
	return 1.0 - ss(0.3, 0.42, u) + ss(0.58, 0.7, u)


static func lugs(R: int) -> float:    # 0 out .. 1 locked
	var u := bu(R)
	return ss(0.42, 0.48, u) * (1.0 - ss(0.55, 0.58, u))


static func pawl_up(R: int) -> float:
	var u := bu(R)
	return 1.0 - ss(0.25, 0.32, u) if u < 0.5 else ss(0.94, 1.0, u)


static func ram_p(R: int) -> float:
	return ss(0.35, 0.65, bu(R))


## Transfer window index J (serves revolver J % 2 and carries serial J) and the phase v in it.
static func tw_j() -> int:
	return int(floor((PH - TW0) / 0.125))


static func tw_v() -> float:
	var v := (PH - TW0) / 0.125
	return v - floor(v)


## Chain count: pitches advanced (dwells while the gantry grips, one pitch .20-.90 of each window).
static func chain_c() -> float:
	return float(tw_j()) + ss(0.2, 0.9, tw_v())


# ================================================================== chain geometry (path in the plane y = YL)
static func _chain_path() -> void:
	if not _path.is_empty():
		return
	var pts: Array = [Vector2(CX0, ZR)]
	for c in NCOL:
		var x := CX0 + c * CSP
		var up := c % 2 == 0
		if c > 0:
			pts.append(Vector2(x, ZB if up else ZT))
		pts.append(Vector2(x, ZT if up else ZB))
		if c < NCOL - 1:
			var xc := x + CSP * 0.5
			var zc := ZT if up else ZB
			for k in range(1, 8):
				var a := PI - PI * k / 8.0
				pts.append(Vector2(xc + cos(a) * CSP * 0.5, zc + (sin(a) if up else -sin(a)) * 1.0))
	pts.append(Vector2(CX0 + (NCOL - 1) * CSP, ZR))
	pts.append(Vector2(CX0, ZR))
	_path = pts
	_plen = 0.0
	for i in pts.size() - 1:
		_plen += _seg(pts[i], pts[i + 1])


static func _seg(a: Vector2, b: Vector2) -> float:
	return Vector2((b.x - a.x) * 4.0, b.y - a.y).length()


## Point on the closed chain path at arc a metres from the start: Vector2(x tiles, z m).
static func chain_pt(a: float) -> Vector2:
	_chain_path()
	a = fposmod(a, _plen)
	var run := 0.0
	for i in _path.size() - 1:
		var sl := _seg(_path[i], _path[i + 1])
		if a <= run + sl:
			return (_path[i] as Vector2).lerp(_path[i + 1], (a - run) / maxf(sl, 0.0001))
		run += sl
	return _path[0]


static func pitch() -> float:
	_chain_path()
	return _plen / NCAR


static func a_pick() -> float:
	return ZFEED - ZR


## Carrier distance (pitches past the pickup) of the load station: the carrier nearest x 11.2 at the bottom bends.
static func n_load() -> int:
	if _nload < 0:
		var best := 1e9
		for d in range(4, NCAR - 6):
			var p := chain_pt(a_pick() + d * pitch())
			var e := absf(p.x - 11.2) * 4.0 + absf(p.y - ZB)
			if e < best:
				best = e
				_nload = d
	return _nload


# ================================================================== the twin revolver launchers (the heart of the floor)
static func _revolver(S: Array, R: int) -> void:
	var pt := M.part(S, 1)
	var Y := ry(R)
	var u := bu(R)
	var c := bc(R)
	var rx := recoil(R) * 0.04
	# fixed parts: floor rails, buffer stop, breech portal (posts and top beam)
	var gm := M.part(S, -1)
	for e: float in [-0.22, 0.22]:
		pg(gm, [Vector3(1.6, Y + e - 0.04, 0.0), Vector3(2.75, Y + e - 0.04, 0.0), Vector3(2.75, Y + e + 0.04, 0.0), Vector3(1.6, Y + e + 0.04, 0.0)], STEEL_L)
	bx(pt, 2.8, 3.0, Y - 0.32, Y + 0.32, 0.0, 0.95, STEEL_D)
	haz(pt, Vector3(3.0, Y - 0.32, 0.8), Vector3(3.0, Y + 0.32, 0.8), 6, Vector3(1, 0, 0))
	bx(pt, 2.64, 2.78, Y - 0.62, Y - 0.5, 0.0, 6.6, GUN)                          # portal post (far side only)
	beam(pt, Vector3(2.71, Y - 0.56, 3.0), Vector3(2.71, Y - 0.2, 6.35), 0.1, 0.1, GUN)
	for e: float in [-1.0, 1.0]:
		var yb := Y + e * 0.2
		L.cylf(pt, M.sub(_T, w(Vector3(2.72, yb, 0.55)), 0.0), -0.24, 0.24, 0.15, 0.0, L.rp(STEEL), 8)
		rod(pt, Vector3(2.6 + rx, yb, 0.55), Vector3(2.66, yb, 0.55), 0.05, STEEL_L)
	bx(pt, 2.6, 2.78, Y - 0.6, Y + 0.6, 6.35, 6.62, GUN)
	haz(pt, Vector3(2.78, Y - 0.6, 6.48), Vector3(2.78, Y + 0.6, 6.48), 10, Vector3(1, 0, 0))
	# recoiling carriage with trunnion A-frames at both drum ends
	bx(pt, 1.75 + rx, 2.6 + rx, Y - 0.34, Y + 0.34, 0.12, 0.8, STEEL_D)
	for x: float in [DX0 - 0.05, DX1 + 0.05]:
		for e: float in [-0.3, 0.3]:
			beam(pt, Vector3(x + rx, Y + e, 0.8), Vector3(x + rx, Y, ZC), 0.16, 0.16, GUN)
	# the drum: 10 chambers, end rings, Geneva star on the breech hub
	var Td := M.sub(_T, w(Vector3(DXM + rx, Y, ZC)), 0.0)
	L.cylf(pt, Td, -1.3, 1.3, RDR, 0.0, L.rp(Color8(74, 80, 80)), 20)
	for f: float in [-1.32, 1.2, -0.06]:
		L.cylf(pt, Td, f, f + 0.12, RDR + 0.05, 0.0, L.rp(STEEL_L if f > -1.0 else STEEL), 20)
	L.cylf(pt, Td, -1.55, 1.52, 0.2, 0.0, L.rp(STEEL_L), 8)
	var s := ss(0.0, 0.25, u)
	var star := TAU / NCH * (1.0 - s)
	for p in NCH:
		var q := float(p) + 1.0 - s
		var phi := PI * 0.5 - TAU / NCH * q
		var oy := cos(phi) * RCH
		var oz := sin(phi) * RCH
		var loaded := (p >= 1 and p <= HC - 1) or (p == 0 and u < 0.5) or (p == HC and u >= 0.65)
		var spent := (p > HC) or (p == 0 and u >= 0.5) or (p == HC and u < 0.35)
		L.cylf(pt, Td, 1.3, 1.32, 0.33, oz, L.rp(STEEL_D), 10, {}, -1.0, oy)
		if loaded:
			var g := ram_g(R, c - (HC - p))
			L.cylf(pt, Td, 1.3, 1.37, 0.31, oz, L.rp(kcol(skind(g))), 10, {}, -1.0, oy)
			L.cylf(pt, Td, 1.37, 1.4, 0.1, oz, L.rp(mcol(smode(g))), 6, {}, -1.0, oy)
			if g == FEAT_G:
				glow(pt, Vector3(DX1 + 0.1 + rx, Y + oy / 4.0, ZC + oz), 0.7, Color(1.0, 1.0, 0.85, 0.4))
		elif spent:
			L.cylf(pt, Td, 1.3, 1.33, 0.25, oz, L.rp(Color8(26, 28, 26)), 10, {}, -1.0, oy)
		# chamber status lamp on the rim and the locking notch over it
		var lc := Color8(70, 210, 90) if loaded else Color8(200, 60, 40)
		if p == 0 and u >= 0.3 and u < 0.5:
			lc = Color8(250, 190, 60)
		var lp := Vector3(1.42, cos(phi + 0.26) * 1.72, sin(phi + 0.26) * 1.72)
		L.bx(pt, Td, 1.38, 1.44, lp.y - 0.06, lp.y + 0.06, lp.z - 0.06, lp.z + 0.06, L.rp(lc))
		L.bx(pt, Td, 0.95, 1.2, cos(phi) * (RDR + 0.02) - 0.07, cos(phi) * (RDR + 0.02) + 0.07, sin(phi) * (RDR + 0.02) - 0.07, sin(phi) * (RDR + 0.02) + 0.07, L.rp(Color8(30, 32, 32)))
	L.cylf(pt, Td, 1.33, 1.42, 0.6, 0.0, L.rp(STEEL_L), 10)
	for k in NCH:
		var a := PI * 0.5 - TAU / NCH * (float(k) + 0.5) + star
		M.dline(pt, Td, Vector3(1.43, cos(a) * 0.24, sin(a) * 0.24), Vector3(1.43, cos(a) * 0.6, sin(a) * 0.6), Color8(30, 30, 30), Vector3(1, 0, 0))
	# Geneva drive: gearbox under the hub, locking disc and crank; the pin rides in a star slot during the index
	L.bx(pt, Td, 1.42, 1.8, -0.24, 0.24, -1.15, -0.75, L.rp(BLUE))
	L.cylf(pt, Td, 1.8, 1.86, 0.34, -0.98, L.rp(STEEL), 10)
	var th := PI * 0.5 + TAU * (u - 0.125)
	var pin := Vector3(1.88, cos(th) * 0.42, -0.98 + sin(th) * 0.42)
	L.beam(pt, Td, Vector3(1.88, 0.0, -0.98), pin, 0.1, 0.06, L.rp(YEL))
	L.cylf(pt, Td, 1.86, 1.95, 0.07, pin.z, L.rp(STEEL_L), 6, {}, -1.0, pin.y)
	_breech(S, R, Y, u, rx)
	_feed(S, R, Y, u, c, rx)


## Breech block on its hinge (swings shut, four lugs turn in), fast valve and hose to the cold-gas accumulator on the
## portal, locking pawl over the drum rim, gas vent hood and uptake.
static func _breech(S: Array, R: int, Y: float, u: float, rx: float) -> void:
	var pt := M.part(S, 1)
	var H := M.sub(_T, w(Vector3(DX1 + 0.01 + rx, Y + 0.12, ZTOP)), -swing(R) * 1.75)
	L.cylf(pt, H, 0.0, 0.42, 0.42, 0.0, L.rp(STEEL), 12, {}, -1.0, -0.48)
	L.cylf(pt, H, 0.42, 0.46, 0.2, 0.0, L.rp(STEEL_L), 8, {}, -1.0, -0.48)
	L.cylz(pt, H, 0.08, 0.0, -0.42, 0.42, 0.1, L.rp(GUN), 8)
	L.bx(pt, H, 0.1, 0.34, -0.5, 0.0, 0.32, 0.44, L.rp(GUN))
	L.bx(pt, H, 0.12, 0.4, -0.72, -0.26, 0.44, 0.72, L.rp(RED))                 # fast valve
	var lk := lugs(R)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5 + lk * 0.45
		var cy := -0.48 + cos(a) * 0.42
		var cz2 := sin(a) * 0.42
		L.bx(pt, H, 0.0, 0.12, cy - 0.07, cy + 0.07, cz2 - 0.07, cz2 + 0.07, L.rp(YEL))
	# accumulator standing beside the portal (outboard side), hose up to the fast valve on the breech block
	var ya := Y - 0.72 if R == 0 else Y + 0.72
	cz(pt, 1.4, ya, 0.0, 0.3, 0.6, STEEL_D, 12)
	cz(pt, 1.4, ya, 0.3, 4.6, 0.5, GAS, 12)
	cz(pt, 1.4, ya, 4.6, 5.0, 0.5, GAS, 12, 0.15)
	cz(pt, 1.4, ya, 2.0, 2.4, 0.53, STEEL_D, 12)
	rod(pt, Vector3(1.4, ya, 5.0), Vector3(1.4, ya, 6.75), 0.08, Color8(40, 42, 40))
	rod(pt, Vector3(1.4, ya, 6.75), Vector3(2.62, Y - 0.1, 6.75), 0.08, Color8(40, 42, 40))
	rod(pt, Vector3(2.62, Y - 0.1, 6.75), Vector3(DX1 + 0.07 + rx, Y - 0.1, ZTOP + 0.72), 0.07, Color8(40, 42, 40))
	# locking pawl: a lever from the portal beam, its tooth drops into the notch over the top chamber
	var up := pawl_up(R)
	var tooth := Vector3(2.47 + rx, Y, ZC + RDR + 0.06 + up * 0.45)
	rod(pt, Vector3(2.68, Y - 0.3, 6.4), tooth, 0.06, YEL)
	bx(pt, tooth.x - 0.04, tooth.x + 0.04, Y - 0.05, Y + 0.05, tooth.z - 0.12, tooth.z + 0.04, ORANGE)
	rod(pt, Vector3(2.68, Y + 0.3, 6.35), tooth + Vector3(0, 0, 0.1), 0.05, STEEL_L)
	# gas vent hood over the barrel root, uptake to the ceiling
	bx(pt, 1.5, 1.85, Y - 0.24, Y + 0.24, 6.05, 6.4, STEEL_D)
	bx(pt, 1.6, 1.75, Y - 0.09, Y + 0.09, 6.4, WHM, STEEL)
	bx(pt, 0.95, 1.05, Y - 0.05, Y + 0.05, 0.0, ZTOP - 0.42, STEEL_D)
	bx(pt, 0.9, 1.1, Y - 0.12, Y + 0.12, ZTOP - 0.5, ZTOP - 0.3, GUN)
	var u2 := u - 0.5
	if u2 >= 0.0 and u2 < 0.13:
		var k2 := 1.0 - u2 / 0.13
		glow(pt, Vector3(DX1 + 0.12, Y, ZTOP), 1.6, Color(0.95, 0.97, 1.0, 0.7 * k2))
		glow(pt, Vector3(1.68, Y, WHM + 0.4), 1.2, Color(0.95, 0.97, 1.0, 0.5 * k2))
		glow(pt, Vector3(1.75, Y, 5.8), 0.9, Color(0.95, 0.97, 1.0, 0.4 * k2))


## Feed tray and chain rammer at the bottom chamber; the spent shell is pushed out of the front onto the ejection
## cradle, then rolls down the chute to the spent conveyor.
static func _feed(S: Array, R: int, Y: float, u: float, c: int, rx: float) -> void:
	var pt := M.part(S, 1)
	bx(pt, 2.78, 4.45, Y - 0.08, Y + 0.08, ZFEED - 0.34, ZFEED - 0.24, STEEL)
	for x: float in [3.0, 4.3]:
		bx(pt, x, x + 0.06, Y - 0.04, Y + 0.04, 0.0, ZFEED - 0.34, STEEL_D)
	bx(pt, 2.9, 4.55, Y - 0.2, Y - 0.12, ZFEED - 0.45, ZFEED - 0.15, YEL)       # rammer chain housing
	bx(pt, 4.45, 4.72, Y - 0.26, Y + 0.1, ZFEED - 0.7, ZFEED + 0.05, BLUE)       # rammer drive
	var rp := ram_p(R)
	var xn := lerpf(TRAYX, DXM + rx, rp)
	var head := 4.34
	if u >= 0.35 and u < 0.65:
		head = xn + CANL / 8.0 + 0.03
	elif u >= 0.65:
		head = lerpf(DX1 + rx + 0.03, 4.34, ss(0.68, 0.95, u))
	bx(pt, head - 0.03, head + 0.06, Y - 0.11, Y + 0.11, ZFEED - 0.22, ZFEED + 0.2, YEL)
	beam(pt, Vector3(head, Y - 0.16, ZFEED - 0.3), Vector3(4.5, Y - 0.16, ZFEED - 0.3), 0.08, 0.08, STEEL_L)
	if u >= 0.03 and u < 0.65:
		can(pt, Vector3(xn, Y, ZFEED), 0.0, 0.0, ram_g(R, c))
	# spent shell
	var sgn := 1.0 if Y < YL else -1.0
	if u >= 0.35 and u < 0.65:
		can(pt, Vector3(minf(DXM + rx, xn - CANL / 4.0), Y, ZFEED), 0.0, 0.0, 0, false)
	elif u >= 0.65 and u < 0.72:
		can(pt, Vector3(lerpf(DXM - CANL / 4.0, 1.45, ss(0.65, 0.72, u)), Y, ZFEED), 0.0, 0.0, 0, false)
	elif u >= 0.72 and u < 0.9:
		var t := ss(0.72, 0.9, u)
		can(pt, Vector3(1.45, lerpf(Y, YL - sgn * 0.02, t), lerpf(ZFEED, 1.15, t)), 0.0, 0.0, 0, false)
	# ejection cradle and chute
	bx(pt, 1.12, 1.8, Y - 0.1, Y + 0.1, ZFEED - 0.36, ZFEED - 0.27, STEEL)
	bx(pt, 1.42, 1.48, Y - 0.04, Y + 0.04, 0.0, ZFEED - 0.36, STEEL_D)
	var y0 := Y + sgn * 0.1
	var y1 := YL - sgn * 0.12
	pg(pt, [Vector3(1.12, y0, ZFEED - 0.3), Vector3(1.8, y0, ZFEED - 0.3), Vector3(1.8, y1, 1.0), Vector3(1.12, y1, 1.0)], Color8(150, 150, 140))
	for x: float in [1.12, 1.8]:
		ln(pt, Vector3(x, y0, ZFEED - 0.12), Vector3(x, y1, 1.18), YEL)


# ================================================================== launch barrels and the shot in the central tube
## Both barrels straddle the west wall: they run from the drum front through sealed ports in the shut gate leaves to
## the muzzle in the tube (cross: drawn whole in the tube layer, clipped at the wall in the hall layer).
static func _barrels(S: Array) -> void:
	var pt := M.part(S, 1)
	for R in 2:
		var Y := ry(R)
		var rx := recoil(R) * 0.04
		var xm := (DX0 + BMZ) * 0.5 + rx
		var Tb := M.sub(_T, w(Vector3(xm, Y, ZTOP)), 0.0)
		var hl := (DX0 - BMZ) * 2.0
		L.cylf(pt, Tb, -hl, hl, 0.36, 0.0, L.rp(STEEL), 12)
		L.cylf(pt, Tb, -hl, -hl + 0.5, 0.46, 0.0, L.rp(STEEL_D), 12)          # muzzle collar
		L.cylf(pt, Tb, hl - 0.6, hl, 0.48, 0.0, L.rp(GUN), 12)                # barrel root at the drum
		for f: float in [-hl + 2.6, -hl + 5.2]:
			L.cylf(pt, Tb, f, f + 0.15, 0.42, 0.0, L.rp(STEEL_L), 12)


static func _tube(S: Array, _t: Dictionary) -> void:
	for R in 2:
		var u := bu(R)
		var d := fposmod(u - 0.5, 1.0)
		var cf := bc(R) if u >= 0.5 else bc(R) - 1
		flight(S, R, d, ram_g(R, cf - HC))


## One launched drone, d = 0..1 beats after its shot: out of the muzzle, cap tumbling away, arms or wings opening,
## pitching up and climbing out over the far rim of the tube.
static func flight(S: Array, R: int, d: float, g: int) -> void:
	var pt := M.part(S, 1)
	var Y := ry(R)
	if d < 0.3:
		glow(pt, Vector3(BMZ - 0.2, Y, ZTOP), 1.2 + 3.0 * d, Color(0.94, 0.96, 0.98, 0.65 * (1.0 - d / 0.3)))
	if d < 0.5:
		var cx := BMZ - 0.3 - 1.1 * d
		var cz2 := ZTOP + 2.0 * d - 16.0 * d * d
		bx(pt, cx - 0.03, cx + 0.03, Y - 0.07, Y + 0.07, cz2 - 0.07, cz2 + 0.07, kcol(skind(g)))
	if d > 0.93:
		return
	var e := 1.0 - pow(1.0 - minf(d * 1.6, 1.0), 2.0)
	var x := BMZ - 0.35 - 3.0 * e
	var z := ZTOP + 1.5 * d + 12.0 * d * d
	var op := ss(0.06, 0.36, d)
	glow(pt, Vector3(x + 0.25, Y, z - 0.6 * d), 0.9, Color(0.94, 0.96, 0.98, 0.3 * (1.0 - d)))
	if g == FEAT_G:   # the drone a life loop follows: a warm halo so it reads against the tube wall
		glow(pt, Vector3(x, Y, z), 1.5, Color(1.0, 0.86, 0.42, 0.5))
	_dfly(S, skind(g), smode(g), x, Y + 0.3 * d * (1.0 if R == 1 else -1.0), z, PI, 1.25 * ss(0.12, 0.6, d), op, d)


## A Furies drone in flight pose at (x, y, z), opening amount op (arms / wings), engine coming on with d.
static func _dfly(S: Array, kind: String, mode: int, x: float, y: float, z: float, yaw: float, pit: float, op: float, d := 1.0) -> void:
	var a := FU.base(kind, mode)
	a.alt = 0.0
	a.arms = op
	a.wing = op
	a.lt = op
	a.thr = ss(0.3, 0.6, d) if kind != "harpy" else 0.0
	a.lit = ss(0.25, 0.45, d) * (1.0 - ss(0.5, 0.8, d))
	a.ph = PH * 8.0
	plane(S, FU, a, x, y, z, yaw, pit)


# ================================================================== spent canisters back to canistering
static func _spent(S: Array) -> void:
	var pt := M.part(S, 1)
	conveyor(pt, 1.2, 12.75, YL, 0.7, 0.9)
	var m0 := int(floor((PH - 0.225) / 0.125))
	for m in range(m0 - 18, m0 + 1):
		var x := 1.45 + SPV * (PH - (0.225 + m * 0.125))
		if x >= 1.45 and x < 12.45:
			can(pt, Vector3(x, YL, 1.15), 0.0, 0.0, 0, false)


# ================================================================== transfer gantry: chain pickup -> feed trays
static func gripper() -> Dictionary:
	var v := tw_v()
	var J := tw_j()
	var Yt := ry(posmod(J, 2))
	var r := {"x": CX0, "y": YL, "z": ZFEED, "yaw": PI * 0.5, "g": J, "has": v >= 0.05 and v < 0.65}
	r.x = float(trk([[0.1, CX0], [0.25, TRAYX], [0.7, TRAYX], [0.85, 4.4], [0.9, 4.4], [1.0, CX0]], false, v))
	r.z = float(trk([[0.25, ZFEED], [0.4, ZFEED + 0.3], [0.55, ZFEED + 0.3], [0.65, ZFEED], [0.72, ZFEED + 0.3], [0.9, ZFEED + 0.3], [1.0, ZFEED]], false, v))
	r.yaw = float(trk([[0.25, PI * 0.5], [0.4, 0.0], [0.7, 0.0], [0.85, PI * 0.5]], false, v))
	r.y = float(trk([[0.4, YL], [0.55, Yt], [0.7, Yt], [0.85, YL]], false, v))
	return r


static func _transfer(S: Array) -> void:
	var pt := M.part(S, 1)
	for y: float in [5.25, 8.75]:
		bx(pt, 5.28, 5.36, y - 0.04, y + 0.04, 0.0, 5.5, STEEL_D)
		bx(pt, 3.55, 5.36, y - 0.04, y + 0.04, 5.5, 5.65, GUN)
		beam(pt, Vector3(5.32, y, 4.2), Vector3(4.4, y, 5.5), 0.08, 0.08, STEEL_D)
	for x: float in [3.6, 5.32]:
		bx(pt, x - 0.04, x + 0.04, 5.2, 8.8, 5.1, 5.3, GUN)
		for y: float in [5.25, 8.75]:
			bx(pt, x - 0.02, x + 0.02, y - 0.02, y + 0.02, 5.3, 5.5, STEEL_D)
	var gr := gripper()
	var gx := float(gr.x)
	var gy := float(gr.y)
	var gz := float(gr.z)
	bx(pt, 3.56, 5.36, gy - 0.05, gy + 0.05, 5.3, 5.45, STEEL)                      # bridge
	bx(pt, gx - 0.12, gx + 0.12, gy - 0.12, gy + 0.12, 5.2, 5.6, ORANGE)           # trolley
	rod(pt, Vector3(gx, gy, 5.2), Vector3(gx, gy, gz + 0.32), 0.06, STEEL_L)       # mast
	var Tg := M.sub(_T, w(Vector3(gx, gy, gz + 0.3)), float(gr.yaw))
	L.bx(pt, Tg, -0.9, 0.9, -0.08, 0.08, 0.0, 0.1, L.rp(YEL))
	for f: float in [-0.7, 0.7]:
		L.bx(pt, Tg, f - 0.06, f + 0.06, -0.3, -0.24, -0.38, 0.05, L.rp(STEEL_D))
		L.bx(pt, Tg, f - 0.06, f + 0.06, 0.24, 0.3, -0.38, 0.05, L.rp(STEEL_D))
	if bool(gr.has):
		can(pt, Vector3(gx, gy, gz), float(gr.yaw), 0.0, int(gr.g))


# ================================================================== chain magazine and its load station
static func _chain(S: Array) -> void:
	_chain_path()
	var pt := M.part(S, 1)
	var x0 := CX0 - 0.35
	var x1 := CX0 + (NCOL - 1) * CSP + 0.35
	for yy: float in [YL - 0.42, YL + 0.42]:
		var x := x0
		while x <= x1 + 0.01:
			if yy < YL or x < x0 + 0.1 or x > x1 - 0.9:
				bx(pt, x, x + 0.07, yy - 0.04, yy + 0.04, 0.0, 6.75, STEEL_D)
			x += 1.0
		bx(pt, x0, x1 + 0.07, yy - 0.05, yy + 0.05, 6.65, 6.85, GUN)
	var cc := chain_c()
	var pit := pitch()
	for c in NCOL - 1:
		var xc := CX0 + c * CSP + CSP * 0.5
		var zc := ZT if c % 2 == 0 else ZB
		for yy: float in [YL - 0.36, YL + 0.36]:
			var Ts := M.sub(_T, w(Vector3(xc, yy, zc)), PI * 0.5)
			L.cylf(pt, Ts, -0.04, 0.04, 0.85, 0.0, L.rp(GUN), 12)
			M.dline(pt, Ts, Vector3(0.05, 0, 0), Vector3(0.05, cos(cc * pit) * 0.8, sin(cc * pit) * 0.8), STEEL_L, Vector3(1, 0, 0))
	for yy: float in [YL - 0.33, YL + 0.33]:
		for i in _path.size() - 1:
			var a: Vector2 = _path[i]
			var b: Vector2 = _path[i + 1]
			ln(pt, Vector3(a.x, yy, a.y), Vector3(b.x, yy, b.y), Color8(40, 40, 38))
	bx(pt, x1 + 0.1, x1 + 0.55, YL - 0.3, YL + 0.3, 0.0, 1.2, BLUE)                   # chain drive
	var base := int(floor(cc + 0.0001))
	var fr := cc - float(base)
	var nl := n_load()
	var dw := fposmod(tw_v() - 0.9, 1.0)                                                # time since the dwell began
	for k in NCAR:
		var d := float(k) + fr
		var p := chain_pt(a_pick() + d * pit)
		ln(pt, Vector3(p.x, YL - 0.33, p.y + 0.3), Vector3(p.x, YL + 0.33, p.y + 0.3), STEEL_L)
		var g := base + NCAR - k
		var off := 0.0
		if k == 0:
			if fr > 0.001 or (dw > 0.15):
				continue
			g = base
		elif k < nl:
			continue
		elif k == nl and fr < 0.001:
			off = -0.75 * (1.0 - ss(0.0, 0.25, dw))
		can(pt, Vector3(p.x, YL + off, p.y), PI * 0.5, 0.0, g)
	_load_station(S, chain_pt(a_pick() + nl * pit), fr < 0.001 and dw < 0.3, base + NCAR - nl + 1)


## Magazine load station on the chain's north side: a buffer rack the carts fill, a robot that pushes the next
## canister along +y into the empty carrier as it stops at the station.
static func _load_station(S: Array, p: Vector2, busy: bool, gnext: int) -> void:
	var pt := M.part(S, 1)
	var ry2 := YL - 1.15
	var zb := maxf(p.y - 0.6, 0.3)
	bx(pt, p.x - 0.3, p.x + 0.3, ry2 - 0.25, ry2 + 0.25, 0.0, zb, STEEL_D)
	var Tr := M.sub(_T, w(Vector3(p.x, ry2, zb)), PI * 0.5)
	L.cylz(pt, Tr, 0.0, 0.0, 0.0, 0.5, 0.3, L.rp(ORANGE), 10)
	var reach := 0.5 if busy else 0.0
	L.beam(pt, Tr, Vector3(0, 0, 0.5), Vector3(0.6 + reach * 0.6, 0, 0.9), 0.22, 0.22, L.rp(ORANGE))
	L.bx(pt, Tr, 0.5 + reach * 0.6, 0.8 + reach * 0.6, -0.3, 0.3, 0.55, 0.85, L.rp(STEEL_L))
	if not busy:
		can(pt, Vector3(p.x, YL - 0.75, p.y), PI * 0.5, 0.0, gnext)
	# buffer rack west of the robot: two shelves of ordered canisters (next in line nearest the robot)
	bx(pt, p.x - 1.75, p.x - 0.4, ry2 - 0.32, ry2 + 0.32, 0.0, 0.12, STEEL_D)
	for x: float in [p.x - 1.72, p.x - 0.45]:
		bx(pt, x, x + 0.05, ry2 - 0.32, ry2 + 0.32, 0.12, 1.6, YEL)
	for lv in 2:
		bx(pt, p.x - 1.72, p.x - 0.4, ry2 - 0.32, ry2 + 0.32, 0.25 + lv * 0.7, 0.3 + lv * 0.7, STEEL)
		for i in 4:
			can(pt, Vector3(p.x - 0.6 - i * 0.28, ry2, 0.55 + lv * 0.7), PI * 0.5, 0.0, gnext + 1 + lv * 4 + i)


# ================================================================== canister store behind the roll door
## The store's racks and machines inside rect [x0, x1, y0, y1] (tiles, behind the north wall, y1 <= 0). The main
## floor sees it only through the door; furies_store opens it to the view as an attached room. Racks fill the west
## half in rows along y; the stacker aisle runs north from the door; the cart lane runs up the east side to the dock
## at the far (north) end, where the stacker swaps the load; conditioning wall on the far wall, boards and foam on the
## west wall, bench in the far west corner.
static var STORE_Y0 := -5.0


static func dock_y() -> float:
	return STORE_Y0 + 0.75


static func store_room(S: Array, x0: float, x1: float, y0: float, y1: float, floor_plate := false) -> void:
	var pt := M.part(S, 1)
	if floor_plate:
		bx(pt, x0, x1, y0, y1, -0.3, 0.0, Color8(92, 96, 94))
	var gm := M.part(S, -1)
	pg(gm, [Vector3(16.85, y0 + 0.4, 0.0), Vector3(17.3, y0 + 0.4, 0.0), Vector3(17.3, y1, 0.0), Vector3(16.85, y1, 0.0)], Color8(84, 88, 86))
	haz(gm, Vector3(17.3, y0 + 0.4, 0.01), Vector3(17.3, y1, 0.01), int((y1 - y0) * 3.0), Vector3(0, 0, 1))
	var ry0 := y0 + 2.2
	var ry1 := y1 - 0.4
	var xr := 16.49
	while xr > x0 + 0.3:
		_can_rack(pt, xr, ry0, ry1)
		xr -= 0.95
	for xe: float in [18.5, 19.2]:
		if xe < x1 - 0.25:
			_can_rack(pt, xe, ry0, ry1)
	# stacker crane on its aisle rail (x 17.5): mast, carriage, telescopic fork (west into the rack, east onto the cart)
	var st := stacker()
	var sy := float(st.y)
	pg(gm, [Vector3(17.7, y0 + 0.5, 0.0), Vector3(17.8, y0 + 0.5, 0.0), Vector3(17.8, y1, 0.0), Vector3(17.7, y1, 0.0)], STEEL_L)
	bx(pt, 17.74, 17.77, y0 + 0.5, y1, 4.75, 4.9, GUN)
	bx(pt, 17.5, 18.0, sy - 0.2, sy + 0.2, 0.0, 0.45, ORANGE)
	bx(pt, 17.7, 17.8, sy - 0.05, sy + 0.05, 0.45, 4.75, YEL)
	var cz2 := float(st.z)
	var fx := float(st.fork)
	bx(pt, 17.57, 17.93, sy - 0.12, sy + 0.12, cz2 - 0.25, cz2 + 0.1, ORANGE)
	bx(pt, minf(17.75, 17.75 + fx), maxf(17.75, 17.75 + fx), sy - 0.08, sy + 0.08, cz2 - 0.06, cz2, STEEL_L)
	if bool(st.has):
		can(pt, Vector3(17.75 + fx, sy, cz2 + 0.25), 0.0, 0.0, int(st.g))
	# cart dock at the far end of the lane: bumper, lamps
	bx(pt, 16.75, 17.35, y0 + 0.4, y0 + 0.5, 0.0, 0.5, YEL)
	haz(pt, Vector3(16.75, y0 + 0.5, 0.3), Vector3(17.35, y0 + 0.5, 0.3), 4, Vector3(0, 1, 0))
	# climate and battery-conditioning wall on the far wall: air handlers, chargers, ducts up to the plenum
	for i in int((x1 - x0) / 0.9):
		var cx := x0 + 0.2 + i * 0.9
		cabinet(pt, cx, cx + 0.7, y0 + 0.05, y0 + 0.38, 2.6 if i % 2 == 0 else 2.0, Color8(70, 80, 92) if i % 2 == 0 else Color8(80, 90, 80))
	bx(pt, x0 + 0.1, x1 - 0.1, y0 + 0.06, y0 + 0.36, 3.2, 3.6, STEEL)
	for x: float in [x0 + 1.0, x0 + 2.8, x1 - 1.0]:
		rod(pt, Vector3(x, y0 + 0.25, 3.6), Vector3(x, y0 + 0.25, 6.6), 0.25, STEEL)
	# fire foam: sprinkler mains over the racks and the aisle, generator on the west wall
	for x: float in [x0 + 1.2, 17.5]:
		rod(pt, Vector3(x, y0 + 0.5, 5.6), Vector3(x, y1 - 0.3, 5.6), 0.06, FOAMC)
	bx(pt, x0 + 0.02, x0 + 0.3, ry0 - 0.2, ry0 + 0.4, 3.6, 4.4, FOAMC)
	# type and count boards on the west wall
	for b in 3:
		var by := y0 + 0.5 + b * 0.5
		bx(pt, x0 + 0.02, x0 + 0.06, by, by + 0.42, 2.3, 2.9, Color8(24, 28, 30))
		bx(pt, x0 + 0.065, x0 + 0.07, by + 0.04, by + 0.04 + 0.34 * [0.8, 0.45, 0.55][b], 2.45, 2.6, [C_HARPY, C_STRIX, C_HALO][b])
	# inspection bench in the far west corner, two crew
	bx(pt, x0 + 0.5, x0 + 1.5, y0 + 0.55, y0 + 0.9, 0.0, 0.9, STEEL_D)
	can(pt, Vector3(x0 + 1.0, y0 + 0.72, 1.15), 0.0, 0.0, 5)
	fig(S, WORKER, x0 + 1.0, y0 + 1.15, 6, "act_0")
	walk(S, WORKER, [Vector2(x0 + 2.0, y0 + 1.05), Vector2(16.6, y0 + 1.05)], 0.5 + 0.5 * osc(1.0))


const SLOT := Vector3(16.8, -3.4, 2.16)   # the store slot the stacker serves in this loop (front of the first row)
const STORE_G := 3                          # the canister type it swaps (a Strix from production)


## Stacker crane: takes the next order out of SLOT, runs to the dock, sets it on the parked cart and lifts the fresh
## canister off, runs back and racks the fresh one in the same slot (it becomes the next order).
static func stacker() -> Dictionary:
	var dy := dock_y()
	var y := float(trk([[0.08, SLOT.y], [0.24, dy], [0.37, dy], [0.53, SLOT.y]]))
	var z := float(trk([[0.08, SLOT.z - 0.27], [0.24, 0.53], [0.37, 0.53], [0.53, SLOT.z - 0.27]]))
	var fk := float(trk([[0.0, 0.0], [0.03, -0.95], [0.06, -0.95], [0.08, 0.0], [0.24, 0.0], [0.27, -0.7], [0.34, -0.7], [0.37, 0.0], [0.53, 0.0], [0.56, -0.95], [0.6, -0.95], [0.62, 0.0]]))
	return {"y": y, "z": z, "fork": fk, "has": PH >= 0.045 and PH < 0.6, "g": STORE_G}


## One rack row of canisters lying along x, centred on xr, from y0 to y1: uprights, beams, 6 levels; caps face +x
## (or -x when flip).
static func _can_rack(pt: Dictionary, xr: float, y0: float, y1: float, flip := false) -> void:
	var ny := int((y1 - y0) / 0.16)
	for y: float in [y0, y1]:
		for e: float in [-0.3, 0.28]:
			bx(pt, xr + e, xr + e + 0.03, y - 0.03, y, 0.0, 4.2, BLUE)
	var sg := -1.0 if flip else 1.0
	for lv in 6:
		var z := 0.3 + lv * 0.62
		bx(pt, xr - 0.3, xr + 0.31, y0, y1, z - 0.3, z - 0.26, STEEL_D)
		for i in ny:
			var y := y0 + 0.08 + i * 0.16
			if not flip and absf(y - SLOT.y) < 0.08 and absf(xr + 0.31 - SLOT.x) < 0.1 and lv == 3:
				continue
			var t := posmod(i * 7 + lv * 3 + int(xr * 5.0), 10)
			var k := "harpy" if t < 6 else ("strix" if t < 8 else "halo")
			if y < y0 + (y1 - y0) * 0.25:
				k = "halo" if t < 7 else "harpy"
			bx(pt, xr - 0.28, xr + 0.27, y - 0.06, y + 0.06, z - 0.25, z + 0.2, CAN_C)
			bx(pt, xr + sg * 0.285 - 0.015, xr + sg * 0.285 + 0.015, y - 0.065, y + 0.065, z - 0.26, z + 0.21, kcol(k))


static func _store(S: Array, _t: Dictionary) -> void:
	store_room(S, 16.0, 19.0, -5.0, 0.0)
	_slot_can(S)


static func _slot_can(S: Array) -> void:
	if PH >= 0.6 or PH < 0.045:
		can(M.part(S, 1), Vector3(SLOT.x - 0.3, SLOT.y, SLOT.z - 0.02), 0.0, 0.0, STORE_G)


## Store cart: canistering dock -> through the roll door -> up the store lane to the dock -> load station -> back.
static func store_cart() -> Dictionary:
	var px := chain_pt(a_pick() + n_load() * pitch()).x - 1.05
	var dy := dock_y() + 0.45
	var pts1 := [Vector2(15.95, 7.0), Vector2(17.2, 7.0), Vector2(17.2, -0.7), Vector2(17.05, -1.4), Vector2(17.05, dy)]
	var pts2 := [Vector2(17.05, dy), Vector2(17.05, -1.4), Vector2(17.2, -0.7), Vector2(17.2, 4.95), Vector2(px, 4.95)]
	var pts3 := [Vector2(px, 4.95), Vector2(15.6, 4.95), Vector2(15.6, 7.0), Vector2(15.95, 7.0)]
	var q: Dictionary
	if PH < 0.3:
		q = along(pts1, ss(0.0, 0.26, PH))
	elif PH < 0.68:
		q = along(pts2, ss(0.4, 0.64, PH))
	else:
		q = along(pts3, ss(0.74, 0.92, PH))
	var yaw := float(q.yaw)
	if PH >= 0.26 and PH < 0.4:
		yaw = -PI * 0.5
	return {"p": q.p, "yaw": yaw, "load": STORE_G if (PH < 0.66 or PH >= 0.93) else -1}


static func _store_cross(S: Array) -> void:
	var sc := store_cart()
	var p: Vector2 = sc.p
	amr(S, p.x, p.y, float(sc.yaw))
	if int(sc.load) >= 0:
		can(M.part(S, 1), Vector3(p.x, p.y, 0.78), float(sc.yaw), 0.0, int(sc.load))


# ================================================================== weapons lift (nose and charge packs)
static var LIFTVIEW := false   # view-only flag (furies_lift): the lift door 5-7 is drawn by that view, cut low


static func lift_door() -> float:
	return float(trk([[0.2, 0.0], [0.26, 1.0], [0.52, 1.0], [0.58, 0.0]]))


## The one weapons lift clock for both Furies views: platform deck height (m), 16 m shaft from the magazine.
static func _wlz() -> float:
	return float(trk([[0.05, -16.0], [0.13, 0.0], [0.86, 0.0], [0.97, -16.0]]))


## The lift cart (both views): position, yaw, height and load. It rides the lift down with the empty frame and up
## with a full pack (swapped at the magazine while it is at the bottom), and drives the hall path .26-.48 / .56-.78.
static func wcart() -> Dictionary:
	var t := float(trk([[0.26, 0.0], [0.48, 1.0], [0.56, 1.0], [0.78, 0.0]]))
	var q := along([Vector2(6.0, -1.2), Vector2(6.0, 2.98), Vector2(12.0, 2.98)], t)
	var z := _wlz() if t <= 0.0 else 0.0
	var yaw := float(q.yaw) if PH < 0.52 else float(q.yaw) + PI
	return {"p": q.p, "yaw": yaw, "z": z, "full": PH < 0.52 or PH >= 0.97}


## The kit's amr() at a height z (m), for the cart riding the lift platform.
static func amr_z(S: Array, x: float, y: float, z: float, yaw: float) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -0.9, 0.9, -0.6, 0.6, 0.1, 0.42, L.rp(ORANGE), Vector3(0.1, 0.1, 0.0))
	L.bx(pt, T2, -0.75, 0.75, -0.5, 0.5, 0.42, 0.5, L.rp(STEEL_D))
	M.dline(pt, T2, Vector3(0.91, -0.3, 0.3), Vector3(0.91, 0.3, 0.3), SCREEN, Vector3(1, 0, 0))


static func _wlift(S: Array, _t: Dictionary) -> void:
	lift_platform(S, 5.1, 6.9, -2.3, -0.2, _wlz())


## The nose-pack cart rides the weapons lift up with a full pack and back down with the empty frame.
static func _wlift_cross(S: Array) -> void:
	var c := wcart()
	var p: Vector2 = c.p
	var z := float(c.z)
	amr_z(S, p.x, p.y, z, float(c.yaw))
	_nosepack(M.part(S, 1), p.x, p.y, z + 0.5, bool(c.full))


## A pre-packed frame of fresh noses and charges (answer 10): yellow frame, three rows of coloured noses.
static func _nosepack(pt: Dictionary, x: float, y: float, z: float, full: bool) -> void:
	bx(pt, x - 0.3, x + 0.3, y - 0.22, y + 0.22, z, z + 0.12, YEL)
	for e: float in [-0.28, 0.26]:
		bx(pt, x + e, x + e + 0.03, y - 0.22, y + 0.22, z + 0.12, z + 0.9, YEL)
	if not full:
		return
	var cols := [OLIVE, RED, Color8(150, 240, 255)]
	for r in 3:
		for i in 4:
			cz(pt, x - 0.18 + i * 0.12, y - 0.12 + r * 0.12, z + 0.15 + r * 0.25, z + 0.38 + r * 0.25, 0.14, cols[r], 6, 0.04)


# ================================================================== recovery line stations (answers 6 and 17)
const SX := [8.4, 9.5, 10.6, 11.7, 12.8, 14.0]
const RY := 1.6

static func _drone(S: Array, kind: String, mode: int, x: float, y: float, z: float, yaw: float, pit: float, arms := 0.0, load := 0, wing := 0.0) -> void:
	var a := FU.base(kind, mode)
	a.alt = 0.0
	a.arms = arms
	a.wing = wing
	a.thr = 0.0
	a.lt = arms
	a.load = load
	a.ph = PH * 8.0
	plane(S, FU, a, x, y, z, yaw, pit)


## Where the drone at station k sits now (x), honouring the index move .62-.72.
static func _st_x(k: int) -> float:
	var mv := ss(0.62, 0.72, PH)
	if k == 0:
		return SX[0]
	return lerpf(SX[k - 1], SX[k], mv) if PH >= 0.62 else SX[k]

## Light drone tray (a carrier puck the drone rides on, so each station step reads on the dark belt).
static func _tray(pt: Dictionary, x: float, dz := 0.0) -> void:
	bx(pt, x - 0.22, x + 0.22, RY - 0.11, RY + 0.11, 0.91 + dz, 0.99 + dz, Color8(206, 208, 198))
	haz(pt, Vector3(x - 0.22, RY + 0.111, 0.95 + dz), Vector3(x + 0.22, RY + 0.111, 0.95 + dz), 4, Vector3(0, 1, 0))


static func _stations(S: Array) -> void:
	var pt := M.part(S, 1)
	var dw := PH >= 0.72 or PH < 0.62           # stations work while the line dwells
	# S1 camera scan arch: a light sheet sweeps the drone
	var x1: float = SX[1]
	for yy: float in [RY - 0.45, RY + 0.4]:
		bx(pt, x1 - 0.05, x1 + 0.05, yy, yy + 0.06, 0.0, 2.3, STEEL)
	bx(pt, x1 - 0.08, x1 + 0.08, RY - 0.45, RY + 0.46, 2.3, 2.45, STEEL)
	for yy: float in [RY - 0.25, RY, RY + 0.25]:
		bx(pt, x1 - 0.06, x1 + 0.06, yy - 0.05, yy + 0.05, 2.1, 2.3, Color8(30, 30, 34))
	if dw:
		var sx := x1 - 0.35 + 0.7 * (0.5 + 0.5 * osc(8.0))
		pg(pt, [Vector3(sx, RY - 0.4, 0.95), Vector3(sx, RY + 0.4, 0.95), Vector3(sx, RY + 0.4, 2.1), Vector3(sx, RY - 0.4, 2.1)], Color(0.5, 1.0, 0.8, 0.28), Vector3(1, 0, 0))
	cabinet(pt, x1 - 0.4, x1 + 0.3, 2.55, 2.85, 1.7, Color8(70, 78, 86))
	# S2 battery dock: two pushers centre the drone, a gripper on a slide rail swaps the battery to the charger rack
	var x2: float = SX[2]
	var push := float(trk([[0.74, 0.0], [0.8, 1.0], [1.26, 1.0], [1.32, 0.0]]))
	for e: float in [-1.0, 1.0]:
		bx(pt, x2 - 0.35, x2 + 0.35, RY + e * (0.42 - 0.2 * push) - 0.04, RY + e * (0.42 - 0.2 * push) + 0.04, 0.9, 1.25, YEL)
		bx(pt, x2 - 0.04, x2 + 0.04, RY + e * 0.5, RY + e * 0.5 + 0.04 * e, 0.0, 1.25, STEEL_D)
	bx(pt, x2 - 0.06, x2 + 0.06, 0.45, RY, 1.9, 2.0, STEEL_L)            # slide rail over the dock to the rack
	bx(pt, x2 - 0.06, x2 + 0.06, 0.45, 0.55, 0.0, 1.9, STEEL_D)
	var by := float(trk([[0.8, RY], [0.92, 0.75], [1.0, 0.75], [1.12, RY], [1.3, RY]]))   # gripper y
	var carry_old := PH >= 0.8 and PH < 0.92
	var carry_new := PH >= 0.0 and PH < 0.12
	bx(pt, x2 - 0.12, x2 + 0.12, by - 0.1, by + 0.1, 1.6, 1.9, ORANGE)
	if carry_old or carry_new:
		bx(pt, x2 - 0.15, x2 + 0.15, by - 0.08, by + 0.08, 1.35, 1.6, Color8(200, 60, 40) if carry_old else Color8(80, 200, 90))
	# charger rack: batteries on charge, lamps from red to green
	bx(pt, x2 - 0.7, x2 + 0.7, 0.3, 0.75, 0.0, 0.1, STEEL_D)
	for i in 5:
		for lv in 3:
			var bxp := x2 - 0.6 + i * 0.26
			var zl := 0.2 + lv * 0.5
			bx(pt, bxp, bxp + 0.2, 0.35, 0.68, zl, zl + 0.08, BLUE)
			if (i + lv) % 4 != 1:
				bx(pt, bxp + 0.02, bxp + 0.18, 0.38, 0.65, zl + 0.08, zl + 0.32, Color8(60, 64, 66))
				var lit := fposmod(PH * 2.0 + i * 0.13 + lv * 0.31, 1.0)
				bx(pt, bxp + 0.07, bxp + 0.13, 0.65, 0.67, zl + 0.18, zl + 0.26, Color8(80, 220, 90) if lit > 0.3 else Color8(220, 160, 40))
	# S3 nose fit: robot takes a fresh pre-packed nose / charge from the pack rack and fits it
	var x3: float = SX[3]
	robot2(pt, x3, RY + 0.85, -PI * 0.5, 1.2, float(trk([[0.78, 0.6], [0.9, -0.6], [1.05, 0.6], [1.1, -0.3], [1.3, 0.6]])), RED)
	_nosepack(pt, x3 + 0.75, RY + 1.0, 0.0, true)
	# S4 test cage: mesh box, the drone spins up on a tether
	var x4: float = SX[4]
	for e in [[Vector3(x4 - 0.4, RY - 0.45, 0.9), Vector3(x4 + 0.4, RY - 0.45, 0.9)], [Vector3(x4 + 0.4, RY - 0.45, 0.9), Vector3(x4 + 0.4, RY + 0.45, 0.9)]]:
		for zz: float in [0.0, 1.0, 2.0, 3.0]:
			ln(pt, (e[0] as Vector3) + Vector3(0, 0, zz), (e[1] as Vector3) + Vector3(0, 0, zz), Color8(130, 136, 130))
	for c in [Vector2(x4 - 0.4, RY - 0.45), Vector2(x4 + 0.4, RY - 0.45), Vector2(x4 + 0.4, RY + 0.45), Vector2(x4 - 0.4, RY + 0.45)]:
		bx(pt, c.x - 0.03, c.x + 0.03, c.y - 0.03, c.y + 0.03, 0.0, 3.9, STEEL_D)
	ln(pt, Vector3(x4 - 0.4, RY + 0.45, 3.9), Vector3(x4 + 0.4, RY + 0.45, 3.9), Color8(130, 136, 130))
	ln(pt, Vector3(x4 + 0.4, RY - 0.45, 3.9), Vector3(x4 + 0.4, RY + 0.45, 3.9), Color8(130, 136, 130))
	# S5 canistering robot and the stack of empty canisters
	var x5: float = SX[5]
	robot2(pt, x5 + 0.1, RY + 0.85, -PI * 0.5, 1.2, float(trk([[0.78, 0.5], [0.95, -0.4], [1.3, 0.5]])))
	bx(pt, x5 + 0.6, x5 + 1.2, RY + 0.6, RY + 1.2, 0.0, 0.3, STEEL_D)
	for i in 3:
		can(pt, Vector3(x5 + 0.9, RY + 0.9, 0.55 + i * 0.5), 0.0, 0.0, 2)
	# Strix refuel dock (the floor's one fuel hydrant, answer 7): cradle, robot fuel arm couples then stows
	bx(pt, 10.3, 11.3, 3.25, 3.55, 0.0, 0.55, YEL)
	_drone(S, "strix", 0, 10.8, 3.4, 0.85, 0.0, 0.0, 0.0, 0, 0.0)
	fuel_arm(S, 10.9, 4.25, -PI * 0.5, float(trk([[0.08, 0.0], [0.16, 1.0], [0.5, 1.0], [0.58, 0.0]])), 0.8, 1.0)
	# strip-down bench: a shot-up Halo, robot and crew take it apart; usable parts go back in the bins
	bx(pt, 13.1, 14.6, 3.3, 3.9, 0.0, 0.85, STEEL_D)
	var hw := FU.base("halo", 0)
	hw.alt = 0.0
	hw.dmg = 2
	hw.thr = 0.0
	hw.lit = 0.0
	plane(S, FU, hw, 13.7, 3.6, 1.1, 0.4, 0.0)
	robot2(pt, 14.2, 4.3, -PI * 0.6, 1.0, osc(3.0), STEEL_L)
	for i in 3:
		bx(pt, 14.8, 15.3, 3.0 + i * 0.4, 3.32 + i * 0.4, 0.0, 0.5, [BLUE, OLIVE, ORANGE][i])


# ================================================================== movable robot cells and the mix board (answer 17)
const CELLS_X := [5.4, 7.2, 9.0, 10.8, 12.6, 14.4]
const CELLS_T := ["harpy", "strix", "harpy", "harpy", "halo", "harpy"]
const PCY := 10.5


static func _ktype(k: String) -> Color:
	return C_HARPY if k == "harpy" else (C_STRIX if k == "strix" else C_HALO)


## Cell 3 retools Harpy -> Halo .18-.42 and back .70-.94.
static func _cell3_type() -> String:
	return "halo" if PH >= 0.3 and PH < 0.84 else "harpy"


static func _fixture(pt: Dictionary, x: float, y: float, z: float, k: String) -> void:
	bx(pt, x - 0.28, x + 0.28, y - 0.2, y + 0.2, z, z + 0.1, YEL)
	if k == "halo":
		cz(pt, x, y, z + 0.1, z + 0.55, 0.3, C_HALO, 10)
	else:
		for e: float in [-0.2, 0.2]:
			bx(pt, x + e - 0.03, x + e + 0.03, y - 0.15, y + 0.15, z + 0.1, z + 0.5, _ktype(k))


static func _prod(S: Array) -> void:
	var pt := M.part(S, 1)
	var swap := float(trk([[0.18, 0.0], [0.26, 1.0], [0.42, 1.0], [0.5, 0.0], [0.7, 0.0], [0.78, 1.0], [0.9, 1.0], [0.98, 0.0]]))
	for i in CELLS_X.size():
		var cx: float = CELLS_X[i]
		var k: String = _cell3_type() if i == 3 else CELLS_T[i]
		bx(pt, cx - 0.65, cx + 0.65, PCY - 0.55, PCY + 0.55, 0.12, 0.3, GUN)            # the movable base (skid)
		for f in [Vector2(-0.55, -0.45), Vector2(0.45, -0.45), Vector2(-0.55, 0.45), Vector2(0.45, 0.45)]:
			bx(pt, cx + f.x, cx + f.x + 0.1, PCY + f.y - 0.05, PCY + f.y + 0.05, 0.0, 0.12, HAZ_K)
		haz(pt, Vector3(cx - 0.65, PCY + 0.55, 0.22), Vector3(cx + 0.65, PCY + 0.55, 0.22), 8, Vector3(0, 1, 0))
		var mid_swap := i == 3 and ((PH >= 0.26 and PH < 0.42) or (PH >= 0.78 and PH < 0.9))
		if not mid_swap:
			_fixture(pt, cx - 0.15, PCY - 0.15, 0.3, k)
			var arms := 0.4 + 0.3 * osc(2.0, i * 0.17)
			_drone(S, k, i % 2, cx - 0.15, PCY - 0.15, 1.0, PI * 0.25, 0.0, arms, 2, 0.5)
		var bend := osc(4.0, i * 0.23)
		if mid_swap:
			bend = 0.8
		robot2(pt, cx + 0.35, PCY + 0.25, PI * 1.25, 1.1, bend, [STEEL_L, RED, BLUE][i % 3])
		# type sign: a post with a lit panel facing the aisle
		bx(pt, cx - 0.6, cx - 0.55, PCY + 0.45, PCY + 0.5, 0.3, 2.6, STEEL_D)
		var sc := _ktype(k)
		bx(pt, cx - 0.62, cx - 0.2, PCY + 0.5, PCY + 0.54, 2.0, 2.6, sc)
		glow(pt, Vector3(cx - 0.4, PCY + 0.6, 2.3), 0.6, Color(sc.r, sc.g, sc.b, 0.25))
		# parts tote and a small screen
		bx(pt, cx + 0.15, cx + 0.6, PCY - 0.5, PCY - 0.2, 0.3, 0.7, [BLUE, OLIVE, ORANGE][i % 3])
	# retool cart: brings the other fixture from the fixture store, swaps, leaves with the old one
	var rx := float(trk([[0.1, 18.6], [0.26, 10.65], [0.42, 10.65], [0.58, 18.6], [0.62, 18.6], [0.78, 10.65], [0.9, 10.65], [1.06, 18.6]]))
	var T2 := amr(S, rx, 11.55, PI if (PH < 0.26 or (PH >= 0.62 and PH < 0.78)) else 0.0)
	var carry := ""
	if PH >= 0.1 and PH < 0.34:
		carry = "halo"
	elif PH >= 0.34 and PH < 0.62:
		carry = "harpy"
	elif PH >= 0.62 and PH < 0.86:
		carry = "harpy"
	else:
		carry = "halo"
	_fixture(pt, rx, 11.55, 0.5, carry)
	if swap > 0.0 and swap < 1.0 or (PH >= 0.26 and PH < 0.42) or (PH >= 0.78 and PH < 0.9):
		_fixture(pt, 10.65, lerpf(PCY - 0.15, 11.55, 0.5), 1.4, "harpy" if PH < 0.6 else "halo")
	# fixture store at the east end of the aisle
	rack(pt, 18.2, 19.8, 12.0, 12.6, 2.4, [C_HALO, C_HARPY, C_STRIX], 5)
	# mix board: target mix ticks and live stock bars (Halo dips after the salvo)
	bx(pt, 18.15, 18.25, 9.25, 9.35, 0.0, 3.6, STEEL_D)
	bx(pt, 19.75, 19.85, 9.25, 9.35, 0.0, 3.6, STEEL_D)
	bx(pt, 18.15, 19.85, 9.2, 9.3, 1.2, 3.6, Color8(24, 28, 30))
	var lv := [0.6, 0.2, float(trk([[0.04, 0.2], [0.2, 0.08], [0.45, 0.1], [0.95, 0.2]]))]
	var cl := [C_HARPY, C_STRIX, C_HALO]
	var tg := [0.6, 0.2, 0.2]
	for b in 3:
		var bx0 := 18.35 + b * 0.5
		var hh := 2.2 * float(lv[b]) / 0.6
		pg(pt, [Vector3(bx0, 9.31, 1.35), Vector3(bx0 + 0.3, 9.31, 1.35), Vector3(bx0 + 0.3, 9.31, 1.35 + hh), Vector3(bx0, 9.31, 1.35 + hh)], cl[b], Vector3(0, 1, 0))
		var tz := 1.35 + 2.2 * float(tg[b]) / 0.6
		ln(pt, Vector3(bx0 - 0.05, 9.32, tz), Vector3(bx0 + 0.35, 9.32, tz), WHITE, Vector3(0, 1, 0))
	glow(pt, Vector3(19.0, 9.6, 1.0), 2.0, Color(0.5, 0.9, 0.8, 0.12))


# ================================================================== recovery cell and recovery belt
static func _recovery(S: Array) -> void:
	var pt := M.part(S, 1)
	# recovery cell: armoured sleeve down the north wall from the portal, catch funnel, chute to the belt head
	var stop := 3.6 if LIFTVIEW else WHM   # the furies_lift view cuts the sleeve low, like the wall behind it
	cz(pt, 7.55, 0.45, 2.75, stop + (0.0 if LIFTVIEW else 0.8), 0.45, Color8(70, 76, 82), 10)
	for zr: float in [2.75, 4.2, 5.7, WHM - 0.2]:
		if zr < stop:
			cz(pt, 7.55, 0.45, zr, zr + 0.14, 0.5, GUN, 10)
	bx(pt, 7.1, 7.15, 0.05, 0.85, 2.6, stop, STEEL_D)
	bx(pt, 7.95, 8.0, 0.05, 0.85, 2.6, stop, STEEL_D)
	if LIFTVIEW:
		pg(pt, [Vector3(7.1, 0.0, stop + 0.01), Vector3(8.0, 0.0, stop + 0.01), Vector3(8.0, 0.9, stop + 0.01), Vector3(7.1, 0.9, stop + 0.01)], HAZ_K)
	cz(pt, 7.55, 0.45, 2.1, 2.75, 0.2, YEL, 10, 0.6)
	bx(pt, 7.53, 7.57, 0.4, 0.5, 0.0, 2.1, STEEL_D)
	beam(pt, Vector3(7.6, 0.55, 2.0), Vector3(8.2, RY, 1.08), 0.5, 0.08, YEL)
	var lc := Color8(240, 160, 40) if osc(8.0) > 0.0 else Color8(120, 84, 30)
	bx(pt, 7.98, 8.02, 0.35, 0.55, 3.2, 3.4, lc)
	if PH >= 0.02 and PH < 0.08:
		_drone(S, "harpy", 0, 7.55, 0.45, lerpf(3.4, 2.4, ss(0.02, 0.08, PH)), 0.0, PI * 0.5, 0.0)
	elif PH >= 0.08 and PH < 0.14:
		var t := ss(0.08, 0.14, PH)
		_drone(S, "harpy", 0, lerpf(7.6, SX[0], t), lerpf(0.55, RY, t), lerpf(2.1, 1.15, t), 0.0, PI * 0.5 * (1.0 - t), 0.0)
	conveyor(pt, 8.1, 14.6, RY, 1.6, 0.9)
	for k in 6:
		var x := _st_x(k)
		if k == 0 and (PH >= 0.72 or PH < 0.14):
			if PH >= 0.74 or PH < 0.14:
				_tray(pt, SX[0], -0.6 * (1.0 - ss(0.74, 0.8, PH)) if PH >= 0.74 else 0.0)
			continue
		var arms := 0.0
		var lift := 0.0
		var load := 2 if k >= 4 or (k == 3 and PH > 0.1 and PH < 0.62) else 0
		if k == 4:
			arms = float(trk([[0.0, 1.0], [0.42, 1.0], [0.5, 0.0], [0.8, 0.0], [0.86, 1.0]]))
			lift = arms * (0.35 + 0.05 * osc(16.0))
		if k == 5:
			var cin := float(trk([[0.8, 0.0], [0.95, 1.0], [1.35, 1.0]]))
			if PH >= 0.72 and PH < 0.8:
				cin = 0.0
			if PH >= 0.62 and PH < 0.72:
				if PH < 0.68:
					_tray(pt, SX[5] + 0.5 * ss(0.62, 0.66, PH), -0.6 * ss(0.65, 0.68, PH))
				_tray(pt, x)
				_drone(S, "harpy", 0, x, RY, 1.15, 0.0, 0.0, 0.0, 2)
				continue
			if PH < 0.35 or PH >= 0.8:
				can(pt, Vector3(SX[5] + 0.6 * (1.0 - cin), RY, 1.2), 0.0, 0.0, 2)
			_tray(pt, SX[5])
			if cin < 1.0 and PH >= 0.72:
				_drone(S, "harpy", 0, x, RY, 1.15, 0.0, 0.0, 0.0, 2)
			continue
		_tray(pt, x)
		_drone(S, "harpy", 0, x, RY, 1.15 + lift, 0.0, 0.0, arms, load)
	_stations(S)


# ================================================================== canistering (production drones and cleaned shells)
static func _canistering(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 12.75, 13.35, YL - 0.4, YL + 0.4, 0.0, 1.5, STEEL_D)                 # shell hopper at the conveyor end
	haz(pt, Vector3(13.35, YL - 0.4, 1.4), Vector3(13.35, YL + 0.4, 1.4), 6, Vector3(1, 0, 0))
	for i in 3:
		can(pt, Vector3(13.05, YL - 0.2 + i * 0.2, 1.7), PI * 0.5, 0.0, 0, false)
	bx(pt, 13.5, 14.5, YL - 0.12, YL + 0.12, 0.0, 0.9, GUN)                     # canistering cradle
	bx(pt, 14.55, 14.9, YL - 0.3, YL + 0.3, 0.0, 1.6, BLUE)                     # cap press
	bx(pt, 14.5, 14.95, YL - 0.15, YL + 0.15, 1.6, 2.2, STEEL)
	bx(pt, 15.2, 15.9, YL - 0.15, YL + 0.15, 0.0, 0.9, STEEL_D)                  # output stand
	bx(pt, 13.85, 14.55, 8.0, 8.35, 0.0, 0.9, STEEL_D)                           # intake stand
	robot2(pt, 13.6, 7.75, PI * 0.25, 1.2, float(trk([[0.35, 0.5], [0.45, -0.6], [0.55, 0.4], [0.62, -0.3], [0.7, 0.5]])), YEL)
	var xs := 14.0
	var capped := PH >= 0.64 and PH < 0.7
	if PH >= 0.85:
		xs = lerpf(13.05, 14.0, ss(0.85, 0.98, PH))
	if PH < 0.7 or PH >= 0.85:
		can(pt, Vector3(xs, YL, 1.15), 0.0, 0.0, STORE_G, capped)
	if PH >= 0.7 and PH < 0.93:
		can(pt, Vector3(lerpf(14.0, 15.55, ss(0.7, 0.85, PH)), YL, 1.15), 0.0, 0.0, STORE_G)
	# the drone: on the intake stand, lifted behind the shell, pushed in
	if PH >= 0.33 and PH < 0.6:
		var p := Vector3(14.2, 8.17, 1.15)
		if PH >= 0.4:
			p = p.lerp(Vector3(14.75, YL, 1.15), ss(0.4, 0.5, PH))
		if PH >= 0.5:
			p.x = lerpf(14.75, 14.1, ss(0.5, 0.6, PH))
		_drone(S, PROD_KIND, 0, p.x, p.y, p.z, PI, 0.0, 0.0, 0, 0.0)


# ================================================================== cold gas: bottle bank, compressor, gauge, mains to the accumulators
static func _coldgas(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 3.25, 4.55, 9.55, 11.05, 0.0, 0.25, STEEL_D)
	for i in 10:
		cz(pt, 3.42 + (i % 5) * 0.26, 9.75 + (i / 5) * 0.55, 0.25, 2.5, 0.42, Color8(70, 116, 76), 10)
		cz(pt, 3.42 + (i % 5) * 0.26, 9.75 + (i / 5) * 0.55, 2.5, 2.7, 0.2, STEEL_L, 6)
	rod(pt, Vector3(3.4, 9.6, 2.85), Vector3(4.5, 9.6, 2.85), 0.09, GAS)
	rod(pt, Vector3(3.85, 9.6, 2.85), Vector3(3.85, 8.75, 2.85), 0.09, GAS)
	rod(pt, Vector3(3.85, 8.75, 2.85), Vector3(3.85, 8.75, 0.15), 0.1, GAS)
	rod(pt, Vector3(3.85, 8.75, 0.15), Vector3(3.3, 8.75, 0.15), 0.1, GAS)
	rod(pt, Vector3(3.3, 8.75, 0.15), Vector3(3.3, YB + 0.72, 0.15), 0.1, GAS)
	rod(pt, Vector3(3.3, YB + 0.72, 0.15), Vector3(1.4, YB + 0.72, 0.15), 0.1, GAS)
	rod(pt, Vector3(0.75, YB + 0.72, 0.15), Vector3(0.75, YA - 0.72, 0.15), 0.1, GAS)
	rod(pt, Vector3(0.75, YB + 0.72, 0.15), Vector3(1.4, YB + 0.72, 0.15), 0.1, GAS)
	rod(pt, Vector3(0.75, YA - 0.72, 0.15), Vector3(1.4, YA - 0.72, 0.15), 0.1, GAS)
	bx(pt, 3.3, 4.5, 11.25, 12.1, 0.0, 0.35, STEEL_D)
	bx(pt, 3.35, 3.85, 11.35, 12.0, 0.35, 1.4, BLUE)
	var pk := osc(16.0) * 0.1
	for cx: float in [4.05, 4.3]:
		cz(pt, cx, 11.7, 0.35, 1.3, 0.3, STEEL, 8)
		cz(pt, cx, 11.7, 1.3 + pk, 1.45 + pk, 0.22, STEEL_L, 8)
	rod(pt, Vector3(3.6, 11.4, 1.5), Vector3(3.6, 10.9, 2.7), 0.07, GAS)
	bx(pt, 3.7, 4.3, 12.1, 12.16, 1.0, 1.8, Color8(30, 34, 36))
	var gv := 0.7 + 0.25 * osc(4.0)
	var a := lerpf(PI * 1.1, -PI * 0.1, gv)
	var gc := Vector3(4.0, 12.17, 1.4)
	pg(pt, [gc + Vector3(-0.22, 0, -0.3), gc + Vector3(0.22, 0, -0.3), gc + Vector3(0.22, 0, 0.3), gc + Vector3(-0.22, 0, 0.3)], WHITE, Vector3(0, 1, 0))
	ln(pt, gc, gc + Vector3(cos(a) * 0.18, 0, sin(a) * 0.26), RED, Vector3(0, 1, 0))


# ================================================================== carts, crews, power, labels, the hall
static func _carts(S: Array) -> void:
	# production cart: a Strix from cell 2 along the aisle to the canistering intake, back empty
	var lp := [Vector2(PROD_X, 9.05), Vector2(14.2, 9.05), Vector2(14.2, 8.7)]
	var t := float(trk([[0.0, 0.0], [0.3, 1.0], [0.45, 1.0], [0.9, 0.0]]))
	var q := along(lp, t)
	var p: Vector2 = q.p
	var yaw := float(q.yaw) + (PI if PH >= 0.4 else 0.0)
	amr(S, p.x, p.y, yaw)
	if PH < 0.33 or PH >= 0.95:
		_drone(S, PROD_KIND, 0, p.x, p.y, 0.95, yaw, 0.0, 0.0, 0, 0.0)
	# recovery cart: the re-canistered drone from the end of the recovery line to the load station
	var px := chain_pt(a_pick() + n_load() * pitch()).x
	var tr := float(trk([[0.35, 0.0], [0.57, 1.0], [0.6, 1.0], [0.85, 0.0]]))
	var q2 := along([Vector2(SX[5] + 0.6, 2.45), Vector2(15.6, 2.45), Vector2(15.6, 4.45), Vector2(px + 0.5, 4.45)], tr)
	var p2: Vector2 = q2.p
	var y2 := float(q2.yaw) + (PI if PH >= 0.58 else 0.0)
	amr(S, p2.x, p2.y, y2)
	if PH >= 0.35 and PH < 0.6:
		can(M.part(S, 1), Vector3(p2.x, p2.y, 0.78), y2, 0.0, 2)


static func _people(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 3.0, 3.3, 5.0, 5.25, 0.0, 1.1, STEEL_D)                              # launcher control pedestal
	bx(pt, 3.02, 3.28, 5.25, 5.27, 0.8, 1.05, SCREEN)
	fig(S, WORKER, 3.15, 5.55, 6, "act_0")                       # launcher tech, outside the bay
	fig(S, WORKER, 1.0, 13.1, 1, "act_0")                        # launch controllers in the booth
	fig(S, WORKER, 2.1, 13.0, 1, "idle")
	fig(S, WORKER, 4.75, 11.3, 4, "act_0")                       # cold-gas tech at the gauge
	fig(S, WORKER, 9.35, 3.0, 7, "act_0")                        # damage-scan inspector
	fig(S, WORKER, 13.0, 2.75, 6, "idle")                        # test cage operator
	fig(S, WORKER, 13.5, 4.15, 6, "act_0")                       # strip-down crew
	fig(S, WORKER, 15.2, 8.45, 5, "act_0")                       # canistering tech
	fig(S, WORKER, 18.7, 9.9, 6, "idle")                         # mix supervisor at the board
	fig(S, WORKER, 7.0, 1.5, 4, "act_0")                         # weapons-lift handler
	fig(S, WORKER, 10.4, 11.8, 6, "act_0")                       # retool fitter
	walk(S, WORKER, [Vector2(4.6, 9.2), Vector2(15.6, 9.2)], float(trk([[0.0, 0.0], [0.45, 1.0], [0.55, 1.0], [1.0, 0.0]], true)))
	walk(S, WORKER, [Vector2(17.9, 1.0), Vector2(17.9, 8.0)], float(trk([[0.05, 1.0], [0.5, 0.0], [0.6, 0.0], [1.05, 1.0]], true)))
	walk(S, WORKER, [Vector2(7.6, 4.6), Vector2(12.0, 4.6)], 0.5 + 0.5 * osc(1.0))


static func _power(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in 4:
		cabinet(pt, 18.9, 19.7, 2.0 + i * 0.85, 2.65 + i * 0.85, 2.4, Color8(70, 80, 92))
	for i in 2:
		var fy := 6.4 + i * 1.2
		cz(pt, 19.3, fy, 0.0, 1.8, 1.4, STEEL_D, 12)
		cz(pt, 19.3, fy, 1.8, 1.95, 1.0, STEEL_L, 12)
		var a := TAU * PH * 8.0 + i
		ln(pt, Vector3(19.3, fy, 1.96), Vector3(19.3 + cos(a) * 0.2, fy + sin(a) * 0.2, 1.96), YEL)
	fig(S, WORKER, 18.4, 4.0, 3, "act_0")


static func _labels_all() -> void:
	if not LABELS:
		return
	var px := chain_pt(a_pick() + n_load() * pitch()).x
	mark(1, 7.2, PCY, 2.9, "PRODUCTION - SIX MOVABLE ROBOT CELLS BUILD STRIX HARPY AND HALO - CARTS TAKE THEM TO CANISTERING")
	mark(2, 14.0, YL, 2.6, "CANISTERING - A ROBOT SLIDES THE DRONE INTO A CLEANED SHELL - THE PRESS CAPS IT IN ITS TYPE COLOUR")
	mark(3, 17.5, 0.0, 5.6, "CANISTER STORE BEHIND THE ROLL DOOR - RACKS FOR SEVERAL HUNDRED - A STACKER SWAPS EACH CART LOAD")
	mark(4, px, YL - 1.15, 2.4, "MAGAZINE LOAD STATION - ORDERS FROM STORE AND RECOVERY - A ROBOT PUSHES EACH INTO AN EMPTY CARRIER")
	mark(5, 8.6, YL, 7.3, "CHAIN MAGAZINE - 48 CARRIERS SNAKE OVER SPROCKETS - CAP COLOUR SHOWS TYPE - DOT SHOWS LOADOUT")
	mark(6, 4.9, 8.0, 5.8, "TRANSFER GANTRY - PULLS A CANISTER OFF THE CHAIN - TURNS IT - LAYS IT ON A FEED TRAY")
	mark(7, DXM, YA, 6.0, "TWIN REVOLVERS - 12-CHAMBER DRUMS ON TRUNNIONS - GENEVA CRANK STEPS ONE CHAMBER - PAWL LOCKS IT")
	mark(8, 3.0, YB, 7.7, "BREECH BLOCK SWINGS SHUT AND FOUR LUGS LOCK - FAST VALVE - COLD-GAS ACCUMULATOR - RECOIL BUFFERS")
	mark(9, 3.7, YB, 3.4, "RAMMER - PUSHES THE CANISTER INTO THE BOTTOM CHAMBER AND THE SPENT SHELL OUT THE FRONT")
	mark(10, 0.6, YA, 6.3, "LAUNCH BARRELS - THROUGH SEALED PORTS IN THE SHUT GATE INTO THE CENTRAL TUBE")
	mark(11, 1.45, YL, 1.6, "EJECTION CHUTES AND SPENT-CANISTER CONVEYOR - SHELLS RIDE UNDER THE CHAIN BACK TO CANISTERING")
	mark(12, 7.55, 0.45, 5.2, "RECOVERY CELL - DRONES COME HOME DOWN THIS SLEEVE INTO THE CATCH FUNNEL")
	mark(13, SX[2], RY, 2.6, "RECOVERY LINE - SCAN ARCH - BATTERY SWAP DOCK - NOSE FIT FROM PRE-PACKED FRAMES - TEST CAGE")
	mark(14, SX[5], RY + 0.85, 2.6, "RE-CANISTERING ROBOT - A CART TAKES THE CANISTER BACK TO THE MAGAZINE LOAD STATION")
	mark(15, 3.9, 10.3, 3.2, "COLD GAS - BOTTLE BANK AND COMPRESSOR RECHARGE THE ACCUMULATORS BETWEEN SHOTS - GAUGE")
	mark(16, 12.0, 3.5, 2.0, "STRIX REFUEL DOCK WITH HYDRANT AND FUEL ARM - STRIP-DOWN BENCH FOR DAMAGED DRONES")
	mark(17, 10.8, PCY, 2.9, "RETOOLING CELL - A CART SWAPS THE FIXTURE AND THE SIGN TURNS HARPY TO HALO - MIX BOARD AT THE END")
	mark(18, 6.0, 0.0, 5.0, "WEAPONS LIFT - 16 M SHAFT - THE CART RIDES IT UP WITH A FULL NOSE AND CHARGE PACK - DOWN EMPTY")
	mark(19, 19.3, 4.0, 2.8, "ENERGY STORE - FLYWHEELS AND CABINETS COVER THE COMPRESSOR AND DRIVE SURGES")
	mark(20, -6.5, 7.0, 3.0, "CENTRAL TUBE - THE DRONES CLIMB OUT HERE - THE SHUT GATE CARRIES THE TWO BARREL PORTS")


static func _hall_build(S: Array) -> void:
	gate_frame(S, "w", 5.0, 9.0, 0.0)
	var pt := M.part(S, 1)
	for Y: float in [YA, YB]:
		L.cylf(pt, M.sub(_T, w(Vector3(0.11, Y, ZTOP)), 0.0), -0.24, 0.24, 0.62, 0.0, L.rp(GUN), 14)
	if not LIFTVIEW:   # the furies_lift view draws this door itself, cut low like the wall
		door(S, "n", 5.0, 7.0, lift_door(), 4.5, Color8(82, 90, 84), HAZ_K)
	door(S, "n", 16.0, 19.0, store_door(), 5.0)
	_services(S)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	beacon(pt, 0.6, 5.0, 6.2, true)
	for R in 2:
		_revolver(S, R)
	_transfer(S)
	_chain(S)
	_spent(S)
	_canistering(S)
	_coldgas(S)
	_recovery(S)
	_prod(S)
	_carts(S)
	_people(S)
	_power(S)
	_labels_all()


## The kit's wall_services (same mains and generators), except that the north-wall mains stop at NCUT (x0, x1) when a
## view lays a room open there: the wall in front of it is cut down, so nothing may run across the gap in the air.
static func _services(S: Array) -> void:
	if NCUT.is_empty():
		wall_services(S, NGAPS, [[5, 9]])
		return
	var pt := M.part(S, 1)
	var c0 := float(NCUT[0])
	var c1 := float(NCUT[1])
	for r: Array in [[0.14, c0], [c1, float(W)]]:
		if float(r[1]) - float(r[0]) < 0.2:
			continue
		rod(pt, Vector3(float(r[0]), 0.14, 6.95), Vector3(float(r[1]), 0.14, 6.95), 0.1, FUELC)
		rod(pt, Vector3(float(r[0]), 0.14, 6.6), Vector3(float(r[1]), 0.14, 6.6), 0.08, FOAMC)
	bx(pt, c0 - 0.06, c0, 0.0, 0.26, 6.4, 7.12, STEEL_D)   # blind flanges where the mains stop at the cut
	rod(pt, Vector3(0.14, 0.14, 6.95), Vector3(0.14, float(D), 6.95), 0.1, FUELC)
	rod(pt, Vector3(0.14, 0.14, 6.6), Vector3(0.14, float(D), 6.6), 0.08, FOAMC)
	var x := 2.6
	while x < float(W) - 0.5:
		var free := x < c0 - 0.6 or x > c1 + 0.6
		for g in NGAPS:
			if x > float(g[0]) - 0.6 and x < float(g[1]) + 0.6:
				free = false
		if free:
			foam_gen(pt, "n", x)
		x += 4.0
	var y := 3.0
	while y < float(D) - 0.5:
		if y < 4.4 or y > 9.6:
			foam_gen(pt, "w", y)
		y += 4.0


static func store_door() -> float:
	return float(trk([[0.02, 0.0], [0.08, 1.0], [0.56, 1.0], [0.62, 0.0]]))
