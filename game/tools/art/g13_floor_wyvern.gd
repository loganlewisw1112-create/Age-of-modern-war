extends "res://tools/art/g13_floor_kit.gd"
## G13 slice 5, air-wing floors round 2: UA-01 WYVERN STRIKE FLOOR (brief .plan/g13/vtol/floors/briefs/wyvern.md).
## Owner answers shown: 1 (robots heavy work, crews inspect and fly), 3 (pulse line + repair bay), 4 (weapons lift,
## prep, ready store), 5 (stowed / ready / alert), 6 (pit stop on the deck, damaged to repair), 7 (hydrant fuel arms,
## energy cabinets), 8 (blast deflector, foam, blast doors), 9 (long two-jet deck), 10 (pre-packed bay racks).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=wyvern --frames=0-31 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 32 frames)
##   deck pair (in the tube cross)
##     0.00-0.03  swap robot retracts from the rear jet's bay, bay doors shut   (pack went in 0.94-0.98)
##     0.01-0.05  hall fuel arm uncouples (it coupled the new pair 0.88-0.92: Ready)
##     0.05-0.11  gate leaves open                 0.74-0.80 gate shuts
##     0.10-0.28  deck runs out 12.5 tiles         0.57-0.73 deck comes home empty
##     0.18-0.28  wings unfold in the tube
##     0.26-0.30  blast deflector up               0.39-0.42 deflector down
##     0.28-0.40  deck pit-stop fuel arm tops up the rear jet
##     0.27-0.31  front jet spools up; 0.31-0.41 lifts and climbs out
##     0.41-0.47  deck trolley rolls the rear jet to the launch spot
##     0.46-0.50  rear jet spools up; 0.50-0.58 lifts and climbs out
##     0.60-0.72  trolley runs back to the rear spot
##   next pair (in the hangar cross)
##     0.20-0.26  hangar door opens                0.62-0.68 hangar door shuts
##     0.24-0.40  the two carts drive from the transfer lift into the hangar under the stowed jets; 0.40-0.42 lift them
##     0.42-0.58  near jet rolls out, turns on the lift, backs to the rear place
##     0.44-0.66  deep jet rolls out behind it, turns, moves to the front place
##     0.66-0.72  transfer lift raises both to deck height
##     0.73-0.85  carts drive both jets along the deck to their spots; 0.85-0.87 carts kneel, jets on their wheels
##     0.87-0.94  carts back onto the lift; 0.94-0.99 lift lowers (carts park on it till 0.24)
##     0.96-1.00  pilots board (Alert), beacon on
##   weapons prep: lift up with a pack 0.04-0.16, door 0.14-0.20 / 0.30-0.36, runner fetches 0.20-0.32, check station
##   0.36-0.48, rack 0.48-0.54, rest 0.60; loader takes it 0.60-0.66, to the swap robot 0.66-0.76, swap 0.78-0.98,
##   backs away 0.02-0.09.

const YC := 7.0          # deck centre line
const HW := 1.3          # deck half width (tiles)
const XF := 3.7          # front spot (deck at home)
const XR := 8.4          # rear spot
const DXO := -12.5       # deck travel out into the tube
const LIFT_X := 9.0      # transfer lift offset from the deck spots (lift spots at XF + 9, XR + 9)
const WATER := Color8(90, 150, 200)


static func spec() -> Dictionary:
	var paint: Array = []
	paint += hatch_segs(0.2, 5.0, 1.3, 9.0, PAINT)                # gate apron
	paint += rect_segs(11.0, 5.2, 20.0, 8.8, PAINT_DIM, 0.5)      # transit lane
	paint += rect_segs(12.0, 0.2, 16.0, 5.0, PAINT_DIM, 0.4)      # hangar apron
	paint += rect_segs(5.2, 0.3, 11.6, 4.4, GREENP, 0.3)          # weapons prep
	paint += rect_segs(16.3, 0.3, 19.9, 4.7, PAINT_DIM)           # repair bay
	paint += rect_segs(3.4, 9.4, 19.9, 13.8, PAINT_DIM, 0.6)      # pulse line
	for xx in [6.5, 9.6, 15.8]:                                    # cell boundaries (the booth stands on 12.7..15.8)
		paint += rect_segs(xx, 9.5, xx, 13.7, PAINT)
	paint += rect_segs(16.95, 8.2, 17.75, 9.4, PAINT_DIM, 0.3)     # router exit lane onto the transfer lift
	return {
		"name": "UA-01 WYVERN STRIKE FLOOR", "file": "floor_wyvern", "frames": 32, "key": 1, "paint": paint,
		"hall": _hall_build,
		"tubes": [
			{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _deck_cross},
			{"kind": "room", "axis": "n", "rect": [12.0, 16.0, -9.0, 0.0], "gate": [12, 16], "hd": 6.0, "build": _hangar_build, "cross": _hangar_cross},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _wlift, "cross": _runner_cross},
			{"kind": "pit", "rect": [10.8, 19.6, 5.9, 8.1], "depth": 2.8, "cross": _xfer_cross},
			{"kind": "pit", "rect": KIT, "depth": 4.6, "cross": _kit_cross},
		],
		"closeups": [
			{"at": [-6.5, 7.0, 3.5], "size": [430, 260], "frame": 10, "title": "DECK OUT IN THE TUBE - DEFLECTOR UP - FRONT JET SPOOLS - PIT-STOP ARM ON THE REAR JET"},
			{"at": [8.6, 3.4, 1.2], "size": [430, 260], "frame": 26, "title": "WEAPONS PREP - SWAP ROBOT TAKES A PACK OFF THE LOADER - CHECK STATION - READY STORE"},
			{"at": [6.6, 11.3, 2.2], "size": [430, 260], "frame": 22, "title": "CELLS 1 AND 2 - KIT LIFT - ROBOTS SKIN THE FRAME - GANTRY LOWERS THE WINGS - LASER TRACKERS"},
			{"at": [16.4, 10.4, 2.2], "size": [430, 260], "frame": 10, "title": "PAINT BOOTH - TEST CELL - FINISHED JET BACKS OVER THE ROUTER ONTO THE TRANSFER LIFT"},
		],
		"strip_at": [3.0, 7.0, 2.0], "strip_size": [434, 280],
		"strip": [
			{"frame": 1, "text": "ALERT - CREWS ABOARD - SWAP ROBOT HAS PUT A PACK IN THE REAR JET - FUEL ARM UNCOUPLES", "at": [6.5, 6.5, 2.0]},
			{"frame": 6, "text": "GATE OPEN - THE DECK RUNS OUT INTO THE TUBE", "at": [-2.0, 7.0, 2.5]},
			{"frame": 11, "text": "DEFLECTOR UP - FRONT JET LIFTS AND CLIMBS OUT", "at": [-7.0, 7.0, 5.0]},
			{"frame": 12, "text": "LINE PULSES ONE CELL EAST - A FINISHED JET LEAVES THE TEST CELL OVER THE ROUTER", "at": [13.5, 9.5, 2.0]},
			{"frame": 17, "text": "REAR JET LIFTS AND CLIMBS OUT OF THE FLOOR", "at": [-7.0, 7.0, 6.0]},
			{"frame": 18, "text": "HANGAR OPEN - NEXT PAIR ROLLS OUT - THE NEW JET WAITS ON THE APRON", "at": [14.5, 3.5, 2.0]},
			{"frame": 21, "text": "NEW JET RIDES TAIL FIRST INTO THE HANGAR - STOWED - THE DOOR SHUTS BEHIND IT", "at": [14.5, 2.0, 2.0]},
			{"frame": 30, "text": "READY - JETS ON THEIR SPOTS - FUEL ARM AND POWER ON - PACK GOING IN", "at": [6.5, 6.5, 2.0]},
		],
	}


# ------------------------------------------------------------------ small helpers of this floor
## The kit calls each `cross` twice (once for the tube side, once for the hall side), so a plain mark() there prints
## its label twice in the legend. This adds a label only once per frame.
static func _mk(n: int, x: float, y: float, z: float, text: String) -> void:
	for l in _labels:
		if int(l.n) == n:
			return
	mark(n, x, y, z, text)


static func _deck_dx() -> float:
	return float(trk([[0.10, 0.0], [0.28, DXO], [0.57, DXO], [0.73, 0.0]]))


## A fuel arm riding on the deck plate (pit stop in the tube): base on the deck at z0, no floor pit.
static func deck_arm(S: Array, x: float, y: float, z0: float, yaw: float, ext: float, reach: float, hz: float) -> void:
	var pt := M.part(S, 1)
	bx(pt, x - 0.2, x + 0.2, y - 0.15, y + 0.15, z0, z0 + 0.25, STEEL_D)
	cz(pt, x, y, z0 + 0.25, z0 + 0.9, 0.25, FUELC, 8)
	var d := Vector3(cos(yaw), sin(yaw), 0.0)
	var sh := Vector3(x, y, z0 + 0.9)
	var el := sh + d * (0.25 * reach * (0.3 + 0.7 * ext)) + Vector3(0, 0, 1.0 - 0.2 * ext)
	var tip := Vector3(x, y, z0) + d * (reach * (0.25 + 0.75 * ext)) + Vector3(0, 0, lerpf(1.2, hz, ext))
	beam(pt, sh, el, 0.18, 0.2, WHITE)
	beam(pt, el, tip, 0.14, 0.16, WHITE)
	rod(pt, tip, tip + d * 0.08, 0.08, FUELC)
	ln(pt, sh, el, HAZ_K)
	ln(pt, el, tip, HAZ_K)
	ln(pt, Vector3(x + 0.2, y, z0 + 0.1), Vector3(x + 0.6, y, z0 + 0.02), FUELC)   # hose to the deck's fuel rail


## A Wyvern pose: standing (alt 0) unless lifting.
static func wy_pose(fold: float, thr: float, open: float, alt: float, gear: float, bay := 0.0) -> Dictionary:
	var a := WY.hover()
	a.alt = alt
	a.fold = fold
	a.thr = thr
	a.door = open
	a.fan = open
	a.noz = open
	a.gear = gear
	a.bay = bay
	a.ph = fposmod(PH * 8.0, 1.0)
	return a


## Draw a Wyvern; with thrust up and in the tube its jets are drawn (O2.air) and its wash glows on the deck.
static func wy(S: Array, a: Dictionary, x: float, y: float, z: float, yaw: float, crew := false) -> void:
	var hot := float(a.thr) > 0.4
	O2.air = hot
	plane(S, WY, a, x, y, z, yaw)
	O2.air = false
	if float(a.thr) > 0.05:
		jet_wash(M.part(S, 1), x, y, z, clampf(float(a.thr), 0.0, 1.0) * clampf(1.0 - float(a.alt) / 10.0, 0.0, 1.0) * (1.0 if hot else 0.35))
	if crew:   # pilot in the cockpit (Alert)
		var c := Vector2(x, y) + Vector2(cos(yaw), sin(yaw)) * (WY.COCKPIT.x / 4.0)
		fig(S, WY.PILOT, c.x, c.y, face_k(yaw), "crouch", z + float(a.alt) + 1.25)


# ------------------------------------------------------------------ central tube: deck, deflector, trolley, deck pair
static func _tube(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	for k in 3:   # water spray ring and lamps on the tube's far wall
		bx(pt, -13.3, -13.1, 2.0 + k * 3.5, 9.0 + k * 1.0, 8.0, 8.2, WATER)
	_mk(1, -8.0, 7.0, 9.0, "CENTRAL TUBE - THE DECK RUNS OUT AND THE JETS LIFT OFF - HOT GAS GOES UP THE TUBE")


static func _deck_cross(S: Array) -> void:
	var dx := _deck_dx()
	deck(S, YC, HW, 1.5 + dx, 10.5 + dx)
	var pt := M.part(S, 1)
	ln(pt, Vector3(1.8 + dx, YC, 2.03), Vector3(10.2 + dx, YC, 2.03), HAZ_K)     # trolley slot
	ln(pt, Vector3(1.8 + dx, YC + 0.05, 2.03), Vector3(10.2 + dx, YC + 0.05, 2.03), STEEL_L)
	# deck trolley: a shuttle in the centre slot holding the rear jet's nose gear
	var tx := float(trk([[0.41, XR - 1.25], [0.47, XF - 1.25], [0.60, XF - 1.25], [0.72, XR - 1.25]])) + dx
	bx(pt, tx - 0.3, tx + 0.3, YC - 0.12, YC + 0.12, 2.0, 2.2, YEL)
	haz(pt, Vector3(tx - 0.3, YC + 0.12, 2.1), Vector3(tx + 0.3, YC + 0.12, 2.1), 4, Vector3(0, 1, 0))
	rod(pt, Vector3(tx, YC, 2.2), Vector3(tx + 0.05, YC, 2.35), 0.07, STEEL_L)
	# water-cooled blast deflector: hinged at its east edge, lies flush in the deck, rams lift it toward the front jet
	var th := float(trk([[0.26, 0.0], [0.30, 1.3], [0.39, 1.3], [0.42, 0.0]]))
	var hx := 6.3 + dx
	var top := Vector2(hx - 0.6 * cos(th), 2.03 + 2.4 * sin(th))
	# face the camera (east / up): the old west-facing normal made the raised panel vanish
	var nl := Vector3(sin(th), 0.0, cos(th))
	if th > 0.05:   # well under the panel, and its thick steel edge on the south side
		pg(pt, [Vector3(hx - 0.6, YC - 1.1, 2.025), Vector3(hx, YC - 1.1, 2.025), Vector3(hx, YC + 1.1, 2.025), Vector3(hx - 0.6, YC + 1.1, 2.025)], Color8(24, 26, 28))
		pg(pt, [Vector3(hx, YC + 1.1, 2.03), Vector3(top.x, YC + 1.1, top.y), Vector3(top.x + 0.06 * sin(th), YC + 1.1, top.y - 0.25 * cos(th)), Vector3(hx + 0.06, YC + 1.1, 2.0)], STEEL_D, Vector3(0, 1, 0))
	pg(pt, [Vector3(hx, YC - 1.1, 2.03), Vector3(hx, YC + 1.1, 2.03), Vector3(top.x, YC + 1.1, top.y), Vector3(top.x, YC - 1.1, top.y)], STEEL_L, nl)
	for k in 5:   # water-cooling channels across the face
		var f := (k + 0.5) / 5.0
		var p := Vector2(hx, 2.04).lerp(top, f)
		ln(pt, Vector3(p.x + 0.01, YC - 1.05, p.y + 0.01), Vector3(p.x + 0.01, YC + 1.05, p.y + 0.01), WATER, nl)
	haz(pt, Vector3(top.x, YC - 1.1, top.y + 0.02), Vector3(top.x, YC + 1.1, top.y + 0.02), 8, nl)
	if th > 1.0 and PH > 0.29 and PH < 0.41:   # cooling water steams off the hot face while the front jet lifts
		for s in [-0.6, 0.0, 0.6]:
			glow(pt, Vector3(top.x - 0.1, YC + s, top.y + 0.3 + 0.2 * osc(16.0, s)), 0.55, Color(0.85, 0.9, 0.95, 0.35))
	if th > 0.1:
		var mid := Vector2(hx, 2.03).lerp(top, 0.55)
		for s in [-0.7, 0.7]:
			rod(pt, Vector3(hx + 0.35, YC + s, 2.0), Vector3(mid.x, YC + s, mid.y), 0.07, STEEL)   # lift rams
		rod(pt, Vector3(hx + 0.1, YC - 1.2, 2.0), Vector3(hx + 0.1, YC - 1.2, 2.3), 0.06, WATER)  # cooling water feed
	# deck pit-stop fuel arm, riding on the deck plate by the rear spot
	var ea := float(trk([[0.28, 0.0], [0.31, 1.0], [0.37, 1.0], [0.40, 0.0]]))
	deck_arm(S, 9.75 + dx, YC + 1.05, 2.0, atan2(-0.75, -1.0), ea, 1.25, 1.4)
	# the deck pair (Alert at PH 0; the next pair takes over this picture from PH 0.73 in the hangar cross)
	var fold := float(trk([[0.18, 1.0], [0.28, 0.0]]))
	if PH < 0.41:
		var alt := float(trk([[0.31, 0.0], [0.41, 22.0]]))
		var op := float(trk([[0.26, 0.0], [0.30, 1.0]]))
		var a := wy_pose(fold, float(trk([[0.27, 0.12], [0.31, 1.0]])), op, alt, float(trk([[0.33, 1.0], [0.36, 0.0]])))
		wy(S, a, XF + dx, YC, 2.0, PI, true)
	if PH < 0.58:
		var xr := float(trk([[0.41, XR], [0.47, XF]])) + dx
		var alt2 := float(trk([[0.50, 0.0], [0.58, 22.0]]))
		var op2 := float(trk([[0.45, 0.0], [0.49, 1.0]]))
		var b := wy_pose(fold, float(trk([[0.46, 0.12], [0.50, 1.0]])), op2, alt2, float(trk([[0.52, 1.0], [0.55, 0.0]])),
			0.5 * (1.0 - ss(0.0, 0.03, PH)))
		wy(S, b, xr, YC, 2.0, PI, true)


# ------------------------------------------------------------------ stubs filled in later passes
## A narrow self-driving airframe cart (fits between the Wyvern's main wheels and under its belly) on z metres.
static func cart(S: Array, x: float, y: float, z: float, yaw: float, up: float) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -3.0, 3.0, -0.8, 0.8, 0.1, 0.42, L.rp(YEL), Vector3(0.12, 0.12, 0.0))
	L.bx(pt, T2, -2.6, 2.6, -0.6, 0.6, 0.42 + 0.13 * up, 0.5 + 0.13 * up, L.rp(STEEL_D))   # lift pads
	for sx in [-1.0, 1.0]:
		L.cylz(pt, T2, sx * 2.0, 0.0, 0.42, 0.5 + 0.13 * up, 0.18, L.rp(HAZ_K), 6)        # lift jacks
		L.cylz(pt, T2, sx * 2.85, sx * 0.65, 0.42, 0.55, 0.07, L.rp(SCREEN), 5)           # lidar corners
	M.dline(pt, T2, Vector3(-3.0, 0.81, 0.3), Vector3(3.0, 0.81, 0.3), HAZ_K, Vector3(0, 1, 0))
	M.dline(pt, T2, Vector3(3.01, -0.8, 0.3), Vector3(3.01, 0.8, 0.3), HAZ_K, Vector3(1, 0, 0))


static func _lift_z() -> float:
	return float(trk([[0.66, 0.0], [0.72, 2.0], [0.94, 2.0], [0.99, 0.0]]))


## Floor height under a point of the transit route: the transfer lift, the deck at home or the hall floor.
static func _surf(p: Vector2) -> float:
	if absf(p.y - YC) < 1.2 and p.x >= 10.8:
		return _lift_z()
	if absf(p.y - YC) < 1.5 and p.x < 10.8 and PH > 0.7 and PH < 0.96:
		return 2.0
	return 0.0


## One cart of the next pair: where it is, which way it faces, whether its jet is on it and how high the jet rides.
##   lane: 0 = the front-spot jet (stowed deep in the hangar), 1 = the rear-spot jet (stowed by the door).
static func _cart_state(lane: int) -> Dictionary:
	var park := Vector2(XF + LIFT_X if lane == 0 else XR + LIFT_X, YC)
	var stow := Vector2(14.0, -7.0 if lane == 0 else -2.6)
	var home := Vector2(XF if lane == 0 else XR, YC)
	var t0 := 0.24 if lane == 0 else 0.28
	var p := park
	var yaw := PI
	var load := 0.0       # 0 empty .. 1 the jet on the pads
	if PH < t0 or PH >= 0.99:
		p = park
	elif PH < 0.40:
		var lanex := 15.35 if lane == 0 else 15.5
		var q := along([park, Vector2(lanex, 4.6), Vector2(lanex, stow.y), stow], float(trk([[t0, 0.0], [0.40, 1.0]], true)))
		p = q.p
		yaw = lerp_angle(PI, PI * 0.5, ss(t0, t0 + 0.03, PH))
	elif PH < 0.73:
		yaw = PI * 0.5
		load = ss(0.40, 0.42, PH)
		if lane == 1:
			p = Vector2(14.0, float(trk([[0.42, stow.y], [0.52, YC]])))
			yaw = lerp_angle(PI * 0.5, PI, ss(0.52, 0.54, PH))
			p.x = float(trk([[0.54, 14.0], [0.58, park.x]]))
		else:
			p = Vector2(14.0, float(trk([[0.44, stow.y], [0.56, 2.4], [0.57, 2.4], [0.61, YC]])))
			yaw = lerp_angle(PI * 0.5, PI, ss(0.61, 0.63, PH))
			p.x = float(trk([[0.63, 14.0], [0.66, park.x]]))
	elif PH < 0.87:
		load = 1.0 - ss(0.85, 0.87, PH)
		p = Vector2(float(trk([[0.73, park.x], [0.85, home.x]], true)), YC)
	else:
		p = Vector2(float(trk([[0.87, home.x], [0.94, park.x]], true)), YC)
	return {"p": p, "yaw": yaw, "load": load, "z": _surf(p)}


static func _hangar_cross(S: Array) -> void:
	for lane in 2:
		var st := _cart_state(lane)
		var p: Vector2 = st.p
		cart(S, p.x, p.y, float(st.z), float(st.yaw), float(st.load))
		var stow := Vector2(14.0, -7.0 if lane == 0 else -2.6)
		var bay := 0.5 * ss(0.88, 0.91, PH) if lane == 1 else 0.0
		var thr := 0.12 * ss(0.96, 1.0, PH)
		var crew := PH > 0.97
		if PH >= 0.40 and PH < 0.99:   # the next pair, from the lift-off of its cart to the deck
			var jz := float(st.z) + 0.55 * float(st.load) if PH < 0.87 else 2.0
			var jp := p if PH < 0.87 else Vector2(XF if lane == 0 else XR, YC)
			wy(S, wy_pose(1.0, thr, 0.0, 0.0, 1.0, bay), jp.x, jp.y, jz, float(st.yaw) if PH < 0.87 else PI, crew)
		if PH < 0.40 or PH >= (0.71 if lane == 1 else 0.75):    # stowed, cold, on its wheels (the replacements come up while the door is shut)
			wy(S, wy_pose(1.0, 0.0, 0.0, 0.0, 1.0), stow.x, stow.y, 0.0, PI * 0.5)
	_fin(S)
	_mk(14, 14.0, -4.5, 4.5, "HANGAR - 8 WYVERNS IN BAYS - OWN TWO-WAY LIFT TO THE STORE HANGAR BELOW - 16 MORE ON RACKS")
	_mk(16, 15.4, YC, 2.6, "TRANSFER LIFT - SCISSOR TABLE RAISES THE CARTS AND JETS TO DECK HEIGHT")
	_mk(15, 17.4, 4.4, 1.0, "AIRFRAME CARTS - DRIVE UNDER A STOWED JET - LIFT IT - CARRY IT TO ITS DECK SPOT")


static func _hangar_build(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	cabinet(pt, 12.2, 12.9, -8.6, -7.6, 1.6, Color8(80, 88, 96))      # ground power unit
	rod(pt, Vector3(12.9, -8.0, 0.8), Vector3(13.4, -7.0, 0.1), 0.04, HAZ_K)
	fuel_arm(S, 15.6, -5.0, PI, 0.0, 1.0, 1.4)                         # cold-service hydrant
	rack(pt, 15.3, 15.9, -8.8, -6.6, 2.6, [STEEL_L, OLIVE, RED], 4)


const PACK_N := 4
const PACK_L := 3.6
const PACK_R := 0.11
const SLOT := Vector2(9.95, 2.8)        # the rack stand that the runner fills and the loader empties each loop
const SWAP := Vector2(8.5, 5.15)        # swap robot column (deck side, under the rear jet's bay)


static func _pack_at(S: Array, x: float, y: float, z0: float, band: Color) -> void:
	pack(M.part(S, 1), M.sub(_T, w(Vector3(x, y, 0.0)), 0.0), PACK_N, PACK_L, PACK_R, band, z0)


## Weapons lift (Ford-class linear-motor lift) behind the north wall: brings a packed bay rack up from the stores floor.
static func _wlift(S: Array, _t: Dictionary) -> void:
	var z := float(trk([[0.04, -5.0], [0.16, 0.0], [0.30, 0.0], [0.40, -5.0]]))
	var pt := M.part(S, 1)
	for xx in [5.15, 6.85]:   # linear-motor guide columns
		bx(pt, xx - 0.06, xx + 0.06, -2.35, -2.2, 0.0, 4.4, STEEL_L)
		ln(pt, Vector3(xx, -2.19, 0.2), Vector3(xx, -2.19, 4.3), BLUE, Vector3(0, 1, 0))
	lift_platform(S, 5.1, 6.9, -2.3, -0.15, z)
	for yy in [-1.55, -0.95]:   # the fixed cradle the pack rests on (the runner drives in between)
		bx(pt, 5.45, 6.55, yy - 0.05, yy + 0.05, z, z + 0.55, YEL)
	if PH < 0.26 and z > -4.9:
		_pack_at(S, 6.0, -1.25, z + 0.55, RED)


## The runner cart: lift -> check station -> ready rack (drawn in the lift room's cross so it can drive through the door).
static func _runner_cross(S: Array) -> void:
	var rest := Vector2(5.7, 3.7)
	var p := rest
	var load := 0.0
	if PH >= 0.20 and PH < 0.25:
		p = along([rest, Vector2(6.0, 1.0), Vector2(6.0, -1.25)], ss(0.20, 0.25, PH)).p
	elif PH >= 0.25 and PH < 0.27:
		p = Vector2(6.0, -1.25)
		load = ss(0.25, 0.27, PH)
	elif PH >= 0.27 and PH < 0.36:
		p = along([Vector2(6.0, -1.25), Vector2(6.0, 2.4), Vector2(8.0, 2.4)], ss(0.27, 0.36, PH)).p
		load = 1.0
	elif PH >= 0.36 and PH < 0.48:
		p = Vector2(8.0, 2.4)
		load = 1.0
	elif PH >= 0.48 and PH < 0.53:
		p = along([Vector2(8.0, 2.4), Vector2(8.0, 3.6), Vector2(SLOT.x, 3.6), SLOT], ss(0.48, 0.53, PH)).p
		load = 1.0
	elif PH >= 0.53 and PH < 0.62:
		load = 1.0 - ss(0.53, 0.54, PH)
		p = along([SLOT, Vector2(SLOT.x, 3.6), rest], ss(0.54, 0.62, PH)).p
	amr(S, p.x, p.y, 0.0)
	if load > 0.0:
		_pack_at(S, p.x, p.y, 0.5 + 0.06 * load, RED)
	_mk(10, 6.0, -1.0, 4.0, "WEAPONS LIFT - LINEAR-MOTOR LIFT BRINGS PACKED BAY RACKS UP FROM THE MAGAZINE FLOOR")


## The pack loader cart and the swap robot that lifts a whole bay rack into the rear jet in one move (answer 10).
static func _loader(S: Array) -> void:
	var rest := Vector2(11.0, 3.95)
	var dock := Vector2(SWAP.x, 4.35)
	var p := rest
	var load := 0.0
	if PH < 0.02:
		p = dock
	elif PH < 0.09:
		p = along([dock, Vector2(9.6, 4.35), rest], ss(0.02, 0.09, PH)).p
	elif PH >= 0.60 and PH < 0.64:
		p = along([rest, Vector2(SLOT.x, 3.6), SLOT], ss(0.60, 0.64, PH)).p
	elif PH >= 0.64 and PH < 0.66:
		p = SLOT
		load = ss(0.64, 0.66, PH)
	elif PH >= 0.66 and PH < 0.76:
		p = along([SLOT, Vector2(SLOT.x, 3.6), Vector2(9.6, 4.35), dock], ss(0.66, 0.76, PH)).p
		load = 1.0
	elif PH >= 0.76:
		p = dock
		load = 1.0 if PH < 0.80 else 0.0
	amr(S, p.x, p.y, 0.0)
	var pt := M.part(S, 1)
	bx(pt, p.x - 0.15, p.x + 0.15, p.y + 0.12, p.y + 0.16, 0.42, 1.3, ORANGE)   # loader mast
	if load > 0.0:
		_pack_at(S, p.x, p.y, 0.5 + 0.06 * load, RED)
	# swap robot: a column with a carriage that climbs it and a telescopic boom that reaches under the jet
	var keys_y := [[0.76, 5.35], [0.79, 4.35], [0.82, 4.35], [0.86, 5.35], [0.88, 5.35], [0.93, YC], [0.97, YC], [1.03, 5.35]]
	var keys_z := [[0.76, 1.0], [0.79, 0.45], [0.82, 1.2], [0.86, 2.06], [0.93, 2.06], [0.96, 2.26], [0.99, 2.06], [1.03, 2.06], [1.08, 1.0]]
	var ty := float(trk(keys_y))
	var tz := float(trk(keys_z))
	bx(pt, SWAP.x - 0.16, SWAP.x + 0.16, SWAP.y - 0.14, SWAP.y + 0.14, 0.0, 3.0, ORANGE)
	bx(pt, SWAP.x - 0.3, SWAP.x + 0.3, SWAP.y - 0.3, SWAP.y + 0.3, 0.0, 0.3, STEEL_D)
	bx(pt, SWAP.x - 0.2, SWAP.x + 0.2, SWAP.y - 0.2, SWAP.y + 0.2, tz - 0.35, tz + 0.1, STEEL)      # carriage
	var y0 := minf(SWAP.y, ty)
	var y1 := maxf(SWAP.y, ty)
	bx(pt, SWAP.x - 0.07, SWAP.x + 0.07, y0, y1, tz - 0.22, tz - 0.1, YEL)                         # boom
	bx(pt, SWAP.x - 0.45, SWAP.x + 0.45, ty - 0.2, ty + 0.2, tz - 0.1, tz - 0.02, STEEL_L)          # fork plate
	if PH >= 0.80 and PH < 0.96:
		_pack_at(S, SWAP.x, ty, tz, RED)
	_mk(8, SWAP.x, SWAP.y, 3.2, "PACK SWAP ROBOT - LIFTS A WHOLE BAY RACK INTO THE JET IN ONE MOVE - ALSO RELOADS IN A PIT STOP")
	_mk(9, p.x, p.y, 1.6, "PACK LOADER CART - READY RACK TO THE SWAP ROBOT")


## Weapons prep: check station with two robots, ready store rack of packed loads, energy bank.
static func _prep(S: Array) -> void:
	var pt := M.part(S, 1)
	# check station: a yellow portal over the runner's stop, a robot each side, an inspector with the screen
	for xx in [7.45, 8.55]:
		for yy in [1.9, 2.9]:
			bx(pt, xx - 0.05, xx + 0.05, yy - 0.05, yy + 0.05, 0.0, 2.4, YEL)
		bx(pt, xx - 0.05, xx + 0.05, 1.9, 2.9, 2.3, 2.45, YEL)
	bx(pt, 7.45, 8.55, 2.35, 2.45, 2.3, 2.45, YEL)
	var busy := PH >= 0.36 and PH < 0.48
	var tip1 := robot2(pt, 8.0 + 0.15 * osc(5.0), 1.6, PI * 0.5, 1.6, osc(6.0) * 0.6 if busy else -0.8)
	var tip2 := robot2(pt, 8.0 - 0.15 * osc(5.0, 0.3), 3.2, -PI * 0.5, 1.6, osc(6.0, 0.5) * 0.6 if busy else -0.8, SCREEN)
	if busy:
		glow(pt, tip1, 0.5, Color(0.5, 0.9, 1.0, 0.35))
		glow(pt, tip2, 0.5, Color(0.5, 1.0, 0.7, 0.35))
	cabinet(pt, 6.75, 7.25, 1.45, 1.75, 1.8, Color8(80, 88, 96), Color8(110, 220, 120) if busy else SCREEN)
	fig(S, WORKER, 7.1, 2.05, 1, "act_0" if int(PH * 16.0) % 2 == 0 else "act_1")
	# ready store: 8 stands, two load types (red band strike, blue band air-to-air); SLOT cycles
	var bands := [RED, BLUE, RED, BLUE, BLUE, RED, RED]
	var i := 0
	for cx in [SLOT.x, SLOT.x + 1.0]:
		for cy in [0.85, 1.5, 2.15, 2.8]:
			for yy in [cy - 0.18, cy + 0.18]:
				bx(pt, cx - 0.4, cx + 0.4, yy - 0.03, yy + 0.03, 0.42, 0.56, YEL)
				for xx in [cx - 0.38, cx + 0.38]:
					bx(pt, xx - 0.02, xx + 0.02, yy - 0.02, yy + 0.02, 0.0, 0.42, YEL)
			var here := Vector2(cx, cy)
			if here.distance_to(SLOT) < 0.01:
				if PH >= 0.53 and PH < 0.65:
					_pack_at(S, cx, cy, 0.56, RED)
			else:
				_pack_at(S, cx, cy, 0.56, bands[i % bands.size()])
				i += 1
	# air wing energy bank (flywheel and battery cabinets on their own feed from the bunker grid)
	for k in 4:
		cabinet(pt, 9.4 + k * 0.52, 9.86 + k * 0.52, 0.1, 0.42, 2.3, Color8(70, 92, 110), Color8(120, 190, 240))
	rod(pt, Vector3(9.4, 0.25, 2.4), Vector3(11.5, 0.25, 2.4), 0.06, BLUE)
	_loader(S)
	_mk(12, 10.45, 1.8, 1.6, "READY STORE - PACKED LOADS FOR TWO FULL REARMS PER JET - RED BAND STRIKE - BLUE BAND AIR-TO-AIR")
	_mk(11, 8.0, 2.4, 2.8, "CHECK STATION - RUNNER CART BRINGS EACH PACK - TWO ROBOTS FUSE AND TEST IT - AN ARMOURER SIGNS IT OFF")
	_mk(13, 10.4, 0.25, 2.6, "AIR WING ENERGY BANK - FLYWHEEL AND BATTERY CABINETS COVER LIFT AND LAUNCH SURGES")


static func _xfer_cross(S: Array) -> void:
	var pt := M.part(S, 1)
	var zl := _lift_z()
	var zb := -2.6
	bx(pt, 10.85, 19.55, 5.95, 8.05, zb, zb + 0.3, GUN)                       # base frame in the pit floor
	var n := 4
	for i in n:   # scissor pairs: two crossed arms on each side
		var x0 := lerpf(11.1, 19.3, float(i) / n)
		var x1 := lerpf(11.1, 19.3, float(i + 1) / n) - 0.15
		for yy in [6.15, 7.85]:
			rod(pt, Vector3(x0, yy, zb + 0.3), Vector3(x1, yy, zl - 0.35), 0.09, YEL)
			rod(pt, Vector3(x1, yy, zb + 0.3), Vector3(x0, yy, zl - 0.35), 0.09, YEL)
		rod(pt, Vector3((x0 + x1) * 0.5, 6.2, zb + 0.3), Vector3((x0 + x1) * 0.5 + 0.2, 6.2, (zb + zl) * 0.5), 0.07, STEEL_L)
	bx(pt, 10.85, 19.55, 5.95, 8.05, zl - 0.35, zl, STEEL_D)
	haz(pt, Vector3(10.85, 8.05, zl - 0.17), Vector3(19.55, 8.05, zl - 0.17), 34, Vector3(0, 1, 0))
	haz(pt, Vector3(19.55, 5.95, zl - 0.17), Vector3(19.55, 8.05, zl - 0.17), 8, Vector3(1, 0, 0))
	for yy in [6.6, 7.4]:   # cart guide stripes
		ln(pt, Vector3(10.9, yy, zl + 0.01), Vector3(19.5, yy, zl + 0.01), PAINT_DIM)
	if zl > 0.3:   # end stop rises while the table is up
		bx(pt, 19.35, 19.5, 6.0, 8.0, zl, zl + 0.4, YEL)


# ------------------------------------------------------------------ automated build line (owner redesign 2026-12-08)
## Five robot cells; each airframe rides its own AGV NOSE SOUTH and the line moves EAST one cell per pulse.
## LINE TIMING (line phase _lp(), = PH on this floor)
##   0.34-0.44  PULSE: cells 1-4 roll one cell east (paint booth side shutters up 0.31-0.34, down 0.44-0.47)
##   0.44-0.34  work in every cell, local time u = _wu() 0..1
##   cell 1     kit lift down empty 0.45-0.51, up with the next AGV and section kit 0.53-0.61 (u 0.0-0.19);
##              jacks rise u 0.20-0.30; sections close up u 0.30-0.50; robots drill - fasten - seal u 0.34-0.95
##   cell 2     towers rise u 0.05-0.15; trackers align u 0.15-0.60; gantry lowers the wing set u 0.25-0.55;
##              robots fasten the roots u 0.58-0.90; wings fold u 0.92-0.98
##   cell 3     spine opens u 0.04-0.12; pod shuttle in u 0.15-0.28, lifts the engine pod in u 0.28-0.40, out
##              u 0.42-0.55; robots plug and test systems u 0.10-0.85; spine shuts u 0.86-0.93
##   cell 4     wings unfold u 0.04-0.12; two overhead paint robots u 0.15-0.70; cure lamps u 0.72-0.88; fold u 0.88-0.96
##   cell 5     unfold u 0.06-0.14, nacelles 0.16-0.40, bay doors 0.30-0.46, scan arch 0.42-0.78, fold 0.80-0.88,
##              gear down 0.88-0.93 (it rides out on its AGV with wheels down)
##   finished   0.29-0.36 backs out over the ROUTER onto the lowered transfer lift; 0.36-0.40 crabs west; 0.40-0.47
##              north onto the apron, waits beside the stowed pair rolling out; 0.60-0.62 west onto the door line;
##              0.62-0.69 tail first into the hangar's near spot; 0.69-0.71 kneels (Stowed). Hangar door shuts
##              0.69-0.75 (was 0.62-0.68). Its AGV goes down the hangar lift behind the shut door; the kit lift
##              in cell 1 brings each loop's fresh AGV up from the stores floor.
const LY := 11.6
const ST := [5.55, 9.65, 13.75, 17.85]     # the old station centres (kept for scripts that read them)
const NS := [4.95, 8.05, 11.15, 14.25, 17.35]
const NP := 3.1
const KIT := [4.45, 5.45, 10.55, 12.65]
const PRIMER := Color8(150, 162, 150)
const HOME := PI * 0.5                      # airframes on the line face +y (nose south)
static var LPH := -1.0                      # line clock override (the build loop runs several pulses per loop)
static var ROUTE_DECK := false              # router set to AUTO LAUNCH PREP (all Wyverns out)
static var NCUT: Array = []                  # fl-wyvern-10: hangar views only - hall north wall cut low at x NCUT[0]..NCUT[1]


static func _lp() -> float:
	return PH if LPH < 0.0 else LPH


static func _pulse() -> float:
	return ss(0.34, 0.44, _lp())


static func _wu() -> float:
	return clampf(fposmod(_lp() - 0.44, 1.0) / 0.9, 0.0, 1.0)


static func _kit_z() -> float:
	return float(trk([[0.44, 0.0], [0.45, 0.0], [0.51, -4.4], [0.53, -4.4], [0.61, 0.0]], false, _lp()))


## A track along y at x (floor robots ride it).
static func _ytrack(S: Array, x: float, y0: float, y1: float) -> void:
	var gm := M.part(S, -1)
	pg(gm, [Vector3(x - 0.12, y0, 0.0), Vector3(x + 0.12, y0, 0.0), Vector3(x + 0.12, y1, 0.0), Vector3(x - 0.12, y1, 0.0)], HAZ_K)
	ln(gm, Vector3(x - 0.06, y0, 0.01), Vector3(x - 0.06, y1, 0.01), STEEL_L)
	ln(gm, Vector3(x + 0.06, y0, 0.01), Vector3(x + 0.06, y1, 0.01), STEEL_L)


## Fuselage built from three primer sections along y (nose +y) on z (the AGV deck); sp opens the joints, sk greys
## the skin as panels go on.
static func _fuselage(S: Array, x: float, y: float, z: float, sp: float, sk: float) -> void:
	var pt := M.part(S, 1)
	var col := PRIMER.lerp(Color8(118, 126, 122), sk)
	var zc := z + 1.15
	for k in 3:
		var y0 := y - 2.0 + k * 1.3 + (k - 1) * sp
		for s in [-1.0, 1.0]:   # jig cradle posts on the AGV
			bx(pt, x + s * 0.22 - 0.04, x + s * 0.22 + 0.04, y0 + 0.6, y0 + 0.7, z, zc - 0.3, YEL)
		rod(pt, Vector3(x, y0 + 0.04, zc), Vector3(x, y0 + 1.24, zc), 0.85 if k < 2 else 0.75, col)
		rod(pt, Vector3(x, y0 + 1.21, zc), Vector3(x, y0 + 1.27, zc), 0.9, STEEL_D)     # frame ring
	var yn := y + 1.9 + sp
	rod(pt, Vector3(x, yn - 0.05, zc - 0.05), Vector3(x, yn + 0.12, zc - 0.15), 0.5, col)   # nose cone
	bx(pt, x - 0.05, x + 0.05, y - 2.0 - sp, y - 1.35 - sp, zc + 0.6, zc + 2.0, col)        # fin
	if sk > 0.05 and sk < 0.98:   # sealant bead line along the joints
		ln(pt, Vector3(x + 0.11, y - 0.7, zc + 0.9), Vector3(x + 0.11, y - 0.7 + 1.3 * sk, zc + 0.9), Color8(200, 120, 60))


static func _floor_track(S: Array, x0: float, x1: float, y: float) -> void:
	var gm := M.part(S, -1)
	pg(gm, [Vector3(x0, y - 0.12, 0.0), Vector3(x1, y - 0.12, 0.0), Vector3(x1, y + 0.12, 0.0), Vector3(x0, y + 0.12, 0.0)], HAZ_K)
	ln(gm, Vector3(x0, y - 0.06, 0.01), Vector3(x1, y - 0.06, 0.01), STEEL_L)
	ln(gm, Vector3(x0, y + 0.06, 0.01), Vector3(x1, y + 0.06, 0.01), STEEL_L)


## A robot riding a floor track: a carriage under the base, the arm working at `bend`, sparks while it bites.
static func _track_robot(S: Array, x: float, y: float, yaw: float, bend: float, tool := STEEL_L) -> void:
	var pt := M.part(S, 1)
	bx(pt, x - 0.2, x + 0.2, y - 0.16, y + 0.16, 0.0, 0.15, STEEL_D)
	var tip := robot2(pt, x, y, yaw, 1.7, bend, tool)
	if bend > 0.25:
		glow(pt, tip, 0.45, Color(1.0, 0.9, 0.5, 0.5))


## The kit's airframe AGV on z metres (it rides the kit lift and the transfer lift).
static func _agv(S: Array, x: float, y: float, yaw: float, z := 0.0) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, z)), yaw)
	L.bx(pt, T2, -3.0, 3.0, -1.3, 1.3, 0.12, 0.5, L.rp(YEL), Vector3(0.12, 0.12, 0.0))
	L.bx(pt, T2, -2.7, 2.7, -1.0, 1.0, 0.5, 0.55, L.rp(STEEL_D))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			L.cylz(pt, T2, sx * 2.75, sy * 1.05, 0.5, 0.68, 0.12, L.rp(HAZ_K), 6)
	M.dline(pt, T2, Vector3(-3.0, 1.31, 0.32), Vector3(3.0, 1.31, 0.32), HAZ_K, Vector3(0, 1, 0))
	M.dline(pt, T2, Vector3(3.01, -1.3, 0.32), Vector3(3.01, 1.3, 0.32), HAZ_K, Vector3(1, 0, 0))


## One airframe on its AGV at x in cell state c (0..4) at work time u.
static func _airframe(S: Array, c: int, u: float, x: float, z := 0.0) -> void:
	_agv(S, x, LY, HOME, z)
	var zj := z + 0.55
	match c:
		0:
			_fuselage(S, x, LY, zj, 0.45 * (1.0 - ss(0.30, 0.50, u)), ss(0.34, 0.95, u))
		1:
			if u < 0.55:
				_fuselage(S, x, LY, zj, 0.0, 1.0)
			else:
				wy(S, wy_pose(ss(0.92, 0.98, u), 0.0, 0.0, 0.0, 0.0), x, LY, zj, HOME)
		2:
			var op := ss(0.04, 0.12, u) * (1.0 - ss(0.86, 0.93, u))
			var a := wy_pose(1.0, 0.0, op, 0.0, 0.0)
			a.fan = 0.0
			wy(S, a, x, LY, zj, HOME)
		3:
			wy(S, wy_pose(1.0 - ss(0.04, 0.12, u) + ss(0.88, 0.96, u), 0.0, 0.0, 0.0, 0.0), x, LY, zj, HOME)
		4:
			var t := wy_pose(1.0 - ss(0.06, 0.14, u) + ss(0.80, 0.88, u), 0.0, 0.0, 0.0, ss(0.88, 0.93, u),
				0.5 * (ss(0.30, 0.36, u) - ss(0.40, 0.46, u)))
			var nt := ss(0.16, 0.26, u) - ss(0.30, 0.40, u)
			t.nac = [nt, nt]
			wy(S, t, x, LY, zj, HOME)


## The line: cell machines, then every airframe (pulse or work).
static func _line(S: Array) -> void:
	var lp := _lp()
	var u := _wu()
	_cell1(S, u)
	_cell2(S, u)
	_cell3(S, u)
	_cell4(S, u)
	_cell5(S, u)
	_router(S)
	_control(S)
	if lp >= 0.34 and lp < 0.44:
		for c in 4:
			var xm: float = NS[c] + NP * _pulse()
			_airframe(S, c, 1.0, xm)
	else:
		for c in 5:
			if c == 0 and _kit_z() < -0.05:
				continue                                      # cell 1 kit is down the kit lift (drawn in its pit)
			if c == 4 and lp >= 0.29 and lp < 0.44:
				continue                                      # the finished jet has left on the router
			_airframe(S, c, u, NS[c], _kit_z() if c == 0 else 0.0)


## Kit lift (pit under cell 1): the platform and, while it is down, the fresh AGV with its section kit.
static func _kit_cross(S: Array) -> void:
	var z := _kit_z()
	if z < -0.05:
		_kit_plate(S, z)
		if _lp() >= 0.51:
			_airframe(S, 0, 0.0, NS[0], z)


static func _kit_plate(S: Array, z: float) -> void:
	var pt := M.part(S, 1)
	bx(pt, KIT[0] + 0.03, KIT[1] - 0.03, KIT[2] + 0.03, KIT[3] - 0.03, z - 0.3, z, STEEL_D)
	haz(pt, Vector3(KIT[0] + 0.03, KIT[3] - 0.03, z - 0.15), Vector3(KIT[1] - 0.03, KIT[3] - 0.03, z - 0.15), 6, Vector3(0, 1, 0))
	if z < -0.05:
		for xx in [KIT[0] + 0.12, KIT[1] - 0.12]:   # screw jacks under the platform
			rod(pt, Vector3(xx, (KIT[2] + KIT[3]) * 0.5, -4.6), Vector3(xx, (KIT[2] + KIT[3]) * 0.5, z - 0.3), 0.12, STEEL_L)


## CELL 1 FRAME AND SKIN: kit lift in the floor, alignment jacks, four robots on floor tracks.
static func _cell1(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var c: float = NS[0]
	if _kit_z() >= -0.05:
		_kit_plate(S, _kit_z())
	var jk := ss(0.20, 0.30, u) * (1.0 - ss(0.95, 1.0, u))
	for k in 3:   # alignment jacks: towers each side, arms reach in under the sections
		var yy := LY - 1.4 + k * 1.3
		for s in [-1.0, 1.0]:
			bx(pt, c + s * 0.55 - 0.07, c + s * 0.55 + 0.07, yy - 0.07, yy + 0.07, 0.0, 2.2, YEL)
			bx(pt, minf(c + s * 0.55, c + s * (0.55 - 0.28 * jk)), maxf(c + s * 0.55, c + s * (0.55 - 0.28 * jk)), yy - 0.04, yy + 0.04, 1.3, 1.42, STEEL_L)
			cz(pt, c + s * 0.55, yy, 2.2, 2.3, 0.06, Color8(110, 220, 120) if jk > 0.9 else Color8(230, 170, 60), 6)
	var work := u > 0.34 and u < 0.95
	for s in [-1.0, 1.0]:
		var tx: float = c + s * 1.08
		_ytrack(S, tx, 9.75, 13.45)
		for k in 2:
			var ry: float = LY - 0.9 + k * 1.7 + (0.45 * osc(2.0, k * 0.5 + s * 0.2) if work else 0.0)
			_track_robot(S, tx, ry, PI if s > 0.0 else 0.0, 0.8 * osc(8.0, k * 0.3 + s) if work else -0.6, YEL if k == 0 else STEEL_L)
	_mk(18, c, LY + 1.0, 3.6, "CELL 1 FRAME AND SKIN - KIT LIFT BRINGS AGV AND SECTIONS - JACKS ALIGN - ROBOTS DRILL FASTEN SEAL")


## CELL 2 WING AND NACELLE MATE: a gantry lifts the wing set out of a floor hatch and lowers the wing set (wings with their lift nacelles) onto four jacking
## towers, two laser trackers measure it into line, two robots fasten the roots.
static func _cell2(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var c: float = NS[1]
	var yw := LY - 0.25
	# gantry: four posts at the cell corners, rails along y, a bridge along x that travels from the wing lift hatch in
	# the aisle (y 9.1) to the wing line; the wing set comes up the hatch from the stores floor each loop
	for s in [-1.0, 1.0]:
		for py in [8.95, 13.65]:
			bx(pt, c + s * 1.5 - 0.07, c + s * 1.5 + 0.07, py - 0.07, py + 0.07, 0.0, 5.9, YEL)
		bx(pt, c + s * 1.5 - 0.09, c + s * 1.5 + 0.09, 8.95, 13.65, 5.9, 6.15, YEL)
	var yb := float(trk([[0.10, 9.1], [0.15, 9.1], [0.25, yw], [0.70, yw], [0.85, 9.1]], false, u))
	var zh := float(trk([[0.0, 4.6], [0.06, 4.6], [0.09, 1.35], [0.10, 1.35], [0.15, 4.6], [0.25, 4.6], [0.55, 2.05], [0.60, 2.05], [0.70, 4.6]], false, u))
	var zl := float(trk([[0.02, -0.3], [0.08, 1.25]], false, u))       # wing set rising out of the hatch
	bx(pt, c - 1.58, c + 1.58, yb - 0.1, yb + 0.1, 5.75, 6.05, YEL)
	haz(pt, Vector3(c - 1.58, yb + 0.1, 5.9), Vector3(c + 1.58, yb + 0.1, 5.9), 10, Vector3(0, 1, 0))
	bx(pt, c - 0.25, c + 0.25, yb - 0.18, yb + 0.18, 5.45, 5.75, STEEL_D)              # hoist trolley
	for s in [-0.12, 0.12]:
		ln(pt, Vector3(c + s, yb, 5.45), Vector3(c + s, yb, zh + 0.5), STEEL_L)
	bx(pt, c - 1.2, c + 1.2, yb - 0.05, yb + 0.05, zh + 0.45, zh + 0.55, STEEL)      # spreader bar
	for s in [-1.0, 1.0]:
		ln(pt, Vector3(c + s * 1.15, yb, zh + 0.45), Vector3(c + s * 1.15, yb, zh + 0.15), STEEL_L)
	var hop := ss(0.0, 0.03, u) * (1.0 - ss(0.12, 0.16, u))
	var gm := M.part(S, -1)
	pg(gm, [Vector3(c - 1.45, 8.88, 0.0), Vector3(c + 1.45, 8.88, 0.0), Vector3(c + 1.45, 9.32, 0.0), Vector3(c - 1.45, 9.32, 0.0)], HAZ_K)
	pg(gm, [Vector3(c - 1.38 * hop, 8.92, 0.005), Vector3(c + 1.38 * hop, 8.92, 0.005), Vector3(c + 1.38 * hop, 9.28, 0.005), Vector3(c - 1.38 * hop, 9.28, 0.005)], Color8(14, 15, 17))
	var wz := zl if u < 0.09 else zh
	var wyy := 9.1 if u < 0.09 else yb
	if u < 0.55 and wz > 0.0:   # the wing set (it becomes part of the jet when it is mated)
		bx(pt, c - 1.37, c + 1.37, wyy - 0.42, wyy + 0.42, wz - 0.05, wz + 0.15, PRIMER)
		bx(pt, c - 0.3, c + 0.3, wyy - 0.42, wyy + 0.42, wz - 0.06, wz + 0.16, Color8(120, 130, 124))
		for s in [-1.0, 1.0]:   # lift nacelles on the tips
			cz(pt, c + s * 1.3, wyy, maxf(wz - 0.6, 0.0), wz + 0.5, 0.38, Color8(118, 126, 122), 8)
	# four jacking towers rise under the wing roots and tips
	var tw := ss(0.05, 0.15, u) * (1.0 - ss(0.90, 0.95, u))
	for xo in [-1.05, -0.55, 0.55, 1.05]:
		var tz := lerpf(0.6, 1.95, tw)
		bx(pt, c + xo - 0.1, c + xo + 0.1, yw - 0.1, yw + 0.1, 0.0, 0.6, Color8(80, 88, 96))
		bx(pt, c + xo - 0.06, c + xo + 0.06, yw - 0.06, yw + 0.06, 0.6, tz, YEL)
		bx(pt, c + xo - 0.12, c + xo + 0.12, yw - 0.12, yw + 0.12, tz, tz + 0.06, STEEL_L)
	# laser trackers on tripods at two corners, beams to the wing-tip targets while aligning
	var aim := u > 0.15 and u < 0.60
	for tp in [Vector2(c - 1.35, 13.4), Vector2(c + 1.35, 9.8)]:
		for k in 3:
			var an := TAU * k / 3.0
			rod(pt, Vector3(tp.x + 0.15 * cos(an), tp.y + 0.15 * sin(an), 0.0), Vector3(tp.x, tp.y, 1.4), 0.03, STEEL_L)
		cz(pt, tp.x, tp.y, 1.4, 1.7, 0.09, Color8(220, 225, 230), 8)
		if aim:
			for s in [-1.0, 1.0]:
				var tg := Vector3(c + s * 1.3, yw, zh + 0.1)
				ln(pt, Vector3(tp.x, tp.y, 1.6), tg, Color8(255, 70, 60))
				glow(pt, tg, 0.12, Color(1.0, 0.3, 0.25, 0.6))
	# root fastening robots on short floor tracks in front of the wing
	var fas := u > 0.58 and u < 0.90
	for s in [-1.0, 1.0]:
		_floor_track(S, c + s * 0.7, c + s * 1.4, yw + 0.95)
		_track_robot(S, c + s * (1.05 + 0.25 * osc(2.0, s * 0.25)), yw + 0.95, -PI * 0.5, 0.7 * osc(8.0, s) if fas else -0.6, YEL)
	_mk(19, c, yw, 6.2, "CELL 2 WING AND NACELLE MATE - WINGS UP A FLOOR HATCH - GANTRY - JACK TOWERS AND LASER TRACKERS ALIGN")


## CELL 3 SYSTEMS AND ENGINE POD: the spine bay opens; a monorail hoist takes the engine pod off its floor hatch and
## lowers it into the bay; two robots on floor tracks plug and torque the systems; a test rack runs the checks.
static func _cell3(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var c: float = NS[2]
	var ys := LY - 0.4
	for py in [9.0, 12.7]:   # two portals carry the monorail along y over the jet's spine
		for s in [-1.0, 1.0]:
			bx(pt, c + s * 1.0 - 0.07, c + s * 1.0 + 0.07, py - 0.07, py + 0.07, 0.0, 6.0, YEL)
		bx(pt, c - 1.07, c + 1.07, py - 0.08, py + 0.08, 6.0, 6.25, YEL)
	bx(pt, c - 0.08, c + 0.08, 8.9, 12.8, 5.85, 6.0, STEEL_D)
	var yt := float(trk([[0.16, 9.1], [0.28, ys], [0.48, ys], [0.60, 9.1]], false, u))
	var zh := float(trk([[0.0, 4.8], [0.10, 4.8], [0.13, 1.3], [0.15, 1.3], [0.20, 4.8], [0.28, 4.8], [0.40, 2.6], [0.42, 2.6], [0.48, 4.8]], false, u))
	bx(pt, c - 0.18, c + 0.18, yt - 0.22, yt + 0.22, 5.55, 5.85, ORANGE)            # hoist trolley
	ln(pt, Vector3(c, yt, 5.55), Vector3(c, yt, zh + 0.5), STEEL_L)
	bx(pt, c - 0.2, c + 0.2, yt - 0.05, yt + 0.05, zh + 0.45, zh + 0.55, STEEL)
	# engine pod: rises on its hatch lift 0.04-0.10, rides the hook, goes into the open spine bay at 0.40
	var zp := float(trk([[0.04, -0.4], [0.10, 0.9]], false, u)) if u < 0.14 else zh - 0.35
	var yp := 9.1 if u < 0.14 else yt
	if zp > -0.2 and u < 0.40:
		rod(pt, Vector3(c, yp - 0.55, maxf(zp, 0.0) + 0.4), Vector3(c, yp + 0.55, maxf(zp, 0.0) + 0.4), 0.42, OLIVE_D)
		rod(pt, Vector3(c, yp - 0.62, maxf(zp, 0.0) + 0.4), Vector3(c, yp - 0.55, maxf(zp, 0.0) + 0.4), 0.3, STEEL_D)
	var hop := ss(0.0, 0.04, u) * (1.0 - ss(0.16, 0.20, u))
	var gm := M.part(S, -1)
	pg(gm, [Vector3(c - 0.4, 8.85, 0.0), Vector3(c + 0.4, 8.85, 0.0), Vector3(c + 0.4, 9.35, 0.0), Vector3(c - 0.4, 9.35, 0.0)], HAZ_K)
	pg(gm, [Vector3(c - 0.35 * hop, 8.9, 0.005), Vector3(c + 0.35 * hop, 8.9, 0.005), Vector3(c + 0.35 * hop, 9.3, 0.005), Vector3(c - 0.35 * hop, 9.3, 0.005)], Color8(14, 15, 17))
	if u > 0.40 and u < 0.47:   # the pod seating: a spark of the bolting head in the bay
		glow(pt, Vector3(c, ys, 2.6), 0.4, Color(1.0, 0.85, 0.5, 0.5))
	# systems robots on floor tracks both sides, plug and torque harnesses through the open panels
	var work := u > 0.10 and u < 0.85
	for s in [-1.0, 1.0]:
		_ytrack(S, c + s * 1.15, 9.9, 13.3)
		for k in 2:
			var ry: float = LY - 0.8 + k * 1.5 + (0.35 * osc(2.0, k * 0.4 + s * 0.1) if work else 0.0)
			_track_robot(S, c + s * 1.15, ry, PI if s > 0.0 else 0.0, 0.7 * osc(6.0, k * 0.5 + s) if work else -0.6, SCREEN if k == 0 else STEEL_L)
	# systems test rack with its umbilical into the jet
	cabinet(pt, c + 0.9, c + 1.45, 13.4, 13.75, 1.7, Color8(80, 88, 96), Color8(110, 220, 120) if work else SCREEN)
	if u > 0.12 and u < 0.88:
		rod(pt, Vector3(c + 1.0, 13.45, 1.2), Vector3(c + 0.25, LY + 0.6, 1.6), 0.03, HAZ_K)
	_mk(20, c, ys, 6.6, "CELL 3 SYSTEMS AND ENGINE POD - MONORAIL LOWERS THE POD INTO THE SPINE - ROBOTS PLUG AND TEST")


## CELL 4 PAINT AND CURE BOOTH: a closed booth (steel back walls, glass front, roll-up side shutters that rise for the
## pulse); two paint robots ride roof rails along x with telescopic spray masts, two floor robots do the nose and tail;
## infra-red cure lamps bake the coat; extract ducts on the roof.
static func _cell4(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var c: float = NS[3]
	var x0 := c - 1.55
	var x1 := c + 1.55
	var y0 := 9.45
	var y1 := 13.75
	var hh := 5.6
	var lp := _lp()
	var up := ss(0.31, 0.34, lp) * (1.0 - ss(0.44, 0.47, lp))      # side shutters rolled up for the pulse
	for p in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x0, y1), Vector2(x1, y1)]:
		bx(pt, p.x - 0.07, p.x + 0.07, p.y - 0.07, p.y + 0.07, 0.0, hh + 0.3, Color8(200, 205, 210))
	bx(pt, x0 + 0.05, x1 - 0.05, y0 - 0.04, y0 + 0.04, 0.0, hh, Color8(150, 158, 164))   # back wall
	var zs := lerpf(0.0, hh - 0.6, up)                                                                   # shutter bottoms
	bx(pt, x0 - 0.04, x0 + 0.04, y0 + 0.05, y1 - 0.05, zs, hh, Color8(150, 158, 164))                     # west shutter
	for xx in [x0, x1]:
		bx(pt, xx - 0.12, xx + 0.12, y0 + 0.05, y1 - 0.05, hh - 0.6, hh, Color8(110, 116, 122))         # shutter drums
	# glass east shutter and glass front: faint panes with mullions so the jet shows through
	var gl := Color(0.6, 0.8, 0.9, 0.16)
	pg(pt, [Vector3(x1, y0, zs), Vector3(x1, y1, zs), Vector3(x1, y1, hh - 0.6), Vector3(x1, y0, hh - 0.6)], gl, Vector3(1, 0, 0))
	pg(pt, [Vector3(x0, y1, 0.0), Vector3(x1, y1, 0.0), Vector3(x1, y1, hh), Vector3(x0, y1, hh)], gl, Vector3(0, 1, 0))
	for k in 5:
		var yy := lerpf(y0, y1, k / 4.0)
		ln(pt, Vector3(x1 + 0.01, yy, zs), Vector3(x1 + 0.01, yy, hh - 0.6), Color8(200, 205, 210), Vector3(1, 0, 0))
		var xx := lerpf(x0, x1, k / 4.0)
		ln(pt, Vector3(xx, y1 + 0.01, 0.0), Vector3(xx, y1 + 0.01, hh), Color8(200, 205, 210), Vector3(0, 1, 0))
	ln(pt, Vector3(x1 + 0.01, y0, zs), Vector3(x1 + 0.01, y1, zs), HAZ_K, Vector3(1, 0, 0))
	ln(pt, Vector3(x0, y1 + 0.01, 1.1), Vector3(x1, y1 + 0.01, 1.1), Color8(200, 205, 210), Vector3(0, 1, 0))
	# roof: rails along x, cure lamp bars, extract ducts
	var cure := u > 0.72 and u < 0.88
	for ry in [10.5, 12.7]:
		bx(pt, x0, x1, ry - 0.06, ry + 0.06, hh - 0.1, hh + 0.05, STEEL_D)
	for k in 4:
		var lx := lerpf(x0 + 0.4, x1 - 0.4, k / 3.0)
		bx(pt, lx - 0.05, lx + 0.05, y0 + 0.3, y1 - 0.3, hh - 0.25, hh - 0.12, Color8(250, 140, 60) if cure else Color8(90, 70, 60))
		if cure:
			glow(pt, Vector3(lx, LY, hh - 0.6), 0.9, Color(1.0, 0.45, 0.15, 0.22))
	for dx in [-0.8, 0.8]:
		bx(pt, c + dx - 0.25, c + dx + 0.25, y0 + 0.3, y0 + 0.8, hh + 0.05, hh + 0.65, Color8(120, 126, 132))
	# two roof paint robots: carriage on the rail, telescopic mast, spray head
	var paint := u > 0.15 and u < 0.70
	for k in 2:
		var ry: float = [10.5, 12.7][k]
		var mx := c + (1.15 * osc(3.0, k * 0.5) if paint else (-1.2 if k == 0 else 1.2))
		var mz := 2.4 + 0.8 * osc(5.0, k * 0.3) if paint else 4.2
		bx(pt, mx - 0.18, mx + 0.18, ry - 0.15, ry + 0.15, hh - 0.35, hh - 0.1, ORANGE)
		bx(pt, mx - 0.05, mx + 0.05, ry - 0.05, ry + 0.05, mz, hh - 0.35, STEEL_L)
		bx(pt, mx - 0.1, mx + 0.1, ry - 0.1, ry + 0.1, mz - 0.25, mz, ORANGE)
		if paint:
			glow(pt, Vector3(mx, ry + (0.35 if k == 0 else -0.35), mz - 0.6), 0.7, Color(0.62, 0.68, 0.64, 0.35))
	for p in [Vector2(x0 + 0.3, y1 - 0.35), Vector2(x1 - 0.3, y0 + 0.35)]:   # floor robots: nose and tail
		var tip := robot2(pt, p.x, p.y, -PI * 0.5 if p.y > LY else PI * 0.5, 1.3, 0.6 * osc(7.0, p.x) if paint else -0.7, ORANGE)
		if paint:
			glow(pt, tip, 0.4, Color(0.62, 0.68, 0.64, 0.35))
	_mk(21, c, LY, hh + 0.8, "CELL 4 PAINT AND CURE BOOTH - ROOF ROBOTS SPRAY - INFRA-RED LAMPS CURE - SHUTTERS RISE FOR THE PULSE")


## CELL 5 AUTOMATED TEST: light-curtain fence, a scan arch that rides floor rails over the jet, a power and hydraulic
## test rack on an umbilical; wings fold and unfold, nacelles tilt, bay doors cycle, gear comes down.
static func _cell5(S: Array, u: float) -> void:
	var pt := M.part(S, 1)
	var c: float = NS[4]
	var x0 := c - 1.5
	var x1 := c + 1.5
	var lp := _lp()
	# scan arch on two floor rails along y
	for xx in [x0 + 0.05, x1 - 0.05]:
		_ytrack(S, xx, 9.6, 13.6)
	var ya := float(trk([[0.42, 9.8], [0.60, 13.4], [0.78, 9.8]], false, u))
	for xx in [x0 + 0.05, x1 - 0.05]:
		bx(pt, xx - 0.1, xx + 0.1, ya - 0.15, ya + 0.15, 0.0, 0.3, STEEL_D)
		bx(pt, xx - 0.06, xx + 0.06, ya - 0.06, ya + 0.06, 0.3, 4.9, Color8(200, 205, 210))
	bx(pt, x0, x1, ya - 0.12, ya + 0.12, 4.9, 5.3, Color8(200, 205, 210))
	var scan := u > 0.42 and u < 0.78
	for k in 6:
		var sx := lerpf(x0 + 0.3, x1 - 0.3, k / 5.0)
		cz(pt, sx, ya, 4.75, 4.9, 0.06, Color8(120, 200, 255) if scan else Color8(70, 80, 90), 6)
	if scan:
		ln(pt, Vector3(x0 + 0.1, ya, 0.05), Vector3(x1 - 0.1, ya, 0.05), Color8(120, 200, 255))
		glow(pt, Vector3(c, ya, 2.6), 1.1, Color(0.45, 0.75, 1.0, 0.18))
	# light-curtain fence: emitter posts at the corners, faint beams on the south and east sides
	var mute := lp >= 0.28 and lp < 0.37      # muted while the finished jet backs out over the router
	for p in [Vector2(x0, 13.7), Vector2(x1, 13.7), Vector2(x1, 9.5), Vector2(x0, 9.5)]:
		bx(pt, p.x - 0.05, p.x + 0.05, p.y - 0.05, p.y + 0.05, 0.0, 1.9, YEL)
		bx(pt, p.x - 0.03, p.x + 0.03, p.y - 0.03, p.y + 0.03, 0.2, 1.8, Color8(200, 60, 50))
	for k in 4:
		var z := 0.4 + k * 0.42
		ln(pt, Vector3(x0, 13.7, z), Vector3(x1, 13.7, z), Color(1.0, 0.3, 0.25, 0.35), Vector3(0, 1, 0))
		ln(pt, Vector3(x1, 9.5, z), Vector3(x1, 13.7, z), Color(1.0, 0.3, 0.25, 0.35), Vector3(1, 0, 0))
		if not mute:
			ln(pt, Vector3(x0, 9.5, z), Vector3(x1, 9.5, z), Color(1.0, 0.3, 0.25, 0.35), Vector3(0, 1, 0))
	# status tower: green = test passed and released, amber = testing, red = muted for the exit move
	var st := Color8(240, 70, 60) if mute else (Color8(110, 230, 120) if u > 0.93 else Color8(245, 175, 50))
	cz(pt, x1 + 0.12, 9.42, 0.0, 2.4, 0.04, STEEL_D, 6)
	cz(pt, x1 + 0.12, 9.42, 2.4, 2.8, 0.09, st, 8)
	glow(pt, Vector3(x1 + 0.12, 9.42, 2.6), 0.2, Color(st.r, st.g, st.b, 0.5))
	# power and hydraulic test rack with its umbilical
	cabinet(pt, x1 - 0.65, x1 - 0.1, 13.3, 13.65, 1.6, Color8(80, 88, 96), Color8(110, 220, 120) if u > 0.1 and u < 0.9 else SCREEN)
	if u > 0.08 and u < 0.9:
		rod(pt, Vector3(x1 - 0.4, 13.3, 1.0), Vector3(c + 0.2, LY + 1.0, 1.4), 0.04, HAZ_K)
	_mk(22, c, LY + 0.6, 5.8, "CELL 5 AUTOMATED TEST - SCAN ARCH - WINGS - NACELLES - BAY DOORS AND GEAR CYCLED - LIGHT CURTAINS")


## LINE CONTROL ROOM: a glass room at the line's east end, two supervisors at the screens (people supervise, robots
## build); a status tower on every cell boundary.
static func _control(S: Array) -> void:
	var pt := M.part(S, 1)
	booth(pt, 19.05, 19.95, 10.0, 13.6, Vector3(-1, 0, 0))
	fig(S, WORKER, 19.5, 11.2, 5, "act_%d" % (int(PH * 16.0) % 2))
	fig(S, WORKER, 19.5, 12.6, 5, "idle")
	var lp := _lp()
	for k in 4:
		var bxp: float = (NS[k] + NS[k + 1]) * 0.5
		var col := Color8(245, 175, 50) if (lp >= 0.33 and lp < 0.45) else Color8(110, 230, 120)
		cz(pt, bxp, 9.45, 0.0, 2.2, 0.035, STEEL_D, 6)
		cz(pt, bxp, 9.45, 2.2, 2.5, 0.08, col, 8)
		glow(pt, Vector3(bxp, 9.45, 2.35), 0.16, Color(col.r, col.g, col.b, 0.45))
	_mk(25, 19.5, 11.8, 3.2, "LINE CONTROL ROOM - TWO SUPERVISORS WATCH - ROBOTS BUILD - STATUS TOWERS AMBER WHILE THE LINE MOVES")
	_mk(26, NS[0] + 0.6, LY + 1.9, 0.8, "AIRFRAME AGVS - EACH JET RIDES ITS OWN SELF-DRIVING CARRIER - THE LINE PULSES ONE CELL A LOOP")


## ROUTER at the test cell's north exit: a switch plate set in the floor whose blade points the AGV's guide path either
## west (storage hangar) or straight on (stay on the transfer lift: auto launch prep). Route board with lamps.
static func _router(S: Array) -> void:
	var pt := M.part(S, 1)
	var gm := M.part(S, -1)
	var c := Vector2(NS[4], 9.2)
	var n := 12
	var poly: Array = []
	for i in n:
		var an := TAU * i / n
		poly.append(Vector3(c.x + 0.42 * cos(an), c.y + 0.42 * sin(an), 0.0))
	pg(gm, poly, Color8(60, 64, 70))
	var bl := -PI * 0.75 if not ROUTE_DECK else -PI * 0.5        # blade: north-west (hangar) or north (lift / deck)
	pg(gm, [Vector3(c.x, c.y, 0.01), Vector3(c.x + 0.4 * cos(bl - 0.12), c.y + 0.4 * sin(bl - 0.12), 0.01), Vector3(c.x + 0.4 * cos(bl + 0.12), c.y + 0.4 * sin(bl + 0.12), 0.01)], Color8(110, 220, 120) if not ROUTE_DECK else Color8(240, 170, 50))
	bx(pt, c.x - 0.05, c.x + 0.05, c.y - 0.05, c.y + 0.05, 0.0, 0.12, STEEL_L)
	# route board: a post with three lamp rows - top green HANGAR, middle amber DECK, bottom red ALL OUT
	var b := Vector2(19.55, 9.35)
	bx(pt, b.x - 0.05, b.x + 0.05, b.y - 0.05, b.y + 0.05, 0.0, 2.2, STEEL_D)
	bx(pt, b.x - 0.3, b.x + 0.3, b.y - 0.04, b.y + 0.04, 2.2, 3.4, Color8(30, 34, 38))
	var on := [not ROUTE_DECK, ROUTE_DECK, ROUTE_DECK]
	var cols := [Color8(110, 230, 120), Color8(245, 175, 50), Color8(240, 70, 60)]
	for r in 3:
		for k in 3:
			var col: Color = cols[r] if on[r] else Color8(60, 62, 64)
			bx(pt, b.x - 0.2 + k * 0.15, b.x - 0.1 + k * 0.15, b.y + 0.05, b.y + 0.06, 3.15 - r * 0.38, 3.35 - r * 0.38, col)
			if on[r]:
				glow(pt, Vector3(b.x - 0.15 + k * 0.15, b.y + 0.08, 3.25 - r * 0.38), 0.12, Color(col.r, col.g, col.b, 0.5))
	_mk(23, c.x, c.y, 0.6, "ROUTER - SWITCH PLATE SENDS EACH NEW JET TO THE HANGAR - OR TO LAUNCH PREP IF ALL ARE OUT")
	_mk(24, b.x, b.y, 3.6, "ROUTE BOARD - GREEN HANGAR - AMBER LAUNCH PREP - RED ALL WYVERNS OUT")


## The finished jet's road from the router to the hangar's near spot. Drawn in the hangar's cross (it goes through the door).
static func _fin(S: Array) -> void:
	var lp := _lp()
	if lp < 0.29 or lp >= 0.75:
		return
	var p: Vector2 = trk([[0.29, Vector2(NS[4], LY)], [0.36, Vector2(NS[4], YC)], [0.40, Vector2(15.5, YC)], [0.47, Vector2(15.5, 2.6)],
		[0.60, Vector2(15.5, 2.6)], [0.62, Vector2(14.0, 2.6)], [0.69, Vector2(14.0, -2.6)]], false, lp)
	var kn := ss(0.69, 0.71, lp)
	agv(S, p.x, p.y, HOME)
	if lp < 0.71:
		wy(S, wy_pose(1.0, 0.0, 0.0, 0.0, 1.0), p.x, p.y, 0.55 * (1.0 - kn), HOME)


# ------------------------------------------------------------------ repair and refit bay (answers 3 and 6)
static func _repair(S: Array) -> void:
	var pt := M.part(S, 1)
	var c := Vector2(18.15, 2.5)
	var a := wy_pose(1.0, 0.0, 1.0, 0.0, 1.0, 0.5)
	a.fan = 0.0
	a.broken = true          # the damaged returner: its right wingtip nacelle is off
	wy(S, a, c.x, c.y, 0.9, PI * 0.5)
	for j in [Vector2(c.x, c.y + 1.25), Vector2(c.x - 0.28, c.y - 0.55), Vector2(c.x + 0.28, c.y - 0.55)]:   # jacks
		for k in 3:
			var an := TAU * k / 3.0
			rod(pt, Vector3(j.x + cos(an) * 0.22, j.y + sin(an) * 0.22, 0.0), Vector3(j.x, j.y, 0.75), 0.05, YEL)
		cz(pt, j.x, j.y, 0.6, 0.95, 0.07, STEEL_L, 6)
	# gantry crane over the bay: the trolley carries a new nacelle from the parts rack to the wing and back
	var yt := float(trk([[0.0, 0.9], [0.2, 0.9], [0.4, 3.1], [0.7, 3.1], [0.9, 0.9]]))
	var zh := float(trk([[0.0, 1.2], [0.08, 3.6], [0.42, 3.6], [0.55, 2.4], [0.62, 2.4], [0.72, 3.6], [0.9, 3.6], [1.0, 1.2]]))
	gantry(pt, 17.2, 0.45, 4.55, 6.0, yt, zh)
	_floor_track(S, 16.5, 19.9, 0.45)
	_floor_track(S, 16.5, 19.9, 4.55)
	rod(pt, Vector3(17.2, yt - 0.35, zh - 0.45), Vector3(17.2, yt + 0.35, zh - 0.45), 0.4, Color8(86, 100, 86))
	var tip := robot2(pt, 19.3, 3.0, PI, 1.6, 0.4 + 0.5 * osc(6.0))
	glow(pt, tip, 0.35, Color(1.0, 0.9, 0.6, 0.4))
	rack(pt, 19.4, 19.9, 0.4, 2.2, 2.6, [STEEL_L, OLIVE, Color8(86, 100, 86), RED], 7)
	for k in 3:   # skin panels taken off, on a stand
		bx(pt, 16.5 + k * 0.08, 16.53 + k * 0.08, 1.0, 1.7, 0.1, 1.2 - k * 0.15, Color8(96, 110, 96))
	fuel_arm(S, 16.7, 4.3, -PI * 0.2, 0.0, 1.0, 1.4)
	fig(S, WORKER, 17.0, 3.6, 7, "act_0")
	fig(S, WORKER, 18.55, 4.55, 4, "act_%d" % (int(PH * 16.0) % 2))
	# refit bench (answer 10): the bay builds other loadouts - a green band anti-radar pack being fused on a stand
	for yy in [3.7, 4.0]:
		bx(pt, 19.0, 19.9, yy - 0.03, yy + 0.03, 0.42, 0.56, YEL)
		for xx in [19.03, 19.87]:
			bx(pt, xx - 0.02, xx + 0.02, yy - 0.02, yy + 0.02, 0.0, 0.42, YEL)
	_pack_at(S, 19.45, 3.85, 0.56, Color8(90, 175, 90))
	cz(pt, 19.85, 4.3, 0.0, 1.1, 0.05, STEEL_D, 6)
	glow(pt, Vector3(19.85, 4.3, 1.15), 0.18, Color(0.4, 1.0, 0.5, 0.7) if int(PH * 8.0) % 2 == 0 else Color(1.0, 0.7, 0.2, 0.6))
	walk(S, WORKER, [Vector2(16.6, 2.2), Vector2(16.6, 4.4), Vector2(19.0, 4.8)], 0.5 + 0.5 * osc(1.0, 0.6))
	_mk(17, c.x, c.y, 3.6, "REPAIR AND REFIT BAY - DAMAGED RETURNER ON JACKS - GANTRY SWAPS A NACELLE - REFIT BENCH BUILDS PACKS")


# ------------------------------------------------------------------ crews (answer 1) and readiness details (answer 5)
static func _crew(S: Array) -> void:
	var pt := M.part(S, 1)
	# boarding stairs at the deck side for each spot (fixed, beside the deck at home)
	for bxp in [XF - 0.6, XR - 0.2]:
		platform(pt, bxp, bxp + 0.5, 8.4, 8.8, 2.0)
	# pilots walk out 0.84-0.93, climb 0.93-0.96, are aboard from 0.97 (drawn in the cockpit with the jet)
	var tw := float(trk([[0.84, 0.0], [0.93, 1.0]], true))
	var tc := ss(0.93, 0.96, PH)
	if PH >= 0.84 and PH < 0.97:
		if tc <= 0.0:
			walk(S, WY.PILOT, [Vector2(3.3, 13.0), Vector2(3.3, 9.15), Vector2(XF - 0.85, 9.15)], tw)
			walk(S, WY.PILOT, [Vector2(3.5, 13.3), Vector2(3.5, 9.2), Vector2(XR - 0.45, 9.2)], tw)
		else:
			fig(S, WY.PILOT, XF - 0.85 + 0.5 * tc, 8.6, 0, "walk_%d" % (int(PH * 64.0) % 6), 2.0 * tc)
			fig(S, WY.PILOT, XR - 0.45 + 0.5 * tc, 8.6, 0, "walk_%d" % (int(PH * 64.0 + 3.0) % 6), 2.0 * tc)
	# ground power umbilicals to both jets while they stand at home (Ready and Alert)
	if PH < 0.06 or PH > 0.88:
		for jx in [XF, XR]:
			ln(pt, Vector3(jx + 0.3, 8.4, 2.05), Vector3(jx + 0.2, 7.35, 2.9), HAZ_K)
			bx(pt, jx + 0.25, jx + 0.4, 8.32, 8.45, 2.0, 2.3, STEEL_D)
	# deck marshal and gate controller
	var busy := (PH > 0.03 and PH < 0.3) or (PH > 0.56 and PH < 0.82)
	fig(S, WORKER, 2.0, 4.75, 2, "act_%d" % (int(PH * 32.0) % 2) if busy else "idle")
	fig(S, WORKER, 11.3, 4.8, 3, "idle")
	# lane crew checking the hydrant points; armourer walking prep to deck
	walk(S, WORKER, [Vector2(16.4, 8.45), Vector2(19.6, 8.45), Vector2(19.6, 5.3)], 0.5 - 0.5 * osc(1.0))
	walk(S, WORKER, [Vector2(9.0, 4.6), Vector2(11.6, 4.6), Vector2(11.6, 3.4)], 0.5 + 0.5 * osc(1.0, 0.3))
	# parts shuttle: a robot cart brings fasteners, sealant and paint to the cells along the aisle and comes back to the stores
	# end by the repair bay (out of the pilots' way while they walk out 0.84-0.96)
	var kx := float(trk([[0.0, 19.0], [0.08, 19.0], [0.18, 14.25], [0.24, 14.25], [0.36, 11.15], [0.42, 11.15], [0.50, 5.95], [0.58, 5.95], [0.80, 19.0], [1.08, 19.0]], true))
	var kyaw := PI if (PH > 0.08 and PH < 0.50) else 0.0
	var kt := amr(S, kx, 9.15, kyaw)
	crate(pt, kt, 1.3, 1.0, 0.6, OLIVE_D, 0.5)   # parts kits out, empty bins back
	cz(pt, kx + 0.15 * cos(kyaw), 9.15, 0.45, 0.6, 0.06, Color8(110, 220, 120) if absf(PH - 0.23) < 0.03 or absf(PH - 0.39) < 0.03 or absf(PH - 0.54) < 0.04 else SCREEN, 6)
	var gm := M.part(S, -1)
	for hp in [Vector2(16.2, 5.45), Vector2(19.2, 5.45), Vector2(19.2, 8.55)]:   # flush hydrant pits on the lane
		pg(gm, [Vector3(hp.x - 0.22, hp.y - 0.22, 0.0), Vector3(hp.x + 0.22, hp.y - 0.22, 0.0), Vector3(hp.x + 0.22, hp.y + 0.22, 0.0), Vector3(hp.x - 0.22, hp.y + 0.22, 0.0)], HAZ_K)
		pg(gm, [Vector3(hp.x - 0.15, hp.y - 0.15, 0.0), Vector3(hp.x + 0.15, hp.y - 0.15, 0.0), Vector3(hp.x + 0.15, hp.y + 0.15, 0.0), Vector3(hp.x - 0.15, hp.y + 0.15, 0.0)], FUELC)


# ------------------------------------------------------------------ hall
## fl-wyvern-10, hangar views only (NCUT set; the main view is unchanged): the hall north wall cut low (0.7 m footing,
## hazard top) at x NCUT so the hangar's near bays and the hand-off at the door are seen; the hangar door [12, 16] cut
## with it (jambs with interlock lamps, the shut leaf a 0.7 m stub, rolled up out of the cut when open); the north-wall
## mains stop on blind flanges at the cut faces and no foam generator hangs over the cut.
static func _cut_wall(S: Array, op: float) -> void:
	var pt := M.part(S, 1)
	var c0 := float(NCUT[0])
	var c1 := float(NCUT[1])
	var wc := Color8(150, 152, 146)
	for seg: Array in [[c0, 11.75], [16.25, c1]]:
		bx(pt, seg[0], seg[1], -0.4, 0.0, 0.0, 0.7, wc)
		pg(pt, [Vector3(seg[0], -0.4, 0.71), Vector3(seg[1], -0.4, 0.71), Vector3(seg[1], 0.0, 0.71), Vector3(seg[0], 0.0, 0.71)], HAZ_K)
		haz(pt, Vector3(seg[0], 0.01, 0.5), Vector3(seg[1], 0.01, 0.5), maxi(2, int((seg[1] - seg[0]) * 4.0)), Vector3(0, 1, 0))
	for x: float in [11.75, 16.0]:   # door jambs, cut with the wall, interlock lamp on each
		bx(pt, x, x + 0.25, -0.4, 0.2, 0.0, 0.75, STEEL_D)
		cz(pt, x + 0.125, -0.1, 0.76, 0.98, 0.08, Color8(110, 220, 120) if op > 0.98 else Color8(230, 60, 50), 6)
	var zb := 6.0 * op
	if zb < 0.7:   # the shut door leaf, cut at 0.7 m
		bx(pt, 12.0, 16.0, -0.15, 0.08, zb, 0.7, Color8(82, 90, 84))
		if zb < 0.4:
			haz(pt, Vector3(12.0, 0.09, maxf(zb, 0.1) + 0.2), Vector3(16.0, 0.09, maxf(zb, 0.1) + 0.2), 16, Vector3(0, 1, 0))
	for r: Array in [[0.14, c0], [c1, float(W)]]:
		if float(r[1]) - float(r[0]) < 0.2:
			continue
		rod(pt, Vector3(float(r[0]), 0.14, 6.95), Vector3(float(r[1]), 0.14, 6.95), 0.1, FUELC)
		rod(pt, Vector3(float(r[0]), 0.14, 6.6), Vector3(float(r[1]), 0.14, 6.6), 0.08, FOAMC)
	for x: float in [c0 - 0.06, c1]:   # blind flanges where the mains stop at the cut faces
		bx(pt, x, x + 0.06, 0.0, 0.26, 6.4, 7.12, STEEL_D)
	rod(pt, Vector3(0.14, 0.14, 6.95), Vector3(0.14, float(D), 6.95), 0.1, FUELC)
	rod(pt, Vector3(0.14, 0.14, 6.6), Vector3(0.14, float(D), 6.6), 0.08, FOAMC)
	var x2 := 2.6
	while x2 < float(W) - 0.5:
		if (x2 < c0 - 0.6 or x2 > c1 + 0.4) and (x2 < 4.4 or x2 > 7.6):
			foam_gen(pt, "n", x2)
		x2 += 4.0
	var y := 3.0
	while y < float(D) - 0.5:
		if y < 4.4 or y > 9.6:
			foam_gen(pt, "w", y)
		y += 4.0


static func _hall_build(S: Array) -> void:
	_crew(S)
	_line(S)
	_repair(S)
	var gate := float(trk([[0.05, 0.0], [0.11, 1.0], [0.74, 1.0], [0.80, 0.0]]))
	gate_frame(S, "w", 5.0, 9.0, gate)
	gate_sill(S, YC, HW)
	deck_rails(S, YC, HW, 10.8)
	var hop := float(trk([[0.20, 0.0], [0.26, 1.0], [0.69, 1.0], [0.75, 0.0]]))
	if NCUT.is_empty():
		door(S, "n", 12.0, 16.0, hop)
	door(S, "n", 5.0, 7.0, float(trk([[0.14, 0.0], [0.20, 1.0], [0.30, 1.0], [0.36, 0.0]])), 4.5, Color8(82, 90, 84), HAZ_K)
	if NCUT.is_empty():
		wall_services(S, [[12, 16], [5, 7]], [[5, 9]])
	else:
		_cut_wall(S, hop)
	var pt := M.part(S, 1)
	beacon(pt, 0.45, 4.5, 6.0, PH < 0.80 or PH > 0.96)
	beacon(pt, 0.45, 9.5, 6.0, PH < 0.80 or PH > 0.96)
	_prep(S)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 1, "idle")
	fig(S, WORKER, 2.2, 13.0, 1, "act_0")
	# hydrant fuel arm at the deck's home position (front jet)
	var fe := 1.0 - ss(0.01, 0.05, PH) + ss(0.88, 0.92, PH)
	fuel_arm(S, 4.6, 9.1, atan2(-1.35, -0.6), fe, 1.5, 3.0)
	_mk(3, 6.0, 8.3, 2.2, "LONG TWO-JET DECK - 36 M - RUNS OUT INTO THE TUBE ON ITS HALL RAILS")
	_mk(4, XR - 1.25, YC, 2.3, "DECK TROLLEY - HOLDS THE REAR JET NOSE GEAR AND ROLLS IT TO THE LAUNCH SPOT")
	_mk(5, 6.1, YC - 1.0, 2.4, "WATER-COOLED BLAST DEFLECTOR - HINGES UP OUT OF THE DECK BETWEEN THE SPOTS")
	_mk(6, 9.75, YC + 1.05, 3.0, "DECK FUEL ARM - RIDES OUT WITH THE DECK FOR THE ENGINES-RUNNING PIT STOP")
	_mk(2, 0.0, 7.0, 6.5, "TUBE GATE - BLAST LEAVES SLIDE INTO THE WALL AND SHUT ON ALARM - FUEL MAIN - FOAM MAIN AND GENERATORS")
	_mk(7, 4.6, 9.1, 1.5, "HYDRANT FUEL ARM - COUPLES THE FRONT JET AT HOME (READY)")
	_mk(27, 1.6, 13.1, 2.9, "LAUNCH CONTROL BOOTH - TWO CONTROLLERS")
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))   # the sheet legend prints in number order
