extends "res://tools/art/g13_floor_wyvern.gd"
## G13 slice 5 air wing: UA-01 WYVERN TURN-ROUND LOOP (owner: "need to also see the animation for how the wyverns go
## from ... repair and reload to launch / etc in full"). The whole strike floor, same layout; the loop follows the
## turn-round. Repair takes hours, so the loop is a pipeline: the jet that is READY on the rear spot at PH 0 is the
## damaged jet of this loop, repaired, carted back, reloaded and boarded by PH 1. Watched twice, one airframe's whole
## turn is seen: land damaged - transfer lift - repair bay jacks - nacelle swap - back to the deck - reload - launch.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=wyvern_turn --frames=0-127 --out=<abs dir>
##
## LOOP TIMING (PH 0..1, 128 frames; a frame is 0.0078)
##   deck        0.02-0.09 out | 0.30-0.37 home | 0.58-0.65 out | 0.75-0.82 home   (gate 0.00-0.03 open, 0.37-0.40
##               shut, 0.56-0.59 open, 0.82-0.85 shut)
##   READY jet   (rear spot, pilot aboard) unfolds 0.04-0.09; deflector 0.08-0.10 up, 0.185-0.20 down; trolley rolls it
##               forward 0.09-0.12; spool 0.12-0.135; lifts and climbs out 0.135-0.19; trolley back 0.19-0.22
##   jet A       (quick turn) descends onto the front spot 0.20-0.26; folds 0.30-0.35; hall fuel arm 0.38-0.44;
##               trolley takes it back to the rear spot 0.44-0.47; swap robot 0.47-0.56; deck fuel arm 0.48-0.56;
##               unfolds 0.60-0.65; deflector 0.64-0.66 up / 0.745-0.76 down; trolley forward 0.65-0.68; lifts 0.695-0.75
##   jet D       (damaged, smoking) descends onto the rear spot 0.23-0.29; cart Y (on the raised transfer lift) drives
##               under it 0.38-0.41, lifts 0.41-0.43, back to the lift 0.43-0.46; lift down 0.46-0.50; turn 0.50-0.52;
##               to the repair bay 0.52-0.60; jacks take it 0.60-0.62; gantry: damaged nacelle off 0.635-0.67, new one on
##               0.685-0.715; jacks down 0.725-0.74; cart back to the lift 0.74-0.82; turn 0.82-0.83; lift up 0.83-0.86;
##               cart to the rear spot 0.86-0.89; kneels 0.89-0.90; cart back to the lift 0.90-0.93; swap robot reloads
##               0.905-0.995; deck fuel arm 0.91-0.99; pilot walks out 0.93-0.98, climbs 0.98-0.99 -> READY at PH 0
##   weapons and services lift (shared shaft): pack loader fetches a fresh pack and returns the spent rack for each
##               swap (t0 - 0.05 .. t0 + 0.135); parts cart takes the damaged nacelle down and brings a spare up 0.05-0.43

const L1 := 12.7          # transfer lift spots (XF + LIFT_X, XR + LIFT_X)
const L2 := 17.4
const BAY := Vector2(18.15, 2.5)
const TA := 0.47          # swap robot start, jet A
const TD := 0.905         # swap robot start, jet D (the READY jet of the next loop)
const R3 := Vector2(5.8, 3.4)      # pack loader rest
const R2 := Vector2(16.6, 4.3)     # parts cart rest
const CD := Vector2(17.2, 3.35)    # nacelle stand: damaged half
const CN := Vector2(17.2, 3.85)    # nacelle stand: spare half
const SMOKE := Color(0.28, 0.28, 0.27, 0.55)


static func spec() -> Dictionary:
	var paint: Array = []
	NCUT = [8.0, 18.0]   # fl-wyvern-10: hall north wall cut low along the hangar (parent _cut_wall)
	paint += hatch_segs(0.2, 5.0, 1.3, 9.0, PAINT)
	paint += rect_segs(11.0, 5.2, 20.0, 8.8, PAINT_DIM, 0.5)
	paint += rect_segs(12.0, 0.2, 16.0, 5.0, PAINT_DIM, 0.4)
	paint += rect_segs(5.2, 0.3, 11.6, 4.4, GREENP, 0.3)
	paint += rect_segs(16.3, 0.3, 19.9, 4.7, PAINT_DIM)
	paint += rect_segs(3.4, 9.4, 19.9, 13.8, PAINT_DIM, 0.6)
	for i in 3:
		paint += rect_segs(7.5 + i * 4.1, 9.5, 7.5 + i * 4.1, 13.7, PAINT)
	return {
		"name": "UA-01 WYVERN STRIKE FLOOR - TURN-ROUND LOOP", "file": "floor_wyvern_turn", "frames": 128, "key": 84, "paint": paint,
		"sub": "SAME FLOOR - THE LOOP FOLLOWS A QUICK TURN AND A REPAIR TURN - REPAIR TAKES HOURS SO THE REPAIRED JET IS THE NEXT LOOP READY JET",
		"hall": _hall_t,
		"tubes": [
			{"kind": "shaft", "axis": "w", "rect": [-13.5, -1.0, 0.75, 13.25], "gate": [5, 9], "deep": true, "build": _tube, "cross": _deck_t},
			# fl-wyvern-10: one wall gap x 8..18 (a 0.05 m room tube, nothing of it shows); the hangar is laid open in
			# _hall_t behind the hall north wall cut low (parent _cut_wall)
			{"kind": "room", "axis": "n", "rect": [8.0, 18.0, -0.3, 0.0], "gate": [8, 18], "hd": 0.05},
			{"kind": "room", "axis": "n", "rect": [5.0, 7.0, -2.5, 0.0], "gate": [5, 7], "hd": 4.5, "build": _wl_t, "cross": _wl_cross},
			{"kind": "pit", "rect": [10.8, 19.6, 5.9, 8.1], "depth": 2.8, "cross": _xfer_t},
		],
		"closeups": [
			{"at": [-6.5, 7.0, 3.5], "size": [430, 260], "frame": 33, "title": "RECOVERY - TWO JETS COME DOWN THE TUBE ONTO THE DECK - ONE DAMAGED AND SMOKING"},
			{"at": [8.4, 5.6, 1.6], "size": [430, 260], "frame": 63, "title": "QUICK TURN ON THE REAR SPOT - SWAP ROBOT PULLS THE SPENT RACK - DECK FUEL ARM ON"},
			{"at": [17.6, 2.6, 2.4], "size": [430, 260], "frame": 84, "title": "REPAIR BAY - JET ON JACKS - GANTRY LIFTS THE DAMAGED NACELLE OFF"},
			{"at": [13.5, 6.3, 1.0], "size": [430, 260], "frame": 62, "title": "TRANSFER LIFT DOWN - THE CART TURNS THE DAMAGED JET FOR THE REPAIR BAY"},
		],
		"strip_at": [6.0, 7.0, 2.5], "strip_size": [434, 280],
		"strip": [
			{"frame": 3, "text": "READY JET ON THE REAR SPOT - PILOT ABOARD - GATE OPENS - DECK RUNS OUT", "at": [3.0, 7.0, 2.0]},
			{"frame": 20, "text": "TROLLEY ROLLS IT TO THE LAUNCH SPOT - DEFLECTOR UP - IT LIFTS AND CLIMBS OUT", "at": [-7.0, 7.0, 5.0]},
			{"frame": 33, "text": "TWO JETS COME DOWN THE TUBE ONTO THE DECK - ONE DAMAGED AND SMOKING", "at": [-7.0, 7.0, 5.0]},
			{"frame": 51, "text": "DECK HOME - GATE SHUT - FUEL ARM ON THE GOOD JET - CART LIFTS THE DAMAGED JET OFF", "at": [8.0, 7.0, 2.0]},
			{"frame": 63, "text": "QUICK TURN ON THE REAR SPOT - SWAP ROBOT PULLS THE SPENT RACK - DAMAGED JET GOES DOWN THE LIFT", "at": [10.0, 6.0, 1.5]},
			{"frame": 84, "text": "REPAIR BAY - ON JACKS - GANTRY SWAPS THE NACELLE - THE GOOD JET RELAUNCHES", "at": [14.5, 4.0, 2.0]},
			{"frame": 108, "text": "REPAIRED - CART BRINGS IT BACK UP THE TRANSFER LIFT ONTO THE DECK", "at": [11.0, 6.5, 2.0]},
			{"frame": 122, "text": "SWAP ROBOT LOADS A FRESH PACK - FUEL ON - PILOT BOARDS - READY: THE LOOP STARTS AGAIN", "at": [7.0, 7.0, 2.0]},
		],
	}


# ------------------------------------------------------------------ deck (central tube cross)
static func _dx_t() -> float:
	return float(trk([[0.02, 0.0], [0.09, DXO], [0.30, DXO], [0.37, 0.0], [0.58, 0.0], [0.65, DXO], [0.75, DXO], [0.82, 0.0]], true))


## Smoke streaming off the damaged jet's right nacelle (k 0..1).
static func _smoke(S: Array, x: float, y: float, z: float, k: float) -> void:
	if k <= 0.02:
		return
	var pt := M.part(S, 1)
	for i in 4:
		var f := float(i) / 4.0
		glow(pt, Vector3(x + 0.1 * osc(8.0, f), y - 0.1 * f, z + 0.6 + 1.6 * f + 0.3 * fposmod(PH * 16.0 + f, 1.0)), 0.7 + 1.2 * f, Color(SMOKE.r, SMOKE.g, SMOKE.b, SMOKE.a * k * (1.0 - 0.6 * f)))


static func _deck_t(S: Array) -> void:
	var dx := _dx_t()
	deck(S, YC, HW, 1.5 + dx, 10.5 + dx)
	var pt := M.part(S, 1)
	ln(pt, Vector3(1.8 + dx, YC, 2.03), Vector3(10.2 + dx, YC, 2.03), HAZ_K)
	var tx := float(trk([[0.09, XR - 1.25], [0.12, XF - 1.25], [0.19, XF - 1.25], [0.22, XR - 1.25], [0.40, XR - 1.25], [0.43, XF - 1.25],
		[0.44, XF - 1.25], [0.47, XR - 1.25], [0.65, XR - 1.25], [0.68, XF - 1.25], [0.75, XF - 1.25], [0.78, XR - 1.25]])) + dx
	bx(pt, tx - 0.3, tx + 0.3, YC - 0.12, YC + 0.12, 2.0, 2.2, YEL)
	haz(pt, Vector3(tx - 0.3, YC + 0.12, 2.1), Vector3(tx + 0.3, YC + 0.12, 2.1), 4, Vector3(0, 1, 0))
	rod(pt, Vector3(tx, YC, 2.2), Vector3(tx + 0.05, YC, 2.35), 0.07, STEEL_L)
	# blast deflector (as on the strike floor): hinged at its east edge, rams lift it toward the launch spot
	var th := float(trk([[0.08, 0.0], [0.10, 1.3], [0.185, 1.3], [0.20, 0.0], [0.64, 0.0], [0.66, 1.3], [0.745, 1.3], [0.76, 0.0]]))
	var hx := 6.3 + dx
	var top := Vector2(hx - 0.6 * cos(th), 2.03 + 2.4 * sin(th))
	var nl := Vector3(sin(th), 0.0, cos(th))
	if th > 0.05:
		pg(pt, [Vector3(hx - 0.6, YC - 1.1, 2.025), Vector3(hx, YC - 1.1, 2.025), Vector3(hx, YC + 1.1, 2.025), Vector3(hx - 0.6, YC + 1.1, 2.025)], Color8(24, 26, 28))
		pg(pt, [Vector3(hx, YC + 1.1, 2.03), Vector3(top.x, YC + 1.1, top.y), Vector3(top.x + 0.06 * sin(th), YC + 1.1, top.y - 0.25 * cos(th)), Vector3(hx + 0.06, YC + 1.1, 2.0)], STEEL_D, Vector3(0, 1, 0))
		var mid := Vector2(hx, 2.03).lerp(top, 0.55)
		for s: float in [-0.7, 0.7]:
			rod(pt, Vector3(hx + 0.35, YC + s, 2.0), Vector3(mid.x, YC + s, mid.y), 0.07, STEEL)
	pg(pt, [Vector3(hx, YC - 1.1, 2.03), Vector3(hx, YC + 1.1, 2.03), Vector3(top.x, YC + 1.1, top.y), Vector3(top.x, YC - 1.1, top.y)], STEEL_L, nl)
	for k in 5:
		var p := Vector2(hx, 2.04).lerp(top, (k + 0.5) / 5.0)
		ln(pt, Vector3(p.x + 0.01, YC - 1.05, p.y + 0.01), Vector3(p.x + 0.01, YC + 1.05, p.y + 0.01), WATER, nl)
	haz(pt, Vector3(top.x, YC - 1.1, top.y + 0.02), Vector3(top.x, YC + 1.1, top.y + 0.02), 8, nl)
	# deck fuel arm by the rear spot: hot-pit top-up of jet A, then of the repaired jet
	var ea := float(trk([[0.48, 0.0], [0.50, 1.0], [0.54, 1.0], [0.56, 0.0], [0.91, 0.0], [0.93, 1.0], [0.97, 1.0], [0.99, 0.0]]))
	deck_arm(S, 9.75 + dx, YC + 1.05, 2.0, atan2(-0.75, -1.0), ea, 1.25, 1.4)
	# the READY jet (the repaired jet, reloaded) launches
	if PH < 0.19:
		var a := wy_pose(float(trk([[0.04, 1.0], [0.09, 0.0]])), float(trk([[0.12, 0.12], [0.135, 1.0]])), float(trk([[0.10, 0.0], [0.12, 1.0]])),
			float(trk([[0.135, 0.0], [0.19, 22.0]])), float(trk([[0.15, 1.0], [0.17, 0.0]])))
		wy(S, a, float(trk([[0.09, XR], [0.12, XF]])) + dx, YC, 2.0, PI, true)
	elif PH >= 0.90:   # the repaired jet set down on the rear spot: reload, fuel, pilot
		var b := wy_pose(1.0, 0.12 * ss(0.99, 1.0, PH), 0.0, 0.0, 1.0, 0.5 * float(trk([[0.905, 0.0], [0.915, 1.0], [0.985, 1.0], [0.995, 0.0]])))
		wy(S, b, XR + dx, YC, 2.0, PI, PH > 0.99)
	# jet A: lands on the front spot, quick turn on the rear spot, relaunches
	if PH >= 0.20 and PH < 0.75:
		var c := wy_pose(float(trk([[0.30, 0.0], [0.35, 1.0], [0.60, 1.0], [0.65, 0.0]])), float(trk([[0.26, 1.0], [0.275, 0.12], [0.68, 0.12], [0.695, 1.0]])),
			float(trk([[0.27, 1.0], [0.29, 0.0], [0.66, 0.0], [0.68, 1.0]])), float(trk([[0.20, 22.0], [0.26, 0.0], [0.695, 0.0], [0.75, 22.0]])),
			float(trk([[0.21, 0.0], [0.23, 1.0], [0.71, 1.0], [0.73, 0.0]])), 0.5 * float(trk([[0.47, 0.0], [0.48, 1.0], [0.555, 1.0], [0.565, 0.0]])))
		wy(S, c, float(trk([[0.44, XF], [0.47, XR], [0.65, XR], [0.68, XF]])) + dx, YC, 2.0, PI, true)
	# jet D: comes down damaged on the rear spot, engines shut down, until the cart lifts it (then drawn in the hall)
	if PH >= 0.23 and PH < 0.41:
		var d := wy_pose(float(trk([[0.32, 0.0], [0.37, 1.0]])), float(trk([[0.29, 1.0], [0.305, 0.0]])), float(trk([[0.30, 1.0], [0.32, 0.0]])),
			float(trk([[0.23, 22.0], [0.29, 0.0]])), float(trk([[0.24, 0.0], [0.26, 1.0]])))
		d.dmg = 2
		wy(S, d, XR + dx, YC, 2.0, PI)
		_smoke(S, XR + dx + 0.79, YC - 1.33 + 0.6 * ss(0.32, 0.37, PH), 2.0 + float(d.alt) + 1.4, 1.0 - 0.5 * ss(0.30, 0.41, PH))


# ------------------------------------------------------------------ transfer lift, cart Y with jet D, stowed pair
static func _lz() -> float:
	return float(trk([[0.46, 2.0], [0.50, 0.0], [0.83, 0.0], [0.86, 2.0]]))


static func _surf_t(p: Vector2) -> float:
	if absf(p.y - YC) < 1.2 and p.x >= 10.8:
		return _lz()
	if absf(p.y - YC) < 1.5 and p.x < 10.8 and _dx_t() > -0.05:
		return 2.0
	return 0.0


## Cart Y: {p, yaw, up (pads), jz (jet D height, -1 = not carrying / not drawn here)}.
static func _cart_y() -> Dictionary:
	var to_bay := [Vector2(L1, YC), Vector2(L1, 5.4), Vector2(BAY.x, 5.4), BAY]
	var p := Vector2(L1, YC)
	var yaw := PI
	var up := 0.0
	var carry := false
	if PH >= 0.38 and PH < 0.90:
		carry = PH >= 0.41
		up = float(trk([[0.41, 0.0], [0.43, 1.0], [0.62, 1.0], [0.63, 0.0], [0.705, 0.0], [0.715, 1.0], [0.89, 1.0], [0.90, 0.0]]))
		if PH < 0.50:
			p.x = float(trk([[0.38, L1], [0.41, XR], [0.43, XR], [0.46, L1]], true))
		elif PH < 0.74:
			yaw = lerp_angle(PI, PI * 0.5, ss(0.50, 0.52, PH))
			p = along(to_bay, float(trk([[0.52, 0.0], [0.60, 1.0]], true))).p
		else:
			yaw = lerp_angle(PI * 0.5, PI, ss(0.82, 0.83, PH))
			p = along(to_bay, float(trk([[0.74, 1.0], [0.82, 0.0]], true))).p
			p.x = float(trk([[0.86, L1], [0.89, XR]], true)) if PH >= 0.86 else p.x
	elif PH >= 0.90:
		p.x = float(trk([[0.90, XR], [0.93, L1]], true))
	var z := _surf_t(p)
	var jz := -1.0
	if carry:
		jz = float(trk([[0.60, 0.55], [0.62, 0.9], [0.725, 0.9], [0.74, 0.55]])) if (PH >= 0.60 and PH < 0.74) else z + 0.55 * up
	return {"p": p, "yaw": yaw, "up": up, "z": z, "jz": jz}


static func _cart_d(S: Array) -> void:
	var c := _cart_y()
	var p: Vector2 = c.p
	cart(S, p.x, p.y, float(c.z), float(c.yaw), float(c.up))
	if float(c.jz) >= 0.0:
		var a := wy_pose(1.0, 0.0, 0.0, 0.0, 1.0)
		if PH >= 0.60 and PH < 0.74:
			a.fan = 0.0
			a.door = 1.0
		a.broken = PH >= 0.645 and PH < 0.715
		a.dmg = 2 if PH < 0.715 else 0
		wy(S, a, p.x, p.y, float(c.jz), float(c.yaw))
		if PH < 0.45:
			_smoke(S, p.x + 0.79, p.y - 0.7, float(c.jz) + 1.4, 0.5 * (1.0 - ss(0.41, 0.45, PH)))
	_mk(12, p.x, p.y, float(c.z) + 0.9, "AIRFRAME CART - TAKES THE DAMAGED JET OFF THE DECK TO THE REPAIR BAY AND BRINGS IT BACK")


static func _xfer_t(S: Array) -> void:
	var pt := M.part(S, 1)
	var zl := _lz()
	var zb := -2.6
	bx(pt, 10.85, 19.55, 5.95, 8.05, zb, zb + 0.3, GUN)
	for i in 4:
		var x0 := lerpf(11.1, 19.3, float(i) / 4.0)
		var x1 := lerpf(11.1, 19.3, float(i + 1) / 4.0) - 0.15
		for yy: float in [6.15, 7.85]:
			rod(pt, Vector3(x0, yy, zb + 0.3), Vector3(x1, yy, zl - 0.35), 0.09, YEL)
			rod(pt, Vector3(x1, yy, zb + 0.3), Vector3(x0, yy, zl - 0.35), 0.09, YEL)
	bx(pt, 10.85, 19.55, 5.95, 8.05, zl - 0.35, zl, STEEL_D)
	haz(pt, Vector3(10.85, 8.05, zl - 0.17), Vector3(19.55, 8.05, zl - 0.17), 34, Vector3(0, 1, 0))
	haz(pt, Vector3(19.55, 5.95, zl - 0.17), Vector3(19.55, 8.05, zl - 0.17), 8, Vector3(1, 0, 0))
	for yy: float in [6.6, 7.4]:
		ln(pt, Vector3(10.9, yy, zl + 0.01), Vector3(19.5, yy, zl + 0.01), PAINT_DIM)
	if zl > 0.3:
		bx(pt, 19.35, 19.5, 6.0, 8.0, zl, zl + 0.4, YEL)
	cart(S, L2, YC, zl, PI, 0.0)    # the second cart waits on the lift
	_mk(11, 15.4, YC, zl + 0.6, "TRANSFER LIFT - SCISSOR TABLE - DECK HEIGHT TO HALL FLOOR - CARRIES THE CART AND JET")


## The hangar pair stays stowed cold this loop (door shut).
static func _stowed(S: Array) -> void:
	for yy: float in [-7.0, -2.6]:
		wy(S, wy_pose(1.0, 0.0, 0.0, 0.0, 1.0), 14.0, yy, 0.0, PI * 0.5)
	_mk(14, 14.0, -4.5, 4.5, "HANGAR - TWO WYVERNS STOWED COLD - NOT USED IN THIS LOOP - SEE THE HANGAR SHEET")


# ------------------------------------------------------------------ weapons and services lift, pack loader, parts cart
const SPENT := Color8(66, 72, 72)
const HG = preload("res://tools/art/g13_floor_wyvern_hangar.gd")


static func _nacelle(S: Array, x: float, y: float, z: float, bad: bool) -> void:
	var pt := M.part(S, 1)
	rod(pt, Vector3(x, y - 0.22, z + 0.25), Vector3(x, y + 0.22, z + 0.25), 0.42, Color8(60, 56, 50) if bad else OLIVE_D)
	rod(pt, Vector3(x, y + 0.2, z + 0.25), Vector3(x, y + 0.24, z + 0.25), 0.3, STEEL_D)
	if bad:
		glow(pt, Vector3(x, y, z + 0.5), 0.4, Color(0.1, 0.1, 0.1, 0.5))


static func _wl_t(S: Array, _t: Dictionary) -> void:
	var z := float(trk([[0.055, 0.0], [0.095, -5.0], [0.15, -5.0], [0.19, 0.0], [0.21, 0.0], [0.245, -5.0], [0.255, -5.0], [0.29, 0.0],
		[0.31, 0.0], [0.35, -5.0], [0.37, -5.0], [0.42, 0.0], [0.62, 0.0], [0.66, -5.0], [0.805, -5.0], [0.855, 0.0]]))
	var pt := M.part(S, 1)
	for xx: float in [5.15, 6.85]:
		bx(pt, xx - 0.06, xx + 0.06, -2.35, -2.2, 0.0, 4.4, STEEL_L)
		ln(pt, Vector3(xx, -2.19, 0.2), Vector3(xx, -2.19, 4.3), BLUE, Vector3(0, 1, 0))
	lift_platform(S, 5.1, 6.9, -2.3, -0.15, z)
	for yy: float in [-1.55, -0.95]:
		bx(pt, 5.45, 6.55, yy - 0.05, yy + 0.05, z, z + 0.55, YEL)
	if z < -4.9:
		return
	if PH >= 0.015 and PH < 0.095 or PH >= 0.585 and PH < 0.66:
		_pack_at(S, 6.0, -1.25, z + 0.55, SPENT)
	elif PH >= 0.205 and PH < 0.245:
		_nacelle(S, 6.0, -1.25, z + 0.3, true)
	elif PH >= 0.255 and PH < 0.295:
		_nacelle(S, 6.0, -1.25, z + 0.3, false)
	elif PH >= 0.37 and PH < 0.45 - 0.0025 or PH >= 0.805 and PH < 0.88:
		_pack_at(S, 6.0, -1.25, z + 0.55, RED)


## The pack loader's run for a swap starting at t0: {p, fresh (slot 1 holds a fresh pack), spent (slot 2)}.
static func _ld_run(t0: float) -> Dictionary:
	var u := PH - t0
	if u < -0.5:
		u += 1.0
	var lift := Vector2(6.0, -1.25)
	var dock := Vector2(SWAP.x, 4.35)
	var p := R3
	var fresh := u >= -0.025 and u < 0.055
	var spent := u >= 0.045 and u < 0.11
	if u >= -0.05 and u < -0.025:
		p = along([R3, Vector2(6.0, R3.y), lift], (u + 0.05) / 0.025).p
	elif u >= -0.025 and u < -0.02:
		p = lift
	elif u >= -0.02 and u < 0.03:
		p = along([lift, Vector2(6.0, 4.35), dock], ss(-0.02, 0.03, u)).p
	elif u >= 0.03 and u < 0.06:
		p = dock
	elif u >= 0.06 and u < 0.11:
		p = along([dock, Vector2(6.0, 4.35), lift], ss(0.06, 0.11, u)).p
	elif u >= 0.11 and u < 0.115:
		p = lift
	elif u >= 0.115 and u < 0.135:
		p = along([lift, Vector2(6.0, R3.y), R3], (u - 0.115) / 0.02).p
	return {"p": p, "fresh": fresh, "spent": spent, "busy": u >= -0.05 and u < 0.135}


## Parts cart: damaged nacelle off the stand to the services lift 0.05-0.20, spare back 0.29-0.43.
static func _parts() -> Dictionary:
	var lift := Vector2(6.0, -1.25)
	var p := R2
	var load := 0   # 0 none, 1 damaged, 2 spare
	var go := [CD, Vector2(CD.x, 4.65), Vector2(6.0, 4.65), lift]
	var back := [lift, Vector2(6.0, 4.65), Vector2(CN.x, 4.65), CN]
	if PH >= 0.05 and PH < 0.08:
		p = along([R2, CD], ss(0.05, 0.08, PH)).p
	elif PH >= 0.08 and PH < 0.21:
		load = 1 if PH >= 0.09 else 0
		p = CD if PH < 0.10 else along(go, float(trk([[0.10, 0.0], [0.20, 1.0]], true))).p
	elif PH >= 0.21 and PH < 0.29:
		p = Vector2(6.0, float(trk([[0.21, -1.25], [0.215, 0.6], [0.285, 0.6], [0.29, -1.25]])))
	elif PH >= 0.29 and PH < 0.41:
		load = 2 if PH >= 0.295 and PH < 0.405 else 0
		p = lift if PH < 0.30 else along(back, float(trk([[0.30, 0.0], [0.40, 1.0]], true))).p
	elif PH >= 0.41 and PH < 0.43:
		p = along([CN, R2], ss(0.41, 0.43, PH)).p
	return {"p": p, "load": load}


static func _wl_cross(S: Array) -> void:
	for t0: float in [TA, TD]:
		var r := _ld_run(t0)
		if bool(r.busy):
			var p: Vector2 = r.p
			amr(S, p.x, p.y, 0.0)
			if bool(r.fresh):
				_pack_at(S, p.x, p.y - 0.15, 0.5, RED)
			if bool(r.spent):
				_pack_at(S, p.x, p.y + 0.15, 0.5, SPENT)
	if not bool(_ld_run(TA).busy) and not bool(_ld_run(TD).busy):
		amr(S, R3.x, R3.y, 0.0)
	var q := _parts()
	var pp: Vector2 = q.p
	amr(S, pp.x, pp.y, 0.0)
	if int(q.load) > 0:
		_nacelle(S, pp.x, pp.y, 0.5, int(q.load) == 1)
	_mk(10, 6.0, -1.0, 4.0, "WEAPONS AND SERVICES LIFT - FRESH PACKS AND SPARES UP - SPENT RACKS AND DAMAGED PARTS DOWN")
	_mk(9, R3.x, R3.y, 1.4, "PACK LOADER - FRESH PACK FROM THE LIFT TO THE SWAP ROBOT - SPENT RACK BACK TO THE LIFT")
	_mk(17, R2.x, R2.y, 1.2, "PARTS CART - DAMAGED NACELLE DOWN THE SERVICES LIFT - SPARE NACELLE UP TO THE BAY")


# ------------------------------------------------------------------ swap robot (two swaps a loop)
static func _swap_t(S: Array) -> void:
	var pt := M.part(S, 1)
	var ty := 5.35
	var tz := 1.0
	var carry := 0   # 1 spent, 2 fresh
	for t0: float in [TA, TD]:
		var u := PH - t0
		if u < -0.5:
			u += 1.0
		if u >= 0.0 and u < 0.09:
			var ky := [[0.0, 5.35], [0.02, YC], [0.03, YC], [0.045, 4.5], [0.05, 4.2], [0.055, 4.2], [0.07, YC], [0.08, YC], [0.09, 5.35]]
			var kz := [[0.0, 1.0], [0.02, 2.06], [0.025, 2.26], [0.03, 2.06], [0.045, 0.55], [0.05, 0.55], [0.055, 0.6], [0.07, 2.06],
				[0.075, 2.26], [0.08, 2.06], [0.09, 1.0]]
			ty = float(trk(ky, false, u))
			tz = float(trk(kz, false, u))
			carry = 1 if (u >= 0.025 and u < 0.045) else (2 if (u >= 0.055 and u < 0.075) else 0)
	bx(pt, SWAP.x - 0.16, SWAP.x + 0.16, SWAP.y - 0.14, SWAP.y + 0.14, 0.0, 3.0, ORANGE)
	bx(pt, SWAP.x - 0.3, SWAP.x + 0.3, SWAP.y - 0.3, SWAP.y + 0.3, 0.0, 0.3, STEEL_D)
	bx(pt, SWAP.x - 0.2, SWAP.x + 0.2, SWAP.y - 0.2, SWAP.y + 0.2, tz - 0.35, tz + 0.1, STEEL)
	bx(pt, SWAP.x - 0.07, SWAP.x + 0.07, minf(SWAP.y, ty), maxf(SWAP.y, ty), tz - 0.22, tz - 0.1, YEL)
	bx(pt, SWAP.x - 0.45, SWAP.x + 0.45, ty - 0.2, ty + 0.2, tz - 0.1, tz - 0.02, STEEL_L)
	if carry > 0:
		_pack_at(S, SWAP.x, ty, tz, SPENT if carry == 1 else RED)
	_mk(8, SWAP.x, SWAP.y, 3.2, "PACK SWAP ROBOT - PULLS THE SPENT BAY RACK - LIFTS A FRESH PACK IN - QUICK TURN AND REARM")


# ------------------------------------------------------------------ repair and refit bay
static func _bay_t(S: Array) -> void:
	var pt := M.part(S, 1)
	var jt := float(trk([[0.60, 0.6], [0.62, 0.95], [0.725, 0.95], [0.74, 0.6]]))
	for j: Vector2 in [Vector2(BAY.x, BAY.y + 1.25), Vector2(BAY.x - 0.28, BAY.y - 0.55), Vector2(BAY.x + 0.28, BAY.y - 0.55)]:
		for k in 3:
			var an := TAU * k / 3.0
			rod(pt, Vector3(j.x + cos(an) * 0.22, j.y + sin(an) * 0.22, 0.0), Vector3(j.x, j.y, 0.5), 0.05, YEL)
		cz(pt, j.x, j.y, 0.45, jt, 0.07, STEEL_L, 6)
	# gantry: hook takes the damaged nacelle off the wing to the stand, brings the spare to the wing
	var yt := float(trk([[0.62, CN.y], [0.635, 1.7], [0.655, 1.7], [0.665, CD.y], [0.68, CD.y], [0.685, CN.y], [0.70, CN.y], [0.71, 1.7], [0.715, 1.7], [0.74, CN.y]]))
	var zh := float(trk([[0.635, 3.6], [0.645, 2.4], [0.655, 3.6], [0.665, 3.6], [0.672, 1.5], [0.678, 3.0], [0.685, 3.0], [0.69, 1.5],
		[0.70, 3.6], [0.71, 3.6], [0.715, 2.4], [0.725, 3.6]]))
	gantry(pt, 17.2, 0.45, 4.55, 6.0, yt, zh)
	_floor_track(S, 16.5, 19.9, 0.45)
	_floor_track(S, 16.5, 19.9, 4.55)
	if PH >= 0.645 and PH < 0.672:
		_nacelle(S, 17.2, yt, zh - 0.75, true)
	elif PH >= 0.69 and PH < 0.715:
		_nacelle(S, 17.2, yt, zh - 0.75, false)
	for c: Vector2 in [CD, CN]:   # nacelle stand, two cradles
		for s: float in [-0.18, 0.18]:
			bx(pt, c.x - 0.25, c.x + 0.25, c.y + s - 0.03, c.y + s + 0.03, 0.0, 0.5, YEL)
	if PH >= 0.672 or PH < 0.09:
		_nacelle(S, CD.x, CD.y, 0.5, true)
	if PH >= 0.405 and PH < 0.69:
		_nacelle(S, CN.x, CN.y, 0.5, false)
	var busy := PH > 0.6 and PH < 0.74
	var tip := robot2(pt, 19.3, 3.0, PI, 1.6, (0.4 + 0.5 * osc(12.0)) if busy else -0.6)
	if busy:
		glow(pt, tip, 0.35, Color(1.0, 0.9, 0.6, 0.4))
	rack(pt, 19.4, 19.9, 0.4, 2.2, 2.6, [STEEL_L, OLIVE, Color8(86, 100, 86), RED], 7)
	fig(S, WORKER, 17.0, 2.4, 7, "act_%d" % (int(PH * 32.0) % 2) if busy else "idle")
	fig(S, WORKER, 19.0, 4.5, 4, "act_%d" % (int(PH * 16.0) % 2))
	walk(S, WORKER, [Vector2(16.5, 0.9), Vector2(16.5, 4.4), Vector2(19.0, 4.85)], 0.5 + 0.5 * osc(1.0, 0.6))
	_mk(13, BAY.x + 0.6, BAY.y, 1.0, "REPAIR BAY JACKS - THREE SCREW JACKS TAKE THE JET OFF ITS CART")
	_mk(15, 17.2, 2.5, 6.6, "GANTRY CRANE - LIFTS THE DAMAGED NACELLE OFF AND HANGS THE SPARE ON")
	_mk(16, CD.x, CD.y + 0.25, 1.2, "NACELLE STAND - DAMAGED NACELLE OFF - SPARE NACELLE ON")


# ------------------------------------------------------------------ weapons prep (static here), crews, hall
static func _prep_t(S: Array) -> void:
	var pt := M.part(S, 1)
	for xx: float in [7.45, 8.55]:
		for yy: float in [1.9, 2.9]:
			bx(pt, xx - 0.05, xx + 0.05, yy - 0.05, yy + 0.05, 0.0, 2.4, YEL)
		bx(pt, xx - 0.05, xx + 0.05, 1.9, 2.9, 2.3, 2.45, YEL)
	robot2(pt, 8.0 + 0.15 * osc(5.0), 1.6, PI * 0.5, 1.6, osc(6.0) * 0.6)
	robot2(pt, 8.0 - 0.15 * osc(5.0, 0.3), 3.2, -PI * 0.5, 1.6, osc(6.0, 0.5) * 0.6, SCREEN)
	_pack_at(S, 8.0, 2.4, 0.56, BLUE)
	for yy: float in [2.22, 2.58]:
		bx(pt, 7.6, 8.4, yy - 0.03, yy + 0.03, 0.42, 0.56, YEL)
	cabinet(pt, 6.75, 7.25, 1.45, 1.75, 1.8, Color8(80, 88, 96))
	fig(S, WORKER, 7.1, 2.05, 1, "act_0" if int(PH * 16.0) % 2 == 0 else "act_1")
	var bands := [RED, BLUE, RED, BLUE, BLUE, RED, RED, BLUE]
	var i := 0
	for cx: float in [SLOT.x, SLOT.x + 1.0]:
		for cy: float in [0.85, 1.5, 2.15, 2.8]:
			for yy: float in [cy - 0.18, cy + 0.18]:
				bx(pt, cx - 0.4, cx + 0.4, yy - 0.03, yy + 0.03, 0.42, 0.56, YEL)
			_pack_at(S, cx, cy, 0.56, bands[i])
			i += 1
	for k in 4:
		cabinet(pt, 9.4 + k * 0.52, 9.86 + k * 0.52, 0.1, 0.42, 2.3, Color8(70, 92, 110), Color8(120, 190, 240))


static func _crew_t(S: Array) -> void:
	var pt := M.part(S, 1)
	platform(pt, XR - 0.2, XR + 0.3, 8.4, 8.8, 2.0)    # boarding stair at the rear spot
	if PH >= 0.93 and PH < 0.99:   # the pilot of the repaired jet walks out from the crew room by the booth and climbs
		if PH < 0.98:
			walk(S, WY.PILOT, [Vector2(3.5, 13.3), Vector2(3.5, 9.2), Vector2(XR - 0.45, 9.2)], ss(0.93, 0.98, PH))
		else:
			fig(S, WY.PILOT, XR - 0.45 + 0.5 * ss(0.98, 0.99, PH), 8.6, 0, "walk_%d" % (int(PH * 128.0) % 6), 2.0 * ss(0.98, 0.99, PH))
	var busy := (PH < 0.12) or (PH > 0.2 and PH < 0.4) or (PH > 0.56 and PH < 0.85)
	fig(S, WORKER, 2.0, 4.75, 2, "act_%d" % (int(PH * 32.0) % 2) if busy else "idle")
	fig(S, WORKER, 11.3, 4.8, 3, "idle")
	walk(S, WORKER, [Vector2(16.4, 8.45), Vector2(19.6, 8.45), Vector2(19.6, 5.3)], 0.5 - 0.5 * osc(1.0))
	walk(S, WORKER, [Vector2(9.0, 4.6), Vector2(11.6, 4.6), Vector2(11.6, 3.4)], 0.5 + 0.5 * osc(1.0, 0.3))
	fig(S, WORKER, 9.3, 8.9, 0, "act_%d" % (int(PH * 32.0) % 2) if (PH > 0.47 and PH < 0.56) or PH > 0.9 else "idle")   # deck crew chief


static func _hall_t(S: Array) -> void:
	_crew_t(S)
	_line(S)
	_bay_t(S)
	_cart_d(S)
	var gate := float(trk([[-0.0001, 0.0], [0.03, 1.0], [0.37, 1.0], [0.40, 0.0], [0.56, 0.0], [0.59, 1.0], [0.82, 1.0], [0.85, 0.0]]))
	gate_frame(S, "w", 5.0, 9.0, gate)
	gate_sill(S, YC, HW)
	deck_rails(S, YC, HW, 10.8)
	var keep := PH   # the storage hangar and store level laid open as in the hangar sheet, held at its seam state
	PH = 0.0
	HG._hroom(S)
	HG._hlift(S)
	HG._hcrane(S)
	HG._hjets(S)
	PH = keep
	_mk(14, 10.6, -7.0, 4.6, "STORAGE HANGAR LAID OPEN - 8 WYVERNS - OWN LIFT TO 16 MORE BELOW - HELD STILL IN THIS LOOP")
	var wd := float(trk([[0.035, 1.0], [0.055, 0.0], [0.17, 0.0], [0.19, 1.0], [0.60, 1.0], [0.62, 0.0], [0.845, 0.0], [0.865, 1.0]]))
	door(S, "n", 5.0, 7.0, wd, 4.5, Color8(82, 90, 84), HAZ_K)
	_cut_wall(S, 0.0)   # fl-wyvern-10: hall north wall cut low along the hangar (door shut all loop), mains flanged
	_mk(28, 9.0, -0.2, 0.75, "HALL NORTH WALL CUT LOW HERE TO SHOW THE HANGAR - DOOR AND MAINS STOP AT THE CUT")
	var pt := M.part(S, 1)
	beacon(pt, 0.45, 4.5, 6.0, gate > 0.02)
	beacon(pt, 0.45, 9.5, 6.0, gate > 0.02)
	_prep_t(S)
	_swap_t(S)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 1, "idle")
	fig(S, WORKER, 2.2, 13.0, 1, "act_0")
	var fe := float(trk([[0.38, 0.0], [0.40, 1.0], [0.42, 1.0], [0.44, 0.0]]))
	fuel_arm(S, 4.6, 9.1, atan2(-1.35, -0.6), fe, 1.5, 3.0)
	_mk(2, 0.0, 7.0, 6.5, "TUBE GATE - OPEN WHILE THE DECK IS OUT - SHUT WHILE IT IS HOME")
	_mk(3, 6.0, 8.3, 2.2, "LONG TWO-JET DECK - JETS LAND ON IT OUT IN THE TUBE AND RIDE IT HOME")
	_mk(4, XR - 1.25, YC, 2.3, "DECK TROLLEY - ROLLS A JET BETWEEN THE FRONT AND REAR SPOTS BY ITS NOSE GEAR")
	_mk(5, 6.1, YC - 1.0, 2.4, "WATER-COOLED BLAST DEFLECTOR - UP WHILE A JET LIFTS FROM THE FRONT SPOT")
	_mk(6, 9.75, YC + 1.05, 3.0, "DECK FUEL ARM - HOT-PIT TOP-UP ON THE REAR SPOT - ENGINES IDLING - PILOT ABOARD")
	_mk(7, 4.6, 9.1, 1.5, "HALL FUEL ARM - COUPLES A JET ON THE FRONT SPOT")
	_mk(22, 1.6, 13.1, 2.9, "LAUNCH CONTROL BOOTH - RECOVERY AND LAUNCH CONTROL")
	_labels.sort_custom(func(a, b): return int(a.n) < int(b.n))   # legend in number order
