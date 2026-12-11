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
		tubes.append({"kind": "pit", "rect": tiles(item(nm)), "depth": 6.6, "build": _ramp.bind(nm), "cross": _ramp_cross.bind(nm)})
	tubes.append({"kind": "pit", "rect": tiles(item("terminal lift")), "depth": 6.0, "cross": _terminal_lift})
	var wr = tiles(item("weapons lift room"))
	tubes.append({"kind": "room", "axis": "n", "rect": wr, "gate": [5, 7], "hd": 4.5, "build": _weapons_room})
	var sm = tiles(item("storage module"))
	tubes.append({"kind": "room", "axis": "n", "rect": [sm[0], (sm[0] + sm[1]) * 0.5, sm[2], 0.0], "gate": [12, 15], "hd": 6.0, "build": _stacker})
	tubes.append({"kind": "room", "axis": "n", "rect": [(sm[0] + sm[1]) * 0.5, sm[1], sm[2], 0.0], "gate": [17, 20], "hd": 6.0, "build": _highbay})
	# hangar door bay: the wall is cut low here and the vestibule is drawn laid open in the hall layer (turntable)
	tubes.append({"kind": "room", "axis": "n", "rect": [31.5, 36.5, -6.0, 0.0], "gate": [31, 37], "hd": 0.05})
	for q in [[A1, [7, 10]], [A2, [19, 21]], [BY, [27, 29]]]:
		tubes.append({"kind": "room", "axis": "w", "rect": [-6.0, 0.0, float(q[1][0]), float(q[1][1])], "gate": q[1], "hd": 7.0,
			"build": _link.bind(float(q[0]))})
	return {
		"name": "LOG-05 MAGLEV TERMINAL FLOOR", "file": "floor_maglev", "frames": 48, "key": 14,
		"hall_tiles": [48, 29], "canvas_w": 3160, "canvas_h": 1760, "org": [1180, 420],
		"sub": "48 X 29 TILES (192 X 116 M) - THIS FLOOR PANS - 4 M TILE - SOLDIER 18 PX - WIREFRAME V7.1 - PASS 2",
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
		"swap_in": make_path([Vector3(rn[1] + 2.0, eI, -RAMP_D), Vector3(ri[1], eI, -RAMP_D), Vector3(ri[0], eI, 0.0), Vector3(80.0, eI, 0.0),
			Vector3(74.0, 62.25, 0.0), Vector3(31.5, 62.25, 0.0), Vector3(31.5, 74.4, 0.0), Vector3(SLOT, 74.4, 0.0)], 4.5),
		# A2 B1 swap, outbound: off the outer tray, east, onto the S bay lane (eastbound half), into the S ramp line at
		# the mid crossover and down the east S ramp to the underpass
		"swap_out": make_path([Vector3(SLOT, 83.4, 0.0), Vector3(SLOT + 3.0, 83.4, 0.0), Vector3(SLOT + 8.0, 91.25, 0.0), Vector3(76.0, 91.25, 0.0),
			Vector3(84.0, eS, 0.0), Vector3(rs[0], eS, 0.0), Vector3(rs[1], eS, -RAMP_D), Vector3(rs[1] + 3.0, eS, -RAMP_D)], 4.5),
		# storage stacker door -> module lane east (eastbound half) -> N ramp line at the mid crossover -> east N ramp down
		"stacker": make_path([Vector3(54.0, -5.0, 0.0), Vector3(54.0, 9.75, 0.0), Vector3(76.0, 9.75, 0.0), Vector3(84.0, eN, 0.0),
			Vector3(rn[0], eN, 0.0), Vector3(rn[1], eN, -RAMP_D), Vector3(rn[1] + 3.0, eN, -RAMP_D)], 4.5),
		# terminal lift -> island N lane west (westbound half) -> island ramp line at the mid crossover -> west island ramp down
		"lift_out": make_path([Vector3(tlc.x, tlc.y, 0.0), Vector3(tl[0] - 2.0, 47.75, 0.0), Vector3(88.0, 47.75, 0.0), Vector3(80.0, wI, 0.0),
			Vector3(wi[1], wI, 0.0), Vector3(wi[0], wI, -RAMP_D), Vector3(wi[0] - 3.0, wI, -RAMP_D)], 4.5),
		# robot carts: weapons room door -> over the west crossover -> bay lane -> A1 B2 outer dock (and back)
		"amr_w": make_path([Vector3(24.0, -3.0, 0.0), Vector3(24.0, 9.0, 0.0), Vector3(27.0, 15.0, 0.0), Vector3(29.0, 24.0, 0.0),
			Vector3(bay(1).x + 4.0, 24.0, 0.0), Vector3(bay(1).x + 6.0, 26.4, 0.0)], 2.5),
		# robot carts: pallet high-bay door -> over the mid crossover -> bay lane -> A1 B2 outer dock (and back)
		"amr_p": make_path([Vector3(74.0, -3.0, 0.0), Vector3(74.0, 9.0, 0.0), Vector3(79.0, 15.0, 0.0), Vector3(79.0, 21.0, 0.0),
			Vector3(bay(1).y - 4.0, 21.0, 0.0), Vector3(bay(1).y - 6.0, 26.4, 0.0)], 2.5),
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
			pose["id"] = "a_cg_apc"
			out.append(pose)
	# storage stacker -> east N ramp (two a loop: ward coach and seismic crawler), 2 loops along the path
	for k in range(-6, 6):
		var t2 = (PH + k) * 0.5
		if t2 >= 0.0 and t2 < 2.0:
			var pose2 = at_path(P.stacker, t2 / 2.0 * float(P.stacker.L))
			pose2["id"] = "a_cg_ward_coach" if posmod(k, 2) == 0 else "a_cg_seismic_crawler"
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
			pose3["id"] = "a_cg_ghost_runner" if posmod(k, 2) == 0 else "a_cg_apc"
			out.append(pose3)
	return out


## The terminal lift platform: down with two vehicles .0-.2 (from above), at the floor .2-.55, up empty .55-.8,
## up out of view .8-1.0 (so at PH 0 it is above, coming down).
static func lift_z() -> float:
	return float(trk([[0.0, 9.0], [0.2, 0.0], [0.55, 0.0], [0.8, 9.0], [1.0, 9.0]], false, PH))


## Robot carts: [{f, r, yaw, load}] - out empty from the door to the dock, back loaded (two a loop each circuit).
static func amrs() -> Array:
	var P = paths()
	var out: Array = []
	for key in ["amr_w", "amr_p"]:
		var path: Dictionary = P[key]
		for k in range(-6, 6):
			var t = (PH + k) * 0.5
			if t < 0.0 or t >= 2.0:
				continue
			var a: Dictionary
			if t < 0.85:
				a = at_path(path, t / 0.85 * float(path.L))
				a["load"] = ""
				a["r"] = float(a.r) - 1.0   # outbound on the left half
			elif t < 1.15:
				a = at_path(path, float(path.L))
				a["load"] = "ammo" if key == "amr_w" else "belt"
			else:
				a = at_path(path, (2.0 - t) / 0.85 * float(path.L))
				a["yaw"] = float(a.yaw) + PI
				a["load"] = "ammo" if key == "amr_w" else "belt"
				a["r"] = float(a.r) + 1.0
			out.append(a)
	return out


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
	var into = ss2(0.56, 0.62, PH) - ss2(0.7, 0.76, PH)   # north off the turntable into the hangar and back
	r -= 12.0 * into
	var loaded = PH >= 0.12 and PH < 0.62
	var tt = yaw   # the turntable deck turns with it while the cart is on it
	return {"f": f, "r": r, "yaw": yaw, "loaded": loaded, "tt": tt, "hidden": into > 0.95}


static func crossing_closed() -> bool:
	return (PH > 0.29 and PH < 0.5) or (PH > 0.8 and PH < 0.93)


# ================================================================== troughs, trains, yard
static func _guideway(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -2.0, 194.0, {"beam": true, "glow": 0.75, "pulse": fposmod(PH * 2.0, 1.0)})


static func _siding(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), 152.0, 190.0, {"beam": true, "glow": 0.5})


static func trains() -> Dictionary:
	return {
		"A1": {"cars": V6.SERVICE, "head": HEAD, "a": {"lift": 0.0},
			"per": {"troop": {"doors": 1.0, "door_side": 1.0}, "supply": {"shutters": 1.0, "shutter_side": -1.0},
				"tank": {"dome": 1.0}, "vehc": {"plates": 1.0, "both": true, "no_trays": true}, "air_w": {"craft": false}}},
		"A2": {"cars": ["vehc", "supply", "tank", "troop", "vehc"], "head": HEAD, "a": {"lift": 0.0},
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
	for e in [r[0] + 2.0, r[1] - 2.0]:
		LIB.bx(pt, T0, e - 0.15, e + 0.15, lo, hi, -DZ, -DZ + 0.15, LIB.rp(STEEL_L))
	var tk = 0.5 - 0.5 * cos(TAU * PH)
	var at: float = lerpf(A1, H1, tk) if nm.begins_with("T1") else A2
	LIB.bx(pt, T0, r[0] + 0.3, r[1] - 0.3, at - 2.4, at + 2.4, -DZ + 0.15, -0.1, LIB.rp(Color8(70, 74, 76)))
	G._haz(pt, T0, Vector3(r[0] + 0.3, at + 2.41, -0.15), Vector3(r[1] - 0.3, at + 2.41, -0.15), 24, Vector3(0, 1, 0))
	if nm.begins_with("T1"):
		var S2: Array = []
		G.build("mag", S2, M.sub(Td(), Vector3((r[0] + r[1]) * 0.5, at, 0.0)), {"lift": 0.0})
		M.merge(S, S2, 1.0)
	mark(9 if nm.begins_with("T1") else 10, (r[0] + r[1]) / 8.0, at / 4.0, 1.0,
		"TRANSFER TABLE - MOVES ONE CAR SIDEWAYS BETWEEN THE PLATFORM TRACK AND ITS HOLDING SIDING - TRAINS ARE RE-ORDERED HERE")


## Signals at both ends of each platform (red / green heads on a post beside the trough).
static func signals(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T0 = _T
	for q in [[A1, true], [A2, true], [BY, false]]:
		var r: float = q[0]
		for f in [B0 - 3.0, 126.0]:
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
	var pt = M.part(S, -0.2)
	var T0 = _T
	var slab = Color8(118, 120, 116)
	M.dpoly(pt, T0, [Vector3(top, r[2], 0.0), Vector3(top, r[3], 0.0), Vector3(low, r[3], -RAMP_D), Vector3(low, r[2], -RAMP_D)], slab, Vector3(0, 0, 1))
	var n = 40
	for k in n:   # anti-skid grooves across the slab
		var u = (k + 0.5) / n
		var f = lerpf(top, low, u)
		M.dline(pt, T0, Vector3(f, r[2] + 0.6, -RAMP_D * u + 0.01), Vector3(f, r[3] - 0.6, -RAMP_D * u + 0.01), slab.darkened(0.12), Vector3(0, 0, 1))
	for ee in [r[2] + 0.45, r[3] - 0.45]:   # edge lines
		M.dline(pt, T0, Vector3(top, ee, 0.02), Vector3(low, ee, -RAMP_D + 0.02), Color8(235, 235, 225), Vector3(0, 0, 1))
	var mid = (r[2] + r[3]) * 0.5
	for k in 7:   # lane arrows down the slope
		var u2 = (k + 0.5) / 7.0
		var f2 = lerpf(top, low, u2)
		var dirn = signf(low - top)
		M.dpoly(pt, T0, [Vector3(f2, mid - 0.5, -RAMP_D * u2 + 0.02), Vector3(f2 + dirn * 1.4, mid, -RAMP_D * (u2 + 0.035) + 0.02), Vector3(f2, mid + 0.5, -RAMP_D * u2 + 0.02)],
			Color8(235, 205, 80), Vector3(0, 0, 1))
	# the far retaining wall (north side, faces +r): from the floor edge down to the slab, coping on top
	var wc = Color8(132, 136, 130)
	M.dpoly(pt, T0, [Vector3(top, r[2], 0.0), Vector3(low, r[2], 0.0), Vector3(low, r[2], -RAMP_D), Vector3(top, r[2], 0.0)], wc, Vector3(0, 1, 0))
	for k in 8:   # wall panel joints and lamps
		var f3 = lerpf(top, low, (k + 0.5) / 8.0)
		var zb = -RAMP_D * (k + 0.5) / 8.0
		M.dline(pt, T0, Vector3(f3, r[2] + 0.01, 0.0), Vector3(f3, r[2] + 0.01, zb), wc.darkened(0.2), Vector3(0, 1, 0))
		if k % 2 == 1 and zb < -1.5:
			LIB.bx(pt, T0, f3 - 0.4, f3 + 0.4, r[2] + 0.01, r[2] + 0.12, zb + 1.0, zb + 1.3, LIB.rp(Color8(255, 236, 190)))
	if low < top:   # west ramps: the end wall at the low end faces the camera -> the portal shows
		M.dpoly(pt, T0, [Vector3(low, r[2], 0.0), Vector3(low, r[3], 0.0), Vector3(low, r[3], -RAMP_D), Vector3(low, r[2], -RAMP_D)], wc, Vector3(1, 0, 0))
		M.dpoly(pt, T0, [Vector3(low + 0.02, r[2] + 0.6, -RAMP_D), Vector3(low + 0.02, r[3] - 0.6, -RAMP_D), Vector3(low + 0.02, r[3] - 0.6, -RAMP_D + 4.6),
			Vector3(low + 0.02, r[2] + 0.6, -RAMP_D + 4.6)], Color8(16, 18, 22), Vector3(1, 0, 0))
		LIB.bx(pt, T0, low, low + 0.35, r[2] + 0.3, r[3] - 0.3, -RAMP_D + 4.6, -RAMP_D + 5.4, LIB.rp(YEL))   # portal head, 4.6 m clearance
		G._haz(pt, T0, Vector3(low + 0.36, r[2] + 0.3, -RAMP_D + 5.0), Vector3(low + 0.36, r[3] - 0.3, -RAMP_D + 5.0), 10, Vector3(1, 0, 0))
		for ee in [r[2] + 0.9, r[3] - 0.9]:
			LIB.cylz(pt, T0, low + 0.4, ee, -RAMP_D + 4.0, -RAMP_D + 4.3, 0.14, LIB.rp(Color8(255, 236, 190)), 8)
		for k in 3:   # tunnel lights fading in
			LIB.bx(pt, T0, low + 0.03, low + 0.05, mid - 0.4 - k * 0.0, mid + 0.4, -RAMP_D + 3.6 - k * 0.6, -RAMP_D + 3.75 - k * 0.6, LIB.rp(Color8(255, 220, 150).darkened(k * 0.25)))
	if nm == "W ramp N":
		mark(5, (r[0] + r[1]) / 8.0, (r[2] + r[3]) / 8.0, 0.5, "UNDERPASS RAMP 1:6, 40 M - SLAB, RETAINING WALLS, RAILINGS - TUNNEL PORTAL 4.6 M CLEAR - UNDER EVERY TRACK")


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
	var pt = M.part(S, 0.0)
	var r = tiles(item("weapons lift room"))
	bx(pt, r[0], r[1], r[2], 0.0, -0.05, 0.0, Color8(84, 86, 84))
	lift_platform(S, 5.1, 6.9, -2.35, -0.15, 0.0)
	mark(11, 6.0, -1.2, 4.5, "WEAPONS LIFT ROOM 22 X 18 M - THE AIR WING'S SHARED WEAPONS LIFT RUNS DOWN TO HERE - ROBOT CARTS BRING MUNITIONS FROM B2")


static func _stacker(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0.0)
	bx(pt, 11.0, 16.25, -9.0, 0.0, -0.05, 0.0, Color8(84, 86, 84))
	for k in 3:
		rack(pt, 11.4, 16.0, -8.6 + k * 2.4, -7.2 + k * 2.4, 5.5, [Color8(92, 104, 70), Color8(120, 120, 110)], 3 + k)
	mark(12, 13.6, -2.0, 4.0, "STORAGE - VEHICLE STACKER - VEHICLES COME OUT HERE AND RUN TO THE UNDERPASS")


static func _highbay(S: Array, _t: Dictionary) -> void:
	var pt = M.part(S, 0.0)
	bx(pt, 16.25, 21.5, -9.0, 0.0, -0.05, 0.0, Color8(84, 86, 84))
	for k in 3:
		rack(pt, 16.6, 21.2, -8.6 + k * 2.4, -7.2 + k * 2.4, 6.0, [Color8(150, 120, 60), Color8(90, 110, 140), Color8(120, 60, 50)], 7 + k)
	mark(13, 18.6, -2.0, 4.0, "STORAGE - PALLET HIGH-BAY - ROBOT CARTS SHUTTLE PALLETS TO AND FROM B2")


static func _link(S: Array, _t: Dictionary, r: float) -> void:
	G.guideway(S, M.sub(Td(), Vector3(0, r, 0)), -26.0, 0.0, {"beam": true, "glow": 0.6})


## The hangar door bay laid open (the north wall cut to a 0.7 m footing): vestibule floor, side walls cut low, the 20 m
## turntable, the inner door to the stalls, the roll door rolled up in its head box.
static func vestibule(S: Array) -> void:
	var pt = M.part(S, 0.0)
	var T0 = _T
	var f0 = 126.0
	var f1 = 146.0
	LIB.bx(pt, T0, f0, f1, -24.0, 0.0, -0.3, 0.0, LIB.rp(Color8(92, 96, 98)))
	for q in [[f0 - 0.4, f0, -24.0, 0.0], [f1, f1 + 0.4, -24.0, 0.0], [f0, f1, -24.4, -24.0]]:   # walls cut low
		LIB.bx(pt, T0, q[0], q[1], q[2], q[3], 0.0, 0.7, LIB.rp(Color8(150, 152, 146)))
		G._haz(pt, T0, Vector3(q[0], (q[2] + q[3]) * 0.5, 0.72), Vector3(q[1], (q[2] + q[3]) * 0.5, 0.72), 6, Vector3(0, 0, 1))
	for x in [f0 - 0.6, f1 + 0.2]:   # door jambs, cut with the wall
		LIB.bx(pt, T0, x, x + 0.4, -0.6, 0.6, 0.0, 0.7, LIB.rp(STEEL_D))
	# inner door to the stalls (open) at the back
	LIB.bx(pt, T0, 130.0, 142.0, -24.5, -23.9, 0.0, 0.08, LIB.rp(YEL))
	# turntable: ring, deck, rails across, rotating with the cart
	var tt: float = cart().tt
	var R = 10.0
	var ring: Array = []
	for k in 48:
		var a = TAU * k / 48.0
		ring.append(Vector3(TTC.x + cos(a) * R, TTC.y + sin(a) * R, 0.01))
	M.dpoly(pt, T0, ring, Color8(70, 74, 78), Vector3(0, 0, 1))
	for k in 48:
		var a0 = TAU * k / 48.0
		var a1 = TAU * (k + 1) / 48.0
		M.dline(pt, T0, Vector3(TTC.x + cos(a0) * R, TTC.y + sin(a0) * R, 0.02), Vector3(TTC.x + cos(a1) * R, TTC.y + sin(a1) * R, 0.02),
			HAZ_K if k % 2 == 0 else YEL, Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:   # deck guide rails, turning with the deck
		var o = Vector2(-sin(tt), cos(tt)) * 1.1 * s
		var d = Vector2(cos(tt), sin(tt)) * 9.0
		M.dline(pt, T0, Vector3(TTC.x + o.x - d.x, TTC.y + o.y - d.y, 0.03), Vector3(TTC.x + o.x + d.x, TTC.y + o.y + d.y, 0.03), STEEL_L, Vector3(0, 0, 1))
	LIB.cylz(pt, T0, TTC.x, TTC.y, 0.0, 0.08, 0.8, LIB.rp(YEL), 12)
	# roll door rolled up in its head box above the opening, beacons
	LIB.bx(pt, T0, f0 - 0.6, f1 + 0.6, -0.5, 0.3, 7.6, 8.4, LIB.rp(STEEL_D))
	var on = (PH > 0.29 and PH < 0.62) or (PH > 0.7 and PH < 0.93)
	for x2 in [f0 - 0.4, f1 + 0.4]:
		LIB.cylz(pt, T0, x2, 0.5, 0.7, 1.0, 0.18, LIB.rp(Color8(255, 170, 40) if on and int(PH * 48.0) % 2 == 0 else Color8(110, 80, 40)), 8)
	mark(7, TTC.x / 4.0, TTC.y / 4.0, 3.0, "HANGAR VESTIBULE TURNTABLE 20 M - TURNS A STOWED WYVERN (17.1 M CORNER TO CORNER) CLEAR OF EVERY ROAD AND TRACK")


## Barrier arms and lamps at the gated aircraft crossing (down while the cart crosses).
static func crossing_gates(S: Array) -> void:
	var pt = M.part(S, 1.0)
	var T0 = _T
	var down = crossing_closed()
	for q in [[124.5, 8.0, 1.0], [147.5, 8.0, -1.0], [124.5, 22.5, 1.0], [147.5, 22.5, -1.0], [124.5, 15.25, 1.0], [147.5, 15.25, -1.0]]:
		var f: float = q[0]
		var rr: float = q[1]
		LIB.bx(pt, T0, f - 0.25, f + 0.25, rr - 3.6, rr - 3.1, 0.0, 1.2, LIB.rp(Color8(60, 62, 60)))
		var tip = Vector3(f, rr + 3.2, 1.1) if down else Vector3(f, rr - 3.2, 4.8)
		LIB.rod(pt, T0, Vector3(f, rr - 3.35, 1.1), tip, 0.07, LIB.rp(Color8(230, 230, 220)), 3)
		LIB.cylz(pt, T0, f, rr - 3.35, 1.2, 1.45, 0.16, LIB.rp(Color8(240, 60, 50) if down and int(PH * 48.0) % 2 == 0 else Color8(80, 60, 50)), 8)
	mark(18, 34.0, 6.0, 1.5, "GATED AIRCRAFT CROSSING - BARRIERS STOP THE LANES WHILE THE CART CRABS ACROSS TO THE HANGAR DOOR")


# ================================================================== the hall
static func _hall_build(S: Array) -> void:
	var T0 = _T
	signals(S)
	vestibule(S)
	crossing_gates(S)
	# A1 B1: staged, trays in, two vehicles aboard (this loop shows the swap on A2)
	V6.swap_bay(S, M.sub(Td(), Vector3(BSH, 0, 0)), A1, 1.0, {"out": [], "in": [[0.0, true], [0.0, true]]})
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
	V6.swap_tray(S, Td(), A2, fc + float(G.TRAY_F[1]), 0.0, true, 0.0, true)
	# B2 supply cross-dock lines (pallets roll), robot carts on their circuits
	var b2 = bay(1)
	for q in [[A1, -1.0, [[b2.x + 3.0, "ammo"], [b2.x + 9.0, "belt"], [b2.x + 14.0, "ammo"]]], [A1, 1.0, [[b2.x + 4.0, "ammo"], [b2.x + 8.0, "cm"]]],
			[A2, 1.0, [[b2.x + 5.0, "ammo"], [b2.x + 12.0, "belt"]]], [A2, -1.0, [[b2.x + 3.0, "cm"]]]]:
		V6.dock_line(S, Td(), q[0], q[1], b2.x + 0.3, b2.y - 0.3, q[2], fposmod(PH * 2.0, 1.0))
	for a in amrs():
		V6.amr(S, T0, float(a.f), float(a.r), float(a.yaw), String(a.load))
		_T = T0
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
	var c = cart()
	if not bool(c.hidden) and float(c.r) > -22.5:
		V6.airframe_cart(S, T0, float(c.f), float(c.r), 0.0, float(c.yaw), bool(c.loaded), 1.0)
		_T = T0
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
	_T = T0
