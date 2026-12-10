extends "res://tools/art/g13_floor_kit.gd"
## G13 air wing, round 2: UA-02 GRYPHON TRANSPORT FLOOR (brief .plan/g13/vtol/floors/briefs/gryphon.md).
## Owner answers shown: 1 (robots heavy / crews fit, fly, fight), 3 (3-station pulse line + repair bay), 4 (weapons
## lift from the deep magazine, ready store), 5 (stowed / ready / alert), 6 (pit stop on the deck, maglev power top-up),
## 7 (energy store feed, wall mains), 8 (blast doors, foam), 10 (sealed 4-tube pods swapped whole), 11 (ready room,
## armoury, vehicle lift, casualty lift).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=gryphon --frames=0-31 --out=<abs dir>
##
## DECK: written here, not the kit's 2 m deck (kit gap): a LOW heavy deck, plate top 0.3 m, riding floor rails, so the
## Gryphon, the light vehicle and the troops roll and walk straight on (a 2 m deck would need a dock and a winch).
##
## ---- LOOP TIMING (PH 0..1, 32 frames) -------------------------------------------------------------------
##  .03-.10  vehicle lift rises with the light 4x4 | .09-.15 vehicle fuel arm | .14-.215 4x4 drives to the vehicle
##           marshalling spot (stops .16-.18 for the load-master) and up the ramp
##  .17-.34  the stick on the marshalling line files out of the ready room up the ramp (staggered .013), gone inside
##  .00-.28  pod-swap robot: spent pod out .02-.09, fresh pod in .14-.25 | launcher slides in .26-.30
##  .28-.40  pod cart back to the prep bench | .28-.34 power arm uncouples
##  .30-.66  ALERT: beacon, pods idling .30-.58 | ramp up .34-.40 | gate opens .32-.40, shuts .88-.96
##  .40-.58  deck runs out | .58-.63 wings swing out | .63-.76 lift-off and climb out (gone after .76)
##  .72-.86  deck comes home empty
##  .50-.56  hangar door opens | .00-.06 hangar door shuts (wraps 1.00-1.06)
##  tug: parked .18-.50, into the hangar .50-.57, tows .57-.975, drives back to its park .975-1.18
##  next Gryphon: tow south .57-.76, pivot on its main gear .76-.84, west onto the deck .86-.97, ramp down .97-1.00
##  .40-.93  next stick in from the main lift (staggered .02): locker, armoury counter, loading bench, map table,
##           then forms up on the marshalling line .86-.95 (ready room detail at _squads)
##  vehicle lift flush .10-.94 (the next Gryphon rolls over it), down empty .94-.99 once its tail is clear of the pit
##  .68-.85  medic wheels an extraction casualty to the casualty lift | .87-.95 lift down | .97-1.05 up empty
##  weapons lift: up .04-.14, door open .14-.20 / shut .86-.92, down .93-1.00 | AMR in .20-.27 out .30-.38,
##            in .72-.79 out .81-.88 | bench arm .44-.73 | check robot .38-.46 | pod cart to deck .88-.97
## ------------------------------------------------------------------------------------------------------

const YC := 7.0          # deck lane centre (tiles)
const HW := 1.6          # deck half-width (tiles)
const DXO := -12.0       # deck run-out (tiles): centre 4.75 -> -7.25
const PC := 5.3          # Gryphon body centre on the deck at home (ramp end at x 7.2)
const DTOP := 0.3        # deck plate top (m)
const ARMOUR := Color8(92, 98, 92)
const SPENT := Color8(58, 60, 54)

## Production-line view (g13_floor_gryphon_build.gd sets these): the deck, hangar, prep and ready-room story is held
## at FRZ (Ready: ramp down, power on, stick on the line) and the line runs its own build loop through LINE_FN.
static var BUILD := false
static var LINE_FN := Callable()
static var HDOOR_FN := Callable()
const FRZ := 0.12
## Attached storage-hangar view (g13_floor_gryphon_hangar.gd): the next Gryphon starts in the garage ready bay.
static var ATT := false
static var HP_Y0 := -3.4
static var LOW57 := false   # lift view: door [5, 7] cut low with the wall (fl-gryphon-5)
static var HP_X := 11.3      # x of the garage turntable / tow line (hangar views move it for clearance)


static func spec() -> Dictionary:
	return _main_spec()


static func _main_spec() -> Dictionary:
	var paint: Array = []
	paint += hatch_segs(0.2, 5.0, 1.3, 9.0, PAINT)
	paint += rect_segs(1.4, 5.3, 8.4, 8.7, PAINT_DIM, 0.5)
	paint += rect_segs(9.0, 1.7, 9.6, 2.7, PAINT)
	paint += rect_segs(9.8, 4.6, 14.3, 9.4, PAINT_DIM, 0.4)
	paint += rect_segs(5.2, 0.3, 8.4, 4.4, PAINT_DIM, 0.4)
	paint += rect_segs(8.7, 9.7, 14.3, 13.8, PAINT_DIM, 0.5)
	paint += rect_segs(14.4, 9.7, 19.9, 13.8, PAINT_DIM, 0.5)
	paint += rect_segs(14.4, 4.7, 19.9, 9.3, PAINT_DIM, 0.5)
	paint += rect_segs(14.4, 0.3, 19.9, 4.4, PAINT_DIM, 0.5)
	paint += hatch_segs(9.8, 7.7, 10.0, 9.3, PAINT, 0.3)
	for s in [[Vector2(3.0, 5.15), Vector2(4.4, 5.35)], [Vector2(4.4, 5.35), Vector2(6.5, 9.3)]]:
		paint += [[s[0], s[1], GREENP]]
	paint += [[Vector2(0.8, 10.0), Vector2(0.8, 9.2), Color(0.4, 0.6, 0.95, 0.7)], [Vector2(0.8, 9.2), Vector2(4.6, 9.2), Color(0.4, 0.6, 0.95, 0.7)]]
	paint += [[Vector2(LINE_X, LINE_Y0 - 0.1), Vector2(LINE_X, LINE_Y0 + LINE_DY * 7.0 + 0.1), GREENP]]   # stick marshalling line
	for i in 8:
		var ly := LINE_Y0 + LINE_DY * i
		paint += [[Vector2(LINE_X - 0.1, ly), Vector2(LINE_X + 0.1, ly), GREENP]]
	paint += rect_segs(8.85, 8.05, 9.95, 8.95, GREENP)   # vehicle marshalling spot
	return {
		"name": "UA-02 GRYPHON TRANSPORT FLOOR", "file": "floor_gryphon", "frames": 32, "key": 6, "paint": paint,
		"hall": _hall_build,
		"tubes": [
			{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _deck_cross},
			{"kind": "room", "axis": "n", "rect": [10.0, 13.0, -7.0, 0.0], "gate": [10, 13], "hd": 6.5, "cross": _hangar_cross},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "cross": _wlift_cross},
			{"kind": "pit", "rect": [10.0, 12.0, 8.0, 9.0], "depth": 5.0, "build": _pit_guides, "cross": _vlift_cross},
			{"kind": "pit", "rect": [3.0, 5.0, 10.0, 12.0], "depth": 5.0, "build": _pit_guides, "cross": _clift_cross},
		],
		"closeups": [
			{"at": [6.9, 11.5, 1.0], "size": [430, 260], "frame": 22, "title": "READY ROOM - LOCKERS - ARMOURY - LOADING BENCHES - BRIEFING - MARSHALLING LINE"},
			{"at": [7.0, 7.4, 1.5], "size": [430, 260], "frame": 5, "title": "DECK - RAMP DOWN - 4X4 BOARDING - POD SWAP"},
			{"at": [6.8, 1.6, 1.2], "size": [430, 260], "frame": 18, "title": "WEAPONS PREP - LIFT - CHECK ROBOT - POD SWAP BENCH"},
			{"at": [17.0, 9.2, 2.5], "size": [430, 260], "frame": 8, "title": "LINE STATIONS 2 AND 3 - LAUNCHER TEST - WING SWING"},
		],
		"strip_at": [5.0, 7.5, 1.5], "strip_size": [434, 280],
		"strip": [
			{"frame": 5, "text": "BOARDING - THE 4X4 HAS DRIVEN ABOARD - THE SQUAD FILES UP THE RAMP - POD SWAP AT THE DECK SIDE", "at": [7.0, 8.2, 1.0]},
			{"frame": 12, "text": "ALERT - RAMP UP - PODS IDLING - BEACON TURNING - GATE LEAVES OPEN", "at": [3.0, 7.0, 2.0]},
			{"frame": 16, "text": "THE HEAVY DECK RUNS OUT THROUGH THE GATE INTO THE CENTRAL TUBE", "at": [-1.5, 7.0, 2.0]},
			{"frame": 20, "text": "WINGS SWING OUT TO 25.2 M IN THE TUBE", "at": [-6.0, 7.0, 3.0]},
			{"frame": 22, "text": "FOUR MAGLEV PODS AT FULL THRUST - IT LIFTS AND CLIMBS OUT OF THE FLOOR", "at": [-6.5, 7.0, 10.0]},
			{"frame": 26, "text": "THE DECK COMES HOME EMPTY - THE NEXT GRYPHON IS ALREADY ON ITS TUG", "at": [5.0, 6.0, 1.5]},
			{"frame": 29, "text": "THE STOWED GRYPHON ROLLS OUT OF THE HANGAR AND ONTO THE DECK - GATE SHUTS", "at": [9.0, 5.5, 1.5]},
			{"frame": 28, "text": "A WOUNDED SOLDIER GOES DOWN THE CASUALTY LIFT - THE NEXT STICK BRIEFS AND FORMS UP ON THE LINE", "at": [5.2, 10.6, 0.5]},
		],
	}


# ================================================================== small helpers
static func _dx() -> float:
	return float(trk([[0.40, 0.0], [0.43, -0.7], [0.55, DXO + 0.7], [0.58, DXO], [0.72, DXO], [0.75, DXO + 0.7], [0.83, -0.7], [0.86, 0.0]], true))


## Height of the floor or deck at a hall point (deck plate, its east kerb ramp, the Gryphon's ramp while it is down).
static func _zd(p: Vector2, dx: float, ramp_on := false) -> float:
	if absf(p.y - YC) > HW or p.x < 1.5 + dx or p.x > 8.25 + dx:
		return 0.0
	var z := DTOP if p.x <= 8.0 + dx else DTOP * (8.25 + dx - p.x) / 0.25
	if ramp_on and absf(p.y - YC) < 0.34 and p.x < 7.21:
		z = lerpf(DTOP, 1.0, clampf((7.205 - p.x) / 0.78, 0.0, 1.0))
	return z


static func plen(pts: Array, upto := -1) -> float:
	var n := pts.size() - 1 if upto < 0 else upto
	var s := 0.0
	for i in n:
		s += (pts[i] as Vector2).distance_to(pts[i + 1])
	return s


## Two-segment robot arm (IK) on a pedestal at tile (x, y) whose gripper reaches tgt (tiles, tiles, m).
static func arm(pt: Dictionary, x: float, y: float, tgt: Vector3, l1 := 2.4, l2 := 2.2, col := ORANGE, bh := 1.0) -> void:
	cz(pt, x, y, 0.0, 0.4, 0.42, STEEL_D, 10)
	cz(pt, x, y, 0.4, bh, 0.32, col, 10)
	var sh := Vector3(x * 4.0, y * 4.0, bh + 0.1)
	var tp := w(tgt) + Vector3(0, 0, 0.3)
	var d := tp - sh
	var u := d.normalized() if d.length() > 0.01 else Vector3(1, 0, 0)
	var dist := clampf(d.length(), 0.4, l1 + l2 - 0.05)
	var v := Vector3(0, 0, 1) - u * u.z
	v = v.normalized() if v.length() > 0.01 else Vector3(1, 0, 0)
	var ang := acos(clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0))
	var el := sh + (u * cos(ang) + v * sin(ang)) * l1
	var tip := sh + u * dist
	L.beam(pt, _T, sh, el, 0.34, 0.36, L.rp(col))
	L.beam(pt, _T, el, tip, 0.24, 0.26, L.rp(col))
	L.cylz(pt, _T, el.x, el.y, el.z - 0.2, el.z + 0.2, 0.2, L.rp(STEEL_D), 8)
	L.bx(pt, _T, tip.x - 0.16, tip.x + 0.16, tip.y - 0.16, tip.y + 0.16, tip.z - 0.3, tip.z, L.rp(STEEL_L))


## A sealed 4-tube launcher pod (1.85 x 0.7 x 0.7 m) with its bottom at (x, y, z).
static func lpod(pt: Dictionary, p: Vector3, yaw := 0.0, col := OLIVE) -> void:
	pod(pt, M.sub(_T, w(Vector3(p.x, p.y, p.z)), yaw), 1.85, 0.7, 0.7, 4, 0.0, col)


## Robot tow tug (towbarless): low yellow body, nose-wheel cradle at its +x end, lidar posts. z = what it stands on.
static func ttug(S: Array, p: Vector2, yaw: float, z: float, clamp_on: bool) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(p.x, p.y, z)), yaw)
	L.bx(pt, T2, -1.6, 1.0, -1.1, 1.1, 0.12, 0.55, L.rp(YEL), Vector3(0.1, 0.1, 0.0))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T2, 1.0, 1.7, s * 0.55, s * 1.05, 0.08, 0.5, L.rp(YEL))   # cradle arms either side of the wheel
		M.dline(pt, T2, Vector3(-1.6, s * 1.11, 0.35), Vector3(1.7, s * 1.11, 0.35), HAZ_K, Vector3(0, s, 0))
	L.bx(pt, T2, 1.05, 1.65, -0.5, 0.5, 0.08, 0.16 if not clamp_on else 0.3, L.rp(STEEL_D))   # lift paddle
	for q: Vector2 in [Vector2(-1.45, -0.95), Vector2(-1.45, 0.95)]:
		L.cylz(pt, T2, q.x, q.y, 0.55, 0.85, 0.08, L.rp(HAZ_K), 6)
	M.dline(pt, T2, Vector3(-1.61, -0.4, 0.4), Vector3(-1.61, 0.4, 0.4), SCREEN, Vector3(-1, 0, 0))
	for q: Vector2 in [Vector2(-1.0, -1.1), Vector2(0.5, -1.1), Vector2(-1.0, 1.1), Vector2(0.5, 1.1)]:
		L.wheel(S, T2, q.x, q.y, 0.25, 0.2)


# ================================================================== the deck and the Gryphon on it
## Low heavy deck: plate xa..xb (top DTOP) on a base carriage that never leaves the hall; out in the tube two
## telescoping box girders carry it from the carriage.
static func low_deck(S: Array, xa: float, xb: float) -> void:
	var pt := M.part(S, 1)
	var cx1 := maxf(xb, 3.6)
	var cx0 := cx1 - 3.0
	bx(pt, cx0, cx1, YC - HW + 0.15, YC + HW - 0.15, 0.0, 0.12, STEEL_D)
	for p: float in [cx0 + 0.35, cx1 - 0.35]:
		for s: float in [-1.0, 1.0]:
			bx(pt, p - 0.3, p + 0.3, YC + s * HW * 0.62 - 0.13, YC + s * HW * 0.62 + 0.13, 0.0, 0.14, GUN)
	if xb < cx1 - 0.05:
		for s: float in [-1.0, 1.0]:
			var y0 := YC + s * HW * 0.5 - 0.2
			bx(pt, xa + 0.4, minf(0.0, cx0), y0, y0 + 0.4, -1.3, 0.12, YEL)
			if cx0 > 0.0:
				bx(pt, 0.0, cx0, y0, y0 + 0.4, 0.0, 0.11, YEL)
			haz(pt, Vector3(xa + 0.4, y0 + 0.41, -0.6), Vector3(minf(0.0, cx0), y0 + 0.41, -0.6), 14, Vector3(0, 1, 0))
		bx(pt, cx1 - 0.9, cx1 - 0.1, YC - HW + 0.2, YC + HW - 0.2, 0.12, 0.9, GUN)   # counterweight, seen only when out
		haz(pt, Vector3(cx1 - 0.1, YC - HW + 0.2, 0.6), Vector3(cx1 - 0.1, YC + HW - 0.2, 0.6), 10, Vector3(1, 0, 0))
	bx(pt, xa, xb, YC - HW, YC + HW, 0.12, DTOP, DECK)
	pg(pt, [Vector3(xb, YC - HW + 0.2, DTOP), Vector3(xb + 0.25, YC - HW + 0.2, 0.02), Vector3(xb + 0.25, YC + HW - 0.2, 0.02),
		Vector3(xb, YC + HW - 0.2, DTOP)], STEEL, Vector3(0.3, 0, 1))   # kerb ramp
	bx(pt, xa, xa + 0.12, YC - HW, YC + HW, DTOP, DTOP + 0.35, YEL)
	haz(pt, Vector3(xa, YC + HW, 0.22), Vector3(xb, YC + HW, 0.22), maxi(4, int((xb - xa) * 3.0)), Vector3(0, 1, 0))
	var gx := xa + 0.4
	while gx < xb - 0.2:
		var gy := YC - HW + 0.3
		while gy < YC + HW - 0.2:
			pg(pt, [Vector3(gx - 0.04, gy - 0.04, DTOP + 0.01), Vector3(gx + 0.04, gy - 0.04, DTOP + 0.01), Vector3(gx + 0.04, gy + 0.04, DTOP + 0.01),
				Vector3(gx - 0.04, gy + 0.04, DTOP + 0.01)], STEEL_L)
			gy += 0.5
		gx += 0.5
	ln(pt, Vector3(xa + 0.2, YC, DTOP + 0.01), Vector3(xb - 0.1, YC, DTOP + 0.01), YEL, Vector3(0, 0, 1))
	beacon(pt, xb - 0.25, YC - HW + 0.2, DTOP, PH > 0.30 and PH < 0.66)


static func _deck_pose() -> Dictionary:
	var a := GR.hover()
	a.alt = float(trk([[0.63, 0.0], [0.76, 30.0]]))
	a.sweep = float(trk([[0.58, 1.0], [0.63, 0.0]]))
	a.gear = float(trk([[0.67, 1.0], [0.71, 0.0]]))
	a.ramp = float(trk([[0.34, 1.0], [0.40, 0.0]]))
	a.thr = float(trk([[0.28, 0.0], [0.32, 0.25], [0.58, 0.25], [0.62, 1.0]]))
	a.launch = float(trk([[0.26, 0.4], [0.30, 0.0]]))
	a.fan = PH * 32.0
	a.ph = PH * 8.0
	return a


static func _deck_cross(S: Array) -> void:
	var dx := _dx()
	low_deck(S, 1.5 + dx, 8.0 + dx)
	if PH < 0.76:
		var a := _deck_pose()
		plane(S, GR, a, PC + dx, YC, DTOP, PI)
		var k := float(a.thr) * clampf(1.0 - float(a.alt) / 12.0, 0.0, 1.0)
		if k > 0.3:   # cold downwash rippling the deck (maglev: no hot gas)
			for r: float in [1.6, 2.6, 3.6]:
				glow(M.part(S, 1), Vector3(PC + dx, YC, DTOP + 0.05), r + fposmod(PH * 32.0, 1.0) * 0.8, Color(0.75, 0.88, 1.0, 0.12 * k))


static func _tube(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for y: float in [2.0, 12.0]:   # wing clearance marks on the tube ledge and lamps
		bx(pt, -7.6, -6.4, y - 0.15, y + 0.15, -0.3, 0.0, YEL)
	mark(1, -9.0, 3.0, 2.0, "CENTRAL TUBE 50 M - DECK RUNS OUT HERE - WINGS SWING OUT TO 25.2 M - 4 MAGLEV PODS LIFT IT OUT")


# ================================================================== the next Gryphon: hangar -> tug -> deck
## Body centre and yaw of the next Gryphon (stowed in the hangar nose south, towed out, pivoted, onto the deck).
static func _hp() -> Dictionary:
	var p := Vector2(HP_X, HP_Y0)
	var yaw := PI * 0.5
	if PH >= 0.57:
		p.y = lerpf(HP_Y0, YC, float(trk([[0.57, 0.0], [0.60, 0.08], [0.73, 0.92], [0.76, 1.0]], true)))
	if PH >= 0.76:
		yaw = lerpf(PI * 0.5, PI, ss(0.76, 0.84, PH))
	if PH >= 0.86:
		p.x = lerpf(HP_X, PC, float(trk([[0.86, 0.0], [0.88, 0.1], [0.95, 0.9], [0.97, 1.0]], true)))
	var z := 0.0 if p.x > 8.4 else (DTOP if p.x < 8.1 else DTOP * (8.4 - p.x) / 0.3)
	return {"p": p, "yaw": yaw, "z": z}


const TUG_PARK := Vector2(9.3, 2.2)
const TUG_OUT := [Vector2(2.7, 7.0), Vector2(2.3, 7.0), Vector2(2.3, 5.75), Vector2(8.6, 5.75), Vector2(9.3, 4.6), Vector2(9.3, 2.2)]


static func _tug() -> Dictionary:
	if PH >= 0.57 and PH < 0.975:
		var h := _hp()
		var d := Vector2(cos(float(h.yaw)), sin(float(h.yaw)))
		var p: Vector2 = (h.p as Vector2) + d * (2.35 + 0.25)
		return {"p": p, "yaw": float(h.yaw) + PI, "z": _zd(p, 0.0) if PH > 0.85 else 0.0, "on": true}
	if PH >= (0.45 if ATT else 0.50) and PH < 0.57:
		var q := along([TUG_PARK, Vector2(10.2, 1.0), Vector2(HP_X, 0.9), Vector2(HP_X, HP_Y0 + 2.65)], ss(0.45 if ATT else 0.50, 0.57, PH))
		return {"p": q.p, "yaw": float(q.yaw), "z": 0.0, "on": false}
	if PH >= 0.18 and PH < (0.45 if ATT else 0.50):
		return {"p": TUG_PARK, "yaw": -PI * 0.5, "z": 0.0, "on": false}
	var u := (PH - 0.975 if PH >= 0.975 else PH + 0.025) / 0.205
	var tt := clampf(u, 0.0, 1.0)
	var q2 := along(TUG_OUT, tt)
	var yaw := float(q2.yaw)
	if tt * plen(TUG_OUT) < plen(TUG_OUT, 1):
		yaw += PI   # backs away from the nose wheel first
	return {"p": q2.p, "yaw": yaw, "z": _zd(q2.p, 0.0), "on": false}


static func _hangar_cross(S: Array) -> void:
	var tg := _tug()
	ttug(S, tg.p, float(tg.yaw), float(tg.z), bool(tg.on))
	if PH < 0.10 and not ATT:
		return   # the hangar is empty until its door has shut; the next one is brought up behind it
	var h := _hp()
	var a := GR.hover()
	a.alt = 0.0
	a.sweep = 1.0
	a.gear = 1.0
	a.thr = 0.0
	a.ramp = float(trk([[0.97, 0.0], [1.0, 1.0]]))
	a.launch = float(trk([[0.97, 0.0], [1.0, 0.4]]))
	var hp: Vector2 = h.p
	plane(S, GR, a, hp.x, hp.y, float(h.z), float(h.yaw))
	if PH < 0.5:   # stowed: wheel chocks and a cold-soak cover on the canopy
		var pt := M.part(S, 1)
		for s: float in [-1.0, 1.0]:
			bx(pt, hp.x + s * 0.54 - 0.08, hp.x + s * 0.54 + 0.08, hp.y - 0.5, hp.y - 0.4, 0.0, 0.3, YEL)


# ================================================================== weapons lift (behind the north wall)
static func wdoor57() -> float:
	return float(trk([[0.14, 0.0], [0.20, 1.0], [0.86, 1.0], [0.92, 0.0]]))


static func _wlz() -> float:
	return float(trk([[0.04, -5.0], [0.14, 0.0], [0.93, 0.0], [1.0, -5.0]]))


## The lift-and-bench robot cart (AMR2): home at the bench, into the lift and back twice a loop.
static func _amr2() -> Vector2:
	var path := [Vector2(6.0, 2.2), Vector2(6.0, 0.6), Vector2(6.0, -1.25)]
	var t := float(trk([[0.20, 0.0], [0.27, 1.0], [0.30, 1.0], [0.38, 0.0], [0.72, 0.0], [0.79, 1.0], [0.81, 1.0], [0.88, 0.0]]))
	return along(path, t).p


static func _wlift_cross(S: Array) -> void:
	var z := _wlz()
	lift_platform(S, 5.1, 6.9, -2.35, -0.15, z)
	var pt := M.part(S, 1)
	for yy: float in [-1.95, -0.55]:   # pod stand blocks the cart drives between
		bx(pt, 5.65, 5.8, yy - 0.06, yy + 0.06, z, z + 0.55, YEL)
		bx(pt, 6.2, 6.35, yy - 0.06, yy + 0.06, z, z + 0.55, YEL)
	if PH < 0.28:
		lpod(pt, Vector3(6.0, -1.25, z + 0.55), PI * 0.5)                # fresh pod up from the deep magazine
	elif PH >= 0.80:
		lpod(pt, Vector3(6.0, -1.25, z + 0.55), PI * 0.5, SPENT)         # spent pod going down
	var ap := _amr2()
	amr(S, ap.x, ap.y, -PI * 0.5)
	if PH >= 0.28 and PH < 0.555:
		lpod(pt, Vector3(ap.x, ap.y, 0.55), PI * 0.5)
	elif PH >= 0.69 and PH < 0.80:
		lpod(pt, Vector3(ap.x, ap.y, 0.55), PI * 0.5, SPENT)


# ================================================================== pits: vehicle lift and casualty lift
static func _pit_guides(S: Array, t: Dictionary) -> void:
	var r: Array = t.rect
	var pt := M.part(S, 1)
	for p: Vector2 in [Vector2(r[0] + 0.08, r[2] + 0.08), Vector2(r[1] - 0.12, r[2] + 0.08)]:
		bx(pt, p.x, p.x + 0.06, p.y, p.y + 0.06, -5.0, 0.0, YEL)   # guide columns
	bx(pt, float(r[0]) + 0.3, float(r[1]) - 0.3, float(r[2]) + 0.02, float(r[2]) + 0.06, -4.8, -0.4, STEEL_D)   # linear motor


static func _vlz() -> float:
	return float(trk([[0.03, -6.0], [0.10, 0.0], [0.94, 0.0], [0.99, -6.0]]))   # down only once the next Gryphon has rolled clear


static func _ltv_pose() -> Dictionary:
	if PH < 0.14 or PH >= 0.99:
		return {"p": Vector2(11.0, 8.5), "yaw": PI, "z": _vlz(), "show": true}
	if PH >= 0.215:
		return {"show": false}
	var path := [Vector2(11.0, 8.5), Vector2(9.4, 8.5), Vector2(8.6, 7.0), Vector2(5.6, 7.0)]
	var q := along(path, float(trk([[0.14, 0.0], [0.155, 0.2], [0.16, 0.254], [0.18, 0.254], [0.19, 0.35], [0.21, 0.92], [0.215, 1.0]])))   # stops on the vehicle marshalling spot .16-.18
	return {"p": q.p, "yaw": float(q.yaw), "z": _zd(q.p, 0.0, true), "show": true}


static func _vlift_cross(S: Array) -> void:
	var z := _vlz()
	var pt := M.part(S, 1)
	bx(pt, 10.05, 11.95, 8.05, 8.95, z - 0.4, z, STEEL_D)   # flush platform: no rails, the Gryphon rolls over it
	haz(pt, Vector3(10.05, 8.95, z - 0.2), Vector3(11.95, 8.95, z - 0.2), 8, Vector3(0, 1, 0))
	haz(pt, Vector3(11.95, 8.05, z - 0.2), Vector3(11.95, 8.95, z - 0.2), 4, Vector3(1, 0, 0))
	var v := _ltv_pose()
	if bool(v.show) and (PH < 0.14 or PH >= 0.99):
		ltv(S, 11.0, 8.5, PI, z)


static func _clz() -> float:
	return float(trk([[0.87, 0.0], [0.95, -6.0], [0.97, -6.0], [1.05, 0.0]]))


static func _clift_cross(S: Array) -> void:
	var z := _clz()
	lift_platform(S, 3.05, 4.95, 10.05, 11.95, z, Color8(70, 90, 80))
	if PH >= 0.85 and PH < 0.955:
		gurney(S, 4.0, 11.1, PI * 0.5, true, z)
		fig(S, MEDIC, 4.0, 10.45, 2, "idle", z)


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	var ph := PH
	if BUILD:
		PH = FRZ
	var gate := float(trk([[0.32, 0.0], [0.40, 1.0], [0.88, 1.0], [0.96, 0.0]]))
	gate_frame(S, "w", 5.0, 9.0, gate)
	deck_rails(S, YC, HW, 8.0)
	_sill(S)
	door(S, "n", 10.0, 13.0, float(HDOOR_FN.call(ph)) if HDOOR_FN.is_valid() else float(trk([[0.50, 0.0], [0.56, 1.0], [1.0, 1.0], [1.06, 0.0]])), 6.5)
	if not LOW57:   # the lift view cuts this door low with the wall and draws it itself
		door(S, "n", 5.0, 7.0, wdoor57(), 4.5, Color8(82, 90, 84), HAZ_K)
	wall_services(S, [[10, 13], [5, 7]], [[5, 9]])
	var pt := M.part(S, 1)
	beacon(pt, 0.4, 4.6, 6.2, gate > 0.05 or (PH > 0.30 and PH < 0.66))
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 0, "act_0" if osc(4.0) > 0.0 else "act_1")
	fig(S, WORKER, 2.2, 13.0, 0, "idle")
	_deck_side(S)
	_vehicle(S)
	_prep(S)
	_ready_room(S)
	_squads(S)
	_casualty(S)
	PH = ph
	if LINE_FN.is_valid():
		LINE_FN.call(S)
	else:
		_line(S)
	_repair(S)
	_crews(S)
	_labels_all()


static func _sill(S: Array) -> void:
	var pt := M.part(S, 1)
	for i in 7:
		var y := lerpf(YC - HW + 0.2, YC + HW - 0.2, i / 6.0)
		bx(pt, 0.0, 0.3, y - 0.12, y + 0.12, 0.0, 0.1, STEEL)


## Deck side: power top-up arm and energy cabinets (south), pod-swap robot and pod cart (north).
static func _deck_side(S: Array) -> void:
	var pt := M.part(S, 1)
	# energy store feed: flywheel / battery cabinets on the west wall, cable trench to the arm
	for i in 3:
		cabinet(pt, 0.2, 0.75, 9.6 + i * 0.62, 10.12 + i * 0.62, 2.3, Color8(60, 80, 110), Color8(120, 180, 240))
	var ext := float(trk([[0.97, 0.0], [1.0, 1.0], [1.28, 1.0], [1.34, 0.0]]))
	var tgt := Vector3(4.85, 7.52, 1.9).lerp(Vector3(4.7, 8.95, 3.2), 1.0 - ext)
	arm(pt, 4.6, 9.15, tgt, 3.0, 2.8, Color8(70, 120, 200))
	ln(pt, Vector3(4.6, 9.15, 1.2), tgt + Vector3(0, 0, 0.3), Color8(240, 200, 60))
	if ext > 0.9:
		glow(pt, tgt, 0.5, Color(0.5, 0.75, 1.0, 0.35))
	# pod-swap robot at the deck side
	var R0 := Vector3(5.75, 5.15, 2.9)
	var LCH := Vector3(5.42, 6.31, 2.9)
	var CA := Vector3(6.4, 4.74, 1.3)
	var CB := Vector3(6.4, 4.96, 1.3)
	var tip: Vector3 = trk([[0.0, R0], [0.03, LCH], [0.05, LCH], [0.09, CB], [0.13, CB], [0.15, CA], [0.17, CA], [0.22, LCH], [0.25, LCH], [0.28, R0]])
	arm(pt, 5.6, 4.95, tip, 3.0, 2.8)
	# pod cart (omni-wheel AMR with two pod cradles): deck side <-> prep bench
	var cpath := [Vector2(6.4, 4.85), Vector2(7.75, 4.3), Vector2(7.75, 2.4)]
	var ct := float(trk([[0.28, 0.0], [0.40, 1.0], [0.88, 1.0], [0.97, 0.0]]))
	var cp: Vector2 = along(cpath, ct).p
	var T2 := M.sub(_T, w(Vector3(cp.x, cp.y, 0.0)), 0.0)
	L.bx(pt, T2, -1.3, 1.3, -0.95, 0.95, 0.1, 0.45, L.rp(ORANGE), Vector3(0.1, 0.1, 0.0))
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T2, -0.8, -0.6, s * 0.45 - 0.35, s * 0.45 + 0.35, 0.45, 0.55, L.rp(YEL))
		L.bx(pt, T2, 0.6, 0.8, s * 0.45 - 0.35, s * 0.45 + 0.35, 0.45, 0.55, L.rp(YEL))
	M.dline(pt, T2, Vector3(1.31, -0.3, 0.3), Vector3(1.31, 0.3, 0.3), SCREEN, Vector3(1, 0, 0))
	# slot A (north) holds the fresh pod, slot B the spent one
	var fresh_on_cart := PH < 0.15 or PH >= 0.61
	var spent_on_cart := PH >= 0.09 and PH < 0.48
	if fresh_on_cart:
		lpod(pt, Vector3(cp.x, cp.y - 0.11, 0.55))
	if spent_on_cart:
		lpod(pt, Vector3(cp.x, cp.y + 0.11, 0.55), 0.0, SPENT)
	if PH >= 0.05 and PH < 0.09:
		lpod(pt, tip - Vector3(0, 0, 0.75), 0.0, SPENT)
	elif PH >= 0.17 and PH < 0.245:
		lpod(pt, tip - Vector3(0, 0, 0.75))


static func _vehicle(S: Array) -> void:
	var v := _ltv_pose()
	if bool(v.show) and PH >= 0.14 and PH < 0.99:
		var p: Vector2 = v.p
		ltv(S, p.x, p.y, float(v.yaw), float(v.z))
	var fx := Vector2(12.35, 9.3)
	fuel_arm(S, fx.x, fx.y, atan2(8.6 - fx.y, 11.45 - fx.x), float(trk([[0.09, 0.0], [0.11, 1.0], [0.13, 1.0], [0.15, 0.0]])), 1.0, 1.2)


static func _zones(S: Array) -> void:
	_prep(S)
	_ready_room(S)
	_squads(S)
	_casualty(S)
	_line(S)
	_repair(S)
	_crews(S)


# ================================================================== weapons prep (x 5.2..8.4, y 0.3..4.4)
## Transfer arm between the lift cart (AMR2 at 6.0, 2.2), the pod cart (7.75, 2.4) and the spent-pod stand (6.9, 3.35):
##  .42-.48 picks the spent pod off the cart | .48-.51 to the stand | .53-.555 to the fresh pod on AMR2
##  .555-.61 fresh pod onto the cart | .61-.655 back to the stand | .655-.69 spent pod onto AMR2 | .69-.73 rest
const XR := Vector3(6.9, 2.9, 2.6)
const XCS := Vector3(7.75, 2.51, 1.3)
const XCF := Vector3(7.75, 2.29, 1.3)
const XST := Vector3(6.9, 3.35, 1.35)
const XAP := Vector3(6.0, 2.2, 1.3)


static func _xtip() -> Vector3:
	return trk([[0.40, XR], [0.45, XCS + Vector3(0, 0, 0.6)], [0.47, XCS], [0.48, XCS], [0.51, XST], [0.525, XST],
		[0.545, XAP], [0.56, XAP], [0.60, XCF], [0.615, XCF], [0.645, XST], [0.655, XST], [0.685, XAP], [0.695, XAP], [0.73, XR]])


static func _prep(S: Array) -> void:
	var pt := M.part(S, 1)
	# ready store: two shelves of sealed 4-tube pods (about two full loads), topped up by the weapons lift
	for x: float in [7.0, 8.3]:
		for y: float in [0.35, 0.85]:
			bx(pt, x, x + 0.05, y, y + 0.05, 0.0, 2.6, BLUE)
	for z: float in [0.12, 1.3]:
		bx(pt, 7.0, 8.35, 0.35, 0.9, z, z + 0.08, STEEL)
		for i in 5:
			lpod(pt, Vector3(7.15 + i * 0.26, 0.62, z + 0.08), PI * 0.5)
	# boxed gun belts (two stacks of ammunition cans) and flare / chaff cartridge racks
	for i in 3:
		for j in 2:
			var cx := 5.35 + i * 0.2
			var cy := 3.2 + j * 0.24
			bx(pt, cx, cx + 0.16, cy, cy + 0.18, 0.0, 0.45, OLIVE_D)
			bx(pt, cx, cx + 0.16, cy, cy + 0.18, 0.45, 0.9, OLIVE)
			ln(pt, Vector3(cx, cy + 0.185, 0.67), Vector3(cx + 0.16, cy + 0.185, 0.67), YEL, Vector3(0, 1, 0))
	rack(pt, 5.3, 6.5, 3.85, 4.3, 2.4, [Color8(150, 128, 60), RED, Color8(170, 170, 160)], 3)
	# check robot and its test set: leans over the fresh pod while it sits on AMR2 (.38-.46)
	cabinet(pt, 5.25, 5.6, 1.1, 1.5, 2.0, Color8(80, 88, 96))
	var cb := ss(0.38, 0.41, PH) - ss(0.44, 0.47, PH)
	var tp := robot2(pt, 5.45, 2.3, 0.0, 1.3 + 0.5 * cb, -0.6 * cb + 0.15 * osc(8.0) * (1.0 - cb), Color8(120, 200, 240))
	if cb > 0.5:
		ln(pt, tp, Vector3(6.0, 2.2, 1.0), Color(0.5, 0.9, 1.0, 0.8))
	# spent-pod stand and the transfer arm
	for yy: float in [3.22, 3.48]:
		bx(pt, 6.6, 7.2, yy - 0.04, yy + 0.04, 0.0, 0.6, YEL)
	var tip := _xtip()
	arm(pt, 6.9, 2.65, tip, 2.4, 2.2, ORANGE, 1.4)
	var hang := tip - Vector3(0, 0, 0.75)
	if PH >= 0.48 and PH < 0.51:
		lpod(pt, hang, 0.0, SPENT)
	elif PH >= 0.51 and PH < 0.655:
		lpod(pt, XST - Vector3(0, 0, 0.75), 0.0, SPENT)
	elif PH >= 0.655 and PH < 0.69:
		lpod(pt, hang, lerpf(0.0, PI * 0.5, ss(0.655, 0.685, PH)), SPENT)
	if PH >= 0.555 and PH < 0.61:
		lpod(pt, hang, lerpf(PI * 0.5, 0.0, ss(0.56, 0.60, PH)))


# ================================================================== ready room and armoury (x 5.3..8.5, y 9.7..13.8)
## Pre-mission room for two 8-soldier sticks (fl-gryphon-3 redesign). Far walls (west, north) 2.6 m; the near walls
## (south, east) are a 1.1 m parapet so the room can be seen into.
##  west wall: 8 double kit lockers y 10.0..12.4 (doors open, armour and helmets hung), radio and battery charging wall
##             y 12.5..13.5 | north wall: load-master board x 5.5..5.85, door x 5.9..6.6, route screen x 6.7..7.4
##  stick marshalling line x 6.25, y 10.2..11.74 (8 places, boarding order) | map table x 6.6..7.3, y 10.9..11.5
##  ammunition loading benches y 12.2 and 12.85, x 5.95..7.25 | medic check (7.0, 13.3) | water and rations SE corner
##  weapons counter x 7.45..7.65, y 10.2..12.3; robot-issue armoury behind it x 8.0..8.3 | clearing barrels outside the door
const LINE_X := 6.25
const LINE_Y0 := 10.2
const LINE_DY := 0.22


static func _ready_room(S: Array) -> void:
	var pt := M.part(S, 1)
	bx(pt, 5.3, 5.9, 9.7, 9.9, 0.0, 2.6, ARMOUR)
	bx(pt, 6.6, 8.5, 9.7, 9.9, 0.0, 2.6, ARMOUR)
	bx(pt, 5.9, 6.6, 9.7, 9.9, 2.2, 2.6, ARMOUR)   # lintel over the door to the deck lane
	bx(pt, 5.3, 5.5, 9.9, 13.8, 0.0, 2.6, ARMOUR)
	bx(pt, 5.5, 8.5, 13.6, 13.8, 0.0, 1.1, ARMOUR)
	bx(pt, 8.3, 8.5, 9.9, 13.6, 0.0, 1.1, ARMOUR)
	haz(pt, Vector3(5.9, 9.91, 2.15), Vector3(6.6, 9.91, 2.15), 6, Vector3(0, 1, 0))
	var dop := ss(0.15, 0.17, PH) - ss(0.34, 0.36, PH) + ss(0.42, 0.44, PH) - ss(0.70, 0.72, PH)
	bx(pt, 5.92 - 0.6 * dop, 6.58 - 0.6 * dop, 9.74, 9.86, 0.0, 2.15, Color8(70, 76, 72))   # sliding armoured door
	for x: float in [6.78, 7.06]:   # weapon clearing barrels (sand-filled) just inside the door
		cz(pt, x, 10.08, 0.0, 0.9, 0.13, OLIVE_D, 10)
		cz(pt, x, 10.08, 0.9, 0.95, 0.1, HAZ_K, 10)
		rod(pt, Vector3(x, 10.08, 0.85), Vector3(x - 0.08, 10.0, 1.05), 0.05, STEEL_D)
	# kit lockers: open doors, body armour and a helmet hung in each; a store-man refills them .02-.30
	for i in 8:
		var y0 := 10.0 + i * 0.3
		bx(pt, 5.5, 5.74, y0, y0 + 0.28, 0.0, 2.1, Color8(84, 96, 84))
		bx(pt, 5.74, 5.94, y0 + 0.255, y0 + 0.28, 0.08, 2.0, Color8(96, 108, 96))   # door swung open
		bx(pt, 5.52, 5.735, y0 + 0.02, y0 + 0.26, 1.05, 1.1, STEEL_L)   # shelf
		if _kit_in(i):
			bx(pt, 5.6, 5.72, y0 + 0.06, y0 + 0.22, 0.45, 1.0, OLIVE_D)   # body armour on its hanger
			bx(pt, 5.63, 5.73, y0 + 0.08, y0 + 0.2, 0.55, 0.8, Color8(78, 84, 66))
			cz(pt, 5.65, y0 + 0.14, 1.1, 1.3, 0.1, Color8(92, 98, 76), 8)   # helmet
			bx(pt, 5.56, 5.72, y0 + 0.05, y0 + 0.23, 1.32, 1.7, Color8(72, 68, 52))   # pack
	# radio and battery charging wall: two shelves of radios and battery packs on chargers, lamps blinking
	for z: float in [0.9, 1.6]:
		bx(pt, 5.5, 5.74, 12.5, 13.5, z - 0.06, z, STEEL)
		for j in 6:
			var yy := 12.55 + j * 0.155
			bx(pt, 5.54, 5.68, yy, yy + 0.11, z, z + 0.28, Color8(48, 52, 50) if z < 1.0 else Color8(60, 66, 54))
			var on := osc(8.0, j * 0.17 + z) > -0.3
			ln(pt, Vector3(5.685, yy + 0.02, z + 0.2), Vector3(5.685, yy + 0.06, z + 0.2), Color8(90, 230, 120) if on else Color8(230, 150, 40), Vector3(1, 0, 0))
	cabinet(pt, 5.5, 5.74, 13.5, 13.58, 0.6, Color8(60, 80, 110))
	# load-master board by the door: 8 places, lit as each soldier takes a place on the line
	pg(pt, [Vector3(5.52, 9.905, 0.9), Vector3(5.86, 9.905, 0.9), Vector3(5.86, 9.905, 2.1), Vector3(5.52, 9.905, 2.1)], Color8(30, 34, 36), Vector3(0, 1, 0))
	var n_on := _on_line()
	for k in 8:
		var zz := 2.0 - k * 0.13
		ln(pt, Vector3(5.56, 9.91, zz), Vector3(5.68, 9.91, zz), Color8(90, 230, 120) if k < n_on else Color8(80, 70, 60), Vector3(0, 1, 0))
		ln(pt, Vector3(5.72, 9.91, zz), Vector3(5.82, 9.91, zz), WHITE, Vector3(0, 1, 0))
	# route screen on the north wall and the map table under it
	pg(pt, [Vector3(6.7, 9.905, 1.0), Vector3(7.4, 9.905, 1.0), Vector3(7.4, 9.905, 2.2), Vector3(6.7, 9.905, 2.2)], Color8(30, 56, 78), Vector3(0, 1, 0))
	var rt := [Vector3(6.78, 9.91, 1.15), Vector3(6.95, 9.91, 1.5), Vector3(7.1, 9.91, 1.45), Vector3(7.2, 9.91, 1.85), Vector3(7.33, 9.91, 2.05)]
	for k in 4:
		ln(pt, rt[k], rt[k + 1], SCREEN, Vector3(0, 1, 0))
	var bl := fposmod(PH * 4.0, 1.0) * 4.0
	var bk := mini(int(bl), 3)
	glow(pt, (rt[bk] as Vector3).lerp(rt[bk + 1], bl - bk) + Vector3(0, 0.04, 0), 0.2, Color(1.0, 0.4, 0.3, 0.8))
	bx(pt, 6.6, 7.3, 10.9, 11.5, 0.0, 0.88, STEEL_D)
	pg(pt, [Vector3(6.62, 10.92, 0.9), Vector3(7.28, 10.92, 0.9), Vector3(7.28, 11.48, 0.9), Vector3(6.62, 11.48, 0.9)], Color8(96, 112, 84))
	for q in [[Vector2(6.7, 11.4), Vector2(6.9, 11.15)], [Vector2(6.9, 11.15), Vector2(7.05, 11.2)], [Vector2(7.05, 11.2), Vector2(7.2, 10.98)]]:
		ln(pt, Vector3(q[0].x, q[0].y, 0.91), Vector3(q[1].x, q[1].y, 0.91), RED, Vector3(0, 0, 1))
	_rr_benches(pt)
	_armoury(pt)


static func _rr_benches(pt: Dictionary) -> void:
	for by: float in [12.2, 12.85]:   # ammunition loading benches: cans, magazines, a magazine loader
		bx(pt, 5.95, 7.25, by - 0.07, by + 0.07, 0.0, 0.85, STEEL_D)
		for j in 5:
			var x := 6.02 + j * 0.25
			bx(pt, x, x + 0.1, by - 0.05, by + 0.03, 0.85, 1.05, OLIVE if j % 2 == 0 else Color8(140, 120, 60))
			bx(pt, x + 0.12, x + 0.17, by - 0.04, by + 0.04, 0.85, 0.95, HAZ_K)
		bx(pt, 7.1, 7.2, by - 0.04, by + 0.04, 0.85, 1.1, YEL)
	# medic check station: kit cabinet with a red cross band, a stool
	bx(pt, 7.15, 7.42, 13.33, 13.56, 0.0, 1.3, WHITE)
	ln(pt, Vector3(7.15, 13.565, 0.9), Vector3(7.42, 13.565, 0.9), RED, Vector3(0, 1, 0))
	ln(pt, Vector3(7.285, 13.565, 0.75), Vector3(7.285, 13.565, 1.05), RED, Vector3(0, 1, 0))
	cz(pt, 6.75, 13.35, 0.0, 0.5, 0.1, STEEL, 8)
	# water and ration point: dispenser and ration cartons
	bx(pt, 7.7, 7.95, 13.3, 13.56, 0.0, 1.3, BLUE)
	cz(pt, 7.82, 13.43, 1.3, 1.65, 0.1, Color8(150, 190, 220), 8)
	for j in 3:
		bx(pt, 7.98, 8.28, 12.6 + j * 0.3, 12.86 + j * 0.3, 0.0, 0.3 + 0.25 * (j % 2), Color8(150, 128, 80))


static func _armoury(pt: Dictionary) -> void:
	bx(pt, 7.45, 7.65, 10.2, 12.3, 0.0, 1.05, GUN)   # weapons counter
	bx(pt, 7.42, 7.68, 10.2, 12.3, 1.05, 1.12, STEEL_L)
	for i in 5:
		bx(pt, 8.0, 8.04, 10.0 + i * 0.6, 10.04 + i * 0.6, 0.0, 1.9, BLUE)
		bx(pt, 8.26, 8.3, 10.0 + i * 0.6, 10.04 + i * 0.6, 0.0, 1.9, BLUE)
	for z: float in [0.1, 0.7, 1.3]:
		bx(pt, 8.0, 8.3, 10.0, 12.44, z, z + 0.06, STEEL)
	for j in 18:
		var ry := 10.08 + j * 0.128
		bx(pt, 8.1, 8.16, ry, ry + 0.03, 0.16, 0.68, GUN if j % 3 != 0 else OLIVE_D)   # rifles upright
		if j % 2 == 0:
			bx(pt, 8.04, 8.26, ry, ry + 0.2, 0.76, 1.0, Color8(110, 120, 70) if j % 4 == 0 else Color8(140, 120, 60))   # ammunition
	for j in 5:
		var gy := 10.08 + j * 0.24
		bx(pt, 8.04, 8.26, gy, gy + 0.2, 1.36, 1.56, OLIVE)   # grenade boxes
		ln(pt, Vector3(8.04, gy + 0.1, 1.5), Vector3(8.04, gy + 0.1, 1.42), YEL, Vector3(-1, 0, 0))
	for j in 4:
		var ty := 11.35 + j * 0.25
		rod(pt, Vector3(8.02, ty, 1.47), Vector3(8.29, ty, 1.47), 0.07, OLIVE_D)   # anti-armour tubes
		bx(pt, 8.02, 8.05, ty - 0.03, ty + 0.03, 1.4, 1.55, YEL)
	var k := int(floor(PH * 4.0)) % 4
	var u := fposmod(PH * 4.0, 1.0)
	var pick := Vector3(8.12, 10.4 + 0.55 * k, 0.9 + 0.55 * (k % 2))
	var give := Vector3(7.55, 10.4 + 0.27 * k, 1.2)
	var at: Vector3 = trk([[0.0, pick], [0.15, pick], [0.45, give], [0.65, give], [0.95, pick], [1.0, pick]], false, u)
	arm(pt, 7.85, 11.2, at, 1.6, 1.5, ORANGE, 1.1)
	if u > 0.12 and u < 0.55:
		bx(pt, at.x - 0.12, at.x + 0.12, at.y - 0.04, at.y + 0.04, at.z - 0.15, at.z, Color8(70, 80, 56))   # weapon case
	elif u >= 0.55:
		bx(pt, give.x - 0.12, give.x + 0.12, give.y - 0.04, give.y + 0.04, 1.12, 1.24, Color8(70, 80, 56))


static func _kit_in(i: int) -> bool:
	return PH >= 0.03 + 0.03 * i and PH < 0.50 + 0.02 * i


static func _on_line() -> int:
	var n := 0
	for i in 8:
		if PH < 0.17 + 0.013 * i or PH >= 0.88 + 0.01 * i:
			n += 1
	return n


# ================================================================== the sticks (one boards, the next one kits up)
##  stick on the line, soldier i (0 nearest the door): files out at .17 + .013 i, .075 to the ramp, gone inside
##  next stick, soldier i: off the main lift at .40 + .02 i (a0), in at the door a0+.06, locker a0+.08..12 (armour on),
##  counter a0+.14..17 (weapon drawn), loading bench a0+.19..24 (magazines), map table a0+.26 (briefing),
##  forms up on the line .86 + .01 i .. .88 + .01 i in boarding order and waits for the next launch
static func _squads(S: Array) -> void:
	for i in 8:
		_soldier(S, i)
	# store-man refills the lockers .03-.27
	var home := Vector2(7.75, 12.95)
	if PH < 0.03:
		walk(S, WORKER, [home, Vector2(7.3, 12.5), Vector2(5.97, 12.5), Vector2(5.97, 10.14)], PH / 0.03)
	elif PH < 0.27:
		var y := 10.14 + 0.3 * clampf(floor((PH - 0.03) / 0.03), 0.0, 7.0)
		fig(S, WORKER, 5.97, y, 4, "act_0" if osc(64.0) > 0.0 else "act_1")
	elif PH < 0.31:
		walk(S, WORKER, [Vector2(5.97, 12.24), Vector2(5.97, 12.5), Vector2(7.3, 12.5), home], (PH - 0.27) / 0.04)
	else:
		fig(S, WORKER, home.x, home.y, 6, "idle")
	fig(S, MEDIC, 6.9, 13.2, 5, "act_0" if osc(8.0) > 0.0 else "idle")   # medic check station


static func _soldier(S: Array, i: int) -> void:
	var a0 := 0.40 + 0.02 * i
	var l0 := 0.17 + 0.013 * i
	var lp := Vector2(LINE_X, LINE_Y0 + LINE_DY * i)
	var up := face_k(-PI * 0.5)
	if PH < l0:
		fig(S, TROOP, lp.x, lp.y, up, "idle")
		return
	if PH < l0 + 0.075:
		var out := [lp, Vector2(6.25, 9.95), Vector2(6.25, 9.5), Vector2(7.7, 8.9), Vector2(7.7, 7.0), Vector2(6.35, 7.0)]
		var t := (PH - l0) / 0.075
		walk(S, TROOP, out, t, _zd(along(out, t).p, 0.0, true))
		return
	if PH < a0:
		return
	if PH < a0 + 0.06:
		var inn := [Vector2(4.9, 5.15), Vector2(5.0, 9.45), Vector2(6.25, 9.5), Vector2(6.25, 10.0)]
		var t2 := (PH - a0) / 0.06
		walk(S, TROOP, inn, t2, _zd(along(inn, t2).p, _dx()))
		return
	var lk := Vector2(5.97, 10.14 + 0.3 * i)
	var ct := Vector2(7.32, 10.4 + 0.27 * (i % 4))
	var bn := Vector2(6.1 + 0.33 * (i % 4), 12.08 if i < 4 else 12.73)
	var tb := Vector2(6.72 + 0.17 * (i % 4), 10.76 if i < 4 else 11.64)
	var keys := [[a0 + 0.06, Vector2(6.25, 10.0), 0], [a0 + 0.08, lk, 4], [a0 + 0.12, lk, 4], [a0 + 0.14, ct, 0],
		[a0 + 0.17, ct, 0], [a0 + 0.19, bn, 2], [a0 + 0.24, bn, 2], [a0 + 0.26, tb, 6 if i >= 4 else 2],
		[0.86 + 0.01 * i, tb, 6 if i >= 4 else 2], [0.88 + 0.01 * i, lp, up]]
	for k in keys.size() - 1:
		var t0 := float(keys[k][0])
		var t1 := float(keys[k + 1][0])
		if PH >= t0 and PH < t1:
			var p0: Vector2 = keys[k][1]
			var p1: Vector2 = keys[k + 1][1]
			if p0.distance_to(p1) < 0.01:
				var fr := "idle" if k >= 6 else ("act_0" if osc(48.0, i * 0.1) > 0.0 else "act_1")
				fig(S, TROOP, p0.x, p0.y, int(keys[k][2]), fr)
			else:
				walk(S, TROOP, [p0, p1], (PH - t0) / (t1 - t0))
			return
	fig(S, TROOP, lp.x, lp.y, up, "idle")


static func _casualty(S: Array) -> void:
	if PH < 0.68 or PH >= 0.85:
		return
	var path := [Vector2(0.15, 8.6), Vector2(2.5, 9.5), Vector2(4.0, 9.65), Vector2(4.0, 11.1)]
	var t := float(trk([[0.68, 0.0], [0.83, 1.0]]))
	var q := along(path, t)
	var p: Vector2 = q.p
	var yaw := float(q.yaw)
	gurney(S, p.x, p.y, yaw, true)
	var bk := p - Vector2(cos(yaw), sin(yaw)) * 0.62
	fig(S, MEDIC, bk.x, bk.y, face_k(yaw), "walk_%d" % (int(PH * 120.0) % 6) if t < 1.0 else "idle")


# ================================================================== pulse line (3 stations) and the repair and refit bay
static func _cold(sweep := 1.0) -> Dictionary:
	var a := GR.hover()
	a.alt = 0.0
	a.sweep = sweep
	a.gear = 1.0
	a.thr = 0.0
	return a


static func _line(S: Array) -> void:
	var pt := M.part(S, 1)
	# STATION 1 FRAME AND WINGS: airframe on its AGV, robots drilling and riveting, a wing panel hoisted from the jig
	agv(S, 11.5, 11.75, PI, 7.0, 2.6)
	plane(S, GR, _cold(), 11.5, 11.75, 0.55, PI)
	var yt := float(trk([[0.05, 13.25], [0.20, 13.25], [0.35, 12.3], [0.60, 12.3], [0.75, 13.25]]))
	var zh := float(trk([[0.0, 1.6], [0.08, 3.4], [0.20, 4.6], [0.40, 4.6], [0.52, 3.9], [0.62, 3.9], [0.72, 4.6], [0.85, 1.6]]))
	gantry(pt, 12.6, 9.85, 13.6, 6.8, yt, zh)
	var panel := PH < 0.53 or PH >= 0.85
	for tx: float in [12.2, 12.85]:
		bx(pt, tx, tx + 0.12, 12.95, 13.55, 0.0, 1.2, YEL)   # wing jig trestles
	if panel:
		bx(pt, 12.15, 13.05, yt - 0.3, yt + 0.3, zh - 0.25, zh - 0.1, Color8(66, 70, 74))   # outer wing panel on the hook
	else:
		bx(pt, 12.15, 13.05, 12.95, 13.55, 1.2, 1.35, Color8(66, 70, 74))   # next panel waiting on the jig
	for r in [[10.9, 10.25, PI * 0.5, 0.0], [12.3, 10.25, PI * 0.5, 0.25], [10.2, 13.3, -PI * 0.5, 0.5], [13.7, 13.3, -PI * 0.6, 0.75]]:
		var tip := robot2(pt, r[0], r[1], r[2], 1.3, osc(6.0, r[3]), Color8(200, 200, 210))
		if osc(6.0, r[3]) > 0.4:
			glow(pt, tip, 0.35, Color(1.0, 0.85, 0.5, 0.7))
	# STATION 2 PODS - LAUNCHERS AND SYSTEMS: launcher slide / tilt test, a lift pod raised on a scissor table
	agv(S, 17.2, 11.75, PI, 7.0, 2.6)
	var a2 := _cold()
	a2.launch = 0.4 + 0.6 * (0.5 - 0.5 * cos(TAU * PH * 2.0))
	a2.pods = [1.0, 1.0, 1.0 - 0.5 * (0.5 - 0.5 * cos(TAU * PH)), 1.0]
	plane(S, GR, a2, 17.2, 11.75, 0.55, PI)
	for i in 3:   # spare maglev lift pods on stands (fan ring, guide vanes)
		var px := 15.2 + i * 1.3
		bx(pt, px - 0.3, px + 0.3, 13.15, 13.55, 0.0, 0.6, YEL)
		cz(pt, px, 13.35, 0.6, 1.3, 0.62, GUN, 12)
		cz(pt, px, 13.35, 1.3, 1.36, 0.5, HAZ_K, 12)
	var lz := 0.6 + 1.4 * (0.5 - 0.5 * cos(TAU * PH))
	for s: float in [-1.0, 1.0]:
		rod(pt, Vector3(19.0 - 0.25, 10.2, 0.1), Vector3(19.0 + 0.25 * s, 10.2, lz - 0.1), 0.05, YEL)
	bx(pt, 18.7, 19.3, 9.95, 10.45, 0.0, 0.15, STEEL_D)
	bx(pt, 18.7, 19.3, 9.95, 10.45, lz - 0.1, lz, YEL)
	cz(pt, 19.0, 10.2, lz, lz + 0.7, 0.6, GUN, 12)
	for r in [[15.4, 10.15, PI * 0.5, 0.1], [16.2, 13.0, -PI * 0.5, 0.6]]:
		robot2(pt, r[0], r[1], r[2], 1.2, osc(4.0, r[3]), Color8(120, 200, 240))
	cabinet(pt, 19.3, 19.9, 12.6, 13.0, 2.0, Color8(80, 88, 96))
	# STATION 3 TEST AND FOLD: finished Gryphon tied down, wings swing out and back, lift pods run up
	var a3 := _cold(float(trk([[0.06, 1.0], [0.20, 0.42], [0.36, 0.42], [0.50, 1.0]])))
	a3.thr = float(trk([[0.55, 0.0], [0.60, 0.3], [0.78, 0.3], [0.83, 0.0]]))
	a3.fan = PH * 24.0
	a3.ph = PH * 6.0
	a3.ramp = float(trk([[0.84, 0.0], [0.90, 0.6], [0.98, 0.6], [1.04, 0.0]]))
	plane(S, GR, a3, 17.2, 7.0, 0.0, PI)
	for q: Vector2 in [Vector2(16.4, 6.2), Vector2(16.4, 7.8), Vector2(18.2, 6.3), Vector2(18.2, 7.7)]:
		bx(pt, q.x - 0.08, q.x + 0.08, q.y - 0.08, q.y + 0.08, 0.0, 0.08, HAZ_K)   # tie-down rings
		ln(pt, Vector3(q.x, q.y, 0.08), Vector3(lerpf(q.x, 17.2, 0.25), lerpf(q.y, 7.0, 0.55), 1.3), YEL)
	cabinet(pt, 19.2, 19.9, 5.0, 5.5, 2.2, Color8(80, 88, 96))
	ln(pt, Vector3(19.2, 5.5, 0.05), Vector3(18.0, 6.6, 0.05), HAZ_K)
	ln(pt, Vector3(18.0, 6.6, 0.05), Vector3(17.9, 6.8, 1.4), HAZ_K)
	if a3.thr > 0.1:
		for r: float in [1.4, 2.3]:
			glow(pt, Vector3(17.2, 7.0, 0.05), r + fposmod(PH * 24.0, 1.0) * 0.6, Color(0.75, 0.88, 1.0, 0.12))


static func _repair(S: Array) -> void:
	var pt := M.part(S, 1)
	# damaged returner on four jacks, gear swinging under test, a damaged lift pod hoisted out by the gantry
	var a := _cold()
	a.dmg = 1
	a.alt = 0.9
	a.gear = float(trk([[0.10, 1.0], [0.20, 0.0], [0.40, 0.0], [0.50, 1.0]]))
	plane(S, GR, a, 17.0, 2.35, 0.0, PI)
	for q: Vector2 in [Vector2(15.6, 2.35), Vector2(18.2, 2.35), Vector2(17.0, 1.75), Vector2(17.0, 2.95)]:
		cz(pt, q.x, q.y, 0.0, 0.25, 0.3, YEL, 8)
		cz(pt, q.x, q.y, 0.25, 1.55, 0.09, STEEL_L, 6)
	platform(pt, 15.2, 16.6, 3.7, 4.25, 2.2)
	platform(pt, 17.4, 18.8, 0.45, 0.95, 2.6, false)
	var gy := float(trk([[0.1, 1.2], [0.3, 1.2], [0.5, 3.6], [0.7, 3.6], [0.9, 1.2]]))
	var gz := float(trk([[0.0, 2.4], [0.1, 2.4], [0.15, 4.5], [0.5, 4.5], [0.58, 1.2], [0.66, 1.2], [0.74, 4.5], [0.9, 4.5], [1.0, 2.4]]))
	gantry(pt, 19.2, 0.45, 4.25, 7.0, gy, gz)
	if PH < 0.62 or PH >= 0.98:
		var pz := gz - 0.75
		cz(pt, 19.2, gy, pz, pz + 0.7, 0.6, Color8(52, 50, 46), 12)   # damaged pod on the hook, scorched
	cz(pt, 19.2, 3.6, 0.0, 0.5, 0.65, YEL, 8)
	if PH >= 0.62 and PH < 0.98:
		cz(pt, 19.2, 3.6, 0.5, 1.2, 0.6, Color8(52, 50, 46), 12)   # set down for the repair shop
	for i in 3:
		bx(pt, 14.6 + i * 0.35, 14.9 + i * 0.35, 0.5, 0.8, 0.0, 0.5 + 0.2 * (i % 2), OLIVE_D)   # parts crates
	fuel_arm(S, 15.3, 1.0, atan2(2.1 - 1.0, 16.0 - 15.3), float(trk([[0.2, 0.0], [0.26, 1.0], [0.7, 1.0], [0.76, 0.0]])), 0.9, 1.6)


static func _crews(S: Array) -> void:
	# fitters, inspectors and the test crew (answer 1: crews inspect, fit, fly; robots do the heavy work)
	fig(S, WORKER, 15.6, 3.95, 3, "act_0" if osc(4.0) > 0.0 else "act_1", 2.2)
	fig(S, WORKER, 18.0, 0.7, 2, "act_1" if osc(3.0) > 0.0 else "act_0", 2.6)
	fig(S, WORKER, 16.5, 4.1, 5, "idle")
	fig(S, WORKER, 19.0, 5.9, 4, "act_0" if osc(5.0) > 0.0 else "idle")
	fig(S, WORKER, 13.9, 11.0, 4, "act_1" if osc(4.0, 0.3) > 0.0 else "act_0")
	fig(S, WORKER, 19.5, 11.6, 4, "act_0")
	fig(S, WORKER, 5.5, 1.7, 2, "act_0" if osc(6.0) > 0.0 else "act_1")
	walk(S, WORKER, [Vector2(14.6, 9.5), Vector2(19.6, 9.5), Vector2(19.6, 8.6)], float(trk([[0.1, 0.0], [0.45, 1.0], [0.55, 1.0], [0.9, 0.0]], true)))
	walk(S, WORKER, [Vector2(9.0, 9.55), Vector2(14.2, 9.55)], float(trk([[0.2, 1.0], [0.55, 0.0], [0.7, 0.0], [1.05, 1.0]], true)))


static func _labels_all() -> void:
	mark(2, 3.0, 7.0, 1.2, "LOW HEAVY DECK 26 M - PLATE 0.3 M ON FLOOR RAILS - 4X4 AND TROOPS ROLL AND WALK STRAIGHT ABOARD")
	mark(3, 0.0, 5.2, 6.0, "BLAST GATE TO THE TUBE - OPEN ONLY FOR A LAUNCH - FOAM MAIN AND FOAM GENERATORS ALONG BOTH WALLS")
	mark(4, 4.6, 9.15, 3.2, "POWER TOP-UP ARM - MAGLEV PODS NEED NO FUEL - CHARGES FROM THE AIR WING ENERGY STORE")
	mark(5, 0.45, 10.4, 2.4, "ENERGY STORE FEED - FLYWHEEL AND BATTERY CABINETS - CABLE TRENCH TO THE ARM")
	mark(6, 5.6, 4.95, 3.4, "POD-SWAP ROBOT AND POD CART - SPENT 4-TUBE POD OUT - SEALED FRESH POD IN - ONE MOVE")
	mark(7, 6.0, 0.0, 4.8, "WEAPONS LIFT - LINEAR MOTOR FROM THE DEEP MAGAZINE - FRESH PODS UP - SPENT PODS DOWN")
	mark(8, 7.6, 0.6, 2.8, "READY STORE - TWO FULL LOADS OF SEALED PODS - KEEPS FIGHTING IF THE LIFT IS CUT")
	mark(9, 6.9, 2.65, 3.2, "WEAPONS PREP - CHECK ROBOT TESTS EACH POD - TRANSFER ARM SWAPS PODS BETWEEN LIFT CART AND POD CART")
	mark(10, 5.8, 3.9, 2.5, "BOXED GUN BELTS AND FLARE AND CHAFF CARTRIDGES")
	if ATT:
		mark(11, 11.5, 0.0, 6.6, "ROLL-UP BLAST DOOR - TAXI TUNNEL TO THE SIX-BAY STORAGE HANGAR - THE FLOOR TUG TOWS EACH GRYPHON OUT")
	elif BUILD:
		mark(11, 11.5, 0.0, 6.6, "ROLL-UP BLAST DOOR - TAXI TUNNEL TO THE SIX-BAY STORAGE HANGAR - EACH NEW GRYPHON PUSHED IN TAIL FIRST")
	else:
		mark(11, 11.5, 0.0, 6.6, "HANGAR - ONE GRYPHON STOWED COLD - WINGS SWEPT TO 7.9 M - TOWBARLESS ROBOT TUG")
	mark(12, 11.0, 8.5, 0.6, "VEHICLE LIFT FROM THE BUNKER GARAGE - 4X4 FUELLED BY ITS OWN ARM AND DRIVEN ABOARD")
	mark(13, 5.6, 11.2, 2.7, "READY ROOM FOR TWO 8-SOLDIER STICKS - KIT LOCKERS WITH ARMOUR HUNG - RADIO AND BATTERY CHARGING WALL")
	mark(14, 8.15, 11.2, 2.2, "ARMOURY - ROBOT ARM ISSUES RIFLES - AMMUNITION - GRENADES AND ANTI-ARMOUR TUBES OVER THE WEAPONS COUNTER")
	mark(15, 4.0, 11.0, 0.4, "CASUALTY LIFT - WOUNDED FROM AN EXTRACTION GO STRAIGHT DOWN TO THE HOSPITAL FLOOR")
	if not BUILD:
		_line_labels()
	mark(19, 17.0, 2.35, 4.6, "REPAIR AND REFIT BAY - DAMAGED RETURNER ON JACKS - GANTRY LIFTS OUT A SCORCHED LIFT POD")
	mark(20, 1.6, 13.1, 3.0, "LAUNCH CONTROL BOOTH")
	mark(21, 11.3, 6.0, 0.3, "TRANSIT LANE - KEPT CLEAR - LINE OUTPUT AND THE NEXT GRYPHON ROLL WEST TO THE DECK")
	mark(22, 6.6, 12.5, 1.2, "AMMUNITION LOADING BENCHES - MAGAZINES FILLED AND CHECKED - MEDIC CHECK - WATER AND RATIONS")
	mark(23, 7.0, 10.3, 2.3, "BRIEFING - MAP TABLE AND WALL SCREEN WITH THE ROUTE - LOAD-MASTER BOARD LIGHTS EACH PLACE FILLED")
	mark(24, 6.25, 10.8, 0.3, "STICK MARSHALLING LINE - FORMS UP IN BOARDING ORDER - WEAPON CLEARING BARRELS BY THE DOOR")
	mark(25, 9.4, 8.5, 0.3, "VEHICLE MARSHALLING SPOT - THE 4X4 STOPS FOR THE LOAD-MASTER CHECK BESIDE ITS LIFT")
	_labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))


static func _line_labels() -> void:
	mark(16, 11.5, 11.75, 4.2, "LINE STATION 1 FRAME AND WINGS - ROBOTS DRILL AND RIVET - GANTRY HANGS THE OUTER WING PANELS")
	mark(17, 17.2, 11.75, 4.2, "LINE STATION 2 PODS - LAUNCHERS AND SYSTEMS - LIFT PODS FITTED - LAUNCHER SLIDE AND TILT TEST")
	mark(18, 17.2, 7.0, 4.6, "LINE STATION 3 TEST AND FOLD - WING SWING TEST - LIFT POD RUN-UP - THEN WEST TO THE DECK")
