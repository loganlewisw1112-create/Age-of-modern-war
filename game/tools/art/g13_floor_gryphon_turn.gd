extends "res://tools/art/g13_floor_gryphon_hangar.gd"
## G13 air wing: UA-02 GRYPHON TURN-ROUND LOOP (owner 2026-12-08: loops cover the full life cycle - return, repair,
## reload, relaunch). The live Gryphon floor with its six-bay storage garage laid open behind the roll door. Two
## Gryphons come back down the central tube each loop: R gets a QUICK TURN on the deck and relaunches; D comes back
## with a scorched lift pod and casualties and takes the DAMAGED branch (repair and refit bay, then the garage). Repair
## takes hours, so the bay is a pipeline: the Gryphon repaired and put away this loop is the one damaged last loop.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=gryphon_turn --frames=0-127 --out=<abs dir>
##
## ---- LOOP TIMING (PH 0..1, 128 frames) -------------------------------------------------------------------------
##  S  (brought out of the garage last loop): stick boards .00-.06 | ramp up .06-.08 | gate opens .065-.09 | deck out
##     .085-.135 | wings out .135-.15 | lifts and climbs out .15-.20
##  R  comes down the tube onto the out deck .195-.24 | wings swept .24-.255 | deck home .255-.305 | gate shut .305-.33
##     QUICK TURN: ramp down .305-.32 | 8 troops off to the main lift .32-.38 | power arm, pod cart, pod-swap robot,
##     prep and weapons lift run one full cycle of the floor's own weapons work over .315-.648 (main PH .95-1.95) |
##     gun belts and flare cartridges carried aboard .385-.44 | 4x4 up its lift and aboard .308-.411 (main .94-1.25)
##     | next stick boards .40-.445 | ramp up .445-.46 | gate .455-.48 | deck out .475-.525 | lifts .54-.585
##  D  comes down smoking .585-.63 | swept .63-.645 | deck home .645-.695 | gate shut .695-.72 | ramp down .70-.715 |
##     casualty on a stretcher to the casualty lift .715-.75, lift down .75-.80, up empty .86-.92 | troops off
##     .72-.775 | repair tug: to the deck .745-.785 | pushes D tail first to the repair bay .79-.90 | jacks up .92-.96
##  D_prev (on the jacks at PH 0): gantry lifts the scorched pod out .02-.17, sets it on the pod bench .17-.24, takes
##     the spare off the spare stand .24-.33 and hangs it .33-.38, pinned .38-.43 | inspection .40-.50 | jacks down
##     .48-.52 | repair tug tows it west .55-.60, pivots it .60-.615, pushes it tail first through the roll door and up the taxi tunnel onto
##     the turntable .615-.67 | turntable turns it .68-.70 | garage tug 2 takes it to bay 5 .70-.72, pivots .72-.74,
##     pushes it in .74-.78 | chargers couple .79-.82 | the scorched pod is rebuilt on the bench .46-.62 and the gantry
##     moves it to the spare stand .64-.74
##  S' (next loop's S) in bay 5: chargers off .33-.35 | garage tug 1 draws it out .36-.41 | pivot .41-.43 | to the
##     wash arch .43-.48 | washed .49-.55, inspected .55-.60 | waits | pushed east to the turntable .79-.83 | turned
##     to face the door .835-.86 | floor tug clamps .885 | south .885-.925 | pivot .925-.945 | west onto the deck
##     .945-.975 | ramp down .975-1.00
##  next sticks walk in from the main lift while the deck is out: .14-.25 (boards R) and .53-.64 (boards S)
##  garage roll door open .58-.62 .. .94-.98
## ---------------------------------------------------------------------------------------------------------------
const B6 := 4                              # bay 5 (fl-gryphon-5: bay 6 is at the east wall; a pivot at its mouth would
                                           # sweep past the wall): S' comes out of it, D_prev goes into it
const RB := Vector2(17.0, 2.35)            # repair spot (body centre, nose west)
const GX := 18.125                         # repair gantry girder over the rear lift pods
const PODY := 3.18                         # the rear-left (scorched) pod's y on the jacked Gryphon
const BENCH := Vector2(18.125, 0.9)        # pod bench (rebuild)
const SPARE := Vector2(18.125, 4.0)        # spare pod stand
const WAIT := Vector2(9.4, 9.3)            # repair tug waiting spot
const D_IN := [Vector2(5.3, 7.0), Vector2(11.2, 7.0), Vector2(13.0, 5.0), Vector2(15.0, 2.7), Vector2(17.0, 2.35)]
const D_OUT := [Vector2(17.0, 2.35), Vector2(14.6, 2.35), Vector2(12.6, 3.6), Vector2(11.5, 4.6)]
const SCORCH := Color8(34, 30, 26)


static func spec() -> Dictionary:
	ATT = true
	HP_Y0 = TT.y
	HP_X = TT.x
	var s := _main_spec()
	s.name = "UA-02 GRYPHON FLOOR - RETURN - REPAIR - RELOAD - RELAUNCH"
	s.file = "floor_gryphon_turn"
	s.frames = 128
	s.key = 47
	s.sub = "TWO RETURNS A LOOP - QUICK TURN ON THE DECK - DAMAGED ONE TO REPAIR THEN THE GARAGE - STORED ONE OUT - 4 M TILE"
	s.hall = _t_hall
	var tb: Array = s.tubes
	tb[0].cross = _t_deck
	tb[1] = {"kind": "shaft", "axis": "n", "rect": [GX0, GX1, GY0, GY1], "gate": [], "deep": false,
		"build": _t_gbuild, "cross": _t_gcross}
	tunnel_tubes(tb)
	tb[2].cross = _t_wlift
	tb[3].cross = _t_vlift
	tb[4].cross = _t_clift
	s.closeups = [
		{"at": [5.5, 6.6, 1.5], "size": [430, 260], "frame": 47, "title": "QUICK TURN - POWER ARM ON - POD SWAP - BELTS AND FLARES - 4X4 AND STICK BOARD"},
		{"at": [17.2, 2.4, 2.5], "size": [430, 260], "frame": 15, "title": "REPAIR AND REFIT BAY - ON JACKS - GANTRY LIFTS THE SCORCHED LIFT POD OUT"},
		{"at": [5.5, 8.6, 1.0], "size": [430, 260], "frame": 93, "title": "DAMAGED RETURN - CASUALTY TO THE LIFT - TROOPS OFF - REPAIR TUG COMES"},
		{"at": [8.0, -7.6, 2.0], "size": [430, 260], "frame": 96, "title": "THE REPAIRED ONE PUSHED INTO BAY 5 - THE STORED ONE WASHED FOR THE DECK"},
	]
	s.strip_at = [8.0, 4.0, 2.0]
	s.strip = [
		{"frame": 19, "text": "THE STORED GRYPHON BROUGHT OUT LAST LOOP LAUNCHES WITH ITS STICK", "at": [-6.0, 7.0, 8.0]},
		{"frame": 29, "text": "R COMES BACK DOWN THE TUBE ONTO THE DECK", "at": [-5.0, 7.0, 5.0]},
		{"frame": 44, "text": "QUICK TURN - TROOPS OFF - POWER TOP-UP - SPENT LAUNCHER POD SWAPPED", "at": [5.5, 6.5, 1.5]},
		{"frame": 53, "text": "BELTS AND FLARES IN - 4X4 AND NEXT STICK ABOARD - RAMP UP - IT RELAUNCHES", "at": [6.5, 7.0, 1.5]},
		{"frame": 79, "text": "D COMES BACK SMOKING - SCORCHED LIFT POD - CASUALTIES ABOARD", "at": [-4.0, 7.0, 4.0]},
		{"frame": 93, "text": "CASUALTY DOWN TO THE HOSPITAL - TROOPS OFF - THE REPAIRED ONE GOES INTO BAY 5", "at": [6.0, 7.0, 1.5]},
		{"frame": 108, "text": "REPAIR TUG PUSHES D INTO THE REPAIR BAY - S COMES OUT OF THE GARAGE", "at": [13.0, 3.0, 2.0]},
		{"frame": 20, "text": "REPAIR BAY - LAST LOOP D ON JACKS - THE GANTRY LIFTS OUT ITS SCORCHED POD", "at": [17.5, 2.4, 2.5]},
	]
	return s


# ================================================================== deck: S launches, R lands / turns / relaunches, D lands
static func _tdx() -> float:
	return float(trk([[0.085, 0.0], [0.135, DXO], [0.255, DXO], [0.305, 0.0], [0.475, 0.0], [0.525, DXO], [0.645, DXO], [0.695, 0.0]]))


static func _tgate() -> float:
	return float(trk([[0.065, 0.0], [0.09, 1.0], [0.305, 1.0], [0.33, 0.0], [0.455, 0.0], [0.48, 1.0], [0.695, 1.0], [0.72, 0.0]]))


## A Gryphon coming down the tube (t0 .. t0 + .045 to the deck), swept on the deck t0 + .045 .. + .06.
static func _down(a: Dictionary, t0: float) -> void:
	a.alt = float(trk([[t0, 30.0], [t0 + 0.045, 0.0]]))
	a.sweep = float(trk([[t0 + 0.045, 0.0], [t0 + 0.06, 1.0]]))
	a.gear = float(trk([[t0 + 0.005, 0.0], [t0 + 0.025, 1.0]]))
	a.thr = float(trk([[t0 + 0.035, 1.0], [t0 + 0.05, 0.25], [t0 + 0.06, 0.0]]))


## Climb-out from the out deck starting t0 (wings out t0 .. +.015, lift +.015 .. +.06), idling from t0 - .07.
static func _up(a: Dictionary, t0: float) -> void:
	a.sweep = float(trk([[t0, 1.0], [t0 + 0.015, 0.0]]))
	a.alt = float(trk([[t0 + 0.015, 0.0], [t0 + 0.06, 30.0]]))
	a.gear = float(trk([[t0 + 0.03, 1.0], [t0 + 0.05, 0.0]]))
	a.thr = float(trk([[t0 - 0.07, 0.0], [t0 - 0.05, 0.25], [t0, 0.25], [t0 + 0.015, 1.0]]))


static func _t_deck(S: Array) -> void:
	var dx := _tdx()
	low_deck(S, 1.5 + dx, 8.0 + dx)
	var pt := M.part(S, 1)
	beacon(pt, 8.0 + dx - 0.25, YC + HW - 0.2, DTOP, (PH > 0.06 and PH < 0.20) or (PH > 0.445 and PH < 0.585))
	var a := _cold()
	a.fan = PH * 64.0
	a.ph = PH * 16.0
	if PH < 0.20:   # S
		a.ramp = float(trk([[0.06, 1.0], [0.08, 0.0]]))
		a.launch = float(trk([[0.05, 0.4], [0.07, 0.0]]))
		_up(a, 0.135)
	elif PH >= 0.195 and PH < 0.585:   # R
		if PH < 0.30:
			_down(a, 0.195)
		else:
			_up(a, 0.525)
		a.ramp = float(trk([[0.305, 0.0], [0.32, 1.0], [0.445, 1.0], [0.46, 0.0]]))
		a.launch = float(trk([[0.31, 0.0], [0.322, 0.4], [0.418, 0.4], [0.431, 0.0]]))
	elif PH >= 0.585 and PH < 0.785:   # D, until the repair tug clamps on (then drawn by the chain)
		_down(a, 0.585)
		a.dmg = 1
		a.ramp = float(trk([[0.70, 0.0], [0.715, 1.0], [0.77, 1.0], [0.785, 0.0]]))
		_scorch(S, PC + dx, YC, DTOP + float(a.alt), PI, 1.0 - ss(0.70, 0.785, PH))
	else:
		return
	plane(S, GR, a, PC + dx, YC, DTOP, PI)
	var k := float(a.thr) * clampf(1.0 - float(a.alt) / 12.0, 0.0, 1.0)
	if k > 0.3:
		for r: float in [1.6, 2.6, 3.6]:
			glow(pt, Vector3(PC + dx, YC, DTOP + 0.05), r + fposmod(PH * 64.0, 1.0) * 0.8, Color(0.75, 0.88, 1.0, 0.12 * k))


## The scorched rear-left lift pod: a sooted sleeve over the pod and, while hot (k), smoke from it.
static func _scorch(S: Array, x: float, y: float, z: float, yaw: float, k: float) -> void:
	var c := Vector2(x, y) + Vector2(cos(yaw), sin(yaw)) * (-4.5 / 4.0) + Vector2(-sin(yaw), cos(yaw)) * (-3.32 / 4.0)
	var pt := M.part(S, 1)
	cz(pt, c.x, c.y, z + 1.4, z + 2.62, 0.64, SCORCH, 12)
	cz(pt, c.x, c.y, z + 2.62, z + 2.66, 0.5, Color8(60, 40, 30), 12)
	for i in 4:
		var u := fposmod(PH * 32.0 + i * 0.25, 1.0)
		if k > 0.05:
			glow(pt, Vector3(c.x - 0.3 * u, c.y + 0.1 * u, z + 2.8 + 2.6 * u), 0.5 + 1.2 * u, Color(0.26, 0.25, 0.24, 0.45 * k * (1.0 - u)))


# ================================================================== one airframe's damaged chain, by age v (3 loops)
##  v .785-.79 on the deck | .79-.90 pushed tail first to the repair bay | .90-1.55 on the jacks | 1.55-1.78 to the
##  garage and into bay 5 | 1.78-2.36 stored in bay 5 | 2.36-2.975 out, washed, to the deck | 2.975-3.0 ramp down
static func _cp(v: float) -> Dictionary:
	var p := RB
	var yaw := PI
	var z := 0.0
	var bx6: float = BXS[B6]
	if v < 0.79:
		p = Vector2(PC, YC)
	elif v < 0.90:
		var q := along(D_IN, float(trk([[0.79, 0.0], [0.80, 0.04], [0.89, 0.96], [0.90, 1.0]], true, v)))
		p = q.p
		yaw = float(q.yaw) + PI
	elif v < 1.55:
		z = 0.9 * (ss(0.92, 0.96, v) - ss(1.48, 1.52, v))
	elif v < 1.60:
		var q2 := along(D_OUT, float(trk([[1.55, 0.0], [1.56, 0.05], [1.59, 0.95], [1.60, 1.0]], true, v)))
		p = q2.p
		yaw = float(q2.yaw)
	elif v < 1.615:
		p = D_OUT[3]
		yaw = lerpf(float(along(D_OUT, 1.0).yaw), PI * 0.5, ss(1.60, 1.615, v))
	elif v < 1.70:
		p = Vector2(TT.x, lerpf(4.6, TT.y, float(trk([[1.615, 0.0], [1.62, 0.05], [1.665, 0.95], [1.67, 1.0]], true, v))))
		yaw = lerpf(PI * 0.5, PI, ss(1.68, 1.70, v))
		if v < 1.67:
			yaw = PI * 0.5
	elif v < 1.74:
		p = TT.lerp(Vector2(bx6, LANE), ss(1.70, 1.72, v))
		yaw = lerpf(PI, PI * 0.5, ss(1.72, 1.74, v))
	elif v < 2.36:
		p = Vector2(bx6, lerpf(LANE, BYC, ss(1.74, 1.77, v)))
		yaw = PI * 0.5
	elif v < 2.48:
		p = Vector2(bx6, lerpf(BYC, LANE, ss(2.36, 2.41, v)))
		yaw = lerpf(PI * 0.5, PI, ss(2.41, 2.43, v))
		if v >= 2.43:
			p = Vector2(lerpf(bx6, WASH.x, ss(2.43, 2.48, v)), LANE)
	elif v < 2.87:
		p = Vector2(WASH.x, LANE).lerp(TT, ss(2.80, 2.835, v))
		yaw = lerpf(PI, PI * 0.5, ss(2.835, 2.86, v))
	else:
		p = TT
		yaw = PI * 0.5
		if v >= 2.87:   # down the taxi tunnel to the deck
			p = Vector2(TT.x, lerpf(TT.y, YC, float(trk([[2.87, 0.0], [2.875, 0.04], [2.92, 0.96], [2.925, 1.0]], true, v))))
		if v >= 2.925:
			p = Vector2(TT.x, YC)
			yaw = lerpf(PI * 0.5, PI, ss(2.925, 2.945, v))
		if v >= 2.945:
			p = Vector2(lerpf(TT.x, PC, float(trk([[2.945, 0.0], [2.95, 0.08], [2.97, 0.92], [2.975, 1.0]], true, v))), YC)
			yaw = PI
	if v < 0.90 or v >= 2.87:
		z += _zd(p, 0.0)
	return {"p": p, "yaw": yaw, "z": z}


static func _cdraw(S: Array, v: float) -> void:
	var f := _cp(v)
	var a := _cold()
	a.fan = PH * 64.0
	if v >= 2.975:
		a.ramp = ss(2.975, 3.0, v)
		a.launch = 0.4 * ss(2.975, 3.0, v)
	if v < 0.79:
		a.ramp = 1.0 - ss(0.77, 0.785, v)
	var fp: Vector2 = f.p
	a.alt = float(f.z) if (v >= 0.90 and v < 1.55) else 0.0
	var z0 := 0.0 if (v >= 0.90 and v < 1.55) else float(f.z)
	plane(S, GR, a, fp.x, fp.y, z0, float(f.yaw))
	if v < 1.13:
		_scorch(S, fp.x, fp.y, z0 + float(a.alt), float(f.yaw), 0.0)
	if v >= 1.78 and v < 2.36:
		_markings(S, fp.x, fp.y, 0.0, float(f.yaw))


static func _ntug(v: float, on := true) -> Dictionary:
	var f := _cp(v)
	var fy := float(f.yaw)
	var p: Vector2 = (f.p as Vector2) + Vector2(cos(fy), sin(fy)) * 2.6
	return {"p": p, "yaw": fy + PI, "on": on, "z": _zd(p, 0.0) if (v < 0.9 or v >= 2.885) else 0.0}


# ================================================================== tugs
static func _rt() -> Dictionary:   # repair tug
	if PH >= 0.55 and PH < 0.67:
		return _ntug(PH + 1.0)
	if PH >= 0.67 and PH < 0.70:   # backs down the tunnel
		return _drive([Vector2(TT.x, TT.y + 2.6), Vector2(TT.x, 1.5)], ss(0.67, 0.70, PH), true)
	if PH >= 0.70 and PH < 0.74:
		return _drive([Vector2(TT.x, 1.5), Vector2(12.2, 5.0), WAIT], ss(0.70, 0.74, PH))
	if PH >= 0.74 and PH < 0.745:
		return {"p": WAIT, "yaw": along([Vector2(12.2, 5.0), WAIT], 1.0).yaw, "on": false}
	if PH >= 0.745 and PH < 0.785:
		var r := _drive([WAIT, Vector2(2.6, 8.5), Vector2(1.7, 7.6), Vector2(2.0, 7.0), Vector2(2.7, 7.0)], ss(0.745, 0.785, PH))
		r["z"] = _zd(r.p, 0.0)
		return r
	if PH >= 0.785 and PH < 0.90:
		return _ntug(PH)
	return {"p": RB + Vector2(-2.6, 0.0), "yaw": 0.0, "on": false}


static func _ft() -> Dictionary:   # the floor tug
	if PH >= 0.825 and PH < 0.865:   # up the tunnel to the turntable
		return _drive([TUG_PARK, Vector2(10.2, 1.0), Vector2(TT.x, 0.9), Vector2(TT.x, TT.y + 2.6)], ss(0.825, 0.865, PH))
	if PH >= 0.865 and PH < 0.975:
		return _ntug(PH + 2.0)
	if PH >= 0.975 or PH < 0.06:
		var tt := clampf((PH - 0.975 if PH >= 0.975 else PH + 0.025) / 0.085, 0.0, 1.0)
		var q := along(TUG_OUT, tt)
		var yaw := float(q.yaw)
		if tt * plen(TUG_OUT) < plen(TUG_OUT, 1):
			yaw += PI
		return {"p": q.p, "yaw": yaw, "on": false, "z": _zd(q.p, 0.0)}
	return {"p": TUG_PARK, "yaw": -PI * 0.5, "on": false}


static func _gt1t() -> Dictionary:   # garage tug 1: S' out of bay 5, wash, turntable
	var b: float = BXS[B6]
	if PH >= 0.33 and PH < 0.36:
		return _drive([P1, Vector2(b, -5.6), Vector2(b, BYC + 2.6)], ss(0.33, 0.36, PH))
	if PH >= 0.36 and PH < 0.835:
		return _ntug(PH + 2.0)
	if PH >= 0.835 and PH < 0.86:
		return _drive([Vector2(TT.x - 2.6, TT.y), Vector2(6.0, -5.6), P1], ss(0.835, 0.86, PH), true)
	return {"p": P1, "yaw": -PI * 0.4, "on": false}


static func _gt2t() -> Dictionary:   # garage tug 2: the repaired one from the turntable into bay 5
	var b: float = BXS[B6]
	if PH >= 0.65 and PH < 0.70:
		return _drive([P2, Vector2(TT.x - 2.6, -5.6), Vector2(TT.x - 2.6, TT.y)], ss(0.65, 0.70, PH))
	if PH >= 0.70 and PH < 0.77:
		return _ntug(PH + 1.0)
	if PH >= 0.77 and PH < 0.80:
		return _drive([Vector2(b, BYC + 2.6), Vector2(b, -5.6), P2], ss(0.77, 0.80, PH), true)
	return {"p": P2, "yaw": PI * 0.9, "on": false}


static func _tug_draw(S: Array, t: Dictionary) -> void:
	ttug(S, t.p, float(t.yaw), float(t.get("z", 0.0)), bool(t.on))


# ================================================================== the garage (turn loop): bay 5 is the working bay
static func _t_gbuild(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 0)
	bx(pt, GX0, GX1, GY0, GY1, -0.3, 0.0, CONC_FLOOR, Vector3.ZERO, {"edge": false})
	for i in BXS.size():
		var x: float = BXS[i]
		var r := [x - 1.1, x + 1.1, BYC - 2.7, BYC + 2.55]
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[1], r[3], r[0], r[3]], [r[0], r[3], r[0], r[2]]]:
			ln(pt, Vector3(e[0], e[1], 0.01), Vector3(e[2], e[3], 0.01), YEL, Vector3(0, 0, 1))
		haz(pt, Vector3(x - 0.5, BYC + 2.55, 0.02), Vector3(x + 0.5, BYC + 2.55, 0.02), 4, Vector3(0, 0, 1))
		mark_floor(pt, x, BYC + 2.2, i + 1)
	for k in 12:
		var x0 := 0.3 + k * 0.9
		ln(pt, Vector3(x0, LANE, 0.01), Vector3(x0 + 0.45, LANE, 0.01), WHITE, Vector3(0, 0, 1))
	cz(pt, TT.x, TT.y, -0.05, 0.04, 2.0, STEEL_D, 24)
	cz(pt, TT.x, TT.y, 0.04, 0.06, 1.9, Color8(70, 74, 76), 24)
	var tp := M.part(S, 1)
	for i in BXS.size():
		_pedestal(tp, BXS[i], 1.0 if i != B6 else 1.0 - ss(0.33, 0.35, PH) + ss(0.79, 0.82, PH))
		if i != B6:
			_stored(S, BXS[i], BYC)
	for x: float in [2.0, 4.2, 6.4, 8.6, 10.8]:
		cz(pt, x, GY0 + 0.15, 6.0, 6.5, 0.12, RED, 8)
	ln(pt, Vector3(GX0 + 0.3, GY0 + 0.05, 6.8), Vector3(GX1 - 0.3, GY0 + 0.05, 6.8), RED, Vector3(0, 1, 0))
	platform(tp, 0.0, 0.8, -5.6, -5.15, 2.2)
	bx(tp, 1.2, 1.8, -5.6, -5.2, 0.2, 0.9, Color8(70, 90, 70))
	bx(tp, 1.25, 1.75, -5.55, -5.25, 0.9, 1.3, OLIVE)
	for x: float in [TNX[0] + 0.15, TNX[1] - 0.15]:   # wing-sweep gauge at the tunnel head
		bx(tp, x - 0.08, x + 0.08, -4.1, -3.9, 0.0, 7.0, YEL)
		haz(tp, Vector3(x - 0.08, -3.9, 0.5), Vector3(x - 0.08, -3.9, 6.5), 12, Vector3(0, 1, 0))
	bx(tp, TNX[0] + 0.05, TNX[1] - 0.05, -4.08, -3.92, 6.85, 7.05, STEEL_D)
	for s: float in [-1.0, 1.0]:
		bx(tp, WASH.x - 0.12, WASH.x + 0.12, LANE + s * 1.3 - 0.1, LANE + s * 1.3 + 0.1, 0.0, 7.2, STEEL)
	bx(tp, WASH.x - 0.12, WASH.x + 0.12, LANE - 1.4, LANE + 1.4, 7.2, 7.5, STEEL_D)
	_tunnel(pt, tp)
	fig(S, WORKER, 1.5, -5.0, 3, "act_0" if osc(8.0, 0.3) > 0.0 else "act_1")
	fig(S, WORKER, 0.4, -5.38, 1, "idle", 2.2)
	if PH >= 0.55 and PH < 0.60:
		fig(S, WORKER, WASH.x - 1.0, LANE + 1.55, 1, "act_0" if osc(32.0) > 0.0 else "act_1")
		fig(S, WORKER, WASH.x + 1.6, LANE + 1.55, 1, "act_1" if osc(32.0) > 0.0 else "act_0")
	if (PH >= 0.325 and PH < 0.355) or (PH >= 0.785 and PH < 0.825):
		fig(S, WORKER, BXS[B6] + 1.45, BYC + 1.3, 2, "act_0")


static func _t_gcross(S: Array) -> void:
	for t: Dictionary in [_rt(), _ft(), _gt1t(), _gt2t()]:
		_tug_draw(S, t)
	ttug(S, BS.LT_PARK, PI * 0.25, 0.0, false)   # the line tug stays parked this loop
	for v: float in [PH, PH + 1.0, PH + 2.0]:
		if v >= 0.785 and v < 3.0:
			_cdraw(S, v)
	var pt := M.part(S, 1)
	var wet := ss(0.49, 0.50, PH) - ss(0.54, 0.55, PH)
	if wet > 0.05:
		for k in 9:
			var y := LANE - 1.2 + k * 0.3
			ln(pt, Vector3(WASH.x, y, 7.15), Vector3(WASH.x + 0.1 * osc(32.0, k * 0.1), y, 4.4), Color(0.75, 0.88, 1.0, 0.55 * wet))
		glow(pt, Vector3(WASH.x, LANE, 0.02), 1.6, Color(0.6, 0.8, 1.0, 0.18 * wet))
	var rot := ss(0.68, 0.685, PH) * (1.0 - ss(0.70, 0.705, PH)) + ss(0.835, 0.84, PH) * (1.0 - ss(0.86, 0.865, PH))
	if rot > 0.02:
		glow(pt, Vector3(TT.x, TT.y, 0.07), 2.0, Color(1.0, 0.8, 0.3, 0.12))


# ================================================================== the floor's own weapons work, re-timed
## Main-floor phase for the deck side, prep and weapons lift: one full cycle (.95 -> 1.95) over the quick turn.
static func _mw() -> float:
	return fposmod(0.95 + clampf((PH - 0.3153) / 0.3325, 0.0, 1.0), 1.0)


## Main-floor phase for the vehicle lift and the 4x4: .94 -> 1.25 over .308-.411, else .5 (lift flush, 4x4 aboard).
static func _mv() -> float:
	if PH >= 0.308 and PH < 0.411:
		return fposmod(0.94 + (PH - 0.308) / 0.103 * 0.31, 1.0)
	return 0.5


static func _at(f: Callable, ph: float, S: Array) -> void:
	var keep := PH
	PH = ph
	f.call(S)
	PH = keep


static func _t_wlift(S: Array) -> void:
	_at(_wlift_cross, _mw(), S)


static func _t_vlift(S: Array) -> void:
	_at(_vlift_cross, _mv(), S)


static func _t_clift(S: Array) -> void:
	var z := float(trk([[0.75, 0.0], [0.80, -6.0], [0.86, -6.0], [0.92, 0.0]]))
	lift_platform(S, 3.05, 4.95, 10.05, 11.95, z, Color8(70, 90, 80))
	if PH >= 0.75 and PH < 0.81:
		gurney(S, 4.0, 11.1, PI * 0.5, true, z)
		fig(S, MEDIC, 4.0, 10.45, 2, "idle", z)


# ================================================================== the hall
static func _t_hall(S: Array) -> void:
	gate_frame(S, "w", 5.0, 9.0, _tgate())
	deck_rails(S, YC, HW, 8.0)
	_sill(S)
	door(S, "n", 10.0, 13.0, float(trk([[0.58, 0.0], [0.62, 1.0], [0.94, 1.0], [0.98, 0.0]])), 6.5)
	door(S, "n", 5.0, 7.0, float(trk([[0.14, 0.0], [0.20, 1.0], [0.86, 1.0], [0.92, 0.0]], false, _mw())), 4.5, Color8(82, 90, 84), HAZ_K)
	wall_services(S, [[10, 13], [5, 7]], [[5, 9]])
	var pt := M.part(S, 1)
	beacon(pt, 0.4, 4.6, 6.2, _tgate() > 0.05)
	booth(pt, 0.2, 3.0, 12.4, 13.8, Vector3(1, 0, 0))
	fig(S, WORKER, 1.0, 13.0, 0, "act_0" if osc(8.0) > 0.0 else "act_1")
	fig(S, WORKER, 2.2, 13.0, 0, "idle")
	_at(_deck_side, _mw(), S)
	_at(_prep, _mw(), S)
	_at(_vehicle, _mv(), S)
	_at(_ready_room, 0.25, S)
	_t_troops(S)
	_t_casualty(S)
	_line(S)
	_t_repair(S)
	_t_crews(S)
	var Sg: Array = []
	_t_gbuild(Sg, {})
	_t_gcross(Sg)
	var gp := M.part(Sg, 0)
	var rk := Color8(66, 60, 52)   # cut rock edges (as the hangar view)
	bx(gp, GX1, GX1 + 0.35, GY0 - 0.3, -8.0, -1.4, 0.1, rk)
	bx(gp, 14.0, 14.35, -8.0, -5.0, -1.4, 0.1, rk)
	bx(gp, TNX[1], TNX[1] + 0.35, -5.0, -0.5, -1.4, 0.1, rk)
	bx(gp, GX0, TNX[0], GY1, GY1 + 0.3, -1.4, 0.1, rk)
	S.append_array(open_cut(Sg))
	_t_labels()


# ================================================================== troops, casualty
const T_OUT := [Vector2(6.25, 9.95), Vector2(6.25, 9.5), Vector2(7.7, 8.9), Vector2(7.7, 7.0), Vector2(6.35, 7.0)]
const T_IN := [Vector2(4.9, 5.15), Vector2(5.0, 9.45), Vector2(6.25, 9.5), Vector2(6.25, 10.0)]
const T_OFF := [Vector2(6.35, 7.0), Vector2(7.7, 7.0), Vector2(8.6, 7.0), Vector2(8.6, 4.4), Vector2(4.7, 4.4)]


## Soldier i of a stick that walks in from the main lift at arr (+.012 i) and boards at brd (+.006 i).
static func _sold(S: Array, i: int, arr: float, brd: float) -> void:
	var u := PH
	if brd > 1.0 and u < arr:
		u += 1.0
	var a0 := arr + 0.012 * i
	var b0 := brd + 0.006 * i
	var lp := Vector2(LINE_X, LINE_Y0 + LINE_DY * i)
	if u < a0 or u >= b0 + 0.045:
		return
	if u < a0 + 0.06:
		var pts: Array = T_IN.duplicate()
		pts.append(lp)
		var t := (u - a0) / 0.06
		walk(S, TROOP, pts, t, _zd(along(pts, t).p, _tdx()))
	elif u < b0:
		fig(S, TROOP, lp.x, lp.y, face_k(-PI * 0.5), "idle")
	else:
		var pts2: Array = [lp]
		pts2.append_array(T_OUT)
		var t2 := (u - b0) / 0.045
		walk(S, TROOP, pts2, t2, _zd(along(pts2, t2).p, 0.0, true))


static func _t_troops(S: Array) -> void:
	for i in 8:
		_sold(S, i, 0.53, 1.0)      # boards S at the start of the next loop
		_sold(S, i, 0.14, 0.40)     # boards R
		for t0: float in [0.318, 0.72]:   # off R / off D, to the main lift
			var u := PH - t0 - 0.005 * i
			if u >= 0.0 and u < 0.05:
				walk(S, TROOP, T_OFF, u / 0.05, _zd(along(T_OFF, u / 0.05).p, 0.0, true))
	# gun belts to the chin gun, flare cartridges to the dispensers (.385-.44)
	var tb := float(trk([[0.385, 0.0], [0.41, 1.0], [0.425, 1.0], [0.44, 0.0]], true))
	if PH >= 0.385 and PH < 0.44:
		var p1 := [Vector2(5.6, 4.45), Vector2(4.0, 4.45), Vector2(3.2, 5.5)]
		walk(S, WORKER, p1, tb, 0.0, "act_0" if osc(64.0) > 0.0 else "act_1")
		var q1: Vector2 = along(p1, tb).p
		if PH < 0.41:
			bx(M.part(S, 1), q1.x - 0.06, q1.x + 0.06, q1.y - 0.05, q1.y + 0.05, 0.9, 1.15, OLIVE)
		var p2 := [Vector2(5.9, 4.4), Vector2(7.2, 4.4), Vector2(7.6, 5.55)]
		walk(S, WORKER, p2, tb, 0.0, "act_1" if osc(64.0) > 0.0 else "act_0")
		var q2: Vector2 = along(p2, tb).p
		if PH < 0.41:
			bx(M.part(S, 1), q2.x - 0.05, q2.x + 0.05, q2.y - 0.05, q2.y + 0.05, 0.9, 1.1, Color8(150, 128, 60))
	else:
		fig(S, WORKER, 5.6, 4.45, 2, "idle")
		fig(S, WORKER, 5.9, 4.4, 2, "act_0" if osc(16.0) > 0.0 else "idle")


static func _t_casualty(S: Array) -> void:
	if PH < 0.715 or PH >= 0.75:
		return
	var path := [Vector2(7.3, 7.0), Vector2(8.0, 7.6), Vector2(8.0, 9.45), Vector2(4.0, 9.55), Vector2(4.0, 11.1)]
	var t := ss(0.715, 0.75, PH)
	var q := along(path, t)
	var p: Vector2 = q.p
	var yaw := float(q.yaw)
	var z := _zd(p, 0.0, true)
	gurney(S, p.x, p.y, yaw, true, z)
	var bk := p - Vector2(cos(yaw), sin(yaw)) * 0.62
	fig(S, MEDIC, bk.x, bk.y, face_k(yaw), "walk_%d" % (int(PH * 256.0) % 6), _zd(bk, 0.0, true))
	var fr := p + Vector2(cos(yaw), sin(yaw)) * 0.6
	fig(S, MEDIC, fr.x, fr.y, face_k(yaw), "walk_%d" % ((int(PH * 256.0) + 3) % 6), _zd(fr, 0.0, true))


# ================================================================== repair and refit bay (pipeline: last loop's D)
static func _hook() -> Vector2:   # (y, z) of the gantry hook
	var k := [[0.02, Vector2(2.6, 6.6)], [0.05, Vector2(PODY, 6.6)], [0.08, Vector2(PODY, 4.5)], [0.13, Vector2(PODY, 4.5)],
		[0.17, Vector2(PODY, 6.9)], [0.21, Vector2(BENCH.y, 6.9)], [0.235, Vector2(BENCH.y, 3.6)], [0.25, Vector2(BENCH.y, 3.6)],
		[0.27, Vector2(BENCH.y, 6.6)], [0.29, Vector2(SPARE.y, 6.6)], [0.31, Vector2(SPARE.y, 3.6)], [0.32, Vector2(SPARE.y, 3.6)],
		[0.34, Vector2(SPARE.y, 6.9)], [0.36, Vector2(PODY, 6.9)], [0.38, Vector2(PODY, 4.5)], [0.43, Vector2(PODY, 4.5)],
		[0.45, Vector2(PODY, 6.6)], [0.47, Vector2(2.6, 6.6)], [0.64, Vector2(2.6, 6.6)], [0.66, Vector2(BENCH.y, 6.6)],
		[0.68, Vector2(BENCH.y, 3.6)], [0.69, Vector2(BENCH.y, 3.6)], [0.71, Vector2(BENCH.y, 6.9)], [0.73, Vector2(SPARE.y, 6.9)],
		[0.75, Vector2(SPARE.y, 3.6)], [0.76, Vector2(SPARE.y, 3.6)], [0.78, Vector2(SPARE.y, 6.6)], [0.80, Vector2(2.6, 6.6)]]
	return trk(k)


## A loose maglev lift pod standing on its end (3 m, 1.2 m across), bottom at z.
static func _lpod(pt: Dictionary, x: float, y: float, z: float, col: Color) -> void:
	cz(pt, x, y, z, z + 3.0, 0.6, col, 14)
	cz(pt, x, y, z + 2.9, z + 3.02, 0.48, Color8(30, 34, 38), 14)
	for zz: float in [z + 0.8, z + 1.6]:
		cz(pt, x, y, zz, zz + 0.06, 0.61, GR.MAG_D, 14)


static func _t_repair(S: Array) -> void:
	var pt := M.part(S, 1)
	var v := PH + 1.0 if PH < 0.90 else PH
	var jz := 0.9 * (ss(0.92, 0.96, v) - ss(1.48, 1.52, v)) if v >= 0.90 else 0.0
	for q: Vector2 in [Vector2(RB.x - 1.4, RB.y), Vector2(RB.x + 1.2, RB.y), Vector2(RB.x, RB.y - 0.6), Vector2(RB.x, RB.y + 0.6)]:
		cz(pt, q.x, q.y, 0.0, 0.25, 0.3, YEL, 8)
		cz(pt, q.x, q.y, 0.25, 0.6 + jz, 0.09, STEEL_L, 6)
	var hk := _hook()
	gantry(pt, GX, 0.45, 4.25, 7.0, hk.x, hk.y)
	platform(pt, 17.0, 17.7, 3.6, 4.2, 2.6, false)
	for c: Vector2 in [BENCH, SPARE]:
		bx(pt, c.x - 0.2, c.x + 0.2, c.y - 0.2, c.y + 0.2, 0.0, 0.5, YEL)
	var fix := ss(0.46, 0.62, PH)
	var reb := SCORCH.lerp(GR.UD, fix)
	if PH >= 0.13 and PH < 0.235:
		_lpod(pt, GX, hk.x, hk.y - 3.1, SCORCH)
	elif PH >= 0.235 and PH < 0.69:
		_lpod(pt, BENCH.x, BENCH.y, 0.5, reb)
	elif PH >= 0.69 and PH < 0.75:
		_lpod(pt, GX, hk.x, hk.y - 3.1, GR.UD)
	if PH >= 0.75 or PH < 0.31:
		_lpod(pt, SPARE.x, SPARE.y, 0.5, GR.UD)
	elif PH < 0.38:
		_lpod(pt, GX, hk.x, hk.y - 3.1, GR.UD)
	var busy := PH > 0.46 and PH < 0.62
	var tip := robot2(pt, BENCH.x - 0.75, BENCH.y, 0.0, 1.3, (0.3 + 0.5 * osc(48.0)) if busy else -0.6)
	if busy:
		glow(pt, tip, 0.35, Color(1.0, 0.85, 0.5, 0.7))
	if PH > 0.60 and PH < 0.64:
		glow(pt, Vector3(BENCH.x, BENCH.y, 3.6), 1.2 + 0.4 * fposmod(PH * 128.0, 1.0), Color(0.75, 0.88, 1.0, 0.25))
	for i in 3:
		bx(pt, 14.6 + i * 0.35, 14.9 + i * 0.35, 0.5, 0.8, 0.0, 0.5 + 0.2 * (i % 2), OLIVE_D)
	cabinet(pt, 19.3, 19.9, 1.6, 2.2, 2.0, Color8(80, 88, 96))
	var wrk := (PH > 0.08 and PH < 0.13) or (PH > 0.38 and PH < 0.43)
	fig(S, WORKER, 17.45, 3.85, 1, ("act_0" if osc(64.0) > 0.0 else "act_1") if wrk else "idle", 2.6)
	fig(S, WORKER, BENCH.x - 0.4, BENCH.y + 0.5, 6, "act_1" if busy and osc(32.0) > 0.0 else "idle")
	if PH >= 0.40 and PH < 0.50:
		walk(S, WORKER, [Vector2(15.0, 4.3), Vector2(15.0, 1.2), Vector2(16.3, 1.2)], ss(0.40, 0.50, PH), 0.0, "act_0")
	else:
		fig(S, WORKER, 19.6, 2.9, 4, "act_0" if osc(16.0) > 0.0 else "idle")


static func _t_crews(S: Array) -> void:
	fig(S, WORKER, 19.0, 5.9, 4, "act_0" if osc(10.0) > 0.0 else "idle")
	fig(S, WORKER, 13.9, 11.0, 4, "act_1" if osc(8.0, 0.3) > 0.0 else "act_0")
	fig(S, WORKER, 19.5, 11.6, 4, "act_0")
	fig(S, WORKER, 5.5, 1.7, 2, "act_0" if osc(12.0) > 0.0 else "act_1")
	walk(S, WORKER, [Vector2(14.6, 9.5), Vector2(19.6, 9.5), Vector2(19.6, 8.6)], float(trk([[0.1, 0.0], [0.45, 1.0], [0.55, 1.0], [0.9, 0.0]], true)))


static func _t_labels() -> void:
	mark(2, 3.0, 7.0, 1.2, "LOW HEAVY DECK - RUNS OUT FOR EACH LAUNCH AND EACH RECOVERY - RIDES HOME WITH THE RETURNER")
	mark(3, 0.0, 5.2, 6.0, "BLAST GATE TO THE TUBE - OPEN ONLY WHILE THE DECK IS OUT")
	mark(4, 4.6, 9.15, 3.2, "POWER TOP-UP ARM - COUPLES DURING THE QUICK TURN - MAGLEV PODS NEED NO FUEL")
	mark(5, 5.6, 4.95, 3.4, "POD-SWAP ROBOT AND POD CART - SPENT 4-TUBE LAUNCHER POD OUT - SEALED FRESH POD IN")
	mark(6, 5.6, 4.45, 1.9, "GUN BELTS TO THE CHIN GUN AND FLARE CARTRIDGES TO THE DISPENSERS - CARRIED FROM THE PREP RACKS")
	mark(7, 6.0, 0.0, 4.8, "WEAPONS LIFT - FRESH LAUNCHER POD UP FOR THE QUICK TURN - THE SPENT ONE GOES DOWN")
	mark(8, 11.0, 8.5, 0.6, "VEHICLE LIFT - THE NEXT 4X4 COMES UP - IS FUELLED - DRIVES UP THE RAMP")
	mark(9, 6.25, 10.8, 0.3, "READY ROOM - EACH NEXT STICK WALKS IN WHILE THE DECK IS OUT AND BOARDS IN ORDER")
	mark(10, 8.6, 5.6, 0.3, "TROOPS OFF BOTH RETURNERS - DOWN THE RAMP AND ROUND TO THE MAIN LIFT")
	mark(11, 4.0, 11.0, 0.4, "CASUALTY LIFT - WOUNDED OFF THE DAMAGED ONE GO STRAIGHT DOWN TO THE HOSPITAL FLOOR")
	mark(12, RB.x - 2.6, RB.y, 0.8, "REPAIR TUG - PUSHES THE DAMAGED ONE TAIL FIRST TO THE BAY - LATER TOWS IT TO THE GARAGE")
	mark(13, RB.x + 1.2, RB.y, 0.4, "FOUR SCREW JACKS - TAKE THE WEIGHT OFF THE GEAR FOR THE POD CHANGE")
	mark(14, GX, 0.45, 7.0, "REPAIR GANTRY OVER THE REAR LIFT PODS - SCORCHED POD OUT - SPARE POD IN")
	mark(15, BENCH.x, BENCH.y, 3.6, "POD BENCH - A ROBOT REBUILDS THE SCORCHED POD - FAN TEST - IT IS THE NEXT SPARE")
	mark(16, 11.5, 0.0, 6.6, "ROLL-UP BLAST DOOR TO THE TAXI TUNNEL AND HANGAR - REPAIRED ONE IN - STORED ONE OUT")
	mark(17, TT.x + 1.6, TT.y + 0.6, 0.3, "TURNTABLE AT THE HEAD OF THE TAXI TUNNEL - TURNS EACH GRYPHON IN PLACE - CLEAR OF THE BAYS")
	mark(18, BXS[B6], BYC, 5.5, "BAY 5 - THE REPAIRED GRYPHON GOES IN TO CHARGE - THE STORED ONE CAME OUT OF IT")
	mark(19, 6.4, BYC, 7.6, "STORAGE HANGAR UP THE TAXI TUNNEL - SIX BAYS - WINGS SWEPT - A CHARGER REEL AT EVERY BAY")
	mark(20, WASH.x, LANE - 1.3, 7.5, "WASH AND INSPECTION ARCH - THE STORED ONE IS WASHED AND CHECKED BEFORE THE DECK")
	mark(21, P2.x, P2.y, 1.2, "TWO GARAGE TUGS - ONE STOWS THE REPAIRED ONE - ONE BRINGS THE STORED ONE OUT")
	mark(22, TUG_PARK.x, TUG_PARK.y, 1.0, "FLOOR TUG - TOWS THE STORED ONE FROM THE TURNTABLE ONTO THE DECK")
	_labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))
