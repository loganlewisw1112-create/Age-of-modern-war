extends RefCounted
## The hover drop straight into a firefight. The ship swings its tail at a dug-in squad under fire, two roof missiles break the strongpoint, each rear gun keeps one flank down
## while twelve robots drop through the tracers between the two gun lanes, land shooting, throw their jetpacks off and take the line in bounds. Engine: drop_kit.gd. One-shot. World metres, landing zone at 0,0.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const K = preload("../veh_kit.gd")
const V = preload("../victims.gd")
const FX = preload("../ship_fx.gd")
const DK = preload("../drop_kit.gd")
const Q = preload("squad_patrol.gd")
const BT = preload("battle_18.gd")
const LEN := 17.4
const Z := Vector3(0, 0, 1)
const HOVER := Vector2(14.4, 0)

static func info() -> Dictionary:
	return {"title": "Dropship: jetpack drop into a firefight", "len": LEN, "loop": false, "cw": 420, "ch": 290, "px": 0.47, "py": 0.65, "views": [180, 270], "K": 4.5}

static func ground(_t: float) -> Vector2:
	return Vector2.ZERO

# ================================================================ the ship
static func keys() -> Array:      # in from the side, broadside to the guns, then the tail swings onto them
	var o := []
	for q: Array in [[0.0, 50.0, 8.8], [0.6, 37.5, 7.9], [1.5, 20.6, 6.6], [2.4, 8.8, 5.7], [3.3, 2.0, 5.3], [4.2, 0.0, 5.2]]:
		o.append([q[0], HOVER.x + 0.10 * float(q[1]), -float(q[1]), q[2], 96.0 * (1.0 - R.ss(1.7, 4.3, q[0]))])
	o.append_array([[11.0, HOVER.x, 0.0, 5.2, 0.0], [12.2, HOVER.x + 3.0, 0.2, 6.0, -4.0], [13.2, HOVER.x + 13.0, -0.6, 7.6, -14.0], [14.2, HOVER.x + 29.0, -6.0, 9.6, -26.0], [15.4, HOVER.x + 52.0, -19.5, 12.5, -32.0]])
	return o

static func st0(t: float) -> Dictionary:
	var P := FX.path("hot_drop", keys(), LEN, {"in": true, "out": true})
	var d := R.ss(1.95, 2.95, t)
	d += 0.018 * exp(-5.0 * (t - 2.95)) * sin(30.0 * (t - 2.95)) if t > 2.95 else 0.0
	d *= 1.0 - R.ss(11.1, 12.1, t)
	var s := FX.fly(P, t, {"gear": 0.0, "door": d, "grip": 1.0 - R.ss(2.3, 2.7, t), "aa": snappedf(R.ss(0.9, 1.7, t) * (1.0 - R.ss(5.0, 6.0, t)), 0.01)})
	s.X = FX.shake(s.X, t, 0.10 * R.ss(1.4, 1.8, t) * (1.0 - R.ss(6.0, 8.0, t)))
	return s

static func st(t: float) -> Dictionary:
	var s := st0(t)
	var l: Vector3 = (s.X as Transform3D).affine_inverse() * NEST
	s["aa_yaw"] = snappedf(lerpf(PI if l.y > 0.0 else -PI, atan2(l.y, l.x + 4.97), 1.0) * R.ss(1.2, 2.3, t) * (1.0 - R.ss(4.0, 5.0, t)), 0.01)
	var g := {}
	for n in ["rear_l", "rear_r", "chin"]:
		g[n] = FX.track(n, LOOK[n], t, s)
	s["guns"] = g
	return s

# ================================================================ the fight
const NEST := Vector3(-15.7, 0.15, 0.55)
const LOOK := {
	"chin": [[0.5, Vector3(-15.4, 0.3, 0.7), 0.7], [2.75, Vector2(0.0, -0.16), 0.9]],
	"rear_l": [[1.5, Vector3(-14.4, -5.6, 0.7), 1.1], [4.55, Vector3(-14.4, -4.6, 0.7), 0.5], [5.35, Vector3(-14.8, -6.2, 0.9), 0.4], [6.9, Vector3(-17.4, -3.9, 0.7), 0.6], [9.0, Vector3(-17.6, -4.0, 0.7), 0.5], [10.6, Vector2(PI + 0.25, 0.0), 1.0]],
	"rear_r": [[1.5, Vector3(-13.7, 7.4, 0.7), 1.1], [5.4, Vector3(-14.0, 6.6, 0.9), 0.4], [6.5, Vector3(-13.7, 8.3, 0.7), 0.5], [8.6, Vector3(-13.8, 7.8, 0.6), 0.5], [10.6, Vector2(PI - 0.25, 0.0), 1.0]]}
const BURSTS := {"chin": [[1.62, 4], [2.20, 4]], "rear_l": [[3.80, 4], [4.32, 4], [5.00, 4], [5.75, 5], [7.35, 4], [8.35, 3], [9.35, 3]], "rear_r": [[3.98, 4], [4.48, 4], [5.15, 3], [5.98, 5], [6.95, 4], [7.75, 4], [8.75, 3], [9.55, 3]]}
const SALVO := [2.62, 2.90]      # roof missiles

static func shots(n: String) -> Array:
	var o := []
	for q: Array in BURSTS[n]:
		for i in int(q[1]):
			o.append(float(q[0]) + 0.105 * i)
	return o

static func mz(n: String, t0: float, i: int) -> Dictionary:
	return FX.muzzle(st(t0), n, i)

static func strike(n: String, t0: float, i: int) -> Vector3:      # where the bore points, cut off by the bags or the ground behind them
	var m := mz(n, t0, i)
	var p: Vector3 = m.p
	var x: Vector3 = (m.x as Vector3) + Vector3(0, 0.007 * sin(i * 2.7 + t0), 0.006 * sin(i * 4.1 + t0 * 3.0))
	return p + x * ((p.z - 0.35 - 0.35 * FX.hs(i, t0)) / -x.z)

# who: up = when he shows himself. b = [time, rounds, target]: "ship" or the number of a falling robot. end = the time, or [robot, first round of the burst]
const FOES := [
	{"at": Vector2(-14.9, -4.6), "up": -1.0, "b": [[1.70, 4, "ship"], [3.62, 3, "ship"], [5.42, 4, 1], [6.55, 3, 3]], "duck": [[2.40, 3.40], [4.10, 5.15], [5.90, 6.30]], "end": [1, 0], "push": Vector3(-2.0, -0.5, 0.2)},
	{"at": Vector2(-14.9, -6.2), "up": -1.0, "b": [[1.95, 3, "ship"], [4.62, 4, 0], [5.55, 3, 1]], "duck": [[2.75, 4.35], [5.00, 5.35]], "end": 5.90, "push": Vector3(-2.6, -0.4, 0.9)},
	{"at": Vector2(-16.3, -0.6), "up": -1.0, "b": [[1.40, 5, "ship"], [2.35, 4, "ship"], [3.00, 3, "ship"]], "duck": [], "end": "nest", "push": Vector3(-2.8, -2.0, 2.6)},
	{"at": Vector2(-16.3, 0.9), "up": -1.0, "b": [[1.62, 4, "ship"], [2.70, 4, "ship"]], "duck": [], "end": "nest", "push": Vector3(-2.4, 2.3, 2.8)},
	{"at": Vector2(-15.2, 3.4), "up": -1.0, "b": [[2.10, 4, "ship"], [4.20, 3, "ship"], [5.10, 4, 0], [6.20, 4, 2]], "duck": [[3.05, 3.95], [5.60, 5.95]], "end": [0, 0], "push": Vector3(-2.1, 0.5, 0.2)},
	{"at": Vector2(-14.2, 6.6), "up": -1.0, "b": [[2.22, 3, "ship"], [4.95, 4, 1], [5.85, 4, 2]], "duck": [[2.90, 4.70], [5.40, 5.62]], "end": 6.12, "push": Vector3(-2.5, 0.6, 1.0)},
	{"at": Vector2(-14.2, 8.2), "up": -1.0, "b": [[2.48, 4, "ship"], [5.25, 3, 0], [8.40, 3, 6]], "duck": [[3.10, 5.00], [5.70, 8.15], [8.75, 9.95]], "end": [0, 5], "push": Vector3(-2.0, 0.8, 0.2)},
	{"at": Vector2(-18.1, -3.0), "up": 6.30, "b": [[6.75, 3, 4], [8.05, 3, 6], [10.10, 3, 10]], "duck": [[7.15, 7.80], [8.35, 9.85], [10.45, 10.70]], "end": [1, 5], "push": Vector3(-2.0, 0.2, 0.2)}]

static func fend(i: int) -> float:
	var e = FOES[i].end
	if e is float:
		return e
	if e is String:
		return hits()[0].hit + 0.02 + 0.03 * i
	for s: Dictionary in DK.rounds:
		if int(s.i) == int(e[0]) and int(s.j) == int(e[1]):
			return float(s.t) + float(s.L) / DK.VT
	return 99.0

static var _hits: Array = []
static func hits() -> Array:      # the two missiles: {from, dir, to, t, hit}
	if _hits.is_empty():
		for j in 2:
			var m := FX.tube(st(SALVO[j]), "roof", [1, 4][j])
			var to := NEST + Vector3(0.0, [-0.5, 0.75][j], 0)
			_hits.append({"from": m.p, "dir": m.x, "to": to, "t": SALVO[j], "hit": SALVO[j] + FX.missile_time(m.p, m.x, to, {})})
	return _hits

static func target(i: int, j: int, k: int) -> Vector3:
	var b: Array = FOES[i].b[j]
	var t0 := float(b[0]) + 0.10 * k
	if b[2] is String:
		return (st0(t0 + 0.09).X as Transform3D) * Vector3(-4.5 + 2.6 * i - 1.1 * k, 0, 4.7 + 0.35 * sin(i * 2.0 + k))
	var key := i * 100 + j
	if not _aims.has(key):      # near misses: the burst goes past its man, and past everybody else
		var from := Vector3(FOES[i].at.x, FOES[i].at.y, 1.2)
		var body := []
		for n in int(b[1]):
			var x := float(b[0]) + 0.10 * n + 0.07
			var o := []
			for q in DK.bots.size():
				if x > float(DK.bots[q].ta):
					var p: Dictionary = DK.rob(q, x)
					o.append([(p.root as Transform3D).origin, (p.root as Transform3D) * ((p.pel as Vector3) + Vector3(0.1, 0, 0.8)), q])
			body.append(o)
		var best := -1.0
		var pts := []
		for off: Vector2 in [Vector2(0.95, 0.9), Vector2(-0.95, 0.9), Vector2(1.2, 0.3), Vector2(-1.2, 0.3), Vector2(1.3, 1.6), Vector2(-1.3, 1.6), Vector2(0.4, -1.0), Vector2(-0.4, -1.0), Vector2(1.9, 0.8), Vector2(-1.9, 0.8), Vector2(2.6, 1.0), Vector2(-2.6, 1.0), Vector2(0.5, 3.2)]:
			var m := 9.0
			var c := []
			for n in body.size():
				var me: Vector3 = Vector3.ZERO
				for q: Array in body[n]:
					if int(q[2]) == int(b[2]):
						me = q[0]
				var side := Z.cross(me - from).normalized()
				var to := me + side * (off.x + 0.10 * sin(n * 2.4 + i)) + Z * (off.y + 0.15 * sin(n * 3.1 + i))
				c.append(to)
				for q: Array in body[n]:
					var w := Geometry3D.get_closest_points_between_segments(from, from + (to - from).normalized() * 45.0, q[0], q[1])
					m = minf(m, w[0].distance_to(w[1]))
			if m > best and best < 0.72:
				best = m
				pts = c
		_aims[key] = pts
	return _aims[key][k]
static var _aims := {}

static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var u := R.ss(float(f.up), float(f.up) + 0.45, t)
	for q: Array in f.duck:
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.30, q[1], t)))
	var yaw := 0.0
	var pit := 0.0
	var k := 0.0
	for j in (f.b as Array).size():
		var b: Array = f.b[j]
		var w := R.ss(float(b[0]) - 0.40, float(b[0]) - 0.05, t)
		if w <= 0.0:
			break
		var a := target(i, j, clampi(int(round((t - float(b[0])) / 0.10)), 0, int(b[1]) - 1)) if t < float(b[0]) + 0.6 else target(i, j, int(b[1]) - 1)
		var v := a - Vector3(f.at.x, f.at.y, 1.12)
		yaw = lerpf(yaw, atan2(v.y, v.x), w)
		pit = lerpf(pit, minf(atan2(v.z, Vector2(v.x, v.y).length()), 0.62), w)
		for n in int(b[1]):
			var d := t - float(b[0]) - 0.10 * n
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	if f.end is Array:      # the last look is at the robot that gets him
		var w := R.ss(fend(i) - 0.50, fend(i) - 0.15, t)
		var p: Vector3 = DK.rob(int(f.end[0]), fend(i)).root.origin - Vector3(f.at.x, f.at.y, 0)
		yaw = lerpf(yaw, atan2(p.y, p.x), w)
		pit = lerpf(pit, 0.0, w)
	return BT.kneel(u, f.at, yaw, k, pit * R.ss(0.6, 1.0, u))

static var falls: Array = []
static var guns: Array = []
static var foe_rows: Array = []
static var glance: Array = []      # [time, point in the ship frame, normal]
static func setup() -> void:
	DK.bay_open = 1.9
	DK.setup(plan(), st)
	if not falls.is_empty():
		return
	for i in FOES.size():
		var p := foe_up(i, fend(i))
		var u: Vector3 = FOES[i].push
		falls.append(V.ragdoll(p, {"all": u * (0.75 if FOES[i].end is String else 0.35), "chest": u, "sh_l": u * 0.8, "neck": u * 0.8, "crown": u * 0.5}, 2.6, {"tone": 0.40, "fade": 0.20}))
		guns.append(V.toss(V.gun_x(p), u * 0.4 + Z * 0.8, Vector3(1.5, 2.5 - i % 3, 1.0), 2.2))
		for j in (FOES[i].b as Array).size():
			var b: Array = FOES[i].b[j]
			for k in int(b[1]):
				var t0 := float(b[0]) + 0.10 * k
				if t0 > fend(i) - 0.02:
					continue
				var X := V.gun_x(foe_up(i, t0))
				var from := X * Vector3(0.62, 0, 0.02)
				var to := target(i, j, k)
				if b[2] is String:      # stops at the skin of the hull
					var S: Transform3D = st0(t0 + FX.fly_time(from, to)).X
					var a := S.affine_inverse() * from
					var c := S.affine_inverse() * to
					var d := (c - a).normalized()
					var n := Vector3(0, signf(a.y), 0) if absf(d.y) > absf(d.x) * 0.45 else Vector3(signf(a.x), 0, 0)
					var s := (1.98 - absf(c.y)) / maxf(0.05, absf(d.y)) if n.y != 0.0 else 0.0
					var q := c - d * maxf(0.0, s)
					glance.append([t0 + FX.fly_time(from, S * q), q, n])
					foe_rows.append([t0, from, S * q, true])
				else:
					foe_rows.append([t0, from, to, false])

static func plan() -> Array:
	var d := func(x: float) -> float: return deg_to_rad(x)
	var foe := func(i: int, z: float) -> Vector3: return Vector3(FOES[i].at.x, FOES[i].at.y, z)
	return [
		{"rack": 11, "y": 0.62, "off": 4.66, "land": Vector2(-1.9, 1.25), "H": d.call(168), "hop": 0.75, "free": 0.86, "v2": 2.4, "h3": 0.92, "fist": 0.0, "pop": 1.62, "side": 0.72, "up": 0.80,
			"mv": [[0.36, 0.72, [Vector2(-2.9, 3.0)], d.call(178), 0.0, {"n": 3, "face": 1}], [1.80, 1.75, [Vector2(-7.8, 6.3)], d.call(162), 1.0, {"n": 8}], [4.75, 1.75, [Vector2(-12.4, 7.3)], d.call(176), 0.0, {"n": 7}]],
			"fire": [[0.92, 3, foe.call(4, 1.05)], [1.34, 2, foe.call(4, 0.95)], [3.98, 3, foe.call(6, 1.05)], [4.34, 2, foe.call(6, 0.95)]]},
		{"rack": 5, "y": -0.60, "off": 4.92, "land": Vector2(-1.3, -1.15), "H": d.call(-166), "hop": 0.55, "free": 0.90, "v2": 2.2, "h3": 0.88, "fist": 1.0, "pop": 1.46, "side": 1.08, "up": 0.86,
			"mv": [[0.44, 0.58, [Vector2(-2.5, -2.4)], d.call(-170), 0.0, {"n": 3, "ft": "l"}], [1.72, 1.85, [Vector2(-4.7, -4.2), Vector2(-7.3, -4.6)], d.call(173), 0.0, {"n": 8}], [5.05, 1.95, [Vector2(-13.0, -5.9)], d.call(180), 1.0, {"n": 9}]],
			"fire": [[0.92, 3, foe.call(0, 1.05)], [1.28, 2, foe.call(0, 0.95)], [4.16, 3, foe.call(7, 1.05)], [4.52, 2, foe.call(7, 0.95)]]},
		{"rack": 10, "y": 0.55, "off": 5.34, "land": Vector2(-0.3, 1.45), "H": d.call(160), "hop": 0.85, "free": 0.90, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.74, "side": -0.9, "kick": 0.85, "up": 1.15,
			"mv": [[0.46, 1.95, [Vector2(-3.0, 1.55), Vector2(-5.6, 3.0)], d.call(151), 1.0, {"n": 9}], [4.10, 2.50, [Vector2(-12.7, 4.6)], d.call(170), 0.0, {"n": 11}]], "fire": [[2.75, 3, Vector3(-13.6, 7.9, 0.85)]]},
		{"rack": 4, "y": -0.66, "off": 5.76, "land": Vector2(-1.2, -1.0), "H": d.call(-168), "hop": 0.60, "free": 0.84, "v2": 2.2, "h3": 0.85, "fist": 0.0, "pop": 0.92, "side": -0.18, "up": 1.30,
			"mv": [[0.40, 1.50, [Vector2(-5.4, -2.5)], d.call(-178), 1.0, {"n": 6}], [3.95, 2.60, [Vector2(-13.0, -4.3)], d.call(178), 0.0, {"n": 11}]], "fire": [[2.42, 3, foe.call(7, 0.85)], [2.95, 2, foe.call(7, 0.8)]]},
		{"rack": 9, "y": 0.58, "off": 6.14, "land": Vector2(-1.0, 0.2), "H": d.call(172), "hop": 0.50, "free": 0.95, "v2": 2.5, "h3": 0.95, "fist": 0.0, "pop": 0.66, "side": 0.9, "up": 1.05,
			"mv": [[0.38, 2.40, [Vector2(-9.0, 2.9)], d.call(178), 0.0, {"n": 11}], [4.35, 1.45, [Vector2(-13.0, 2.9)], d.call(180), 1.0, {"n": 6}]]},
		{"rack": 3, "y": -0.56, "off": 6.58, "land": Vector2(-0.3, -0.4), "H": d.call(-175), "hop": 0.90, "free": 0.88, "v2": 2.3, "h3": 0.92, "fist": 1.0, "pop": 1.02, "side": -0.54, "up": 1.40,
			"mv": [[0.48, 2.70, [Vector2(-8.6, -0.9)], d.call(180), 1.0, {"n": 12}], [4.30, 1.75, [Vector2(-13.2, -2.5)], d.call(-176), 0.0, {"n": 7}]]},
		{"rack": 8, "y": 0.64, "off": 7.00, "land": Vector2(-1.3, 1.50), "H": d.call(165), "hop": 0.70, "free": 0.86, "v2": 2.2, "h3": 0.88, "fist": 0.0, "pop": 0.82, "side": 0.36, "up": 1.20,
			"mv": [[0.40, 2.80, [Vector2(-9.6, 1.1)], d.call(180), 0.0, {"n": 13}], [4.05, 1.55, [Vector2(-13.6, 0.9)], d.call(-178), 1.0, {"n": 6}]]},
		{"rack": 2, "y": -0.62, "off": 7.42, "land": Vector2(-1.2, -1.50), "H": d.call(-155), "hop": 0.65, "free": 0.93, "v2": 2.4, "h3": 1.00, "fist": 1.0, "pop": 0.70, "side": -1.08, "kick": 0.85, "up": 1.10,
			"mv": [[0.46, 2.85, [Vector2(-5.2, -5.6), Vector2(-8.4, -7.2)], d.call(178), 0.0, {"n": 13}], [4.20, 1.60, [Vector2(-12.8, -7.7)], d.call(-172), 0.0, {"n": 7}]]},
		{"rack": 7, "y": 0.56, "off": 7.84, "land": Vector2(-0.4, 1.20), "H": d.call(150), "hop": 0.80, "free": 0.90, "v2": 2.3, "h3": 0.90, "fist": 1.0, "pop": 0.95, "side": -0.6, "up": 1.35,
			"mv": [[0.46, 3.10, [Vector2(-4.6, 6.6), Vector2(-7.8, 8.6)], d.call(170), 1.0, {"n": 15}], [4.25, 1.75, [Vector2(-12.4, 9.1)], d.call(172), 1.0, {"n": 7}]]},
		{"rack": 1, "y": -0.60, "off": 8.30, "land": Vector2(-0.2, -0.90), "H": d.call(-140), "hop": 0.55, "free": 0.85, "v2": 2.2, "h3": 0.86, "fist": 0.0, "pop": 0.78, "side": 0.8, "up": 1.15,
			"mv": [[0.38, 1.70, [Vector2(-4.4, -5.0)], d.call(-105), 1.0, {"n": 7}]], "sweep": [[11.8, 0.0], [13.0, 0.28], [15.4, -0.22], [17.0, 0.0]]},
		{"rack": 6, "y": 0.60, "off": 8.74, "land": Vector2(-2.2, 0.60), "H": d.call(120), "hop": 0.70, "free": 0.92, "v2": 2.4, "h3": 0.96, "fist": 0.0, "pop": 0.88, "side": -0.8, "up": 1.25,
			"mv": [[0.40, 1.80, [Vector2(-4.0, 5.2)], d.call(98), 1.0, {"n": 8}]], "sweep": [[12.4, 0.0], [13.6, -0.26], [15.8, 0.24], [17.2, 0.0]]},
		{"rack": 0, "y": -0.58, "off": 9.20, "land": Vector2(-1.8, -0.90), "H": d.call(175), "hop": 0.60, "free": 0.90, "v2": 2.3, "h3": 0.92, "fist": 1.0, "pop": 0.84, "side": 0.95, "up": 1.25,
			"mv": [[0.48, 2.10, [Vector2(-7.6, 0.2)], d.call(180), 1.0, {"n": 9}]], "sweep": [[13.4, 0.0], [14.6, 0.20], [16.4, -0.14], [17.3, 0.0]]}]

static func squad(t: float) -> Array:
	setup()
	var o := []
	for i in DK.bots.size():
		if t > float(DK.bots[i].off) + 0.35:
			o.append(DK.rob(i, t))
	return o

static func foe(i: int, t: float) -> Dictionary:
	var d := t - fend(i)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ scenery and drawing
const BAGS := [[-14.20, -7.05, -3.80], [-15.60, -1.45, 1.75], [-14.50, 2.60, 4.20], [-13.50, 5.80, 9.00], [-17.40, -3.80, -2.20]]      # x, y from, y to

static func bag_x(q: Array, j: int, r: int, n: int) -> Vector3:
	return Vector3(q[0], float(q[1]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), 0.090 + 0.172 * r)

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	scenery(S, T, t)
	FX.shadow(S, st(t))
	DK.packs(S, T, t, true)

static func scenery(S: Array, T: Dictionary, t: float) -> void:
	var hit: float = hits()[0].hit
	for b in BAGS.size():
		var q: Array = BAGS[b]
		var n := int(round((float(q[2]) - float(q[1])) / 0.51))
		for r in 5:
			for j in n - (r % 2) - (1 if r == 4 else 0):
				var h := FX.hs(j + r * 7.0, float(q[1]))
				var c := bag_x(q, j, r, n) + Vector3(0.05 * (h - 0.5), 0, 0)
				var a := t - hit
				if b == 1 and a > 0.0 and r > 0:      # the strongpoint flies apart
					var v := Vector3(-1.6 - 2.2 * h, (c.y - 0.15) * 1.7 + (FX.hs(j, r) - 0.5) * 2.0, 2.2 + 0.9 * r * h + 1.2 * h)
					var g := R.bounce(c, v, a, 0.09, 0.12, 0.45, h * 6.0, 9.0)
					c = g[0]
				BT.bag(S, T, c, BT.SAND if h > 0.45 else BT.SAND2)
	for i in FOES.size():
		V.build(S, T, foe(i, t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		scenery(S, T, t)
	var s := st(t)
	FX.ship(S, T, s)
	DK.aboard(S, T, t)
	DK.packs(S, T, t)
	DK.fx(S, T, t)
	FX.downwash(S, T, t, st)
	for n: String in BURSTS:
		FX.cannon(S, T, t, shots(n), func(t0, i): return mz(n, t0, i), func(t0, i): return strike(n, t0, i), Callable(), 0.8)
	for m: Dictionary in hits():
		if t > float(m.t):
			FX.missile(S, T, t - float(m.t), m.from, m.dir, m.to, {})
			FX.blast(S, T, m.to, t - float(m.hit), 0.9)
	FX.incoming(S, T, t, foe_rows)
	for i in glance.size():
		var a := t - float(glance[i][0])
		if a >= 0.0 and a < 0.5:
			FX.ricochet(S, T, (s.X as Transform3D) * (glance[i][1] as Vector3), (s.X as Transform3D).basis * (glance[i][2] as Vector3), a, i)
	var pt := M.part(S, 8)
	for i in FOES.size():
		var d := t - fend(i)
		if d > 0.0 and d < 1.6:
			var p: Dictionary = falls[i][0]
			if FOES[i].end is Array:
				V.hurt(S, T, (p.pel as Vector3) + Z * 0.45, (FOES[i].push as Vector3).normalized() * -0.4 + Z * 0.3, d, 0.6, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
	var a := t - float(hits()[1].hit)
	if a > 0.4:      # the broken strongpoint burns out
		var w := R.ss(0.4, 1.4, a) * (1.0 - 0.45 * R.ss(6.0, 14.0, a))
		R.smoke(S, NEST + Vector3(-0.4, -0.5, -0.2), t, 0.42, 3.5, Color(0.22, 0.21, 0.20, 0.27 * w), 2.6, float(hits()[1].hit) + 0.4)
		R.smoke(S, NEST + Vector3(-0.7, 0.9, -0.3), t + 0.17, 0.32, 3.5, Color(0.26, 0.25, 0.24, 0.25 * w), 2.2, float(hits()[1].hit) + 0.4)
