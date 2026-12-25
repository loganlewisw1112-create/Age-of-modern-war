extends SceneTree
## The Blackline army still: one picture, thousands of placed pieces. Reads approved models only and changes none; ship, ground and file format come from war_frigate_study (film.gd, film_land.gd), drawn by its film renderer.
## Godot --headless --path <game> -s army.gd -- --out=<stem> --w=235 --cx= --cy= --fw=7680 --fh=4320 --nx=4 --ny=4 [--only=ship]
const V = preload("../war_frigate_study/film.gd")
const LA = preload("../war_frigate_study/film_land.gd")
const BE = LA.BE
const F = LA.F
const K = LA.K
const M = LA.M
const PM = LA.PM
const R = LA.RIG
const BM = LA.BM
const NI = LA.NI
const MA = LA.MD
const J = preload("../blackline_study/jetpack.gd")
const ZJ = preload("../blackline_study/clips/zz_jetpack.gd")
const MV = preload("../blackline_study/clips/pair_move.gd")
const SE = preload("../blackline_study/clips/life_sentry.gd")
const PO = preload("../blackline_study/pod2.gd")
const BT = preload("../blackline_study/clips/zz_boxtrailer.gd")
const X = preload("../atlas_blackline_trailer/trailer.gd")
const UP := Vector3(0, 0, 1)
const GND := LA.GND
const TIP := 340.0                 # the front line. ship frame: x forward along the march, y to the right
const DU := Color(0.66, 0.54, 0.40)
static var nrob := 0
static var nveh := 0
static var rects: Array = []        # what already stands somewhere: [middle, half length, half width]
static var rng := RandomNumberGenerator.new()

static func gp(x: float, y: float, z := 0.0) -> Vector3: return Vector3(x, y, GND + z)
static func lean(S: Array, speck := 0.012, cast := 0.05) -> void:
	for p in S:
		var keep: Array = []
		for f in p.f:
			var lo: Vector3 = f.w[0]
			var hi := lo
			for q: Vector3 in f.w:
				lo = lo.min(q)
				hi = hi.max(q)
			var d := lo.distance_to(hi)
			if d < speck: continue
			if d < cast: f["nocast"] = true
			keep.append(f)
		p.f = keep
static func pose(x: float, y: float, yaw := 0.0, z := 0.0) -> Transform3D: return Transform3D(Basis(UP, yaw), gp(x, y, z))

# ------------------------------------------------------------ robots: 12 moments of a stride, rifle low or up
static func walker(ph: int, up: bool, look: int, slope := 0.0) -> int:
	return V.piece("bl %d %s %d %.2f" % [ph, up, look, slope], func(S: Array) -> void:
		var p := ph / 12.0
		var o: Dictionary = R.combat() if up else BM.low_ready()
		var l := PM.gait(p, -0.11, 1.9, 0.96, 0.58)
		var r := PM.gait(p + 0.5, 0.11, 1.9, 0.96, 0.58)
		var c := cos(TAU * p)
		for w: Array in [["fl", l], ["fr", r]]:
			var f: Vector3 = w[1][0]
			o[w[0]] = f + Vector3(0, 0, f.x * slope)
			o[w[0] + "pitch"] = w[1][1]
			o[w[0] + "yaw"] = 0.0
		o["pel"] = Vector3(0.02, 0, (1.045 if up else 1.075) - 0.018 * cos(2.0 * TAU * (p - 0.05)))
		if up: o = R.sight(R.full(o), Vector3(1, 0, 0))
		else:
			o["pyaw"] = 0.10 * c
			o["cyaw"] = 0.05 - 0.09 * c
			o["cpitch"] = -0.08
			o["hyaw"] = [-0.10, 0.32, -0.45][look]
		R.build(S, V.T, R.full(o))
		lean(S))
static func robot(x: float, y: float, yaw: float, ph: int, up: bool, look: int) -> void:
	V.put(walker(posmod(ph, 12), up, look), pose(x, y, yaw))
	nrob += 1
	if seen(x, y, -1.0): tally["robot"] = int(tally.get("robot", 0)) + 1
static func squad(x: float, y: float, up: bool) -> void:      # two files of three, nearly in step
	var ph := rng.randi_range(0, 11)
	for i in 6:
		robot(x + (1 - int(i / 2.0)) * 2.05 + rng.randf_range(-0.16, 0.16), y + (-0.95 if i % 2 else 0.95) + rng.randf_range(-0.12, 0.12), rng.randf_range(-0.05, 0.05), ph + rng.randi_range(0, 1) + (6 if i % 2 else 0), up, [0, 0, 1, 2][rng.randi_range(0, 3)])
static func pair(x: float, y: float) -> void:
	var k := rng.randi_range(0, 3)
	var t: float = [0.15, 0.55, 3.3, 4.3][k]
	V.put(V.piece("heavy %d" % k, func(S: Array) -> void: MV.P.heavy(S, V.T, MV.heavy(t), {"t": t})), pose(x + 0.6, y + 1.0))
	V.put(V.piece("spotter %d" % k, func(S: Array) -> void: MV.P.spotter(S, V.T, MV.spotter(t), {"t": t, "plate": true})), pose(x + 0.2, y + 0.6))
	nrob += 2

# ------------------------------------------------------------ vehicles
static func hold(x: float, y: float, hl: float, hw: float) -> void: rects.append([Vector2(x, y), hl, hw])
static func clear_at(x: float, y: float, hl: float, hw: float) -> bool:
	for q: Array in rects:
		if absf(q[0].x - x) < q[1] + hl and absf(q[0].y - y) < q[2] + hw: return false
	return true
static func track(x: float, y: float, w: float, b: float, L: float) -> void:
	V.put(V.piece("track %.2f %.2f %.0f" % [w, b, L], func(S: Array) -> void:
		var pt := M.part(S)
		for e: float in [-1.0, 1.0]:
			for i in 14: BE.strip(pt, Vector3(-L * (i + 1) / 14.0, e * w, 0.02), Vector3(-L * i / 14.0, e * w, 0.02), b, UP, Color8(122, 103, 77).lerp(Color8(148, 126, 95), i / 13.0))
		for f in pt.f:
			f["soil"] = true
			f["nocast"] = true), gp_t(x, y))
static func gp_t(x: float, y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, gp(x, y))
static func wake(x: float, y: float, w: float, k: float) -> void:      # dust thrown up behind the wheels
	for i in 16:
		var a := i / 16.0
		var e := -1.0 if i % 2 else 1.0
		V.dust(gp(x - 1.0 - 13.0 * a + rng.randf_range(-0.6, 0.6), y + e * w * (1.0 + 0.5 * a) + rng.randf_range(-0.5, 0.5), 0.5 + 1.7 * a), 0.8 + 2.3 * a, Color(DU.r, DU.g, DU.b, k * (0.30 - 0.25 * a) * minf(1.0, a * 9.0 + 0.3)), rng.randi_range(0, 1000))
static func vehicle(kind: String, x: float, y: float, yaw := 0.0) -> void:
	nveh += 1
	match kind:
		"mastodon":
			var v := 0
			V.put(V.piece("mastodon", func(S: Array) -> void: MA.mastodon(S, V.T, {"tyaw": [0.0, 0.35, -0.42][v], "dgel": -0.05, "light": "red"})), pose(x, y, yaw))
			hold(x - 1.7, y, 7.4, 4.4)
			track(x - 6.0, y, 2.5, 0.95, 36.0)
			wake(x - 5.5, y, 2.5, 1.0)
		"nightline":
			V.put(V.piece("nightline", func(S: Array) -> void: NI.nightline(S, V.T, {"light": "red"})), pose(x, y, yaw))
			hold(x, y, 5.8, 2.6)
			track(x - 3.0, y, 1.19, 0.34, 30.0)
			wake(x - 3.8, y, 1.2, 0.7)
		"lifeline":      # two sentries ride the back step
			V.put(V.piece("lifeline", func(S: Array) -> void: SE.props(S, V.T, 4.6)), pose(x, y, yaw))
			nrob += 2
			hold(x - 0.4, y, 5.8, 3.2)
			track(x - 3.0, y, 1.75, 0.5, 30.0)
			wake(x - 4.6, y, 1.7, 0.7)
		"truck":      # shut and rolling with the rest
			V.put(V.piece("truck", func(S: Array) -> void:
				BT.hitched(S, V.T)
				X.trailer(S, V.T, {})), pose(x, y, yaw))
			hold(x + 3.4, y, 13.0, 2.9)
			track(x - 6.0, y, 1.45, 0.75, 34.0)
			wake(x - 7.5, y, 1.5, 0.8)

static func dropship(x: float, y: float, h: float, yaw: float, i: int, bank := 0.0) -> void:
	nveh += 1
	V.ship({"base": Transform3D.IDENTITY, "X": Transform3D(Basis(UP, yaw) * Basis(Vector3(1, 0, 0), bank) * Basis(Vector3(0, 1, 0), 0.05), gp(x, y, h)), "fine": 1.0, "gear": 0.0, "tilts": [0.22, 0.22, 0.22, 0.22], "plumes": [0.85, 0.9, 0.88, 0.85], "t": 0.13 + i * 0.31, "seed": i, "glow": false, "door": 0.0})

# ------------------------------------------------------------ the army on the march in strict order: a row of vehicles, a line of companies, a row of vehicles ... running off both sides
static var eye := {}
static func seen(x: float, y: float, m: float) -> bool:      # does this spot of ground lie in the picture (plus m metres)?
	var d := gp(x, y) - (eye.c as Vector3)
	return absf(d.dot(eye.r)) < eye.w * 0.5 + m and absf(d.dot(eye.u)) < eye.h * 0.5 + m
static func hidden(x: float, y: float) -> bool:      # far under the hull, or where a landing leg stands: not placed, not counted
	return (x < 150.0 and absf(y) < 34.0) or (x < 114.0 and absf(absf(y) - 57.5) < 10.0)
const ROWS := [["mastodon", 4.5, 20.0], ["nightline", 46.5, 17.5], ["truck", 96.0, 20.0], ["lifeline", 139.0, 15.0], ["mastodon", 179.0, 20.0]]      # kind, metres behind the front, from one to the next
const LINES := [16.0, 55.0, 108.5, 149.0, 191.0, 218.0]      # where the first rank of each line of companies walks
const FILES := 14
const FW := 1.9
const RANK := 2.4
const LANE := 5.3                    # clear way between two companies
static var tally := {}
static func army() -> void:
	for q: Array in ROWS:
		for j in range(-12, 13):
			var y: float = (j + 0.5) * float(q[2])
			var x: float = TIP - float(q[1])
			if not seen(x, y, 16.0) or hidden(x, y): continue
			vehicle(q[0], x, y)
			if seen(x, y, -4.0): tally[q[0]] = int(tally.get(q[0], 0)) + 1
	for a: float in LINES:
		for c in range(-7, 8):
			var y0 := c * (FILES * FW + LANE - FW)
			for k in 10:
				var x := TIP - a - k * RANK
				if k == 0:      # the heavy pairs walk in front of their company
					for i in 4:
						var y := y0 + (i - 1.5) * 6.4
						if seen(x, y, 6.0) and not hidden(x, y): file_pair(x + 0.8, y)
					continue
				for i in FILES:
					var y := y0 + (i - (FILES - 1) * 0.5) * FW
					if seen(x, y, 5.0) and not hidden(x, y): robot(x, y, 0.0, 6 * (k % 2), false, 0)
			var m := TIP - a - 13.0
			if seen(m, y0, 10.0): for i in 5: V.dust(gp(m + rng.randf_range(-11, 9), y0 + rng.randf_range(-12, 12), 0.5), rng.randf_range(2.0, 3.6), Color(DU.r, DU.g, DU.b, 0.10), rng.randi_range(0, 1000))
static func file_pair(x: float, y: float) -> void:      # heavy left, spotter right, all in the same step
	V.put(V.piece("heavy", func(S: Array) -> void: MV.P.heavy(S, V.T, MV.heavy(0.15), {"t": 0.15})), pose(x, y - 1.3))
	V.put(V.piece("spotter", func(S: Array) -> void: MV.P.spotter(S, V.T, MV.spotter(0.15), {"t": 0.15, "plate": true})), pose(x + 0.4, y + 3.4))
	nrob += 2
	if seen(x, y, -1.0): tally["pair"] = int(tally.get("pair", 0)) + 1
static func around() -> void:      # the flight above: two staggered rows, one height, one heading
	for i in SHIPS.size(): dropship(TIP - SHIPS[i][0], SHIPS[i][1], 42.0, 0.0, i, 0.0)
const SHIPS := [[-8.0, -78.0], [-8.0, -26.0], [-8.0, 26.0], [-8.0, 78.0], [47.0, -104.0], [47.0, -52.0], [47.0, 0.0], [47.0, 52.0], [47.0, 104.0]]

static func land(S: Array) -> void:
	var c := Color8(172, 146, 110)
	var rp := [c.darkened(0.58), c.darkened(0.34), c.darkened(0.14), c, c.lightened(0.06), c.lightened(0.14)]
	var pt := M.part(S)
	for i in range(-14, 22):
		for j in range(-16, 16):
			var p := Vector3(i * 40.0, j * 40.0, GND)
			K.fc(pt, V.T, [p, p + Vector3(40, 0, 0), p + Vector3(40, 40, 0), p + Vector3(0, 40, 0)], p - UP * 9.0, rp, {"edge": false})
	for f in pt.f:
		f["soil"] = true
		f["nocast"] = true
	F.rng.seed = 11
	var st := M.part(S)
	for i in 1500:
		var q := gp(F.rr(120.0, 520.0), F.rr(-260.0, 260.0))
		if q.x < TIP + 9.0: continue
		var h := F.rr(0.10, 0.55) * (2.4 if i % 23 == 0 else 1.0)
		var u := F.rr(0, TAU)
		F.blk(st, V.T, q - UP * h * 0.25, Vector3(cos(u), sin(u), 0) * h * 1.3, Vector3(-sin(u), cos(u), 0) * h, UP * h * 0.85, rp, F.rr(0.45, 0.7))
	for f in st.f: f["soil"] = true

func _init() -> void:
	var o := {"out": "", "w": "200", "cx": "240", "cy": "0", "cz": "0", "az": "22", "fw": "1920", "fh": "1080", "nx": "1", "ny": "1", "pad": "0", "only": "", "sun": "-52,33", "amb": "0.36", "sr": "170", "sn": "7000"}
	for s in OS.get_cmdline_user_args():
		var p := String(s).trim_prefix("--").split("=", true, 1)
		if p.size() == 2: o[p[0]] = p[1]
	rng.seed = 5
	BM.fine = true
	BM.lit = 1.0
	var t0 := Time.get_ticks_msec()
	V.inst.clear()
	if not o.only == "army":
		V.given("ship", LA.scenery("ship"))
		LA.legs(60.0)
		LA.ramp(60.0)
	else: V.given("ship", [])
	var az := deg_to_rad(float(o.az))
	var sun := String(o.sun).split(",")      # degrees from the eye's direction (minus = left in the picture), height
	var el := deg_to_rad(float(sun[1]))
	var v := Vector3(cos(PI / 6) * cos(az), cos(PI / 6) * sin(az), 0.5)
	var u := (UP - v * v.z).normalized()
	var r := v.cross(u)
	var vh := Vector3(cos(az), sin(az), 0)
	var sa := deg_to_rad(float(sun[0]))
	var l := (vh * cos(sa) + r * sin(sa)) * cos(el) + UP * sin(el)
	var f := (r * 0.8 - u * 0.15 + v * 0.45).normalized()
	var C := gp(float(o.cx), float(o.cy), float(o.cz))
	eye = {"c": C, "r": r, "u": u, "v": v, "w": float(o.w), "h": float(o.w) * float(o.fh) / float(o.fw)}
	V.puffs.clear()
	if not o.only == "ship":
		army()
		around()
	V.put(V.piece("land", land), Transform3D.IDENTITY)
	var fw := float(o.fw)
	var fh := float(o.fh)
	var nx := int(o.nx)
	var ny := int(o.ny)
	var pad := float(o.pad)
	var tw := fw / nx + 2.0 * pad
	var th := fh / ny + 2.0 * pad
	var fb := PackedFloat32Array([nx * ny, l.x, l.y, l.z, f.x, f.y, f.z, C.x, C.y, C.z, float(o.sr), float(o.sn), float(o.amb), 0.26])
	var used := {0: 0}      # piece 0 = the ship that never moves
	var order: Array = [V.ids["ship"]]
	used[V.ids["ship"]] = 0
	for k in V.ni:
		var id := int(V.inst[k * 13])
		if not used.has(id):
			used[id] = order.size()
			order.append(id)
		V.inst[k * 13] = used[id]
	for j in ny:
		for i in nx:
			fb.append_array([rad_to_deg(az), 30.0, 0.0, 30000.0, C.x, C.y, C.z, fw / float(o.w) * 1600.0 / tw / 11.3137, (fw * 0.5 - (i * fw / nx - pad)) / tw - 0.5, (fh * 0.5 - (j * fh / ny - pad)) / th - 0.5])
			fb.append_array([0, 0, 1.0, 0, 0, 0.0])
			fb.append(V.ni)
			fb.append_array(V.inst)
			fb.append(V.puffs.size() / 8)
			fb.append_array(V.puffs)
			fb.append(V.lamps.size() / 7)
			fb.append_array(V.lamps)
	var a := FileAccess.open(o.out + ".frm", FileAccess.WRITE)
	a.store_buffer(fb.to_byte_array())
	a.close()
	a = FileAccess.open(o.out + ".mesh", FileAccess.WRITE)
	a.store_float(order.size())
	for id: int in order: a.store_buffer(V.blobs[id])
	a.close()
	var pb := PackedFloat32Array()
	for rp in V.pals:
		for i in 6:
			var c: Color = rp[mini(i, rp.size() - 1)]
			pb.append_array([c.r, c.g, c.b])
	a = FileAccess.open(o.out + ".pal", FileAccess.WRITE)
	a.store_buffer(pb.to_byte_array())
	a.close()
	print("ARMY robots %d vehicles %d placed %d pieces %d puffs %d  in the picture %s  %.0fs" % [nrob, nveh, V.ni, order.size(), V.puffs.size() / 8, tally, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0)
