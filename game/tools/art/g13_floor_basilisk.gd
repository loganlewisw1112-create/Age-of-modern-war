extends "res://tools/art/g13_floor_kit.gd"
## UA-03 BASILISK INTERCEPTOR FLOOR (G13 air wing floors, round 2). One loop = ONE catapult shot (answer 12).
## Four sleds circulate on one closed path; sled i sits in segment i at local phase u = PH, so after one loop every
## sled stands where the next one stood:
##   seg 0  ramp foot (alert) -> launch up the 60 deg ramp -> out of sight at the top
##   seg 1  out of sight (crosses to the return track, a returner settles on it) -> rides down into the hall
##   seg 2  down to the transfer table -> the table carries it across to the launch track
##   seg 3  forward under the loader (returner off, armed interceptor on) -> forward to the ramp foot
##
## TIMING TABLE (u = PH)
##   ramp gate        opens .20-.28, shuts .90-.97
##   seg 0 launch     holds at the foot until .30, fires .30-.45 (accelerating), hidden from about .41
##   seg 1 descent    hidden until .50, rides down .50-.90 to y 4.0 on the return track
##   seg 2            rolls to the table .14-.32; table across .40-.60
##   table            back to the return side (empty) .10-.22
##   seg 3            table to loader .00-.10; loader to ramp foot .89-.98; lift turbines down .90-.95, spin .93-1.0
##   loader           hook down .15-.21, up .21-.27, across + rotate .27-.37, down into the berth .37-.42, up .42-.46,
##                    (carousel turns .47-.62), down .62-.67, up .67-.72, across + rotate .72-.82, down on the sled
##                    .82-.86, up .86-.90
##   carousel         turns +60 deg .47-.62; each berth dwells .62 -> .47 next loop (v = dwell time 0 .. .85)
##   berth stations   180 loader - 240 inspection - 300 rearm - 0 refuel - 60 ready - 120 ready next
##   rearm robot      (e = u in .5..1.5) drive out .67-.75, bay open .75-.80, spent rack out .80-.88, new rack in
##                    .88-1.06, bay shut 1.08-1.14, drive home 1.20-1.32, takes the new rack off the cart .57-.61,
##                    puts the spent rack on the cart .61-.65
##   rack cart        prep -> store .45-.57, store -> prep .66-.78
##   weapons lift     platform up .85-.97, door open .90-.97 .. 1.25-1.32, racks roll .00-.15, down .32-.50
##   prep robot       spent rack cart -> lane B .80-.97, new rack lane A -> cart .17-.36
##   hangar door      opens .10-.18, shuts .80-.88 (crew walk out and back)

const SN := 0.8660254
const XL := 8.8          # launch track centre (tiles)
const XR := 10.2         # return track centre
const D_FOOT := -11.2    # track distance (m, + up the ramp from the rim at y -1): ramp foot, y 1.8
const D_LOAD := -30.0    # under the loader, y 6.5
const D_TABLE := -41.6   # on the transfer table, y 9.4
const D_RET := -20.0     # a returner waits here on the return track, y 4.0
const D_HIDE := 22.0
const CC := Vector2(14.5, 6.5)   # carousel centre
const CRAD := 3.5
const BR := 2.15                 # berth aircraft centre radius (tiles)
const ALT_SLED := 1.0
const ALT_BERTH := 0.6
const SLING := 1.9
const ZH_UP := 6.2
const LY0 := 6.0                 # loader girders
const LY1 := 7.0
const FIN := Color8(90, 140, 200)
const FIN_HOT := Color8(170, 220, 255)
const RAMPC := Color8(104, 106, 100)
const HG_PATH := "res://tools/art/g13_floor_basilisk_hangar.gd"
static var FOCUS := ""


static func _hg_open(S: Array, t: Dictionary) -> void:
	load(HG_PATH).hg_build(S, t)


static func _rise() -> float:
	return WHM / (4.0 * tan(deg_to_rad(60.0)))


static func spec() -> Dictionary:
	var paint: Array = []
	paint += rect_segs(8.05, 0.1, 10.95, 8.6, PAINT_DIM, 0.5)
	paint += rect_segs(7.85, 8.55, 11.15, 10.25, PAINT)
	paint += rect_segs(6.7, 2.95, 12.6, 3.45, PAINT_DIM, 0.4)
	paint += rect_segs(5.2, 0.3, 7.6, 4.6, PAINT)
	paint += rect_segs(14.0, 0.2, 17.0, 3.0, PAINT)
	paint += rect_segs(3.3, 5.2, 6.2, 9.2, PAINT)
	paint += rect_segs(6.4, 10.6, 19.6, 13.8, PAINT)
	for i in 4:
		paint += rect_segs(9.0 + i * 2.6, 10.7, 9.0 + i * 2.6, 13.7, PAINT_DIM, 0.3)
	paint += hatch_segs(16.9, 10.7, 19.5, 11.0, PAINT_DIM)
	return {
		"name": "UA-03 BASILISK INTERCEPTOR FLOOR", "file": "floor_basilisk", "frames": 32, "key": 2, "paint": paint,
		"hall": _hall_build,
		"tubes": [   # the hangar first: the ramp and the lift room are drawn over its rock block
			{"kind": "ramp", "axis": "n", "rect": [2.9, 20.0, -13.0, 0.0], "gate": [14, 17], "build": _hangar_build, "cross": _hangar_cross},
			{"kind": "ramp", "axis": "n", "rect": [8.0, 11.0, -1.0 - _rise(), -1.0], "gate": [8, 11], "deep": false,
				"build": _ramp_build, "cross": _ramp_cross},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _wlift_build, "cross": _wlift_cross},
		],
		"closeups": [
			{"at": [9.4, 2.2, 1.5], "size": [430, 260], "frame": 4, "title": "RAMP FOOT - ALERT SLED ON THE LAUNCH TRACK - RETURN TRACK BESIDE IT"},
			{"at": [10.4, 7.6, 2.5], "size": [430, 260], "frame": 11, "title": "LOADER AND TRANSFER TABLE - RETURNER LIFTED OFF THE SLED"},
			{"at": [14.3, 3.4, 2.0], "size": [430, 260], "frame": 24, "title": "CAROUSEL - MONORAIL TAKES THE RETURNER OUT TO THE HANGAR - REARM ROBOT AT THE NEXT BERTH"},
			{"at": [10.3, 11.75, 1.5], "size": [430, 260], "frame": 20, "title": "PULSE LINE - FRAME JIG AND DRILLING AND RIVETING ROBOTS"},
		],
		"strip_size": [434, 280],
		"strip": [
			{"frame": 4, "text": "ALERT - TURBINES SPUN UP ON THE SLED AT THE RAMP FOOT", "at": [9.2, 2.4, 2.0]},
			{"frame": 12, "text": "SHOT - THE LINEAR MOTOR FIRES THE SLED UP THE RAMP", "at": [9.4, 0.6, 3.0]},
			{"frame": 26, "text": "A RETURNER RIDES DOWN THE RETURN TRACK", "at": [10.2, 2.4, 2.0]},
			{"frame": 16, "text": "TRANSFER TABLE CARRIES THE SLED ACROSS", "at": [9.6, 8.4, 1.0]},
			{"frame": 13, "text": "LOADER SETS THE RETURNER IN THE EMPTY BERTH", "at": [11.4, 6.6, 3.0]},
			{"frame": 17, "text": "CAROUSEL TURNS ONE BERTH", "at": [14.4, 6.5, 1.0]},
			{"frame": 27, "text": "LOADER SETS THE NEXT ARMED ONE ON THE SLED", "at": [10.2, 6.6, 3.0]},
			{"frame": 5, "text": "MONORAIL SETS A WARM ONE FROM THE HANGAR IN THE FREE BERTH", "at": [14.0, 2.6, 2.5]},
		],
	}


# ================================================================== small helpers
static func _wt(T: Dictionary, p: Vector3) -> Vector3:   # local point -> world tiles (z metres)
	var q := M.wm(T, p)
	return Vector3(q.x / 4.0, q.y / 4.0, q.z)


static func _ba(o: Dictionary) -> Dictionary:
	var a := BA.hover()
	a.alt = 0.0
	a.tele = 0.0
	a.lift = 0.0
	a.lt = 0.0
	a.thr = 0.0
	a.ph = fposmod(PH * 4.0, 1.0)
	for k in o:
		a[k] = o[k]
	return a


static func _plane(S: Array, a: Dictionary, x: float, y: float, z: float, yaw: float, pitch := 0.0, air := false) -> void:
	O2.air = air
	plane(S, BA, a, x, y, z, yaw, pitch)
	O2.air = false


## Cradle on a sled, berth or cart: the lug post under the belly lug and two chine pads (local metres).
static func _cradle(pt: Dictionary, T: Dictionary, z0: float, alt: float) -> void:
	L.bx(pt, T, 0.65, 1.15, -0.18, 0.18, z0, alt + 0.4, L.rp(STEEL_D))
	for r in [-0.6, 0.6]:
		L.bx(pt, T, -1.5, -1.0, r - 0.1, r + 0.1, z0, alt + 0.45, L.rp(STEEL_D))
		L.bx(pt, T, -1.55, -0.95, r - 0.14, r + 0.14, alt + 0.4, alt + 0.5, L.rp(PADC))


## Packed side-bay rack (answer 10): yellow frame 3 m long with two missiles when full; c = base centre (tiles, m).
static func _srack(S: Array, c: Vector3, yaw: float, full: bool) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(c), yaw)
	L.bx(pt, T2, -1.5, 1.5, -0.42, 0.42, 0.0, 0.1, L.rp(YEL))
	for e in [-1.3, 1.3]:
		L.bx(pt, T2, e - 0.06, e + 0.06, -0.42, 0.42, 0.1, 0.5, L.rp(YEL))
	L.bx(pt, T2, -1.5, 1.5, -0.05, 0.05, 0.44, 0.52, L.rp(YEL))
	if full:
		for yy in [-0.22, 0.22]:
			L.cylf(pt, T2, -1.45, 1.1, 0.1, 0.28, L.rp(WHITE), 8, {}, -1.0, yy)
			L.cylf(pt, T2, 1.1, 1.45, 0.1, 0.28, L.rp(WHITE), 8, {}, 0.02, yy)
			L.cylf(pt, T2, 0.2, 0.36, 0.11, 0.28, L.rp(RED), 8, {}, -1.0, yy)


## Two-link orange robot arm from base b to tool tip p (tiles, z metres), gripper at the tip.
static func _arm(pt: Dictionary, b: Vector3, p: Vector3) -> void:
	cz(pt, b.x, b.y, b.z, b.z + 0.35, 0.3, ORANGE, 8)
	var s := b + Vector3(0, 0, 0.45)
	var e := (s + p) * 0.5 + Vector3(0, 0, 0.9)
	beam(pt, s, e, 0.3, 0.32, ORANGE)
	beam(pt, e, p + Vector3(0, 0, 0.3), 0.22, 0.24, ORANGE)
	rod(pt, p + Vector3(0, 0, 0.3), p + Vector3(0, 0, 0.05), 0.07, STEEL_L)
	bx(pt, p.x - 0.09, p.x + 0.09, p.y - 0.09, p.y + 0.09, p.z - 0.1, p.z + 0.05, STEEL_D)


# ================================================================== catapult track geometry
## Track point at distance d metres up-track from the rim (d < 0: flat in the passage and hall).
static func _tp(x: float, d: float) -> Vector3:
	if d <= 0.0:
		return Vector3(x, -1.0 - d / 4.0, 0.0)
	return Vector3(x, -1.0 - d * 0.125, d * SN)


static func _sled_state(seg: int, u: float) -> Dictionary:
	var r := {"x": XL, "d": D_FOOT, "cargo": "", "lift": 0.0, "lt": 0.0, "thr": 0.0}
	match seg:
		0:
			var t := clampf((u - 0.3) / 0.15, 0.0, 1.0)
			r.d = D_FOOT + 60.0 * t * t
			r.cargo = "arm"
			r.lift = 1.0
			r.lt = 0.3
			r.thr = 0.8 if float(r.d) > 0.0 else 0.0
		1:
			r.x = XR
			r.d = float(trk([[0.5, 40.0], [0.9, D_RET]], false, u))
			r.cargo = "ret"
			r["dmg"] = 1
			r["bay"] = [0.0, _pit_bay()]
		2:
			r.x = float(trk([[0.4, XR], [0.6, XL]], false, u))
			r.d = float(trk([[0.26, D_RET], [0.36, D_TABLE]], false, u))
			r.cargo = "ret"
			r["dmg"] = 1 if u < 0.06 else 0
			r["bay"] = [0.0, _pit_bay()]
		3:
			r.d = float(trk([[0.0, D_TABLE], [0.1, D_LOAD], [0.89, D_LOAD], [0.98, D_FOOT]], false, u))
			if u < 0.21:
				r.cargo = "ret"
			elif u >= 0.86:
				r.cargo = "arm"
			r.lift = ss(0.9, 0.95, u)
			r.lt = 0.3 * ss(0.93, 1.0, u)
	return r


## A sled with its cargo: low yellow carriage on four bogies, reaction fin down into the trough between the stator
## fins, holdback at the rear, lug post and chine pads, water-cooled deflector plates under the lift turbines.
static func _sled(S: Array, st: Dictionary) -> void:
	var x: float = st.x
	var d: float = st.d
	if d > D_HIDE:
		return
	var pf := _tp(x, d + 2.6)
	var pb := _tp(x, d - 2.6)
	var c := (pf + pb) * 0.5
	var pitch := atan2(pf.z - pb.z, (pb.y - pf.y) * 4.0)
	var T := M.sub(_T, w(c), -PI * 0.5, pitch)
	var pt := M.part(S, 1)
	L.bx(pt, T, -2.8, 2.8, -1.45, 1.45, 0.2, 0.5, L.rp(YEL), Vector3(0.1, 0.1, 0.0))
	for f in [-2.1, 2.1]:
		for r in [-1.4, 1.4]:
			L.bx(pt, T, f - 0.4, f + 0.4, r - 0.2, r + 0.2, 0.0, 0.32, L.rp(GUN))
	L.bx(pt, T, -2.6, 2.6, -0.06, 0.06, -0.2, 0.2, L.rp(STEEL_L))
	L.bx(pt, T, -2.8, -2.35, -0.35, 0.35, 0.5, 1.2, L.rp(RED))
	for f in [2.0, -1.7]:
		M.dpoly(pt, T, [Vector3(f - 0.6, -0.9, 0.51), Vector3(f + 0.6, -0.9, 0.51), Vector3(f + 0.6, 0.9, 0.51), Vector3(f - 0.6, 0.9, 0.51)], STEEL_D, Vector3(0, 0, 1))
		for k in 3:
			M.dline(pt, T, Vector3(f - 0.5, -0.6 + k * 0.6, 0.52), Vector3(f + 0.5, -0.6 + k * 0.6, 0.52), BLUE, Vector3(0, 0, 1))
	A_haz(pt, T, Vector3(2.8, -1.45, 0.35), Vector3(2.8, 1.45, 0.35), 8, Vector3(1, 0, 0))
	A_haz(pt, T, Vector3(-2.8, 1.46, 0.35), Vector3(2.8, 1.46, 0.35), 14, Vector3(0, 1, 0))
	_cradle(pt, T, 0.5, ALT_SLED)
	if String(st.cargo) != "":
		var a := _ba({"alt": ALT_SLED, "lift": st.lift, "lt": st.lt, "thr": st.thr, "dmg": int(st.get("dmg", 0)),
			"bay": st.get("bay", [0.0, 0.0])})
		_plane(S, a, c.x, c.y, c.z, -PI * 0.5, pitch, float(st.lt) > 0.02 or float(st.thr) > 0.02)
		if float(st.lt) > 0.02 and d < 0.0:   # turbines spun up: hot wash on the water-cooled deflector plates
			jet_wash(pt, c.x, c.y, 0.05, clampf(float(st.lt) * 2.5, 0.0, 1.0))


static func A_haz(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	for i in n:
		M.dline(pt, T, a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), YEL if i % 2 == 0 else HAZ_K, nl)


static func _table_x() -> float:
	return float(trk([[0.1, XL], [0.22, XR], [0.4, XR], [0.6, XL]]))


# ================================================================== ramp tube (behind the north wall at x 8..11)
static func _ramp_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	var dt := 14.0
	var nl := Vector3(0, SN, 0.5)
	M.face(pt, _T, [w(_tp(8.0, 0.0)), w(_tp(11.0, 0.0)), w(_tp(11.0, dt)), w(_tp(8.0, dt))], w(Vector3(9.5, -1.3, -3.0)), L.rp(RAMPC))
	bx(pt, 7.6, 8.0, -1.0 - dt * 0.125 - 0.3, -1.0, -0.5, WHM + 5.0, LINING)
	for xc in [XL, XR]:
		for s in [-0.35, 0.35]:
			ln(pt, _tp(xc + s, 0.0) + Vector3(0, 0, 0.06), _tp(xc + s, dt) + Vector3(0, 0, 0.06), STEEL_L, nl)
			ln(pt, Vector3(xc + s, 0.0, 0.03), Vector3(xc + s, -1.0, 0.03), STEEL_L, Vector3(0, 0, 1))
		pg(pt, [_tp(xc - 0.12, 0.0) + Vector3(0, 0, 0.02), _tp(xc + 0.12, 0.0) + Vector3(0, 0, 0.02), _tp(xc + 0.12, dt) + Vector3(0, 0, 0.02),
			_tp(xc - 0.12, dt) + Vector3(0, 0, 0.02)], HAZ_K, nl)
		pg(pt, [Vector3(xc - 0.12, 0.0, 0.02), Vector3(xc + 0.12, 0.0, 0.02), Vector3(xc + 0.12, -1.0, 0.02), Vector3(xc - 0.12, -1.0, 0.02)], HAZ_K)
		var k := 0.4
		while k < dt:
			ln(pt, _tp(xc - 0.1, k) + Vector3(0, 0, 0.05), _tp(xc + 0.1, k) + Vector3(0, 0, 0.05), FIN, nl)
			k += 1.0
	for k in 3:
		pg(pt, [Vector3(8.02, -1.2 - k * 0.35, 4.4), Vector3(8.02, -1.35 - k * 0.35, 4.4), Vector3(8.02, -1.35 - k * 0.35, 4.75),
			Vector3(8.02, -1.2 - k * 0.35, 4.75)], LAMP, Vector3(1, 0, 0))
	mark(1, 9.5, -1.6, 3.6, "RAMP TUBE - 12 M WIDE - 60 DEG - TWO LINEAR-MOTOR TRACKS - SLEDS FIRE UP AND RELEASE AT THE TOP")


static func _ramp_cross(S: Array) -> void:
	for seg in 4:
		var st := _sled_state(seg, PH)
		if float(st.d) > -18.0:   # near or behind the gate (y < 3.5)
			_sled(S, st)


# ================================================================== weapons lift (behind the north wall, x 5..7)
const LANE_A := 5.65    # new racks roll out of the lift on this flush roller lane
const LANE_B := 6.45    # spent racks roll back in on this one
const LANE_Y := 1.3


static func _wlift_z() -> float:
	return float(trk([[0.32, 0.0], [0.5, -6.0], [0.85, -6.0], [0.97, 0.0]]))


static func _wdoor() -> float:
	return float(trk([[0.25, 1.0], [0.32, 0.0], [0.9, 0.0], [0.97, 1.0]]))


static func _wlift_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for x in [5.05, 6.85]:   # linear-motor guide columns either side of the platform
		bx(pt, x, x + 0.1, -2.45, -2.3, -6.0, 4.4, STEEL_D)
		bx(pt, x + 0.02, x + 0.08, -2.3, -2.26, -6.0, 4.4, FIN)
	mark(6, 6.0, -1.2, 4.6, "WEAPONS LIFT - FAST LINEAR-MOTOR LIFT FROM THE DEEP MAGAZINE - FULL RACKS UP - SPENT RACKS DOWN")


static func _wlift_cross(S: Array) -> void:
	var z := _wlift_z()
	lift_platform(S, 5.1, 6.9, -2.3, -0.2, z)
	var gm := M.part(S, -1)
	for lx in [LANE_A, LANE_B]:   # flush powered roller lanes from the lift into the prep bay
		pg(gm, [Vector3(lx - 0.2, -0.2, 0.0), Vector3(lx + 0.2, -0.2, 0.0), Vector3(lx + 0.2, 1.8, 0.0), Vector3(lx - 0.2, 1.8, 0.0)], Color8(44, 46, 48))
		var y := -0.15
		while y < 1.8:
			ln(gm, Vector3(lx - 0.18, y, 0.01), Vector3(lx + 0.18, y, 0.01), STEEL_L, Vector3(0, 0, 1))
			y += 0.12
	# new full rack: on the platform (coming up from the magazine), rolls out .00-.15, robot takes it at .21
	if PH >= 0.5:
		_srack(S, Vector3(LANE_A, -1.2, z), PI * 0.5, true)
	elif PH < 0.21:
		_srack(S, Vector3(LANE_A, float(trk([[0.0, -1.2], [0.15, LANE_Y]], false)), 0.0), PI * 0.5, true)
	# spent rack: put on lane B at .95, rolls in .00-.15, goes down with the platform .32-.50
	if PH >= 0.95:
		_srack(S, Vector3(LANE_B, LANE_Y, 0.0), PI * 0.5, false)
	elif PH < 0.5:
		_srack(S, Vector3(LANE_B, float(trk([[0.0, LANE_Y], [0.15, -1.2]], false)), z), PI * 0.5, false)


# ================================================================== hangar (behind the north wall, x 14..17)
static func _hangar_build(S: Array, t: Dictionary) -> void:
	_hg_open(S, t)   # the storage hangar and its door bay, laid open right up to the north wall
	mark(17, 13.6, -1.6, 1.2, "HANGAR DOOR BAY - LAID OPEN - QUEUE HEAD AND DROP SLOT - NEW AIRFRAMES FROM THE LINE COME IN")
	mark(28, 14.75, 1.0, 5.3, "TRANSFER MONORAIL - HANGAR QUEUE TO THE CAROUSEL - RETURNER OUT TO THE HANGAR - WARM ONE IN")


static func _hangar_cross(S: Array) -> void:
	_line_cart_out(S)
	_xfer(S)
	fig(S, WORKER, 18.7, 0.7, 5, "act_0")   # hangar crew: checks each cart through the door


# ================================================================== transfer monorail (hangar queue <-> carousel 240)
## One overhead I-beam rail hung from the roof, 4.8 m up (under the 5 m door), from over the queue head C in the
## hangar, through the door, to over the carousel's transfer berth (240 deg). A trolley with a hoist and a rotating
## hook block and strongback. e = PH (+1 before .5):
##   .64-.72 lifts the returner out of berth 240 (it turned in from the loader berth at .62)
##   .72-.84 carries it through the door to the drop slot D, turning it nose-south; down onto the empty cart .84-.87
##   .89-.93 back to the queue head C; lifts the warm interceptor off .93-1.01
##   1.01-1.17 carries it out through the door, turning it to the berth; sets it in berth 240 1.17-1.21; parks
const RAILP := [Vector2(14.75, -4.6), Vector2(14.75, 2.0), Vector2(13.425, 4.638)]
const XT_C := 0.0471
const XT_D := 0.3193
const XZT := 4.3
const XRZ := 4.8


static func _xf_state() -> Dictionary:
	var e := _e()
	var y240 := deg_to_rad(240.0)
	var t := float(trk([[0.72, 1.0], [0.84, XT_D], [0.89, XT_D], [0.93, XT_C], [1.01, XT_C], [1.17, 1.0]], false, e))
	var zb := ALT_BERTH + SLING
	var zq := 0.55 + 0.6 + SLING
	var zh := float(trk([[0.64, XZT], [0.68, zb], [0.72, XZT], [0.84, XZT], [0.87, zq], [0.89, XZT], [0.93, XZT], [0.97, zq],
		[1.01, XZT], [1.17, XZT], [1.21, zb], [1.25, XZT]], false, e))
	var yaw := float(trk([[0.72, y240], [0.84, PI * 0.5], [1.01, PI * 0.5], [1.17, y240]], false, e))
	var cargo := ""
	if e >= 0.68 and e < 0.87:
		cargo = "ret"
	elif e >= 0.97 and e < 1.21:
		cargo = "warm"
	var q := along(RAILP, t)
	return {"p": q.p, "zh": zh, "yaw": yaw, "cargo": cargo, "moving": (e > 0.72 and e < 0.84) or (e > 1.01 and e < 1.17)}


static func _xfer(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in RAILP.size() - 1:   # the rail: I-beam web and flanges
		var a: Vector2 = RAILP[i]
		var b: Vector2 = RAILP[i + 1]
		beam(pt, Vector3(a.x, a.y, XRZ + 0.1), Vector3(b.x, b.y, XRZ + 0.1), 0.12, 0.2, Color8(96, 104, 110))
		beam(pt, Vector3(a.x, a.y, XRZ - 0.02), Vector3(b.x, b.y, XRZ - 0.02), 0.3, 0.06, YEL)
	for hp in [Vector2(14.75, -4.4), Vector2(14.75, -2.6), Vector2(14.75, 1.0), Vector2(14.2, 3.1), Vector2(13.5, 4.5)]:
		rod(pt, Vector3(hp.x, hp.y, XRZ + 0.2), Vector3(hp.x, hp.y, 7.3), 0.05, STEEL_L)   # hangers to the roof steel
		bx(pt, hp.x - 0.15, hp.x + 0.15, hp.y - 0.06, hp.y + 0.06, 7.25, 7.35, STEEL_D)
	bx(pt, 14.6, 14.9, -4.65, -4.55, XRZ - 0.25, XRZ + 0.25, RED)   # end stops
	var st := _xf_state()
	var p: Vector2 = st.p
	var zh: float = st.zh
	bx(pt, p.x - 0.22, p.x + 0.22, p.y - 0.3, p.y + 0.3, XRZ - 0.4, XRZ - 0.05, ORANGE)   # trolley and hoist
	cz(pt, p.x, p.y, XRZ - 0.55, XRZ - 0.4, 0.16, STEEL_D, 8)
	for s in [-0.07, 0.07]:
		ln(pt, Vector3(p.x + s, p.y, XRZ - 0.55), Vector3(p.x + s, p.y, zh + 0.55), HAZ_K)
	cz(pt, p.x, p.y, zh + 0.25, zh + 0.55, 0.2, ORANGE, 8)   # rotating hook block
	beacon(pt, p.x + 0.2, p.y, XRZ - 0.05, bool(st.moving))
	var T := M.sub(_T, w(Vector3(p.x, p.y, zh)), float(st.yaw))
	L.bx(pt, T, -2.4, 3.0, -0.16, 0.16, 0.0, 0.25, L.rp(YEL))
	for e2 in [[-2.2, -2.0, 0.5], [2.8, 2.4, 0.35]]:
		for s in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(e2[0], 0.0, 0.0), Vector3(e2[1], s * float(e2[2]), 1.25 - SLING), HAZ_K)
	if String(st.cargo) != "":
		_plane(S, _ba({"alt": 0.0}), p.x, p.y, zh - SLING, float(st.yaw))


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	var gop := float(trk([[0.2, 0.0], [0.28, 1.0], [0.9, 1.0], [0.97, 0.0]]))
	if FOCUS == "lift":   # cutaway: the ramp gate frame and the wall 7-8 cut off at 0.7 m too, the pipes stop either side
		var sp := M.part(S, 1)
		bx(sp, 7.0, 8.0, -0.5, 0.25, 0.0, 0.7, STEEL_D)
		bx(sp, 11.0, 11.35, -0.5, 0.25, 0.0, 0.7, STEEL_D)
		pg(sp, [Vector3(7.0, -0.5, 0.71), Vector3(8.0, -0.5, 0.71), Vector3(8.0, 0.25, 0.71), Vector3(7.0, 0.25, 0.71)], HAZ_K)
		var hf := 1.5 * (1.0 - gop)
		if hf > 0.02:
			bx(sp, 8.0, 8.0 + hf, -0.2, 0.05, 0.0, 0.7, Color8(88, 94, 92))
			bx(sp, 11.0 - hf, 11.0, -0.2, 0.05, 0.0, 0.7, Color8(88, 94, 92))
		for seg in [[0.14, 2.9], [11.35, 20.0]]:
			rod(sp, Vector3(seg[0], 0.14, 6.95), Vector3(seg[1], 0.14, 6.95), 0.1, FUELC)
			rod(sp, Vector3(seg[0], 0.14, 6.6), Vector3(seg[1], 0.14, 6.6), 0.08, FOAMC)
		rod(sp, Vector3(0.14, 0.14, 6.95), Vector3(0.14, 14.0, 6.95), 0.1, FUELC)
		rod(sp, Vector3(0.14, 0.14, 6.6), Vector3(0.14, 14.0, 6.6), 0.08, FOAMC)
		for fx in [12.5, 18.5]:
			foam_gen(sp, "n", fx)
	else:
		gate_frame(S, "n", 8.0, 11.0, gop)
		wall_services(S, [[5, 7], [8, 11], [14, 17]], [])
	_tracks(S)
	for seg in 4:
		var st := _sled_state(seg, PH)
		if float(st.d) <= -18.0:
			_sled(S, st)
	_table(S)
	_loader(S)
	_carousel(S)
	_stations(S)
	_store(S)
	if FOCUS == "lift":   # cutaway: the blast door and its frame cut off at 0.7 m so the room behind shows
		var cp := M.part(S, 1)
		bx(cp, 4.75, 5.0, -0.3, 0.2, 0.0, 0.7, STEEL_D)
		bx(cp, 7.0, 7.25, -0.3, 0.2, 0.0, 0.7, STEEL_D)
		if 4.5 * _wdoor() < 0.68:   # the leaf shows only once it is down inside the 0.7 m cut
			bx(cp, 5.0, 7.0, -0.15, 0.08, 4.5 * _wdoor(), 0.7, Color8(82, 90, 84))
	else:
		door(S, "n", 5.0, 7.0, _wdoor(), 4.5, Color8(82, 90, 84), YEL)
	door(S, "n", 14.0, 17.0, 1.0, 5.0)   # stays up while the floor runs (the monorail passes it; shuts on alarm)
	_prep(S)
	_repair(S)
	_line(S)
	_booth_alert(S)
	_pitstop(S)
	if FOCUS == "ramphead":
		load("res://tools/art/g13_floor_basilisk_ramphead.gd").rh_build(S)
	if FOCUS != "":
		var keep: Array = []
		for lb in _labels:
			if int(lb.n) >= 100:
				lb.n = int(lb.n) - 100
				keep.append(lb)
		_labels = keep
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))


## Both linear-motor tracks across the hall (gate to the transfer table): rails, trough and stator fins.
static func _tracks(S: Array) -> void:
	var gm := M.part(S, -1)
	var pt := M.part(S, 1)
	var firing := PH > 0.29 and PH < 0.4
	for xc in [XL, XR]:
		for s in [-0.35, 0.35]:
			pg(gm, [Vector3(xc + s - 0.07, 0.0, 0.0), Vector3(xc + s + 0.07, 0.0, 0.0), Vector3(xc + s + 0.07, 8.6, 0.0), Vector3(xc + s - 0.07, 8.6, 0.0)], HAZ_K)
			ln(gm, Vector3(xc + s, 0.0, 0.02), Vector3(xc + s, 8.6, 0.02), STEEL_L, Vector3(0, 0, 1))
		pg(gm, [Vector3(xc - 0.13, 0.0, 0.0), Vector3(xc + 0.13, 0.0, 0.0), Vector3(xc + 0.13, 8.6, 0.0), Vector3(xc - 0.13, 8.6, 0.0)], Color8(28, 30, 32))
		var y := 0.15
		while y < 8.5:
			var hot: bool = firing and xc == XL and y < 3.2
			bx(pt, xc - 0.025, xc + 0.025, y, y + 0.2, 0.0, 0.22, FIN_HOT if hot else FIN)
			y += 0.3
	# water-cooled blast deflector plates under the alert interceptor's lift turbines
	for yy in [1.0, 2.0]:
		for s in [-1.0, 1.0]:
			var x0: float = XL + s * 0.16
			var x1: float = XL + s * 0.28
			pg(gm, [Vector3(minf(x0, x1), yy, 0.0), Vector3(maxf(x0, x1), yy, 0.0), Vector3(maxf(x0, x1), yy + 0.75, 0.0), Vector3(minf(x0, x1), yy + 0.75, 0.0)], STEEL_D)
			ln(gm, Vector3((x0 + x1) * 0.5, yy, 0.01), Vector3((x0 + x1) * 0.5, yy + 0.75, 0.01), BLUE, Vector3(0, 0, 1))
	# feeder cable trench from the drive cabinets to both tracks
	pg(gm, [Vector3(8.4, 0.7, 0.0), Vector3(11.2, 0.7, 0.0), Vector3(11.2, 0.82, 0.0), Vector3(8.4, 0.82, 0.0)], Color8(40, 42, 40))
	ln(gm, Vector3(8.4, 0.83, 0.01), Vector3(11.2, 0.83, 0.01), YEL, Vector3(0, 0, 1))


## Transfer table: a deck with a short track section riding on two cross rails in a shallow pit (y 8.6..10.2).
static func _table(S: Array) -> void:
	var gm := M.part(S, -1)
	pg(gm, [Vector3(7.9, 8.6, 0.0), Vector3(11.1, 8.6, 0.0), Vector3(11.1, 10.2, 0.0), Vector3(7.9, 10.2, 0.0)], Color8(34, 36, 38))
	for ry in [8.75, 10.05]:
		pg(gm, [Vector3(7.9, ry - 0.05, 0.0), Vector3(11.1, ry - 0.05, 0.0), Vector3(11.1, ry + 0.05, 0.0), Vector3(7.9, ry + 0.05, 0.0)], STEEL_L)
	var x := 8.0
	while x < 11.05:
		ln(gm, Vector3(x, 9.38, 0.01), Vector3(x, 9.42, 0.01), STEEL_L, Vector3(0, 0, 1))
		x += 0.12
	pg(gm, [Vector3(7.9, 9.37, 0.0), Vector3(11.1, 9.37, 0.0), Vector3(11.1, 9.43, 0.0), Vector3(7.9, 9.43, 0.0)], STEEL_D)
	var tx := _table_x()
	var pt := M.part(S, 1)
	bx(pt, tx - 0.62, tx + 0.62, 8.62, 10.18, -0.05, 0.03, STEEL_D)
	haz(pt, Vector3(tx - 0.62, 10.18, 0.0), Vector3(tx + 0.62, 10.18, 0.0), 8, Vector3(0, 1, 0))
	haz(pt, Vector3(tx + 0.62, 8.62, 0.0), Vector3(tx + 0.62, 10.18, 0.0), 8, Vector3(1, 0, 0))
	for s in [-0.35, 0.35]:
		ln(pt, Vector3(tx + s, 8.62, 0.04), Vector3(tx + s, 10.18, 0.04), STEEL_L, Vector3(0, 0, 1))
	var y := 8.7
	while y < 10.1:
		bx(pt, tx - 0.025, tx + 0.025, y, y + 0.2, 0.0, 0.22, FIN)
		y += 0.3
	for ry in [8.75, 10.05]:   # drive bogies on the cross rails, pinion box on the rack
		bx(pt, tx - 0.5, tx - 0.25, ry - 0.08, ry + 0.08, -0.05, 0.25, GUN)
		bx(pt, tx + 0.25, tx + 0.5, ry - 0.08, ry + 0.08, -0.05, 0.25, GUN)
	bx(pt, tx + 0.45, tx + 0.62, 9.25, 9.55, 0.0, 0.45, ORANGE)


# ================================================================== loader (transfer gantry) and ready carousel
static func _loader_state(u: float) -> Dictionary:
	var bx_ := CC.x - BR
	var zs := ALT_SLED + SLING
	var zb := ALT_BERTH + SLING
	var x := float(trk([[0.27, XL], [0.37, bx_], [0.72, bx_], [0.82, XL]], false, u))
	var yaw := float(trk([[0.27, -PI * 0.5], [0.37, -PI], [0.72, -PI], [0.82, -PI * 0.5]], false, u))
	var zh := float(trk([[0.15, ZH_UP], [0.21, zs], [0.27, ZH_UP], [0.37, ZH_UP], [0.42, zb], [0.46, ZH_UP], [0.62, ZH_UP],
		[0.67, zb], [0.72, ZH_UP], [0.82, ZH_UP], [0.86, zs], [0.9, ZH_UP]], false, u))
	var cargo := ""
	if u >= 0.21 and u < 0.42:
		cargo = "ret"
	elif u >= 0.67 and u < 0.86:
		cargo = "arm"
	return {"x": x, "yaw": yaw, "zh": zh, "cargo": cargo}


## Transfer gantry: two box girders on legs from the track side (x 7.75) to the carousel's fixed hub, a trolley with
## a hoist, a rotating hook block and a strongback with four slings to the interceptor's lift points.
static func _loader(S: Array) -> void:
	var pt := M.part(S, 1)
	for y in [LY0, LY1]:
		for x in [7.75, 14.5]:
			rod(pt, Vector3(x, y, 0.0), Vector3(x, y, 6.5), 0.2, YEL)
			bx(pt, x - 0.18, x + 0.18, y - 0.18, y + 0.18, 0.0, 0.25, STEEL_D)
		bx(pt, 7.55, 14.7, y - 0.13, y + 0.13, 6.5, 7.05, YEL)
		haz(pt, Vector3(7.55, y + 0.135, 6.78), Vector3(14.7, y + 0.135, 6.78), 40, Vector3(0, 1, 0))
		rod(pt, Vector3(7.75, y, 4.0), Vector3(8.6, y, 6.5), 0.08, YEL)
	for x in [7.75, 14.5]:
		bx(pt, x - 0.12, x + 0.12, LY0, LY1, 6.4, 6.8, YEL)
		rod(pt, Vector3(x, LY0, 1.0), Vector3(x, LY1, 5.5), 0.06, YEL)
	var st := _loader_state(PH)
	var x0: float = st.x
	var zh: float = st.zh
	bx(pt, x0 - 0.3, x0 + 0.3, LY0 - 0.2, LY1 + 0.2, 7.05, 7.3, STEEL)
	cz(pt, x0, 6.5, 6.75, 7.05, 0.2, STEEL_D, 8)
	for s in [-0.06, 0.06]:
		ln(pt, Vector3(x0 + s, 6.5, 6.75), Vector3(x0 + s, 6.5, zh + 0.6), HAZ_K)
	cz(pt, x0, 6.5, zh + 0.25, zh + 0.6, 0.22, ORANGE, 8)   # rotator
	var T := M.sub(_T, w(Vector3(x0, 6.5, zh)), float(st.yaw))
	L.bx(pt, T, -2.4, 3.0, -0.16, 0.16, 0.0, 0.25, L.rp(YEL))
	A_haz(pt, T, Vector3(-2.4, 0.17, 0.12), Vector3(3.0, 0.17, 0.12), 12, Vector3(0, 1, 0))
	for e in [[-2.2, -2.0, 0.5], [2.8, 2.4, 0.35]]:
		for s in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(e[0], 0.0, 0.0), Vector3(e[1], s * float(e[2]), 1.25 - SLING), HAZ_K)
	if String(st.cargo) != "":
		_plane(S, _ba({"alt": 0.0}), x0, 6.5, zh - SLING, float(st.yaw))
	mark(7, 11.0, 6.5, 7.2, "LOADER - TRANSFER GANTRY - ROTATING HOOK AND STRONGBACK - RETURNER OFF THE SLED - NEXT ONE ON")


static func _rot() -> float:
	return ss(0.47, 0.62, PH)


## Dwell time of a berth at its station (0 .. .85) and whether the carousel is turning.
static func _dwell() -> float:
	return PH - 0.62 if PH >= 0.62 else PH + 0.38


## Ready carousel: a flush turntable ring round a fixed hub, six radial berths with cradle pads; rim drives with
## pinions on the ring gear; tick marks on the rim show it turning.
static func _carousel(S: Array) -> void:
	var gm := M.part(S, -1)
	var pt := M.part(S, 1)
	var rot := _rot()
	var ring: Array = []
	var hub: Array = []
	for i in 40:
		var t := TAU * i / 40.0
		ring.append(Vector3(CC.x + cos(t) * CRAD, CC.y + sin(t) * CRAD, 0.0))
		hub.append(Vector3(CC.x + cos(t) * 0.8, CC.y + sin(t) * 0.8, 0.0))
	pg(gm, ring, Color8(70, 74, 76))
	pg(gm, hub, Color8(96, 100, 98))
	for i in 40:
		var t0 := TAU * i / 40.0
		var t1 := TAU * (i + 1) / 40.0
		ln(gm, Vector3(CC.x + cos(t0) * CRAD, CC.y + sin(t0) * CRAD, 0.01), Vector3(CC.x + cos(t1) * CRAD, CC.y + sin(t1) * CRAD, 0.01), YEL if i % 2 == 0 else HAZ_K, Vector3(0, 0, 1))
		ln(gm, Vector3(CC.x + cos(t0) * 0.8, CC.y + sin(t0) * 0.8, 0.01), Vector3(CC.x + cos(t1) * 0.8, CC.y + sin(t1) * 0.8, 0.01), YEL, Vector3(0, 0, 1))
	for k in 36:   # ring gear marks, turning with the ring
		var t := TAU * k / 36.0 + rot * PI / 3.0
		ln(gm, Vector3(CC.x + cos(t) * 3.2, CC.y + sin(t) * 3.2, 0.01), Vector3(CC.x + cos(t) * 3.42, CC.y + sin(t) * 3.42, 0.01), STEEL_L, Vector3(0, 0, 1))
	for j in 6:
		var ang := PI + (float(j) + rot) * PI / 3.0
		for s in [-0.28, 0.28]:
			ln(gm, Vector3(CC.x + cos(ang + s) * 0.95, CC.y + sin(ang + s) * 0.95, 0.01), Vector3(CC.x + cos(ang + s * 0.4) * 3.3, CC.y + sin(ang + s * 0.4) * 3.3, 0.01), PAINT_DIM, Vector3(0, 0, 1))
		var T := M.sub(_T, w(Vector3(CC.x + cos(ang) * BR, CC.y + sin(ang) * BR, 0.0)), ang)
		_cradle(pt, T, 0.0, ALT_BERTH)
	for k in 6:   # rim drives (fixed): motor, gearbox, pinion on the ring
		var t := PI / 6.0 + k * PI / 3.0
		var p := Vector2(CC.x + cos(t) * 3.68, CC.y + sin(t) * 3.68)
		bx(pt, p.x - 0.14, p.x + 0.14, p.y - 0.14, p.y + 0.14, 0.0, 0.55, Color8(80, 88, 96))
		cz(pt, CC.x + cos(t) * 3.47, CC.y + sin(t) * 3.47, 0.0, 0.2, 0.12, STEEL_L, 8)
	mark(8, 14.5, 6.5, 1.0, "READY CAROUSEL - SIX RADIAL BERTHS - TURNS ONE BERTH (60 DEG) PER SHOT - RIM DRIVES - FIXED HUB")
	_berths(S)


static func _berths(S: Array) -> void:
	var rot := _rot()
	var v := _dwell()
	var turning := PH > 0.47 and PH < 0.62
	for j in 6:
		var ang := PI + (float(j) + rot) * PI / 3.0
		var m := posmod(j + (1 if PH >= 0.62 else 0), 6)
		if m == 0 and not turning and v >= 0.05 and v < 0.79:
			continue   # the loader has it (or the berth is waiting for the returner)
		if m == 1 and not turning and v >= 0.06 and v < 0.59:
			continue   # the transfer monorail has it (returner out, then the warm one from the hangar in)
		var o := {"alt": ALT_BERTH}
		if m == 2 and not turning:
			o["bay"] = [_bay_open(), 0.0]
		_plane(S, _ba(o), CC.x + cos(ang) * BR, CC.y + sin(ang) * BR, 0.0, ang)


static func _bay_open() -> float:
	var e := PH if PH >= 0.5 else PH + 1.0
	return float(trk([[0.75, 0.0], [0.8, 1.0], [1.08, 1.0], [1.14, 0.0]], false, e))


# ================================================================== carousel stations, store, drive cabinets, rack cart
const RHOME := Vector2(13.55, 2.55)   # rearm robot home at the ready store
const RWORK := Vector2(14.93, 4.26)   # beside the rearm berth (300 deg), its left side bay
const RYAW := -PI / 3.0
const CART_PTS := [Vector2(6.85, 2.95), Vector2(7.6, 3.2), Vector2(11.6, 3.2), Vector2(12.35, 2.55)]


static func _e() -> float:
	return PH if PH >= 0.5 else PH + 1.0


static func _berth_pose(deg: float) -> Dictionary:
	var a := deg_to_rad(deg)
	return M.sub(_T, w(Vector3(CC.x + cos(a) * BR, CC.y + sin(a) * BR, 0.0)), a)


static func _stations(S: Array) -> void:
	var pt := M.part(S, 1)
	var v := _dwell()
	var e := _e()
	# --- rearm (300 deg): a mobile robot (omni-wheel base, orange arm) swaps the side-bay rack (answer 10)
	var tp := float(trk([[0.67, 0.0], [0.75, 1.0], [1.2, 1.0], [1.32, 0.0]], false, e))
	var q := along([RHOME, Vector2(14.1, 3.15), RWORK], tp)
	var rp: Vector2 = q.p
	var TR := M.sub(_T, w(Vector3(rp.x, rp.y, 0.0)), RYAW)
	L.bx(pt, TR, -1.7, 1.7, -1.2, 1.2, 0.15, 0.75, L.rp(ORANGE), Vector3(0.1, 0.1, 0.0))
	for f in [-1.3, 1.3]:
		for r in [-0.95, 0.95]:
			L.cylz(pt, TR, f, r, 0.0, 0.3, 0.25, L.rp(HAZ_K), 6)
	M.dline(pt, TR, Vector3(1.71, -0.5, 0.5), Vector3(1.71, 0.5, 0.5), SCREEN, Vector3(1, 0, 0))
	var sa := _wt(TR, Vector3(-0.6, -0.55, 0.75))
	var sb := _wt(TR, Vector3(-0.6, 0.55, 0.75))
	var base := _wt(TR, Vector3(1.1, 0.0, 0.75))
	var rest := _wt(TR, Vector3(0.4, 0.0, 2.4))
	var TB := _berth_pose(300.0)
	var bay := _wt(TB, Vector3(0.0, -1.0, ALT_BERTH + 0.35))
	var cart := _cart_pose()
	var cl: Vector3 = _wt(cart, Vector3(0, 0, 0.5))
	var h := Vector3(0, 0, 0.62)
	var tip: Vector3 = trk([[0.57, rest], [0.59, cl + h], [0.61, sb + h], [0.63, sa + h], [0.65, cl + h], [0.66, rest],
		[0.8, rest], [0.84, bay + h], [0.88, sa + h], [0.92, sb + h], [1.0, bay + h], [1.06, rest]], false, e)
	_arm(pt, base, tip)
	var carry := ""
	if (e >= 0.59 and e < 0.61) or (e >= 0.92 and e < 1.0):
		carry = "new"
	elif (e >= 0.63 and e < 0.65) or (e >= 0.84 and e < 0.88):
		carry = "spent"
	if carry != "":
		_srack(S, tip - h, RYAW, carry == "new")
	if e >= 0.88 or e < 0.63:
		_srack(S, sa, RYAW, false)
	if e >= 0.61 and e < 0.92:
		_srack(S, sb, RYAW, true)
	if _bay_open() > 0.3:
		if e < 0.84:
			_srack(S, bay, RYAW, false)
		elif e >= 1.0:
			_srack(S, bay, RYAW, true)
	# --- rack cart (AMR) between weapons prep and the ready store
	if (PH >= 0.34 and PH < 0.59):
		_srack(S, cl, float(cart.yaw), true)
	elif PH >= 0.65 and PH < 0.84:
		_srack(S, cl, float(cart.yaw), false)
	# --- refuel (0 deg): hydrant point and robot fuel arm, coupled while the berth dwells
	fuel_arm(S, 18.35, 7.15, -2.81, ss(0.08, 0.16, v) * (1.0 - ss(0.66, 0.74, v)), 1.25, 1.5)
	# --- ready berths (60, 120 deg): ground power pedestals, cables reel out to the nose and back before each turn
	var plug := ss(0.05, 0.12, v) * (1.0 - ss(0.72, 0.8, v))
	for deg in [60.0, 120.0]:
		var a := deg_to_rad(deg)
		var p0 := Vector3(CC.x + cos(a) * 3.78, CC.y + sin(a) * 3.78, 0.0)
		bx(pt, p0.x - 0.13, p0.x + 0.13, p0.y - 0.13, p0.y + 0.13, 0.0, 1.1, Color8(80, 88, 96))
		bx(pt, p0.x - 0.06, p0.x + 0.06, p0.y + 0.13, p0.y + 0.14, 0.75, 0.95, Color8(110, 220, 120) if plug > 0.5 else Color8(40, 70, 44))
		var nose := Vector3(CC.x + cos(a) * 3.2, CC.y + sin(a) * 3.2, ALT_BERTH + 0.9)
		var top := p0 + Vector3(0, 0, 1.0)
		var end := top.lerp(nose, plug)
		var mid := (top + end) * 0.5 - Vector3(0, 0, 0.35 * plug)
		rod(pt, top, mid, 0.05, HAZ_K)
		rod(pt, mid, end, 0.05, HAZ_K)
	# --- inspection (240 deg): an inspector walks round each returner, a second checks the tablet log
	var walkp := [Vector2(11.95, 3.6), Vector2(12.6, 5.0), Vector2(13.9, 5.6), Vector2(14.25, 4.3), Vector2(13.2, 3.25), Vector2(11.95, 3.6)]
	walk(S, WORKER, walkp, float(trk([[0.6, 0.0], [0.83, 1.0]], true, v)))   # walk round the warm one before the turn
	fig(S, WORKER, 11.72, 4.35, face_k(-0.4), "act_0")
	mark(9, 13.4, 4.6, 2.6, "TRANSFER BERTH - RETURNER OUT TO THE HANGAR - WARM ONE IN - CREW WALK ROUND IT")
	mark(10, 15.3, 4.3, 3.0, "REARM BERTH - MOBILE ROBOT SWAPS THE PRE-PACKED SIDE-BAY RACK IN ONE MOVE")
	mark(11, 18.35, 7.15, 1.8, "REFUEL BERTH - HYDRANT POINT AND ROBOT FUEL ARM")
	mark(12, 14.5, 9.2, 2.4, "READY BERTHS - GROUND POWER ON - SYSTEMS WARM - THE NEXT ONE TURNS TO THE LOADER")


static func _cart_pose() -> Dictionary:
	var t := float(trk([[0.45, 0.0], [0.57, 1.0], [0.66, 1.0], [0.78, 0.0]]))
	var q := along(CART_PTS, t)
	var yaw := float(q.yaw) if t > 0.01 and t < 0.99 else (0.32 if t <= 0.01 else -0.7)
	return M.sub(_T, w(Vector3((q.p as Vector2).x, (q.p as Vector2).y, 0.0)), yaw)


## Ready store, linear-motor drive cabinets with the bus duct, the rack cart itself.
static func _store(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in 4:
		cabinet(pt, 11.25 + i * 0.68, 11.88 + i * 0.68, 0.2, 0.62, 2.4, Color8(80, 88, 96), Color8(90, 150, 220))
	bx(pt, 11.2, 11.4, 0.36, 0.56, 2.4, 5.3, Color8(150, 120, 70))
	if FOCUS == "lift":   # cutaway view: the duct enters the wall straight above the cabinets
		bx(pt, 11.2, 11.4, 0.0, 0.56, 5.3, 5.7, Color8(150, 120, 70))
	else:
		bx(pt, 7.3, 11.4, 0.36, 0.56, 5.3, 5.7, Color8(150, 120, 70))   # bus duct from the services shaft
		bx(pt, 7.1, 7.3, 0.1, 0.56, 4.6, 5.7, Color8(150, 120, 70))
		for k in 4:
			ln(pt, Vector3(7.6 + k * 1.0, 0.57, 5.5), Vector3(7.6 + k * 1.0, 0.57, 5.65), YEL, Vector3(0, 1, 0))
	# store shelving: two levels of packed racks
	for x in [11.4, 12.65, 13.9]:
		for y in [0.85, 1.85]:
			bx(pt, x - 0.04, x, y - 0.04, y, 0.0, 2.2, BLUE)
	for z in [0.15, 1.3]:
		bx(pt, 11.36, 13.9, 0.85, 1.85, z, z + 0.08, STEEL)
		for x in [11.95, 13.2]:
			_srack(S, Vector3(x, 1.35, z + 0.08), 0.0, true)
	var T2 := _cart_pose()
	var c := _wt(T2, Vector3.ZERO)
	amr(S, c.x, c.y, float(T2.yaw))
	mark(13, 12.6, 0.4, 2.8, "DRIVE CABINETS FOR BOTH LINEAR MOTORS - BUS DUCT FROM THE AIR WING ENERGY BANK ON THE STORES FLOOR")
	mark(14, 12.6, 1.35, 1.6, "READY STORE - ABOUT TWO LOADS PER INTERCEPTOR - TOPS UP FROM THE WEAPONS LIFT")
	mark(16, 9.6, 3.2, 0.8, "RACK CART - FULL RACK OUT TO THE STORE - SPENT RACK BACK - CROSSES WHEN THE TRACKS ARE CLEAR")


# ================================================================== pulse line (answer 3)
## Five stations; the line pulses one station at PH .02-.14. Cart k (1..4) starts the loop at station k and ends at
## station k + 1; cart 0 comes up the return lane empty and gets a new keel at station 1; cart 5 carries the finished,
## folded interceptor to the hangar, sets it down and comes back empty along the return lane (it is cart 0 next loop).
## Work at each station runs PH .16-.95 (p 0..1); every station hands on the airframe in the state it got it.
const SX := [7.7, 10.3, 12.9, 15.5, 18.0]
const LYC := 11.75
const OUT_PTS := [Vector2(18.0, 11.75), Vector2(19.5, 10.6), Vector2(19.5, 3.4), Vector2(17.6, 1.6), Vector2(16.25, 0.8), Vector2(16.25, -6.75)]
const OUT_SPIN := 0.5622   # fraction of OUT_PTS at (17.6, 1.6), where the cart turns the airframe nose-south
const RET_PTS := [Vector2(16.25, -6.75), Vector2(16.25, 0.8), Vector2(17.6, 1.6), Vector2(19.5, 3.4), Vector2(19.5, 12.6),
	Vector2(18.8, 13.3), Vector2(7.7, 13.3), Vector2(7.7, 11.75)]


static func _lp() -> float:
	return clampf((PH - 0.16) / 0.79, 0.0, 1.0)


static func _line(S: Array) -> void:
	var mv := ss(0.02, 0.14, PH)
	var p := _lp()
	for k in range(1, 5):
		var x := lerpf(float(SX[k - 1]), float(SX[k]), mv)
		agv(S, x, LYC, 0.0)
		_airframe(S, float(k) + (p if PH >= 0.14 else 0.0), x, LYC)
	if PH < 0.14:
		_ret_cart(S, (PH + 0.42) / 0.56)
	else:
		agv(S, float(SX[0]), LYC, 0.0)
		_airframe(S, p, float(SX[0]), LYC)
	_line_kit(S, p)


static func _ret_cart(S: Array, r: float) -> void:
	var q := along(RET_PTS, clampf(r, 0.0, 1.0))
	var pp: Vector2 = q.p
	var yaw := float(q.yaw)
	if pp.y < 13.25 and pp.x < 7.75:
		yaw = PI   # last leg: the omni-wheel cart slides sideways into station 1
	agv(S, pp.x, pp.y, yaw)


## Cart 5 (drawn from the hangar's cross so it can pass the door).
static func _line_cart_out(S: Array) -> void:
	if PH < 0.02:
		agv(S, float(SX[4]), LYC, 0.0)
		_airframe(S, 5.0, float(SX[4]), LYC)
		return
	if PH >= 0.58:
		_ret_cart(S, (PH - 0.58) / 0.56)
		return
	# out to the hangar arrival station: turns the airframe nose-south at (17.6, 1.6) .27-.31 and raises its lift pads,
	# backs in through the door, at the arrival station by .47; the stacker crane lifts it off .53
	var q := along(OUT_PTS, float(trk([[0.02, 0.0], [0.27, OUT_SPIN], [0.31, OUT_SPIN], [0.47, 1.0]], false)))
	var pp: Vector2 = q.p
	var yaw := float(q.yaw)
	if PH < 0.27:
		yaw = lerp_angle(0.0, yaw, ss(0.02, 0.07, PH))
	else:
		yaw = lerpf(-2.384, -PI * 1.5, ss(0.27, 0.31, PH))
	agv(S, pp.x, pp.y, yaw)
	if PH < 0.53:
		_plane(S, _ba({"alt": 0.6 * ss(0.27, 0.31, PH)}), pp.x, pp.y, 0.55, yaw)


## The airframe at build level lv (0..5 stations done) on a cart at (x, y) facing +x.
static func _airframe(S: Array, lv: float, x: float, y: float) -> void:
	var s := int(floor(lv))
	var p := lv - float(s)
	if s == 0 and p < 0.78:
		_skeleton(S, x, y, p)
		return
	var o := {"alt": 0.0}
	if s == 2:
		o["lift"] = float(trk([[0.1, 0.0], [0.3, 1.0], [0.7, 1.0], [0.9, 0.0]], false, p))
		o["lt"] = 0.25 * ss(0.42, 0.5, p) * (1.0 - ss(0.58, 0.66, p))
	elif s == 3:
		var b := float(trk([[0.1, 0.0], [0.25, 1.0], [0.75, 1.0], [0.9, 0.0]], false, p))
		var tr := float(trk([[0.3, 0.0], [0.42, 1.0], [0.55, 1.0], [0.68, 0.0]], false, p))
		o["bay"] = [b, b]
		o["trap"] = [tr, tr]
	elif s == 4:
		o["tele"] = float(trk([[0.1, 0.0], [0.35, 1.0], [0.6, 1.0], [0.85, 0.0]], false, p))
	_plane(S, _ba(o), x, y, 0.55, 0.0)


## Station 1: keel, frames and spars go on one by one; a skin-panel jig drops over it at p .62-.72 and lifts at .86-.96
## (the bare frame becomes the skinned airframe under the jig).
static func _skeleton(S: Array, x: float, y: float, p: float) -> void:
	if p < 0.02:
		return
	var pt := M.part(S, 1)
	var T := M.sub(_T, w(Vector3(x, y, 0.55)), 0.0)
	L.bx(pt, T, -4.3, 4.0, -0.12, 0.12, 0.45, 0.75, L.rp(STEEL_L))
	var n := int(clampf(p / 0.5 * 9.0, 0.0, 9.0))
	for i in n:
		var f := -3.8 + i * 0.9
		var hw := 0.75 - absf(f + 0.3) * 0.08
		var pts := [Vector3(f, -hw, 0.6), Vector3(f, -hw, 1.3), Vector3(f, 0.0, 1.75), Vector3(f, hw, 1.3), Vector3(f, hw, 0.6)]
		for j in 4:
			M.dline(pt, T, pts[j], pts[j + 1], STEEL_L, Vector3(1, 0, 0))
	if p > 0.5:
		for s in [-1.0, 1.0]:
			L.bx(pt, T, -0.6, 0.2, s * 0.7, s * 2.2, 0.95, 1.05, L.rp(STEEL_L))
	for s in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(-3.8, s * 0.72, 1.3), Vector3(-3.8 + 0.9 * maxf(0.0, n - 1), s * 0.72, 1.3), STEEL_L, Vector3(0, 1, 0))


## Fixed line kit: the station 1 jig portal with its skin-panel hood, robots, crews, the end-of-line test lamp.
static func _line_kit(S: Array, p: float) -> void:
	var pt := M.part(S, 1)
	var x1: float = SX[0]
	var jp := p if PH >= 0.14 else 0.0
	for xx in [x1 - 1.25, x1 + 1.25]:   # jig portal over station 1, hood on four hoist cables
		for yy in [LYC - 0.75, LYC + 0.75]:
			rod(pt, Vector3(xx, yy, 0.0), Vector3(xx, yy, 5.6), 0.12, YEL)
		bx(pt, xx - 0.1, xx + 0.1, LYC - 0.85, LYC + 0.85, 5.6, 6.0, YEL)
	for yy in [LYC - 0.75, LYC + 0.75]:
		bx(pt, x1 - 1.35, x1 + 1.35, yy - 0.08, yy + 0.08, 5.6, 6.0, YEL)
	var hz := float(trk([[0.62, 4.2], [0.72, 0.95], [0.86, 0.95], [0.96, 4.2]], false, jp))
	for xx in [x1 - 1.0, x1 + 1.0]:
		ln(pt, Vector3(xx, LYC, 5.6), Vector3(xx, LYC, hz + 1.3), HAZ_K)
	bx(pt, x1 - 1.15, x1 + 1.15, LYC - 0.3, LYC + 0.3, hz + 0.95, hz + 1.3, STEEL)
	bx(pt, x1 - 1.15, x1 + 1.15, LYC - 0.3, LYC - 0.25, hz, hz + 0.95, Color8(120, 128, 120))
	bx(pt, x1 - 1.15, x1 + 1.15, LYC + 0.25, LYC + 0.3, hz, hz + 0.95, Color8(120, 128, 120))
	bx(pt, x1 + 1.1, x1 + 1.15, LYC - 0.3, LYC + 0.3, hz, hz + 0.95, Color8(120, 128, 120))
	# station 1: frame robot placing frames; station 2: drilling and riveting robots both sides, sparks at the tool
	robot2(pt, x1 - 0.2, LYC - 0.95, PI * 0.5, 1.0, osc(6.0))
	for i in 2:
		var xs: float = float(SX[1]) - 0.5 + i * 1.0
		var tip := robot2(pt, xs, LYC - 0.95, PI * 0.5, 1.0, osc(8.0, i * 0.3), Color8(200, 200, 210))
		var tip2 := robot2(pt, xs + 0.3, LYC + 0.95, -PI * 0.5, 1.0, osc(8.0, 0.5 + i * 0.3), Color8(200, 200, 210))
		if osc(16.0, i * 0.25) > 0.3:
			glow(pt, tip, 0.5, Color(1.0, 0.8, 0.4, 0.5))
			glow(pt, tip2, 0.5, Color(1.0, 0.8, 0.4, 0.5))
	# station 3: turbine fitter robot and a fitter; station 4: systems robot and a weapons tech; station 5: test crew
	robot2(pt, float(SX[2]) - 0.2, LYC - 0.95, PI * 0.5, 1.1, osc(4.0), ORANGE)
	fig(S, WORKER, float(SX[2]) + 0.6, LYC - 0.9, 2, "act_0")
	robot2(pt, float(SX[3]) - 0.3, LYC - 0.95, PI * 0.5, 1.1, osc(4.0, 0.25))
	walk(S, WORKER, [Vector2(SX[3] + 0.9, LYC - 0.9), Vector2(SX[3] + 0.9, LYC + 0.85)], 0.5 + 0.5 * osc(1.0))
	fig(S, WORKER, float(SX[4]) - 0.9, LYC - 0.9, 2, "act_0")
	walk(S, WORKER, [Vector2(SX[4] + 0.2, LYC - 1.0), Vector2(SX[4] + 1.3, LYC - 1.0), Vector2(SX[4] + 1.3, LYC + 0.9)],
		float(trk([[0.18, 0.0], [0.5, 1.0], [0.62, 1.0], [0.92, 0.0]], true)))
	fig(S, WORKER, x1 + 1.5, LYC + 0.95, 6, "act_0")
	cabinet(pt, float(SX[4]) - 0.4, float(SX[4]) + 0.4, 10.62, 10.82, 1.6, Color8(80, 88, 96))
	mark(18, 9.0, LYC, 3.5, "PULSE LINE 1-2 - FRAME JIG - KEEL AND FRAMES BY ROBOT - SKIN JIG DROPS ON - ROBOTS DRILL AND RIVET")
	mark(19, 15.5, LYC, 3.0, "PULSE LINE 3-5 - LIFT TURBINES FITTED - SIDE BAYS AND SYSTEMS - TEST AND FOLD - OFF TO THE HANGAR")


# ================================================================== weapons prep, repair bay, booth, alert beacon
const PREP_BASE := Vector3(5.85, 2.75, 0.0)


## Prep robot: takes each new rack off lane A onto the rack cart (.17-.36), the spent one off the cart onto lane B
## (.80-.97); a second robot fuses and checks the next pack on the bench.
static func _prep(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, PREP_BASE.x - 0.25, PREP_BASE.x + 0.25, PREP_BASE.y - 0.25, PREP_BASE.y + 0.25, 0.0, 0.3, STEEL_D)
	var h := Vector3(0, 0, 0.62)
	var R := Vector3(6.1, 2.2, 2.0)
	var A := Vector3(LANE_A, LANE_Y, 0.0) + h
	var B := Vector3(LANE_B, LANE_Y, 0.0) + h
	var C: Vector3 = _wt(_cart_pose(), Vector3(0, 0, 0.5)) + h
	var tip: Vector3 = trk([[0.17, R], [0.19, A], [0.21, A], [0.3, C], [0.34, C], [0.36, R], [0.8, R], [0.82, C], [0.84, C],
		[0.93, B], [0.95, B], [0.97, R]], false)
	_arm(pt, PREP_BASE + Vector3(0, 0, 0.3), tip)
	if PH >= 0.21 and PH < 0.34:
		_srack(S, tip - h, PI * 0.5, true)
	elif PH >= 0.84 and PH < 0.95:
		_srack(S, tip - h, PI * 0.5, false)
	# fuse and check bench
	bx(pt, 6.75, 7.5, 1.25, 1.75, 0.0, 0.8, STEEL)
	_srack(S, Vector3(7.12, 1.5, 0.8), 0.0, true)
	robot2(pt, 7.2, 2.35, -PI * 0.5, 1.0, osc(4.0), Color8(120, 214, 176))
	fig(S, WORKER, 7.35, 0.75, 2, "act_0")
	mark(15, 6.3, 2.2, 1.6, "WEAPONS PREP - ROBOTS FUSE AND CHECK PRE-PACKED SIDE-BAY RACKS - ONTO THE RACK CART")


## Repair and refit bay: a damaged returner on four jack stands, a gantry crane swapping a lift turbine, a robot
## patching the skin, a hydrant fuel arm, two fitters (answer 3 side bay, answer 6 damaged returners).
static func _repair(S: Array) -> void:
	var pt := M.part(S, 1)
	var xc := 4.75
	var yc := 7.2
	for p in [Vector2(xc - 0.4, yc - 0.7), Vector2(xc + 0.4, yc - 0.7), Vector2(xc - 0.4, yc + 0.6), Vector2(xc + 0.4, yc + 0.6)]:
		cz(pt, p.x, p.y, 0.0, 0.15, 0.3, YEL, 6)
		cz(pt, p.x, p.y, 0.15, 1.15, 0.08, STEEL_L, 6)
	_plane(S, _ba({"alt": 0.0, "dmg": 1, "lift": 1.0, "bay": [1.0, 0.0]}), xc, yc, 0.7, PI * 0.5)
	var yt := float(trk([[0.1, 5.7], [0.35, 6.75], [0.6, 6.75], [0.85, 5.7]]))
	var zh := float(trk([[0.0, 0.9], [0.1, 3.4], [0.35, 3.4], [0.42, 1.7], [0.52, 1.7], [0.6, 3.4], [0.85, 3.4], [0.95, 0.9]]))
	gantry(pt, xc, 5.45, 8.95, 5.2, yt, zh)
	var carry := PH > 0.06 and PH < 0.47
	cz(pt, xc + 0.62, 5.7, 0.0, 0.7, 0.2, STEEL_D, 8)   # turbine stand
	if carry:
		cz(pt, xc, yt, zh - 0.7, zh, 0.22, GUN, 8)
	else:
		cz(pt, xc + 0.62, 5.7, 0.7, 1.4, 0.22, GUN, 8)
	robot2(pt, 3.65, 7.6, 0.0, 1.1, osc(5.0), Color8(200, 200, 210))
	fuel_arm(S, 5.9, 8.6, PI * 0.85, ss(0.1, 0.2, PH) * (1.0 - ss(0.8, 0.9, PH)), 1.0, 1.5)
	fig(S, WORKER, 5.7, 6.3, 3, "act_0")
	walk(S, WORKER, [Vector2(3.5, 6.0), Vector2(3.5, 8.9), Vector2(5.9, 9.05)], 0.5 + 0.5 * osc(1.0, 0.1))
	mark(20, 4.2, 7.2, 3.2, "REPAIR AND REFIT BAY - DAMAGED RETURNER ON JACKS - CRANE SWAPS A LIFT TURBINE - OFF THE LINE")


static func _booth_alert(S: Array) -> void:
	var pt := M.part(S, 1)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 1, "act_0", 1.1)
	fig(S, WORKER, 2.1, 13.0, 1, "idle", 1.1)
	mark(21, 1.6, 13.1, 3.2, "SCRAMBLE CONTROL BOOTH - AUTO READINESS - STOWED READY ALERT - FIRES THE SALVO")
	# alert: beacon on the post at the ramp foot while the next interceptor waits there with its turbines spun up
	var on := PH < 0.31 or PH > 0.95
	for by in [0.9, 2.9]:   # two alert beacons on posts either side of the ramp foot
		rod(pt, Vector3(8.0, by, 0.0), Vector3(8.0, by, 3.4), 0.1, YEL)
		beacon(pt, 8.0, by, 3.4, on)
		if on:
			glow(pt, Vector3(8.0, by, 3.55), 2.2, Color(1.0, 0.55, 0.1, 0.3))
	fig(S, WORKER, 7.75, 4.6, 7, "idle")
	mark(2, 8.8, 4.8, 0.4, "LAUNCH TRACK - LINEAR-MOTOR STATOR FINS - FIRES THE SLED UP THE RAMP")
	mark(3, 10.2, 5.4, 0.4, "RETURN TRACK - EMPTY SLEDS SWITCH OVER AT THE TOP - RETURNERS RIDE DOWN ON THEM")
	mark(4, 8.8, 1.8, 3.8, "ALERT - NEXT INTERCEPTOR ON THE SLED - LIFT TURBINES SPUN UP - BEACON - WATER-COOLED DEFLECTORS")
	mark(5, 9.5, 9.4, 0.6, "TRANSFER TABLE - SLIDES ON CROSS RAILS - CARRIES EACH SLED FROM THE RETURN TRACK TO THE LAUNCH TRACK")
	mark(22, 3.0, 0.0, 6.6, "FUEL MAIN AND FOAM MAIN - HIGH-EXPANSION FOAM GENERATORS - EVERY DOOR AND GATE SHUTS ON ALARM")


# ================================================================== damaged-returner pit stop (on the sled, return track)
## The returner's sled waits at y 4.0 on the return track from seg 1 u .90 to seg 2 u .26. While it waits a pit crew
## of robots works on it: scan arch (passing under it .80-.90), fuel arm on .92-.95 off 1.18-1.22, right side bay open
## .92-.95 shut 1.12-1.15, rack-swap arm (spent rack out .98-1.01 onto the rack lift's top shelf, new rack from the
## lower shelf in 1.01-1.08), panel and lift-turbine cartridge arm (damaged cartridge off .93-.99, new one on
## 1.00-1.06: the damage is gone from 1.06), the rack lift takes the spent rack down .20-.26 and brings a new one up
## .36-.42, a foam monitor stands by. A returner the scan fails is lifted off at the loader to the repair bay instead.
## (e = PH, or PH + 1 before .5.)
const PIT_C := Vector3(10.2, 4.0, 0.0)
const PIT_BAY := Vector3(10.47, 4.0, ALT_SLED + 0.35)
const PIT_LIFT := Vector3(11.78, 3.75, 0.0)
const PIT_CART := Vector3(10.45, 4.55, 2.0)


static func _pit_bay() -> float:
	return float(trk([[0.92, 0.0], [0.95, 1.0], [1.12, 1.0], [1.15, 0.0]], false, _e()))


static func _pitstop(S: Array) -> void:
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	var e := _e()
	# scan arch over the return track
	var scan := ss(0.78, 0.82, PH) * (1.0 - ss(0.9, 0.93, PH))
	for x in [9.62, 10.82]:
		bx(pt, x - 0.06, x + 0.06, 2.94, 3.06, 0.0, 4.6, Color8(80, 88, 96))
	bx(pt, 9.56, 10.88, 2.92, 3.08, 4.4, 4.75, Color8(80, 88, 96))
	for k in 5:
		var c := Color8(120, 200, 255) if scan > 0.5 and (k + int(PH * 64.0)) % 2 == 0 else Color8(50, 70, 90)
		bx(pt, 9.75 + k * 0.24, 9.85 + k * 0.24, 3.0, 3.09, 4.25, 4.4, c)
	if scan > 0.5:
		pg(pt, [Vector3(9.7, 3.0, 4.2), Vector3(10.75, 3.0, 4.2), Vector3(10.75, 3.0, 0.3), Vector3(9.7, 3.0, 0.3)], Color(0.5, 0.8, 1.0, 0.18), Vector3(0, 1, 0))
	# fuel arm from a hydrant pit east of the track
	fuel_arm(S, 11.2, 3.5, PI, float(trk([[0.92, 0.0], [0.95, 1.0], [1.18, 1.0], [1.22, 0.0]], false, e)), 0.85, 1.4)
	# rack lift: a small two-shelf platform in a floor well, spent rack down, new one up from the magazine
	var lz := float(trk([[0.2, 0.0], [0.26, -1.6], [0.36, -1.6], [0.42, 0.0]]))
	pg(gm, [PIT_LIFT + Vector3(-0.45, -0.18, 0), PIT_LIFT + Vector3(0.45, -0.18, 0), PIT_LIFT + Vector3(0.45, 0.18, 0), PIT_LIFT + Vector3(-0.45, 0.18, 0)], Color8(24, 26, 28))
	haz(pt, PIT_LIFT + Vector3(-0.45, 0.19, 0.01), PIT_LIFT + Vector3(0.45, 0.19, 0.01), 6, Vector3(0, 0, 1))
	if lz > -0.9:
		bx(pt, PIT_LIFT.x - 0.42, PIT_LIFT.x + 0.42, PIT_LIFT.y - 0.15, PIT_LIFT.y + 0.15, lz, lz + 0.08, STEEL_D)
		for s in [-0.4, 0.4]:
			bx(pt, PIT_LIFT.x + s - 0.03, PIT_LIFT.x + s + 0.03, PIT_LIFT.y - 0.14, PIT_LIFT.y + 0.14, lz, lz + 1.35, YEL)
		bx(pt, PIT_LIFT.x - 0.42, PIT_LIFT.x + 0.42, PIT_LIFT.y - 0.14, PIT_LIFT.y + 0.14, lz + 0.75, lz + 0.8, YEL)
	var lo := PIT_LIFT + Vector3(0, 0, lz + 0.08)
	var hi := PIT_LIFT + Vector3(0, 0, lz + 0.8)
	var new_low := e < 1.01 or e >= 1.42
	var spent_hi := e >= 1.01 and e < 1.36
	if lz > -0.3:
		if new_low:
			_srack(S, lo, 0.0, true)
		if spent_hi:
			_srack(S, hi, 0.0, false)
	# rack-swap arm on its pedestal
	var rb := Vector3(11.45, 4.22, 0.4)
	bx(pt, rb.x - 0.15, rb.x + 0.15, rb.y - 0.15, rb.y + 0.15, 0.0, 0.4, STEEL_D)
	var h := Vector3(0, 0, 0.62)
	var rest := Vector3(11.6, 4.3, 2.2)
	var tip: Vector3 = trk([[0.95, rest], [0.98, PIT_BAY + h], [1.01, hi + h], [1.025, lo + h], [1.04, lo + h], [1.07, PIT_BAY + h], [1.08, PIT_BAY + h], [1.11, rest]], false, e)
	_arm(pt, rb, tip)
	if e >= 0.98 and e < 1.01:
		_srack(S, tip - h, PI * 0.5, false)
	elif e >= 1.04 and e < 1.08:
		_srack(S, tip - h, PI * 0.5, true)
	var b := _pit_bay()
	if b > 0.3 and (e < 0.98 or e >= 1.08):
		_srack(S, PIT_BAY, PI * 0.5, e >= 1.08)
	# panel and lift-turbine cartridge arm, cartridge stand
	var cb := Vector3(11.3, 4.72, 0.4)
	bx(pt, cb.x - 0.15, cb.x + 0.15, cb.y - 0.15, cb.y + 0.15, 0.0, 0.4, STEEL_D)
	var st := Vector3(11.08, 5.12, 0.0)
	bx(pt, st.x - 0.12, st.x + 0.12, st.y - 0.1, st.y + 0.1, 0.0, 0.9, STEEL)
	var crest := Vector3(11.4, 4.9, 2.4)
	var ctip: Vector3 = trk([[0.93, crest], [0.96, PIT_CART], [0.99, st + Vector3(0, 0, 1.25)], [1.0, st + Vector3(0, 0, 1.25)], [1.03, PIT_CART], [1.06, PIT_CART], [1.09, crest]], false, e)
	_arm(pt, cb, ctip)
	if e >= 0.96 and e < 0.99:
		bx(pt, ctip.x - 0.1, ctip.x + 0.1, ctip.y - 0.08, ctip.y + 0.08, ctip.z - 0.35, ctip.z, Color8(40, 36, 32))
	elif e >= 1.0 and e < 1.03:
		bx(pt, ctip.x - 0.1, ctip.x + 0.1, ctip.y - 0.08, ctip.y + 0.08, ctip.z - 0.35, ctip.z, STEEL_L)
	if e >= 0.99 or e < 0.9:   # the stand: the damaged cartridge once it is off, a new one before
		bx(pt, st.x - 0.1, st.x + 0.1, st.y - 0.08, st.y + 0.08, 0.9, 1.25, Color8(40, 36, 32) if e >= 0.99 and e < 1.5 else STEEL_L)
	# foam monitor standing by between the tracks, nozzle on the returner
	cz(pt, 9.5, 5.6, 0.0, 1.4, 0.08, FOAMC, 6)
	rod(pt, Vector3(9.5, 5.6, 1.4), Vector3(9.75, 5.2, 1.75), 0.05, FOAMC)
	var busy := e >= 0.9 and e < 1.26
	cz(pt, 11.5, 3.95, 1.8, 2.0, 0.07, Color8(240, 150, 40) if busy else Color8(110, 220, 120), 6)
	mark(23, 10.6, 3.0, 4.8, "PIT STOP ON THE SLED - SCAN ARCH - DAMAGED RETURNER WAITS HERE ON THE RETURN TRACK")
	mark(24, 11.4, 4.6, 2.6, "PIT ROBOTS - TURBINE CARTRIDGE AND PANEL SWAP ARM - RACK SWAP ARM - FUEL ARM - FOAM MONITOR ON CALL")
	mark(25, PIT_LIFT.x, PIT_LIFT.y, 1.4, "PIT RACK LIFT - SPENT RACK DOWN TO THE MAGAZINE - NEW RACK UP - SCAN FAIL GOES TO THE REPAIR BAY")
