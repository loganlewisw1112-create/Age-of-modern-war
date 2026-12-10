extends "res://tools/art/g13_floor_basilisk.gd"
## UA-03 Basilisk ramp head, seen ATTACHED to the live Basilisk floor. The ramp tube climbs at 60 deg from the floor's
## north wall gate [8, 11]; it is drawn on from the rim to track metre 15, then SHOWN BROKEN (22 m left out), then the
## head from track metre 37 to the surface hatch at 52 m above the floor. The head is drawn 22 m lower along the ramp axis
## than it really is (shift (0, +2.5 tiles, -19.05 m)) so it fits the frame above the floor.
## Loop (same 32 frames as the floor): returner drops through the open hatch onto the empty sled held LEVEL on the tilt
## table .28-.38, locks, the table tilts back to 60 deg .40-.47, the shot flashes up the launch track .43-.45 and releases,
## the sled brakes .45-.48, the traverser switches it to the return track .55-.62, it rolls down onto the tilt table
## .64-.72 (the returner already rode down from .50), and the table tilts it level .72-.80 to wait for the next returner.

const SD := 22.0                     # track metres left out at the break
const SHIFT := Vector3(0.0, 2.75 * 4.0, -19.05)
const PIV := 43.5                    # tilt table pivot (upper end), track metre
const TL := 3.5                      # pivot to sled centre
const D_REL := 46.0
const D_STOP := 52.0
const ZHATCH := 52.0
const RH_PATH := "res://tools/art/g13_floor_basilisk_ramphead.gd"


static func spec() -> Dictionary:
	FOCUS = "ramphead"
	var sp: Dictionary = preload("res://tools/art/g13_floor_basilisk.gd").spec()
	sp.name = "UA-03 BASILISK RAMP HEAD - RELEASE - TRAVERSER - TILT CATCH TABLE - SURFACE HATCH - ATTACHED TO THE LIVE FLOOR"
	sp.file = "floor_basilisk_ramphead"
	sp.key = 12
	sp.sub = "RAMP SHOWN BROKEN - 23 M OF TUBE LEFT OUT - THE HEAD IS DRAWN 19 M LOWER THAN REAL - HATCH 52 M ABOVE THE FLOOR"
	var keep: Array = []
	for t in sp.tubes:   # the storage hangar has its own view; here it would sit under the head
		if float(t.get("rect", [0, 0])[1]) != 20.0:
			keep.append(t)
	sp.tubes = keep
	sp.closeups = [
		{"at": [10.0, -3.4, 17.5], "size": [430, 260], "frame": 11, "title": "TILT CATCH TABLE LEVEL - RETURNER DROPS ONTO THE EMPTY SLED AND LOCKS"},
		{"at": [8.8, -4.3, 23.0], "size": [430, 260], "frame": 15, "title": "RELEASE - HOLDBACK OPENS - INTERCEPTOR FLIES ON - SLED INTO THE BRAKES"},
		{"at": [9.5, -4.9, 27.0], "size": [430, 260], "frame": 18, "title": "TRAVERSER - SWITCHES THE EMPTY SLED FROM THE LAUNCH TRACK TO THE RETURN TRACK"},
		{"at": [9.5, -4.6, 33.0], "size": [430, 260], "frame": 10, "title": "SURFACE BLAST HATCH OPEN - DE-ICING RIM - GUIDE LIGHTS"},
	]
	sp.strip_at = [9.5, -3.8, 22.0]
	sp.strip = [
		{"frame": 10, "text": "HATCH OPEN - RETURNER DROPS TOWARD THE LEVEL CATCH TABLE", "at": [10.0, -3.8, 22.0]},
		{"frame": 12, "text": "LANDS ON THE EMPTY SLED - CRADLE LOCKS", "at": [10.0, -3.4, 18.0]},
		{"frame": 14, "text": "TABLE TILTS BACK TO 60 DEG - THE SHOT COMES UP", "at": [9.5, -3.4, 18.0]},
		{"frame": 15, "text": "RELEASE - INTERCEPTOR OUT OF THE HATCH - SLED BRAKES", "at": [9.0, -4.5, 26.0]},
		{"frame": 16, "text": "RETURNER RIDES DOWN THE RETURN TRACK", "at": [10.2, -3.0, 16.0]},
		{"frame": 18, "text": "TRAVERSER SWITCHES THE EMPTY SLED ACROSS", "at": [9.5, -4.9, 27.0]},
		{"frame": 21, "text": "EMPTY SLED ROLLS DOWN ONTO THE TILT TABLE", "at": [10.2, -4.0, 22.0]},
		{"frame": 25, "text": "TABLE TILTS IT LEVEL - WAITS FOR THE NEXT RETURNER", "at": [10.2, -3.4, 18.0]},
	]
	return sp


static func _th(u: float) -> float:
	return deg_to_rad(float(trk([[0.40, 0.0], [0.47, 60.0], [0.72, 60.0], [0.80, 0.0]], false, u)))


static func _tc(th: float) -> Vector3:   # sled centre on the tilt table (real coordinates)
	return _tp(XR, PIV) + Vector3(0.0, cos(th) * TL / 4.0, -sin(th) * TL)


static func _hatch() -> float:
	return float(trk([[0.22, 0.0], [0.28, 1.0], [0.47, 1.0], [0.53, 0.0]]))


## A sled (and its cargo) at a given centre and pitch: same carriage as the floor's _sled.
static func _sled_at(S: Array, c: Vector3, pitch: float, cargo: String, air := false, plane_dz := 0.0, dmg := 0) -> void:
	var T := M.sub(_T, w(c), -PI * 0.5, pitch)
	var pt := M.part(S, 1)
	if cargo != "only":
		L.bx(pt, T, -2.8, 2.8, -1.45, 1.45, 0.2, 0.5, L.rp(YEL), Vector3(0.1, 0.1, 0.0))
		for f in [-2.1, 2.1]:
			for r in [-1.4, 1.4]:
				L.bx(pt, T, f - 0.4, f + 0.4, r - 0.2, r + 0.2, 0.0, 0.32, L.rp(GUN))
		L.bx(pt, T, -2.8, -2.35, -0.35, 0.35, 0.5, 1.2, L.rp(RED))
		A_haz(pt, T, Vector3(-2.8, 1.46, 0.35), Vector3(2.8, 1.46, 0.35), 14, Vector3(0, 1, 0))
		_cradle(pt, T, 0.5, ALT_SLED)
	if cargo != "" :
		var a := _ba({"alt": ALT_SLED, "lift": 1.0, "lt": 0.6 if air else 0.0, "thr": 0.8 if air else 0.0, "dmg": dmg})
		_plane(S, a, c.x, c.y, c.z + plane_dz, -PI * 0.5, pitch, air)


static func _deck(S: Array, d0: float, d1: float) -> void:
	var pt := M.part(S, 1)
	var nl := Vector3(0, SN, 0.5)
	pg(pt, [_tp(8.0, d0), _tp(11.0, d0), _tp(11.0, d1), _tp(8.0, d1)], RAMPC, nl)
	pg(pt, [_tp(7.6, d0), _tp(8.0, d0), _tp(8.0, d1), _tp(7.6, d1)], LINING, nl)
	for xc in [XL, XR]:
		for s in [-0.35, 0.35]:
			ln(pt, _tp(xc + s, d0) + Vector3(0, 0, 0.06), _tp(xc + s, d1) + Vector3(0, 0, 0.06), STEEL_L, nl)
		pg(pt, [_tp(xc - 0.12, d0) + Vector3(0, 0, 0.02), _tp(xc + 0.12, d0) + Vector3(0, 0, 0.02), _tp(xc + 0.12, d1) + Vector3(0, 0, 0.02),
			_tp(xc - 0.12, d1) + Vector3(0, 0, 0.02)], HAZ_K, nl)
		var k := ceilf(d0) + 0.4
		while k < d1:   # linear-motor stator fins
			ln(pt, _tp(xc - 0.1, k) + Vector3(0, 0, 0.05), _tp(xc + 0.1, k) + Vector3(0, 0, 0.05), FIN, nl)
			k += 1.0
	var g := d0 + 0.5
	while g < d1:   # guide lights along both deck edges
		cz(pt, _tp(8.1, g).x, _tp(8.1, g).y, _tp(8.1, g).z, _tp(8.1, g).z + 0.15, 0.05, Color8(90, 170, 255), 4)
		cz(pt, _tp(10.9, g).x, _tp(10.9, g).y, _tp(10.9, g).z, _tp(10.9, g).z + 0.15, 0.05, Color8(90, 170, 255), 4)
		g += 2.0


static func _brk(S: Array, d: float) -> void:   # break line across the tube: a zigzag in white
	var pt := M.part(S, 1)
	var n := 8
	for i in n:
		var a := _tp(7.6 + 3.4 * i / n, d + (0.6 if i % 2 == 0 else -0.6)) + Vector3(0, 0, 0.1)
		var b := _tp(7.6 + 3.4 * (i + 1) / n, d + (-0.6 if i % 2 == 0 else 0.6)) + Vector3(0, 0, 0.1)
		ln(pt, a, b, Color8(240, 240, 236), Vector3(0, SN, 0.5))


static func rh_build(S: Array) -> void:
	var u := PH
	_deck(S, 8.5, 13.0)
	_brk(S, 13.0)
	for seg in [0, 1]:   # the floor's own sleds while they are on the drawn lower part
		var st := _sled_state(seg, u)
		if float(st.d) >= 8.5 and float(st.d) <= 13.0:
			_sled(S, st)
	var T0 := _T
	_T = M.sub(T0, SHIFT)
	_brk(S, 36.0)
	_deck(S, 36.0, 60.0)
	_head(S, u)
	_T = T0
	mark(101, 9.5, -2.4, 12.0, "RAMP TUBE - 60 DEG - LAUNCH TRACK LEFT - RETURN TRACK RIGHT - SHOWN BROKEN HERE - 22 M LEFT OUT")
	_rh_marks()


static func _head(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var a := _tp(7.6, 36.0)
	var b := _tp(7.6, 60.0)
	pg(pt, [a, b, Vector3(7.6, b.y, ZHATCH), Vector3(7.6, a.y, ZHATCH)], LINING, Vector3(1, 0, 0))   # west wall of the head chamber
	for d in [40.0, 46.0, 52.0]:   # track position sensors and lamps on the wall
		var p := _tp(7.62, d) + Vector3(0, 0, 2.5)
		bx(pt, 7.6, 7.75, p.y - 0.15, p.y + 0.15, p.z, p.z + 0.5, STEEL_D)
		cz(pt, 7.78, p.y, p.z + 0.5, p.z + 0.62, 0.05, Color8(110, 220, 120), 4)
	var fm := _tp(7.6, 43.0) + Vector3(0, 0, 4.0)   # foam monitor on the wall, aimed at the catch table
	cz(pt, 7.75, fm.y, fm.z, fm.z + 0.6, 0.1, FOAMC, 6)
	rod(pt, Vector3(7.75, fm.y, fm.z + 0.6), Vector3(8.6, fm.y + 0.3, fm.z + 0.2), 0.06, FOAMC)
	var gm := Color8(40, 42, 44)
	pg(pt, [_tp(8.0, 37.3) + Vector3(0, 0, 0.03), _tp(11.0, 37.3) + Vector3(0, 0, 0.03), _tp(11.0, 38.1) + Vector3(0, 0, 0.03), _tp(8.0, 38.1) + Vector3(0, 0, 0.03)], gm, Vector3(0, SN, 0.5))   # drain grate
	for k in 4:   # water-cooled deflector plates under the catch table (lift-turbine wash)
		var d0 := 38.5 + k * 1.1
		pg(pt, [_tp(9.4, d0) + Vector3(0, 0, 0.04), _tp(11.0, d0) + Vector3(0, 0, 0.04), _tp(11.0, d0 + 0.9) + Vector3(0, 0, 0.04), _tp(9.4, d0 + 0.9) + Vector3(0, 0, 0.04)], Color8(70, 96, 120), Vector3(0, SN, 0.5))
	ln(pt, _tp(8.0, D_REL) + Vector3(0, 0, 0.1), _tp(9.5, D_REL) + Vector3(0, 0, 0.1), Color8(230, 60, 50), Vector3(0, SN, 0.5))   # release line
	bx(pt, 8.15, 8.35, _tp(8.2, D_REL).y - 0.1, _tp(8.2, D_REL).y + 0.1, _tp(8.2, D_REL).z, _tp(8.2, D_REL).z + 0.9, Color8(196, 40, 36))
	for s in [-0.55, 0.55]:   # eddy-current brake fins either side of the launch track
		rod(pt, _tp(XL + s, D_REL + 1.0) + Vector3(0, 0, 0.25), _tp(XL + s, D_STOP + 0.5) + Vector3(0, 0, 0.25), 0.07, Color8(200, 120, 60))
	var ar := _tp(XL, D_STOP + 3.2)   # arrestor buffer and its two energy absorbers
	bx(pt, XL - 0.5, XL + 0.5, ar.y - 0.12, ar.y + 0.12, ar.z, ar.z + 1.3, YEL)
	for s in [-0.3, 0.3]:
		rod(pt, ar + Vector3(s, 0, 0.6), _tp(XL + s, D_STOP + 6.0) + Vector3(0, 0, 0.6), 0.09, STEEL_L)
	var tx: float = trk([[0.55, XL], [0.62, XR], [0.66, XR], [0.74, XL]])   # traverser carriage on cross rails
	for d in [D_STOP - 2.2, D_STOP + 2.2]:
		ln(pt, _tp(7.95, d) + Vector3(0, 0, 0.1), _tp(11.05, d) + Vector3(0, 0, 0.1), STEEL_L, Vector3(0, SN, 0.5))
	pg(pt, [_tp(tx - 0.75, D_STOP - 2.4) + Vector3(0, 0, 0.15), _tp(tx + 0.75, D_STOP - 2.4) + Vector3(0, 0, 0.15), _tp(tx + 0.75, D_STOP + 2.4) + Vector3(0, 0, 0.15),
		_tp(tx - 0.75, D_STOP + 2.4) + Vector3(0, 0, 0.15)], Color8(150, 120, 70), Vector3(0, SN, 0.5))
	var th := _th(u)   # tilt catch table: plate, pivot axle and the two rams
	var pv := _tp(XR, PIV)
	var tip := pv + Vector3(0, cos(th) * 7.0 / 4.0, -sin(th) * 7.0)
	pg(pt, [pv + Vector3(-0.85, 0, -0.1), pv + Vector3(0.85, 0, -0.1), tip + Vector3(0.85, 0, -0.1), tip + Vector3(-0.85, 0, -0.1)], STEEL_D, Vector3(0, sin(th), cos(th)))
	rod(pt, pv + Vector3(-1.0, 0, -0.1), pv + Vector3(1.0, 0, -0.1), 0.12, STEEL_L)
	for s in [-0.75, 0.75]:
		rod(pt, _tp(XR + s, 36.8) + Vector3(0, 0, 0.2), pv + Vector3(s, cos(th) * 6.0 / 4.0, -sin(th) * 6.0 - 0.2), 0.08, Color8(196, 200, 196))
	_hatch_draw(S, _hatch())
	_rh_sleds(S, u, th)


## Surface blast hatch: two leaves slide apart in x. Leaves are drawn as their rib frames so the head stays visible.
static func _hatch_draw(S: Array, op: float) -> void:
	var pt := M.part(S, 1)
	var y0 := -8.7
	var y1 := -4.8
	var z := ZHATCH
	var rim := Color8(120, 118, 110)
	bx(pt, 6.0, 7.8, y1, y1 + 0.3, z, z + 0.8, rim)       # surface rim (cut through) round the hatch
	bx(pt, 11.2, 13.0, y1, y1 + 0.3, z, z + 0.8, rim)
	bx(pt, 6.0, 13.0, y0 - 0.3, y0, z, z + 0.8, rim)
	ln(pt, Vector3(7.8, y1 + 0.3, z + 0.82), Vector3(11.2, y1 + 0.3, z + 0.82), Color8(240, 140, 50), Vector3(0, 0, 1))   # de-icing heater strip
	ln(pt, Vector3(7.8, y0 - 0.02, z + 0.82), Vector3(11.2, y0 - 0.02, z + 0.82), Color8(240, 140, 50), Vector3(0, 0, 1))
	var sh := 1.7 * op
	for side in [0, 1]:
		var x0 := 7.8 - sh if side == 0 else 9.5 + sh
		var x1 := x0 + 1.7
		var col := Color8(78, 82, 78)
		bx(pt, x0, x1, y0, y0 + 0.2, z + 0.5, z + 0.8, col)
		bx(pt, x0, x1, y1 - 0.2, y1, z + 0.5, z + 0.8, col)
		bx(pt, x0, x0 + 0.15, y0, y1, z + 0.5, z + 0.8, col)
		bx(pt, x1 - 0.15, x1, y0, y1, z + 0.5, z + 0.8, col)
		for k in 3:
			ln(pt, Vector3(x0, y0 + 1.0 + k, z + 0.8), Vector3(x1, y0 + 1.0 + k, z + 0.8), col.darkened(0.3), Vector3(0, 0, 1))
	cz(pt, 12.4, y1 + 0.15, z + 0.8, z + 1.6, 0.1, STEEL_L, 6)   # catch radar on the rim
	bx(pt, 12.2, 12.6, y1 - 0.05, y1 + 0.35, z + 1.6, z + 1.9, Color8(200, 204, 200))


static func _rh_sleds(S: Array, u: float, th: float) -> void:
	var s0 := _sled_state(0, u)
	if u < 0.45 and float(s0.d) >= 36.0:
		_sled(S, s0)
	if u >= 0.45 and u < 0.475:   # released: the interceptor flies on up the axis and out of the hatch
		var dp := 48.8 + 600.0 * (u - 0.45)
		if dp < 62.0:
			_sled_at(S, _tp(XL, dp), PI / 3.0, "only", true)
	if u >= 0.45 and u < 0.72:   # the empty shot sled: brakes, traverser, rolls down to the table
		var x: float = trk([[0.55, XL], [0.62, XR]], false, u)
		var d: float = trk([[0.45, 48.8], [0.48, D_STOP], [0.64, D_STOP], [0.72, 40.0]], false, u)
		_sled_at(S, _tp(x, d), PI / 3.0, "")
	if u >= 0.72 or u < 0.50:   # the sled on the tilt table; the returner on it from .38
		_sled_at(S, _tc(th), th, "ret" if (u >= 0.38 and u < 0.5) else "", false, 0.0, 1)
	if u >= 0.28 and u < 0.38:
		_sled_at(S, _tc(th), th, "only", true, float(trk([[0.28, 15.0], [0.38, 0.0]], false, u)), 1)
	var s1 := _sled_state(1, u)
	if u >= 0.5 and float(s1.d) >= 36.0 and float(s1.d) < 40.0:
		_sled(S, s1)


static func _rm(n: int, p: Vector3, text: String) -> void:
	mark(n, p.x, p.y + SHIFT.y / 4.0, p.z + SHIFT.z, text)


static func _rh_marks() -> void:
	_rm(102, Vector3(9.5, -6.8, ZHATCH + 1.6), "SURFACE BLAST HATCH - TWO LEAVES SLIDE APART - LEAVES SHOWN AS FRAMES TO SEE IN")
	_rm(103, Vector3(9.5, -4.8, ZHATCH + 1.2), "DE-ICING HEATER STRIPS ROUND THE RIM - CATCH RADAR TALKS THE RETURNER DOWN")
	_rm(104, _tc(0.0) + Vector3(0.6, 0, 2.6), "TILT CATCH TABLE - HOLDS THE EMPTY SLED LEVEL - RETURNER HOVERS DOWN AND THE CRADLE LOCKS IT")
	_rm(105, _tp(XR + 0.9, 37.5) + Vector3(0, 0, 1.6), "TABLE RAMS - TILT IT BACK TO 60 DEG SO THE SLED RIDES DOWN THE RETURN TRACK")
	_rm(106, _tp(9.9, 40.0) + Vector3(0, 0, 0.6), "WATER-COOLED DEFLECTOR PLATES UNDER THE CATCH - DRAIN GRATE ACROSS THE TUBE BELOW")
	_rm(107, _tp(8.2, D_REL) + Vector3(0, 0, 1.4), "RELEASE POINT - HOLDBACK OPENS AND THE LUG POST DROPS - THE INTERCEPTOR FLIES ON")
	_rm(108, _tp(XL, D_STOP - 1.5) + Vector3(0, 0, 0.8), "SLED BRAKES - EDDY-CURRENT FINS EITHER SIDE OF THE LAUNCH TRACK")
	_rm(109, _tp(XL, D_STOP + 3.2) + Vector3(0, 0, 1.6), "ARRESTOR - BUFFER AND TWO ENERGY ABSORBERS AT THE TRACK END")
	_rm(110, _tp(9.5, D_STOP + 2.2) + Vector3(0, 0, 0.8), "TRAVERSER - CARRIAGE ON CROSS RAILS SWITCHES THE SLED TO THE RETURN TRACK")
	_rm(111, _tp(7.7, 46.0) + Vector3(0, 0, 3.4), "TRACK SENSORS - FOAM MONITOR ON THE WALL - GUIDE LIGHTS ALONG BOTH DECK EDGES")
	_rm(112, _tp(9.5, 36.0) + Vector3(0, 0, 1.2), "BREAK - THE HEAD IS DRAWN HERE - ITS REAL PLACE IS 22 M FURTHER UP THE TUBE")
