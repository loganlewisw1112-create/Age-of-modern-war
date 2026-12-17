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
const EYE_Z := 3.5     # m: the opening's centre above the floor (ring enlarged 2026-12-16, B-031)
const EYE_R := 5.6     # m: seal ring radius. The MB-10 passes whole: cutter r 4.1 centred 4.6 up (0.4 m clear), crawler corner (3.93, 0) 0.32 m clear;
#                        the circle is cut by the floor, a chord 8.74 m wide, and the floor runs level into it (flat invert)
const LEVI := Vector2(9.5, -4.43)   # model origin; yaw -PI/2 puts the cutter nose on the eye
const PARK := Vector2(14.0, 4.6)    # the hall parking spot (service loop), south of the gantry line: the way out clears its posts and the booms
const GATE_X0 := 8.0   # the door passage through the hall wall (gate tiles; the wall is 1 tile deep)
const GATE_X1 := 11.0
const DOOR_X := 9.5     # the door's axis (gate centre = the eye's axis): the APC (6 m wide) runs on it through the passage, the chamber and the bore
# B-075: both service paths are one straight run on the door axis from the hall side of the gantry (y 3.2 / 5.4) to 12 / 10 tiles down the link,
# so the APC is straight on the axis for the whole 4 m passage plus 1.5 tiles (6 m) either side before it turns (APC 8.5 m long).
const DEPART_PATH := [PARK, Vector2(10.9, 4.6), Vector2(DOOR_X, 3.2), Vector2(DOOR_X, -12.0)]
const ARRIVE_PATH := [Vector2(DOOR_X, -10.0), Vector2(DOOR_X, 5.4), Vector2(10.3, 6.2), Vector2(15.3, 6.2), Vector2(16.0, 5.5), Vector2(16.0, 5.3), Vector2(15.3, 4.6), PARK]
const C_CONC := Color8(150, 146, 136)
const C_WALL := Color8(206, 210, 206)
const C_DESK := Color8(80, 88, 96)
const ENG := {"role": "scale", "weapon": "none", "wlen": 0.4, "pack": "none", "suit": Color8(60, 84, 120),
	"plate": Color8(240, 200, 40), "helm": Color8(240, 200, 40), "visor": Color8(60, 66, 60), "boot": Color8(50, 50, 48),
	"head": "open", "bulk": 2.0, "web": Color8(240, 200, 40)}
const GUARD := {"role": "scale", "weapon": "rifle", "wlen": 6.5, "pack": "none", "suit": Color8(72, 80, 62),
	"plate": Color8(56, 62, 50), "helm": Color8(62, 68, 54), "visor": Color8(60, 66, 60), "boot": Color8(30, 30, 30),
	"head": "open", "bulk": 2.4, "web": Color8(56, 62, 50)}

const COLLAR_TOP := 0.6    # m: the cast collar's radial depth over the crown (B-047: the wall above it must show 8 px or more of concrete)
const COLLAR_SIDE := 1.4   # m: ... at the sides and at the feet, where the collar stands on the floor
const AXIS_FADE := 6.4     # m: how far into the bore the light lasts (the view's FADE_DEPTH 1.6 tiles)

static var STATE = "launch"
static var FIT := false    # the fit-out stage: the opening is closed by the soft-eye panel, nothing bored yet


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


## The opening as an arch: the circle (cx, cz0, r) from where it leaves the floor on the right, over the top, to where it meets the floor on the
## left (n + 1 points, exact floor corners). The floor chord closes it. A circle that stays above `floor_z` comes back whole.
static func arch_pts(cx: float, y: float, cz0: float, r: float, n: int, floor_z := 0.0) -> Array:
	var out: Array = []
	var lo := asin(clampf((floor_z - cz0) / r, -1.0, 1.0))
	for i in n + 1:
		var a := lo + (PI - 2.0 * lo) * float(i) / float(n)
		out.append(Vector3(cx + r / 4.0 * cos(a), y, maxf(cz0 + r * sin(a), floor_z)))
	return out


## Radial depth of the cast collar at angle a above the horizontal: thin over the crown, full at the sides and feet.
static func collar_t(a: float) -> float:
	if sin(a) <= 0.0:
		return COLLAR_SIDE
	return COLLAR_TOP + (COLLAR_SIDE - COLLAR_TOP) * cos(a) * cos(a)


## The collar's outer edge, from where it leaves the floor on the right over the crown to the floor on the left (n + 1 points).
static func collar_outer(n: int, y := EYE_Y + 0.01) -> Array:
	var lo := asin(clampf(-EYE_Z / (EYE_R + COLLAR_SIDE), -1.0, 1.0))
	var out: Array = []
	for i in n + 1:
		var a := lo + (PI - 2.0 * lo) * float(i) / float(n)
		var r := EYE_R + collar_t(a)
		out.append(Vector3(EYE_X + r / 4.0 * cos(a), y, maxf(EYE_Z + r * sin(a), 0.0)))
	return out


## Screen distance (px, negative inside) from a point of the wall to the collar's outline: lamps must stand 4 px clear of it.
static func collar_clear(p: Vector3) -> float:
	var poly := PackedVector2Array()
	for q in collar_outer(40):
		poly.append(M.scr(_T, w(q)))
	var c := M.scr(_T, w(p))
	var best := INF
	for i in poly.size():
		var cp := Geometry2D.get_closest_point_to_segment(c, poly[i], poly[(i + 1) % poly.size()])
		best = minf(best, c.distance_to(cp))
	return -best if Geometry2D.is_point_in_polygon(c, poly) else best


static func horiz_rod(pt: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, n := 12, r2 := -1.0) -> void:
	M.cyl(pt, _T, w((a + b) * 0.5), w(b) - w(a), r, w(a).distance_to(w(b)) * 0.5, n, BL.rp(col), {"edge": false}, 0.0, r2)


static func build_clipped(S: Array, fn: Callable) -> void:
	# build a model into its own scene and keep what stands in front of the eye's wall plane, cut exactly at the plane
	# (what is behind it is drawn by the sheet driver inside the opening, g13_floor_portal_render.gd, B-050)
	var S2: Array = []
	fn.call(S2)
	plane_cut(S2, CUT_FRONT)
	M.merge(S, S2, 1.0, 0.0, 30)


const CUT_FRONT := 0     # plane_cut modes: the part in front of the wall plane, the part behind it, both
const CUT_BEHIND := 1
const CUT_BOTH := 2
const SLICE_M := 0.5     # m of depth per shaded slice of a vehicle inside the bore
const BORE_BLACK := Color8(12, 12, 14)
static var NO_VEH := false   # the sheet driver builds a frame without the vehicles to find the opening that nothing hides


## The view's light fall inside the bore (portal_view13.gd fade_at: cubed over FADE_DEPTH 1.6 tiles = AXIS_FADE), d metres behind the wall plane.
static func depth_light(d: float) -> float:
	var t := clampf(d / AXIS_FADE, 0.0, 1.0)
	return (1.0 - t) * (1.0 - t) * (1.0 - t)


static func _clip_y(poly: PackedVector3Array, y: float, keep_ge: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var ina := (a.y >= y) == keep_ge
		var inb := (b.y >= y) == keep_ge
		if ina:
			out.append(a)
		if ina != inb:
			out.append(a.lerp(b, (y - a.y) / (b.y - a.y)))
	return out


static func _piece(fc: Dictionary, w: PackedVector3Array, light: float) -> Dictionary:
	var d: Dictionary = fc.duplicate()
	var cen := Vector3.ZERO
	for q in w:
		cen += q
	d.w = w
	d.c = cen / float(w.size())
	d.edge = false   # a cut face has no bevel highlight along its cut
	if light < 1.0:
		d.rp = (fc.rp as Array).map(func(c: Color) -> Color: return BORE_BLACK.lerp(c, light))
	return d


## Cuts every face of a vehicle scene at the eye's wall plane (y = EYE_Y tiles = EYE_Y * 4 m). CUT_FRONT keeps what stands in front, full light.
## CUT_BEHIND keeps what is behind it in SLICE_M steps, each shaded like the floor it stands on (the view's own fall), so the vehicle
## darkens with depth as one solid object and is black where the light is gone. CUT_BOTH is both.
static func plane_cut(S2: Array, mode: int) -> void:
	var py := EYE_Y * 4.0
	for p in S2:
		if p.has("draw") or not p.has("f"):
			continue
		var nf: Array = []
		for fc in p.f:
			var w: PackedVector3Array = fc.w
			var lo := INF
			var hi := -INF
			for q in w:
				lo = minf(lo, q.y)
				hi = maxf(hi, q.y)
			if lo >= py - 0.001:   # wholly in front
				if mode != CUT_BEHIND:
					nf.append(fc)
				continue
			if hi > py + 0.001 and mode != CUT_BEHIND:
				var fr := _clip_y(w, py, true)
				if fr.size() >= 3:
					nf.append(_piece(fc, fr, 1.0))
			if mode == CUT_FRONT:
				continue
			var k := 0
			while float(k) * SLICE_M < AXIS_FADE:
				var y_hi := py - float(k) * SLICE_M
				var y_lo := y_hi - SLICE_M
				k += 1
				if lo >= y_hi or hi <= y_lo:
					continue
				var pc := _clip_y(_clip_y(w, y_hi, false), y_lo, true)
				if pc.size() >= 3:
					var lt := depth_light(py - (y_hi + y_lo) * 0.5)
					if lt > 0.0:
						nf.append(_piece(fc, pc, lt))
		p.f = nf


## Both service APCs at the frame's phase, whole: the part in front of the wall plane in the hall's light, the part behind it darkening with depth.
## The driver renders this and lays it into the opening (the mask is what nothing else hides).
static func vehicle_scene() -> Array:
	var S: Array = []
	if launch():
		return S
	for q in [depart_pose(), arrive_pose()]:
		var S2: Array = []
		apc_at(S2, q.p, float(q.yaw))
		plane_cut(S2, CUT_BOTH)
		S.append_array(S2)
	return S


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
	_vent_fan(pt)
	fig(S, ENG, 11.9, 4.0, 4, "act_0" if int(PH * 32.0) % 6 < 2 else "idle")
	apc_at(S, PARK, PI)
	beacon(pt, 11.6, 3.0, 10.1)


## The ventilation fan (B-043): an axial fan on a skid, round steel casing with a bellmouth, motor hub on spider struts, eight blades turning in the
## mouth, its discharge joined to the vent duct by a flanged stub. Axis along y, mouth toward the camera; real ones: RESEARCH.md "Axial ventilation fan".
const FAN_X := 8.25
const FAN_Z := 1.75
const FAN_R := 1.1
const FAN_Y0 := 3.75
const FAN_Y1 := 4.3
const FAN_FACE := 4.42   # y of the mouth plane (its decals are the sheet fan_blades: y above 4.4)
const FAN_BLADES := 8


static func _vent_fan(pt: Dictionary) -> void:
	var steel := Color8(58, 62, 66)
	var blue := Color8(78, 94, 112)
	bx(pt, FAN_X - 0.34, FAN_X + 0.34, FAN_Y0 - 0.12, FAN_Y1 + 0.2, 0.0, 0.22, Color8(48, 52, 56))    # skid
	for sy in [FAN_Y0 + 0.07, FAN_Y1 - 0.07]:   # saddles under the casing
		bx(pt, FAN_X - 0.26, FAN_X + 0.26, sy - 0.03, sy + 0.03, 0.22, 0.62, steel)
	horiz_rod(pt, Vector3(FAN_X, FAN_Y0, FAN_Z), Vector3(FAN_X, FAN_Y1, FAN_Z), FAN_R, blue, 16)                                   # casing
	horiz_rod(pt, Vector3(FAN_X, FAN_Y0 - 0.04, FAN_Z), Vector3(FAN_X, FAN_Y0 + 0.02, FAN_Z), FAN_R + 0.1, Color8(122, 134, 148), 16)   # discharge flange
	horiz_rod(pt, Vector3(FAN_X, FAN_Y1 - 0.02, FAN_Z), Vector3(FAN_X, FAN_Y1 + 0.03, FAN_Z), FAN_R + 0.1, Color8(122, 134, 148), 16)   # inlet flange
	horiz_rod(pt, Vector3(FAN_X, FAN_Y1 + 0.03, FAN_Z), Vector3(FAN_X, FAN_FACE - 0.01, FAN_Z), FAN_R + 0.22, Color8(98, 114, 132), 16, FAN_R + 0.02)   # bellmouth
	bx(pt, FAN_X - 0.08, FAN_X + 0.08, FAN_Y0 + 0.1, FAN_Y0 + 0.3, FAN_Z + FAN_R, FAN_Z + FAN_R + 0.3, Color8(44, 48, 52))        # terminal box on the casing
	bx(pt, FAN_X - 0.27, FAN_X + 0.27, FAN_Y0 - 0.4, FAN_Y0 - 0.02, 0.62, 2.9, Color8(68, 82, 98))   # plenum behind the discharge, the duct riser stands on it
	bx(pt, FAN_X - 0.3, FAN_X + 0.3, FAN_Y0 - 0.42, FAN_Y0 - 0.38, 2.86, 2.9, Color8(122, 134, 148))   # its flange
	_fan_mouth(pt, TAU * PH * 4.0)


## The mouth seen from the hall: dark housing, motor hub on its struts, the blades at phase `fa`. Decals on the plane y = FAN_FACE.
static func _fan_mouth(pt: Dictionary, fa: float) -> void:
	var y := FAN_FACE
	var rin := FAN_R - 0.08
	var disc: Array = []
	for i in 28:
		var a := TAU * float(i) / 28.0
		disc.append(Vector3(FAN_X + rin / 4.0 * cos(a), y, FAN_Z + rin * sin(a)))
	pg(pt, disc, Color8(34, 40, 48), Vector3(0, 1, 0))
	var lit: Array = []   # the mouth is lit from the hall: a pale crescent on the upper left of the housing
	for i in 12:
		var a := deg_to_rad(95.0 + 110.0 * float(i) / 11.0)
		lit.append(Vector3(FAN_X + rin / 4.0 * cos(a), y + 0.001, FAN_Z + rin * sin(a)))
	for i in 12:
		var a := deg_to_rad(205.0 - 110.0 * float(i) / 11.0)
		lit.append(Vector3(FAN_X + (rin - 0.22) / 4.0 * cos(a), y + 0.001, FAN_Z + (rin - 0.22) * sin(a)))
	pg(pt, lit, Color8(86, 100, 116), Vector3(0, 1, 0))
	for k in 3:   # spider struts holding the motor
		var sa := deg_to_rad(90.0 + 120.0 * float(k) + 30.0)
		ln(pt, Vector3(FAN_X, y + 0.002, FAN_Z), Vector3(FAN_X + rin / 4.0 * cos(sa), y + 0.002, FAN_Z + rin * sin(sa)), Color8(24, 28, 34), Vector3(0, 1, 0))
	for b in FAN_BLADES:   # swept blades: narrow at the root, wide at the tip, the tip trailing the root by more than a pitch; a lit and a shaded half
		var a0 := fa + TAU * float(b) / float(FAN_BLADES)
		var root := 0.5
		var tip := rin - 0.05
		var lead: Array = []
		var mid: Array = []
		var trail: Array = []
		for k in 7:
			var t := float(k) / 6.0
			var r := lerpf(root, tip, t)
			var ang := a0 + 0.95 * pow(t, 1.25)
			var hw := 0.10 + 0.17 * t
			lead.append(_fan_pt(ang + hw, r))
			mid.append(_fan_pt(ang, r))
			trail.append(_fan_pt(ang - hw, r))
		var mid_r: Array = mid.duplicate()
		mid_r.reverse()
		var trail_r: Array = trail.duplicate()
		trail_r.reverse()
		var lit_half: Array = lead + mid_r
		var dark_half: Array = mid + trail_r
		pg(pt, lit_half, Color8(184, 192, 198), Vector3(0, 1, 0))
		pg(pt, dark_half, Color8(104, 112, 122), Vector3(0, 1, 0))
	var hub: Array = []
	for i in 14:
		var a := TAU * float(i) / 14.0
		hub.append(Vector3(FAN_X + 0.52 / 4.0 * cos(a), y + 0.003, FAN_Z + 0.52 * sin(a)))
	pg(pt, hub, Color8(52, 58, 64), Vector3(0, 1, 0))
	var cap: Array = []
	for i in 10:
		var a := TAU * float(i) / 10.0
		cap.append(Vector3(FAN_X + 0.3 / 4.0 * cos(a) - 0.04 / 4.0, y + 0.004, FAN_Z + 0.3 * sin(a) + 0.06))
	pg(pt, cap, Color8(176, 182, 186), Vector3(0, 1, 0))


static func _fan_pt(a: float, r: float) -> Vector3:
	return Vector3(FAN_X + r / 4.0 * cos(a), FAN_FACE + 0.002, FAN_Z + r * sin(a))


static var BEACON_RED := false   # the blocked state's alarm beacon on the door header (B-061): sprite beacon_red only

static func _hall_service(S: Array, pt: Dictionary) -> void:
	if BEACON_RED:
		cz(pt, 11.6, 3.0, 10.1, 12.3, 0.1, Color8(40, 40, 42), 6)             # mast: stands clear above the header so the hall sees it
		cz(pt, 11.6, 3.0, 12.3, 12.45, 0.3, Color8(40, 40, 42), 8)            # base
		cz(pt, 11.6, 3.0, 12.45, 13.1, 0.38, Color8(220, 40, 32), 8, 0.26)    # red lens
		cz(pt, 11.6, 3.0, 13.05, 13.15, 0.2, Color8(255, 170, 150), 6)        # hot core
		glow(pt, Vector3(11.6, 3.0, 12.8), 1.8, Color(1.0, 0.2, 0.15, 0.3))
	fig(S, GUARD, 12.0, 2.9, face_k(Vector2(9.5, 0.0 - 2.9).angle()), "idle")   # portal guard by the gantry


# ================================================================== the wing behind the wall
static func _wing(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 1)
	bx(pt, NCUT[0], NCUT[1], NCUT[2], NCUT[3], -0.03, -0.01, Color8(58, 54, 50))
	bx(pt, 7.0, 12.0, -7.0, -1.0, -0.01, 0.0, Color8(124, 122, 116))   # wing floor, level to the lining: no step at the mouth (ad11 C4)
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
		if collar_clear(Vector3(7.03, ly, 5.65)) < 9.0:   # 4 px clear of the cast collar, lamp radius and all (ad11 C1)
			continue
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
	_trim_lamps(S)


## The shaft lining's wall lamps keep their old spacing; those the enlarged collar covers or comes within 4 px of are taken out (ad11 C1).
static func _trim_lamps(S: Array) -> void:
	var poly := PackedVector2Array()
	for q in collar_outer(40):
		poly.append(M.scr(_T, w(q)))
	var keep: Array = []
	for d in (S[0] as Dictionary).dec:
		if String(d.k) == "poly" and (d.col as Color).r > 0.55 and (d.col as Color).g > 0.5 and (d.col as Color).b > 0.3 and (d.col as Color).r > (d.col as Color).b:
			var c := Vector2.ZERO
			for q in d.w:
				c += M.scr_w(_T.o, q)
			c /= float((d.w as PackedVector3Array).size())
			var best := INF
			for i in poly.size():
				best = minf(best, c.distance_to(Geometry2D.get_closest_point_to_segment(c, poly[i], poly[(i + 1) % poly.size()])))
			if Geometry2D.is_point_in_polygon(c, poly) or best < 9.0:
				continue
		keep.append(d)
	(S[0] as Dictionary).dec = keep


static func _eye(pt: Dictionary) -> void:
	# the link's face: the cast collar round the opening (thin over the crown, full at the sides and feet), the rubber seal ring, the bore behind.
	# The opening is an arch: the round of the bore, cut off by the floor, which runs level into the link (no circle sunk into the floor).
	# What lies inside the opening is painted per pixel by the sprite tool in the game's own projection (g13_portal_sprites.gd _bore);
	# here it is the eye's black, and in the fit-out stage the soft-eye panel.
	var face_col = Color8(132, 128, 120)
	var n := 32
	var outer = collar_outer(n)
	var inner = arch_pts(EYE_X, EYE_Y + 0.02, EYE_Z, EYE_R, n)
	for i in n:   # collar as quads
		pg(pt, [outer[i], outer[i + 1], inner[i + 1], inner[i]], face_col, Vector3(0, 1, 0))
	var joint := Color8(106, 104, 98)
	var edge := Color8(92, 92, 86)
	for i in n:   # the collar's shadow edge against the wall
		ln(pt, outer[i], outer[i + 1], edge, Vector3(0, 1, 0))
	var lo := asin(-EYE_Z / EYE_R)
	for k in range(1, 15):   # cast segment joints, one every 15 degrees from the right foot over the crown
		var a := deg_to_rad(-30.0 + 15.0 * k)
		if EYE_Z + EYE_R * sin(a) < 0.3 or a < lo or a > PI - lo:
			continue
		var r1 := EYE_R + 0.05
		var r2 := EYE_R + collar_t(a) - 0.05
		ln(pt, Vector3(EYE_X + r1 / 4.0 * cos(a), EYE_Y + 0.025, EYE_Z + r1 * sin(a)),
			Vector3(EYE_X + r2 / 4.0 * cos(a), EYE_Y + 0.025, EYE_Z + r2 * sin(a)), joint, Vector3(0, 1, 0))
	var seal = arch_pts(EYE_X, EYE_Y + 0.03, EYE_Z, EYE_R, n)
	var lip = arch_pts(EYE_X, EYE_Y + 0.025, EYE_Z, EYE_R - 0.3, n)   # the brush seal: a dark band on the inside of the ring
	for i in n:
		pg(pt, [seal[i], seal[i + 1], lip[i + 1], lip[i]], Color8(30, 30, 28), Vector3(0, 1, 0))
		ln(pt, seal[i], seal[i + 1], Color8(24, 24, 22), Vector3(0, 1, 0))
		if i % 2 == 0:   # bristles
			ln(pt, seal[i], lip[i], Color8(58, 56, 50), Vector3(0, 1, 0))
	pg(pt, arch_pts(EYE_X, EYE_Y + 0.005, EYE_Z, EYE_R, n), Color8(14, 14, 16), Vector3(0, 1, 0))
	if FIT:
		_soft_eye(pt)
	elif not launch():   # entrance lighting round the eye, on the collar
		for i in 12:
			var a = PI * 0.05 + PI * 0.9 * float(i) / 11.0
			var rl := EYE_R + collar_t(a) * 0.5
			glow(pt, Vector3(EYE_X + rl / 4.0 * cos(a), EYE_Y + 0.05, EYE_Z + rl * sin(a)), 0.3, Color(1.0, 0.95, 0.8, 0.8))


## The soft-eye panel that closes the headwall opening until the shield cuts through it (glass-fibre reinforced concrete in real launches): a pale
## cast panel with shuttering board lines, a bolted steel flange ring and two stiffening ribs.
static func _soft_eye(pt: Dictionary) -> void:
	var pr := EYE_R - 0.3
	pg(pt, arch_pts(EYE_X, EYE_Y + 0.035, EYE_Z, pr, 32), Color8(178, 172, 156), Vector3(0, 1, 0))
	# board joints: VERTICAL, 0.5 m apart. A vertical stays vertical in both views, so the panel lies on the wall plane (B-064: no joints drawn flat to the screen)
	var bxs := -pr + 0.5
	while bxs < pr - 0.3:
		var top := EYE_Z + sqrt(maxf(pr * pr - bxs * bxs, 0.0)) - 0.3
		var low := maxf(EYE_Z - sqrt(maxf(pr * pr - bxs * bxs, 0.0)) + 0.3, 0.3)
		ln(pt, Vector3(EYE_X + bxs / 4.0, EYE_Y + 0.04, low), Vector3(EYE_X + bxs / 4.0, EYE_Y + 0.04, top), Color8(146, 140, 124), Vector3(0, 1, 0))
		bxs += 0.5
	for sx in [-1.5, 1.5]:   # stiffening ribs, 1.5 m either side of the axis
		var top := EYE_Z + sqrt(pr * pr - sx * sx) - 0.3
		ln(pt, Vector3(EYE_X + sx / 4.0, EYE_Y + 0.042, 0.3), Vector3(EYE_X + sx / 4.0, EYE_Y + 0.042, top), Color8(120, 114, 100), Vector3(0, 1, 0))
	var lo := asin(-EYE_Z / pr)
	for k in 36:   # the bolted flange ring
		var a := lo + (PI - 2.0 * lo) * float(k) / 35.0
		var rb := pr - 0.16
		var bz := EYE_Z + rb * sin(a)
		if bz < 0.25:
			continue
		var bxp := EYE_X + rb / 4.0 * cos(a)
		pg(pt, [Vector3(bxp - 0.02, EYE_Y + 0.045, bz - 0.08), Vector3(bxp + 0.02, EYE_Y + 0.045, bz - 0.08), Vector3(bxp + 0.02, EYE_Y + 0.045, bz + 0.08),
			Vector3(bxp - 0.02, EYE_Y + 0.045, bz + 0.08)], Color8(86, 86, 82), Vector3(0, 1, 0))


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
	for jx in [7.38, 11.62]:   # hung on brackets from the face wall beside the enlarged headwall ring, clear of the opening and of the vehicle's 8 m x 8.7 m envelope
		cz(pt, jx, -5.65, 8.6, 9.6, 0.32, Color8(170, 176, 180), 12)
		rod(pt, Vector3(jx, -5.65, 9.1), Vector3(jx, -5.98, 9.1), 0.05, STEEL_D)
		rod(pt, Vector3(jx, -5.65, 9.6), Vector3(jx, -5.98, 10.2), 0.04, STEEL_D)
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
		# ventilation duct from the fan's stub up a riser and along over the door's west edge into the chamber (round, flanged, hung); it ends in a
		# flexible vent bag that bends east and enters the open rear end of the Leviathan's own duct (colours and size of that duct, g12_borer_models.gd)
		var yel := Color8(206, 176, 70)
		var yel_d := Color8(150, 126, 50)
		cz(pt, FAN_X, FAN_Y0 - 0.21, 2.9, DUCT_Z, 0.8, yel, 14)                         # riser off the plenum
		horiz_rod(pt, Vector3(FAN_X, FAN_Y0 - 0.21, DUCT_Z), Vector3(FAN_X, DUCT_END, DUCT_Z), 0.8, yel, 14)   # duct run
		for fy in [2.6, 1.2, -0.2, DUCT_END + 0.05]:   # flanged joints
			horiz_rod(pt, Vector3(FAN_X, fy - 0.03, DUCT_Z), Vector3(FAN_X, fy + 0.03, DUCT_Z), 0.9, yel_d, 14)
		_vent_bag(pt, yel, yel_d)
		for hy in [2.2, 0.7]:   # two stout posts (0.4 m square, base plate, cross-head and a brace) carry the run across the hall
			bx(pt, FAN_X - 0.05, FAN_X + 0.05, hy - 0.05, hy + 0.05, 0.0, 4.2, STEEL_D)
			bx(pt, FAN_X - 0.11, FAN_X + 0.11, hy - 0.11, hy + 0.11, 0.0, 0.12, STEEL_D)
			bx(pt, FAN_X - 0.14, FAN_X + 0.14, hy - 0.07, hy + 0.07, 4.15, 4.45, STEEL_D)
			rod(pt, Vector3(FAN_X, hy, 0.5), Vector3(FAN_X, hy - 0.3, 0.0), 0.07, STEEL_D)   # brace
		return
	# service: one APC leaves into the link while another arrives and parks where it stood (swap: seamless)
	if NO_VEH:
		return
	var d = depart_pose()
	var a = arrive_pose()
	apc_at(S, d.p, float(d.yaw), true)
	apc_at(S, a.p, float(a.yaw), true)


const DUCT_Z := 5.25         # axis height: the run passes under the wall mains (z 6.5 and up), not through them
const DUCT_END := -1.2        # y where the rigid duct stops and the flexible bag starts
const BAG_TO := Vector2(9.825, -2.03)   # the open rear end of the Leviathan's duct (local x -9.6, y -1.3, z 6.1, r 0.7)


## The flexible vent bag: a corrugated sleeve from the rigid duct's end, bending east and sagging a little, into the machine's duct.
static func _vent_bag(pt: Dictionary, col: Color, dark: Color) -> void:
	var p0 := Vector2(FAN_X, DUCT_END)
	var c1 := Vector2(FAN_X, DUCT_END - 1.3)
	var c2 := Vector2(BAG_TO.x, BAG_TO.y + 1.3)
	var n := 22
	var prev := Vector3(p0.x, p0.y, DUCT_Z)
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var u := 1.0 - t
		var q := p0 * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + BAG_TO * (t * t * t)
		var cur := Vector3(q.x, q.y, lerpf(DUCT_Z, 6.1, t) - 0.25 * sin(t * PI))
		var rr := 0.78 - 0.08 * t
		horiz_rod(pt, prev, cur, rr if i % 2 == 0 else rr - 0.07, col if i % 2 == 0 else dark, 12)
		prev = cur


static func signals() -> Dictionary:
	if launch():
		return {"out": false, "inn": false}
	return {"out": PH >= 0.04 and PH < 0.46, "inn": PH >= 0.50 and PH < 0.92}


## Pose on a path of tiles at t 0..1: the position is exactly on the polyline (the straight runs stay in the door passage); the heading is the
## chord from 1.5 tiles behind to 1.5 tiles ahead, snapped to the sprite's 8 facings, so a corner turns over several frames, never 90 deg in one (B-075).
static func path_pose(pts: Array, t: float) -> Dictionary:
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector2).distance_to(pts[i + 1])
	var d := 1.5 / maxf(total, 0.001)
	var q = along(pts, t)
	var a: Vector2 = along(pts, t - d).p
	var b: Vector2 = along(pts, t + d).p
	var yaw := snappedf((b - a).angle(), PI / 4.0)
	return {"p": q.p, "yaw": yaw}


static func depart_pose() -> Dictionary:
	# from the parking spot (facing west) round onto the door axis, north through the door into the link
	if PH < 0.05:
		return {"p": PARK, "yaw": PI}
	if PH < 0.45:
		return path_pose(DEPART_PATH, ss(0.05, 0.41, PH))   # 0.41: frame 7 has it in the passage, frame 8 past the wall (never half over the rim)
	return {"p": DEPART_PATH[-1], "yaw": -PI / 2.0}


static func arrive_pose() -> Dictionary:
	# out of the link on the door axis, south past the gantry, a loop round the hall, into the parking spot facing west
	if PH < 0.50:
		return {"p": ARRIVE_PATH[0], "yaw": PI / 2.0}
	if PH < 0.95:
		var u := 1.0 - (1.0 - (PH - 0.50) / 0.45) * (1.0 - (PH - 0.50) / 0.45)   # eases out: the hairpin into the spot is slow, so it turns through every facing
		return path_pose(ARRIVE_PATH, u)
	return {"p": PARK, "yaw": PI}
