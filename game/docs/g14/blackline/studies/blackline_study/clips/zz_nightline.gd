extends RefCounted
## Study stills of the Nightline, the Blackline RDT-12. VSTAGE = closed, open, gun, exit, cut_left, cut_right, cut_exit, cut_front, cut_empty, gun_up, size.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const H = preload("../breaker_gun.gd")
const U = preload("../support.gd")
const V = preload("../transport.gd")
const G = preload("../gear.gd")
const N = preload("../nightline.gd")
const Q = preload("zz_mastodon.gd")      # approved kneeling poses and the measuring helpers
const M = R.M
const LEN := 1.0

static func info() -> Dictionary:
	return {"title": "Nightline study", "len": LEN, "loop": false, "cw": 40, "ch": 30, "py": 0.75}
static func squad(_t: float) -> Array:
	return []

static func ext(S: Array, a: int) -> Array:      # [min, max] corner of what was drawn from part a on
	var lo := Vector3(99, 99, 99)
	var hi := -lo
	for i in range(a, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				lo = lo.min(w)
				hi = hi.max(w)
	return [lo, hi]

static func seated(S: Array, T: Dictionary, which: Array) -> void:
	var n := S.size()
	var g := 9.0
	for i: int in which:
		var p := V.seat_pose()
		p["hyaw"] = [0.0, 0.10, -0.08, 0.06][i % 4]
		p["root"] = N.seat(i)
		R.build(S, T, p)
	for i in range(n, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				g = minf(g, absf(w.y))
	var e := ext(S, n)
	print("INFO seated top %.2f, walkway clear %.2f, widest %.2f (wall 1.30), x %.2f..%.2f" % [e[1].z - N.FLOOR, 2.0 * g, maxf(e[1].y, -e[0].y), e[0].x, e[1].x])

static func pair(S: Array, T: Dictionary) -> void:
	var n := S.size()
	var p := Q.heavy_kneel()
	p["fl"] = Vector3(0.24, -0.17, 0)      # front foot and hands a little nearer the body: the van is narrower
	p["lh"].p = Vector3(0.21, -0.23, 0.70)
	p["root"] = K.at(N.HD, -PI / 2)
	var o := {}
	U.heavy(S, T, p, o)
	var e := ext(S, n)
	print("INFO heavy top %.2f, y %.2f..%.2f, x %.2f..%.2f, reach %.2f %.2f" % [e[1].z - N.FLOOR, e[0].y, e[1].y, e[0].x, e[1].x, o.reach_l, o.reach_r])
	print("INFO heavy front by height ", bands(S, n, -1.0, N.HD.y))
	var hs := pts(S, n)
	n = S.size()
	var s := Q.spot_kneel()
	s["rd"] = Vector3(0.24, -0.42, -0.86)      # rifle turned further down: this door is closer
	s["fl"] = Vector3(0.25, -0.14, 0)
	s["root"] = K.at(N.SD, PI / 2)
	U.spotter(S, T, s, {"plate": false})
	e = ext(S, n)
	print("INFO spotter front by height ", bands(S, n, 1.0, N.SD.y))
	var d := 9.0
	for a: Vector3 in pts(S, n):
		for b: Vector3 in hs:
			d = minf(d, a.distance_to(b))
	print("INFO spotter top %.2f, y %.2f..%.2f, x %.2f..%.2f, gap to heavy %.2f" % [e[1].z - N.FLOOR, e[0].y, e[1].y, e[0].x, e[1].x, d])
static func bands(S: Array, a: int, s: float, c: float) -> String:      # how far ahead of its origin each 0.2 m of height reaches
	var o := {}
	for i in range(a, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				var k := int((w.z - N.FLOOR) / 0.2)
				o[k] = maxf(o.get(k, -9.0), (w.y - c) * s)
	var t := ""
	for k in 10:
		t += "%.2f " % o.get(k, 0.0)
	return t
static func pts(S: Array, a: int) -> Array:      # points near the middle only, enough to find the gap between the two
	var o: Array = []
	for i in range(a, S.size()):
		for fc in S[i].f:
			var w: Vector3 = fc.w[0]
			if absf(w.y) < 0.35:
				o.append(w)
	return o

static func stores(S: Array, T: Dictionary, near := 0.0, guns := true, div := true) -> void:
	var F := N.FLOOR
	var Z := Vector3(0, 0, 1)
	if guns:
		var n := S.size()
		H.rifle(S, B.fx(T, Vector3(N.FW - 0.20, N.GUNS[0][0], N.GUNS[0][1]), Vector3(0, 1, 0), Z), {"only": "body", "mag": false})
		H.rifle(S, B.fx(T, Vector3(N.FW - 0.20, N.GUNS[1][0] - 1.04, N.GUNS[1][1]), Vector3(0, 1, 0), Z), {"only": "barrel"})
		var e := ext(S, n)
		print("INFO stored gun y %.2f..%.2f, x %.2f..%.2f" % [e[0].y, e[1].y, e[0].x, e[1].x])
	var pg := M.part(S, 6)
	for e: float in [-1.0, 1.0]:
		for k in 4:
			H.shell(pg, B.fx(T, Vector3(N.SD.x + e * (0.155 + 0.072 * k), N.SD.y - 0.54, F + 0.985), Z, Vector3(1, 0, 0)))
	if div:
		for i in 3:
			for k in 5:
				H.magazine(S, B.fx(T, Vector3(0.0, -0.54 - k * 0.155, F + 0.45 + 0.44 * i + 0.29), Vector3(1, 0, 0), Z))
		var pt := M.part(S, 6)
		for k in 10:
			H.shell(pt, B.fx(T, Vector3(0.05 - 0.10 * (k % 2), 0.53 + k * 0.072, F + 0.41), Z, Vector3(1, 0, 0)))
		for i in 2:
			for k in 4:
				U.wisp(S, B.fx(T, Vector3(0.01, 0.56 + k * 0.20, F + 1.27 + 0.30 * i), Vector3(1, 0, 0), Z), 1.0)
	if near >= 0.0:
		var ty := ["frag", "breach", "emp", "smoke", "thermite"]
		for i in 2:
			for k in 6:
				G.charge(S, T, {"p": Vector3(-4.03 + k * 0.155, -0.87, 1.51 + 0.32 * i), "x": Z, "z": Vector3(0, 1, 0)}, ty[(i * 2 + k) % 5])

static func ground_z(x: float) -> float:      # floor, ramp, ground
	var hx := N.XT - 0.01
	return N.FLOOR if x > hx else maxf(0.0, N.FLOOR + 0.03 - (hx - x) * tan(N.ramp_ang({})))
static func walker(x: float, y: float, side: float, ay: float) -> Dictionary:
	var p := R.combat(0.0)
	var a: float = side * 0.30
	p["fl"] = Vector3(0.27 if a > 0 else -0.28, -0.12, 0)
	p["fr"] = Vector3(-0.31 if a > 0 else 0.26, 0.15, 0)
	var z0 := ground_z(x)
	for k in ["l", "r"]:
		var f: Vector3 = p["f" + k]
		var z := ground_z(x - f.x)
		p["f" + k] = Vector3(f.x, f.y, z - z0)
		if x - f.x < N.XT and z > 0.02:
			p["f" + k + "pitch"] = -N.ramp_ang({})
	p["pel"] = (p.pel as Vector3) + Vector3(0, 0, (p.fl.z + p.fr.z) * 0.5)
	p = R.sight(R.full(p), Vector3(1, 0, 0))
	p["root"] = K.at(Vector3(x, y, z0), PI + ay)
	return p
static func leaving(S: Array, T: Dictionary) -> void:      # six out of eight; two still seated
	for q: Array in [[-9.1, 1.25, 1.0, 0.45], [-8.0, -1.9, -1.0, -0.6], [-7.25, 0.42, 1.0, 0.0], [-6.05, -0.38, -1.0, 0.0], [-4.95, 0.30, 1.0, 0.0], [-3.55, -0.10, -1.0, 0.0]]:
		var n := S.size()
		R.build(S, T, walker(q[0], q[1], q[2], q[3]))
		if q[0] > N.XT - 0.8:
			var e := ext(S, n)
			print("INFO leaving at x %.2f: top %.2f above the floor (lintel 2.10), half width %.2f (opening 0.95)" % [q[0], e[1].z - N.FLOOR, maxf(e[1].y, -e[0].y)])
	seated(S, T, [0, 4])

static func props(S: Array, T: Dictionary, _t: float) -> void:
	var st := K.env("VSTAGE")
	match st:
		"closed":
			N.nightline(S, T, {"light": "red"})
			print("INFO outside size ", ext(S, 0))
		"gun": N.nightline(S, T, {"light": "red", "gun": 1.0, "gyaw": -0.45, "gel": 0.05, "steer": 0.30})
		"open", "exit":
			N.nightline(S, T, {"door": 1.0, "ramp": 1.0, "gun": 1.0, "gyaw": 2.8, "light": "white" if st == "open" else "off"})
			if st == "open":
				seated(S, T, range(8))
			else:
				leaving(S, T)
			pair(S, T)
			stores(S, T)
		"cut_left", "cut_right", "cut_empty", "cut_exit":
			var n := 1.0 if st == "cut_right" else -1.0
			N.nightline(S, T, {"ramp": 1.0, "light": "off" if st == "cut_exit" else "white", "clamp": 0.0 if st == "cut_empty" else 1.0, "cut": {"near": n, "front": true, "div": false}})
			if st == "cut_exit":
				leaving(S, T)
			elif st != "cut_empty":
				seated(S, T, range(8))
			if st != "cut_empty":
				pair(S, T)
			stores(S, T, n, true, false)
		"cut_front":
			N.nightline(S, T, {"cut": {"near": -1.0, "front": false}})
			seated(S, T, range(8))
			pair(S, T)
			stores(S, T, -1.0, false)
		"gun_size":
			N.C._door_gun(S, M.sub(T, Vector3(0.42, -1.60, -3.68)), 1.0, {"dgyaw": -PI / 2, "dgel": 0.0, "bare": true}, true)
			print("INFO gun alone ", ext(S, 0))
		"gun_up": N._gun(S, M.sub(T, Vector3(-2.02, 0, -3.0)), {"gun": 1.0})
		"size":      # beside the Mastodon, one Blackline for scale
			N.nightline(S, T, {"light": "red"})
			Q.C.mastodon(S, M.sub(T, Vector3(1.0, -6.6, 0)), {"dgel": -0.12, "light": "red"})
			var p := R.combat(0.0)
			p = R.sight(R.full(p), Vector3(1, 0, 0))
			p["root"] = K.at(Vector3(3.2, 3.0, 0))
			R.build(S, T, p)
