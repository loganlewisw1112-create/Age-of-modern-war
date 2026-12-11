extends "res://tools/art/g13_floor_maglev.gd"
## G13 LOG-05 MAGLEV TERMINAL - THE HEAVY STRIP (unlockable), art pass 3 (owner 2026-12-11).
## South of the platform hall's south wall (r 116 m) to r 156 m, f 0-192 m: the Serpent Line heavy trough (Anvil
## gauge, 12 m, two guideway beams) running straight through both end walls, the 28 m span heavy gantry (RTG), the
## SPMT lane, the Juggernaut-class heavy lift and the big launch tube. Same metres as the main floor's layout.
##
## One loop (48 frames): a heavy train comes in from the west portal and stops with its Anvil under the gantry; the
## gantry lifts the Anvil, trolleys it over the lane and sets it on the SPMT; the train leaves east empty; the SPMT
## drives the Anvil into the big launch tube and lowers it onto the cradle; the cradle rises with it up the tube to
## the surface iris and comes back down empty; the SPMT returns west for the next one. The Juggernaut waits on the
## heavy lift deck for the next Anvil pickup.
## The Anvil (g13_anvil_dropship_model.gd) and Juggernaut (g13_juggernaut_model.gd) are the owner's local proposal
## models; if they are not present the view draws a labelled stand-in block of the same size.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=maglev_heavy --frames=0-47 --out=<abs dir>

const RH := 116.0     # world r at view tile y 0 (the platform hall's south wall)
const TR0 := 119.0    # heavy trough r 119-131
const TR1 := 131.0
const TC := 125.0     # trough centre (the Anvil's r on the train)
const HD := 2.2       # trough depth
const LANE_R := 137.5 # SPMT centre on the lane
const GF := 85.0      # gantry centre f
const G_R0 := 117.5   # gantry leg rows
const G_R1 := 145.5
const GH := 14.0      # gantry girder underside
const TUBE := Vector2(172.0, 142.0)   # big launch tube cradle centre (tube f 156-188, r 134-152): the Anvil (12.2 m) clears the corner columns
const HEAD_STOP := 118.0              # train head (east end) when the front flatcar is centred under the gantry
const AN_PATH := "res://tools/art/g13_anvil_dropship_model.gd"
const JG_PATH := "res://tools/art/g13_juggernaut_model.gd"
const AN_H := 9.44                    # Anvil height (legs down), measured


static func vy(r: float) -> float:
	return (r - RH) / 4.0


static func mk(n: int, f: float, r: float, z: float, text: String) -> void:
	mark(n, f / 4.0, vy(r), z, text)


static func spec() -> Dictionary:
	return {
		"name": "LOG-05 MAGLEV TERMINAL - HEAVY STRIP (UNLOCKABLE)", "file": "floor_maglev_heavy", "frames": 48, "key": 20,
		"bunker_fixtures": false, "hall_tiles": [48, 10], "canvas_w": 2420, "canvas_h": 1300, "org": [520, 330],
		"sub": "F 0-192 M, R 116-156 M - SERPENT LINE HEAVY TROUGH, 28 M GANTRY, SPMT LANE, HEAVY LIFT, BIG LAUNCH TUBE - PASS 3",
		"paint": _hv_paint(), "hall": _heavy_hall,
		"tubes": [
			{"kind": "pit", "rect": [0.0, 48.0, vy(TR0), vy(TR1)], "depth": HD, "wall": Color8(112, 116, 112), "build": _trough_build, "cross": _train_cross},
			{"kind": "room", "axis": "w", "rect": [-6.0, 0.0, 0.0, 4.0], "gate": [0, 4], "hd": 9.0, "build": _portal_build},
		],
		"closeups": [
			{"at": [GF / 4.0, vy(131.0), 7.0], "size": [720, 430], "frame": 6, "title": "28 M HEAVY GANTRY - LIFTS THE ANVIL OFF THE SERPENT LINE FLATCAR"},
			{"at": [GF / 4.0, vy(138.0), 4.0], "size": [720, 430], "frame": 18, "title": "THE ANVIL GOES DOWN ON THE SPMT IN THE LANE - CLEAR OF BOTH GANTRY LEGS"},
			{"at": [TUBE.x / 4.0, vy(TUBE.y), 5.0], "size": [720, 430], "frame": 42, "title": "BIG LAUNCH TUBE - THE CRADLE RISES WITH THE ANVIL TO THE SURFACE IRIS"},
			{"at": [16.0 / 4.0, vy(142.0), 3.0], "size": [720, 430], "frame": 20, "title": "HEAVY LIFT 24 X 20 M - JUGGERNAUT WAITING FOR ITS ANVIL"},
		],
		"strip_size": [760, 380],
		"strip": [
			{"frame": 40, "text": "A SERPENT LINE HEAVY TRAIN COMES IN THROUGH THE WEST PORTAL", "at": [30.0 / 4.0, vy(125.0), 2.0]},
			{"frame": 2, "text": "IT STOPS WITH ITS ANVIL UNDER THE 28 M GANTRY", "at": [GF / 4.0, vy(125.0), 4.0]},
			{"frame": 9, "text": "THE GANTRY LIFTS THE ANVIL CLEAR OF THE CAR", "at": [GF / 4.0, vy(125.0), 8.0]},
			{"frame": 13, "text": "TROLLEYS IT ACROSS AND SETS IT ON THE SPMT", "at": [GF / 4.0, vy(134.0), 6.0]},
			{"frame": 24, "text": "THE TRAIN LEAVES EAST EMPTY - THE SPMT DRIVES THE ANVIL TO THE TUBE", "at": [130.0 / 4.0, vy(136.0), 3.0]},
			{"frame": 35, "text": "THE SPMT LOWERS IT ONTO THE TUBE CRADLE AND BACKS OUT", "at": [TUBE.x / 4.0, vy(TUBE.y), 3.0]},
			{"frame": 44, "text": "THE CRADLE RISES - UP THE TUBE TO THE SURFACE IRIS", "at": [TUBE.x / 4.0, vy(TUBE.y), 8.0]},
			{"frame": 6, "text": "THE SPMT RUNS BACK WEST FOR THE NEXT ONE", "at": [110.0 / 4.0, vy(138.0), 2.0]},
		],
	}


# ------------------------------------------------------------------ timelines
static func train_head() -> float:   # u in [-.34, .62]: arrive, stand .. .45, leave east
	var u = PH if PH < 0.64 else PH - 1.0
	if u < -0.02:
		return lerpf(-110.0, HEAD_STOP, ss2(-0.34, -0.02, u))
	if u < 0.45:
		return HEAD_STOP
	return lerpf(HEAD_STOP, 330.0, ss2(0.45, 0.62, u) * ss2(0.45, 0.62, u))


static func rtg_pose() -> Dictionary:
	var zt = TC * 0.0 + 0.6 + AN_H + 0.2    # frame height to take the Anvil on the car (deck +0.6)
	var zs = 0.9 + AN_H + 0.2               # ... on the SPMT (deck +0.9)
	var zh = float(trk([[0.0, 12.6], [0.06, zt], [0.1, zt], [0.18, 12.6], [0.3, 12.6], [0.38, zs], [0.42, zs], [0.5, 12.6], [1.0, 12.6]], false, PH))
	var tr = float(trk([[0.0, TC], [0.18, TC], [0.28, LANE_R], [0.5, LANE_R], [0.62, TC], [1.0, TC]], false, PH))
	return {"zh": zh, "tr": tr, "held": PH >= 0.1 and PH < 0.4}


static func spmt() -> Dictionary:   # keys .3 .. 1.3 (PH < .3 reads as PH + 1)
	# the Anvil (12.2 m wide) is on the cradle line (r 142) before its nose reaches the tube wall (f 156)
	var f = float(trk([[0.3, GF], [0.42, GF], [0.52, 128.0], [0.6, 146.0], [0.7, TUBE.x], [0.78, TUBE.x], [0.86, 146.0], [0.92, 128.0], [1.3, GF]], false, PH))
	var r = float(trk([[0.3, LANE_R], [0.52, LANE_R], [0.6, TUBE.y], [0.86, TUBE.y], [0.92, LANE_R], [1.3, LANE_R]], false, PH))
	var deck = float(trk([[0.3, 0.9], [0.7, 0.9], [0.76, 0.55], [0.8, 0.55], [0.86, 0.9], [1.3, 0.9]], false, PH))
	var loaded = PH >= 0.4 and PH < 0.76
	return {"f": f, "r": r, "deck": deck, "loaded": loaded}


static func cradle_z() -> float:   # rises .8-.96 with the Anvil, down empty .96-1.14
	return float(trk([[0.78, 0.0], [0.8, 0.0], [0.96, 15.0], [1.14, 0.0], [1.78, 0.0]], false, PH))


# ------------------------------------------------------------------ models (or same-size stand-ins)
static func anvil_at(S: Array, T: Dictionary, f: float, r: float, z: float, yaw := 0.0, zc := 999.0) -> void:
	var S2: Array = []
	var Ta = M.sub(T, Vector3(f, r, z), yaw)
	if ResourceLoader.exists(AN_PATH):
		load(AN_PATH).anvil(S2, Ta, {"cargo": "", "legs": true})
	else:
		var pt = M.part(S2, 1.0)
		LIB.bx(pt, Ta, -10.9, 10.4, -6.1, 6.1, 0.0, AN_H, LIB.rp(Color8(96, 104, 92)))
	_cut(S, S2, zc)


static func jugg_at(S: Array, T: Dictionary, f: float, r: float, z: float, yaw := 0.0) -> void:
	var S2: Array = []
	var Tj = M.sub(T, Vector3(f, r, z), yaw)
	if ResourceLoader.exists(JG_PATH):
		load(JG_PATH).juggernaut(S2, Tj, {"lights": 1.0})
	else:
		var pt = M.part(S2, 1.0)
		LIB.bx(pt, Tj, -3.8, 5.0, -5.0, 5.0, 0.0, 6.07, LIB.rp(Color8(96, 104, 92)))
	M.merge(S, S2, 2.0)


static func _cut(S: Array, S2: Array, zc: float, fmax := 192.0, fmin := -999.0) -> void:
	for p in S2:
		if p.has("draw"):
			continue
		var nf: Array = []
		for fc in p.f:
			var ok := true
			for q: Vector3 in fc.w:
				if q.z > zc or q.x > fmax or q.x < fmin:
					ok = false
					break
			if ok:
				nf.append(fc)
		p.f = nf
	M.merge(S, S2, 2.0)


## The Serpent Line heavy train, head (east end) at hf: power car 20 m, two 26 m flatcars, power car 20 m. The front
## flatcar carries the Anvil until the gantry takes it; the rear one four heavy crates.
static func heavy_train(S: Array, T: Dictionary, hf: float, anvil: bool, fmax := 192.0, fmin := -999.0) -> void:
	var S2: Array = []
	var pt = M.part(S2, 1.0)
	var body = Color8(92, 104, 86)
	var dark = Color8(52, 56, 54)
	var segs = [[hf - 20.0, hf, "power", 1.0], [hf - 46.4, hf - 20.4, "flat", 0.0], [hf - 72.8, hf - 46.8, "flat", 0.0], [hf - 93.2, hf - 73.2, "power", -1.0]]
	for sg in segs:
		var f0: float = sg[0]
		var f1: float = sg[1]
		# under-frame in the trough: two coil boxes over the two beams, red coil glow
		LIB.bx(pt, T, f0 + 0.3, f1 - 0.3, TR0 + 0.6, TR1 - 0.6, -HD + 0.35, -0.6, LIB.rp(dark))
		for rb in [TC - 3.0, TC + 3.0]:
			M.dline(pt, T, Vector3(f0 + 0.5, rb - 1.1, -1.2), Vector3(f1 - 0.5, rb - 1.1, -1.2), Color8(220, 60, 50), Vector3(0, -1, 0))
		if String(sg[2]) == "flat":
			LIB.bx(pt, T, f0, f1, TR0 + 0.5, TR1 - 0.5, -0.6, 0.6, LIB.rp(Color8(78, 84, 80)))
			for sd in [TR0 + 0.5, TR1 - 0.5]:
				G._haz(pt, T, Vector3(f0, sd, 0.4), Vector3(f1, sd, 0.4), int((f1 - f0) * 1.2), Vector3(0, 1 if sd > TC else -1, 0))
			for k in 6:   # tie-down points
				var fk = lerpf(f0 + 1.5, f1 - 1.5, k / 5.0)
				for sd2 in [TR0 + 1.0, TR1 - 1.0]:
					LIB.bx(pt, T, fk - 0.25, fk + 0.25, sd2 - 0.25, sd2 + 0.25, 0.6, 0.85, LIB.rp(YEL))
		else:
			var dir: float = sg[3]
			var nose = f1 if dir > 0.0 else f0
			var back = f0 if dir > 0.0 else f1
			var mid = lerpf(back, nose, 0.6)
			LIB.bx(pt, T, minf(back, mid), maxf(back, mid), TR0 + 0.5, TR1 - 0.5, -0.6, 5.6, LIB.rp(body), Vector3(0.05, 0.05, 0.05))
			# faceted nose: a sloped wedge from 5.6 m down to 1.4 m at the tip
			for s in [TR0 + 0.5, TR1 - 0.5]:
				M.dpoly(pt, T, [Vector3(mid, s, -0.6), Vector3(nose, s, -0.6), Vector3(nose, s, 1.4), Vector3(mid, s, 5.6)], body.darkened(0.12), Vector3(0, 1 if s > TC else -1, 0))
			M.dpoly(pt, T, [Vector3(mid, TR0 + 0.5, 5.6), Vector3(mid, TR1 - 0.5, 5.6), Vector3(nose, TR1 - 0.5, 1.4), Vector3(nose, TR0 + 0.5, 1.4)], body.lightened(0.08), Vector3(dir * 0.7, 0, 0.7))
			M.dpoly(pt, T, [Vector3(nose, TR0 + 0.5, -0.6), Vector3(nose, TR1 - 0.5, -0.6), Vector3(nose, TR1 - 0.5, 1.4), Vector3(nose, TR0 + 0.5, 1.4)], body.darkened(0.2), Vector3(dir, 0, 0))
			# cab glazing band, team stripe, head lamps
			M.dpoly(pt, T, [Vector3(lerpf(mid, nose, 0.15), TR0 + 1.5, 5.0), Vector3(lerpf(mid, nose, 0.15), TR1 - 1.5, 5.0),
				Vector3(lerpf(mid, nose, 0.45), TR1 - 1.5, 3.7), Vector3(lerpf(mid, nose, 0.45), TR0 + 1.5, 3.7)], G.GLASS, Vector3(dir * 0.7, 0, 0.7))
			for s2 in [TR0 + 0.49, TR1 - 0.49]:
				var nl = Vector3(0, 1 if s2 > TC else -1, 0)
				M.dline(pt, T, Vector3(back, s2, 3.0), Vector3(mid, s2, 3.0), Color8(176, 52, 40), nl)
				M.dpoly(pt, T, [Vector3(minf(back, mid), s2, -0.6), Vector3(maxf(back, mid), s2, -0.6), Vector3(maxf(back, mid), s2, 0.6), Vector3(minf(back, mid), s2, 0.6)], dark, nl)   # skirt
				var pf = minf(back, mid) + 1.2
				while pf < maxf(back, mid) - 0.5:   # armour panel joints
					M.dline(pt, T, Vector3(pf, s2, 0.6), Vector3(pf, s2, 5.5), body.darkened(0.25), nl)
					pf += 2.6
				for dx in [0.3, 0.7]:   # crew doors with steps
					var dfm = lerpf(back, mid, dx)
					M.dpoly(pt, T, [Vector3(dfm - 0.5, s2, 0.7), Vector3(dfm + 0.5, s2, 0.7), Vector3(dfm + 0.5, s2, 2.9), Vector3(dfm - 0.5, s2, 2.9)], body.darkened(0.35), nl)
			# roof: radiator banks, an equipment pod and a sensor mast
			for k in 3:
				var rf = lerpf(back, mid, 0.15 + k * 0.25)
				LIB.bx(pt, T, rf - 1.6, rf + 1.6, TC - 3.8, TC + 3.8, 5.6, 6.1, LIB.rp(Color8(70, 76, 72)))
				for g in 6:
					M.dline(pt, T, Vector3(rf - 1.5 + g * 0.6, TC - 3.7, 6.11), Vector3(rf - 1.5 + g * 0.6, TC + 3.7, 6.11), Color8(44, 48, 46), Vector3(0, 0, 1))
			LIB.bx(pt, T, lerpf(back, mid, 0.85) - 1.0, lerpf(back, mid, 0.85) + 1.0, TC - 1.0, TC + 1.0, 5.6, 7.0, LIB.rp(Color8(80, 88, 80)))
			LIB.cylz(pt, T, lerpf(back, mid, 0.85), TC, 7.0, 8.2, 0.12, LIB.rp(Color8(50, 52, 54)), 6)
			LIB.cylz(pt, T, lerpf(back, mid, 0.85), TC, 8.2, 8.4, 0.22, LIB.rp(Color8(246, 178, 60)), 8)
			for ls in [TC - 3.5, TC + 3.5]:
				LIB.cylz(pt, T, nose + dir * 0.02, ls, 0.2, 0.6, 0.25, LIB.rp(Color8(255, 236, 190)), 8)
	if anvil:
		anvil_at(S2, T, hf - 33.2, TC, 0.6)
	for k in 4:
		G.pallet(S2, T, hf - 66.0 + k * 3.0, TC, 0.6, k)
		LIB.bx(M.part(S2, 1.0), T, hf - 66.8 + k * 6.0, hf - 63.2 + k * 6.0, TC - 3.5, TC + 3.5, 0.6, 3.4, LIB.rp(Color8(98, 104, 80)))
	_cut(S, S2, 999.0, fmax, fmin)


# ------------------------------------------------------------------ paint (tile coords of this view)
static func _hv_paint() -> Array:
	var p: Array = []
	var yel = Color(0.95, 0.78, 0.2, 0.9)
	var white = Color(0.92, 0.92, 0.88, 0.85)
	for e in [TR0 - 0.4, TR1 + 0.4]:   # platform edges
		p.append([Vector2(0.0, vy(e)), Vector2(48.0, vy(e)), Color(1.0, 0.82, 0.15, 1.0)])
	for e2 in [133.0, 143.0]:            # SPMT lane kerbs
		p.append([Vector2(28.0 / 4.0, vy(e2)), Vector2(156.0 / 4.0, vy(e2)), white])
	var x = 28.4 / 4.0
	while x < 155.0 / 4.0:
		p.append([Vector2(x, vy(138.0)), Vector2(x + 0.6, vy(138.0)), yel])
		x += 1.2
	p += rect_segs(70.0 / 4.0, vy(116.3), 100.0 / 4.0, vy(118.7), Color(0.95, 0.6, 0.15, 0.6), 0.4)   # gantry runways
	p += rect_segs(70.0 / 4.0, vy(144.3), 100.0 / 4.0, vy(146.7), Color(0.95, 0.6, 0.15, 0.6), 0.4)
	p += hatch_segs(70.0 / 4.0, vy(116.3), 100.0 / 4.0, vy(118.7), Color(0.95, 0.6, 0.15, 0.4), 0.5)
	p += hatch_segs(70.0 / 4.0, vy(144.3), 100.0 / 4.0, vy(146.7), Color(0.95, 0.6, 0.15, 0.4), 0.5)
	return p


# ------------------------------------------------------------------ the trough (pit layer)
static func _sh() -> Dictionary:
	return M.sub(_T, Vector3(0.0, -RH, 0.0))


static func _trough_build(S: Array, _t: Dictionary) -> void:
	var T0 = _T
	_T = _sh()
	var pt = M.part(S, 0.0)
	for rb in [TC - 3.0, TC + 3.0]:   # the two guideway beams (Anvil gauge), lit coil strips on the walls
		LIB.bx(pt, _T, -1.0, 193.0, rb - 0.45, rb + 0.45, -HD, -HD + 0.9, LIB.rp(Color8(150, 152, 150)))
		LIB.bx(pt, _T, -1.0, 193.0, rb - 0.12, rb + 0.12, -HD + 0.9, -HD + 1.05, LIB.rp(Color8(200, 204, 206)))
	M.dline(pt, _T, Vector3(-1.0, TR0 + 0.02, -1.1), Vector3(193.0, TR0 + 0.02, -1.1), Color8(200, 60, 50), Vector3(0, 1, 0))
	var f = 2.0
	while f < 192.0:   # wall panel joints
		M.dline(pt, _T, Vector3(f, TR0 + 0.02, -HD), Vector3(f, TR0 + 0.02, 0.0), Color8(96, 98, 94), Vector3(0, 1, 0))
		f += 6.0
	_T = T0


static func _train_cross(S: Array) -> void:
	var T0 = _T
	_T = _sh()
	var hf = train_head()
	if hf > -15.0 and hf - 93.2 < 192.0:
		heavy_train(S, _T, hf, PH < 0.1 or PH >= 0.64, 192.0, 0.0)
	_T = T0


static func _portal_build(S: Array, _t: Dictionary) -> void:   # the Serpent Line tunnel west of the wall
	var T0 = _T
	_T = _sh()
	var pt = M.part(S, 0.0)
	LIB.bx(pt, _T, -24.0, 0.0, 116.0, 132.0, -0.05, 0.0, LIB.rp(Color8(70, 72, 70)))
	LIB.bx(pt, _T, -24.0, 0.0, TR0, TR1, -HD - 0.05, -HD, LIB.rp(Color8(80, 84, 80)))
	for rb in [TC - 3.0, TC + 3.0]:
		LIB.bx(pt, _T, -24.0, 0.0, rb - 0.45, rb + 0.45, -HD, -HD + 0.9, LIB.rp(Color8(150, 152, 150)))
	for k in 5:
		LIB.bx(pt, _T, -22.0 + k * 4.5, -21.4 + k * 4.5, 116.2, 116.6, 7.0, 7.4, LIB.rp(Color8(255, 226, 160)))
	var hf = train_head()
	if hf > -24.0 and hf - 93.2 < 0.0:
		heavy_train(S, _T, hf, PH < 0.1 or PH >= 0.64, 0.5, -24.0)
	_T = T0


# ------------------------------------------------------------------ the hall
static func _heavy_hall(S: Array) -> void:
	var T0 = _T
	_T = _sh()
	var T = _T
	var pt = M.part(S, 0.0)
	# north walkway (r 116-118.6) railing, south safety strip bollards (r 131-133)
	var f = 1.0
	while f < 191.0:
		LIB.bx(pt, T, f - 0.06, f + 0.06, TR0 - 0.7, TR0 - 0.58, 0.0, 1.1, LIB.rp(YEL))
		LIB.bx(pt, T, f - 0.2, f + 0.2, TR1 + 1.0, TR1 + 1.4, 0.0, 0.9, LIB.rp(YEL if f > 60.0 and f < 110.0 else Color8(70, 72, 70)))
		f += 3.0
	LIB.bx(pt, T, 0.5, 191.5, TR0 - 0.7, TR0 - 0.58, 1.0, 1.1, LIB.rp(YEL))
	# signals at the stop
	for sf in [HEAD_STOP + 3.0, HEAD_STOP - 96.0]:
		LIB.bx(pt, T, sf - 0.12, sf + 0.12, TR0 - 1.2, TR0 - 0.96, 0.0, 4.0, LIB.rp(Color8(50, 52, 54)))
		LIB.bx(pt, T, sf - 0.3, sf + 0.3, TR0 - 1.4, TR0 - 0.8, 4.0, 5.0, LIB.rp(Color8(30, 30, 32)))
		var go = (PH >= 0.44 and PH < 0.62) if sf > 100.0 else PH >= 0.64
		LIB.cylz(pt, T, sf + 0.31, TR0 - 1.1, 4.6, 4.85, 0.14, LIB.rp(Color8(70, 230, 110) if go else Color8(240, 60, 50)), 8)
	# heavy lift (f 4-28, r 132-152): deck, guide columns, rim; the Juggernaut crouched for pickup, crew
	LIB.bx(pt, T, 4.0, 28.0, 132.0, 152.0, -0.05, 0.0, LIB.rp(Color8(70, 74, 78)))
	G._haz(pt, T, Vector3(4.0, 132.0, 0.01), Vector3(28.0, 132.0, 0.01), 48, Vector3(0, 0, 1))
	G._haz(pt, T, Vector3(28.0, 132.0, 0.01), Vector3(28.0, 152.0, 0.01), 40, Vector3(0, 0, 1))
	for c in [Vector2(4.4, 132.4), Vector2(27.6, 132.4), Vector2(4.4, 151.6), Vector2(27.6, 151.6)]:
		LIB.bx(pt, T, c.x - 0.4, c.x + 0.4, c.y - 0.4, c.y + 0.4, 0.0, 7.3, LIB.rp(Color8(36, 36, 34)))
		LIB.bx(pt, T, c.x - 0.41, c.x + 0.41, c.y - 0.41, c.y + 0.41, 5.6, 6.0, LIB.rp(YEL))
	jugg_at(S, T, 16.0, 142.0, 0.0, 0.0)
	_T = T
	fig(S, WORKER, 30.0 / 4.0, vy(136.0), 2, "idle")
	fig(S, WORKER, 30.0 / 4.0, vy(139.0), 1, "act_0" if PH > 0.3 and PH < 0.4 else "idle")
	# the gantry (and the Anvil when it holds it)
	var g = rtg_pose()
	var ld = Callable()
	if bool(g.held):
		ld = func(S3, Tl): anvil_at(S3, M.sub(Tl, Vector3(0, 0, 3.0)), 0.0, 0.0, -AN_H - 0.2 + 0.0)
	V6.rtg(S, T, GF, G_R0, G_R1, GH, float(g.tr), float(g.zh), ld)
	_T = T
	# SPMT: 16 axle lines, 22 x 8 m, its deck lowers to hand the Anvil to the tube cradle
	var sp = spmt()
	var sf2: float = sp.f
	var sr: float = sp.r
	var dk: float = sp.deck
	var cz = cradle_z()
	var spp = M.part(S, 1.0)
	LIB.bx(spp, T, sf2 - 11.0, sf2 + 11.0, sr - 4.0, sr + 4.0, dk - 0.35, dk, LIB.rp(YEL))
	G._haz(spp, T, Vector3(sf2 - 11.0, sr + 4.01, dk - 0.18), Vector3(sf2 + 11.0, sr + 4.01, dk - 0.18), 40, Vector3(0, 1, 0))
	for k in 8:
		for s in [-1.0, 1.0]:
			LIB.wheel(S, T, sf2 - 9.6 + k * 2.75, sr + s * 3.2, 0.45, 0.4)
	LIB.bx(spp, T, sf2 + 10.0, sf2 + 11.0, sr - 1.0, sr + 1.0, dk, dk + 1.2, LIB.rp(Color8(60, 66, 66)))   # power pack
	if bool(sp.loaded):
		anvil_at(S, T, sf2, sr, dk, 0.0)
	# big launch tube (f 156-188, r 134-152): far walls to 15 m, near walls cut, open west for the SPMT
	var tp = M.part(S, 0.0)
	LIB.bx(tp, T, 156.0, 188.0, 133.2, 134.0, 0.0, 15.0, LIB.rp(LINING))
	LIB.bx(tp, T, 155.2, 156.0, 133.2, 135.0, 0.0, 15.0, LIB.rp(LINING))
	LIB.bx(tp, T, 155.2, 156.0, 151.0, 152.8, 0.0, 2.4, LIB.rp(LINING))
	LIB.bx(tp, T, 156.0, 188.8, 152.0, 152.8, 0.0, 2.4, LIB.rp(LINING))
	LIB.bx(tp, T, 188.0, 188.8, 133.2, 152.0, 0.0, 2.4, LIB.rp(LINING))
	for k in 5:
		M.dline(tp, T, Vector3(156.0, 134.01, 3.0 + k * 2.6), Vector3(188.0, 134.01, 3.0 + k * 2.6), Color8(98, 100, 94), Vector3(0, 1, 0))
	for k2 in 32:
		var a0 = TAU * k2 / 32.0
		var a1 = TAU * (k2 + 1) / 32.0
		M.dline(tp, T, Vector3(TUBE.x + cos(a0) * 13.0, TUBE.y + sin(a0) * 8.0, 15.0), Vector3(TUBE.x + cos(a1) * 13.0, TUBE.y + sin(a1) * 8.0, 15.0),
			Color8(255, 226, 160), Vector3(0, 0, 1))
	for c2 in [Vector2(157.0, 135.0), Vector2(187.0, 135.0), Vector2(157.0, 151.0), Vector2(187.0, 151.0)]:
		LIB.bx(tp, T, c2.x - 0.4, c2.x + 0.4, c2.y - 0.4, c2.y + 0.4, 0.0, 15.0, LIB.rp(Color8(40, 40, 38)))
	# the cradle (pads the SPMT sets the Anvil on) and the Anvil riding it .78-.96
	LIB.bx(tp, T, 160.0, 184.0, 136.0, 150.0, -0.06, -0.02, LIB.rp(Color8(24, 26, 28)))   # the cradle's well
	if cz < 14.6:
		LIB.bx(tp, T, 160.0, 184.0, 136.0, 150.0, cz - 0.35, cz, LIB.rp(Color8(96, 100, 104)))
		G._haz(tp, T, Vector3(160.0, 150.0, cz - 0.15), Vector3(184.0, 150.0, cz - 0.15), 40, Vector3(0, 1, 0))
		for q in [Vector2(-8.0, -5.6), Vector2(8.0, -5.6), Vector2(-8.0, 5.6), Vector2(8.0, 5.6)]:   # pads outside the SPMT's 8 m
			LIB.bx(tp, T, TUBE.x + q.x - 0.8, TUBE.x + q.x + 0.8, TUBE.y + q.y - 0.5, TUBE.y + q.y + 0.5, cz, cz + 0.55, LIB.rp(PADC))
	if PH >= 0.76 and PH < 0.98:
		anvil_at(S, T, TUBE.x, TUBE.y, cz + 0.55, 0.0, 15.0)
	fig(S, WORKER, 152.0 / 4.0, vy(147.0), 3, "idle")
	_details(S)
	_T = T
	mk(1, 40.0, TC, 2.0, "SERPENT LINE HEAVY TROUGH - 12 M, TWO GUIDEWAY BEAMS (ANVIL GAUGE) - STRAIGHT THROUGH BOTH END WALLS")
	mk(2, GF, 131.0, GH + 2.0, "HEAVY GANTRY (RTG) 28 M SPAN - LEGS ON R 117.5 AND 145.5 - LIFTS AN ANVIL OFF THE CAR ONTO THE SPMT")
	mk(3, 120.0, LANE_R, 1.5, "SPMT LANE - SELF-PROPELLED MODULAR TRANSPORTER, 16 AXLE LINES")
	mk(4, 16.0, 142.0, 7.0, "HEAVY LIFT 24 X 20 M - JUGGERNAUT-CLASS - TO THE SURFACE")
	mk(5, TUBE.x, TUBE.y, 15.5, "BIG LAUNCH TUBE - ANVIL AND SMALLER - CRADLE TO THE SURFACE IRIS")
	_T = T0



# ------------------------------------------------------------------ working details in open space (owner 2026-12-11)
## 1 HEAVY STRIP CONTROL CABIN: raised on legs south of the lane (f 100-110, r 148-154), glazed to the gantry and the
##   tube, two operators; a status board flips LOAD / TRANSFER / LAUNCH with the loop.
## 2 FOAM MONITORS: two foam cannon towers with hydrant cabinets covering the gantry and the tube mouth (f 60, 140).
## 3 ANVIL CARGO-POD STAGING: a pod rack (f 34-62, r 147-151) and a rail-guided pod loader over it: each loop it lifts
##   the pod from bay 1 onto the inspection stand (bay 3, scanner ring lights while it checks), then puts it back.
## 4 LAUNCH WARNING: rotating beacons on the four tube corners flash from the SPMT's hand-over to the end of the launch
##   (.7-.98); a launch status board on the tube's far wall.
## 5 GANTRY ACCESS: a stair tower and gangway up to the gantry's north runway (f 101-104, north walkway).
## 6 HEAVY LIFT GATE: barrier arm and traffic lights at the heavy lift's east mouth (f 28.6); the arm stays down
##   while the Juggernaut waits on the deck.
static func _details(S: Array) -> void:   # called inside _heavy_hall: _T is already the view's shifted frame
	var T = _T
	var pt = M.part(S, 1.0)
	# 1 control cabin
	for c in [Vector2(100.4, 148.4), Vector2(109.6, 148.4), Vector2(100.4, 153.6), Vector2(109.6, 153.6)]:
		LIB.bx(pt, T, c.x - 0.25, c.x + 0.25, c.y - 0.25, c.y + 0.25, 0.0, 4.0, LIB.rp(Color8(70, 76, 84)))
	LIB.bx(pt, T, 100.0, 110.0, 148.0, 154.0, 4.0, 4.4, LIB.rp(Color8(80, 84, 86)))
	LIB.bx(pt, T, 100.2, 109.8, 148.2, 153.8, 4.4, 7.0, LIB.rp(Color8(96, 104, 110)))
	LIB.bx(pt, T, 99.9, 110.1, 147.9, 154.1, 7.0, 7.3, LIB.rp(Color8(70, 76, 84)))
	M.dpoly(pt, T, [Vector3(100.4, 148.19, 5.0), Vector3(109.6, 148.19, 5.0), Vector3(109.6, 148.19, 6.6), Vector3(100.4, 148.19, 6.6)], G.GLASS, Vector3(0, -1, 0))
	M.dpoly(pt, T, [Vector3(109.81, 148.4, 5.0), Vector3(109.81, 153.6, 5.0), Vector3(109.81, 153.6, 6.6), Vector3(109.81, 148.4, 6.6)], G.GLASS, Vector3(1, 0, 0))
	for st in 8:   # stair up the west side
		LIB.bx(pt, T, 98.2 + st * 0.0, 99.8, 153.6 - st * 0.7, 154.3 - st * 0.7, st * 0.5, st * 0.5 + 0.12, LIB.rp(Color8(110, 114, 116)))
	var phase = "LOAD" if PH < 0.42 else ("TRANSFER" if PH < 0.76 else "LAUNCH")
	var bc = {"LOAD": Color8(240, 200, 60), "TRANSFER": Color8(80, 200, 255), "LAUNCH": Color8(240, 70, 50)}[phase]
	LIB.bx(pt, T, 103.0, 107.0, 148.18, 148.2, 7.35, 8.2, LIB.rp(bc))
	fig(S, WORKER, 103.0 / 4.0, vy(150.5), 1, "act_0" if int(PH * 48.0) % 8 < 4 else "idle", 4.4)
	fig(S, WORKER, 107.0 / 4.0, vy(151.5), 3, "idle", 4.4)
	# 2 foam monitors
	for fm in [Vector2(60.0, 149.5), Vector2(140.0, 149.5)]:
		LIB.bx(pt, T, fm.x - 0.35, fm.x + 0.35, fm.y - 0.35, fm.y + 0.35, 0.0, 6.0, LIB.rp(Color8(176, 52, 40)))
		LIB.bx(pt, T, fm.x - 0.5, fm.x + 0.5, fm.y - 0.5, fm.y + 0.5, 6.0, 6.4, LIB.rp(Color8(176, 52, 40)))
		var aim = Vector3(fm.x + (8.0 if fm.x < 100.0 else 10.0), fm.y - 6.0, 4.0)
		LIB.rod(pt, T, Vector3(fm.x, fm.y, 6.6), Vector3(lerpf(fm.x, aim.x, 0.18), lerpf(fm.y, aim.y, 0.18), 6.9), 0.16, LIB.rp(Color8(200, 204, 206)), 8)
		LIB.bx(pt, T, fm.x + 0.8, fm.x + 1.8, fm.y + 1.2, fm.y + 1.8, 0.0, 1.6, LIB.rp(Color8(176, 52, 40)))   # hydrant cabinet
		LIB.bx(pt, T, fm.x + 0.9, fm.x + 1.7, fm.y + 1.19, fm.y + 1.2, 0.7, 1.4, LIB.rp(Color8(230, 230, 220)))
	# 3 Anvil cargo-pod staging rack and its rail-guided loader
	LIB.bx(pt, T, 33.6, 62.4, 151.4, 151.7, 0.0, 0.1, LIB.rp(STEEL_L))   # loader rail
	LIB.bx(pt, T, 33.6, 62.4, 155.0, 155.3, 0.0, 0.1, LIB.rp(STEEL_L))
	for b in 7:
		var bf = 35.0 + b * 4.0
		LIB.bx(pt, T, bf - 1.6, bf + 1.6, 147.0, 151.0, 0.0, 0.3, LIB.rp(ORANGE if b != 3 else Color8(60, 64, 66)))
		if b != 1 and b != 3:
			cargo_pod(pt, T, bf, 0.3)
	# bay 3 is the pod inspection stand: a scanner ring the pod sits inside while it is checked (.3-.6)
	for k in 12:
		var a0 = TAU * k / 12.0
		var a1 = TAU * (k + 1) / 12.0
		M.dline(pt, T, Vector3(47.0 + cos(a0) * 2.0, 149.0, 1.6 + sin(a0) * 2.0), Vector3(47.0 + cos(a1) * 2.0, 149.0, 1.6 + sin(a1) * 2.0),
			Color8(80, 200, 255) if PH >= 0.34 and PH < 0.58 else Color8(70, 76, 84), Vector3(0, -1, 0))
	LIB.bx(pt, T, 44.6, 45.0, 148.8, 149.2, 0.0, 3.8, LIB.rp(Color8(60, 64, 66)))
	LIB.bx(pt, T, 49.0, 49.4, 148.8, 149.2, 0.0, 3.8, LIB.rp(Color8(60, 64, 66)))
	# the loader: bay 1 (f 39) -> inspection stand (f 47) .1-.3, waits, back to bay 1 .6-.82
	var lf = float(trk([[0.0, 39.0], [0.14, 39.0], [0.28, 47.0], [0.64, 47.0], [0.78, 39.0], [1.0, 39.0]], false, PH))
	var lift = ss2(0.1, 0.14, PH) - ss2(0.28, 0.3, PH) + ss2(0.6, 0.64, PH) - ss2(0.78, 0.82, PH)
	var lp = M.part(S, 1.3)
	for rr in [151.55, 155.15]:
		LIB.bx(lp, T, lf - 1.9, lf - 1.5, rr - 0.3, rr + 0.3, 0.1, 4.2, LIB.rp(YEL))
		LIB.bx(lp, T, lf + 1.5, lf + 1.9, rr - 0.3, rr + 0.3, 0.1, 4.2, LIB.rp(YEL))
	LIB.bx(lp, T, lf - 1.9, lf + 1.9, 147.2, 155.4, 4.2, 4.6, LIB.rp(YEL))   # bridge reaches over the rack
	var pz = 0.3 + 0.5 * lift
	LIB.bx(lp, T, lf - 1.5, lf + 1.5, 147.6, 150.4, pz + 2.65, pz + 2.8, LIB.rp(Color8(60, 64, 66)))   # spreader
	for hx in [lf - 1.2, lf + 1.2]:
		M.dline(lp, T, Vector3(hx, 149.0, 4.2), Vector3(hx, 149.0, pz + 2.8), Color8(40, 40, 40))
	var on_loader = (PH >= 0.1 and PH < 0.3) or (PH >= 0.6 and PH < 0.82)
	if on_loader:
		cargo_pod(pt, T, lf, pz)
	elif PH >= 0.3 and PH < 0.6:
		cargo_pod(pt, T, 47.0, 0.3)
	else:
		cargo_pod(pt, T, 39.0, 0.3)
	# 4 launch warning beacons (tube corners) and the launch status board
	var warn = PH >= 0.7 and PH < 0.98
	for bk in [Vector2(156.0, 133.6), Vector2(188.4, 133.6), Vector2(156.0, 152.4), Vector2(188.4, 152.4)]:
		var on = warn and int(PH * 96.0) % 2 == 0
		LIB.cylz(pt, T, bk.x, bk.y, 15.0 if bk.y < 140.0 else 2.4, (15.0 if bk.y < 140.0 else 2.4) + 0.4, 0.22, LIB.rp(Color8(255, 150, 40) if on else Color8(120, 70, 30)), 8)
	LIB.bx(pt, T, 166.0, 178.0, 134.02, 134.06, 9.0, 11.0, LIB.rp(Color8(30, 32, 34)))
	LIB.bx(pt, T, 166.4, 177.6, 134.07, 134.1, 9.3, 10.7, LIB.rp(Color8(240, 70, 50) if warn else Color8(70, 200, 110)))
	# 5 gantry access stair and gangway (north walkway)
	for st2 in 10:
		LIB.bx(pt, T, 101.0, 103.0, 116.3, 117.9, st2 * 1.5, st2 * 1.5 + 0.12, LIB.rp(Color8(110, 114, 116)))
	for c2 in [Vector2(101.0, 116.3), Vector2(103.0, 116.3), Vector2(101.0, 117.9), Vector2(103.0, 117.9)]:
		LIB.bx(pt, T, c2.x - 0.06, c2.x + 0.06, c2.y - 0.06, c2.y + 0.06, 0.0, 15.6, LIB.rp(YEL))
	LIB.bx(pt, T, 90.0, 103.0, 116.3, 117.2, 15.0, 15.15, LIB.rp(Color8(110, 114, 116)))   # gangway to the runway girder
	LIB.bx(pt, T, 90.0, 103.0, 116.3, 116.36, 15.15, 16.2, LIB.rp(YEL))
	# 6 heavy lift gate at the lift's east mouth
	for gp in [132.6, 143.4]:
		LIB.bx(pt, T, 28.4, 28.9, gp - 0.25, gp + 0.25, 0.0, 1.3, LIB.rp(Color8(60, 64, 66)))
	LIB.bx(pt, T, 28.55, 28.75, 132.6, 143.4, 1.05, 1.25, LIB.rp(Color8(240, 70, 50)))
	for st3 in range(0, 10, 2):
		LIB.bx(pt, T, 28.54, 28.76, 133.0 + st3 * 1.05, 133.5 + st3 * 1.05, 1.05, 1.25, LIB.rp(Color8(240, 240, 240)))
	LIB.bx(pt, T, 29.0, 29.3, 131.6, 131.9, 0.0, 3.2, LIB.rp(Color8(50, 52, 54)))
	LIB.bx(pt, T, 29.0, 29.4, 131.5, 132.0, 3.2, 4.0, LIB.rp(Color8(30, 30, 32)))
	LIB.cylz(pt, T, 29.42, 131.75, 3.6, 3.85, 0.12, LIB.rp(Color8(240, 60, 50)), 8)
	mk(6, 105.0, 151.0, 8.5, "HEAVY STRIP CONTROL CABIN - RAISED, GLAZED TO THE GANTRY AND THE TUBE - LOAD / TRANSFER / LAUNCH BOARD")
	mk(7, 48.0, 151.0, 5.0, "ANVIL CARGO-POD STAGING - RACK, INSPECTION STAND, RAIL-GUIDED POD LOADER")
	mk(8, 60.0, 149.5, 7.0, "FOAM MONITOR + HYDRANT")


static func cargo_pod(pt: Dictionary, T: Dictionary, f: float, z: float) -> void:   # an Anvil cargo pod 2.8 x 3.4 x 2.6 m
	LIB.bx(pt, T, f - 1.4, f + 1.4, 147.3, 150.7, z, z + 2.6, LIB.rp(Color8(92, 104, 86)))
	G._haz(pt, T, Vector3(f - 1.4, 150.71, z + 1.9), Vector3(f + 1.4, 150.71, z + 1.9), 8, Vector3(0, 1, 0))
	LIB.bx(pt, T, f - 0.3, f + 0.3, 150.7, 150.74, z + 0.4, z + 1.4, LIB.rp(Color8(200, 204, 206)))
