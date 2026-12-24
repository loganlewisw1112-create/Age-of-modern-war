extends RefCounted
## Study stills of the 11.5 m Mastodon. VSTAGE = <view>: closed, open, night, missiles, cut_left, cut_right, cut_empty, turret_low, turret_up, six, ...
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const H = preload("../breaker_gun.gd")
const U = preload("../support.gd")
const V = preload("../transport.gd")
const G = preload("../gear.gd")
const C = preload("../mastodon.gd")
const M = R.M
const LEN := 1.0

const HP := 0.62      # hip heights that rest the knee armour on the dock's pad
const KX := -0.30
const SP := 0.63
static func info() -> Dictionary:
	return {"title": "Mastodon 11.5 m study", "len": LEN, "loop": false, "cw": 40, "ch": 30, "py": 0.75}
static func squad(_t: float) -> Array:
	return []
static func up(h: float, X := Transform3D.IDENTITY) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, h)) * X

## The heavy on one knee at the left door; the gun is on the wall, so both hands are free.
static func heavy_kneel() -> Dictionary:
	var p := R.full({"pel": Vector3(-0.04, 0, HP), "pyaw": 0.05, "ppitch": -0.05, "cyaw": 0.05, "cpitch": -0.14, "hyaw": 0.0, "hpitch": -0.06,
		"fl": Vector3(0.30, -0.17, 0), "flyaw": -0.10, "fr": Vector3(-0.56, 0.20, 0.23), "fryaw": 0.10, "frpitch": -1.16, "kr": Vector3(1.0, 0.04, KX), "kl": Vector3(1.0, -0.16, 0.15),
		"polel": Vector3(-0.4, -0.9, -0.5), "poler": Vector3(-0.6, 0.9, -0.5), "rifle": false, "hr": {"p": Vector3(0, 0, 1), "x": Vector3(1, 0, 0), "z": Vector3(0, 0, 1)}})
	p["lh"] = {"p": Vector3(0.26, -0.21, 0.70), "x": Vector3(0.95, 0.1, -0.25), "z": Vector3(-0.1, 0.0, -1.0), "curl": 0.35}
	p["rh"] = {"p": Vector3(0.17, 0.27, 0.70), "x": Vector3(0.9, 0.0, -0.4), "z": Vector3(0.0, 0.1, -1.0), "curl": 0.35}
	return p
static func spot_kneel() -> Dictionary:
	return R.full({"pel": Vector3(-0.04, 0, SP), "pyaw": 0.10, "ppitch": -0.05, "cyaw": 0.05, "cpitch": -0.12, "hyaw": 0.0, "hpitch": -0.03,
		"fl": Vector3(0.30, -0.14, 0), "flyaw": -0.10, "fr": Vector3(-0.60, 0.17, 0.22), "fryaw": 0.10, "frpitch": -1.16, "kr": Vector3(0.75, 0.02, -0.75), "kl": Vector3(1.0, -0.14, 0.15),
		"rp": Vector3(0.10, 0.25, 0.95), "rd": Vector3(0.66, -0.36, -0.66), "ru": Vector3(0.6, 0.0, 0.8), "polel": Vector3(0.1, -0.6, -1.0), "poler": Vector3(-0.5, 0.8, -0.7)})

static func top(S: Array, a: int) -> float:
	var z := -9.0
	for i in range(a, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				z = maxf(z, w.z)
	return z
## Highest and lowest point of what was drawn from part a on, inside a box on the ground (x0, x1, y0, y1).
static func span(S: Array, a: int, x0: float, x1: float, y0: float, y1: float) -> Vector2:
	var o := Vector2(9, -9)
	for i in range(a, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				if w.x > x0 and w.x < x1 and w.y > y0 and w.y < y1:
					o = Vector2(minf(o.x, w.z), maxf(o.y, w.z))
	return o
static func crew(S: Array, T: Dictionary, h: float, pair := true, rear := true) -> void:
	var n := S.size()
	if rear:
		for i in 12:
			var p := V.seat_pose()
			p["hyaw"] = [0.0, 0.10, -0.08, 0.0, -0.12, 0.06][i % 6]
			p["root"] = up(h, C.seat(i))
			R.build(S, T, p)
		print("INFO seated top above floor %.2f" % (top(S, n) - h - C.FLOOR))
		var e := [9.0, 9.0, 0.0]      # walkway half width, then one robot's own width
		for i in range(n, S.size()):
			for fc in S[i].f:
				for w: Vector3 in fc.w:
					e[0] = minf(e[0], absf(w.y))
		var q: Array = []
		R.build(q, T, V.seat_pose())
		var lo := 9.0
		var hi := -9.0
		for pt in q:
			for fc in pt.f:
				for w: Vector3 in fc.w:
					lo = minf(lo, w.y)
					hi = maxf(hi, w.y)
		print("INFO walkway clear %.2f, robot width %.2f at pitch %.2f" % [2.0 * e[0], hi - lo, C.PITCH])
	if pair:
		n = S.size()
		var p := heavy_kneel()
		p["root"] = up(h, K.at(C.HD, -PI / 2))
		var o := {}
		U.heavy(S, T, p, o)
		print("INFO heavy top %.2f" % (top(S, n) - h - C.FLOOR))
		n = S.size()
		var s := spot_kneel()
		s["root"] = up(h, K.at(C.SD, PI / 2))
		U.spotter(S, T, s, {"plate": false})
		print("INFO spotter top %.2f" % (top(S, n) - h - C.FLOOR))
		print("INFO heavy reach l=%.2f r=%.2f" % [o.reach_l, o.reach_r])

## The stored gun, magazines, shells, drones and charges: the same models the pair and the squad use, at real size.
static func stores(S: Array, T: Dictionary, h: float, near := 0.0, guns := true, div := true) -> void:
	var Z := Vector3(0, 0, 1)
	if guns:
		H.rifle(S, B.fx(T, Vector3(0.42, C.GUNS[0][0], C.GUNS[0][2] + h), Vector3(0, 1, 0), Z), {"only": "body", "mag": false})
		H.rifle(S, B.fx(T, Vector3(0.42, C.GUNS[1][0] - 1.04, C.GUNS[1][2] + h), Vector3(0, 1, 0), Z), {"only": "barrel"})
	var pg := M.part(S, 6)
	for e: float in [-1.0, 1.0]:      # shells standing in the spotter's dock, four either side of the pack
		for k in 4:
			H.shell(pg, B.fx(T, Vector3(C.SD.x + e * (0.155 + 0.072 * k), C.SD.y - 0.54, C.FLOOR + 0.985 + h), Z, Vector3(1, 0, 0)))
	if div:
		for i in 3:      # heavy's side: magazines, ready to grab
			for k in 5:
				H.magazine(S, B.fx(T, Vector3(-1.30, -0.86 - k * 0.155, 2.05 + 0.44 * i + 0.29 + h), Vector3(1, 0, 0), Z))
		var pt := M.part(S, 6)
		for k in 10:     # spotter's side: ten loose shells to refill the pack, standing up
			H.shell(pt, B.fx(T, Vector3(-1.25 - 0.10 * (k % 2), 0.86 + k * 0.072, 2.01 + h), Z, Vector3(1, 0, 0)))
		for i in 2:      # spare drones
			for k in 4:
				U.wisp(S, B.fx(T, Vector3(-1.29, 0.88 + k * 0.20, 2.87 + 0.30 * i + h), Vector3(1, 0, 0), Z), 1.0)
	if near >= 0.0:      # charges by the ramp
		var ty := ["frag", "breach", "emp", "smoke", "thermite"]
		for i in 2:
			for k in 6:
				G.charge(S, T, {"p": Vector3(-6.66 + k * 0.155, -0.90, 2.41 + 0.32 * i + h), "x": Z, "z": Vector3(0, 1, 0)}, ty[(i * 2 + k) % 5])

## First pairs going out: x along the car, feet set on the ramp or floor under them.
static func ground_z(x: float, h: float) -> float:      # floor, ramp, sand
	var hx := C.XT - 0.01
	if x > hx:
		return C.FLOOR + h
	return maxf(0.0, 1.62 + h + 0.035 - (hx - x) * tan(C.ramp_ang({"heave": h})))
static func walker(x: float, y: float, h: float, low: float, side: float, ay: float) -> Dictionary:
	var p := R.combat(0.0) if low < 0.05 else {"pel": Vector3(-0.10, 0, 0.945 - low), "pyaw": 0.20, "ppitch": -0.42, "cyaw": 0.30, "cpitch": -0.72, "hyaw": 0.02, "hpitch": -0.12, "hroll": 0.14,
		"hoff": Vector3(0.050, 0.055, -0.045), "fl": Vector3(0.27, -0.12, 0), "fr": Vector3(-0.31, 0.15, 0), "flyaw": -0.04, "fryaw": 0.30, "lgrip": 0.63, "cl": "flat", "cr": "flat",
		"polel": Vector3(0.15, -0.30, -1.0), "poler": Vector3(-0.25, 0.42, -1.0)}
	var a: float = side * 0.30
	p["fl"] = Vector3(0.27 if a > 0 else -0.28, -0.12, 0)
	p["fr"] = Vector3(-0.31 if a > 0 else 0.26, 0.15, 0)
	var z0 := ground_z(x, h)
	for k in ["l", "r"]:
		var f: Vector3 = p["f" + k]
		var z := ground_z(x - f.x, h)
		p["f" + k] = Vector3(f.x, f.y, z - z0)
		if x - f.x < C.XT and z > 0.02:
			p["f" + k + "pitch"] = -C.ramp_ang({"heave": h})
	var mz: float = (p.fl.z + p.fr.z) * 0.5
	p["pel"] = (p.pel as Vector3) + Vector3(0, 0, mz)
	p = R.sight(R.full(p), Vector3(1, 0, 0))
	p["root"] = K.at(Vector3(x, y, z0), PI + ay)
	return p
static func leaving(S: Array, T: Dictionary, h: float) -> void:
	var L := [[-11.2, -2.75, 0.0, 1.0, -0.75], [-12.3, 1.30, 0.0, -1.0, 0.45], [-10.35, -0.62, 0.0, -1.0, 0.0], [-10.05, 0.60, 0.0, 1.0, 0.0], [-8.35, -0.46, 0.14, 1.0, 0.0], [-8.05, 0.46, 0.14, -1.0, 0.0], [-6.80, -0.44, 0.30, -1.0, 0.0], [-6.35, 0.40, 0.30, 1.0, 0.0], [-5.30, 0.0, 0.30, -1.0, 0.0]]
	for q: Array in L:
		var n := S.size()
		R.build(S, T, walker(q[0], q[1], h, q[2], q[3], q[4]))
		if q[0] > C.XT:
			print("INFO leaving, top above floor %.2f (opening 1.53)" % (top(S, n) - h - C.FLOOR))
	for i in 12:      # the ones still seated
		if i in [0, 1, 6]:      # nine are out of their seats, twelve in all
			var p := V.seat_pose()
			p["root"] = up(h, C.seat(i))
			R.build(S, T, p)

static func props(S: Array, T: Dictionary, _t: float) -> void:
	var st := K.env("VSTAGE")
	var kneel := -0.30
	match st:
		"closed": C.mastodon(S, T, {"tyaw": 0.0, "dgel": -0.12, "light": "red"})
		"six": C.mastodon(S, T, {"mid": true, "dgel": -0.12, "light": "red"})
		"missiles": C.mastodon(S, T, {"tyaw": -0.42, "elev": 0.12, "mis": 1.0, "mast": 1.0, "dgyaw": 0.3, "dgel": -0.35})
		"open":
			C.mastodon(S, T, {"heave": kneel, "ramp": 1.0, "door": 1.0, "dgel": -0.45, "mast": 1.0, "tyaw": -0.25})
			crew(S, T, kneel)
			stores(S, T, kneel)
		"exit":
			C.mastodon(S, T, {"heave": kneel, "ramp": 1.0, "door": 1.0, "dgel": -0.45, "mast": 1.0, "tyaw": 2.75, "light": "off"})
			leaving(S, T, kneel)
			crew(S, T, kneel, true, false)
			stores(S, T, kneel)
		"cut_exit":
			C.mastodon(S, T, {"heave": kneel, "ramp": 1.0, "light": "off", "cut": {"near": -1.0, "front": true, "div": false}})
			leaving(S, T, kneel)
			crew(S, T, kneel, true, false)
			stores(S, T, kneel, -1.0, true, false)
		"cut_left", "cut_right", "cut_left_empty":
			var n := -1.0 if st.begins_with("cut_left") else 1.0
			C.mastodon(S, T, {"heave": kneel, "ramp": 1.0, "cut": {"near": n, "front": true, "div": false}})
			if not st.ends_with("empty"):
				crew(S, T, kneel)
			stores(S, T, kneel, n, true, false)
		"cut_front":
			C.mastodon(S, T, {"heave": 0.0, "cut": {"near": -1.0, "front": false}})
			crew(S, T, 0.0)
			stores(S, T, 0.0, -1.0, false)
		"dock_heavy", "dock_spotter", "dock_heavy_empty", "dock_spotter_empty":      # one dock alone, seen from its door
			var hv := st.begins_with("dock_heavy")
			var o: Vector3 = C.HD if hv else C.SD
			var full := not st.ends_with("empty")
			var A := M.sub(T, Vector3(-o.x, -o.y, -C.FLOOR))
			C._dock(S, A, o, -PI / 2 if hv else PI / 2, 0.53 if hv else 0.45, 1.98 if hv else 1.72, hv, 1.0 if full else 0.0)
			if full:
				var p := heavy_kneel() if hv else spot_kneel()
				p["root"] = K.at(Vector3.ZERO, -PI / 2 if hv else PI / 2)
				if hv:
					var n := S.size()
					U.heavy(S, T, p, {})
					print("INFO heavy shoulders, low/high: ", span(S, n, 0.23, 0.40, -0.12, 0.10), span(S, n, -0.40, -0.23, -0.12, 0.10), " lowest ", span(S, n, -9, 9, -9, 9).x)
				else:
					var n := S.size()
					U.spotter(S, T, p, {"plate": false})
					print("INFO spotter knee ", span(S, n, -0.40, 0.0, -0.1, 0.25).x, " tubes high ", span(S, n, -0.17, 0.03, -0.38, -0.18).y, " lowest ", span(S, n, -9, 9, -9, 9).x)
			if not hv:
				var pg := M.part(S, 6)
				for e: float in [-1.0, 1.0]:
					for k in 4:
						H.shell(pg, B.fx(T, Vector3(e * (0.155 + 0.072 * k), -0.54, 0.985), Vector3(0, 0, 1), Vector3(1, 0, 0)))
		"door_gun": C._door_gun(S, M.sub(T, Vector3(0.42, -1.6, -3.4)), 1.0, {"dgel": -0.22, "dgyaw": -0.25}, true)
		"mast_up": C._mast(S, M.sub(T, Vector3(2.66, 0.78, -3.6)), 1.0, true)
		"turret_low": C.turret(S, M.sub(T, -C.TC), {"elev": 0.05}, true)
		"turret_up": C.turret(S, M.sub(T, -C.TC), {"elev": 0.16, "mis": 1.0}, true)
