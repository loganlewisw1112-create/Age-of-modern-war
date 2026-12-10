extends "res://tools/art/g13_floor_gryphon.gd"
## G13 air wing: the UA-02 GRYPHON FLOOR with its production line running (owner 2026-12-08: "need to see the
## gryphons being built and moving down their production line realistically"). Same floor, same layout; the deck,
## hangar, prep and ready-room story is held at Ready (main script FRZ) so the eye follows the build.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=gryphon_build --frames=0-47 --out=<abs dir>
##
## ---- LOOP TIMING (PH 0..1, 48 frames): one takt; every station pulses once -----------------------------
##  PULSE  .00-.06 station 2 airframe rides AGV A north to station 3 (lowered onto its gear .06-.09)
##         .03-.10 station 1 shell rides AGV B east to station 2 | AGV A drives back to station 1 .10-.21
##  ST 1   bare sections: gantry sets the centre and front frame sections on the jig towers .10-.19, the keel and
##         rear sections .23-.31 | robots skin it, panel by panel .31-.55 | swing-wing carry-through box lowered
##         .53-.63 | outer wing panels hung and pinned .66-.77 (left) .81-.89 (right) | final riveting to 1.00
##  ST 2   four maglev lift pods raised on scissor tables and fitted .12-.36 | launchers slid in .38-.46 |
##         wiring loom to the test cabinet .46-.90, launcher slide and tilt test .60-.86 | tables fetch the next
##         pods from the stands .50-.92
##  ST 3   wing-swing test .12-.30 | lift-pod run-up .32-.48 | ramp cycle .50-.60 | markings sprayed .62-.74 |
##         line tug: to the nose .74-.79, clamps, pulls west .80-.90, pivots on the apron .90-.97, pushes it tail
##         first into the hangar .97-1.06 (Stowed), backs out .06-.09, home .09-.16 | hangar door .88-.94 / 1.09-1.15
## ------------------------------------------------------------------------------------------------------

const S1 := Vector2(11.5, 11.75)
const S2 := Vector2(17.2, 11.75)
const S3 := Vector2(17.2, 7.0)
const LT_PARK := Vector2(14.9, 5.0)
const AGV_BACK := [Vector2(17.2, 7.0), Vector2(13.2, 7.0), Vector2(13.2, 9.5), Vector2(12.1, 10.7), Vector2(11.5, 11.75)]
const HUL := [[-10.0, 0.45, 3.8, 0.4], [-7.5, 1.55, 3.1, 1.25], [-4.5, 2.0, 2.5, 1.85], [-0.6, 1.98, 2.48, 1.81],
	[3.3, 1.97, 2.47, 1.78], [7.2, 1.95, 2.45, 1.75]]
const SKIN_ORDER := [2, 3, 1, 4, 0, 5]   # panel k joins HUL[k]..HUL[k+1]; 5 = nose


static func spec() -> Dictionary:
	BUILD = true
	LINE_FN = _line_build
	HDOOR_FN = _bdoor
	var s := _main_spec()
	s.name = "UA-02 GRYPHON FLOOR - PRODUCTION LINE"
	s.file = "floor_gryphon_build"
	s.frames = 48
	s.key = 26
	s.sub = "THE GRYPHON FLOOR WITH ITS 3-STATION PULSE LINE RUNNING - DECK HELD AT READY - 4 M TILE - A 1.8 M SOLDIER IS 18 PX"
	var tb: Array = s.tubes
	tb[0].cross = _fz_deck
	tb[1].cross = _b_hangar
	tb[2].cross = _fz_wlift
	tb[3].cross = _fz_vlift
	tb[4].cross = _fz_clift
	s.closeups = [
		{"at": [11.5, 11.6, 2.5], "size": [430, 260], "frame": 20, "title": "STATION 1 - SKIN PANELS RIVETED ONTO THE FRAME SECTIONS ON THE JIG TOWERS"},
		{"at": [11.8, 11.6, 3.5], "size": [430, 260], "frame": 34, "title": "STATION 1 - GANTRY HANGS AN OUTER WING PANEL ON THE CARRY-THROUGH BOX"},
		{"at": [17.2, 11.6, 2.0], "size": [430, 260], "frame": 10, "title": "STATION 2 - LIFT PODS RAISED ON SCISSOR TABLES AND FITTED"},
		{"at": [14.5, 6.0, 2.0], "size": [430, 260], "frame": 45, "title": "STATION 3 OUTPUT - LINE TUG PIVOTS THE NEW GRYPHON INTO THE HANGAR"},
	]
	s.strip_at = [14.0, 9.0, 2.0]
	s.strip = [
		{"frame": 2, "text": "PULSE - EVERY AIRFRAME MOVES ON ONE STATION ON ITS SELF-DRIVING CART", "at": [15.0, 10.0, 2.0]},
		{"frame": 7, "text": "STATION 1 STARTS AGAIN AS BARE FRAME SECTIONS SET ON THE JIG TOWERS BY THE GANTRY", "at": [11.5, 11.8, 2.0]},
		{"frame": 21, "text": "ROBOTS DRILL AND RIVET THE SKIN PANELS ON - PANEL BY PANEL", "at": [11.5, 11.8, 2.0]},
		{"frame": 35, "text": "THE SWING-WING CARRY-THROUGH BOX IS ON - THE GANTRY HANGS THE OUTER WING PANELS", "at": [11.8, 11.8, 3.0]},
		{"frame": 9, "text": "STATION 2 - SCISSOR TABLES RAISE THE FOUR MAGLEV LIFT PODS INTO PLACE", "at": [17.2, 11.8, 2.0]},
		{"frame": 30, "text": "LAUNCHERS IN - WIRING LOOM TO THE TEST CABINET - LAUNCHER SLIDE AND TILT TEST", "at": [17.2, 11.8, 2.0]},
		{"frame": 12, "text": "STATION 3 - WING-SWING TEST - THEN LIFT-POD RUN-UP - RAMP CYCLE - MARKINGS", "at": [17.2, 7.0, 2.5]},
		{"frame": 46, "text": "THE FINISHED GRYPHON IS PUSHED TAIL FIRST INTO THE HANGAR - STOWED", "at": [12.0, 3.0, 2.0]},
	]
	return s


static func _bdoor(ph: float) -> float:
	return float(trk([[0.09, 1.0], [0.15, 0.0], [0.88, 0.0], [0.94, 1.0]], false, ph))


static func _fz(f: Callable, S: Array) -> void:
	var ph := PH
	PH = FRZ
	f.call(S)
	PH = ph


static func _fz_deck(S: Array) -> void:
	_fz(_deck_cross, S)


static func _fz_wlift(S: Array) -> void:
	_fz(_wlift_cross, S)


static func _fz_vlift(S: Array) -> void:
	_fz(_vlift_cross, S)


static func _fz_clift(S: Array) -> void:
	_fz(_clift_cross, S)


# ================================================================== a Gryphon airframe in build
## Body pose at tile (x, y), its origin z metres up, facing yaw (as plane()).
static func _bt(x: float, y: float, z: float, yaw: float) -> Dictionary:
	return M.sub(_T, w(Vector3(x, y, z)), yaw)


static func _oct_at(f: float) -> Array:
	for k in HUL.size() - 1:
		var a: Array = HUL[k]
		var b: Array = HUL[k + 1]
		if f >= float(a[0]) and f <= float(b[0]):
			var u := (f - float(a[0])) / (float(b[0]) - float(a[0]))
			return [lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u)]
	return [1.95, 2.45, 1.75] if f > 0.0 else [0.45, 3.8, 0.4]


## Bare frame section: keel beam, ring frames every 1.5 m and stringers between f0 and f1 (body metres).
static func _frames(pt: Dictionary, T: Dictionary, f0: float, f1: float) -> void:
	var fc := Color8(150, 156, 150)
	L.bx(pt, T, f0, f1, -0.3, 0.3, 0.6, 0.85, L.rp(Color8(110, 116, 112)))
	var n := maxi(1, int((f1 - f0) / 1.5))
	var prev := PackedVector2Array()
	for i in n + 1:
		var f := lerpf(f0, f1, float(i) / n)
		var o := _oct_at(minf(f, 7.2))
		var q: PackedVector2Array = GR.A._oct(o[0], o[1], o[2])
		for k in q.size():
			var p0: Vector2 = q[k]
			var p1: Vector2 = q[(k + 1) % q.size()]
			L.rod(pt, T, Vector3(f, p0.x, p0.y), Vector3(f, p1.x, p1.y), 0.06, L.rp(fc), 4)
			if not prev.is_empty() and k % 2 == 0:
				L.rod(pt, T, Vector3(f, p0.x, p0.y), Vector3(lerpf(f0, f1, float(i - 1) / n), (prev[k] as Vector2).x, (prev[k] as Vector2).y), 0.04, L.rp(fc), 4)
		prev = q


## Skin panel k (0..4 between HUL stations, 5 = the nose with its glazing), with the sponsons and tail on their panels.
static func _skin(pt: Dictionary, T: Dictionary, k: int, h: Array) -> void:
	if k == 5:
		GR._nose(pt, T, h, false)
		return
	var a: Array = HUL[k]
	var b: Array = HUL[k + 1]
	M.loft(pt, T, [[float(a[0]), GR.A._oct(a[1], a[2], a[3])], [float(b[0]), GR.A._oct(b[1], b[2], b[3])]], h, {"cap0": k == 0, "cap1": false})
	if k == 2 or k == 3:
		for s: float in [-1.0, 1.0]:
			GR.A._bxs(pt, T, maxf(-2.6, float(a[0])), minf(2.6, float(b[0])), s * 1.85, s * 2.4, 0.6, 1.5, h, Vector3(0.4, 0.4, 0.0))
	if k == 0:   # fin and tailplane
		M.prism(pt, T, [Vector3(-7.7, -0.11, 4.15), Vector3(-10.1, -0.11, 4.05), Vector3(-10.75, -0.11, 6.3), Vector3(-9.55, -0.11, 6.3)], Vector3(0, 0.22, 0), h)
		GR.A._plate(pt, T, [Vector3(-9.35, 0.0, 6.42), Vector3(-10.15, 2.8, 6.42), Vector3(-10.75, 2.8, 6.42), Vector3(-10.9, 0.0, 6.42),
			Vector3(-10.75, -2.8, 6.42), Vector3(-10.15, -2.8, 6.42)], 0.14, h)


## Swing-wing carry-through box with its glove plates, and the outer panels hung (wl, wr) swept for stowage.
static func _wingbox(pt: Dictionary, T: Dictionary, h: Array) -> void:
	L.bx(pt, T, -2.8, 3.2, -1.4, 1.4, 4.0, 4.6, h, Vector3(0.9, 0.6, 0.2))
	for s: float in [-1.0, 1.0]:
		GR.A._plate(pt, T, [Vector3(3.0, s * 1.0, 4.75), Vector3(1.4, s * 2.8, 4.75), Vector3(-2.6, s * 2.8, 4.75), Vector3(-2.6, s * 1.0, 4.75)], 0.28, h)
		GR.A._disc(pt, T, Vector3(0.2, s * 2.6, 5.02), Vector3(0, 0, 1), 0.4, GR.STEEL_D, 12)


static func _outer(pt: Dictionary, T: Dictionary, s: float, h: Array) -> void:
	var Tw: Dictionary = GR.A._pv(T, Vector3(0.2, s * 2.6, 5.0), Vector3.ZERO, s * 1.35)
	GR.A._plate(pt, Tw, [Vector3(1.4, s * 2.8, 5.0), Vector3(-2.0, s * 12.6, 4.88), Vector3(-3.8, s * 12.6, 4.88), Vector3(-2.2, s * 2.8, 5.0)], 0.26, h)
	GR.A._haz(pt, Tw, Vector3(1.4, s * 2.85, 5.01), Vector3(-2.2, s * 2.85, 5.01), 10, Vector3(0, 0, 1))


## The whole airframe in build at (x, y) on its cart (origin 0.55 m up), nose west. st: frames (4 bools: centre,
## front, rear, nose), skin (panels done, in SKIN_ORDER), box, wl, wr, pods (4 lift 0..1, < 0 = not there), lau.
static func _airframe(S: Array, x: float, y: float, st: Dictionary) -> void:
	var pt := M.part(S, 1)
	var T := _bt(x, y, 0.55, PI)
	var h: Array = L.rp(GR.UD)
	var fr: Array = st.get("frames", [true, true, true, true])
	var spans := [[-4.5, 3.3], [3.3, 7.2], [-10.0, -4.5], [7.2, 10.2]]
	var nsk := int(st.get("skin", 6))
	var done := []
	for i in nsk:
		done.append(SKIN_ORDER[i])
	for k in 4:
		if bool(fr[k]) and nsk < 6:
			_frames(pt, T, float(spans[k][0]), float(spans[k][1]))
	for k: int in done:
		_skin(pt, T, k, h)
	if bool(st.get("box", true)):
		_wingbox(pt, T, h)
	if bool(st.get("wl", true)):
		_outer(pt, T, 1.0, h)
	if bool(st.get("wr", true)):
		_outer(pt, T, -1.0, h)
	if nsk >= 6:
		GR._gear(S, pt, T, 1.0)
		GR._ramp(S, pt, T, GR.hover(), h)
		var a := GR.hover()
		a.thr = 0.0
		a.launch = float(st.get("lau", -1.0))
		for s: float in [-1.0, 1.0]:
			if a.launch >= 0.0:
				GR._launcher(S, pt, T, a, s, h)
		var pods: Array = st.get("pods", [1.0, 1.0, 1.0, 1.0])
		for j in 4:
			var c: Vector3 = GR.PODS[j]
			var s2 := -1.0 if j % 2 == 0 else 1.0
			GR.A._bxs(pt, T, c.x - 0.45, c.x + 0.45, s2 * 1.8, s2 * 3.0, c.z - 0.15, c.z + 0.15, h)   # spindle
			if float(pods[j]) >= 0.0:
				GR._pod(pt, M.sub(T, Vector3(0, 0, -(1.0 - float(pods[j])) * 0.5)), c, 1.0, 0.0, a, false)


# ================================================================== the line
## Gantry hook track at station 1: Vector3(gantry x, trolley y, hook z).
const GK := [[0.10, Vector3(9.4, 13.3, 3.95)], [0.12, Vector3(9.4, 13.3, 6.6)], [0.15, Vector3(10.8, 11.75, 6.6)],
	[0.18, Vector3(10.8, 11.75, 4.9)], [0.20, Vector3(10.8, 11.75, 6.6)], [0.22, Vector3(10.5, 13.3, 6.6)],
	[0.235, Vector3(10.5, 13.3, 3.65)], [0.25, Vector3(10.5, 13.3, 6.6)], [0.28, Vector3(13.3, 11.75, 6.6)],
	[0.30, Vector3(13.3, 11.75, 4.6)], [0.32, Vector3(13.3, 11.75, 7.2)], [0.40, Vector3(13.9, 13.3, 7.2)],
	[0.52, Vector3(13.9, 13.3, 2.75)], [0.55, Vector3(13.9, 13.3, 7.4)], [0.58, Vector3(11.45, 11.75, 7.4)],
	[0.62, Vector3(11.45, 11.75, 6.3)], [0.64, Vector3(11.45, 11.75, 7.4)], [0.66, Vector3(12.5, 13.25, 7.4)],
	[0.68, Vector3(12.5, 13.25, 2.0)], [0.71, Vector3(12.5, 13.25, 7.4)], [0.74, Vector3(12.4, 10.9, 7.4)],
	[0.77, Vector3(12.4, 10.9, 6.2)], [0.79, Vector3(12.4, 10.9, 7.4)], [0.81, Vector3(12.5, 13.25, 7.4)],
	[0.82, Vector3(12.5, 13.25, 2.0)], [0.84, Vector3(12.5, 13.25, 7.4)], [0.87, Vector3(12.4, 12.6, 7.4)],
	[0.89, Vector3(12.4, 12.6, 6.2)], [0.91, Vector3(12.4, 12.6, 7.4)], [1.07, Vector3(9.4, 13.3, 6.6)],
	[1.10, Vector3(9.4, 13.3, 3.95)]]


## What the station 1 airframe has at this phase (a complete shell before .10, while it pulses on).
static func _st1() -> Dictionary:
	if PH < 0.10:
		return {"skin": 6, "box": true, "wl": true, "wr": true, "pods": [-1.0, -1.0, -1.0, -1.0], "lau": -1.0}
	return {"frames": [PH >= 0.18, PH >= 0.18, PH >= 0.30, PH >= 0.18], "skin": clampi(int(floor((PH - 0.31) / 0.04)), 0, 6),
		"box": PH >= 0.62, "wl": PH >= 0.77, "wr": PH >= 0.89, "pods": [-1.0, -1.0, -1.0, -1.0], "lau": -1.0}


## Hanging load on the gantry hook: drawn as the real part at its place pose, moved with the hook.
static func _hook_load(S: Array, hk: Vector3) -> void:
	var pt := M.part(S, 1)
	var h: Array = L.rp(GR.UD)
	var place := Vector3.ZERO
	var kind := ""
	if PH >= 0.10 and PH < 0.18:
		place = Vector3(10.8, 11.75, 4.9)
		kind = "front"
	elif PH >= 0.235 and PH < 0.30:
		place = Vector3(13.3, 11.75, 4.6)
		kind = "rear"
	elif PH >= 0.52 and PH < 0.62:
		place = Vector3(11.45, 11.75, 6.3)
		kind = "box"
	elif PH >= 0.68 and PH < 0.77:
		place = Vector3(12.4, 10.9, 6.2)
		kind = "wl"
	elif PH >= 0.82 and PH < 0.89:
		place = Vector3(12.4, 12.6, 6.2)
		kind = "wr"
	if kind == "":
		return
	var d := hk - place
	var T := _bt(S1.x + d.x, S1.y + d.y, 0.55 + d.z, PI)
	if kind == "front":
		_frames(pt, T, -4.5, 3.3)
		_frames(pt, T, 3.3, 7.2)
		_frames(pt, T, 7.2, 10.2)
	elif kind == "rear":
		_frames(pt, T, -10.0, -4.5)
	elif kind == "box":
		_wingbox(pt, T, h)
	else:
		_outer(pt, T, 1.0 if kind == "wl" else -1.0, h)
	for s: float in [-1.0, 1.0]:   # slings from the hook block
		ln(pt, hk, hk + Vector3(s * 0.35, 0.0, -0.9), STEEL_L)


static func _station1(S: Array) -> void:
	var pt := M.part(S, 1)
	for s: float in [-1.0, 1.0]:   # gantry rails along both ends of the station
		ln(pt, Vector3(8.8, 11.75 + s * 1.9, 0.02), Vector3(14.2, 11.75 + s * 1.9, 0.02), STEEL_L, Vector3(0, 0, 1))
	for fx: float in [9.4, 10.6, 12.0, 13.4]:   # jig towers with saddles under the frame
		for s: float in [-1.0, 1.0]:
			cz(pt, fx, S1.y + s * 0.42, 0.0, 1.1, 0.16, YEL, 8)
			bx(pt, fx - 0.08, fx + 0.08, S1.y + s * 0.42 - 0.06, S1.y + s * 0.42 + 0.06, 1.1, 1.2, STEEL_D)
	# kitted parts: frame-section bundles, the carry-through box on its stand, outer wing panels on trestles
	_frames(pt, _bt(9.4 + 0.0, 13.3, -0.35, PI), 2.0, 4.5)
	_frames(pt, _bt(10.5, 13.3, -0.35, PI), -1.5, 1.5)
	bx(pt, 13.6, 14.2, 13.05, 13.55, 0.0, 1.0, YEL)
	_wingbox(pt, _bt(13.9, 13.3, -3.0, PI), L.rp(GR.UD))
	for tx: float in [12.2, 12.85]:
		bx(pt, tx, tx + 0.12, 12.95, 13.55, 0.0, 1.2, YEL)
	bx(pt, 11.95, 13.1, 13.0, 13.5, 1.2, 1.35, Color8(66, 70, 74))   # stock outer wing panels on the trestles
	var hk: Vector3 = trk(GK)
	gantry(pt, hk.x, 9.85, 13.6, 7.8, hk.y, hk.z)
	_hook_load(S, hk)
	var st := _st1()
	var xs := S1.x
	if PH >= 0.03 and PH < 0.10:
		xs = lerpf(S1.x, S2.x, ss(0.03, 0.10, PH))
	_airframe(S, xs, S1.y, st)
	var work := (PH > 0.31 and PH < 0.56) or (PH > 0.62 and PH < 0.66) or (PH > 0.77 and PH < 0.80) or PH > 0.89
	for r in [[9.8, 10.3, PI * 0.5, 0.0], [11.2, 10.3, PI * 0.5, 0.3], [13.7, 10.3, PI * 0.5, 0.6], [11.6, 12.95, -PI * 0.5, 0.45]]:
		var bend := osc(12.0, r[3]) if work else -0.4
		var tip := robot2(pt, r[0], r[1], r[2], 1.3, bend, Color8(200, 200, 210))
		if work and bend > 0.3:
			glow(pt, tip, 0.35, Color(1.0, 0.85, 0.5, 0.75))


## Lift-pod j: world tile position under its spindle at station 2, and its fitting time.
static func _podxy(j: int) -> Vector2:
	var c: Vector3 = GR.PODS[j]
	return Vector2(S2.x - c.x / 4.0, S2.y - c.y / 4.0)


static func _station2(S: Array) -> void:
	var pt := M.part(S, 1)
	var a := GR.hover()
	a.thr = 0.0
	var pods := [-1.0, -1.0, -1.0, -1.0]
	for j in 4:
		var t0 := 0.12 + 0.06 * j
		var p := _podxy(j)
		var lift := ss(t0, t0 + 0.05, PH)
		if PH >= t0 and PH >= 0.10:
			pods[j] = lift
		# scissor table: base, crossed arms, top plate (follows the pod up, then down empty)
		var top := 0.3 + 0.5 * (lift - ss(t0 + 0.07, t0 + 0.11, PH))
		if PH < 0.10:
			top = 0.3
		bx(pt, p.x - 0.22, p.x + 0.22, p.y - 0.17, p.y + 0.17, 0.0, 0.14, STEEL_D)
		for s: float in [-1.0, 1.0]:
			rod(pt, Vector3(p.x - 0.18, p.y + s * 0.15, 0.14), Vector3(p.x + 0.18, p.y + s * 0.15, top - 0.06), 0.04, YEL)
			rod(pt, Vector3(p.x + 0.18, p.y + s * 0.15, 0.14), Vector3(p.x - 0.18, p.y + s * 0.15, top - 0.06), 0.04, YEL)
		bx(pt, p.x - 0.22, p.x + 0.22, p.y - 0.17, p.y + 0.17, top - 0.06, top, YEL)
		var stand_y := p.y - 0.9 if p.y < S2.y else p.y + 0.9
		bx(pt, p.x - 0.2, p.x + 0.2, stand_y - 0.2, stand_y + 0.2, 0.0, 0.5, YEL)   # stand with the next pods (stock)
		GR._pod(pt, _bt(p.x, stand_y, 0.25, PI), Vector3(0, 0, 2.0), 1.0, 0.0, a, false)
		# reload arm between stand and table: the next pod, stand -> table, .50 + .09 j .. + .085
		var r0 := 0.50 + 0.09 * j
		var ar := Vector2(p.x + 0.5, (p.y + stand_y) * 0.5)
		var lo_s := Vector3(p.x, stand_y, 3.95)
		var lo_t := Vector3(p.x, p.y, 3.75)
		var tip: Vector3 = trk([[r0, lo_s + Vector3(0, 0, 0.6)], [r0 + 0.015, lo_s], [r0 + 0.03, lo_s + Vector3(0, 0, 0.6)],
			[r0 + 0.055, lo_t + Vector3(0, 0, 0.8)], [r0 + 0.07, lo_t], [r0 + 0.085, lo_t + Vector3(0, 0, 0.6)], [r0 + 0.11, lo_s + Vector3(0, 0, 0.6)]])
		arm(pt, ar.x, ar.y, tip, 2.4, 2.2, ORANGE, 1.4)
		if PH >= r0 + 0.015 and PH < r0 + 0.07:
			GR._pod(pt, _bt(tip.x, tip.y, tip.z - 3.7, PI), Vector3(0, 0, 2.0), 1.0, 0.0, a, false)
		elif PH < t0 or PH >= r0 + 0.07:
			GR._pod(pt, _bt(p.x, p.y, 0.05, PI), Vector3(0, 0, 2.0), 1.0, 0.0, a, false)   # waiting on its table
	var lau := -1.0
	if PH >= 0.46 or PH < 0.10:
		lau = 0.0
	if PH >= 0.60 and PH < 0.86:
		lau = float(trk([[0.60, 0.0], [0.64, 0.4], [0.70, 1.0], [0.76, 1.0], [0.82, 0.4], [0.86, 0.0]]))
	# the airframe: at station 2 from .10 (before that the finished one is pulsing north to station 3)
	if PH >= 0.10:
		_airframe(S, S2.x, S2.y, {"skin": 6, "pods": pods, "lau": lau})
	elif PH < 0.06:
		var yy := lerpf(S2.y, S3.y, ss(0.0, 0.06, PH))
		_airframe(S, S2.x, yy, {"skin": 6, "pods": [1.0, 1.0, 1.0, 1.0], "lau": 0.0})
	# launcher fitting: a robot offers each launcher to its bay .38-.46, slides it in
	for s: float in [-1.0, 1.0]:
		var by := S2.y - s * 0.62
		var rb := Vector2(S2.x - 0.1, S2.y - s * 1.35)
		var ins := ss(0.42, 0.46, PH)
		var lp := Vector3(S2.x - 0.13, by - s * 0.35 * (1.0 - ins), 2.8)
		robot2(pt, rb.x, rb.y, PI * 0.5 * s, 1.1, 0.4 if PH > 0.36 and PH < 0.47 else -0.3)
		if PH >= 0.38 and PH < 0.46:
			bx(pt, lp.x - 0.25, lp.x + 0.25, lp.y - 0.09, lp.y + 0.09, lp.z - 0.2, lp.z, OLIVE)
	# wiring loom and the test cabinet
	cabinet(pt, 19.3, 19.9, 12.6, 13.0, 2.0, Color8(80, 88, 96))
	if PH >= 0.46 and PH < 0.90:
		var pq := Vector3(18.6, 12.35, 1.8)
		rod(pt, Vector3(19.4, 12.6, 1.0), Vector3(19.0, 12.5, 0.1), 0.05, HAZ_K)
		rod(pt, Vector3(19.0, 12.5, 0.1), pq, 0.05, HAZ_K)
		glow(pt, pq, 0.3, Color(0.5, 0.9, 1.0, 0.4 + 0.2 * osc(12.0)))


# ================================================================== station 3, the line tug and the hangar
const F_PULL := [Vector2(17.2, 7.0), Vector2(13.6, 7.0), Vector2(11.5, 4.9)]
const LT_IN := [Vector2(14.9, 5.0), Vector2(14.0, 5.6), Vector2(13.9, 7.0), Vector2(14.6, 7.0)]
const LT_HOME := [Vector2(11.5, 1.5), Vector2(13.0, 3.2), Vector2(14.9, 5.0)]


## The finished Gryphon (station 3 from .06, out to the hangar .80-1.06, stowed until the door hides it).
static func _fp(u: float) -> Dictionary:
	if u < 0.06 or u >= 1.20:
		return {}
	var p := S3
	var yaw := PI
	var z := lerpf(0.55, 0.0, ss(0.06, 0.09, u))
	if u >= 0.80 and u < 0.90:
		var t := float(trk([[0.80, 0.0], [0.82, 0.06], [0.88, 0.94], [0.90, 1.0]], true, u))
		p = along(F_PULL, t).p
		yaw = lerpf(PI, PI * 1.25, clampf((t - 0.55) / 0.45, 0.0, 1.0))
	elif u >= 0.90:
		p = Vector2(11.5, 4.9)
		yaw = lerpf(PI * 1.25, PI * 0.5, ss(0.90, 0.97, u))
		if u >= 0.97:
			p.y = lerpf(4.9, -3.4, float(trk([[0.97, 0.0], [0.99, 0.06], [1.04, 0.94], [1.06, 1.0]], true, u)))
	return {"p": p, "yaw": yaw, "z": z, "u": u}


static func _lt() -> Dictionary:
	var u := PH + 1.0 if PH < 0.20 else PH
	if u >= 0.79 and u < 1.06:
		var f := _fp(u)
		var fp: Vector2 = f.p
		var fy := float(f.yaw)
		return {"p": fp + Vector2(cos(fy), sin(fy)) * 2.6, "yaw": fy + PI, "on": u >= 0.80}
	if u >= 1.06 and u < 1.09:
		return {"p": Vector2(11.5, lerpf(-0.8, 1.5, ss(1.06, 1.09, u))), "yaw": -PI * 0.5, "on": false}
	if u >= 1.09 and u < 1.16:
		var q := along(LT_HOME, ss(1.09, 1.16, u))
		return {"p": q.p, "yaw": float(q.yaw), "on": false}
	if u >= 0.74 and u < 0.79:
		var q2 := along(LT_IN, ss(0.74, 0.79, u))
		return {"p": q2.p, "yaw": float(q2.yaw), "on": false}
	return {"p": LT_PARK, "yaw": along(LT_HOME, 1.0).yaw, "on": false}


static func _b_hangar(S: Array) -> void:
	ttug(S, TUG_PARK, -PI * 0.5, 0.0, false)   # the floor's hangar tug, parked (deck held at Ready)
	var lt := _lt()
	ttug(S, lt.p, float(lt.yaw), 0.0, bool(lt.on))
	for uu: float in [PH, PH + 1.0]:
		_f_draw(S, _fp(uu))


static func _f_draw(S: Array, f: Dictionary) -> void:
	if f.is_empty():
		return
	var u := float(f.u)
	var a := _cold()
	a.sweep = float(trk([[0.12, 1.0], [0.20, 0.42], [0.24, 0.42], [0.30, 1.0]], false, u))
	a.thr = float(trk([[0.32, 0.0], [0.36, 0.3], [0.44, 0.3], [0.48, 0.0]], false, u))
	a.fan = u * 24.0
	a.ramp = float(trk([[0.50, 0.0], [0.54, 0.6], [0.57, 0.6], [0.60, 0.0]], false, u))
	var fp: Vector2 = f.p
	plane(S, GR, a, fp.x, fp.y, float(f.z), float(f.yaw))
	if u >= 0.70:   # sprayed markings on both flanks
		var T := _bt(fp.x, fp.y, float(f.z), float(f.yaw))
		for s: float in [-1.0, 1.0]:
			M.dpoly(M.part(S, 1), T, [Vector3(-3.0, s * 2.03, 2.2), Vector3(-1.2, s * 2.03, 2.2), Vector3(-1.2, s * 2.03, 2.7), Vector3(-3.0, s * 2.03, 2.7)], WHITE, Vector3(0, s, 0))
	var pt := M.part(S, 1)
	if u >= 0.09 and u < 0.74:   # tie-downs while it runs up
		for q: Vector2 in [Vector2(16.4, 6.2), Vector2(16.4, 7.8), Vector2(18.2, 6.3), Vector2(18.2, 7.7)]:
			bx(pt, q.x - 0.08, q.x + 0.08, q.y - 0.08, q.y + 0.08, 0.0, 0.08, HAZ_K)
			ln(pt, Vector3(q.x, q.y, 0.08), Vector3(lerpf(q.x, 17.2, 0.25), lerpf(q.y, 7.0, 0.55), 1.3), YEL)
	if a.thr > 0.1:
		for r: float in [1.4, 2.3]:
			glow(pt, Vector3(17.2, 7.0, 0.05), r + fposmod(u * 24.0, 1.0) * 0.6, Color(0.75, 0.88, 1.0, 0.12))


static func _agvs(S: Array) -> void:
	# cart P: carries station 2 to 3, drives back empty to station 1 and waits under the new frame
	if PH < 0.06:
		agv(S, S2.x, lerpf(S2.y, S3.y, ss(0.0, 0.06, PH)), PI, 7.0, 2.6)
	elif PH < 0.10:
		agv(S, S3.x, S3.y, PI, 7.0, 2.6)
	elif PH < 0.21:
		var q := along(AGV_BACK, float(trk([[0.10, 0.0], [0.11, 0.04], [0.20, 0.96], [0.21, 1.0]], true)))
		agv(S, q.p.x, q.p.y, float(q.yaw), 7.0, 2.6)
	else:
		agv(S, S1.x, S1.y, PI, 7.0, 2.6)
	# cart Q: carries station 1 to 2 and stays under it
	agv(S, lerpf(S1.x, S2.x, ss(0.03, 0.10, PH)), S1.y, PI, 7.0, 2.6)


static func _line_build(S: Array) -> void:
	_station1(S)
	_station2(S)
	_agvs(S)
	var pt := M.part(S, 1)
	cabinet(pt, 19.2, 19.9, 5.0, 5.5, 2.2, Color8(80, 88, 96))   # station 3 test cabinet
	ln(pt, Vector3(19.2, 5.5, 0.05), Vector3(18.0, 6.6, 0.05), HAZ_K)
	var spray := PH >= 0.62 and PH < 0.74
	var tip := robot2(pt, 16.0, 8.55, -PI * 0.5, 1.3, 0.5 + 0.3 * osc(16.0) if spray else -0.4, WHITE)   # marking robot
	if spray:
		glow(pt, tip + Vector3(0, -0.25, 0.3), 0.6, Color(0.95, 0.95, 0.95, 0.35))
	mark(16, 11.5, 11.75, 5.2, "LINE STATION 1 - FRAME SECTIONS ON JIG TOWERS - ROBOTS RIVET THE SKIN - GANTRY HANGS THE WINGS")
	mark(17, 17.2, 11.75, 4.6, "LINE STATION 2 PODS - LAUNCHERS AND SYSTEMS - SCISSOR TABLES LIFT THE PODS IN - WIRING TEST CABINET")
	mark(18, 17.2, 7.0, 4.6, "LINE STATION 3 TEST - WING SWING - POD RUN-UP - RAMP CYCLE - MARKINGS - THEN TOWED INTO THE HANGAR")
	mark(26, 13.2, 9.3, 0.6, "SELF-DRIVING AIRFRAME CARTS - CARRY EACH AIRFRAME ON ONE STATION AT THE PULSE - DRIVE BACK EMPTY")
	mark(27, 14.9, 5.0, 1.0, "LINE TUG - TAKES EACH FINISHED GRYPHON WEST ALONG THE TRANSIT AND TAIL FIRST INTO THE HANGAR")
	mark(28, 10.5, 13.3, 2.5, "KITTED FRAME SECTIONS - CARRY-THROUGH BOX AND OUTER WING PANELS READY FOR THE GANTRY")
	mark(29, 15.7, 10.0, 1.0, "POD STANDS AND RELOAD ARMS - THE NEXT FOUR LIFT PODS WAIT ON THEIR SCISSOR TABLES")
