extends "res://tools/art/g13_floor_kit.gd"
## G13 LOG-01a-R: TUNNEL PORTAL contact sheet (a proposal for the owner's review; research in docs/g13/portal/RESEARCH.md).
## The link portal is a dig-zone wing template (G13 decision 4): it stands in the 6-tile north dig zone behind a hall
## back wall, its 3-tile vehicle door through the wall, and it is where an MB-10 Leviathan starts a link and, once the
## link is bored and lined, where traffic enters it. Drawn at true scale with the game's own models: the Leviathan
## (tools/art/g12_borer_models.gd mb10, 8.7 m tall) and the APC (a_cg_apc).
## Portal, tiles (4 m), north dig zone y 0 .. -6:
##   hall side   approach apron x 7.6-11.4, y 0-2.6: stop line, closure booms, a gantry at y 3.0 carrying the lane signals
##               and the over-height detector (beam at 9.6 m: the Leviathan's 8.7 m plus clearance)
##   door        3 tiles (12 m) through the hall wall, x 8-11
##   bulkhead    y -1.0 .. -1.6: a 2.4 m concrete blast bulkhead with two 6 m blast-door leaves hinged on its link side
##               (a blast from the link slams them shut); open in both views
##   chamber     y -1.6 .. -6, wing walls x 7 and 12: control booth (west), lamps, jet fans
##   eye         the link's face at y -6: concrete headwall ring and the rubber seal ring the shield enters through
## STATE launch   the Leviathan on its launch guide rails, a reaction frame behind its shield, cutter turning at the eye;
##               muck belt out to a skip in the hall, ventilation fan and duct, lining segments stacked; booms down.
## STATE service  the link bored and lined: cradle and frame gone, two lanes, entrance lighting round the eye, jet fans;
##               booms up, lane signals; one APC leaves into the link while another arrives and parks (seamless loop).
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=portal --frames=0-31 --out=<abs dir>
const B = preload("res://tools/art/g12_borer_models.gd")
const BL = preload("res://tools/art/g12_lib.gd")
const VEH = preload("res://tools/art/g12_roster_models_veh.gd")

const NCUT := [6.0, 13.0, -7.0, -1.0]
const EYE_Y := -6.0
const EYE_X := 9.5
const EYE_Z := 4.6     # the Leviathan's cutter centre above its crawlers' ground
const EYE_R := 4.2     # m: seal ring radius (cutter 4.1 m)
const LEVI := Vector2(9.5, -4.43)   # model origin; yaw -PI/2 puts the cutter nose on the eye
const PARK := Vector2(14.0, 2.6)    # the hall parking spot (service loop)
const C_CONC := Color8(150, 146, 136)
const C_WALL := Color8(206, 210, 206)
const C_DESK := Color8(80, 88, 96)
const ENG := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(60, 84, 120),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 200, 40), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}
const GUARD := {"role": "scale", "weapon": "rifle", "wlen": 6.5, "pack": "none", "suit": Color8(72, 80, 62),
	"plate": Color8(56, 62, 50), "helm": Color8(62, 68, 54), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.4, "web": Color8(56, 62, 50)}

static var STATE = "launch"


static func launch() -> bool:
	return STATE == "launch"


static func spec() -> Dictionary:
	STATE = "launch"
	var paint: Array = []
	paint += hatch_segs(7.65, 0.1, 11.35, 2.5, Color(0.95, 0.78, 0.2, 0.22), 0.5)
	paint += rect_segs(7.6, 0.05, 11.4, 2.6, Color(0.95, 0.78, 0.2, 0.7), 0.25)
	paint += [[Vector2(7.6, 2.6), Vector2(11.4, 2.6), Color(0.95, 0.95, 0.9, 0.9)]]   # stop line
	return {
		"name": "TUNNEL PORTAL - CONTACT SHEET (LOG-01a-R) - LAUNCH",
		"file": "floor_portal", "frames": 32, "key": 8, "paint": paint, "hall": _hall_build, "bunker_fixtures": true,
		"sub": "PROPOSAL FOR REVIEW - DIG-ZONE WING TEMPLATE, 5 x 6 TILES BEHIND THE NORTH WALL, 12 M DOOR - THE MB-10 LEVIATHAN STARTS A LINK: LAUNCH RAILS, REACTION FRAME, SEAL RING AT THE EYE, MUCK BELT, VENT DUCT - TRUE SCALE",
		"tubes": [{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [8, 11], "deep": false, "build": _wing, "cross": _cross}],
		"closeups": [
			{"at": [9.5, -4.0, 0.3], "size": [430, 260], "frame": 8, "title": "THE LEVIATHAN AT THE EYE - CUTTER TURNING IN THE SEAL RING"},
			{"at": [9.5, 0.6, 0.2], "size": [430, 260], "frame": 16, "title": "BLAST BULKHEAD, 12 M DOOR, APPROACH GANTRY, BOOMS"},
		],
		"strip": [
			{"frame": 2, "text": "THE LEVIATHAN SITS ON ITS LAUNCH RAILS, NOSE IN THE SEAL RING", "at": [9.5, -4.6, 0.3]},
			{"frame": 10, "text": "ITS SHIELD PUSHES OFF THE REACTION FRAME UNTIL THE FIRST RINGS ARE BUILT", "at": [9.5, -3.9, 0.3]},
			{"frame": 18, "text": "MUCK RIDES THE BELT OUT TO THE SKIP; THE FAN FEEDS AIR TO THE FACE", "at": [10.9, 0.0, 0.3]},
			{"frame": 26, "text": "THE CREW RUN IT FROM THE BOOTH; LINING SEGMENTS WAIT FOR THE ATLAS", "at": [7.6, -4.6, 0.3]},
		],
		"strip_at": [9.5, -2.0, 0.2], "strip_size": [434, 280],
	}


# ------------------------------------------------------------------ helpers
static func lamp(pt: Dictionary, x: float, y: float, z: float, on: bool, ok := true) -> void:
	cz(pt, x, y, z, z + 0.12, 0.08, (Color8(110, 220, 120) if ok else Color8(230, 60, 40)) if on else Color8(50, 56, 54), 8)


static func ring_pts(cx: float, y: float, cz0: float, r: float, n: int, floor_z := -100.0) -> Array:
	var out: Array = []
	for i in n:
		var a = TAU * float(i) / float(n)
		out.append(Vector3(cx + r / 4.0 * cos(a), y, maxf(cz0 + r * sin(a), floor_z)))
	return out


static func build_clipped(S: Array, fn: Callable) -> void:
	# build a model into its own scene and drop every face that reaches past the eye (inside the rock / the link)
	var S2: Array = []
	fn.call(S2)
	for p in S2:
		if p.has("draw") or not p.has("f"):
			continue
		var nf: Array = []
		for fc in p.f:
			var ok := true
			for qv: Vector3 in fc.w:
				if qv.y < EYE_Y * 4.0 - 0.05:
					ok = false
					break
			if ok:
				nf.append(fc)
		p.f = nf
	M.merge(S, S2, 1.0, 0.0, 30)


static func apc_at(S: Array, p: Vector2, yaw: float, clip := false) -> void:
	if REC_ONLY:
		return
	var fn = func(S3): VEH.build("a_cg_apc", S3, M.sub(_T, w(Vector3(p.x, p.y, 0.0)), yaw), {})
	if clip:
		build_clipped(S, fn)
	else:
		fn.call(S)


# ================================================================== the hall side
static func _hall_build(S: Array) -> void:
	var pt = M.part(S, 1)
	# approach gantry at y 3.0: two posts, a beam at 9.6-10.0 m, two lane signals, the over-height detector
	for gx in [7.4, 11.6]:
		rod(pt, Vector3(gx, 3.0, 0.0), Vector3(gx, 3.0, 10.0), 0.1, STEEL_D)
	bx(pt, 7.35, 11.65, 2.95, 3.05, 9.6, 10.0, STEEL_D)
	var sig = signals()
	for s in [[9.0, sig.out], [10.0, sig.inn]]:   # lane signals over each lane: green arrow / red X
		bx(pt, s[0] - 0.18, s[0] + 0.18, 3.06, 3.14, 8.9, 9.55, Color8(30, 30, 30))
		var c = Color8(80, 230, 110) if s[1] else Color8(240, 50, 40)
		glow(pt, Vector3(s[0], 3.15, 9.22), 0.35, Color(c.r, c.g, c.b, 0.85))
	for gx in [7.42, 11.58]:   # over-height detector heads (emitter / receiver) at 9.6 m
		bx(pt, gx - 0.06, gx + 0.06, 2.9, 3.1, 9.0, 9.3, Color8(230, 200, 40))
	ln(pt, Vector3(7.48, 3.0, 9.15), Vector3(11.52, 3.0, 9.15), Color(1.0, 0.2, 0.15, 0.35))
	# closure booms either side of the apron: down across both lanes in launch (link closed), up in service
	for b in [[7.55, 1.0], [11.45, -1.0]]:
		var bxp: float = b[0]
		bx(pt, bxp - 0.12, bxp + 0.12, 2.25, 2.55, 0.0, 1.1, Color8(230, 200, 40))
		if launch():
			bx(pt, minf(bxp, bxp + b[1] * 1.85), maxf(bxp, bxp + b[1] * 1.85), 2.37, 2.43, 1.0, 1.1, Color8(240, 240, 236))
		else:
			bx(pt, bxp - 0.03, bxp + 0.03, 2.37, 2.43, 1.1, 8.5, Color8(240, 240, 236))
	# portal sign plate on the hall wall beside the door
	bx(pt, 11.2, 12.4, 0.0, 0.05, 6.4, 7.2, Color8(30, 60, 110))
	if launch():
		_hall_launch(S, pt)
	else:
		_hall_service(S, pt)
	wall_services(S, [[8, 11]], [], false)


static func _hall_launch(S: Array, pt: Dictionary) -> void:
	# muck skip at the belt's end; the ventilation fan on its stand; the skip watcher; an APC parked out of the way
	bx(pt, 10.45, 11.55, 3.4, 4.6, 0.0, 1.6, Color8(200, 150, 40))
	bx(pt, 10.5, 11.5, 3.45, 4.55, 1.4, 1.45, Color8(110, 96, 78))   # spoil heaped in it
	bx(pt, 7.6, 8.4, 3.5, 4.5, 0.0, 1.6, Color8(60, 110, 170))
	var fa = TAU * PH * 8.0
	for bl in 4:
		ln(pt, Vector3(8.0, 4.51, 0.8), Vector3(8.0 + 0.28 * cos(fa + TAU * bl / 4.0), 4.51, 0.8 + 0.28 * sin(fa + TAU * bl / 4.0)), Color8(30, 30, 30), Vector3(0, 1, 0))
	fig(S, ENG, 11.9, 4.0, 4, "act_0" if int(PH * 32.0) % 6 < 2 else "idle")
	apc_at(S, PARK, PI)
	beacon(pt, 11.6, 3.0, 10.1)


static func _hall_service(S: Array, pt: Dictionary) -> void:
	fig(S, GUARD, 12.0, 2.9, face_k(Vector2(9.5, 0.0 - 2.9).angle()), "idle")   # portal guard by the gantry


# ================================================================== the wing behind the wall
static func _wing(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, NCUT[0], NCUT[1], NCUT[2], NCUT[3], -0.03, -0.01, Color8(58, 54, 50))
	bx(pt, 7.0, 12.0, -6.0, -1.0, -0.01, 0.0, Color8(124, 122, 116))   # wing floor
	# wing walls (low on the camera sides), the blast bulkhead with its 12 m door, the two blast-door leaves (open)
	bx(pt, 6.94, 7.0, -6.0, -1.6, 0.0, 6.0, C_CONC)               # west wall (far side, full)
	bx(pt, 12.0, 12.06, -6.0, -1.6, 0.0, 1.1, C_CONC)             # east wall, cut
	bx(pt, 7.0, 8.0, -1.6, -1.0, 0.0, 1.1, C_CONC)                # bulkhead either side of the door, cut at 1.1 m
	bx(pt, 11.0, 12.0, -1.6, -1.0, 0.0, 1.1, C_CONC)
	haz(pt, Vector3(7.05, -1.3, 1.101), Vector3(7.95, -1.3, 1.101), 4, Vector3(0, 0, 1))
	haz(pt, Vector3(11.05, -1.3, 1.101), Vector3(11.95, -1.3, 1.101), 4, Vector3(0, 0, 1))
	for hx in [[7.82, 7.98], [11.02, 11.18]]:   # hinge posts
		bx(pt, hx[0], hx[1], -1.7, -1.6, 0.0, 10.4, STEEL_D)
	# leaves swung back on the link side; the east leaf faces the camera, so it is cut at 1.1 m like every camera-side wall
	bx(pt, 7.75, 7.97, -3.15, -1.72, 0.0, 10.0, Color8(120, 126, 130))
	haz(pt, Vector3(7.975, -3.1, 9.6), Vector3(7.975, -1.77, 9.6), 6, Vector3(1, 0, 0))
	bx(pt, 11.03, 11.25, -3.15, -1.72, 0.0, 1.1, Color8(120, 126, 130))
	haz(pt, Vector3(11.14, -3.1, 1.101), Vector3(11.14, -1.77, 1.101), 6, Vector3(0, 0, 1))
	cabinet(pt, 7.05, 7.5, -1.75, -1.65, 1.9, Color8(80, 88, 96))   # overpressure sensor + door control
	lamp(pt, 7.27, -1.76, 1.6, true, true)
	_eye(pt)
	# chamber lighting on the west wall
	for ly in [-2.5, -4.0, -5.5]:
		cz(pt, 7.03, ly, 5.6, 5.7, 0.08, Color8(255, 236, 190), 6)
	# control booth (west), glazed toward the machine
	bx(pt, 7.05, 7.9, -5.75, -4.55, 0.0, 0.05, Color8(100, 104, 108))
	bx(pt, 7.85, 7.9, -5.75, -4.55, 0.0, 1.0, C_WALL)
	pg(pt, [Vector3(7.9, -5.75, 1.0), Vector3(7.9, -4.55, 1.0), Vector3(7.9, -4.55, 2.4), Vector3(7.9, -5.75, 2.4)], Color(0.6, 0.8, 0.9, 0.35), Vector3(1, 0, 0))
	bx(pt, 7.1, 7.3, -5.65, -4.65, 0.0, 0.85, C_DESK)
	if launch():
		_wing_launch(S, pt)
	else:
		_wing_service(S, pt)


static func _eye(pt: Dictionary) -> void:
	# the link's face: concrete headwall ring round the opening, the rubber seal ring, the dark bore behind
	var face_col = Color8(132, 128, 120)
	var outer = ring_pts(EYE_X, EYE_Y + 0.01, EYE_Z, EYE_R + 1.4, 28, 0.0)
	var inner = ring_pts(EYE_X, EYE_Y + 0.02, EYE_Z, EYE_R, 28, 0.0 if not launch() else -100.0)
	for i in 28:   # headwall ring as quads
		var j = (i + 1) % 28
		pg(pt, [outer[i], outer[j], inner[j], inner[i]], face_col, Vector3(0, 1, 0))
	var seal = ring_pts(EYE_X, EYE_Y + 0.03, EYE_Z, EYE_R, 28, -100.0)
	for i in 28:
		var j = (i + 1) % 28
		ln(pt, seal[i], seal[j], Color8(24, 24, 22), Vector3(0, 1, 0))
	var dark = ring_pts(EYE_X, EYE_Y + 0.005, EYE_Z, EYE_R, 28, 0.0 if not launch() else -100.0)
	pg(pt, dark, Color8(14, 14, 16), Vector3(0, 1, 0))
	if not launch():   # the lined bore: Atlas lining rings receding into the dark, entrance lighting round the eye
		for k in 4:
			var rr = EYE_R * (0.86 - k * 0.12)
			var rp = ring_pts(EYE_X, EYE_Y + 0.006, EYE_Z - 0.2 * k, rr, 24, 0.0)
			for i in 24:
				ln(pt, rp[i], rp[(i + 1) % 24], Color8(70, 70, 66) if k < 2 else Color8(44, 44, 42), Vector3(0, 1, 0))
		for i in 12:
			var a = PI * 0.05 + PI * 0.9 * float(i) / 11.0
			glow(pt, Vector3(EYE_X + (EYE_R + 0.5) / 4.0 * cos(a), EYE_Y + 0.05, EYE_Z + (EYE_R + 0.5) * sin(a)), 0.3, Color(1.0, 0.95, 0.8, 0.8))


static func _wing_launch(S: Array, pt: Dictionary) -> void:
	# launch guide rails holding the line and level, under the crawlers
	for rx in [8.45, 10.55]:
		bx(pt, rx - 0.06, rx + 0.06, -5.95, -2.0, 0.0, 0.3, STEEL_D)
	# reaction frame behind the shield (removed once the first rings bear the thrust) and temporary rings
	for fx in [8.25, 10.75]:
		bx(pt, fx - 0.08, fx + 0.08, -4.02, -3.9, 0.0, 9.3, Color8(200, 160, 40))
		rod(pt, Vector3(fx, -3.96, 6.0), Vector3(fx, -3.0, 0.0), 0.06, Color8(200, 160, 40))   # back strut to its floor anchor
	bx(pt, 8.25, 10.75, -4.02, -3.9, 9.3, 9.7, Color8(200, 160, 40))
	# the Leviathan on the rails, cutter turning (eight spoke pitches a loop)
	B.POSE = {"rim": 1}
	B.SPIN12 = true
	BL.SPIN = PH * 8.0
	if not REC_ONLY:
		B.build("mb10", S, M.sub(_T, w(Vector3(LEVI.x, LEVI.y, 0.0)), -PI / 2.0))
	B.POSE = {}
	B.SPIN12 = false
	BL.SPIN = 0.0
	# first lining segments stacked for the Atlas (curved concrete pieces)
	for k in 4:
		bx(pt, 7.15, 7.85, -4.25, -3.35, k * 0.35, k * 0.35 + 0.3, Color8(170, 166, 156))
	# crew: two in the booth, one walking the machine's west side, there and back
	fig(S, ENG, 7.55, -5.4, 0, "act_0" if int(PH * 32.0) % 4 < 2 else "idle")
	fig(S, ENG, 7.55, -4.85, 0, "act_0" if int(PH * 32.0 + 2.0) % 6 < 3 else "idle")
	var q = along([Vector2(8.15, -2.3), Vector2(8.15, -3.75)], 0.5 - 0.5 * cos(TAU * PH))
	fig(S, ENG, q.p.x, q.p.y, 6 if sin(TAU * PH) > 0.0 else 2, "walk_%d" % (int(PH * 64.0) % 6))


static func _wing_service(S: Array, pt: Dictionary) -> void:
	# two lanes into the link, the centre line, lane arrows; two jet fans hung high either side of the eye
	for ly in range(0, 9):
		var y0 = -1.7 - ly * 0.5
		ln(pt, Vector3(9.5, y0, 0.01), Vector3(9.5, y0 - 0.25, 0.01), Color8(230, 220, 190), Vector3(0, 0, 1))
	for jx in [8.1, 10.9]:
		cz(pt, jx, -5.3, 8.6, 9.6, 0.32, Color8(170, 176, 180), 12)
		rod(pt, Vector3(jx, -5.3, 9.6), Vector3(jx, -5.3, 10.6), 0.04, STEEL_D)
	fig(S, ENG, 7.55, -5.1, 0, "act_0" if int(PH * 32.0) % 8 < 3 else "idle")   # the portal controller in the booth


# ================================================================== things crossing the door (drawn by the kit in both layers)
static func _cross(S: Array) -> void:
	var pt = M.part(S, 1)
	if launch():
		# muck belt from the Leviathan's gantry out through the door to the skip; spoil lumps riding it
		for ty in [-2.2, -0.6, 1.0, 2.6]:
			rod(pt, Vector3(10.95, ty, 0.0), Vector3(10.95, ty, 2.3), 0.05, STEEL_D)
		bx(pt, 10.8, 11.1, -2.4, 3.7, 2.3, 2.42, Color8(40, 40, 40))
		for k in 10:
			var u = fposmod(PH * 2.0 + k / 10.0, 1.0)
			bx(pt, 10.88, 11.02, -2.3 + u * 5.9, -2.18 + u * 5.9, 2.42, 2.55, Color8(110, 96, 78))
		# ventilation duct from the fan over the door to the gantry
		for dy in [3.5, 1.5, -0.5, -2.2]:
			cz(pt, 8.0, dy - 0.1, 1.6 if dy > 3.0 else 6.0, 6.0 if dy > 3.0 else 6.1, 0.12 if dy > 3.0 else 0.05, Color8(230, 200, 40), 8)
		ln(pt, Vector3(8.0, 3.5, 6.0), Vector3(8.0, -2.3, 6.0), Color8(230, 200, 40))
		ln(pt, Vector3(8.06, 3.5, 6.0), Vector3(8.06, -2.3, 6.0), Color8(200, 170, 30))
		return
	# service: one APC leaves into the link while another arrives and parks where it stood (swap: seamless)
	var d = depart_pose()
	var a = arrive_pose()
	apc_at(S, d.p, float(d.yaw), true)
	apc_at(S, a.p, float(a.yaw), true)


static func signals() -> Dictionary:
	if launch():
		return {"out": false, "inn": false}
	return {"out": PH >= 0.04 and PH < 0.46, "inn": PH >= 0.50 and PH < 0.92}


static func depart_pose() -> Dictionary:
	# from the parking spot (facing west) round onto the west lane, north through the door into the link
	if PH < 0.05:
		return {"p": PARK, "yaw": PI}
	if PH < 0.45:
		var q = along([PARK, Vector2(10.4, 2.6), Vector2(9.0, 1.4), Vector2(9.0, -6.5), Vector2(9.0, -10.0)], ss(0.05, 0.45, PH))
		return {"p": q.p, "yaw": float(q.yaw)}
	return {"p": Vector2(9.0, -10.0), "yaw": -PI / 2.0}


static func arrive_pose() -> Dictionary:
	# out of the link on the east lane, a loop round the hall, into the parking spot facing west
	if PH < 0.50:
		return {"p": Vector2(10.0, -10.0), "yaw": PI / 2.0}
	if PH < 0.95:
		var q = along([Vector2(10.0, -10.0), Vector2(10.0, 1.6), Vector2(11.4, 4.0), Vector2(15.4, 4.0), Vector2(15.8, 3.0), Vector2(15.0, 2.6), PARK], ss(0.50, 0.95, PH))
		return {"p": q.p, "yaw": float(q.yaw)}
	return {"p": PARK, "yaw": PI}
