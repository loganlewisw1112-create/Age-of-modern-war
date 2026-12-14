extends "res://tools/art/g13_floor_kit.gd"
## G13 LOG-05 MAGLEV TERMINAL FLOOR, detailed art (owner approved wireframe v7.1 on 2026-12-10; pass 2 on 2026-12-11).
## Drawn the way the bunker view draws every floor (the game's g11_bunker tiles, back walls, lift and stairs, 4 m tile,
## 18 px soldier), on a 48 x 29 tile hall. This floor pans (owner decision B), so it renders on a wide canvas.
## Layout numbers come from docs/g13/maglev/layout_v7.json (made by tools/art/g13_maglev_v7_wireframe.py).
## Machinery reuses the maglev kit (g13_maglev_v6.gd / _models / _station / _service) on the floor kit's transform:
## v6 deck level (G.DECK + 0.16 m above the trough floor) = this floor's z 0.
##
## PASS 2 (owner 2026-12-11): real vehicle ramps (slab, retaining walls that follow the slope, railings, tunnel
## portals); no random traffic - every vehicle is on a job, starting and ending out of sight (a tunnel portal, a door,
## the terminal lift); Human A vehicle types; the aircraft turn moved onto a 20 m turntable inside the hangar
## vestibule (clear of every road and track), reached over a gated crossing; tracks easier to read (platform edges,
## lit guideway, signals).
##
## PASS 3 (owner 2026-12-11): ramps drawn depth-sorted (the slab was in the flat ground layer, under the pit floor: the
## "grey holes"); B0 loader slot (two more loaders each side of A1 and A2, west of B1); lane-width vehicle types only
## (the 6 m hover APC is off the 7 m lanes); turns made in the crossovers; the cargo robots moved off the floor onto the
## pallet conveyor bridge; transfer tables drawn as full-length decks; the cart runs on through the vestibule's inner
## door to the re-wing bay (rooms view). Overlap audit: tools/art/g13_maglev_audit.gd (0 problems). Extra views:
## g13_floor_maglev_rooms.gd, _heavy.gd, _throat.gd.
##
## TIME: every actor has its own timeline t = PH + k (k whole). Vehicle k at PH = 1 stands where vehicle k + 1 stood
## at PH = 0, so every loop is seamless. One loop = 48 frames.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=maglev --frames=0-47 --out=<abs dir>
const V6 = preload("res://tools/art/g13_maglev_v6.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const ST = preload("res://tools/art/g13_maglev_station.gd")
const SV = preload("res://tools/art/g13_maglev_service.gd")
const VEH = preload("res://tools/art/g12_roster_models_veh.gd")
const LIB = preload("res://tools/art/g12_lib.gd")

const LAYOUT := "res://docs/g13/maglev/layout_v7.json"
const DZ := 1.41                  # v6 deck (car floor) above the trough floor: this floor's z 0
const B0 := 30.0
const BSH := B0 - 25.4            # v6 bay helpers start at 25.4 m: shift them this far east
const A1 := 33.1
const A2 := 78.9
const BY := 110.4
const H1 := 22.5
const H2 := 89.5
const HEAD := 138.42 + BSH        # nose tip with every car centre on its bay centre
const C5 := 30.0 + 4.5 * 18.6     # B5 centre (gantry, air car)
const TTC := Vector2(136.0, -12.0)   # hangar turntable centre
const CART_R := 22.5              # where the gantry sets airframes down (bay lane)
const SLOT := 30.0 + 9.3 - 4.45   # the A2 B1 swap slot used by the loop
const RAMP_D := 6.5
static var LAY: Dictionary = {}
static var FIG_OFF := Vector2.ZERO   # figure sprites ignore _T: a view that shifts _T shifts them by this (tiles)
static var _paths: Dictionary = {}


static func lay() -> Dictionary:
	if LAY.is_empty():
		LAY = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	return LAY


static func item(id: String) -> Array:   # [f0, f1, r0, r1] metres
	for i in lay().items:
		if String(i.id) == id:
			return [float(i.f[0]), float(i.f[1]), float(i.r[0]), float(i.r[1])]
	push_error("no layout item " + id)
	return [0.0, 0.0, 0.0, 0.0]


static func tiles(r: Array) -> Array:
	return [float(r[0]) / 4.0, float(r[1]) / 4.0, float(r[2]) / 4.0, float(r[3]) / 4.0]


static func bay(i: int) -> Vector2:
	return Vector2(B0 + i * G.PITCH, B0 + (i + 1) * G.PITCH)


static func Td() -> Dictionary:   # v6 helpers: deck level -> z 0
	return M.sub(_T, Vector3(0, 0, -DZ))


static func ss2(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)


# ================================================================== spec
static func spec() -> Dictionary:
	var tubes: Array = []
	for q in [[A1, "A1"], [A2, "A2"], [BY, "BY"]]:
		var r: float = q[0]
		tubes.append({"kind": "pit", "rect": [-0.5, 48.0, (r - G.TW) / 4.0, (r + G.TW) / 4.0], "depth": DZ, "wall": Color8(112, 116, 112),
			"build": _guideway.bind(r), "cross": _train.bind(String(q[1]))})
	for q in [[H1, "H1"], [H2, "H2"]]:
		var r2: float = q[0]
		tubes.append({"kind": "pit", "rect": [38.0, 47.5, (r2 - G.TW) / 4.0, (r2 + G.TW) / 4.0], "depth": DZ, "wall": Color8(112, 116, 112),
			"build": _siding.bind(r2), "cross": _train.bind(String(q[1]))})
	for nm in ["T1 transfer table", "T2 transfer table"]:
		tubes.append({"kind": "pit", "rect": tiles(item(nm)), "depth": DZ, "cross": _table.bind(nm)})
	for nm in ["W ramp N", "W ramp island", "W ramp S", "E ramp N", "E ramp island", "E ramp S"]:
		tubes.append({"kind": "pit", "rect": tiles(item(nm)), "depth": 6.6, "wall": Color8(150, 152, 146), "build": _ramp.bind(nm), "cross": _ramp_cross.bind(nm)})
	tubes.append({"kind": "pit", "rect": tiles(item("terminal lift")), "depth": 6.0, "cross": _terminal_lift})
	var wr = tiles(item("weapons lift room"))
	tubes.append({"kind": "room", "axis": "n", "rect": wr, "gate": [5, 7], "hd": 4.5, "build": _weapons_room})
	var sm = tiles(item("storage module"))
	tubes.append({"kind": "room", "axis": "n", "rect": [sm[0], (sm[0] + sm[1]) * 0.5, sm[2], 0.0], "gate": [12, 15], "hd": 6.0, "build": _stacker})
	tubes.append({"kind": "room", "axis": "n", "rect": [(sm[0] + sm[1]) * 0.5, sm[1], sm[2], 0.0], "gate": [17, 20], "hd": 6.0, "build": _highbay})
	# hangar door bay: the wall is cut low here and the vestibule is drawn laid open in the hall layer (turntable)
	var vb = tiles(item("hangar vestibule"))
	tubes.append({"kind": "room", "axis": "n", "rect": vb, "gate": [31, 37], "hd": 9.0, "build": _vestibule_room, "cross": _cart_cross})
	for q in [[A1, [7, 10]], [A2, [19, 21]], [BY, [27, 29]]]:
		tubes.append({"kind": "room", "axis": "w", "rect": [-6.0, 0.0, float(q[1][0]), float(q[1][1])], "gate": q[1], "hd": 7.0,
			"build": _link.bind(float(q[0]))})
	return {
		"name": "LOG-05 MAGLEV TERMINAL FLOOR", "file": "floor_maglev", "frames": 48, "key": 14,
		"hall_tiles": [48, 29], "canvas_w": 3160, "canvas_h": 1760, "org": [1180, 420],
		"sub": "48 X 29 TILES (192 X 116 M) - THIS FLOOR PANS - 4 M TILE - SOLDIER 18 PX - WIREFRAME V7.1 - PASS 3",
		"paint": paint_segs(), "hall": _hall_build, "tubes": tubes,
		"closeups": [
			{"at": [10.0, 19.0, 1.0], "size": [720, 430], "frame": 10, "title": "A2 B1 DOUBLE-SIDED SWAP - IN FROM THE ISLAND, OUT TO THE BAY LANE - ONE VEHICLE A CYCLE"},
			{"at": [31.5, 3.0, 4.0], "size": [720, 430], "frame": 22, "title": "B5 GANTRY - CART TO THE GATED CROSSING - HANGAR VESTIBULE TURNTABLE (20 M) - CLEAR OF ROADS AND TRACKS"},
			{"at": [18.0, 14.0, -2.0], "size": [720, 430], "frame": 30, "title": "UNDERPASS RAMPS - SLAB, RETAINING WALLS, RAILINGS, LIT TUNNEL PORTALS"},
			{"at": [41.5, 13.0, 2.0], "size": [720, 430], "frame": 5, "title": "TERMINAL LIFT - TWO VEHICLES DOWN FROM THE SURFACE - YARD TRANSFER TABLE"},
		],
		"strip_size": [760, 380],
		"strip": [
			{"frame": 4, "text": "TWO VEHICLES ARRIVE ON THE TERMINAL LIFT AND HEAD FOR THE ISLAND RAMP", "at": [40.0, 13.5, 2.0]},
			{"frame": 8, "text": "A VEHICLE COMES UP THE EAST RAMP AND RUNS TO THE A2 SWAP BAY", "at": [24.0, 15.0, 0.0]},
			{"frame": 14, "text": "THE INNER TRAY TAKES IT INTO THE CAR - THE OUTER TRAY SETS THE OTHER ONE DOWN", "at": [9.5, 19.5, 1.0]},
			{"frame": 4, "text": "THE GANTRY SETS A WINGS-OFF WYVERN ON ITS CART", "at": [28.5, 4.5, 5.0]},
			{"frame": 20, "text": "BARRIERS DOWN - THE CART CRABS STRAIGHT ACROSS THE LANES TO THE HANGAR DOOR", "at": [33.5, 2.5, 3.0]},
			{"frame": 26, "text": "THE VESTIBULE TURNTABLE TURNS IT 90 DEGREES - IT RUNS ON INTO THE HANGAR", "at": [34.0, -2.5, 3.0]},
			{"frame": 34, "text": "VEHICLES OUT OF THE STACKER GO DOWN THE EAST RAMP TO THE UNDERPASS", "at": [24.0, 3.5, 0.0]},
			{"frame": 40, "text": "A THROUGH TRAIN RUNS NON-STOP ON THE BYPASS - ROBOT CARTS RUN MUNITIONS TO THE WEAPONS LIFT", "at": [20.0, 24.0, 2.0]},
		],
	}


# ================================================================== floor paint
static func paint_segs() -> Array:
	var p: Array = []
	var white = Color(0.92, 0.92, 0.88, 0.85)
	var yel = Color(0.95, 0.78, 0.2, 0.9)
	for s in lay().strips:
		var r0 = float(s.r[0]) / 4.0
		var r1 = float(s.r[1]) / 4.0
		match String(s.kind):
			"road":
				p += [[Vector2(0.2, r0 + 0.08), Vector2(47.8, r0 + 0.08), white], [Vector2(0.2, r1 - 0.08), Vector2(47.8, r1 - 0.08), white]]
				var rc = (r0 + r1) * 0.5
				var x = 0.4
				while x < 47.5:
					p.append([Vector2(x, rc), Vector2(x + 0.5, rc), yel])
					x += 1.0
			"zone":
				p += rect_segs(B0 / 4.0, r0 + 0.05, 123.0 / 4.0, r1 - 0.05, Color(0.95, 0.78, 0.2, 0.55), 0.4)
			"walk":
				p += [[Vector2(0.2, r0 + 0.05), Vector2(47.8, r0 + 0.05), Color(0.6, 0.75, 0.6, 0.6)]]
	# platform edges: a yellow safety line and a white tactile strip on both sides of every trough, full length
	for r in [A1, A2, BY]:
		for s2 in [-1.0, 1.0]:
			var e = (r + s2 * (G.TW + 0.35)) / 4.0
			var e2 = (r + s2 * (G.TW + 0.9)) / 4.0
			p.append([Vector2(0.0, e), Vector2(48.0, e), Color(1.0, 0.82, 0.15, 1.0)])
			var x2 = 0.1
			while x2 < 47.9:
				p.append([Vector2(x2, e2), Vector2(x2 + 0.12, e2), Color(0.95, 0.95, 0.92, 0.9)])
				x2 += 0.25
	for i in 6:
		var f = (B0 + i * G.PITCH) / 4.0
		for q in [[6.5, 7.7], [8.85, 10.05], [17.95, 19.15], [20.3, 21.5]]:
			p.append([Vector2(f, q[0]), Vector2(f, q[1]), yel])
	for c in lay().crossovers:
		for q in [[11.5, 19.0], [53.0, 60.5], [93.0, 100.5]]:
			p += hatch_segs(float(c.f[0]) / 4.0, q[0] / 4.0, float(c.f[1]) / 4.0, q[1] / 4.0, Color(0.95, 0.95, 0.9, 0.45), 0.6)
	# the gated aircraft crossing: cyan box and chevrons across the three lanes
	var cr = item("aircraft crossing")
	p += rect_segs(cr[0] / 4.0, 0.15, cr[1] / 4.0, 26.0 / 4.0, Color(0.35, 0.85, 0.95, 0.95))
	p += hatch_segs(cr[0] / 4.0, 0.15, cr[1] / 4.0, 26.0 / 4.0, Color(0.35, 0.85, 0.95, 0.35), 0.9)
	p += hatch_segs(105.0 / 4.0, 0.1, 124.0 / 4.0, 1.1, Color(0.95, 0.6, 0.15, 0.6), 0.4)
	p += hatch_segs(105.0 / 4.0, 8.9, 124.0 / 4.0, 9.85, Color(0.95, 0.6, 0.15, 0.6), 0.4)
	return p


# ================================================================== paths (metres, f r z) and actors
## A dense path with rounded corners: pts [Vector3], corner radius rad. Returns {p: [Vector3], s: [float], L}.
static func make_path(pts: Array, rad := 5.0) -> Dictionary:
	var out: Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var a: Vector3 = pts[i - 1]
		var c: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var la = minf(rad, (c - a).length() * 0.5)
		var lb = minf(rad, (b - c).length() * 0.5)
		var p1 = c + (a - c).normalized() * la
		var p2 = c + (b - c).normalized() * lb
		for k in 9:
			var u = k / 8.0
			out.append(p1.lerp(c, u).lerp(c.lerp(p2, u), u))
	out.append(pts[pts.size() - 1])
	var s: Array = [0.0]
	for i in range(1, out.size()):
		s.append(float(s[i - 1]) + Vector2((out[i] as Vector3).x - (out[i - 1] as Vector3).x, (out[i] as Vector3).y - (out[i - 1] as Vector3).y).length())
	return {"p": out, "s": s, "L": float(s[s.size() - 1])}


## Pose on a path at distance d: {f, r, z, yaw, pitch}.
static func at_path(P: Dictionary, d: float) -> Dictionary:
	var pts: Array = P.p
	var ss: Array = P.s
	d = clampf(d, 0.0, float(P.L))
	var i = 1
	while i < ss.size() - 1 and float(ss[i]) < d:
		i += 1
	var a: Vector3 = pts[i - 1]
	var b: Vector3 = pts[i]
	var seg = maxf(0.0001, float(ss[i]) - float(ss[i - 1]))
	var u = clampf((d - float(ss[i - 1])) / seg, 0.0, 1.0)
	var q = a.lerp(b, u)
	return {"f": q.x, "r": q.y, "z": q.z, "yaw": atan2(b.y - a.y, b.x - a.x), "pitch": atan2(b.z - a.z, seg)}


static func paths() -> Dictionary:
	if not _paths.is_empty():
		return _paths
	var rn = item("E ramp N")
	var ri = item("E ramp island")
	var rs = item("E ramp S")
	var wi = item("W ramp island")
	var eN = (rn[2] + rn[3]) * 0.5
	var eI = (ri[2] + ri[3]) * 0.5
	var eS = (rs[2] + rs[3]) * 0.5
	var wI = (wi[2] + wi[3]) * 0.5
	var tl = item("terminal lift")
	var tlc = Vector2((tl[0] + tl[1]) * 0.5, (tl[2] + tl[3]) * 0.5)
	_paths = {
		# A2 B1 swap, inbound: up the east island ramp from the underpass, west on the island S lane (westbound half),
		# across the S island walk at the bay's west end, east along the A2 inner zone onto the inner tray at SLOT
		"swap_in": make_path([Vector3(rn[1] + 2.0, eI, -RAMP_D), Vector3(ri[1], eI, -RAMP_D), Vector3(ri[0], eI, 0.0),
			Vector3(81.0, 62.25, 0.0), Vector3(20.5, 62.25, 0.0), Vector3(20.5, 74.4, 0.0), Vector3(SLOT, 74.4, 0.0)], 7.0),
		# A2 B1 swap, outbound: off the outer tray, east, onto the S bay lane (eastbound half), into the S ramp line at
		# the mid crossover and down the east S ramp to the underpass
		"swap_out": make_path([Vector3(SLOT, 83.4, 0.0), Vector3(SLOT + 5.0, 83.4, 0.0), Vector3(SLOT + 17.0, 89.5, 0.0), Vector3(82.0, 89.5, 0.0),
			Vector3(85.5, eS, 0.0), Vector3(rs[0], eS, 0.0), Vector3(rs[1], eS, -RAMP_D), Vector3(rs[1] + 3.0, eS, -RAMP_D)], 4.5),
		# storage stacker door -> module lane east (eastbound half) -> N ramp line at the mid crossover -> east N ramp down
		"stacker": make_path([Vector3(54.0, -5.0, 0.0), Vector3(54.0, 7.0, 0.0), Vector3(80.0, 7.0, 0.0), Vector3(85.5, eN, 0.0),
			Vector3(rn[0], eN, 0.0), Vector3(rn[1], eN, -RAMP_D), Vector3(rn[1] + 3.0, eN, -RAMP_D)], 4.5),
		# terminal lift -> island N lane west (westbound half) -> island ramp line at the mid crossover -> west island ramp down
		"lift_out": make_path([Vector3(tlc.x, tlc.y, 0.0), Vector3(tl[0] - 2.0, 47.75, 0.0), Vector3(88.0, 47.75, 0.0), Vector3(80.0, wI, 0.0),
			Vector3(wi[1], wI, 0.0), Vector3(wi[0], wI, -RAMP_D), Vector3(wi[0] - 3.0, wI, -RAMP_D)], 4.5),
	}
	return _paths


## Every vehicle on the floor this frame: [{id, f, r, z, yaw, pitch}].
static func vehicles() -> Array:
	var P = paths()
	var out: Array = []
	# A2 B1 swap (one vehicle a loop; apc): t in [-2, 0.1] driving in, [0.1, 0.3] inner tray slides in, [0.3, 0.42]
	# aboard, [0.42, 0.6] outer tray slides out, [0.6, 2.6] driving out to the underpass
	for k in range(-3, 4):
		var t = PH + k
		var pose = {}
		if t >= -2.0 and t < 0.1:
			pose = at_path(P.swap_in, (t + 2.0) / 2.1 * float(P.swap_in.L))
		elif t >= 0.1 and t < 0.6:
			var rr = lerpf(74.4, A2, ss2(0.1, 0.3, t))
			rr = lerpf(rr, 83.4, ss2(0.42, 0.6, t))
			pose = {"f": SLOT, "r": rr, "z": 0.0, "yaw": 0.0, "pitch": 0.0}
		elif t >= 0.6 and t < 2.6:
			pose = at_path(P.swap_out, (t - 0.6) / 2.0 * float(P.swap_out.L))
		if not pose.is_empty():
			pose["id"] = "a_cg_ward_coach"
			pose["allow"] = ["E ramp island", "E ramp S"] + (["A2 trough"] if t >= 0.1 and t < 0.6 else [])
			out.append(pose)
	# storage stacker -> east N ramp: two a loop (ward coach at PH 0, seismic crawler at PH .5), 1.5 loops along the
	# path. Departures every half loop, so PH + 1 maps actor k to k + 2 (same type): the loop is seamless.
	for k in range(-6, 6):
		var t2 = PH + k * 0.5
		if t2 >= 0.0 and t2 < 1.5:
			var pose2 = at_path(P.stacker, t2 / 1.5 * float(P.stacker.L))
			pose2["id"] = "a_cg_ward_coach" if posmod(k, 2) == 0 else "a_cg_seismic_crawler"
			pose2["allow"] = ["E ramp N"]
			out.append(pose2)
	# terminal lift -> west island ramp (two a loop off the lift: runner then apc), lift cycle in lift_z()
	for k in range(-6, 6):
		var t3 = PH + k * 0.5 + 0.0
		var d0 = t3 - 0.3   # they leave the lift deck from PH .3
		if t3 >= 0.0 and d0 < 2.0:
			var pose3: Dictionary
			var slot = Vector2(0.0, -6.0) if posmod(k, 2) == 0 else Vector2(0.0, 6.0)
			var tl = item("terminal lift")
			var c = Vector2((tl[0] + tl[1]) * 0.5, (tl[2] + tl[3]) * 0.5)
			if d0 < 0.0:   # still on the lift deck
				pose3 = {"f": c.x + slot.x, "r": c.y + slot.y, "z": lift_z(), "yaw": PI, "pitch": 0.0}
				if lift_z() > 6.5:
					continue
			else:
				pose3 = at_path(P.lift_out, d0 / 2.0 * float(P.lift_out.L))
			pose3["id"] = "a_cg_ghost_runner" if posmod(k, 2) == 0 else "a_cg_seismic_crawler"
			pose3["allow"] = ["terminal lift", "W ramp island"]
			out.append(pose3)
	return out


## The terminal lift platform: down with two vehicles .0-.2 (from above), at the floor .2-.55, up empty .55-.8,
## up out of view .8-1.0 (so at PH 0 it is above, coming down).
static func lift_z() -> float:
	return float(trk([[0.0, 9.0], [0.2, 0.0], [0.55, 0.0], [0.8, 9.0], [1.0, 9.0]], false, PH))


## The aircraft delivery cycle (one airframe a loop). Gantry: holds a wings-off Wyvern high over the cart spot at
## PH 0, lowers it onto the cart .0-.12, hoists .16-.26, trolleys to the air car .26-.38, lowers .38-.48, lifts the
## next airframe out .52-.66, trolleys back .66-.8, holds. Cart: receives .0-.16, east to the crossing .16-.32, crabs
## north over the gated crossing .32-.48, turntable turns it 90 deg .48-.56, into the hangar .56-.62, back out empty
## .70-.76, turntable back .76-.82, crabs south .82-.9, west to the gantry .9-1.0.
static func crane() -> Dictionary:
	var tr = lerpf(CART_R, A1, ss2(0.26, 0.38, PH))
	tr = lerpf(tr, CART_R, ss2(0.66, 0.8, PH))
	var zh = float(trk([[0.0, 8.0], [0.12, 3.75], [0.16, 3.75], [0.26, 8.0], [0.38, 8.0], [0.48, 4.6], [0.52, 4.6], [0.66, 8.0], [1.0, 8.0]], false, PH))
	var held = PH < 0.12 or PH > 0.5
	return {"tr": tr, "zh": zh, "held": held}


static func cart() -> Dictionary:
	var f = lerpf(C5, TTC.x, ss2(0.16, 0.32, PH))
	f = lerpf(f, C5, ss2(0.9, 1.0, PH))
	var r = lerpf(CART_R, TTC.y, ss2(0.32, 0.48, PH))
	r = lerpf(r, CART_R, ss2(0.82, 0.9, PH))
	var yaw = lerpf(0.0, -PI * 0.5, ss2(0.48, 0.56, PH))
	yaw = lerpf(yaw, 0.0, ss2(0.76, 0.82, PH))
	var into = ss2(0.56, 0.62, PH) - ss2(0.7, 0.76, PH)   # north off the turntable through the inner door to the re-wing bay and back
	r -= 23.0 * into
	var loaded = PH >= 0.12 and PH < 0.62
	var tt = yaw   # the turntable deck turns with it while the cart is on it
	return {"f": f, "r": r, "yaw": yaw, "loaded": loaded, "tt": tt, "hidden": r < -24.0}


static func crossing_closed() -> bool:
	return (PH > 0.29 and PH < 0.5) or (PH > 0.8 and PH < 0.93)


# ================================================================== troughs, trains, yard
static func _guideway(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -2.0, 194.0, {"beam": true, "glow": 0.75, "pulse": fposmod(PH * 2.0, 1.0)})


static func _siding(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), 152.0, 190.0, {"beam": true, "glow": 0.5})


static func trains() -> Dictionary:
	return {
		"A1": {"cars": V6.SERVICE + ["vehc"], "head": HEAD, "a": {"lift": 0.0},
			"per": {"troop": {"doors": 1.0, "door_side": 1.0}, "supply": {"shutters": 1.0, "shutter_side": -1.0},
				"tank": {"dome": 1.0}, "vehc": {"plates": 1.0, "both": true, "no_trays": true}, "air_w": {"craft": false}}},
		"A2": {"cars": ["vehc", "supply", "tank", "troop", "vehc", "vehc"], "head": HEAD, "a": {"lift": 0.0},
			"per": {"supply": {"shutters": 1.0, "shutter_side": 1.0}, "troop": {"doors": 0.0, "door_side": -1.0},
				"vehc": {"plates": 1.0, "both": true, "no_trays": true}}},
		"BY": {"cars": ["supply", "mag", "supply", "mag"], "head": lerpf(-20.0, 280.0, PH), "a": {"lift": 1.0, "run": 1.0}},
		"H1": {"cars": ["mag"], "head": 152.0 + G.PITCH + 0.6, "a": {"lift": 0.0}},
		"H2": {"cars": [], "head": 0.0, "a": {}},
	}


static func _train(S: Array, key: String) -> void:
	var t: Dictionary = trains()[key]
	if (t.cars as Array).is_empty():
		return
	var r = {"A1": A1, "A2": A2, "BY": BY, "H1": H1, "H2": H2}[key] as float
	ST.train_between(S, M.sub(Td(), Vector3(0, r, 0)), t.cars, float(t.head), t.a, 0.0, 192.0, t.get("per", {}))


static func _table(S: Array, nm: String) -> void:
	var r = item(nm)
	var pt = M.part(S, 0.2)
	var T0 = _T
	var lo: float = r[2] + 0.8
	var hi: float = r[3] - 0.8
	# pit: light concrete floor, four running rails across it (the table rolls sideways on them), end buffers
	LIB.bx(pt, T0, r[0], r[1], lo - 0.8, hi + 0.8, -DZ - 0.02, -DZ + 0.0, LIB.rp(Color8(118, 120, 116)))
	for e in [r[0] + 1.6, r[0] + 6.5, r[1] - 6.5, r[1] - 1.6]:
		LIB.bx(pt, T0, e - 0.18, e + 0.18, lo, hi, -DZ, -DZ + 0.18, LIB.rp(STEEL_L))
		for q in [lo, hi]:
			LIB.bx(pt, T0, e - 0.35, e + 0.35, q - 0.3 if q == lo else q, q if q == lo else q + 0.3, -DZ, -DZ + 0.7, LIB.rp(YEL))
	var tk = 0.5 - 0.5 * cos(TAU * PH)
	var at: float = lerpf(A1, H1, tk) if nm.begins_with("T1") else A2
	# the table: a steel bridge deck the full length of the pit, 6 m wide, on wheel trucks over each rail; its own
	# guideway section on top lines up with the platform track or the siding at either end of its travel
	var dk = Color8(104, 110, 114)
	LIB.bx(pt, T0, r[0] + 0.3, r[1] - 0.3, at - 3.0, at + 3.0, -DZ + 0.18, -DZ + 0.55, LIB.rp(dk))
	for e in [r[0] + 1.6, r[0] + 6.5, r[1] - 6.5, r[1] - 1.6]:
		LIB.bx(pt, T0, e - 0.45, e + 0.45, at - 2.6, at + 2.6, -DZ + 0.05, -DZ + 0.3, LIB.rp(Color8(50, 54, 56)))
	for sg in [-1.0, 1.0]:
		G._haz(pt, T0, Vector3(r[0] + 0.3, at + sg * 3.01, -DZ + 0.45), Vector3(r[1] - 0.3, at + sg * 3.01, -DZ + 0.45), 30, Vector3(0, sg, 0))
	for fe in [r[0] + 0.3, r[1] - 0.3]:
		LIB.bx(pt, T0, fe - 0.12, fe + 0.12, at - 3.0, at + 3.0, -DZ + 0.55, -DZ + 1.6, LIB.rp(YEL))   # end stops
	G.guideway(S, M.sub(Td(), Vector3(0, at, 0.55)), r[0] + 0.4, r[1] - 0.4, {"beam": true, "glow": 0.5})   # a track section rides the table
	if nm.begins_with("T1"):
		var S2: Array = []
		G.build("mag", S2, M.sub(Td(), Vector3((r[0] + r[1]) * 0.5, at, 0.55)), {"lift": 0.0})
		M.merge(S, S2, 1.0)
	mark(9 if nm.begins_with("T1") else 10, (r[0] + r[1]) / 8.0, at / 4.0, 1.0,
		"TRANSFER TABLE - MOVES ONE CAR SIDEWAYS BETWEEN THE PLATFORM TRACK AND ITS HOLDING SIDING - TRAINS ARE RE-ORDERED HERE")


## Signals at both ends of each platform (red / green heads on a post beside the trough).
static func signals(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T0 = _T
	for q in [[A1, true], [A2, true], [BY, false]]:
		var r: float = q[0]
		for f in [B0 - G.PITCH - 3.0, 126.0]:
			var e = r - G.TW - 1.3
			LIB.bx(pt, T0, f - 0.12, f + 0.12, e - 0.12, e + 0.12, 0.0, 3.4, LIB.rp(Color8(50, 52, 54)))
			LIB.bx(pt, T0, f - 0.3, f + 0.3, e - 0.25, e + 0.25, 3.4, 4.4, LIB.rp(Color8(30, 30, 32)))
			var green = q[1] if f < 100.0 else (r != BY)
			LIB.cylz(pt, T0, f + 0.31, e, 4.1, 4.3, 0.14, LIB.rp(Color8(70, 230, 110) if green else Color8(60, 30, 30)), 8)
			LIB.cylz(pt, T0, f + 0.31, e, 3.6, 3.8, 0.14, LIB.rp(Color8(60, 30, 30) if green else Color8(240, 60, 50)), 8)


# ================================================================== underpass ramps
## A real ramp: the slab slopes from the floor to the underpass 6.5 m down; the two side walls are retaining walls
## whose foot follows the slope (so the slab shows wherever the far wall does not cover it); anti-skid grooves, edge
## lines and lane arrows on the slab; lamps on the walls; at the low end the box tunnel portal (seen on the west
## ramps; on the east ramps the slab runs on under the floor).
static func ramp_ends(nm: String) -> Array:
	var r = item(nm)
	var west = nm.begins_with("W")
	return [r[1] if west else r[0], r[0] if west else r[1]]   # [top (floor level), low (underpass)]


static func _ramp(S: Array, _t: Dictionary, nm: String) -> void:
	var r = item(nm)
	var e = ramp_ends(nm)
	var top: float = e[0]
	var low: float = e[1]
	var pt = M.part(S, 0.0)   # z-buffered (a negative layer is drawn as flat ground marks, under the pit's own floor)
	var T0 = _T
	var slab = Color8(132, 134, 128)
	var n = 40
	var dirn = signf(low - top)
	for k in n:   # the slab as 1 m steps (each a thin box), grooved; light concrete so it reads in the dark trench
		var fa = top + dirn * k
		var fb = top + dirn * (k + 1)
		var z = -RAMP_D * (k + 0.5) / n
		LIB.bx(pt, T0, minf(fa, fb), maxf(fa, fb), r[2], r[3], z - 0.35, z, LIB.rp(slab if k % 2 == 0 else slab.darkened(0.04)))
		M.dline(pt, T0, Vector3(fa, r[2] + 0.5, z + 0.005), Vector3(fa, r[3] - 0.5, z + 0.005), slab.darkened(0.18), Vector3(0, 0, 1))
		# far retaining wall face (north side, faces +r) from the slab up to the floor, panel joint every 4 m
		if k % 4 == 0:
			M.dline(pt, T0, Vector3(fa, r[2] + 0.005, z), Vector3(fa, r[2] + 0.005, 0.0), Color8(110, 112, 108), Vector3(0, 1, 0))
		if k % 6 == 3 and z < -1.4:   # wall lamps
			LIB.bx(pt, T0, minf(fa, fb), maxf(fa, fb), r[2], r[2] + 0.12, z + 1.6, z + 1.85, LIB.rp(Color8(255, 236, 190)))
		for ee in [r[2] + 0.45, r[3] - 0.45]:   # edge lines
			M.dline(pt, T0, Vector3(fa, ee, z + 0.006), Vector3(fb, ee, z + 0.006), Color8(240, 240, 230), Vector3(0, 0, 1))
		if k % 6 == 2:   # lane arrow pointing down the slope
			var mid = (r[2] + r[3]) * 0.5
			M.dpoly(pt, T0, [Vector3(fa, mid - 0.7, z + 0.007), Vector3(fa + dirn * 1.6, mid, z + 0.007), Vector3(fa, mid + 0.7, z + 0.007)], Color8(240, 205, 70), Vector3(0, 0, 1))
	# chevron band at the top of the ramp (on the floor) and the depth gauge board on the far wall
	for k in 6:
		var rr = lerpf(r[2] + 0.6, r[3] - 0.6, k / 5.0)
		M.dline(pt, T0, Vector3(top - dirn * 0.2, rr, 0.01), Vector3(top - dirn * 1.0, rr + 0.5, 0.01), YEL, Vector3(0, 0, 1))
	if low < top:   # west ramps: the box-culvert portal at the low end faces the camera
		var wc = Color8(150, 152, 146)
		LIB.bx(pt, T0, low - 0.4, low, r[2] - 0.35, r[3], -RAMP_D, 0.0, LIB.rp(wc))
		M.dpoly(pt, T0, [Vector3(low + 0.01, r[2] + 0.5, -RAMP_D), Vector3(low + 0.01, r[3] - 0.5, -RAMP_D), Vector3(low + 0.01, r[3] - 0.5, -RAMP_D + 4.6),
			Vector3(low + 0.01, r[2] + 0.5, -RAMP_D + 4.6)], Color8(14, 16, 20), Vector3(1, 0, 0))
		for k in 4:   # tunnel lights inside, fading
			M.dpoly(pt, T0, [Vector3(low + 0.02, r[2] + 1.2 + k * 1.3, -RAMP_D + 4.1), Vector3(low + 0.02, r[2] + 1.9 + k * 1.3, -RAMP_D + 4.1),
				Vector3(low + 0.02, r[2] + 1.9 + k * 1.3, -RAMP_D + 4.3), Vector3(low + 0.02, r[2] + 1.2 + k * 1.3, -RAMP_D + 4.3)], Color8(255, 226, 160), Vector3(1, 0, 0))
		LIB.bx(pt, T0, low, low + 0.4, r[2] + 0.2, r[3] - 0.2, -RAMP_D + 4.6, -RAMP_D + 5.5, LIB.rp(YEL))   # portal head, 4.6 m clear
		G._haz(pt, T0, Vector3(low + 0.41, r[2] + 0.2, -RAMP_D + 5.05), Vector3(low + 0.41, r[3] - 0.2, -RAMP_D + 5.05), 12, Vector3(1, 0, 0))
		for ee in [r[2] + 0.8, r[3] - 0.8]:   # traffic lights either side of the portal
			LIB.bx(pt, T0, low + 0.3, low + 0.6, ee - 0.15, ee + 0.15, -RAMP_D, -RAMP_D + 3.0, LIB.rp(Color8(50, 52, 54)))
			LIB.cylz(pt, T0, low + 0.62, ee, -RAMP_D + 2.6, -RAMP_D + 2.85, 0.14, LIB.rp(Color8(70, 230, 110)), 8)
	if nm == "W ramp N":
		mark(5, (r[0] + r[1]) / 8.0, (r[2] + r[3]) / 8.0, 0.5, "UNDERPASS RAMP 1:6, 40 M - CONCRETE SLAB, RETAINING WALLS, RAILINGS, LIT 4.6 M TUNNEL PORTAL - UNDER EVERY TRACK")


## Railings along both long edges at floor level and the vehicles on this ramp (drawn whole in the pit, clipped at
## the floor in the hall).
static func _ramp_cross(S: Array, nm: String) -> void:
	var r = item(nm)
	var pt = M.part(S, 1.0)
	var T0 = _T
	for ee in [r[2] + 0.15, r[3] - 0.15]:
		LIB.bx(pt, T0, r[0], r[1], ee - 0.06, ee + 0.06, 1.0, 1.12, LIB.rp(YEL))
		LIB.bx(pt, T0, r[0], r[1], ee - 0.05, ee + 0.05, 0.5, 0.58, LIB.rp(YEL))
		var k = 0
		var f = r[0] + 0.3
		while f < r[1]:
			LIB.bx(pt, T0, f - 0.06, f + 0.06, ee - 0.06, ee + 0.06, 0.0, 1.12, LIB.rp(HAZ_K if k % 2 == 0 else YEL))
			f += 2.0
			k += 1
	var e = ramp_ends(nm)
	if float(e[1]) > float(e[0]):   # east ramps: a portal head at the floor where the slab runs on under the floor
		var low: float = e[1]
		LIB.bx(pt, T0, low - 0.5, low, r[2], r[3], 0.0, 0.5, LIB.rp(YEL))
		G._haz(pt, T0, Vector3(low - 0.51, r[2], 0.25), Vector3(low - 0.51, r[3], 0.25), 12, Vector3(-1, 0, 0))
	for v in vehicles():
		if float(v.f) > r[0] - 0.5 and float(v.f) < r[1] + 0.5 and float(v.r) > r[2] and float(v.r) < r[3] and float(v.z) < -0.05:
			_veh(S, v)


static func _veh(S: Array, v: Dictionary) -> void:
	var S2: Array = []
	VEH.build(String(v.id), S2, M.sub(_T, Vector3(float(v.f), float(v.r), float(v.z) + 0.05), float(v.yaw), float(v.pitch)), {})
	M.merge(S, S2, 2.0)


# ================================================================== lifts and rooms
static func _terminal_lift(S: Array) -> void:
	var r = item("terminal lift")
	var z = lift_z()
	if z < 7.0:
		V6.bunker_lift(S, _T, r[0], r[1], r[2], r[3], z, {"load": [], "slab": false})
	else:
		V6.bunker_lift(S, _T, r[0], r[1], r[2], r[3], -1000.0, {"load": [], "slab": false})   # cabin up the shaft, out of view
	for v in vehicles():   # the two on the deck while it is in view
		if absf(float(v.z) - z) < 0.01 and float(v.f) > r[0] and float(v.f) < r[1] and float(v.r) > r[2] and float(v.r) < r[3]:
			_veh(S, v)
	mark(8, (r[0] + r[1]) / 8.0, (r[2] + r[3]) / 8.0, 2.0, "TERMINAL LIFT 16 X 24 M - THE MAIN LIFT'S DESIGN - BRINGS TWO VEHICLES DOWN A TRIP FROM THE SURFACE")


static func _weapons_room(S: Array, _t: Dictionary) -> void:
	weapons_full(S)
	mark(11, 6.0, -1.2, 4.5, "WEAPONS LIFT ROOM 22 X 18 M - THE AIR WING'S SHARED WEAPONS LIFT (BOTH WAYS), STORE, SERVICE STACKER")


static func _stacker(S: Array, _t: Dictionary) -> void:
	stacker_full(S)
	mark(12, 13.6, -2.0, 4.0, "VEHICLE STACKER - 35 CELLS, STACKER CRANE, RETURNS LIFT - VEHICLES COME OUT HERE AND RUN TO THE UNDERPASS")


static func _highbay(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0.0)
	bx(pt, 16.25, 21.5, -9.0, 0.0, -0.05, 0.0, Color8(84, 86, 84))
	for k in 3:
		rack(pt, 16.6, 21.2, -8.6 + k * 2.4, -7.2 + k * 2.4, 6.0, [Color8(150, 120, 60), Color8(90, 110, 140), Color8(120, 60, 50)], 7 + k)
	mark(13, 18.6, -2.0, 4.0, "STORAGE - PALLET HIGH-BAY - ROBOT CARTS SHUTTLE PALLETS TO AND FROM B2")


static func _link(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -26.0, 0.0, {"beam": true, "glow": 0.6})


## The hangar door bay (room behind the north wall, seen through the 20 m door): vestibule floor, the 20 m
## turntable (its deck rails turn with the cart), the inner door north to the hangar stalls, the roll door rolled up.
## Where it goes: the stalls of the Air Transfer Hangar module (re-wing station, small launch tube, side tunnel to
## the air floors) - shown laid open on the rooms sheet.
static func _vestibule_room(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0.0)
	var T0 = _T
	var vb = item("hangar vestibule")
	LIB.bx(pt, T0, vb[0], vb[1], vb[2], vb[3], -0.02, 0.0, LIB.rp(Color8(92, 96, 98)))
	var tt: float = cart().tt
	var R = 10.0
	var ring: Array = []
	for k in 48:
		var a = TAU * k / 48.0
		ring.append(Vector3(TTC.x + cos(a) * R, TTC.y + sin(a) * R, 0.01))
	M.dpoly(pt, T0, ring, Color8(66, 70, 74), Vector3(0, 0, 1))
	for k in 48:
		var a0 = TAU * k / 48.0
		var a1 = TAU * (k + 1) / 48.0
		M.dline(pt, T0, Vector3(TTC.x + cos(a0) * R, TTC.y + sin(a0) * R, 0.02), Vector3(TTC.x + cos(a1) * R, TTC.y + sin(a1) * R, 0.02),
			HAZ_K if k % 2 == 0 else YEL, Vector3(0, 0, 1))
	for sg in [-1.0, 1.0]:   # deck rails, turning with the deck
		var o = Vector2(-sin(tt), cos(tt)) * 1.1 * sg
		var d = Vector2(cos(tt), sin(tt)) * 9.0
		M.dline(pt, T0, Vector3(TTC.x + o.x - d.x, TTC.y + o.y - d.y, 0.03), Vector3(TTC.x + o.x + d.x, TTC.y + o.y + d.y, 0.03), STEEL_L, Vector3(0, 0, 1))
	LIB.cylz(pt, T0, TTC.x, TTC.y, 0.0, 0.08, 0.8, LIB.rp(YEL), 12)
	# the inner door to the stalls (open, lit) in the north wall of the vestibule, and a sign over it
	M.dpoly(pt, T0, [Vector3(130.0, vb[2] + 0.02, 0.0), Vector3(142.0, vb[2] + 0.02, 0.0), Vector3(142.0, vb[2] + 0.02, 6.0), Vector3(130.0, vb[2] + 0.02, 6.0)],
		Color8(22, 26, 30), Vector3(0, 1, 0))
	LIB.bx(pt, T0, 129.6, 142.4, vb[2], vb[2] + 0.4, 6.0, 6.6, LIB.rp(YEL))
	LIB.bx(pt, T0, 133.0, 139.0, vb[2] + 0.02, vb[2] + 0.1, 6.8, 7.4, LIB.rp(Color8(40, 120, 160)))
	# crew: a marshaller at the turntable console
	LIB.bx(pt, T0, 124.0, 125.4, -4.0, -2.6, 0.0, 1.2, LIB.rp(Color8(80, 88, 96)))
	fig(S, WORKER, 124.6 / 4.0 + FIG_OFF.x, -2.0 / 4.0 + FIG_OFF.y, 2, "act_0" if (PH > 0.48 and PH < 0.56) or (PH > 0.76 and PH < 0.82) else "idle")
	mark(7, TTC.x / 4.0, TTC.y / 4.0, 3.0, "HANGAR VESTIBULE TURNTABLE 20 M (28 X 28 M ROOM) - TURNS A STOWED WYVERN CLEAR OF EVERY WALL - INNER DOOR NORTH TO THE HANGAR STALLS")


## The cart and its airframe (drawn in the vestibule and, clipped at the wall, in the hall).
static func _cart_cross(S: Array) -> void:
	var c = cart()
	if bool(c.hidden) or float(c.r) < -24.0:
		return
	var T0 = _T
	V6.airframe_cart(S, T0, float(c.f), float(c.r), 0.0, float(c.yaw), bool(c.loaded), 1.0)
	_T = T0


## Barrier arms and lamps at the gated aircraft crossing (down while the cart crosses). Posts stand on the lanes'
## outer kerbs, west and east of the crossing box, clear of the ramp trenches.
static func crossing_gates(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T0 = _T
	var down = crossing_closed()
	for q in [[124.6, 4.9, 1.0], [147.4, 4.9, 1.0], [124.6, 25.6, -1.0], [147.4, 25.6, -1.0]]:
		var f: float = q[0]
		var rr: float = q[1]
		var sg: float = q[2]
		LIB.bx(pt, T0, f - 0.25, f + 0.25, rr - 0.25, rr + 0.25, 0.0, 1.2, LIB.rp(Color8(60, 62, 60)))
		var tip = Vector3(f, rr + sg * 6.4, 1.1) if down else Vector3(f, rr + sg * 0.3, 6.5)
		LIB.rod(pt, T0, Vector3(f, rr, 1.1), tip, 0.07, LIB.rp(Color8(230, 230, 220)), 3)
		LIB.cylz(pt, T0, f, rr, 1.2, 1.45, 0.16, LIB.rp(Color8(240, 60, 50) if down and int(PH * 48.0) % 2 == 0 else Color8(80, 60, 50)), 8)
	mark(18, 34.0, 5.0, 1.5, "GATED AIRCRAFT CROSSING - BARRIERS STOP BOTH LANES WHILE THE CART CRABS ACROSS TO THE HANGAR DOOR")


## The pallet conveyor bridge (deck +7.0 m, underside 6.4 m: every vehicle and car passes under). Pallet lift towers
## stand on all four B2 docks; pallets ride north to the high-bay port in the north wall and south from it.
static func pallet_bridge(S: Array) -> void:
	var pt = M.part(S, 2.4)
	var T0 = _T
	var br = item("pallet conveyor bridge")
	var f0: float = br[0]
	var f1: float = br[1]
	var fm = (f0 + f1) * 0.5
	var zt = 7.0
	LIB.bx(pt, T0, f0, f1, 0.0, br[3], zt - 0.6, zt, LIB.rp(G.STEEL_D))
	for e in [f0, f1]:   # side lattice girders
		LIB.bx(pt, T0, e - 0.06, e + 0.06, 0.0, br[3], zt, zt + 1.2, LIB.rp(YEL))
		var k = 0
		while k * 1.5 < br[3]:
			M.dline(pt, T0, Vector3(e, k * 1.5, zt), Vector3(e, k * 1.5 + 1.5, zt + 1.2), YEL, Vector3(1, 0, 0))
			k += 1
	for nm in ["bridge support N", "bridge support island N", "bridge support island S", "bridge support S"]:
		var q = item(nm)
		LIB.bx(pt, T0, q[0], q[1], q[2], q[3], 0.0, zt - 0.6, LIB.rp(G.STEEL_D))
		G._haz(pt, T0, Vector3(q[1] + 0.01, q[2], 1.0), Vector3(q[1] + 0.01, q[3], 1.0), 3, Vector3(1, 0, 0))
	# the port in the north wall (into the high-bay)
	LIB.bx(pt, T0, f0 - 0.3, f1 + 0.3, -0.4, 0.2, zt - 0.9, zt + 1.5, LIB.rp(Color8(50, 54, 58)))
	M.dpoly(pt, T0, [Vector3(f0, 0.21, zt - 0.6), Vector3(f1, 0.21, zt - 0.6), Vector3(f1, 0.21, zt + 1.2), Vector3(f0, 0.21, zt + 1.2)], Color8(18, 20, 24), Vector3(0, 1, 0))
	# pallet lift towers on the four docks (car-floor height to the deck): each lifts one pallet a loop
	var docks = [A1 - G.TW - 1.2, A1 + G.TW + 1.2, A2 - G.TW - 1.2, A2 + G.TW + 1.2]
	for i in docks.size():
		var rr: float = docks[i]
		LIB.bx(pt, T0, f1 + 0.1, f1 + 0.5, rr - 1.0, rr + 1.0, 0.1, zt, LIB.rp(YEL))
		LIB.bx(pt, T0, f0 - 0.5, f0 - 0.1, rr - 1.0, rr + 1.0, 0.1, zt, LIB.rp(YEL))
		var u = fposmod(PH + i * 0.25, 1.0)
		var zc = 0.12 + (zt - 0.12) * (0.5 - 0.5 * cos(TAU * u))
		LIB.bx(pt, T0, f0 - 0.1, f1 + 0.1, rr - 0.9, rr + 0.9, zc - 0.12, zc, LIB.rp(G.STEEL_D))
		if u < 0.5:
			G.munition(S, T0, fm, rr, zc, "ammo" if i % 2 == 0 else "belt")
	# pallets on the deck: northbound (to the high-bay) on the west half, southbound on the east half
	for k in 12:
		var rn = fposmod((k + PH) * 7.0, br[3])
		G.munition(S, T0, fm - 0.6, rn, zt, "ammo" if k % 3 else "cm")
		var rs = br[3] - fposmod((k + PH) * 7.0 + 3.5, br[3])
		G.munition(S, T0, fm + 0.6, rs, zt, "belt")
	mark(21, fm / 4.0, 14.0, 8.0, "PALLET CONVEYOR BRIDGE +7 M - LIFT TOWERS ON ALL FOUR B2 DOCKS - TO AND FROM THE HIGH-BAY PORT - NOTHING ON THE FLOOR CROSSES THE LANES")


## Station control booth, scanner arches, wall services, muster markings.
static func features(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T0 = _T
	var b = item("station control booth")
	LIB.bx(pt, T0, b[0], b[1], b[2], b[3], 0.0, 1.2, LIB.rp(Color8(96, 100, 104)))
	LIB.bx(pt, T0, b[0], b[1], b[2], b[3], 1.2, 3.0, LIB.rp(Color8(70, 120, 140)), Vector3(0.1, 0.1, 0.0))   # glazing band
	for k in 6:
		var f = lerpf(b[0] + 0.5, b[1] - 0.5, k / 5.0)
		LIB.bx(pt, T0, f - 0.08, f + 0.08, b[3], b[3] + 0.02, 1.2, 3.0, LIB.rp(Color8(60, 64, 66)))
	LIB.bx(pt, T0, b[0] - 0.2, b[1] + 0.2, b[2] - 0.2, b[3] + 0.2, 3.0, 3.4, LIB.rp(Color8(80, 84, 86)))
	LIB.cylz(pt, T0, b[1] - 1.0, b[2] + 1.0, 3.4, 5.2, 0.06, LIB.rp(STEEL_L), 6)
	for k in 3:   # operators at the consoles behind the glass
		fig(S, WORKER, (b[0] + 2.5 + k * 3.5) / 4.0, (b[3] - 1.0) / 4.0, 4, "act_0" if int(PH * 48.0 + k * 5) % 12 < 6 else "idle")
	mark(22, (b[0] + b[1]) / 8.0, (b[2] + b[3]) / 8.0, 3.5, "STATION CONTROL - SIGNALS, SWAP BAYS, TRANSFER TABLES, THE AIRCRAFT CROSSING")
	for nm in ["inspection arch module lane", "inspection arch S bay lane"]:
		var a = item(nm)
		for rr in [a[2] + 0.25, a[3] - 0.25]:
			LIB.bx(pt, T0, a[0], a[1], rr - 0.25, rr + 0.25, 0.0, 5.6, LIB.rp(Color8(70, 74, 78)))
		LIB.bx(pt, T0, a[0], a[1], a[2], a[3], 5.6, 6.2, LIB.rp(YEL))
		for k in 5:   # scanner heads
			var rr2 = lerpf(a[2] + 1.0, a[3] - 1.0, k / 4.0)
			LIB.cylz(pt, T0, (a[0] + a[1]) * 0.5, rr2, 5.3, 5.6, 0.2, LIB.rp(Color8(80, 200, 255) if int(PH * 48.0 + k) % 6 < 3 else Color8(40, 80, 110)), 8)
	mark(23, 77.0 / 4.0, 89.5 / 4.0, 6.5, "SCANNER ARCHES - EVERY VEHICLE OFF A2'S SWAP BAYS AND OUT OF THE STACKER IS CHECKED")
	wall_services(S, [[5, 7], [12, 15], [16, 17], [17, 20], [31, 37]], [[7, 10], [19, 21], [27, 29]], true, 6.0)


## A car slot's loaders (rails both sides, a tray per slot) with vehicles: veh [[dy, id], [dy, id]] per tray slot
## (dy 0 = aboard the car, +-4.4 = set out on that side's tray).
static func staged(S: Array, bay_i: int, r: float, veh: Array) -> void:
	var fc = bay(bay_i).x + G.PITCH * 0.5
	for k in 2:
		var slot = fc + float(G.TRAY_F[k])
		V6.swap_rails(S, Td(), slot, r, 1.0)
		V6.swap_rails(S, Td(), slot, r, -1.0)
		var dy: float = veh[k][0]
		G.tray(S, Td(), slot, r + dy, DZ)
		_veh(S, {"id": String(veh[k][1]), "f": slot, "r": r + dy, "z": 0.16, "yaw": PI, "pitch": 0.0})


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	var T0 = _T
	signals(S)
	features(S)
	details(S)
	crossing_gates(S)
	# A1-B1: trays in, two vehicles aboard (this loop shows the swap on A2-B1)
	staged(S, 0, A1, [[0.0, "a_cg_seismic_crawler"], [0.0, "a_cg_ward_coach"]])
	# B0 (owner 2026-12-11): two more loaders per side on both tracks, one car slot west of B1. A1-B0: two vehicles
	# set out on the outer trays waiting to go; A2-B0: two aboard, trays in
	staged(S, -1, A1, [[-4.4, "a_cg_ward_coach"], [-4.4, "a_cg_seismic_crawler"]])
	staged(S, -1, A2, [[0.0, "a_cg_ward_coach"], [0.0, "a_cg_ghost_runner"]])
	# A2 B1 swap: the west slot runs the cycle (trays drawn here), the east slot stands loaded
	var fc = bay(0).x + 9.3
	for k in 2:
		var slot = fc + float(G.TRAY_F[k])
		V6.swap_rails(S, Td(), slot, A2, 1.0)
		V6.swap_rails(S, Td(), slot, A2, -1.0)
	var tin = lerpf(74.4, A2, ss2(0.1, 0.3, PH))
	tin = lerpf(tin, 74.4, ss2(0.3, 0.45, PH))
	var tout = lerpf(A2, 83.4, ss2(0.42, 0.6, PH))
	tout = lerpf(tout, A2, ss2(0.7, 0.85, PH))
	G.tray(S, Td(), SLOT, tin, DZ)
	G.tray(S, Td(), SLOT, tout, DZ)
	_veh(S, {"id": "a_cg_seismic_crawler", "f": fc + float(G.TRAY_F[1]), "r": A2, "z": 0.16, "yaw": PI, "pitch": 0.0})
	# B2 supply cross-dock lines (pallets roll), robot carts on their circuits
	var b2 = bay(1)
	for q in [[A1, -1.0, [[b2.x + 3.0, "ammo"], [b2.x + 9.0, "belt"], [b2.x + 14.0, "ammo"]]], [A1, 1.0, [[b2.x + 4.0, "ammo"], [b2.x + 8.0, "cm"]]],
			[A2, 1.0, [[b2.x + 5.0, "ammo"], [b2.x + 12.0, "belt"]]], [A2, -1.0, [[b2.x + 3.0, "cm"]]]]:
		V6.dock_line(S, Td(), q[0], q[1], b2.x + 0.3, b2.y - 0.3, q[2], fposmod(PH * 2.0, 1.0))
	pallet_bridge(S)
	# B3 fuel: the A1 tank car takes fuel through the rack arm
	SV.fuel_rack(S, M.sub(Td(), Vector3(0, A1, 0)), bay(2).x + G.PITCH * 0.5, 1.0, 1.0, 1.0, 1.0, true, fposmod(PH * 2.0, 1.0))
	SV.fuel_rack(S, M.sub(Td(), Vector3(0, A2, 0)), bay(2).x + G.PITCH * 0.5, -1.0, 0.0, 0.0, 0.0, false, -1.0, true)
	# B4 troops: platforms with screen doors; a file walks from the A1 troop car to the main stairs
	var b4 = bay(3)
	var df = [b4.x + G.PITCH * 0.5 - 4.2, b4.x + G.PITCH * 0.5 + 4.4]
	ST.platform(S, M.sub(Td(), Vector3(0, A1, 0)), b4.x + 0.3, b4.y - 0.3, G.TW, G.TW + 4.0, {"doors": 1.0, "door_f": df, "canopy": false})
	ST.platform(S, M.sub(Td(), Vector3(0, A2, 0)), b4.x + 0.3, b4.y - 0.3, -G.TW, -G.TW - 4.0, {"doors": 0.0, "door_f": df, "canopy": false})
	for k in 18:
		var fk = b4.x + G.PITCH * 0.5 - (float(k) + PH) * 5.0
		if fk > 12.5:
			SV.fig(S, Td(), Vector3(fk, 42.2 + (k % 2) * 0.9, DZ), Vector3(-1, 0, 0), "walk_%d" % ((k + int(PH * 48.0)) % 4))
	# B5: gantry + cart cycle
	var cr = crane()
	var lift_load = Callable()
	if bool(cr.held):
		lift_load = func(S2, Tl): G._wings_off(S2, M.sub(Tl, Vector3(0, 0, 0.0), PI), "ua01", 1.98, 2.0, 22)
	V6.rtg(S, _T, C5, 2.5, 37.5, 9.0, float(cr.tr), float(cr.zh), lift_load)
	mark(6, C5 / 4.0, 1.0, 11.0, "B5 AIRCRAFT GANTRY - RAIL-MOUNTED, 34 M SPAN - LIFTS A WINGS-OFF AIRFRAME OUT OF THE AIR CAR ONTO AN AIR-FLOOR CART")
	# every vehicle at floor level (the ones on ramps are drawn in the ramp, the lift deck in the lift)
	var tl = item("terminal lift")
	for v in vehicles():
		if float(v.z) < -0.05:
			continue
		if float(v.f) > tl[0] and float(v.f) < tl[1] and float(v.r) > tl[2] and float(v.r) < tl[3]:
			continue
		_veh(S, v)
	mark(1, 2.0, A1 / 4.0, 1.5, "A1 PLATFORM TRACK - LIT GUIDEWAY IN A 3.8 M TROUGH - YELLOW PLATFORM EDGES - SERVICE TRAIN IN ITS STOP")
	mark(2, 2.0, A2 / 4.0, 1.5, "A2 PLATFORM TRACK - AIRCRAFT NEVER UNLOAD HERE (A2-B5 IS A SECOND VEHICLE SWAP)")
	mark(3, 30.0, BY / 4.0, 3.0, "BYPASS - THROUGH TRAINS RUN NON-STOP PAST THE STATION")
	mark(4, SLOT / 4.0, 19.5, 1.2, "A2 B1 DOUBLE-SIDED SWAP - A VEHICLE IN FROM THE ISLAND SIDE, ANOTHER OUT TO THE BAY LANE, EVERY CYCLE")
	mark(15, 1.5, 4.5, 3.0, "MAIN LIFT AND MAIN STAIRS - THE BUNKER'S OWN, AT THE SAME SPOT ON EVERY FLOOR")
	mark(16, bay(1).x / 4.0 + 2.0, 6.0, 1.2, "B2 SUPPLY CROSS-DOCK - ROBOT CARTS TAKE PALLETS TO THE WEAPONS LIFT AND THE HIGH-BAY AND BACK")
	mark(17, bay(3).x / 4.0 + 2.0, 10.7, 1.2, "B4 TROOPS - SCREEN DOORS - A SQUAD WALKS THE ISLAND TO THE MAIN STAIRS")
	mark(19, 30.0, 8.6, 4.5, "SIGNALS AT BOTH ENDS OF EVERY PLATFORM")
	mark(20, (B0 - G.PITCH * 0.5) / 4.0, 6.6, 1.2, "B0 VEHICLE LOADERS (NEW) - TWO MORE TRAYS EACH SIDE OF BOTH TRACKS, ONE CAR SLOT WEST OF B1")
	_T = T0


# ================================================================== side rooms, full machinery (pass 3b, owner 2026-12-11)
## Drawn in world metres on _T, so the main view (through the room gates) and the rooms view share one drawing.
## Figures go through wfig (figure sprites ignore _T; a view that shifts _T sets FIG_OFF).
static func wfig(S: Array, f: float, r: float, k: int, fr := "idle", z := 0.0) -> void:
	fig(S, WORKER, f / 4.0 + FIG_OFF.x, r / 4.0 + FIG_OFF.y, k, fr, z)


## A pose along keyframes [[t, f, r, yaw, z], ...] (linear, t may run past 1: PH below the first key reads as PH + 1).
static func keyed(keys: Array) -> Array:
	var u = PH
	if u < float(keys[0][0]):
		u += 1.0
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if u <= float(b[0]):
			var t = clampf((u - float(a[0])) / maxf(0.00001, float(b[0]) - float(a[0])), 0.0, 1.0)
			t = t * t * (3.0 - 2.0 * t)
			var yaw = lerp_angle(float(a[3]), float(b[3]), t)
			return [lerpf(float(a[1]), float(b[1]), t), lerpf(float(a[2]), float(b[2]), t), yaw, lerpf(float(a[4]), float(b[4]), t)]
	var l: Array = keys[keys.size() - 1]
	return [float(l[1]), float(l[2]), float(l[3]), float(l[4])]


# ------------------------------------------------------------------ vehicle stacker (storage module W, f 44-65)
## Automated vehicle store, 35 cells: two rack rows (north r -34..-25, south r -19..-10), five columns 4 m wide
## (centres f 46-62), four tiers 4.2 m apart, a rail-guided stacker crane in the aisle between them (r -25..-19).
## North column 1 is the RETURNS LIFT (vehicles back from the underpass, 6.5 m below); south column 3 tier 0 is the
## I/O station, whose roller conveyor runs south through the door bay. Each half loop the crane takes the vehicle
## that leaves at the end of the half out of its cell onto the I/O station (the conveyor runs it to the door bay,
## where the main floor's stacker path picks it up), then takes the returned vehicle of the same type off the returns
## lift and puts it away in the cell just emptied. So the store never runs down, and the loop is seamless.
const STK_COLS := [46.0, 50.0, 54.0, 58.0, 62.0]
const STK_N := -29.5
const STK_S := -14.5
const STK_AISLE := -22.0
const STK_TIER := 4.2


static func stk_half() -> Array:   # [half 0/1, h 0..1 within it, the moving cell [f, tier], the vehicle type]
	var half = 0 if PH < 0.5 else 1
	var h = fmod(PH, 0.5) / 0.5
	var cell = [58.0, 2] if half == 0 else [62.0, 1]
	var id = "a_cg_seismic_crawler" if half == 0 else "a_cg_ward_coach"
	return [half, h, cell, id]


static func stk_crane() -> Dictionary:   # mast f, carriage z, fork reach r (STK_AISLE = in), load on the forks
	var hs = stk_half()
	var h: float = hs[1]
	var cf: float = (hs[2] as Array)[0]
	var cz = 0.25 + float((hs[2] as Array)[1]) * STK_TIER
	var f = float(trk([[0.0, 54.0], [0.1, cf], [0.18, cf], [0.3, 54.0], [0.38, 54.0], [0.48, 46.0], [0.56, 46.0], [0.7, cf], [0.82, cf], [1.0, 54.0]], false, h))
	var z = float(trk([[0.0, 0.25], [0.1, cz], [0.18, cz], [0.3, 0.0], [0.38, 0.0], [0.48, 0.0], [0.56, 0.0], [0.7, cz], [0.82, cz], [1.0, 0.25]], false, h))
	var rr = float(trk([[0.0, STK_AISLE], [0.1, STK_AISLE], [0.13, STK_N], [0.15, STK_N], [0.18, STK_AISLE], [0.3, STK_AISLE], [0.33, STK_S],
		[0.35, STK_S], [0.38, STK_AISLE], [0.5, STK_AISLE], [0.53, STK_N], [0.54, STK_N], [0.56, STK_AISLE], [0.7, STK_AISLE], [0.74, STK_N],
		[0.77, STK_N], [0.8, STK_AISLE], [1.0, STK_AISLE]], true, h))
	var load = (h >= 0.14 and h < 0.34) or (h >= 0.535 and h < 0.76)
	return {"f": f, "z": z, "r": rr, "load": load, "id": hs[3]}


static func stk_lift_z() -> float:   # returns lift deck: up with a vehicle .0-.15 of each half, down empty .6-.78
	return float(trk([[0.0, -6.5], [0.15, 0.0], [0.6, 0.0], [0.78, -6.5], [1.0, -6.5]], false, stk_half()[1]))


static func stacker_full(S: Array) -> void:
	var T = _T
	var pt = M.part(S, 0.0)
	var fl = Color8(82, 84, 84)
	# floor (open round the returns lift pit), the pit
	LIB.bx(pt, T, 48.0, 65.0, -36.0, 0.0, -0.03, 0.0, LIB.rp(fl))
	LIB.bx(pt, T, 44.0, 48.0, -25.0, 0.0, -0.03, 0.0, LIB.rp(fl))
	LIB.bx(pt, T, 44.0, 48.0, -36.0, -34.0, -0.03, 0.0, LIB.rp(fl))
	LIB.bx(pt, T, 44.0, 44.4, -34.0, -25.0, -6.6, 0.0, LIB.rp(Color8(118, 120, 114)))
	LIB.bx(pt, T, 44.4, 48.0, -34.0, -33.6, -6.6, 0.0, LIB.rp(Color8(118, 120, 114)))
	LIB.bx(pt, T, 44.4, 47.6, -33.6, -25.4, -6.7, -6.6, LIB.rp(Color8(40, 42, 44)))
	G._haz(pt, T, Vector3(44.4, -25.4, 0.01), Vector3(47.6, -25.4, 0.01), 8, Vector3(0, 0, 1))
	G._haz(pt, T, Vector3(47.6, -33.6, 0.01), Vector3(47.6, -25.4, 0.01), 18, Vector3(0, 0, 1))
	var hs = stk_half()
	var half: int = hs[0]
	var h: float = hs[1]
	var mc: Array = hs[2]
	# rack frames: uprights at the column boundaries, a deck per tier
	var up = LIB.rp(Color8(70, 90, 110))
	for row in [[-34.0, -25.0], [-19.0, -10.0]]:
		for e in [44.0, 48.0, 52.0, 56.0, 60.0, 64.0]:
			for rr in [row[0], row[1]]:
				if row[0] < -30.0 and e < 47.0 and rr < -30.0:
					continue
				LIB.bx(pt, T, e - 0.15, e + 0.15, rr - 0.15, rr + 0.15, 0.0, 17.2, up)
		for e2 in [row[0], row[1]]:
			LIB.bx(pt, T, 44.0 if row[0] > -30.0 else 48.0, 64.0, e2 - 0.12, e2 + 0.12, 16.8, 17.2, LIB.rp(ORANGE))
	var ids = ["a_cg_ward_coach", "a_cg_seismic_crawler", "a_cg_ghost_runner", "a_cg_seismic_crawler", "a_cg_ward_coach", "a_cg_ghost_runner", "a_cg_ward_coach"]
	var k = 0
	for row2 in [[STK_N, 1], [STK_S, 0]]:
		var rc: float = row2[0]
		for ci in range(int(row2[1]), 5):
			var cfc: float = STK_COLS[ci]
			for tier in 4:
				var z = tier * STK_TIER
				var io = rc == STK_S and ci == 2 and tier == 0
				if not io:
					LIB.bx(pt, T, cfc - 1.9, cfc + 1.9, rc - 4.4, rc + 4.4, z, z + 0.25, LIB.rp(STEEL_D))
					G._haz(pt, T, Vector3(cfc - 1.9, rc + (4.41 if rc > -20.0 else 4.41), z + 0.12), Vector3(cfc + 1.9, rc + 4.41, z + 0.12), 8, Vector3(0, 1, 0))
				var moving = rc == STK_N and absf(cfc - float(mc[0])) < 0.1 and tier == int(mc[1])
				var other_moving = rc == STK_N and absf(cfc - (62.0 if half == 0 else 58.0)) < 0.1 and tier == (1 if half == 0 else 2)
				if io:
					k += 1
					continue
				var full = (k * 5 + tier * 3) % 7 != 0
				var id = ids[k % ids.size()]
				if moving:
					full = h < 0.14 or h >= 0.76
					id = String(hs[3])
				elif other_moving:
					full = true
					id = "a_cg_ward_coach" if half == 0 else "a_cg_seismic_crawler"
				if full:
					_veh(S, {"id": id, "f": cfc, "r": rc, "z": z + 0.25, "yaw": PI * 0.5, "pitch": 0.0})
				k += 1
	# the stacker crane: floor rail and top rail along the aisle, mast, carriage, telescopic fork deck
	LIB.bx(pt, T, 44.2, 64.8, STK_AISLE - 0.25, STK_AISLE + 0.25, 0.0, 0.18, LIB.rp(STEEL_L))
	LIB.bx(pt, T, 44.2, 64.8, STK_AISLE - 0.2, STK_AISLE + 0.2, 17.6, 17.9, LIB.rp(STEEL_L))
	var c = stk_crane()
	var cp = M.part(S, 1.5)
	var mf: float = c.f
	LIB.bx(cp, T, mf - 2.4, mf + 2.4, STK_AISLE - 1.0, STK_AISLE + 1.0, 0.18, 0.9, LIB.rp(YEL))
	for e in [mf - 2.0, mf + 2.0]:
		LIB.bx(cp, T, e - 0.3, e + 0.3, STK_AISLE - 0.35, STK_AISLE + 0.35, 0.9, 17.6, LIB.rp(YEL))
	LIB.bx(cp, T, mf - 2.4, mf + 2.4, STK_AISLE - 0.5, STK_AISLE + 0.5, 17.0, 17.6, LIB.rp(YEL))
	var cz: float = c.z
	LIB.bx(cp, T, mf - 2.0, mf + 2.0, STK_AISLE - 1.4, STK_AISLE + 1.4, cz - 0.1, cz + 0.25, LIB.rp(Color8(60, 66, 66)))
	LIB.bx(cp, T, mf + 1.4, mf + 2.0, STK_AISLE + 0.6, STK_AISLE + 1.4, cz + 0.25, cz + 2.2, LIB.rp(Color8(60, 66, 66)))   # cab
	var fr: float = c.r
	var r0 = minf(fr - 4.2, STK_AISLE - 1.4)
	var r1 = maxf(fr + 4.2, STK_AISLE + 1.4)
	if absf(fr - STK_AISLE) > 0.2 or bool(c.load):
		LIB.bx(cp, T, mf - 1.6, mf + 1.6, maxf(r0, fr - 4.2), minf(r1, fr + 4.2), cz + 0.25, cz + 0.4, LIB.rp(STEEL_L))
	if bool(c.load):
		_veh(S, {"id": String(c.id), "f": mf, "r": fr, "z": cz + 0.4, "yaw": PI * 0.5, "pitch": 0.0})
	# the returns lift and its vehicle (below the floor while it comes up)
	var lz = stk_lift_z()
	LIB.bx(cp, T, 44.5, 47.5, -33.5, -25.5, lz - 0.3, lz, LIB.rp(Color8(96, 100, 104)))
	if h < 0.535:
		_veh(S, {"id": String(hs[3]), "f": 46.0, "r": STK_N, "z": lz, "yaw": PI * 0.5, "pitch": 0.0})
	# I/O station and roller conveyor (flush) south through the door bay
	LIB.bx(pt, T, 52.2, 55.8, -19.0, -1.0, -0.02, 0.01, LIB.rp(Color8(60, 64, 66)))
	var rq = -18.6
	while rq < -1.2:
		M.dline(pt, T, Vector3(52.3, rq, 0.02), Vector3(55.7, rq, 0.02), Color8(150, 152, 150), Vector3(0, 0, 1))
		rq += 0.6
	if h >= 0.34:   # on the conveyor: station .34-.40, runs to the door bay .40-.60, waits to drive out
		var vr = lerpf(STK_S, BAY_R0, ss2(0.4, 0.6, h))
		_veh(S, {"id": String(hs[3]), "f": 54.0, "r": vr, "z": 0.0, "yaw": PI * 0.5, "pitch": 0.0})
	# the vehicle that left at the start of this half (main floor stacker path), while still in the room
	for v in vehicles():
		if float(v.r) < 0.6 and float(v.r) > -12.0 and absf(float(v.f) - 54.0) < 3.0:
			_veh(S, v)
	LIB.bx(pt, T, 46.2, 47.6, -8.6, -7.6, 0.0, 1.2, LIB.rp(Color8(80, 88, 96)))   # stacker control console
	wfig(S, 47.0, -6.4, 2, "act_0" if h > 0.3 and h < 0.4 else "idle")
	_T = T


const BAY_R0 := -5.0


# ------------------------------------------------------------------ weapons lift room (f 16-38, r -18..0)
## Shelving on three walls, a pick station (two slots) by the robot cart's pick spot, the shared weapons lift.
## The lift runs both ways: it takes up what the cart loaded and brings back what the air floors return (unspent
## loads). The small SERVICE STACKER (a mast robot) unloads the returns into storage cells A and B, later moves those
## cells' loads to the pick slots as the cart empties them, and goes back to its charging dock in the west wall
## between jobs. Cells A and B are empty at PH 0, so the loop closes.
const WPN_A := Vector3(21.8, -16.7, 1.55)
const WPN_B := Vector3(24.0, -16.7, 2.75)
const WPN_SLOT_W := Vector2(31.0, -16.2)
const WPN_SLOT_P := Vector2(33.8, -16.2)
const WPN_DOCK := Vector2(17.4, -6.5)


static func wpn_lift_z() -> float:   # up .58-.74, at the floor above .74-.8 (loads swapped for returns), down .8-.96
	return float(trk([[0.0, 0.0], [0.58, 0.0], [0.74, 16.6], [0.8, 16.6], [0.96, 0.0], [1.0, 0.0]], false, PH))


static func wpn_cart() -> Array:   # [f, r, yaw, load] the robot cart: wrack run .22-.38, pod run .4-.56, home .56-.18
	var home = Vector2(31.0, -11.5)
	var pick = Vector2(31.0, -13.5)
	var k = keyed([[0.0, home.x, home.y, -PI * 0.5, 0.0], [0.16, home.x, home.y, -PI * 0.5, 0.0], [0.18, pick.x, pick.y, -PI * 0.5, 0.0],
		[0.22, pick.x, pick.y, -PI * 0.5, 0.0], [0.25, 29.0, -5.0, 1.8, 0.0], [0.3, 23.2, -4.0, 2.97, 0.0], [0.34, 29.0, -5.0, -0.17, 0.0],
		[0.38, pick.x, pick.y, -1.34, 0.0], [0.4, pick.x, pick.y, -1.34, 0.0], [0.44, 29.0, -6.5, 1.85, 0.0], [0.48, 25.6, -7.0, 3.0, 0.0],
		[0.52, 29.0, -6.5, -0.15, 0.0], [0.56, home.x, home.y, -1.13, 0.0], [1.0, home.x, home.y, -PI * 0.5, 0.0]])
	var load = ""
	if PH >= 0.22 and PH < 0.3:
		load = "wrack"
	elif PH >= 0.4 and PH < 0.48:
		load = "pod"
	return [k[0], k[1], k[2], load]


static func wpn_robot() -> Array:   # [f, r, yaw, fork z, load] the service stacker
	var d = WPN_DOCK
	var kk = keyed([[0.0, d.x, d.y, PI, 0.3], [0.01, d.x, d.y, PI, 0.3], [0.03, 21.0, -4.0, 0.0, 0.3], [0.05, 21.0, -4.0, 0.0, 0.3],
		[0.07, 21.8, -6.0, -PI * 0.5, 0.3], [0.09, 21.8, -14.3, -PI * 0.5, WPN_A.z], [0.1, 21.8, -14.3, -PI * 0.5, WPN_A.z],
		[0.12, 23.4, -7.0, 0.0, 0.3], [0.15, 23.4, -7.0, 0.0, 0.3], [0.18, 24.0, -14.3, -PI * 0.5, WPN_B.z], [0.2, 24.0, -14.3, -PI * 0.5, WPN_B.z],
		[0.215, 19.3, -12.5, PI * 0.5, 0.3], [0.235, 19.3, -8.0, PI * 0.5, 0.3], [0.26, d.x, d.y, PI, 0.3], [0.44, d.x, d.y, PI, 0.3],
		[0.445, 19.3, -8.0, -PI * 0.5, 0.3], [0.452, 19.3, -12.5, -PI * 0.5, 0.3], [0.46, 21.8, -14.3, -PI * 0.5, WPN_A.z], [0.47, 21.8, -14.3, -PI * 0.5, WPN_A.z], [0.5, 31.0, -13.9, -PI * 0.5, 0.35], [0.52, 31.0, -13.9, -PI * 0.5, 0.35],
		[0.56, 24.0, -14.3, -PI * 0.5, WPN_B.z], [0.58, 24.0, -14.3, -PI * 0.5, WPN_B.z], [0.64, 33.8, -13.9, -PI * 0.5, 0.35], [0.66, 33.8, -13.9, -PI * 0.5, 0.35],
		[0.68, 19.3, -12.5, PI * 0.5, 0.3], [0.71, 19.3, -8.0, PI * 0.5, 0.3], [0.74, d.x, d.y, PI, 0.3], [1.0, d.x, d.y, PI, 0.3]])
	var load = ""
	if PH >= 0.05 and PH < 0.1:
		load = "wrack"
	elif PH >= 0.15 and PH < 0.2:
		load = "pod"
	elif PH >= 0.47 and PH < 0.52:
		load = "wrack"
	elif PH >= 0.58 and PH < 0.66:
		load = "pod"
	return [kk[0], kk[1], kk[2], kk[3], load]


static func weapons_full(S: Array) -> void:
	var pt = M.part(S, 0.0)
	var T = _T
	LIB.bx(pt, T, 16.0, 38.0, -18.0, 0.0, -0.03, 0.0, LIB.rp(Color8(84, 86, 84)))
	# the shared shaft: guide columns full height, shaft head (the floor above), the deck
	for c in [Vector2(20.4, -9.4), Vector2(27.6, -9.4), Vector2(20.4, -0.6), Vector2(27.6, -0.6)]:
		LIB.bx(pt, T, c.x - 0.3, c.x + 0.3, c.y - 0.3, c.y + 0.3, 0.0, 16.0, LIB.rp(Color8(40, 40, 38)))
		LIB.bx(pt, T, c.x - 0.31, c.x + 0.31, c.y - 0.31, c.y + 0.31, 6.0, 6.5, LIB.rp(YEL))
	LIB.bx(pt, T, 20.0, 28.0, -9.8, -0.2, 16.0, 17.4, LIB.rp(Color8(60, 58, 54)))
	var lz = wpn_lift_z()
	var dk = M.part(S, 1.0)
	LIB.bx(dk, T, 20.8, 27.2, -9.0, -1.0, lz - 0.35, lz, LIB.rp(STEEL_D))
	G._haz(dk, T, Vector3(20.8, -1.0, lz - 0.15), Vector3(27.2, -1.0, lz - 0.15), 18, Vector3(0, 1, 0))
	G._haz(dk, T, Vector3(27.2, -9.0, lz - 0.15), Vector3(27.2, -1.0, lz - 0.15), 22, Vector3(1, 0, 0))
	var Sl: Array = []
	var TL = M.sub(T, Vector3(0, 0, lz))
	if PH >= 0.3 and PH < 0.8:
		G.munition(Sl, TL, 23.2, -4.0, 0.0, "wrack")
	if PH >= 0.48 and PH < 0.8:
		G.munition(Sl, TL, 25.6, -7.0, 0.0, "pod")
	if PH >= 0.8 or PH < 0.04:   # returns riding down / waiting on the deck
		G.munition(Sl, TL, 23.2, -4.0, 0.0, "brack")
	if PH >= 0.8 or PH < 0.14:
		G.munition(Sl, TL, 25.6, -7.0, 0.0, "pod")
	for p in Sl:
		if p.has("draw"):
			continue
		var nf: Array = []
		for fc in p.f:
			var ok := true
			for q: Vector3 in fc.w:
				if q.z > 16.0:
					ok = false
					break
			if ok:
				nf.append(fc)
		p.f = nf
	M.merge(S, Sl, 1.0)
	# shelving: west wall (f 16.2-18.4, r -17..-9), north wall (f 18.4-28.6), east wall (f 35.6-37.8, r -14..-2):
	# three levels of munitions, uprights and orange beams
	var kinds = ["wrack", "brack", "pod", "belt", "nose_s", "cm", "nose_b", "nose_j"]
	var shelves = [[16.2, 18.4, -17.0, -9.0, true], [18.4, 28.6, -17.8, -15.6, false], [35.6, 37.8, -14.0, -2.0, true]]
	var n = 0
	for sh in shelves:
		var f0: float = sh[0]
		var f1: float = sh[1]
		var r0: float = sh[2]
		var r1: float = sh[3]
		var along_r: bool = sh[4]
		for lv in 3:
			var z = 0.25 + lv * 1.2
			LIB.bx(pt, T, f0, f1, r0, r1, z - 0.08, z, LIB.rp(ORANGE))
		for e in (range(int(r0), int(r1) + 1, 2) if along_r else range(int(f0), int(f1) + 1, 2)):
			for side in ([f0, f1] if along_r else [r0, r1]):
				if along_r:
					LIB.bx(pt, T, side - 0.06, side + 0.06, float(e) - 0.06, float(e) + 0.06, 0.0, 3.9, LIB.rp(Color8(70, 90, 110)))
				else:
					LIB.bx(pt, T, float(e) - 0.06, float(e) + 0.06, side - 0.06, side + 0.06, 0.0, 3.9, LIB.rp(Color8(70, 90, 110)))
		var cnt = int(((r1 - r0) if along_r else (f1 - f0)) / 1.9)
		for lv2 in 3:
			for i in cnt:
				var c2 = (r0 + 0.95 + i * 1.9) if along_r else (f0 + 0.95 + i * 1.9)
				var pos = Vector2((f0 + f1) * 0.5, c2) if along_r else Vector2(c2, (r0 + r1) * 0.5)
				var zz = 0.25 + lv2 * 1.2
				# cells A and B (north row) are the robot's working cells
				var is_a = not along_r and absf(pos.x - WPN_A.x) < 0.96 and absf(zz - WPN_A.z) < 0.4
				var is_b = not along_r and absf(pos.x - WPN_B.x) < 0.96 and absf(zz - WPN_B.z) < 0.4
				if is_a or is_b:
					continue
				if (n * 7) % 9 != 4:
					G.munition(S, M.sub(T, Vector3(0, 0, 0), 0.0), pos.x, pos.y, zz, kinds[n % kinds.size()])
				n += 1
	if PH >= 0.1 and PH < 0.47:
		G.munition(S, T, WPN_A.x, WPN_A.y, WPN_A.z, "brack")
	if PH >= 0.2 and PH < 0.58:
		G.munition(S, T, WPN_B.x, WPN_B.y, WPN_B.z, "pod")
	# pick station: two slots; the cart takes from them, the service stacker refills them
	LIB.bx(pt, T, 29.4, 35.2, -17.4, -15.0, 0.0, 0.35, LIB.rp(Color8(90, 100, 110)))
	if PH < 0.18 or PH >= 0.52:
		G.munition(S, T, WPN_SLOT_W.x, WPN_SLOT_W.y, 0.35, "brack" if PH >= 0.52 else "wrack")
	if PH < 0.36 or PH >= 0.66:
		G.munition(S, T, WPN_SLOT_P.x, WPN_SLOT_P.y, 0.35, "pod")
	if PH >= 0.18 and PH < 0.22:
		var q1 = WPN_SLOT_W.lerp(Vector2(31.0, -13.5), (PH - 0.18) / 0.04)
		G.munition(S, T, q1.x, q1.y, 0.5, "wrack")
	if PH >= 0.36 and PH < 0.4:
		var q2 = WPN_SLOT_P.lerp(Vector2(31.0, -13.5), (PH - 0.36) / 0.04)
		G.munition(S, T, q2.x, q2.y, 0.5, "pod")
	# the robot cart
	var cw = wpn_cart()
	V6.amr(S, T, float(cw[0]), float(cw[1]), float(cw[2]), String(cw[3]))
	_T = T
	# the service stacker: 1.6 x 1.0 m base, 4 m mast, forks; in-wall charging dock (west wall, r -7.8..-5.2)
	LIB.bx(pt, T, 15.3, 16.1, -7.9, -5.1, 0.0, 2.6, LIB.rp(Color8(60, 66, 70)))
	var charging = PH < 0.01 or (PH >= 0.26 and PH < 0.44) or PH >= 0.74
	LIB.bx(pt, T, 16.1, 16.2, -7.0, -6.0, 0.3, 0.8, LIB.rp(Color8(70, 230, 110) if charging else Color8(60, 80, 70)))
	LIB.bx(pt, T, 16.1, 16.2, -7.6, -5.4, 2.1, 2.4, LIB.rp(Color8(40, 120, 160)))
	var rb = wpn_robot()
	var Tr = M.sub(T, Vector3(float(rb[0]), float(rb[1]), 0.0), float(rb[2]))
	var rp = M.part(S, 1.2)
	LIB.bx(rp, Tr, -0.8, 0.8, -0.5, 0.5, 0.1, 0.55, LIB.rp(Color8(214, 178, 60)))
	LIB.bx(rp, Tr, -0.75, -0.45, -0.4, 0.4, 0.55, 4.0, LIB.rp(Color8(60, 64, 66)))
	LIB.bx(rp, Tr, 0.0, 1.3, -0.35, -0.25, float(rb[3]) - 0.05, float(rb[3]) + 0.05, LIB.rp(STEEL_L))
	LIB.bx(rp, Tr, 0.0, 1.3, 0.25, 0.35, float(rb[3]) - 0.05, float(rb[3]) + 0.05, LIB.rp(STEEL_L))
	LIB.bx(rp, Tr, -0.3, 0.05, -0.45, 0.45, float(rb[3]) - 0.1, float(rb[3]) + 0.9, LIB.rp(Color8(60, 64, 66)))
	LIB.cylz(rp, Tr, -0.6, 0.0, 4.0, 4.2, 0.1, LIB.rp(Color8(246, 178, 60) if not charging else Color8(70, 230, 110)), 6)
	if String(rb[4]) != "":
		G.munition(S, Tr, 0.75, 0.0, float(rb[3]) + 0.05, String(rb[4]))
	wfig(S, 29.0, -3.0, 1, "act_0" if PH > 0.56 and PH < 0.6 else "idle")
	LIB.bx(pt, T, 28.6, 29.4, -2.0, -1.4, 0.0, 1.2, LIB.rp(Color8(80, 88, 96)))
	_T = T


# ------------------------------------------------------------------ hall details in open spaces (pass 3b)
static func details(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T = _T
	var fence = func(r: Array, gate_f: float) -> void:
		var f = r[0]
		while f <= r[1] + 0.01:
			for rr in [r[2], r[3]]:
				LIB.bx(pt, T, f - 0.05, f + 0.05, rr - 0.05, rr + 0.05, 0.0, 2.2, LIB.rp(Color8(150, 152, 150)))
			f += 2.0
		for rr2 in [r[2], r[3]]:
			LIB.bx(pt, T, r[0], r[1], rr2 - 0.03, rr2 + 0.03, 2.1, 2.2, LIB.rp(Color8(150, 152, 150)))
			M.dpoly(pt, T, [Vector3(r[0], rr2, 0.1), Vector3(r[1], rr2, 0.1), Vector3(r[1], rr2, 2.1), Vector3(r[0], rr2, 2.1)], Color(0.6, 0.62, 0.6, 0.25), Vector3(0, 1 if rr2 > r[2] else -1, 0))
		for ff in [r[0], r[1]]:
			LIB.bx(pt, T, ff - 0.05, ff + 0.05, r[2], r[3], 2.1, 2.2, LIB.rp(Color8(150, 152, 150)))
		LIB.bx(pt, T, gate_f - 1.0, gate_f + 1.0, r[3] - 0.08, r[3] + 0.08, 0.0, 2.2, LIB.rp(YEL))
	# power substation (N ramp line, f 172-190): transformers, switchgear, cable trays up to the wall
	var ps = item("power substation")
	fence.call(ps, 181.0)
	for k in 3:
		var f0 = 173.5 + k * 5.5
		LIB.bx(pt, T, f0, f0 + 3.6, 13.0, 16.6, 0.0, 2.6, LIB.rp(Color8(96, 104, 92)))
		for g in 5:
			LIB.bx(pt, T, f0 + 0.3 + g * 0.65, f0 + 0.5 + g * 0.65, 16.6, 16.9, 0.3, 2.3, LIB.rp(Color8(70, 76, 70)))   # cooling fins
		for b in 3:
			LIB.cylz(pt, T, f0 + 0.8 + b * 1.0, 14.8, 2.6, 3.4, 0.14, LIB.rp(Color8(200, 190, 170)), 8)   # bushings
		G._haz(pt, T, Vector3(f0, 16.61, 1.3), Vector3(f0 + 3.6, 16.61, 1.3), 8, Vector3(0, 1, 0))
	LIB.bx(pt, T, 173.0, 189.0, 17.2, 18.2, 0.0, 2.0, LIB.rp(Color8(110, 116, 120)))   # switchgear line-up
	for g2 in 8:
		LIB.bx(pt, T, 173.6 + g2 * 1.95, 174.6 + g2 * 1.95, 18.21, 18.25, 1.2, 1.6, LIB.rp(Color8(70, 200, 120) if g2 % 3 else Color8(230, 170, 60)))
	LIB.bx(pt, T, 180.0, 181.0, 12.2, 12.8, 0.0, 6.5, LIB.rp(Color8(80, 84, 86)))   # cable riser to the wall tray
	mark(24, 181.0 / 4.0, 15.0 / 4.0, 3.5, "POWER SUBSTATION - COIL AND LIFT SUPPLY - FENCED")
	service_point(S)
	_T = T


## The vehicle service point (island ramp line, f 142-165, r 53.5-60): two working bays, modelled on real heavy
## vehicle shops and e-bus depots (owner 2026-12-11: "more functional detail, better designed").
## LIFT BAY (f 143-152.6): four wireless MOBILE COLUMN LIFTS (yellow columns with wheel forks, synchronised, one
## touch-screen master console) raise a ward coach 1.7 m (.06-.16) and lower it (.84-.94); while it is up a WHEEL
## DOLLY rolls to the front-left wheel and a technician works under the vehicle with a work light; an overhead SERVICE
## BOOM carries four HOSE REEL drops (air, oil, coolant, grease) - one hose is pulled down to the vehicle; an oil drain
## caddy sits under the sump; a heavy TYRE CHANGER and WHEEL BALANCER (wheel spinning) stand at the bay's west end.
## CHARGE + INSPECTION BAY (f 154.6-164.6): a ghost runner with roof contact rails under an INVERTED PANTOGRAPH
## (top-down, as Schunk SLS 201 / ABB panto-down: a cantilever mast, the scissor head comes down onto the roof rails,
## .08-.16, lifts .82-.9), charger power cabinet with status screen; a rail-mounted INSPECTION ARCH (camera heads
## round the arch, light bars, tyre scanners low each side - a moving version of a drive-through underbody/tyre/body
## scanner) runs over the parked vehicle and back while the pantograph is up (.9-1.08), over an in-floor underbody
## camera strip. Between the bays: a FLUID ISLAND (dispensers, waste-oil tank, spill kit). Bay outlines, wheel stops,
## drains, bollards at both bay mouths.
static func service_point(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T = _T
	var sv = item("vehicle service point")
	var yel = Color8(222, 178, 52)
	LIB.bx(pt, T, sv[0], sv[1], sv[2], sv[3], -0.02, 0.012, LIB.rp(Color8(118, 124, 126)))   # epoxy bay floor
	for e in [sv[2] + 0.12, sv[3] - 0.12]:
		M.dline(pt, T, Vector3(sv[0], e, 0.02), Vector3(sv[1], e, 0.02), yel, Vector3(0, 0, 1))
	for bf in [143.0, 152.6, 154.4, 164.8]:
		M.dline(pt, T, Vector3(bf, sv[2] + 0.12, 0.02), Vector3(bf, sv[3] - 0.12, 0.02), yel, Vector3(0, 0, 1))
	for bl in [Vector2(142.5, 54.0), Vector2(142.5, 59.5), Vector2(164.9, 54.0), Vector2(164.9, 59.5)]:   # bollards
		LIB.cylz(pt, T, bl.x, bl.y, 0.0, 1.1, 0.14, LIB.rp(yel), 8)
		LIB.cylz(pt, T, bl.x, bl.y, 0.7, 0.85, 0.145, LIB.rp(Color8(36, 36, 34)), 8)
	# ---------------- LIFT BAY
	var lz = float(trk([[0.0, 0.0], [0.06, 0.0], [0.16, 1.7], [0.84, 1.7], [0.94, 0.0], [1.0, 0.0]], false, PH))
	var vf = 148.0
	var vr = 56.75
	_veh(S, {"id": "a_cg_ward_coach", "f": vf, "r": vr, "z": lz, "yaw": 0.0, "pitch": 0.0})
	_T = T
	var cp = M.part(S, 1.3)
	for c in [Vector2(vf - 2.6, vr - 2.05), Vector2(vf + 2.6, vr - 2.05), Vector2(vf - 2.6, vr + 2.05), Vector2(vf + 2.6, vr + 2.05)]:
		var sg = 1.0 if c.y > vr else -1.0
		LIB.bx(cp, T, c.x - 0.45, c.x + 0.45, c.y - 0.35, c.y + 0.35, 0.0, 0.12, LIB.rp(Color8(60, 64, 66)))   # base + castors
		LIB.bx(cp, T, c.x - 0.3, c.x + 0.3, c.y + sg * 0.05 - 0.22, c.y + sg * 0.05 + 0.22, 0.12, 3.6, LIB.rp(yel))   # column
		LIB.bx(cp, T, c.x - 0.32, c.x + 0.32, c.y - 0.24, c.y + 0.24, 3.6, 3.75, LIB.rp(Color8(36, 36, 34)))
		LIB.bx(cp, T, c.x - 0.35, c.x + 0.35, c.y - sg * 0.55 - 0.25, c.y + 0.25, lz + 0.25, lz + 0.55, LIB.rp(Color8(60, 64, 66)))   # carriage + forks
		LIB.bx(cp, T, c.x - 0.12, c.x + 0.12, c.y + sg * 0.23, c.y + sg * 0.27, 2.6, 2.9, LIB.rp(Color8(70, 230, 110) if lz > 1.6 else Color8(240, 160, 50)))   # lock lamp
	LIB.bx(pt, T, 151.7, 152.4, 54.0, 54.9, 0.0, 1.4, LIB.rp(Color8(60, 64, 66)))   # master console
	LIB.bx(pt, T, 151.68, 151.7, 54.1, 54.8, 0.9, 1.3, LIB.rp(SCREEN))
	# overhead service boom with four hose reels; the air hose dropped to the vehicle while it is up
	LIB.bx(pt, T, 143.3, 143.7, 59.3, 59.7, 0.0, 5.0, LIB.rp(Color8(70, 76, 84)))
	LIB.bx(pt, T, 143.3, 152.0, 59.3, 59.7, 4.7, 5.0, LIB.rp(Color8(70, 76, 84)))
	var hc = [Color8(60, 120, 200), Color8(200, 160, 40), Color8(60, 170, 90), Color8(200, 70, 50)]
	for i in 4:
		var hf = 145.0 + i * 1.8
		LIB.cylf(pt, T, hf - 0.25, hf + 0.25, 0.4, 4.45, LIB.rp(hc[i]), 10, {}, -1.0, 59.5)
		var drop = 4.0 if i > 0 else lerpf(4.0, lz + 2.6, ss2(0.18, 0.24, PH) - ss2(0.76, 0.82, PH))
		M.dline(pt, T, Vector3(hf, 59.4, 4.25), Vector3(hf, 59.4, drop), hc[i])
		LIB.bx(pt, T, hf - 0.08, hf + 0.08, 59.32, 59.48, drop - 0.2, drop, LIB.rp(Color8(36, 36, 34)))
	# oil drain caddy under the sump, wheel dolly at the front-left wheel, technician with a work light underneath
	LIB.bx(pt, T, vf + 0.4, vf + 1.4, vr - 0.5, vr + 0.5, 0.0, 0.9, LIB.rp(Color8(176, 52, 40)))
	LIB.cylz(pt, T, vf + 0.9, vr, 0.9, 1.0, 0.45, LIB.rp(Color8(60, 64, 66)), 10)
	var dol = lerpf(152.3, vf + 2.6, ss2(0.2, 0.28, PH) - ss2(0.72, 0.8, PH))
	LIB.bx(pt, T, dol - 0.6, dol + 0.6, 53.65, 54.45, 0.0, 0.35, LIB.rp(Color8(200, 70, 50)))
	LIB.bx(pt, T, dol - 0.1, dol + 0.1, 53.7, 53.85, 0.35, 1.3, LIB.rp(Color8(60, 64, 66)))
	if lz > 1.0:
		wfig(S, vf - 1.2, vr + 0.4, 2, "act_0" if int(PH * 48.0) % 6 < 3 else "idle")
		LIB.bx(pt, T, vf - 0.4, vf - 0.2, vr - 0.1, vr + 0.1, 0.0, 1.0, LIB.rp(Color8(60, 64, 66)))
		LIB.cylz(pt, T, vf - 0.3, vr, 1.0, 1.15, 0.12, LIB.rp(Color8(255, 236, 190)), 6)
	wfig(S, 151.2, 55.6, 1, "act_0" if PH > 0.05 and PH < 0.16 else "idle")
	# tyre changer + wheel balancer at the west end (between the tool wall and the lift columns)
	LIB.bx(pt, T, 143.2, 144.2, 54.0, 55.0, 0.0, 0.9, LIB.rp(Color8(176, 52, 40)))
	LIB.cylf(pt, T, 143.4, 143.9, 0.55, 1.4, LIB.rp(Color8(36, 36, 34)), 12, {}, -1.0, 54.5)
	LIB.bx(pt, T, 143.2, 144.2, 57.9, 58.8, 0.0, 1.0, LIB.rp(Color8(60, 120, 200)))
	var spin = int(PH * 192.0) % 4
	LIB.cylf(pt, T, 143.35, 143.85, 0.5, 1.45, LIB.rp(Color8(36, 36, 34) if spin % 2 == 0 else Color8(48, 48, 46)), 12, {}, -1.0, 58.35)
	# tool wall
	LIB.bx(pt, T, 142.2, 142.9, 54.0, 59.8, 0.0, 2.2, LIB.rp(Color8(176, 52, 40)))
	for d in 5:
		M.dline(pt, T, Vector3(142.91, 54.2 + d * 1.1, 0.2), Vector3(142.91, 54.2 + d * 1.1, 2.1), Color8(110, 30, 26), Vector3(1, 0, 0))
	LIB.bx(pt, T, 142.2, 142.9, 54.0, 59.8, 2.2, 3.2, LIB.rp(Color8(120, 124, 120)))
	# ---------------- FLUID ISLAND (between the bays)
	LIB.bx(pt, T, 152.8, 154.2, 54.0, 59.6, 0.0, 0.2, LIB.rp(Color8(60, 64, 66)))
	for i2 in 3:
		LIB.bx(pt, T, 153.0, 154.0, 54.3 + i2 * 1.3, 55.3 + i2 * 1.3, 0.2, 1.7, LIB.rp(hc[i2 + 1]))
		LIB.bx(pt, T, 152.98, 153.0, 54.5 + i2 * 1.3, 55.1 + i2 * 1.3, 1.1, 1.5, LIB.rp(SCREEN))
	LIB.cylz(pt, T, 153.5, 58.9, 0.2, 1.5, 0.5, LIB.rp(Color8(90, 96, 100)), 10)   # waste-oil tank
	LIB.bx(pt, T, 152.9, 153.4, 59.6, 59.9, 0.0, 0.9, LIB.rp(Color8(240, 200, 40)))   # spill kit
	# ---------------- CHARGE + INSPECTION BAY
	var gf = 159.6
	_veh(S, {"id": "a_cg_ghost_runner", "f": gf, "r": vr, "z": 0.0, "yaw": 0.0, "pitch": 0.0})
	_T = T
	var rp2 = M.part(S, 1.4)
	for rs in [-0.5, 0.5]:   # roof contact rails on the vehicle
		LIB.bx(rp2, T, gf - 1.4, gf + 1.4, vr + rs - 0.05, vr + rs + 0.05, 2.75, 2.85, LIB.rp(Color8(200, 170, 110)))
	# in-floor underbody camera strip and the arch rails
	LIB.bx(pt, T, 155.0, 164.2, vr - 0.25, vr + 0.25, 0.0, 0.03, LIB.rp(Color8(30, 34, 38)))
	var k = 0.0
	while k < 9.0:
		LIB.bx(pt, T, 155.2 + k, 155.4 + k, vr - 0.1, vr + 0.1, 0.03, 0.05, LIB.rp(Color8(80, 200, 255)))
		k += 1.0
	for rr in [54.1, 59.4]:
		LIB.bx(pt, T, 154.8, 164.4, rr - 0.1, rr + 0.1, 0.0, 0.08, LIB.rp(STEEL_L))
	# the inspection arch: parked at the bay's west end; runs over the vehicle and back while the pantograph is up
	var af = float(trk([[0.08, 155.4], [0.9, 155.4], [0.99, 164.0], [1.08, 155.4]], false, PH))
	var ap = M.part(S, 2.1)
	for rr2 in [54.1, 59.4]:
		LIB.bx(ap, T, af - 0.5, af + 0.5, rr2 - 0.25, rr2 + 0.25, 0.08, 0.5, LIB.rp(Color8(60, 64, 66)))   # rail truck
		LIB.bx(ap, T, af - 0.18, af + 0.18, rr2 - 0.18, rr2 + 0.18, 0.5, 4.0, LIB.rp(Color8(214, 216, 208)))
		for z in [0.4, 1.4, 2.4, 3.4]:   # camera heads and light bars
			LIB.bx(ap, T, af - 0.12, af + 0.12, rr2 - signf(rr2 - vr) * 0.3 - 0.08, rr2 - signf(rr2 - vr) * 0.3 + 0.08, z, z + 0.2, LIB.rp(Color8(36, 40, 44)))
			LIB.bx(ap, T, af + 0.19, af + 0.21, rr2 - 0.14, rr2 + 0.14, z - 0.3, z + 0.3, LIB.rp(Color8(230, 240, 255)))
		LIB.bx(ap, T, af - 0.3, af + 0.3, rr2 - signf(rr2 - vr) * 0.6 - 0.2, rr2 - signf(rr2 - vr) * 0.6 + 0.2, 0.1, 0.6, LIB.rp(Color8(36, 40, 44)))   # tyre scanner
	LIB.bx(ap, T, af - 0.2, af + 0.2, 53.9, 59.6, 4.0, 4.4, LIB.rp(Color8(214, 216, 208)))
	for q in 5:
		LIB.bx(ap, T, af - 0.1, af + 0.1, 55.0 + q * 0.9, 55.2 + q * 0.9, 3.8, 4.0, LIB.rp(Color8(36, 40, 44)))
	M.dline(ap, T, Vector3(af - 0.21, 54.2, 3.95), Vector3(af - 0.21, 59.3, 3.95), Color8(80, 200, 255), Vector3(-1, 0, 0))
	# inverted pantograph: cantilever mast at the bay mouth, the scissor head down onto the roof rails
	var mp = M.part(S, 2.2)
	LIB.bx(mp, T, gf - 0.3, gf + 0.3, 59.7, 60.0, 0.0, 6.3, LIB.rp(Color8(80, 84, 86)))   # mast at the bay edge
	LIB.bx(mp, T, gf - 0.25, gf + 0.25, vr - 0.3, 60.0, 6.0, 6.3, LIB.rp(Color8(80, 84, 86)))   # cantilever
	LIB.bx(mp, T, gf - 0.7, gf + 0.7, vr - 0.5, vr + 0.5, 5.6, 6.0, LIB.rp(Color8(60, 64, 66)))
	var hz = float(trk([[0.0, 4.6], [0.08, 4.6], [0.16, 2.9], [0.82, 2.9], [0.9, 4.6], [1.0, 4.6]], false, PH))
	for sx in [-1.0, 1.0]:
		LIB.rod(mp, T, Vector3(gf + sx * 0.5, vr, 5.6), Vector3(gf - sx * 0.5, vr, hz + 0.15), 0.05, LIB.rp(Color8(60, 64, 66)), 4)
	LIB.bx(mp, T, gf - 1.0, gf + 1.0, vr - 0.65, vr + 0.65, hz, hz + 0.15, LIB.rp(Color8(200, 170, 110)))   # contact head
	var charging = PH >= 0.16 and PH < 0.82
	LIB.bx(mp, T, gf - 0.15, gf + 0.15, vr - 0.68, vr - 0.66, hz + 0.02, hz + 0.13, LIB.rp(Color8(70, 230, 110) if charging and int(PH * 48.0) % 4 < 2 else Color8(240, 160, 50)))
	# charger power cabinet (beside the mast), cable trench to the mast
	LIB.bx(pt, T, 163.4, 164.2, 59.0, 59.9, 0.0, 2.1, LIB.rp(Color8(96, 104, 110)))
	LIB.bx(pt, T, 163.38, 163.4, 59.1, 59.8, 1.2, 1.8, LIB.rp(Color8(70, 200, 230) if charging else Color8(40, 60, 70)))
	wfig(S, 157.0, 59.3, 3, "act_0" if int(PH * 48.0) % 10 < 5 else "idle")
	mark(26, 153.4 / 4.0, 57.0 / 4.0, 6.5, "VEHICLE SERVICE POINT - LIFT BAY (4 MOBILE COLUMN LIFTS, HOSE REELS, WHEEL DOLLY, TYRE CHANGER, BALANCER) | FLUID ISLAND | CHARGE + INSPECTION BAY (INVERTED PANTOGRAPH, ROLLING SCAN ARCH)")
