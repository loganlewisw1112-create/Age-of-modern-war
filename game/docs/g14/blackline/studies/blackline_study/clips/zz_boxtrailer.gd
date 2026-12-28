extends RefCounted
## Study stills of the Atlas box trailer for the Blackline. VSTAGE picks the scene, VFOC = "x,y,z" puts that point at the middle.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const G = preload("../gear.gd")
const H = preload("../breaker_gun.gd")
const U = preload("../support.gd")
const Q = preload("zz_mastodon.gd")
const SP = preload("zz_lifeline.gd")
const X = preload("../../atlas_blackline_trailer/trailer.gd")
const Y = preload("../../atlas_blackline_trailer/ht90.gd")
const N = preload("../../atlas_blackline_trailer/ring_gun.gd")
const D = preload("../../atlas_blackline_trailer/mechanic.gd")
const V = preload("../../atlas_blackline_trailer/flight.gd")
const M = R.M
const LEN := 1.0

static func info() -> Dictionary:
	return {"title": "Atlas box trailer study", "len": LEN, "loop": false, "cw": 40, "ch": 30, "py": 0.75}
static func squad(_t: float) -> Array:
	return []
static func ext(S: Array, a: int) -> Array:
	var lo := Vector3(99, 99, 99)
	var hi := -lo
	for i in range(a, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				lo = lo.min(w)
				hi = hi.max(w)
	return [lo, hi]

static func docked(S: Array, T: Dictionary, which: Array) -> void:
	var n := S.size()
	var g := 9.0
	for i: int in which:
		var p := K.rack_pose([0.0, 0.03, -0.02, 0.02][i % 4])
		p["hyaw"] = [0.0, 0.08, -0.07, 0.05, 0.0][i % 5]
		p["root"] = X.dock(i)
		R.build(S, T, p)
	for i in range(n, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				g = minf(g, absf(w.y))
	var e := ext(S, n)
	print("INFO docked top %.2f above floor, walkway clear %.2f, widest %.2f (wall 1.78)" % [e[1].z - X.FL, 2.0 * g, maxf(e[1].y, -e[0].y)])

static func pair(S: Array, T: Dictionary, which := 3) -> void:
	var hs: Array = []
	if which & 1:
		var n := S.size()
		var p := Q.heavy_kneel()
		p["fl"] = Vector3(0.24, -0.17, 0)
		p["lh"].p = Vector3(0.21, -0.23, 0.70)
		p["root"] = K.at(X.HD, PI)
		U.heavy(S, T, p, {})
		var e := ext(S, n)
		print("INFO heavy top %.2f, x %.2f..%.2f, y %.2f..%.2f" % [e[1].z - X.FL, e[0].x, e[1].x, e[0].y, e[1].y])
	if which & 2:
		var n := S.size()
		var s := Q.spot_kneel()
		s["rd"] = Vector3(0.24, -0.42, -0.86)
		s["fl"] = Vector3(0.25, -0.14, 0)
		s["root"] = K.at(X.SD, PI)
		U.spotter(S, T, s, {"plate": false})
		var e := ext(S, n)
		print("INFO spotter top %.2f, x %.2f..%.2f, y %.2f..%.2f" % [e[1].z - X.FL, e[0].x, e[1].x, e[0].y, e[1].y])

static func charges(S: Array, T: Dictionary) -> void:
	var ty := ["frag", "breach", "emp", "smoke", "thermite"]
	for i in 2:
		for k in 4:
			G.charge(S, T, {"p": Vector3(X.MX - 0.30 + k * 0.20, -X.IW + 0.09, X.FL + 0.21 + 0.34 * i), "x": Vector3(0, 0, 1), "z": Vector3(0, 1, 0)}, ty[(i * 2 + k) % 5])

## The heavy's gun in two halves, muzzles up, and its magazines. side 0 = both walls.
static func gun_halves(S: Array, T: Dictionary, side := 0.0) -> void:
	if side <= 0.0:
		H.rifle(S, B.fx(T, X.GB, Vector3(0, 0, 1), Vector3(1, 0, 0)), {"only": "body", "mag": false})
		for k in 6:
			H.magazine(S, B.fx(T, Vector3(7.33 + 0.49 * (k % 2), -X.IW + 0.07 + 0.11 * (k / 2), X.FL + 1.06), Vector3(1, 0, 0), Vector3(0, 0, 1)))
	if side >= 0.0:
		H.rifle(S, B.fx(T, X.GF - Vector3(0, 0, 1.04), Vector3(0, 0, 1), Vector3(-1, 0, 0)), {"only": "barrel"})

## A spare robot arm on the lower shelf of the mechanics' corner.
static func spares(S: Array, T: Dictionary) -> void:
	SP.piece(S, T, "arml", Vector3(X.MX, X.IW - 0.115, X.FL + 0.09), 0.0)

static func mechs(S: Array, T: Dictionary, which: Array) -> void:
	for s: float in which:
		D.mechanic(S, M.sub(T, Vector3(X.MX, s * (X.IW - 0.012), X.FL + 1.32), -s * PI / 2.0), 0.0)

static func hitched(S: Array, T: Dictionary, st := 0.0, yaw := 0.0) -> void:
	var C := M.sub(M.sub(T, Vector3(X.KX, 0, 0), yaw), Vector3(-Y.HX, 0, 0))
	Y.tractor(S, C, {"steer": st, "plain": true})
	if yaw == 0.0:
		Y.hoses(S, C, Vector3(X.XF + 0.12 + Y.HX - X.KX, 0, 2.15))

static func gunner(S: Array, T: Dictionary, a: Dictionary) -> void:
	var p := N.gunner(T, a)
	var n := S.size()
	var F := R.frames(p)
	for k in ["l", "r"]:
		print("INFO gunner arm %s reach %.2f" % [k, (F["shoulder_" + k] as Vector3).distance_to(p[k + "h"].p) / 0.61])
	R.build(S, T, p)
	var e := ext(S, n)
	print("INFO platform %.2f above floor, gunner top %.2f over roof, eye %s" % [N.platform(float(a.get("gel", 0.0))) - X.FL, e[1].z - X.RT, R.eye(p)])

static func walker(x: float, y: float, side: float, ay: float, z0 := -1.0, dir := PI) -> Dictionary:      # weapon up, moving off the ramp
	var p := R.combat(0.0)
	var a: float = side * 0.30
	p["fl"] = Vector3(0.27 if a > 0 else -0.28, -0.12, 0)
	p["fr"] = Vector3(-0.31 if a > 0 else 0.26, 0.15, 0)
	var on := z0 < 0.0
	if on:
		z0 = X.ramp_z(x)
		for k in ["l", "r"]:
			var f: Vector3 = p["f" + k]
			var z := X.ramp_z(x - f.x)
			p["f" + k] = Vector3(f.x, f.y, z - z0)
			if x - f.x < X.XR and z > 0.02:
				p["f" + k + "pitch"] = -X.ramp_ang()
		p["pel"] = (p.pel as Vector3) + Vector3(0, 0, (p.fl.z + p.fr.z) * 0.5)
	p = R.sight(R.full(p), Vector3(1, 0, 0))
	p["root"] = K.at(Vector3(x, y, z0), dir + ay)
	return p

## Coming down the side steps: front foot one tread lower than the back foot.
static func stepper(s: float, i: int, x: float) -> Dictionary:
	var p := R.combat(0.0)
	var a := X.tread(i)
	var b := X.tread(i - 1) if i > 0 else Vector2(X.OW - 0.10, X.FL)
	var m := (a + b) * 0.5
	p["fl"] = Vector3(a.x - m.x, -0.12, a.y - b.y)
	p["fr"] = Vector3(b.x - m.x, 0.14, 0.0)
	p["fryaw"] = 0.25
	p["pel"] = Vector3(0.0, 0, 0.945 + (a.y - b.y) * 0.62)
	p = R.sight(R.full(p), Vector3(1, 0, 0))
	p["root"] = K.at(Vector3(x, s * m.x, b.y), s * PI / 2)
	return p

static func props(S: Array, T: Dictionary, _t: float) -> void:
	var fo := K.env("VFOC", "3.4,0,0").split(",")
	scene(S, T, K.env("VSTAGE"))
	K.move(S, 0, Transform3D(Basis.IDENTITY, -Vector3(float(fo[0]), float(fo[1]), 0.0)))      # shadows stay on the ground

static func scene(S: Array, T: Dictionary, st: String) -> void:
	match st:
		"closed":
			hitched(S, T)
			X.trailer(S, T, {})
			print("INFO whole rig ", ext(S, 0))
		"turn":
			hitched(S, T, -0.35, -0.55)
			X.trailer(S, T, {})
		"tractor": Y.tractor(S, T, {"plain": true})
		"alone": X.trailer(S, T, {"legs": 1.0})
		"empty":
			X.trailer(S, T, {"cut": {"near": -1.0}, "ramp": 1.0, "clamp": 0.0})
		"cut_left", "cut_right":
			var n := -1.0 if st == "cut_left" else 1.0
			hitched(S, T)
			X.trailer(S, T, {"cut": {"near": n}, "ramp": 1.0})
			docked(S, T, range(24))
			pair(S, T)
			mechs(S, T, [-n])
			gun_halves(S, T, -n)
			if n > 0.0:
				charges(S, T)
			else:
				spares(S, T)
		"route":      # one mechanic at several points of its checked flight
			X.trailer(S, T, {"cut": {"near": -1.0}, "ramp": 1.0})
			docked(S, T, range(24))
			pair(S, T)
			gun_halves(S, T, 1.0)
			spares(S, T)
			mechs(S, T, [1.0])
			var l := V.launch(1.0)
			var a := V.aft(1.0)
			var f := V.fore(1.0)
			for q: Dictionary in [l[6], a[14], a[a.size() / 3 + 6], a[a.size() * 2 / 3 + 3], a[-1], f[f.size() * 2 / 5], f[-14]]:
				V.draw(S, T, q, 0.4)
		"far":
			X.trailer(S, T, {"cut": {"near": -1.0}, "nodock": true})
			docked(S, T, range(12, 24))
			pair(S, T, 2)
			gun_halves(S, T, 1.0)
			spares(S, T)
			mechs(S, T, [1.0])
		"push", "gap":      # coming out of the wall; passing the spotter under the stowed gun
			X.trailer(S, T, {"cut": {"near": -1.0}, "nodock": true})
			docked(S, T, range(12, 24))
			pair(S, T, 2)
			spares(S, T)
			var f := V.fore(1.0)
			var q: Dictionary = V.launch(1.0)[-1] if st == "push" else f[0]
			if st == "gap":
				for g: Dictionary in f:
					if absf(g.p.x - 5.95) < absf(q.p.x - 5.95):
						q = g
			V.draw(S, T, q, 0.4)
		"ammo":      # one dock empty, so the magazines on the wall show
			var cl: Array = []
			for i in 24:
				cl.append(0.0 if i == 14 else 1.0)
			X.trailer(S, T, {"cut": {"near": -1.0}, "nodock": true, "nopair": true, "nolift": true, "clamp": cl})
			docked(S, T, [12, 13, 15, 16, 17])
		"store", "stowed":      # ammunition locker, fire bottles; the heavy, its dock and the roof gun are left out
			X.trailer(S, T, {"cut": {"near": 1.0}, "nodock": true, "nopair": true, "nolift": true, "shutter": 0.82 if st == "store" else 0.0})
			gun_halves(S, T, -1.0)
			charges(S, T)
			mechs(S, T, [-1.0])
		"power":
			X.trailer(S, T, {"cut": {"near": -1.0}, "nodock": true, "nopair": true, "nolift": true})
		"park":      # left alone, truck gone: generator and battery lockers open to show them
			X.trailer(S, T, {"legs": 1.0, "nose": 1.0, "locker": 1.0})
		"fix":
			X.trailer(S, T, {"cut": {"near": -1.0}, "nodock": true, "nopair": true, "nolift": true})
			docked(S, T, [12, 13])
			spares(S, T)
			mechs(S, T, [1.0])
		"work": work(S, T)
		"exit":
			var a := {"ramp": 1.0, "door": 1.0, "gun": 1.0, "gyaw": 2.75, "gel": -0.03, "smoke": 1.0, "light": "off"}
			hitched(S, T)
			var cl: Array = []
			for i in 24:
				cl.append(1.0 if i % 12 < 5 else 0.0)
			a["clamp"] = cl
			X.trailer(S, T, a)
			docked(S, T, [0, 1, 2, 3, 4, 12, 13, 14, 15, 16])
			pair(S, T)
			gunner(S, T, a)
			gun_halves(S, T)
			charges(S, T)
			spares(S, T)
			for q: Array in [[-16.4, 2.6, 1.0, 0.45], [-15.6, -4.0, -1.0, -0.60], [-14.9, 0.5, 1.0, 0.10], [-13.5, -1.9, -1.0, -0.25], [-11.6, 0.55, 1.0, 0.0], [-10.3, -0.55, -1.0, 0.0], [-8.9, 0.50, 1.0, 0.0]]:
				R.build(S, T, walker(q[0], q[1], q[2], q[3]))
			for s: float in [-1.0, 1.0]:
				R.build(S, T, stepper(s, 2, 4.98))
				R.build(S, T, walker(4.1, s * 4.7, 1.0, s * -0.35, 0.0, s * PI / 2))
				R.build(S, T, walker(6.3, s * 5.5, -1.0, s * 0.35, 0.0, s * PI / 2))
		"gun", "gunclose":
			var a := {"gun": 1.0, "gyaw": -0.62, "gel": 0.0, "smoke": 1.0}
			if st == "gun":
				hitched(S, T)
			X.trailer(S, T, a)
			gunner(S, T, a)

## The mechanic out in the walkway, mending the third robot on the right wall.
static func work(S: Array, T: Dictionary) -> void:
	X.trailer(S, T, {"cut": {"near": -1.0}, "nodock": true})
	docked(S, T, range(12, 24))
	pair(S, T, 2)
	gun_halves(S, T, 1.0)
	spares(S, T)
	var at := X.dock(12).origin
	var o := Vector3(at.x + 0.86, 0.72, X.FL + 1.42)      # hovering beside its shoulder, eye toward the work
	var F := M.sub(T, o, PI)
	var hit := Vector3(at.x + 0.25, X.DY - 0.12, X.FL + 1.63)      # the top of the robot's shoulder
	var l := hit - o
	var tip := Vector3(-l.x, -l.y, l.z)
	D.mechanic(S, F, 1.0, tip + Vector3(-0.02, 0.10, 0.13), tip, 0.4)      # its left hand is on the wall side here
	var s := M.part(S, 6)
	var c := M.wm(T, hit)
	R.puff(s, c, 0.09, Color(0.72, 0.88, 1.0, 0.30))
	R.puff(s, c, 0.040, Color(0.90, 0.97, 1.0, 0.95))
	R.sparks(S, T, c, 0.10, 9, 1.6, Vector3(0.6, -0.5, 0.2), 0.45, 5)
