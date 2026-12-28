extends RefCounted
## Fast low run-in over hostile ground: soldiers in sandbag nests shoot up at the ship, a shoulder missile chases it and is fooled by the flares, two banked turns,
## nose gun and rear guns answer with short aimed bursts, then it levels out, lifts its nose and brakes to a hover over the arrival point.
const FX = preload("../ship_fx.gd")
const R = preload("../rig.gd")
const K = preload("../veh_kit.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const UP := Vector3(0, 0, 1)
const LEN := 13.0
static func info() -> Dictionary:
	return {"title": "Dropship run-in", "len": LEN, "loop": false, "cw": 460, "ch": 300, "px": 0.485, "py": 0.725, "views": [315, 0], "K": 4}
const SPEED := [[0, 31.0, 0], [8.4, 30.0, 0], [9.2, 27.0, 0], [11.6, 5.0, 0], [12.6, 1.0, 0], [14.5, 0.2, 0]]      # time, m/s
const TURN := [[0, 0.0, 0], [1.9, 0.0, 0], [4.9, 40.0, 0], [5.3, 40.0, 0], [8.6, -10.0, 0], [14.5, -11.0, 0]]    # time, heading
const HIGH := [[0, 8.0, 0], [2.2, 7.0, 0], [3.5, 6.0, 0], [5.0, 7.5, 0], [7.6, 7.3, 0], [9.0, 7.0, 0], [10.8, 8.7, 0], [12.6, 6.9, 0], [14.5, 6.6, 0]]
static func P() -> Dictionary:
	if FX._paths.has("run_in"):
		return FX._paths["run_in"]
	var ks: Array = []
	var p := Vector2.ZERO
	p.x = -31.0 * 3.0
	for i in int((14.6 + 3.0) / 0.02):
		var t := -3.0 + i * 0.02
		if i % 10 == 0:
			ks.append([t, p.x, p.y, FX._track(HIGH, 1, t, false, false), FX._track(TURN, 1, t, false, false)])
		var a := deg_to_rad(FX._track(TURN, 1, t, false, false))
		p += Vector2(cos(a), sin(a)) * FX._track(SPEED, 1, t, false, false) * 0.02
	return FX.path("run_in", ks, LEN, {"in": true, "out": true, "travel": true, "mass": 0.34, "bank": 0.95, "nose": 0.8})
static func ground(t: float) -> Vector2: return FX.travel(P(), t)

# ------------------------------------------------------------------ who is where
## Nests: "at" = [clip time, metres ahead of the ship, metres to its right] at that moment; "gun" and "burst" = who silences it and when; "men" = places behind the bags; "from" = when they open fire
const NESTS := [
	{"at": [1.20, 17.0, 9.0], "gun": "chin", "burst": [1.12, 4], "men": [[0.0, -0.9], [0.1, 0.1], [0.0, 1.1]], "from": 0.35},
	{"at": [3.45, -6.8, 15.2], "gun": "rear_r", "burst": [3.32, 5], "men": [[0.0, -0.6], [0.0, 0.6]], "from": 2.55},
	{"at": [4.95, 14.5, 4.0], "gun": "chin", "burst": [4.62, 4], "men": [[0.0, -1.0], [0.1, 0.0], [0.0, 1.0]], "from": 4.15},
	{"at": [7.20, 2.0, -31.0], "gun": "rear_l", "burst": [6.98, 6], "men": [[0.0, -1.1], [0.1, 0.0], [0.0, 1.0]], "from": 5.75},
	{"at": [6.10, 9.0, 10.5], "gun": "", "burst": [99.0, 0], "men": [[0.0, -0.5], [0.0, 0.6]], "from": 5.55},
	{"at": [9.35, 13.0, -19.0], "gun": "chin", "burst": [9.16, 5], "men": [[0.0, -0.6], [0.0, 0.6]], "from": 8.35}]
const RATE := 0.095
const MISSILE := {"t0": 1.52, "at": [1.52, 1.0, 13.6], "flare": 2, "age": 0.30}
const FLARES := [2.05, 2.17, 2.30, 2.42, 2.55, 2.68, 2.80, 2.93, 5.95, 6.08, 6.20, 6.33, 6.46, 6.58]
## shots that strike the hull: nest, clip time of the hit, place and face in the drawing's units
const HITS := [[1, 3.08, Vector3(2.0, 1.45, 0.7), Vector3(0, 1, 0)], [1, 3.17, Vector3(1.3, 1.42, 0.9), Vector3(0, 1, 0)], [4, 6.12, Vector3(5.4, 5.62, 0.9), Vector3(0, 1, 0)], [4, 6.21, Vector3(4.6, 5.62, 1.0), Vector3(0, 1, 0)], [4, 6.32, Vector3(-0.6, 1.5, 0.3), Vector3(0, 1, -0.2)], [2, 4.72, Vector3(8.4, 0.9, 0.0), Vector3(0.3, 1, 0)]]

static var _c := {}

static func spot(q: Array) -> Vector3:      # "at" -> world point
	var g := ground(q[0])
	var a := FX._v(P(), "yaw", q[0])
	return Vector3(g.x + cos(a) * float(q[1]) - sin(a) * float(q[2]), g.y + sin(a) * float(q[1]) + cos(a) * float(q[2]), 0)

static func sh(t: float) -> Vector3:      # what turns a world point into a point of the picture
	var g := ground(t)
	return Vector3(-g.x, -g.y, 0)

static func nest(i: int) -> Dictionary:
	if not _c.has("n%d" % i):
		var n: Dictionary = (NESTS[i] as Dictionary).duplicate(true)
		n["p"] = spot(n.at)
		var sp: Vector3 = Vector3(ground(float(n.from) + 0.6).x, ground(float(n.from) + 0.6).y, 0) - (n.p as Vector3)
		n["yaw"] = atan2(sp.y, sp.x)      # the bags face the way the ship comes from
		n["times"] = []
		for k in int(n.burst[1]):
			n.times.append(float(n.burst[0]) + RATE * k)
		_c["n%d" % i] = n
	return _c["n%d" % i]

static func man(i: int, j: int) -> Vector3:
	var n := nest(i)
	var o: Array = n.men[j]
	return (n.p as Vector3) + Basis(UP, n.yaw) * Vector3(float(o[0]) - 0.45, o[1], 0)

static func struck(i: int, k: int) -> Vector3:      # where shell k of the burst lands: walks along the line of men
	var n := nest(i)
	var m := man(i, k % (n.men as Array).size())
	return m + Vector3(FX.hs(k, i) - 0.5, FX.hs(k, i + 4.0) - 0.5, 0) * 0.7 + UP * (0.15 + 0.5 * FX.hs(k, i + 9.0))

static func gun_state(t: float) -> Dictionary:
	return FX.fly(P(), t, {"gear": R.ss(11.0, 12.7, t), "dim": 1.0 - 0.34 * (R.ss(5.7, 6.1, t) - R.ss(8.2, 8.6, t))})

static func state(t: float) -> Dictionary:
	var st := gun_state(t)
	var s := sh(t)
	var row := func(i: int, lead: float) -> Array: return [float(NESTS[i].burst[0]) - lead, nest(i).p + UP * 0.6, 0.5]
	var chin: Array = [[-1.0, Vector2(0.25, -0.35), 0.5], row.call(0, 0.62), [1.50, Vector2(-0.3, -0.30), 1.1], row.call(2, 0.75), [5.02, Vector2(0.9, -0.35), 0.9], [7.2, Vector2(-0.5, -0.35), 0.8], row.call(5, 0.8), [9.9, Vector2(0.0, -0.45), 0.8], [10.9, Vector2(0.7, -0.5), 0.8], [11.9, Vector2(-0.6, -0.5), 0.9]]
	var rr: Array = [[0.6, Vector2(PI * 0.80, -0.03), 0.8], [2.0, Vector2(PI * 0.62, 0.0), 0.6], row.call(1, 0.62), [4.0, Vector2(PI * 0.85, -0.1), 0.8], [5.3, Vector2(PI * 0.62, 0.05), 0.95], [6.7, Vector2(PI * 0.86, -0.3), 0.7], [9.4, Vector2(PI * 0.9, -0.35), 0.8], [11.2, Vector2(PI * 0.55, -0.02), 0.9]]
	var rl: Array = [[0.9, Vector2(-PI * 0.80, -0.03), 0.8], [2.6, Vector2(-PI * 0.95, -0.2), 0.8], [5.0, Vector2(-PI * 0.7, 0.0), 0.7], row.call(3, 0.85), [7.8, Vector2(-PI * 0.9, -0.2), 0.8], [9.8, Vector2(-PI * 0.95, -0.4), 0.8], [11.6, Vector2(-PI * 0.55, -0.02), 0.9]]
	st["guns"] = {"chin": FX.track("chin", chin, t, st, s), "rear_r": FX.track("rear_r", rr, t, st, s), "rear_l": FX.track("rear_l", rl, t, st, s)}
	return st

# ------------------------------------------------------------------ the soldiers
static func lead(i: int, j: int, t: float) -> Vector3:      # world point a man aims at: a little behind the ship, never far enough ahead
	var m := man(i, j) + UP * 1.4
	var d := 0.10
	for k in 2:
		var st := gun_state(t + d)
		d = FX.fly_time(m, (st.X as Transform3D).origin + UP * 5.0 - sh(t + d))
	var X: Transform3D = gun_state(t + d).X
	return X * Vector3(-4.0 - 3.0 * sin(t * 5.0 + j * 2.0), 2.5 * sin(t * 7.0 + j), 4.2 + 2.0 * sin(t * 3.7 + j * 1.3)) - sh(t + d)

static func aiming(i: int, j: int, t: float) -> Dictionary:      # shouldered, leaning back to follow the ship
	var at := man(i, j)
	var d := lead(i, j, t) - at - UP * 1.4
	var e := clampf(atan2(d.z, Vector2(d.x, d.y).length()), 0.0, 1.15)
	var p := V.aim()
	var c := Vector3(-0.02, 0.02, 1.36)
	var b := Basis(Vector3(0, 1, 0), -e)
	p["rp"] = c + b * ((p.rp as Vector3) - c) + Vector3(-0.05, 0, 0.02) * e
	p["rd"] = b * Vector3(1, 0, 0)
	p["ru"] = b * UP
	p["cpitch"] = -0.20 + 0.42 * e
	p["ppitch"] = -0.05 + 0.15 * e
	p["hpitch"] = -0.10 + 0.92 * e
	p["pel"] = (p.pel as Vector3) + Vector3(0.05 * e, 0, -0.03 * e)
	p["root"] = V.place(atan2(d.y, d.x), at)
	return p

static func fallen(i: int, j: int) -> Array:      # [time he is hit, list of poses]
	var key := "f%d_%d" % [i, j]
	if not _c.has(key):
		var n := nest(i)
		if float(n.burst[0]) > 90.0:
			_c[key] = [99.0, []]
		else:
			var t0: float = float(n.times[j]) + 0.045 + 0.02 * j
			var from := struck(i, j) + UP * 0.2
			var w := man(i, j) + UP * 1.0 - from
			w = (Vector3(w.x, w.y, 0).normalized() * 0.4 + (Basis(UP, n.yaw) * Vector3(-1, 0, 0))).normalized()
			var a := aiming(i, j, t0)
			_c[key] = [t0, V.ragdoll(a, {"all": w * 2.6 + UP * 1.5, "crown": w * 1.6}, 1.6, {"tone": 0.3, "fade": 0.3}), V.toss(V.gun_x(a), w * 1.7 + UP * 1.2, Vector3(1.5 - j, 3.0 - j, 1.0 + 0.6 * i), 1.6)]
	return _c[key]

static func shots_of(i: int) -> Array:      # [time, man, hit index or -1] of everything a nest fires
	var key := "s%d" % i
	if not _c.has(key):
		var o: Array = []
		for j in (NESTS[i].men as Array).size():
			var end: float = minf(float(fallen(i, j)[0]), float(NESTS[i].from) + 2.6)
			var t: float = float(NESTS[i].from) + 0.17 * j
			var k := 0
			while t < end - 0.02:
				o.append([t, j, -1])
				k += 1
				t += 0.10 if k % 4 != 0 else 0.34 + 0.08 * j
		for h in HITS.size():
			if int(HITS[h][0]) == i:
				var hp := hit_world(h, HITS[h][1])
				o.append([float(HITS[h][1]) - FX.fly_time(man(i, 0) + UP * 1.4, hp), 0, h])
		_c[key] = o
	return _c[key]

static func hit_world(h: int, t: float) -> Vector3:
	return (gun_state(t).X as Transform3D) * FX.tp(HITS[h][2]) - sh(t)

static func near(p: Vector3, m := 27.0) -> bool:      # inside the picture or close to it (p in the picture)
	return absf(p.x) < m and p.y > -46.0 and p.y < 27.0 and p.length() < 48.0

# ------------------------------------------------------------------ the land
static func rock(S: Array, T: Dictionary, c: Vector3, r: float, h: float, sd: int) -> void:
	var pt := M.part(S, 0)
	var rp: Array = [Color8(52, 54, 48), Color8(74, 77, 69), Color8(96, 99, 90), Color8(118, 121, 110), Color8(138, 141, 129), Color8(164, 166, 152)]
	var rows: Array = []
	for q: Array in [[1.0, 0.0], [0.92, 0.45], [0.55, 1.0]]:
		var a: Array = []
		for k in 7:
			var an := TAU * k / 7.0 + sd
			var w := r * float(q[0]) * (0.75 + 0.45 * FX.hs(k, sd))
			a.append(c + Vector3(cos(an) * w, sin(an) * w * 0.8, h * float(q[1]) * (0.85 + 0.3 * FX.hs(k, sd + 3))))
		rows.append(a)
	for i in 2:
		for k in 7:
			var j := (k + 1) % 7
			K.fc(pt, T, [rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k]], c + UP * h * 0.3, rp)
	var m := c + UP * h
	for k in 7:
		M.face(pt, T, [rows[2][k], rows[2][(k + 1) % 7], m], c, rp)

static func land() -> Array:      # [kind, place, turn, size, seed] scattered along the whole route, clear of the nests
	if _c.has("land"):
		return _c.land
	var o: Array = []
	var t := -1.2
	for k in 300:
		t += 0.056 * 31.0 / maxf(FX._track(SPEED, 1, t, false, false), 14.0)
		var t1 := minf(t, 11.0)
		var side := (FX.hs(k, 2.0) - 0.62) * 62.0
		var p := spot([t1, (FX.hs(k, 5.0) - 0.5) * 6.0 + (FX.hs(k, 6.0) * 34.0 - 12.0 if t > 10.4 else 0.0), side])
		var g := ground(12.9)
		var h0 := (p - Vector3(g.x, g.y, 0)).rotated(UP, -FX._v(P(), "yaw", 12.9))
		var free := absf(h0.x) > 13.0 or absf(h0.y) > 9.5      # the arrival spot is clear
		for i in NESTS.size():
			if p.distance_to(nest(i).p) < 4.5:
				free = false
		for q: Array in o:
			if p.distance_to(q[1]) < (6.5 if int(q[0]) != 0 else 3.2):
				free = false
		if free:
			var h := FX.hs(k, 8.0)
			o.append([0 if h < 0.62 else (1 if h < 0.86 else 2), p, FX.hs(k, 9.0) * TAU, 0.45 + 0.9 * FX.hs(k, 10.0), k])
	_c["land"] = o
	return o

const BAG := [Color8(70, 62, 44), Color8(96, 86, 62), Color8(122, 110, 81), Color8(146, 133, 100), Color8(168, 154, 118), Color8(192, 178, 140)]
static func bags(S: Array, T: Dictionary, c: Vector3, yaw: float, n := 5, rows := 3) -> void:
	for z in rows:
		for k in n - z % 2:
			var y := (k - (n - z % 2 - 1) * 0.5) * 0.58
			var F := M.sub(T, c + Basis(UP, yaw) * Vector3(0.35 - 0.05 * y * y, y, 0.11 + 0.20 * z), yaw + 0.10 * y + 0.06 * (FX.hs(k, z) - 0.5))
			M.box(M.part(S, 0), F, Vector3.ZERO, Vector3(0.17, 0.30, 0.11), BAG, Vector3(0.05, 0.05, 0.07))

static func props(S: Array, T: Dictionary, t: float) -> void:
	FX.shadow(S, state(t))
	var s := sh(t)
	for q: Array in land():
		var p: Vector3 = (q[1] as Vector3) + s
		if not near(p):
			continue
		match int(q[0]):
			0: rock(S, T, p, 0.55 + 0.7 * float(q[3]), 0.35 + 0.55 * float(q[3]), q[4])
			1:      # what is left of a wall
				for k in 3:
					var h := 0.25 + 1.3 * FX.hs(k, float(q[4]) + 1.0)
					var F := M.sub(T, p + Basis(UP, q[2]) * Vector3((k - 1) * 1.62, 0, 0), q[2])
					R.block(S, F, Vector3(0, 0, h * 0.5), Vector3(0.80, 0.16, h * 0.5), R.CONCRETE, 0.05)
			2: bags(S, T, p, q[2], 4, 2)
	for i in NESTS.size():
		var n := nest(i)
		if not near((n.p as Vector3) + s, 30.0):
			continue
		bags(S, T, (n.p as Vector3) + s, n.yaw, 6, 4)
		R.block(S, M.sub(T, (n.p as Vector3) + s + Basis(UP, n.yaw) * Vector3(-1.9, 1.4, 0), float(n.yaw) + 0.3), Vector3(0, 0, 0.25), Vector3(0.45, 0.28, 0.25), [Color8(38, 42, 36), Color8(54, 60, 50), Color8(70, 78, 64), Color8(86, 95, 78), Color8(104, 114, 95), Color8(136, 146, 124)], 0.04)
		for j in (n.men as Array).size():
			var f := fallen(i, j)
			var p: Dictionary = (aiming(i, j, t) if t < float(f[0]) else V.at(f[1], t - float(f[0]))).duplicate()
			if t >= float(f[0]):
				V.put_gun(p, V.at_x(f[2], t - float(f[0])))
			var X: Transform3D = p.get("root", Transform3D.IDENTITY)
			p["root"] = Transform3D(Basis.IDENTITY, s) * X
			V.build(S, T, p)
	var g := gunner(t)
	if not g.is_empty():
		V.build(S, T, g)
		var G: Transform3D = V.gun_x(g)      # the launch tube on his shoulder
		var x := G.basis.x
		var c := G.origin + G.basis.z * 0.10
		M.cyl(M.part(S, 0), T, c - x * 0.02, x, 0.075, 0.66, 10, K.IN)
		M.cyl(M.part(S, 0), T, c + x * 0.60, x, 0.10, 0.06, 10, K.IN)
		M.cyl(M.part(S, 0), T, c - x * 0.64, x, 0.10, 0.06, 10, K.IN)

# ------------------------------------------------------------------ the man with the shoulder missile
static func gunner(t: float) -> Dictionary:
	var w := spot(MISSILE.at)
	if not near(w + sh(t), 30.0):
		return {}
	var d := decoy() - w
	var p := V.aim()
	var e := 0.62
	var b := Basis(Vector3(0, 1, 0), -e)
	var c := Vector3(-0.02, 0.02, 1.36)
	p["rp"] = c + b * ((p.rp as Vector3) - c)
	p["rd"] = b * Vector3(1, 0, 0)
	p["ru"] = b * UP
	p["cpitch"] = 0.05
	p["hpitch"] = 0.45
	p["rifle"] = false
	p["root"] = V.place(atan2(d.y, d.x), w + sh(t))
	return p

static func decoy() -> Vector3:      # world point where the missile goes for a flare
	var tf: float = FLARES[MISSILE.flare]
	return FX.flare_at(FX.flare_port(gun_state(tf), MISSILE.flare), MISSILE.age) - sh(tf)

static func squad(_t: float) -> Array:
	return []

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var st := state(t)
	var s := sh(t)
	FX.ship(S, T, st)
	FX.downwash(S, T, t, gun_state, ground, 0.9)
	for i in NESTS.size():
		var n := nest(i)
		if n.gun != "" and t > float(n.burst[0]) - 0.1 and t < float(n.burst[0]) + 3.0:
			FX.cannon(S, T, t, n.times, func(t0, k): return FX.muzzle(state(t0), n.gun, k), func(t0, k): return struck(i, k) + sh(t0), ground)
		var rows: Array = []
		for q: Array in shots_of(i):
			if t < float(q[0]) or t > float(q[0]) + 1.3:
				continue
			var m := aiming(i, q[1], q[0])
			var G: Transform3D = V.gun_x(m)
			var a := G * Vector3(0.62, 0, 0.02)
			var b := lead(i, q[1], q[0]) if int(q[2]) < 0 else hit_world(q[2], HITS[int(q[2])][1])
			rows.append([q[0], a + sh(q[0]), b + sh(q[0]), int(q[2]) >= 0])
		FX.incoming(S, T, t, rows, ground)
	for h in HITS.size():
		var X: Transform3D = st.X
		FX.ricochet(S, T, X * FX.tp(HITS[h][2]), X.basis * (HITS[h][3] as Vector3).normalized(), t - float(HITS[h][1]), h * 3 + (h % 2) * 2)
	FX.flares(S, T, t, FLARES, func(t0, k): return FX.flare_port(gun_state(t0), k), ground)
	# the missile: up from the ground, after the ship, into the flare
	var t0: float = MISSILE.t0
	var from := spot(MISSILE.at) + UP * 1.62
	var to := decoy()
	var tf := float(FLARES[MISSILE.flare]) + float(MISSILE.age) - t0
	var dir := (to - from).normalized() + UP * 0.45
	var l: float = FX._curve(from, dir, to, {"bow": 0.3})[24][1]
	var v0 := 0.6 * l / tf
	var opt := {"v0": v0, "acc": 2.0 * (l - v0 * tf) / (tf * tf), "speed": 400.0, "bow": 0.3, "t0": t0, "ground": ground, "enemy": true, "size": 0.8}
	if t > t0 and t < t0 + 4.5:
		var m := FX.missile(S, T, t - t0, from + sh(t0), dir, to + sh(t0), opt)
		FX.blast(S, T, to + s, m.hit, 1.15, {"air": true})
