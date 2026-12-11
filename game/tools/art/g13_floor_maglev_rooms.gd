extends "res://tools/art/g13_floor_maglev.gd"
## G13 LOG-05 MAGLEV TERMINAL - THE ROOMS BEHIND THE NORTH WALL, laid open (art pass 3, owner 2026-12-11).
## Same floor, same clock and same metres as tools/art/g13_floor_maglev.gd; this view looks at the module band
## behind the platform hall's north wall (f 12-160 m, r -48 m to the hall's module lane at r +8 m). Every wall is cut
## at 2.4 m so the rooms read from above (section hatch on the cut tops); racks, shafts and cranes keep full height.
##
## What each room does (owner question 2026-12-11 "where does the pivot go - a tube up, the vehicle storage, or both?"):
##   - the vestibule turntable turns the stowed airframe nose-north; the cart runs it through the inner door into the
##     RE-WING BAY, where the overhead re-wing crane lifts it, turns it nose-west and puts the outer wings back on;
##   - the tube's self-driving cradle collects it and drives it west into the SMALL LAUNCH TUBE, then rises with it -
##     the tube goes up through the rock to the surface iris (a launch); the cradle comes back down empty;
##   - two ready airframes wait in the HANGAR STALLS (wings on);
##   - vehicles have their own room: the STORAGE MODULE's vehicle stacker (a tower that lowers one vehicle each half
##     loop onto the floor shuttle, which runs it to the door - the same vehicles leave on the main floor view);
##   - the PALLET HIGH-BAY takes pallets off the conveyor bridge (port 7 m up in the wall) and sends others back;
##   - the WEAPONS LIFT ROOM: a robot cart runs munition racks from the buffer onto the air wing's shared weapons lift.
## So: both - aircraft go into the air transfer hangar and up the tube; vehicles go to the separate vehicle store.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=maglev_rooms --frames=0-47 --out=<abs dir>

const F0 := 12.0      # world f at view tile x 0
const R0 := -48.0     # world r at view tile y 0
const CUT := 2.4      # wall cut height (section)
const ROCK_TOP := Color8(46, 42, 38)
const CUT_FACE := Color8(128, 130, 124)
const TUBE_C := Vector2(105.0, -35.0)   # small launch tube centre (layout: f 96-114, r -44..-26)
const RW := Vector2(136.0, -35.0)       # re-wing spot (the cart stops here: TTC.y - 23)
const BAY_R := -5.0                     # stacker door bay (where the stacker path starts)


static func vx(f: float) -> float:
	return (f - F0) / 4.0


static func vy(r: float) -> float:
	return (r - R0) / 4.0


static func mk(n: int, f: float, r: float, z: float, text: String) -> void:
	mark(n, vx(f), vy(r), z, text)


static func spec() -> Dictionary:
	return {
		"name": "LOG-05 MAGLEV TERMINAL - ROOMS BEHIND THE NORTH WALL", "file": "floor_maglev_rooms", "frames": 48, "key": 26,
		"bunker_fixtures": false, "hall_tiles": [37, 14], "canvas_w": 2060, "canvas_h": 1320, "org": [600, 330],
		"sub": "F 12-160 M, R -48..+8 M - WALLS CUT AT 2.4 M - SAME CLOCK AS THE MAIN FLOOR - PASS 3",
		"paint": _rooms_paint(), "hall": _rooms_hall, "tubes": [],
		"closeups": [
			{"at": [vx(136.0), vy(-30.0), 3.0], "size": [720, 430], "frame": 34, "title": "RE-WING BAY - THE CRANE LIFTS THE AIRFRAME OFF THE CART, TURNS IT NOSE-WEST, WINGS BACK ON"},
			{"at": [vx(108.0), vy(-34.0), 4.0], "size": [720, 430], "frame": 6, "title": "SMALL LAUNCH TUBE - THE CRADLE RISES WITH THE AIRCRAFT TO THE SURFACE IRIS, COMES BACK EMPTY"},
			{"at": [vx(56.0), vy(-16.0), 4.0], "size": [720, 430], "frame": 10, "title": "VEHICLE STACKER - THE TOWER LOWERS ONE VEHICLE, THE SHUTTLE RUNS IT TO THE DOOR"},
			{"at": [vx(26.0), vy(-8.0), 2.0], "size": [720, 430], "frame": 16, "title": "WEAPONS LIFT ROOM - ROBOT CART LOADS THE AIR WING'S SHARED WEAPONS LIFT"},
		],
		"strip_size": [760, 380],
		"strip": [
			{"frame": 28, "text": "THE TURNTABLE HAS THE AIRFRAME NOSE-NORTH - THE CART RUNS IT THROUGH THE INNER DOOR", "at": [vx(136.0), vy(-18.0), 2.0]},
			{"frame": 31, "text": "THE RE-WING CRANE LIFTS IT OFF THE CART", "at": [vx(136.0), vy(-34.0), 3.0]},
			{"frame": 36, "text": "TURNED NOSE-WEST, THE OUTER WINGS GO BACK ON", "at": [vx(136.0), vy(-35.0), 3.0]},
			{"frame": 42, "text": "THE TUBE CRADLE TAKES IT", "at": [vx(134.0), vy(-35.0), 2.0]},
			{"frame": 2, "text": "INTO THE SMALL LAUNCH TUBE", "at": [vx(112.0), vy(-35.0), 2.0]},
			{"frame": 9, "text": "THE CRADLE RISES - UP THE TUBE TO THE SURFACE IRIS", "at": [vx(105.0), vy(-35.0), 6.0]},
			{"frame": 18, "text": "THE STACKER TOWER LOWERS THE NEXT VEHICLE ONTO THE SHUTTLE", "at": [vx(54.0), vy(-24.0), 3.0]},
			{"frame": 22, "text": "THE SHUTTLE RUNS IT TO THE DOOR - IT DRIVES OUT TO THE UNDERPASS", "at": [vx(54.0), vy(-6.0), 2.0]},
		],
	}


# ------------------------------------------------------------------ floor paint (tile coords of this view)
static func _rooms_paint() -> Array:
	var p: Array = []
	var yel = Color(0.95, 0.78, 0.2, 0.9)
	var white = Color(0.92, 0.92, 0.88, 0.8)
	var cy = Color(0.35, 0.85, 0.95, 0.9)
	# hall strip: apron line, module lane kerb and centre line
	p.append([Vector2(vx(12.0), vy(4.5)), Vector2(vx(160.0), vy(4.5)), white])
	var x = vx(12.4)
	while x < vx(159.5):
		p.append([Vector2(x, vy(8.0)), Vector2(x + 0.5, vy(8.0)), yel])
		x += 1.0
	# re-wing spot and the cradle's track to the tube (cyan, as the hall's aircraft crossing)
	p += rect_segs(vx(127.0), vy(-39.0), vx(145.0), vy(-31.0), cy)
	p.append([Vector2(vx(114.0), vy(-31.5)), Vector2(vx(127.0), vy(-31.5)), cy])
	p.append([Vector2(vx(114.0), vy(-38.5)), Vector2(vx(127.0), vy(-38.5)), cy])
	# stacker shuttle rails (door bay to the tower) and the door bay box
	for e in [52.2, 55.8]:
		p.append([Vector2(vx(e), vy(-27.0)), Vector2(vx(e), vy(-1.0)), Color(0.75, 0.78, 0.8, 0.9)])
	p += rect_segs(vx(49.5), vy(-10.0), vx(58.5), vy(-1.0), yel)
	# weapons room: robot cart lane
	p += rect_segs(vx(20.0), vy(-16.0), vx(36.5), vy(-11.0), Color(0.95, 0.6, 0.15, 0.6))
	# stalls: two parking boxes
	for f0 in [92.0, 106.0]:
		p += rect_segs(vx(f0), vy(-20.0), vx(f0 + 12.0), vy(-3.0), yel)
	return p


# ------------------------------------------------------------------ section helpers (world metres)
static func cut_block(pt: Dictionary, f0: float, f1: float, r0: float, r1: float, h := CUT) -> void:
	LIB.bx(pt, _T, f0, f1, r0, r1, 0.0, h, LIB.rp(CUT_FACE))
	LIB.bx(pt, _T, f0 + 0.02, f1 - 0.02, r0 + 0.02, r1 - 0.02, h, h + 0.02, LIB.rp(ROCK_TOP))
	# section hatch on the cut top: lines along f + r = const (they run level across the screen, so the cut reads flat)
	var d = f0 + r0
	while d < f1 + r1:
		d += 2.0
		var fa = clampf(d - r1, f0, f1)
		var fb = clampf(d - r0, f0, f1)
		if fb - fa > 0.1:
			M.dline(pt, _T, Vector3(fa, d - fa, h + 0.03), Vector3(fb, d - fb, h + 0.03), Color8(70, 66, 60), Vector3(0, 0, 1))


static func wall_run(pt: Dictionary, f0: float, f1: float, r0: float, r1: float, gaps: Array, along_f: bool) -> void:
	var a0 = f0 if along_f else r0
	var a1 = f1 if along_f else r1
	var cuts: Array = [a0]
	for g in gaps:
		cuts.append(float(g[0]))
		cuts.append(float(g[1]))
	cuts.append(a1)
	for i in range(0, cuts.size(), 2):
		var s0: float = cuts[i]
		var s1: float = cuts[i + 1]
		if s1 - s0 < 0.05:
			continue
		if along_f:
			cut_block(pt, s0, s1, r0, r1)
		else:
			cut_block(pt, f0, f1, s0, s1)


static func door_sill(pt: Dictionary, f0: float, f1: float, r: float) -> void:
	G._haz(pt, _T, Vector3(f0, r, 0.02), Vector3(f1, r, 0.02), int((f1 - f0) * 2.0), Vector3(0, 0, 1))
	for e in [f0, f1]:   # the door jamb columns (cut)
		LIB.bx(pt, _T, e - 0.35, e + 0.35, r - 0.4, r + 0.4, 0.0, CUT + 0.3, LIB.rp(STEEL_D))


## Drop every face of a sub-scene that reaches above zc (metres): what rises through a shaft head or into an upper
## store is cut off at the opening instead of floating above the cut-away view.
static func sliced(S: Array, S2: Array, zc: float, base := 2.0) -> void:
	for p in S2:
		if p.has("draw"):
			continue
		var nf: Array = []
		for fc in p.f:
			var ok := true
			for q: Vector3 in fc.w:
				if q.z > zc:
					ok = false
					break
			if ok:
				nf.append(fc)
		p.f = nf
	M.merge(S, S2, base)


static func veh_cut(S: Array, v: Dictionary, zc: float) -> void:
	var S2: Array = []
	VEH.build(String(v.id), S2, M.sub(_T, Vector3(float(v.f), float(v.r), float(v.z) + 0.05), float(v.yaw), float(v.pitch)), {})
	sliced(S, S2, zc)


static func vfig(S: Array, f: float, r: float, k: int, fr := "idle", z := 0.0) -> void:   # figure at world metres
	fig(S, WORKER, vx(f), vy(r), k, fr, z)


# ------------------------------------------------------------------ the view
static func _rooms_hall(S: Array) -> void:
	var T0 = _T
	_T = M.sub(T0, Vector3(-F0, -R0, 0.0))
	var pt = M.part(S, 0.0)
	# rock between the rooms, cut
	for q in [[12.0, 16.0, -48.0, 0.0], [16.0, 38.0, -48.0, -18.0], [38.0, 44.0, -48.0, 0.0], [44.0, 86.0, -48.0, -36.0],
			[86.0, 90.0, -48.0, 0.0], [152.0, 160.0, -48.0, 0.0]]:
		cut_block(pt, q[0], q[1], q[2], q[3])
	# the platform hall's north wall (r 0..0.6), cut, with its four doors
	wall_run(pt, 12.0, 160.0, 0.0, 0.6, [[20.0, 28.0], [50.0, 58.0], [70.0, 78.0], [126.0, 146.0]], true)
	for d in [[20.0, 28.0], [50.0, 58.0], [70.0, 78.0], [126.0, 146.0]]:
		door_sill(pt, d[0], d[1], 0.3)
	_weapons(S)
	_stacker_room(S)
	_highbay_room(S)
	_hangar(S)
	_hall_strip(S)
	mk(1, 26.0, -16.0, 3.0, "WEAPONS LIFT ROOM 22 X 18 M - THE AIR WING'S SHARED WEAPONS LIFT COMES DOWN TO HERE")
	mk(2, 54.0, -33.0, 14.0, "STORAGE MODULE - VEHICLE STACKER (W): TOWER + SHUTTLE TO THE DOOR - VEHICLES ONLY")
	mk(3, 76.0, -33.0, 8.0, "STORAGE MODULE - PALLET HIGH-BAY (E): PALLETS IN AND OUT OVER THE CONVEYOR BRIDGE")
	mk(4, 136.0, -12.0, 3.0, "HANGAR VESTIBULE - 20 M TURNTABLE - INNER DOOR NORTH TO THE RE-WING BAY")
	mk(5, 138.0, -44.0, 10.0, "RE-WING BAY - OVERHEAD RE-WING CRANE: LIFT, TURN NOSE-WEST, WINGS BACK ON")
	mk(6, 105.0, -35.0, 13.0, "SMALL LAUNCH TUBE (JETS, HELICOPTERS) - CRADLE RISES TO THE SURFACE IRIS")
	mk(7, 104.0, -12.0, 4.0, "HANGAR STALLS - TWO READY AIRFRAMES, WINGS ON")
	mk(8, 90.0, 6.0, 1.0, "PLATFORM HALL - MODULE LANE (THE MAIN FLOOR VIEW)")
	_T = T0


# ------------------------------------------------------------------ weapons lift room (f 16-38, r -18..0)
static func _wpn_lift_z() -> float:   # up into the floor above .52-.72, back down empty .78-.96, at the floor otherwise
	return float(trk([[0.0, 0.0], [0.52, 0.0], [0.72, 16.6], [0.78, 16.6], [0.96, 0.0], [1.0, 0.0]], false, PH))


static func _weapons(S: Array) -> void:
	var pt = M.part(S, 0.0)
	var T = _T
	LIB.bx(pt, T, 16.0, 38.0, -18.0, 0.0, -0.03, 0.0, LIB.rp(Color8(84, 86, 84)))
	# the shared shaft (x 20.4-27.6, y -9.4..-0.6): guide columns full height, the lift deck on its cycle
	for c in [Vector2(20.4, -9.4), Vector2(27.6, -9.4), Vector2(20.4, -0.6), Vector2(27.6, -0.6)]:
		LIB.bx(pt, T, c.x - 0.3, c.x + 0.3, c.y - 0.3, c.y + 0.3, 0.0, 16.0, LIB.rp(Color8(40, 40, 38)))
		LIB.bx(pt, T, c.x - 0.31, c.x + 0.31, c.y - 0.31, c.y + 0.31, 6.0, 6.5, LIB.rp(YEL))
	LIB.bx(pt, T, 20.0, 28.0, -9.8, -0.2, 16.0, 17.4, LIB.rp(Color8(60, 58, 54)))   # shaft head (the floor above)
	var lz = _wpn_lift_z()
	var dk = M.part(S, 1.0)
	LIB.bx(dk, T, 20.8, 27.2, -9.0, -1.0, lz - 0.35, lz, LIB.rp(STEEL_D))
	G._haz(dk, T, Vector3(20.8, -1.0, lz - 0.15), Vector3(27.2, -1.0, lz - 0.15), 18, Vector3(0, 1, 0))
	G._haz(dk, T, Vector3(27.2, -9.0, lz - 0.15), Vector3(27.2, -1.0, lz - 0.15), 22, Vector3(1, 0, 0))
	# the robot cart's two runs a loop from the pick spot (31, -13.5): a weapon rack to the lift .02-.12 (back .12-.18),
	# a gun pod .2-.3 (back .32-.42). The loads ride the lift up .52-.72 into the floor above; it comes back empty.
	var Sl: Array = []
	if PH >= 0.12 and PH < 0.72:
		G.munition(Sl, M.sub(T, Vector3(0, 0, lz)), 23.2, -4.0, 0.0, "wrack")
	if PH >= 0.3 and PH < 0.72:
		G.munition(Sl, M.sub(T, Vector3(0, 0, lz)), 25.6, -7.0, 0.0, "pod")
	sliced(S, Sl, 16.0, 1.0)
	# buffer racks along the west and north walls (static stock); the two gravity-flow pick slots by the pick spot
	var kinds = ["wrack", "brack", "pod", "belt", "nose_s", "cm", "wrack", "pod"]
	for i in 8:
		G.munition(S, T, 17.6, -16.0 + i * 1.9, 0.0, kinds[i])
	for i in 6:
		G.munition(S, T, 21.0 + i * 2.6, -17.0, 0.0, kinds[(i + 3) % 8])
	LIB.bx(pt, T, 29.4, 35.2, -17.4, -15.0, 0.0, 0.35, LIB.rp(Color8(90, 100, 110)))   # flow-rack bed
	G.munition(S, T, 31.0, -16.2, 0.35, "wrack")
	G.munition(S, T, 33.8, -16.2, 0.35, "pod")
	var pick = Vector2(31.0, -13.5)
	var runs = [[Vector2(23.2, -4.0), 0.02, 0.12, 0.18, "wrack", Vector2(31.0, -16.2), 0.94], [Vector2(25.6, -7.0), 0.2, 0.3, 0.42, "pod", Vector2(33.8, -16.2), 0.16]]
	var pos = pick
	var yaw = atan2(-4.0 + 13.5, 23.2 - 31.0)
	var load = ""
	for rn in runs:
		var dst: Vector2 = rn[0]
		var a: float = rn[1]
		var b: float = rn[2]
		var c: float = rn[3]
		if PH >= a and PH < c:
			var u = ss2(a, b, PH) - ss2(b, c, PH)
			pos = pick.lerp(dst, u)
			yaw = atan2(dst.y - pick.y, dst.x - pick.x) + (PI if PH >= b else 0.0)
			load = String(rn[4]) if PH < b else ""
	# loading from the flow slot onto the cart before each run (the slot refills from behind)
	for rn in runs:
		var l0: float = rn[6]
		var u2 = fmod(PH - l0 + 1.0, 1.0)
		if u2 < 0.08 * (1.0 if l0 > 0.5 else 0.5):
			var q: Vector2 = (rn[5] as Vector2).lerp(pick, u2 / (0.08 * (1.0 if l0 > 0.5 else 0.5)))
			G.munition(S, T, q.x, q.y, 0.5, String(rn[4]))
	if (PH >= 0.0 and PH < 0.02) or (PH >= 0.18 and PH < 0.2):
		load = "wrack" if PH < 0.02 else "pod"
	V6.amr(S, T, pos.x, pos.y, yaw, load)
	_T = T
	vfig(S, 29.0, -3.0, 1, "act_0" if PH > 0.48 and PH < 0.56 else "idle")
	LIB.bx(pt, T, 28.6, 29.4, -2.0, -1.4, 0.0, 1.2, LIB.rp(Color8(80, 88, 96)))   # lift call console


# ------------------------------------------------------------------ vehicle stacker (f 44-65, r -36..0)
## The tower (f 50.5-57.5, r -32..-22) is a vertical carousel: levels 4.2 m apart, alternating ward coach / seismic
## crawler. Each half loop it indexes down one level (.16-.28 of the half): the bottom vehicle lands on the shuttle,
## the shuttle runs it to the door bay (.28-.44) where it waits; it drives out at the half (the main floor's stacker
## path starts there at PH 0 and .5). The level above the third goes up into the module's upper store (the slab).
static func _stacker_room(S: Array) -> void:
	var pt = M.part(S, 0.0)
	var T = _T
	LIB.bx(pt, T, 44.0, 65.0, -36.0, 0.0, -0.03, 0.0, LIB.rp(Color8(82, 84, 84)))
	var h = fmod(PH, 0.5) / 0.5    # 0..1 within the half
	var half = 0 if PH < 0.5 else 1
	# static store either side of the tower: three tiers of cells, vehicles nose-out
	var ids = ["a_cg_ward_coach", "a_cg_seismic_crawler", "a_cg_ghost_runner", "a_cg_ward_coach", "a_cg_ghost_runner", "a_cg_seismic_crawler"]
	var k = 0
	for f0 in [44.6, 58.6, 61.9]:
		for tier in 3:
			var z = tier * 4.2
			LIB.bx(pt, T, f0, f0 + 3.2, -32.0, -22.0, z, z + 0.25, LIB.rp(STEEL_D))
			if (k * 7) % 5 != 2:
				_veh(S, {"id": ids[k % ids.size()], "f": f0 + 1.6, "r": -27.0, "z": z + 0.25, "yaw": PI * 0.5, "pitch": 0.0})
			k += 1
	for f0 in [47.9]:
		for tier in 3:
			LIB.bx(pt, T, f0, f0 + 2.4, -32.0, -22.0, tier * 4.2, tier * 4.2 + 0.25, LIB.rp(STEEL_D))
	for e in [44.4, 47.8, 50.4, 57.6, 58.5, 61.8, 65.0]:   # rack columns
		for rr in [-31.9, -22.1]:
			LIB.bx(pt, T, e - 0.15, e + 0.15, rr - 0.15, rr + 0.15, 0.0, 12.8, LIB.rp(Color8(70, 90, 110)))
	# the opening into the module's upper store (the tower and racks go on up): a hazard-striped frame at 12.8 m
	for q in [[44.0, 65.0, -32.3, -31.7], [44.0, 65.0, -22.3, -21.7]]:
		LIB.bx(pt, T, q[0], q[1], q[2], q[3], 12.8, 13.2, LIB.rp(STEEL_D))
	G._haz(pt, T, Vector3(44.0, -21.7, 13.0), Vector3(65.0, -21.7, 13.0), 40, Vector3(0, 1, 0))
	# the tower carousel: levels j = 1..3 above the floor before indexing (z 4.2 j), down 4.2 m at .16-.28
	var dz = 4.2 * ss2(0.16, 0.28, h)
	for j in range(1, 4):
		var z = 4.2 * j - dz + 0.36
		if j == 1 and h >= 0.28:
			continue   # it is on the shuttle now
		if z < 12.8:
			LIB.bx(pt, T, 51.0, 57.0, -31.6, -22.4, z - 0.3, z, LIB.rp(Color8(96, 100, 104)))
			G._haz(pt, T, Vector3(51.0, -22.4, z - 0.15), Vector3(57.0, -22.4, z - 0.15), 14, Vector3(0, 1, 0))
		# level j holds the vehicle that leaves j half-loops after this half: types alternate, crawler leaves at .5
		var leaves_half = half + j            # 1 = at the end of this half
		var id = "a_cg_seismic_crawler" if leaves_half % 2 == 1 else "a_cg_ward_coach"
		veh_cut(S, {"id": id, "f": 54.0, "r": -27.0, "z": z, "yaw": PI * 0.5, "pitch": 0.0}, 12.8)
	# shuttle: under the tower (r -27) .0-.28 (its vehicle comes down onto it at .28), out to the door bay .28-.44,
	# waits; the vehicle drives off at h = 0 (the main floor path); empty back to the tower .06-.16
	var sr = lerpf(BAY_R, -27.0, ss2(0.06, 0.16, h))
	sr = lerpf(sr, BAY_R, ss2(0.3, 0.44, h))
	var sp = M.part(S, 1.0)
	LIB.bx(sp, T, 51.4, 56.6, sr - 4.6, sr + 4.6, 0.05, 0.3, LIB.rp(YEL))
	LIB.bx(sp, T, 51.8, 56.2, sr - 4.2, sr + 4.2, 0.3, 0.36, LIB.rp(STEEL_D))
	if h >= 0.28:
		var id2 = "a_cg_seismic_crawler" if half == 0 else "a_cg_ward_coach"
		_veh(S, {"id": id2, "f": 54.0, "r": sr, "z": 0.36, "yaw": PI * 0.5, "pitch": 0.0})
	# the vehicle that left at the start of this half (main floor path) while it is still in the room
	for v in vehicles():
		if float(v.r) < 0.6 and float(v.r) > -12.0 and absf(float(v.f) - 54.0) < 3.0:
			_veh(S, v)
	vfig(S, 47.0, -6.0, 2, "idle")
	LIB.bx(pt, T, 46.2, 47.6, -8.6, -7.6, 0.0, 1.2, LIB.rp(Color8(80, 88, 96)))


# ------------------------------------------------------------------ pallet high-bay (f 65-86, r -36..0)
## Racks in two rows either side of an aisle crane (aisle f 74.6-76.6). The conveyor comes in through the wall port
## at 7 m (f 65.3-66.9: the bridge's deck) and runs north to the transfer stand (r -12). In: a pallet arrives .05-.2,
## the crane takes it .2-.26 and stores it in cell X .26-.38. Out: the crane takes the same pallet back out of X
## .56-.68, sets it on the stand .68-.74, the conveyor runs it south out of the port .74-.9 (cross-dock buffer).
static func _highbay_room(S: Array) -> void:
	var pt = M.part(S, 0.0)
	var T = _T
	LIB.bx(pt, T, 65.0, 86.0, -36.0, 0.0, -0.03, 0.0, LIB.rp(Color8(82, 84, 84)))
	var cols = [Color8(150, 120, 60), Color8(90, 110, 140), Color8(120, 60, 50), Color8(92, 104, 70)]
	for row in [[68.2, 74.2], [77.0, 83.0]]:
		for e in [row[0], row[1]]:
			for rr in range(0, 7):
				var r0 = -33.0 + rr * 3.0
				LIB.bx(pt, T, e - 0.12, e + 0.12, r0 - 0.12, r0 + 0.12, 0.0, 12.0, LIB.rp(Color8(70, 90, 110)))
		for lv in 5:
			var z = 0.3 + lv * 2.3
			LIB.bx(pt, T, row[0], row[1], -33.0, -15.0, z - 0.12, z, LIB.rp(ORANGE))
			for c in 6:
				var rc = -31.5 + c * 3.0
				var seedv = int(row[0]) * 7 + lv * 3 + c
				if seedv % 4 != 0 and not (row[0] > 76.0 and lv == 2 and c == 3):
					for q in 2:
						G.pallet(S, T, row[0] + 1.4 + q * 3.0, rc, z, seedv % 5)
	# cell X (east row, level 2, cell 3): the cross-dock pallet sits here .38-.56
	var X = Vector3(77.0 + 1.4, -31.5 + 3 * 3.0, 0.3 + 2 * 2.3)
	# aisle crane: mast rides along r in the aisle, carriage z
	var cr = float(trk([[0.0, -12.0], [0.2, -12.0], [0.26, -12.0], [0.34, X.y], [0.38, X.y], [0.56, X.y], [0.64, -12.0], [0.74, -12.0], [1.0, -12.0]], false, PH))
	var cz = float(trk([[0.0, 7.0], [0.26, 7.0], [0.34, X.z], [0.6, X.z], [0.68, 7.0], [1.0, 7.0]], false, PH))
	var mp = M.part(S, 1.0)
	LIB.bx(mp, T, 74.9, 76.3, cr - 0.6, cr + 0.6, 0.0, 12.6, LIB.rp(YEL))
	LIB.bx(mp, T, 74.6, 76.6, cr - 1.4, cr + 1.4, 12.6, 13.0, LIB.rp(YEL))
	LIB.bx(mp, T, 74.4, 76.8, cr - 1.6, cr + 1.6, cz - 0.25, cz, LIB.rp(STEEL_D))
	# where the cross-dock pallet is
	var conv_r = 0.0
	if PH >= 0.05 and PH < 0.2:
		conv_r = lerpf(0.0, -12.0, (PH - 0.05) / 0.15)
		G.pallet(S, T, 66.1, conv_r, 7.2, 2)
	elif PH >= 0.2 and PH < 0.26:
		G.pallet(S, T, lerpf(66.1, 75.6, ss2(0.2, 0.26, PH)), -12.0, 7.2, 2)
	elif PH >= 0.26 and PH < 0.38:
		G.pallet(S, T, lerpf(75.6, X.x, ss2(0.34, 0.38, PH)), cr, cz, 2)
	elif PH >= 0.38 and PH < 0.56:
		G.pallet(S, T, X.x, X.y, X.z, 2)
	elif PH >= 0.56 and PH < 0.68:
		G.pallet(S, T, lerpf(X.x, 75.6, ss2(0.56, 0.6, PH)), cr, cz, 2)
	elif PH >= 0.68 and PH < 0.74:
		G.pallet(S, T, lerpf(75.6, 66.1, ss2(0.68, 0.74, PH)), -12.0, 7.2, 2)
	elif PH >= 0.74 and PH < 0.9:
		G.pallet(S, T, 66.1, lerpf(-12.0, 0.0, (PH - 0.74) / 0.16), 7.2, 2)
	# conveyor: a raised belt from the wall port (r 0, deck +7) north to the transfer stand, and the stand
	LIB.bx(pt, T, 65.3, 66.9, -13.0, 0.6, 6.8, 7.2, LIB.rp(Color8(70, 72, 74)))
	M.dline(pt, T, Vector3(65.3, -13.0, 7.21), Vector3(65.3, 0.6, 7.21), YEL, Vector3(0, 0, 1))
	M.dline(pt, T, Vector3(66.9, -13.0, 7.21), Vector3(66.9, 0.6, 7.21), YEL, Vector3(0, 0, 1))
	for rr in [-12.5, -8.0, -3.5]:
		LIB.bx(pt, T, 65.9, 66.3, rr - 0.2, rr + 0.2, 0.0, 6.8, LIB.rp(Color8(60, 62, 64)))
	# the transfer arm from the stand to the crane (a short roller bridge at +7 m, f 66.9-74.6)
	LIB.bx(pt, T, 66.9, 74.6, -13.0, -11.0, 6.85, 7.15, LIB.rp(Color8(70, 72, 74)))
	vfig(S, 70.0, -5.0, 3, "idle")


# ------------------------------------------------------------------ air transfer hangar (f 90-152, r -48..0)
static func _cradle() -> Dictionary:
	# keys run .5 .. 1.5 (PH below .5 reads as PH + 1): parked in the tube .5-.55; east to the waiting spot (f 118)
	# .55-.7; waits while the hall cart leaves; to the re-wing spot .76-.84; loaded .84-.9; west into the tube
	# .9-1.1; rises with the aircraft 1.1-1.3; back down empty 1.3-1.5
	var f = float(trk([[0.5, TUBE_C.x], [0.55, TUBE_C.x], [0.7, 118.0], [0.76, 118.0], [0.84, RW.x], [0.9, RW.x], [1.1, TUBE_C.x], [1.5, TUBE_C.x]], false, PH))
	var z = float(trk([[0.5, 0.0], [1.1, 0.0], [1.3, 13.0], [1.5, 0.0]], false, PH))
	var loaded = PH >= 0.9 or PH < 0.3
	return {"f": f, "z": z, "loaded": loaded}


static func _rewing() -> Dictionary:   # the airframe in the re-wing crane .62-.9 (lifted, turned, re-winged, lowered)
	var zl = float(trk([[0.6, 0.0], [0.62, 0.0], [0.66, 2.6], [0.84, 2.6], [0.9, 0.0], [1.0, 0.0]], false, PH))
	var yaw = lerpf(-PI * 0.5, -PI, ss2(0.66, 0.7, PH))
	var keep = lerpf(1.98, 99.0, ss2(0.72, 0.82, PH))
	return {"z": zl, "yaw": yaw, "keep": keep}


static func _hangar(S: Array) -> void:
	var pt = M.part(S, 0.0)
	var T = _T
	LIB.bx(pt, T, 90.0, 152.0, -48.0, 0.0, -0.03, 0.0, LIB.rp(Color8(86, 90, 92)))
	# vestibule walls: west (f 122, r -25..0) and north (r -25, f 122-150) with the inner door f 130-142; east part
	# of the hangar front (f 150-152) is the hangar's own wall
	cut_block(pt, 121.6, 122.4, -25.0, 0.0)
	wall_run(pt, 122.0, 152.0, -25.4, -24.6, [[130.0, 142.0]], true)
	door_sill(pt, 130.0, 142.0, -25.0)
	cut_block(pt, 150.0, 152.0, -24.6, 0.0)
	# the tube: walls round f 96-114, r -44..-26, open on the east side r -42..-28 (the cradle's way in)
	cut_block(pt, 95.2, 96.0, -44.8, -25.2)
	cut_block(pt, 96.0, 114.8, -44.8, -44.0)
	cut_block(pt, 96.0, 114.8, -26.0, -25.2)
	cut_block(pt, 114.0, 114.8, -44.0, -42.0)
	cut_block(pt, 114.0, 114.8, -28.0, -26.0)
	G._haz(pt, T, Vector3(114.4, -42.0, 0.02), Vector3(114.4, -28.0, 0.02), 28, Vector3(0, 0, 1))
	# the tube goes up: rock over it from 13 m (the cradle and its aircraft rise into it), a lit iris ring under it
	LIB.bx(pt, T, 95.2, 96.0, -44.8, -25.2, CUT, 13.0, LIB.rp(LINING))   # far walls go on up (the shaft)
	LIB.bx(pt, T, 96.0, 114.8, -44.8, -44.0, CUT, 13.0, LIB.rp(LINING))
	for k2 in 4:
		M.dline(pt, T, Vector3(96.01, -44.0, 3.0 + k2 * 2.6), Vector3(96.01, -26.0, 3.0 + k2 * 2.6), Color8(98, 100, 94), Vector3(1, 0, 0))
		M.dline(pt, T, Vector3(96.0, -43.99, 3.0 + k2 * 2.6), Vector3(114.0, -43.99, 3.0 + k2 * 2.6), Color8(98, 100, 94), Vector3(0, 1, 0))
	for k in 24:
		var a0 = TAU * k / 24.0
		var a1 = TAU * (k + 1) / 24.0
		M.dline(pt, T, Vector3(TUBE_C.x + cos(a0) * 8.0, TUBE_C.y + sin(a0) * 8.0, 12.98), Vector3(TUBE_C.x + cos(a1) * 8.0, TUBE_C.y + sin(a1) * 8.0, 12.98),
			Color8(255, 226, 160), Vector3(0, 0, 1))
	for c in [Vector2(97.0, -43.0), Vector2(113.0, -43.0), Vector2(97.0, -27.0), Vector2(113.0, -27.0)]:   # cradle guide columns
		LIB.bx(pt, T, c.x - 0.35, c.x + 0.35, c.y - 0.35, c.y + 0.35, 0.0, 13.0, LIB.rp(Color8(40, 40, 38)))
		LIB.bx(pt, T, c.x - 0.36, c.x + 0.36, c.y - 0.36, c.y + 0.36, 6.0, 6.5, LIB.rp(YEL))
	LIB.bx(pt, T, 97.5, 112.5, -42.5, -27.5, 0.0, 0.05, LIB.rp(Color8(66, 70, 74)))   # cradle pit plate
	# the vestibule (turntable, inner door, console: the main floor's room) and the hall cart
	var n0 = _labels.size()
	FIG_OFF = Vector2(-F0 / 4.0, -R0 / 4.0)
	_vestibule_room(S, {})
	FIG_OFF = Vector2.ZERO
	_labels.resize(n0)
	_T = T
	var c = cart()
	if float(c.r) > -36.0:
		V6.airframe_cart(S, T, float(c.f), float(c.r), 0.0, float(c.yaw), bool(c.loaded), 1.0)
		_T = T
	# re-wing crane: two runway beams on columns (f 124 and 148), a bridge across with a rotating spreader at RW
	var rp = M.part(S, 2.0)
	for e in [124.0, 148.0]:
		LIB.bx(rp, T, e - 0.4, e + 0.4, -46.0, -27.0, 10.0, 10.8, LIB.rp(YEL))
		for rr in [-46.0, -27.0]:
			LIB.bx(rp, T, e - 0.4, e + 0.4, rr - 0.4, rr + 0.4, 0.0, 10.0, LIB.rp(YEL))
	LIB.bx(rp, T, 124.0, 148.0, RW.y - 0.7, RW.y + 0.7, 10.8, 11.6, LIB.rp(YEL))
	var rw = _rewing()
	var hz = 0.68 + float(rw.z) + 3.4
	LIB.bx(rp, T, RW.x - 1.2, RW.x + 1.2, RW.y - 1.2, RW.y + 1.2, 10.2, 10.8, LIB.rp(STEEL_D))
	for s in [-1.0, 1.0]:
		var dir = Vector2(cos(float(rw.yaw)), sin(float(rw.yaw))) * 4.5 * s
		LIB.rod(rp, T, Vector3(RW.x, RW.y, 10.2), Vector3(RW.x + dir.x, RW.y + dir.y, hz), 0.05, LIB.rp(Color8(40, 40, 40)), 3)
	# the airframe in the crane .62-.9
	if PH >= 0.62 and PH < 0.9:
		var S2: Array = []
		G._wings_off(S2, M.sub(T, Vector3(RW.x, RW.y, 0.68 + float(rw.z)), float(rw.yaw)), "ua01", float(rw.keep), 2.0, 21)
		M.merge(S, S2, 2.0)
		# the outer wing panels waiting on their jig until fitted
	if PH < 0.72 or PH >= 0.9:
		for s2 in [-1.0, 1.0]:
			LIB.bx(pt, T, 147.0, 151.0, -40.0 + s2 * 2.0 - 0.3, -40.0 + s2 * 2.0 + 0.3, 0.0, 2.6, LIB.rp(Color8(90, 96, 92)))
	LIB.bx(pt, T, 146.6, 151.4, -43.0, -37.0, 0.0, 0.4, LIB.rp(YEL))   # wing jig base
	vfig(S, 142.0, -40.0, 1, "act_0" if PH > 0.72 and PH < 0.82 else "idle")
	vfig(S, 130.0, -30.0, 3, "act_0" if PH > 0.72 and PH < 0.82 else "idle")
	# the tube cradle (self-driving): 15 x 4.4 m deck, nose-west aircraft on it when loaded
	var cd = _cradle()
	var cp = M.part(S, 1.0)
	var cf: float = cd.f
	var cz: float = cd.z
	if cz < 12.4:
		LIB.bx(cp, T, cf - 7.5, cf + 7.5, TUBE_C.y - 2.2, TUBE_C.y + 2.2, cz + 0.05, cz + 0.5, LIB.rp(YEL))
		LIB.bx(cp, T, cf - 7.0, cf + 7.0, TUBE_C.y - 1.8, TUBE_C.y + 1.8, cz + 0.5, cz + 0.6, LIB.rp(STEEL_D))
		for e in [cf - 6.6, cf + 6.6]:
			LIB.cylz(cp, T, e, TUBE_C.y + 1.95, cz + 0.5, cz + 0.62, 0.08, LIB.rp(SCREEN), 5)
	if bool(cd.loaded):
		var S3: Array = []
		G._wings_off(S3, M.sub(T, Vector3(cf, TUBE_C.y, cz + 0.6), PI), "ua01", 99.0, 2.0, 21)
		sliced(S, S3, 13.0)
	# stalls: two ready Wyverns, wings on, nose south (they leave by the taxi to the tube when called)
	for sf in [98.0, 112.0]:
		var S4: Array = []
		G._wings_off(S4, M.sub(T, Vector3(sf, -11.5, 0.6), PI * 0.5), "ua01", 99.0, 2.0, 21)
		M.merge(S, S4, 2.0)
		LIB.bx(pt, T, sf - 2.2, sf + 2.2, -18.5, -4.5, 0.0, 0.6, LIB.rp(Color8(70, 74, 78)))   # stall cradle
		LIB.bx(pt, T, sf + 3.2, sf + 4.4, -18.0, -16.4, 0.0, 1.4, LIB.rp(Color8(176, 52, 40)))  # ground power cart
	vfig(S, 104.5, -8.0, 2, "idle")
	_T = T


# ------------------------------------------------------------------ the hall strip in front (r 0..8)
static func _hall_strip(S: Array) -> void:
	var T = _T
	for v in vehicles():
		if float(v.r) > 0.6 and float(v.r) < 9.0 and float(v.f) > 12.0 and float(v.f) < 160.0 and float(v.z) > -0.5:
			_veh(S, v)
	_T = T
