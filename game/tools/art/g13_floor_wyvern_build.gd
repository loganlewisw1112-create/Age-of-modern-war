extends "res://tools/art/g13_floor_wyvern.gd"
## G13 slice 5 air wing: UA-01 WYVERN BUILD-TO-LAUNCH LOOP, AUTO LAUNCH PREP ROUTE (owner 2026-12-08: the build side
## "needs to be super automated - feeds right into the storage hangar once they are completed OR auto prepped for
## launching if necessary (if all wyverns are already launched from bunker)"). The strike floor's layout and machines,
## with every Wyvern out: the hangar stands empty behind its shut door, the deck is empty, the route board shows
## AMBER (launch prep) and RED (all out). The loop follows ONE jet from the kit lift through the five robot cells, over
## the router onto the transfer lift, up to the deck, through pack swap, fuel and boarding, and away up the tube.
## Main-floor machines are reused by running them on a remapped phase (_at); the line runs on its own clock (LPH).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=wyvern_build --frames=0-63 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 64 frames; a frame is 0.0156)
##   kit lift    up with the fresh AGV and section kit 0.00-0.03; down with the empty AGV 0.90-0.97
##   cells       1: 0.03-0.09 | 2: 0.11-0.17 | 3: 0.19-0.25 | 4: 0.27-0.33 | 5: 0.35-0.41; moves between cells take
##               0.02 (booth shutters up for the moves in and out of cell 4)
##   router      0.41-0.45 the jet backs out over the router (blade set north) onto the lowered transfer lift;
##               0.45-0.47 the AGV turns it nose west; lift up 0.47-0.51
##   deck        0.51-0.57 AGV drives it along the deck to the rear spot; 0.57-0.585 kneels; AGV backs to the lift
##               0.585-0.62; lift down 0.62-0.66; the empty AGV drives the aisle to the kit lift 0.66-0.88, turns 0.88-0.90
##   prep        weapons lift, runner, check station and rack on the main floor's timing remapped (_m); the pack
##               loader brings a strike pack and the swap robot lifts it in 0.575-0.67 (bay open 0.60-0.685)
##   fuel        the deck fuel arm couples 0.59-0.62, uncouples 0.64-0.67 (top-up)
##   pilot       walks out 0.57-0.65, climbs 0.65-0.67, aboard 0.67 (Alert, beacons on 0.67-0.97)
##   launch      gate open 0.67-0.70, shut 0.96-0.99; deck out 0.69-0.79, home 0.91-0.97; unfold 0.73-0.79;
##               trolley rolls it to the launch spot 0.79-0.82 (back 0.91-0.95); deflector up 0.80-0.82, down
##               0.91-0.93; spools 0.82-0.84; lifts and climbs out of the floor 0.84-0.91

const MAIN = preload("res://tools/art/g13_floor_wyvern.gd")
const WIN := [[0.03, 0.09], [0.11, 0.17], [0.19, 0.25], [0.27, 0.33], [0.35, 0.41]]
static var NOJET := false   # fl-wyvern-13: wyvern_full view only - the store jet half: no line jet before the rear spot, no AGV


## Run a main-floor drawing at another phase (the main floor's own timings), then restore PH.
static func _at(ph: float, f: Callable, S: Array) -> void:
	var keep := PH
	PH = fposmod(ph, 1.0)
	f.call(S)
	PH = keep


## The main floor's phase for the weapons prep chain: the swap robot meets the jet on the rear spot.
static func _m() -> float:
	if PH < 0.575:
		return lerpf(0.10, 0.78, PH / 0.575)
	if PH < 0.67:
		return lerpf(0.78, 0.98, (PH - 0.575) / 0.095)
	return lerpf(0.98, 1.10, (PH - 0.67) / 0.33)


## Line clock for the kit lift (main-floor line phase: 0.45-0.51 down, 0.53-0.61 up).
static func _kit_lp() -> float:
	if PH < 0.03:
		return lerpf(0.53, 0.61, PH / 0.03)
	if PH >= 0.90 and PH < 0.97:
		return lerpf(0.45, 0.51, (PH - 0.90) / 0.07)
	if PH >= 0.97:
		return 0.52
	return 0.65


static func _ddx() -> float:
	return float(trk([[0.69, 0.0], [0.79, DXO], [0.91, DXO], [0.97, 0.0]]))


static func spec() -> Dictionary:
	var sp: Dictionary = MAIN.spec()
	sp.name = "UA-01 WYVERN BUILD-TO-LAUNCH - AUTO LAUNCH PREP (ALL OUT)"
	sp.file = "floor_wyvern_build"
	sp.frames = 64
	sp.key = 28
	sp.hall = _bhall
	sp.tubes = [
		{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _bdeck},
		{"kind": "room", "axis": "n", "rect": [12.0, 16.0, -9.0, 0.0], "gate": [12, 16], "hd": 6.0, "build": _hangar_build, "cross": _bhang},
		{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _bwlift, "cross": _brunner},
		{"kind": "pit", "rect": [10.8, 19.6, 5.9, 8.1], "depth": 2.8, "cross": _bxfer},
		{"kind": "pit", "rect": KIT, "depth": 4.6, "cross": _bkit},
	]
	sp.closeups = [
		{"at": [8.0, 11.2, 2.4], "size": [430, 260], "frame": 9, "title": "CELL 2 - GANTRY LOWERS THE WING SET - LASER TRACKERS AND JACK TOWERS ALIGN IT"},
		{"at": [16.4, 8.6, 1.6], "size": [430, 260], "frame": 28, "title": "ROUTER SET TO LAUNCH PREP - JET BACKS ONTO THE TRANSFER LIFT - ROUTE BOARD AMBER AND RED"},
		{"at": [7.6, 6.2, 2.4], "size": [430, 260], "frame": 40, "title": "REAR SPOT - SWAP ROBOT LIFTS THE STRIKE PACK IN - DECK FUEL ARM TOPS IT UP - PILOT WALKS OUT"},
		{"at": [-6.5, 7.0, 4.0], "size": [430, 260], "frame": 55, "title": "OUT IN THE TUBE - TROLLEY AT THE LAUNCH SPOT - DEFLECTOR UP - THE NEW JET LIFTS OFF"},
	]
	sp.strip_at = [10.0, 9.0, 2.0]
	sp.strip = [
		{"frame": 2, "text": "KIT LIFT BRINGS A FRESH AGV AND SECTION KIT UP INTO CELL 1 - ROBOTS SKIN THE FRAME", "at": [6.5, 11.0, 2.0]},
		{"frame": 9, "text": "CELL 2 - WING SET UP THE HATCH - GANTRY AND LASER TRACKERS MATE IT", "at": [8.0, 11.0, 2.0]},
		{"frame": 14, "text": "CELL 3 - MONORAIL LOWERS THE ENGINE POD INTO THE SPINE - ROBOTS PLUG SYSTEMS", "at": [11.2, 11.0, 2.0]},
		{"frame": 19, "text": "CELL 4 - PAINT ROBOTS SPRAY - CURE LAMPS BAKE THE COAT", "at": [14.2, 11.0, 2.0]},
		{"frame": 24, "text": "CELL 5 - TEST - SCAN ARCH - WINGS NACELLES BAY AND GEAR CYCLED", "at": [17.0, 11.0, 2.0]},
		{"frame": 29, "text": "ALL OUT - ROUTER SENDS IT ONTO THE TRANSFER LIFT - NOT TO THE HANGAR", "at": [16.0, 8.5, 2.0]},
		{"frame": 40, "text": "ON THE DECK - STRIKE PACK SWAPPED IN - FUEL TOPPED UP - PILOT BOARDS", "at": [7.5, 7.0, 2.0]},
		{"frame": 56, "text": "DECK OUT - TROLLEY TO THE LAUNCH SPOT - IT LIFTS AND CLIMBS AWAY UP THE TUBE", "at": [-6.5, 7.0, 4.0]},
	]
	return sp


# ------------------------------------------------------------------ the followed jet on the line
## Which cell state the jet is in, its work time, and where it is (PH < 0.41; after that see _bjet).
static func _bline_state() -> Dictionary:
	if PH < 0.03:
		return {"c": 0, "u": lerpf(0.10, 0.19, PH / 0.03), "x": NS[0]}
	for k in 5:
		var w0: float = WIN[k][0]
		var w1: float = WIN[k][1]
		if PH >= w0 and PH < w1:
			var t := (PH - w0) / (w1 - w0)
			return {"c": k, "u": lerpf(0.19, 1.0, t) if k == 0 else t, "x": NS[k]}
		if k < 4 and PH >= w1 and PH < float(WIN[k + 1][0]):
			return {"c": k, "u": 1.0, "x": lerpf(NS[k], NS[k + 1], ss(w1, float(WIN[k + 1][0]), PH))}
	return {"c": 4, "u": 1.0, "x": NS[4]}


## Booth shutters and status towers: line phase 0.38 while the jet moves in or out of cell 4, else 0.65.
static func _shut_lp() -> float:
	return float(trk([[0.235, 0.30], [0.25, 0.36], [0.27, 0.36], [0.285, 0.47], [0.315, 0.30], [0.33, 0.36], [0.35, 0.36], [0.365, 0.47]]))


static func _bline(S: Array) -> void:
	ROUTE_DECK = true
	var st := _bline_state()
	var c: int = st.c
	var u: float = st.u
	var cells := [_cell1, _cell2, _cell3, _cell4, _cell5]
	for k in 5:
		LPH = _kit_lp() if k == 0 else (_shut_lp() if k == 3 else 0.65)
		var uk := 0.0
		if PH < 0.41:
			uk = u if k == c else (1.0 if k < c else 0.0)
		else:
			uk = 1.0 if PH < 0.90 else 0.0
		if k == 0 and PH < 0.03:
			uk = u
		cells[k].call(S, uk)
	LPH = _shut_lp()
	_router(S)
	_control(S)
	LPH = -1.0
	if PH >= 0.03 and PH < 0.41:
		_airframe(S, c, u, float(st.x))


## Kit lift pit: the fresh AGV and section kit come up 0.00-0.03; the empty AGV goes down 0.90-0.97.
static func _bkit(S: Array) -> void:
	LPH = _kit_lp()
	var z := _kit_z()
	if z < -0.05:
		_kit_plate(S, z)
		if PH < 0.03:
			_airframe(S, 0, lerpf(0.10, 0.19, PH / 0.03), NS[0], z)
		else:
			_agv(S, NS[0], LY, HOME, z)
	elif PH < 0.03:
		_airframe(S, 0, 0.19, NS[0], z)
	LPH = -1.0


## Transfer lift: the main floor's scissor table driven on this loop's times (up 0.47-0.51, down 0.62-0.66).
static func _bxfer(S: Array) -> void:
	var ph := 0.5
	if PH >= 0.47 and PH < 0.51:
		ph = lerpf(0.66, 0.72, (PH - 0.47) / 0.04)
	elif PH >= 0.51 and PH < 0.62:
		ph = 0.80
	elif PH >= 0.62 and PH < 0.66:
		ph = lerpf(0.94, 0.99, (PH - 0.62) / 0.04)
	_at(ph, _xfer_cross, S)


static func _blz() -> float:
	return float(trk([[0.47, 0.0], [0.51, 2.0], [0.62, 2.0], [0.66, 0.0]]))


## Empty hangar behind its shut door: every Wyvern is out.
static func _bhang(S: Array) -> void:
	_mk(14, 14.0, -4.5, 4.5, "HANGAR - EMPTY - ALL WYVERNS ARE OUT - DOOR STAYS SHUT")


static func _bwlift(S: Array, t: Dictionary) -> void:
	var keep := PH
	PH = fposmod(_m(), 1.0)
	_wlift(S, t)
	PH = keep


static func _brunner(S: Array) -> void:
	_at(_m(), _runner_cross, S)


# ------------------------------------------------------------------ router -> lift -> deck -> launch (tube cross)
static func _bdeck(S: Array) -> void:
	var dx := _ddx()
	deck(S, YC, HW, 1.5 + dx, 10.5 + dx)
	var pt := M.part(S, 1)
	ln(pt, Vector3(1.8 + dx, YC, 2.03), Vector3(10.2 + dx, YC, 2.03), HAZ_K)
	var tx := float(trk([[0.79, XR - 1.25], [0.82, XF - 1.25], [0.91, XF - 1.25], [0.95, XR - 1.25]])) + dx
	bx(pt, tx - 0.3, tx + 0.3, YC - 0.12, YC + 0.12, 2.0, 2.2, YEL)                      # deck trolley
	# blast deflector (as the strike floor): hinged at its east edge, rams lift it toward the launch spot
	var th := float(trk([[0.80, 0.0], [0.82, 1.3], [0.91, 1.3], [0.93, 0.0]]))
	var hx := 6.3 + dx
	var top := Vector2(hx - 0.6 * cos(th), 2.03 + 2.4 * sin(th))
	var nl := Vector3(sin(th), 0.0, cos(th))
	pg(pt, [Vector3(hx, YC - 1.1, 2.03), Vector3(hx, YC + 1.1, 2.03), Vector3(top.x, YC + 1.1, top.y), Vector3(top.x, YC - 1.1, top.y)], STEEL_L, nl)
	haz(pt, Vector3(top.x, YC - 1.1, top.y + 0.02), Vector3(top.x, YC + 1.1, top.y + 0.02), 8, nl)
	if th > 0.1:
		var mid := Vector2(hx, 2.03).lerp(top, 0.55)
		for s in [-0.7, 0.7]:
			rod(pt, Vector3(hx + 0.35, YC + s, 2.0), Vector3(mid.x, YC + s, mid.y), 0.07, STEEL)
	deck_arm(S, 9.75 + dx, YC + 1.05, 2.0, atan2(-0.75, -1.0), float(trk([[0.59, 0.0], [0.62, 1.0], [0.64, 1.0], [0.67, 0.0]])), 1.25, 1.4)
	_bjet(S, dx)
	_mk(3, 6.0, 8.3, 2.2, "LONG TWO-JET DECK - EMPTY TILL THE NEW JET ARRIVES - RUNS OUT INTO THE TUBE")


## The followed jet from the router on: lift, deck, pack, fuel, pilot, launch; then its AGV's road back to the kit lift.
static func _bjet(S: Array, dx: float) -> void:
	if PH < 0.41 or PH >= 0.91 or (NOJET and PH < 0.585):
		return
	var p := Vector2(NS[4], YC)
	var yaw := PI
	var z := 0.0
	if PH < 0.45:
		p = Vector2(NS[4], float(trk([[0.41, LY], [0.45, YC]])))
		yaw = HOME
	elif PH < 0.47:
		yaw = lerp_angle(HOME, PI, ss(0.45, 0.47, PH))
	elif PH < 0.57:
		z = _blz()
		p.x = float(trk([[0.51, NS[4]], [0.57, XR]]))
	var on_agv := PH < 0.585
	var ap := p
	var az := z
	if not on_agv:    # the AGV backs to the lift, rides it down, drives the aisle to the kit lift
		if PH < 0.66:
			ap = Vector2(float(trk([[0.585, XR], [0.62, NS[4]]])), YC)
			az = 2.0 if PH < 0.62 else _blz()
		else:
			ap = along([Vector2(NS[4], YC), Vector2(NS[4], 9.2), Vector2(NS[0], 9.2), Vector2(NS[0], LY)], ss(0.66, 0.88, PH)).p
	var ayaw := yaw if on_agv else (PI if PH < 0.88 else lerp_angle(PI, HOME, ss(0.88, 0.90, PH)))
	if PH < 0.90 and not NOJET:
		_agv(S, ap.x, ap.y, ayaw, az)
	var kn := ss(0.57, 0.585, PH)
	var jx := p.x if PH < 0.585 else float(trk([[0.79, XR], [0.82, XF]])) + dx
	var jz := z + 0.55 * (1.0 - kn) if PH < 0.585 else 2.0
	var a := wy_pose(1.0 - ss(0.73, 0.79, PH), 0.12 * ss(0.66, 0.68, PH) + 0.88 * ss(0.82, 0.84, PH), ss(0.80, 0.83, PH),
		float(trk([[0.84, 0.0], [0.91, 22.0]])), 1.0 - ss(0.86, 0.88, PH), 0.5 * ss(0.60, 0.62, PH) * (1.0 - ss(0.665, 0.685, PH)))
	wy(S, a, jx, YC if PH >= 0.45 else p.y, jz, yaw, PH > 0.67)
	_mk(16, NS[4] - 0.6, YC, 2.6, "TRANSFER LIFT - RAISES THE NEW JET ON ITS AGV TO DECK HEIGHT FOR LAUNCH PREP")


static func _bcrew(S: Array) -> void:
	var pt := M.part(S, 1)
	platform(pt, XR - 0.2, XR + 0.3, 8.4, 8.8, 2.0)
	var tc := ss(0.65, 0.67, PH)
	if PH >= 0.57 and PH < 0.67:
		if tc <= 0.0:
			walk(S, WY.PILOT, [Vector2(3.5, 13.3), Vector2(3.5, 9.2), Vector2(XR - 0.45, 9.2)], ss(0.57, 0.65, PH))
		else:
			fig(S, WY.PILOT, XR - 0.45 + 0.5 * tc, 8.6, 0, "walk_%d" % (int(PH * 64.0) % 6), 2.0 * tc)
	if PH > 0.62 and PH < 0.67:   # ground power umbilical while it stands Ready on the rear spot
		ln(pt, Vector3(XR + 0.3, 8.4, 2.05), Vector3(XR + 0.2, 7.35, 2.9), HAZ_K)
	fig(S, WORKER, 2.0, 4.75, 2, "act_%d" % (int(PH * 32.0) % 2) if PH > 0.66 and PH < 0.98 else "idle")
	fig(S, WORKER, 11.3, 4.8, 3, "idle")
	walk(S, WORKER, [Vector2(16.4, 8.45), Vector2(19.6, 8.45), Vector2(19.6, 5.3)], 0.5 - 0.5 * osc(1.0))
	walk(S, WORKER, [Vector2(9.0, 4.6), Vector2(11.6, 4.6), Vector2(11.6, 3.4)], 0.5 + 0.5 * osc(1.0, 0.3))


# ------------------------------------------------------------------ hall
static func _bhall(S: Array) -> void:
	ROUTE_DECK = true
	var pt := M.part(S, 1)
	_bline(S)
	_repair(S)
	gate_frame(S, "w", 5.0, 9.0, float(trk([[0.67, 0.0], [0.70, 1.0], [0.96, 1.0], [0.99, 0.0]])))
	gate_sill(S, YC, HW)
	deck_rails(S, YC, HW, 10.8)
	door(S, "n", 12.0, 16.0, 0.0)
	var mm := fposmod(_m(), 1.0)
	door(S, "n", 5.0, 7.0, float(trk([[0.14, 0.0], [0.20, 1.0], [0.30, 1.0], [0.36, 0.0]], false, mm)), 4.5, Color8(82, 90, 84), HAZ_K)
	wall_services(S, [[12, 16], [5, 7]], [[5, 9]])
	var alert := PH >= 0.67 and PH < 0.97
	beacon(pt, 0.45, 4.5, 6.0, alert)
	beacon(pt, 0.45, 9.5, 6.0, alert)
	_at(_m(), _prep, S)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 1, "idle")
	fig(S, WORKER, 2.2, 13.0, 1, "act_0")
	fuel_arm(S, 4.6, 9.1, atan2(-1.35, -0.6), 0.0, 1.5, 3.0)
	_bcrew(S)
	_mk(4, XR - 1.25, YC, 2.3, "DECK TROLLEY - HOLDS THE NEW JET NOSE GEAR AND ROLLS IT TO THE LAUNCH SPOT")
	_mk(5, 6.1, YC - 1.0, 2.4, "WATER-COOLED BLAST DEFLECTOR - HINGES UP OUT OF THE DECK")
	_mk(6, 9.75, YC + 1.05, 3.0, "DECK FUEL ARM - TOPS UP THE NEW JET ON THE REAR SPOT")
	_mk(2, 0.0, 7.0, 6.5, "TUBE GATE - BLAST LEAVES - FUEL MAIN - FOAM MAIN AND GENERATORS")
	_mk(7, XR - 0.2, 8.8, 2.6, "BOARDING STAIR - THE PILOT WALKS OUT FROM THE BOOTH AND CLIMBS ABOARD (ALERT)")
	_mk(27, 1.6, 13.1, 2.9, "LAUNCH CONTROL BOOTH - TWO CONTROLLERS")
	# legend in number order, renumbered 1..n (labels of the main floor that are not on this loop are left out)
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))
	for i in _labels.size():
		_labels[i].n = i + 1
