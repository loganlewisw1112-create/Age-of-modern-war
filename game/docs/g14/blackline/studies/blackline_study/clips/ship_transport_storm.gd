extends RefCounted
## The assault transport comes in fast along the front, over a bank and broken slabs, gun on the enemy the whole way. It brakes hard, nose down, throws its tail round to the enemy and
## stops; the ramp is down before the hull has stopped rocking. Six robots storm out in pairs and fan to cover on both sides while the gun works past them; the transport shuts its ramp
## and rolls clear, and the squad closes on the position in bounds. One-shot; all end aimed at the broken position. World: x away from the enemy, y right; the transport stops at 0, 0.
## The hull is a small suspension simulation (drive()): six wheels on springs and dampers over ground(), brake and cornering forces at the centre of mass.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const C = preload("../transport.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const G = preload("battle_18.gd")
const V = preload("../victims.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 15.0
const RAMP := [4.72, 5.08]         # unlocked while it still slides the last hand's breadth, on the ground at 5.08
const SHUT := [8.75, 9.60]
const GO := 9.45                   # rolls off
const CLEAR := 8.6                 # nobody on the ramp from here on
const HIT := 1.72                  # the rocket bursts behind the tail

static func info() -> Dictionary:
	return {"title": "Assault transport: storm", "len": LEN, "loop": false, "cw": 300, "ch": 196, "px": 0.5, "py": 0.56, "views": [265, 225], "K": 5}

static func ground(t: float) -> Vector2:
	var c := car(clampf(t, 0.0, 5.0))
	var a := Vector2(c.x - 4.2, c.y + 3.6)
	var b := Vector2(-8.4, 0.6) + Vector2(-2.4, 0.0) * float(R.ss(9.2, 12.8, t))
	return a.lerp(b, R.ss(2.3, 5.2, t))

# ================================================================ the drive
const VEL := [[-1.0, 13.0], [2.80, 13.0], [3.06, 12.1], [4.55, 1.35], [4.86, 0.0], [GO, 0.0], [GO + 0.9, 2.0], [GO + 2.8, 7.6], [15.2, 10.5]]
const DIR := [[-1.0, 1.66], [0.0, 1.62], [0.9, 1.47], [1.8, 1.63], [2.7, PI / 2.0], [5.30, PI / 2.0], [5.3001, 0.0], [GO + 1.2, 0.0], [GO + 3.0, -0.42], [15.2, -0.60]]
const YAW := [[2.86, 0.0], [3.25, -0.22], [4.30, -1.42], [4.62, -1.605], [4.95, -PI / 2.0]]      # swing of the tail, added to the direction of travel
const STEER := [[2.80, 0.0], [3.02, -0.24], [3.35, -0.20], [3.75, 0.20], [4.45, 0.25], [4.95, 0.06], [5.3, 0.0]]
const WY2 := 1.38
# banks of earth: centre line through (0, y) turned by a, half width w, height h, from x to x; slabs: x, y, half x, half y, height
const BANKS := [[-37.6, 0.10, 2.3, 0.37, -9.0, 6.5]]
const SLABS := [[-1.95, -26.2, 1.35, 0.62, 0.15], [-2.10, -24.2, 1.20, 0.55, 0.11], [1.45, -22.9, 1.05, 0.60, 0.14], [-1.75, -21.6, 1.15, 0.50, 0.13]]

static func bank(q: Array, x: float, y: float) -> float:
	var e := clampf(minf(x - float(q[4]), float(q[5]) - x) / 3.0, 0.0, 1.0)
	e = e * e * (3.0 - 2.0 * e)
	var d := (y - float(q[0])) * cos(float(q[1])) - x * sin(float(q[1])) + 0.22 * sin(x * 0.8)
	return float(q[3]) * (1.0 + 0.12 * sin(x * 1.3 + 1.0)) * pow(cos(clampf(d / bankw(q, x), -1.0, 1.0) * PI / 2.0), 2.0) * e

static func bankw(q: Array, x: float) -> float:      # half width: uneven, and narrow at the ends
	return float(q[2]) * (0.45 + 0.55 * sqrt(clampf(minf(x - float(q[4]), float(q[5]) - x) / 3.0, 0.0, 1.0))) * (1.0 + 0.09 * sin(x * 1.9))

static func earth(x: float, y: float) -> float:
	var z := 0.0
	for q: Array in BANKS:
		z = maxf(z, bank(q, x, y))
	for q: Array in SLABS:      # a tyre rounds the edge off: it starts to climb a hand before it
		var ex := 1.0 - clampf((absf(x - float(q[0])) - float(q[2]) - 0.05) / 0.16, 0.0, 1.0)
		var ey := 1.0 - R.ss(float(q[3]) - 0.02, float(q[3]) + 0.34, absf(y - float(q[1])))
		z = maxf(z, float(q[4]) * ex * ey)
	return z

static var _log := {}
static func drive() -> Dictionary:
	if not _log.is_empty():
		return _log
	var DT := 0.0025
	var a := {}
	for k in ["x", "y", "yaw", "v", "h", "p", "l", "roll", "gy", "gp", "slip"]:
		a[k] = PackedFloat32Array()
	# where it goes: integrate the way, then shift it so that it stops at 0, 0
	var P := Vector2.ZERO
	var way: Array = []
	var stop := Vector2.ZERO
	var n := int(16.2 / DT)
	for i in n:
		var t := -1.0 + i * DT
		var v: float = Q.c1(VEL, t)
		var d: float = Q.c1(DIR, t)
		way.append([P, v, d])
		P += Vector2(cos(d), sin(d)) * v * DT
		if t < 4.9:
			stop = P
	var h := 0.0
	var vh := 0.0
	var p := 0.0
	var vp := 0.0
	var l := 0.0
	var vl := 0.0
	var roll := 0.0
	var gy := PI / 2.0
	var gp := 0.0
	var last: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var kw := 12.0
	var cw := 1.15
	for i in n:
		var t := -1.0 + i * DT
		var w: Array = way[i]
		var o: Vector2 = (w[0] as Vector2) - stop
		var y0: float = w[2]
		var yaw: float = 0.0 if t > 4.95 and t < 5.6 else (y0 + float(Q.c1(YAW, t)) if t < 5.3 else y0)
		var i2 := mini(i + 12, n - 1)
		var i1 := maxi(i - 12, 0)
		var acc := (Vector2(cos(way[i2][2]), sin(way[i2][2])) * float(way[i2][1]) - Vector2(cos(way[i1][2]), sin(way[i1][2])) * float(way[i1][1])) / (DT * (i2 - i1))
		var ab := acc.rotated(-yaw)
		var f := 0.0
		var mp := 0.0
		var ml := 0.0
		var air := 0
		for j in 6:
			var rx: float = float(C.WX[j % 3]) + 0.4
			var ry := -WY2 if j < 3 else WY2
			var g := o + Vector2(rx - 0.4, ry).rotated(yaw)
			var e := earth(g.x, g.y)
			var ve := clampf((e - float(last[j])) / DT, -4.0, 4.0)
			last[j] = e
			var z := h + rx * p + ry * l
			var c := e - z
			var q := kw * c + cw * (ve - (vh + rx * vp + ry * vl))
			if c > 0.15:      # bump stop
				q += 160.0 * (c - 0.15)
			q = maxf(q, -9.81 / 6.0)
			if c < -0.20:      # the wheel hangs in the air
				q = -9.81 / 6.0
				air += 1
			f += q
			mp += q * rx
			ml += q * ry
		vh += f * DT
		vp += (mp / 5.2 + ab.x * 2.35 / 5.2 * (1.0 if air < 4 else 0.0)) * DT
		ml -= 2.2 * vl
		vl += (ml / 1.9 + ab.y * 1.30 / 1.9 * (1.0 if air < 4 else 0.0)) * DT
		if absf(t - HIT) < DT * 0.51:      # the blast kicks the tail
			vh += 0.35
			vp -= 0.22
			vl += 0.30
		if absf(t - RAMP[1]) < DT * 0.51:      # the ramp hits the ground
			vp -= 0.035
			vh += 0.05
		h += vh * DT
		p += vp * DT
		l += vl * DT
		var fwd_: float = float(w[1]) * cos(y0 - yaw)
		roll += fwd_ * DT / C.WR * (1.0 if t < 2.95 or t > 5.0 else 0.62)
		# gun: a fast servo on a target in the world
		var X := C.body({"X": K.at(Vector3(o.x, o.y, 0), yaw), "heave": h, "pitch": p, "lean": l})
		var to := X.affine_inverse() * look(t) - (C.TUR + Vector3(0, 0, 0.32))
		var wy := gy + wrapf(atan2(to.y, to.x) - gy, -PI, PI)
		var wp := clampf(atan2(to.z, Vector2(to.x, to.y).length()), -0.20, 0.5)
		if t < -0.5:
			gy = wy
			gp = wp
		gy += clampf((wy - gy) * 22.0, -4.6, 4.6) * DT
		gp += clampf((wp - gp) * 26.0, -2.5, 2.5) * DT
		if i % 4 == 0:
			for k: Array in [["x", o.x], ["y", o.y], ["yaw", yaw], ["v", w[1]], ["h", h], ["p", p], ["l", l], ["roll", roll], ["gy", gy], ["gp", gp], ["slip", absf(sin(y0 - yaw)) * float(w[1])]]:
				a[k[0]].append(k[1])
	_log = a
	return a

static func car(t: float) -> Dictionary:
	var a := drive()
	var u := clampf((t + 1.0) / 0.01, 0.0, a.x.size() - 2.0)
	var i := int(u)
	var o := {}
	for k: String in a:
		o[k] = lerpf(a[k][i], a[k][i + 1], u - i)
	return o

# ================================================================ the gun: [t, rounds, target]
const BURSTS := [[0.35, 4, 0], [1.05, 4, 1], [2.02, 5, 0], [2.66, 4, 0], [3.17, 4, 1], [5.00, 4, 6], [5.62, 4, 6], [6.22, 4, 6], [6.80, 3, 7], [7.95, 4, 7], [8.75, 3, 8], [10.15, 4, 9], [10.85, 4, 9], [11.6, 4, 10]]
const AIMS := {8: Vector3(-14.2, 10.8, 0.8), 9: Vector3(-19.6, 0.4, 1.35), 10: Vector3(-20.0, 3.9, 1.3)}
const GAP := 0.11
static func aimat(q: int) -> Vector3:
	if AIMS.has(q):
		return AIMS[q]
	return Vector3(FOES[q].at.x, FOES[q].at.y, 0.85)

static func look(t: float) -> Vector3:
	for i in BURSTS.size():
		var b: Array = BURSTS[i]
		if t < float(b[0]) + GAP * int(b[1]) + 0.06:
			return aimat(b[2])
	return aimat(BURSTS[-1][2])

static var _shots: Array = []      # [times, targets]
static func gunshots() -> Array:
	if _shots.is_empty():
		var a: Array = []
		var b: Array = []
		for q: Array in BURSTS:
			for j in int(q[1]):
				a.append(float(q[0]) + GAP * j)
				b.append(aimat(q[2]) + Vector3(0.7 * sin(j * 2.6 + q[0]), 0.5 * sin(j * 4.3 + q[0] * 3.0), 0.25 * sin(j * 1.9)))
		_shots = [a, b]
	return _shots

# ================================================================ the transport at time t, in the world
static func rig(t: float) -> Dictionary:
	var c := car(t)
	var rec := 0.0
	for s: float in gunshots()[0]:
		var d := t - s
		if d >= 0.0 and d < 0.5:
			rec = maxf(rec, minf(1.0, d / 0.012) * exp(-maxf(0.0, d - 0.012) / 0.045))
	var bump: Array = []
	for j in 6:
		var g := Vector2(c.x, c.y) + Vector2(C.WX[j % 3], -WY2 if j < 3 else WY2).rotated(c.yaw)
		bump.append(earth(g.x, g.y))
	var r: float = R.curve([[RAMP[0], 0.0], [RAMP[1], 1.0, "i"], [RAMP[1] + 0.07, 0.965, "o"], [RAMP[1] + 0.15, 1.0, "i"], [SHUT[0], 1.0], [SHUT[1], 0.0]], t)
	var st := 0.0
	if t > 2.8 and t < 5.3:
		st = Q.c1(STEER, t)
	elif float(c.v) > 0.5:
		var c2 := car(t + 0.12)
		st = clampf(atan(4.0 * wrapf(float(c2.yaw) - float(c.yaw), -PI, PI) / 0.12 / maxf(2.0, c.v)), -0.26, 0.26)
	return {"X": K.at(Vector3(c.x, c.y, 0), c.yaw), "heave": c.h, "pitch": c.p, "lean": c.l, "bump": bump, "roll": c.roll, "steer": st, "turret_yaw": c.gy, "turret_pitch": c.gp, "recoil": rec, "ramp": r, "grip": 1.0 - R.ss(4.42, 4.66, t)}

static func scene(t: float) -> Dictionary:
	var p := rig(t)
	var g := ground(t)
	p["X"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.X as Transform3D)
	return p

static var _built: Array = [-1.0, []]
static func parts(T: Dictionary, t: float) -> Array:
	if _built[0] != t:
		var S: Array = []
		C.build(S, T, scene(t))
		_built = [t, S]
	return _built[1]

static func gone(t: float) -> bool:
	var g := ground(t)
	var c := car(t)
	return Vector2(c.x - g.x, c.y - g.y).length() > 24.0

# ================================================================ the enemy, in three nests. b: [t, rounds, aim: seat of the hull "side" / "rear", or a point], duck, end, push
const FOES := [
	{"at": Vector2(-14.9, -10.3), "up": -1.0, "yaw": -1.2, "b": [[0.10, 4, "side"], [0.80, 4, "side"], [1.50, 3, "side"], [2.55, 4, "side"]], "duck": [[1.95, 2.35]], "end": 2.90, "push": Vector3(-1.2, -2.2, 0.6)},
	{"at": Vector2(-14.7, -8.6), "up": -1.0, "yaw": -1.2, "b": [[0.45, 4, "side"], [2.30, 4, "side"], [2.95, 4, "side"]], "duck": [], "end": 3.44, "push": Vector3(-2.4, -0.7, 0.6)},
	{"at": Vector2(-20.3, -2.7), "up": 0.4, "yaw": -0.8, "b": [[1.20, 4, "side"], [2.10, 4, "side"], [3.20, 4, "side"], [4.35, 4, "rear"], [5.60, 4, "rear"], [7.05, 3, Vector3(-8.0, -1.9, 0.3)], [8.75, 3, Vector3(-9.3, -4.5, 0.3)]], "duck": [[4.80, 5.35], [6.10, 6.85], [7.45, 8.55]], "end": 9.22, "push": Vector3(-2.1, -0.4, 0.2)},
	{"at": Vector2(-20.2, -0.9), "up": 0.7, "yaw": -0.6, "b": [[1.45, 4, "side"], [2.80, 4, "side"], [3.80, 4, "side"], [4.95, 4, "rear"], [6.20, 4, Vector3(-6.6, 0.4, 0.05)]], "duck": [[5.4, 5.95]], "end": 7.02, "push": Vector3(-2.3, 0.3, 0.2)},
	{"at": Vector2(-20.3, 1.0), "up": 0.6, "yaw": -0.6, "b": [[1.90, 4, "side"], [3.40, 4, "side"], [4.55, 4, "rear"], [5.80, 4, "rear"], [7.45, 3, Vector3(-8.2, 2.3, 0.2)]], "duck": [[5.0, 5.55], [6.3, 7.25]], "end": 7.98, "push": Vector3(-2.0, -0.6, 0.2)},
	{"at": Vector2(-20.3, 2.8), "up": 0.9, "yaw": -0.6, "b": [[2.50, 4, "side"], [3.60, 4, "side"], [5.20, 4, "rear"], [6.60, 3, Vector3(-7.4, 1.0, 0.05)], [8.30, 3, Vector3(-8.9, 4.7, 0.2)], [10.45, 3, Vector3(-11.6, 3.6, 0.1)]], "duck": [[5.65, 6.35], [7.0, 8.05], [8.7, 10.2]], "end": 11.02, "push": Vector3(-1.9, 0.7, 0.2)},
	{"at": Vector2(-14.7, 10.3), "up": 1.6, "yaw": -0.7, "b": [[2.95, 4, "side"], [3.90, 4, "side"], [4.75, 4, "rear"], [5.55, 3, "rear"]], "duck": [[5.95, 6.2]], "end": 6.50, "push": Vector3(-2.4, 1.0, 0.6)},
	{"at": Vector2(-14.5, 12.0), "up": 1.8, "yaw": -0.7, "b": [[3.30, 4, "side"], [4.30, 4, "side"], [5.10, 4, "rear"], [6.55, 3, "rear"]], "duck": [[5.55, 6.35], [7.0, 7.55]], "end": 8.24, "push": Vector3(-1.8, 1.9, 0.6)}]

# ================================================================ the robots, pair by pair. s = seat, pos = first cover, k = kneels, go2 = [from, to, points, knee], fire = [t, rounds, foe | point]
const BAG_L := Vector2(-19.5, -1.8)
const BAG_R := Vector2(-19.5, 1.9)
static func plan() -> Array:
	return [
		{"s": 0, "n": 0, "pos": Vector2(-8.3, -1.75), "k": 1.0, "fire": [[6.62, 3, 3], [6.96, 3, 3], [7.80, 2, 2], [8.62, 3, 2], [9.16, 3, 2], [10.30, 2, BAG_L], [11.45, 2, BAG_L]], "go2": [11.95, 13.80, [Vector2(-7.90, -0.95), Vector2(-8.5, -0.45), Vector2(-9.45, -0.42), Vector2(-10.9, -0.85), Vector2(-13.9, -1.5)], 0.0]},
		{"s": 3, "n": 0, "pos": Vector2(-8.3, 1.80), "k": 1.0, "fire": [[6.74, 3, 4], [7.30, 2, 4], [7.92, 3, 4], [8.80, 3, 5], [9.70, 2, BAG_R], [10.40, 3, 5], [12.3, 2, BAG_R], [13.1, 2, BAG_R]]},
		{"s": 1, "n": 1, "pos": Vector2(-8.0, -4.65), "k": 0.0, "fire": [[7.52, 3, 2], [8.20, 3, 2], [9.0, 2, 2], [12.05, 2, BAG_L], [12.80, 2, BAG_L]], "go2": [9.55, 11.20, [Vector2(-7.60, -3.95), Vector2(-8.20, -3.32), Vector2(-9.2, -3.22), Vector2(-10.9, -3.9), Vector2(-13.3, -4.9)], 1.0]},
		{"s": 4, "n": 1, "pos": Vector2(-8.0, 4.55), "k": 1.0, "fire": [[7.62, 3, 5], [8.42, 3, 5], [9.25, 2, 5], [10.10, 2, BAG_R], [10.66, 2, 5], [10.96, 3, 5]], "go2": [11.45, 13.10, [Vector2(-7.60, 3.80), Vector2(-8.20, 3.18), Vector2(-9.2, 3.12), Vector2(-10.8, 3.8), Vector2(-13.3, 4.8)], 1.0]},
		{"s": 2, "n": 2, "pos": Vector2(-6.4, -7.5), "k": 1.0, "fire": [[8.55, 2, 2], [9.05, 3, 2], [10.0, 2, BAG_L], [10.8, 3, Vector2(-19.8, -3.7)]], "go2": [12.45, 14.1, [Vector2(-6.00, -6.75), Vector2(-6.60, -6.12), Vector2(-7.6, -6.0), Vector2(-9.0, -6.5), Vector2(-11.2, -7.6)], 0.0]},
		{"s": 5, "n": 2, "pos": Vector2(-6.4, 7.6), "k": 1.0, "fire": [[8.62, 3, 5], [9.38, 3, BAG_R], [10.55, 2, 5], [11.5, 2, BAG_R]]}]

static var acts: Array = []
static var rounds: Array = []
static var foeshots: Array = []
static var falls: Array = []
static var guns: Array = []

static func aimpt(q) -> Vector3:
	if q is Vector2:
		return Vector3(q.x, q.y, 0.95)
	var a: Vector2 = FOES[int(q)].at
	return Vector3(a.x, a.y, 1.02)

static func setup() -> void:
	if not acts.is_empty():
		return
	drive()
	for q: Dictionary in plan():
		acts.append(make(q))
	for n in 3:
		for i in acts.size():
			lay(i)
	for i in acts.size():
		var c: Dictionary = acts[i]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(rob(i, t0))
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": (m.p as Vector3).distance_to(c.mark[j]), "tr": c.tr.has(j), "j": j})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		var p := foe_up(i, f.end)
		var u: Vector3 = f.push
		falls.append(V.ragdoll(p, {"all": u * 0.30, "chest": u, "sh_l": u * 0.9, "neck": u * 0.8, "crown": u * 0.5}, 2.2, {"tone": 0.45, "fade": 0.22}))
		guns.append(V.toss(V.gun_x(p), u * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				if t0 >= float(f.end):
					continue
				var a: Vector3 = V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
				var hull: bool = b[2] is String
				var e: Vector3
				var L := Vector3.ZERO
				var n := Vector3.ZERO
				if hull:
					var h := FX.hs(i * 7 + j, b[0])
					var h2 := FX.hs(i * 11 + j, float(b[0]) + 3.0)
					if b[2] == "rear":
						L = Vector3(-3.32 + 0.10 * h2, (1.02 + 0.38 * absf(2.0 * h - 1.0)) * (1.0 if h > 0.5 else -1.0), lerpf(1.50, 1.90, h2))      # on the armour beside the ramp
						n = Vector3(-1, 0, 0.1)
					else:      # the upper facet of its right flank, or the slope of the nose
						L = Vector3(lerpf(-2.9, 1.8, h), lerpf(1.60, 1.32, h2), lerpf(1.58, 2.05, h2))
						n = Vector3(0, 0.9, 0.5)
					e = C.body(rig(t0 + 0.12).merged(C.DEF)) * L
				else:
					e = (b[2] as Vector3) + Vector3(0.5 * sin(j * 2.3 + i), 0.45 * sin(j * 4.1 + i * 2.0), 0.0)
				foeshots.append({"t": t0, "i": i, "a": a, "b": e, "hull": hull, "L": L, "n": n, "j": j})

static func lay(i: int) -> void:
	var c: Dictionary = acts[i]
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(rob(i, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	G.aimkeys(c)

static func turn_to(a: float, b: float) -> float:
	return a + wrapf(b - a, -PI, PI)

static func length_of(P: Array) -> float:
	var l := 0.0
	for i in P.size() - 1:
		l += (P[i] as Vector2).distance_to(P[i + 1])
	return l

static var FT2 := {0: ["l", 2], 1: ["l", 2], 2: ["r", 2], 3: ["r", 0], 4: ["l", 0], 5: ["r", 0]}      # the bound: which foot leads, extra steps
static var FT1 := {0: ["r", 0], 1: ["r", 1], 2: ["l", 2], 3: ["l", 2], 4: ["l", 2], 5: ["l", 2]}      # the same for the run out
static func make(q: Dictionary) -> Dictionary:
	var s := -1.0 if int(q.s) < 3 else 1.0
	var n: int = q.n
	var o := 0.0 if s < 0.0 else 0.085
	var F := C.seat(q.s)
	var sx := F.origin.x
	var ga: float = [4.84, 5.22, 5.61][n] + o
	var pos: Vector2 = q.pos
	var pts: Array = [Vector2(sx, s * 0.46), Vector2(-3.7, s * 0.47), Vector2(-5.1, s * (0.52 + 0.10 * n))]
	if n == 1:
		pts.append(Vector2(-6.25, s * 1.75))
	elif n == 2:
		pts.append(Vector2(-6.0, s * 2.0))
		pts.append(Vector2(-6.2, s * 4.9))
	pts.append(pos)
	var L := length_of(pts)
	var v := 5.0 + 0.05 * n + 0.05 * sin(n * 2.0 + s)
	var gb := ga + L / v + 0.45
	var bs: Array = []
	var keep: Array = []
	for f: Array in q.fire:      # nobody shoots before he has stopped
		if float(f[0]) < gb + 0.05 or (q.has("go2") and float(f[0]) + 0.25 > float(q.go2[0]) - 0.15 and float(f[0]) < float(q.go2[1]) + 0.12):
			print("dropped burst ", q.s, " ", f[0], " gb ", gb)
			continue
		keep.append(f)
		bs.append({"t": float(f[0]), "n": int(f[1]), "at": aimpt(f[2]), "ay": 0.0, "gp": 0.0})
	var go: Array = [{"a": ga, "b": gb, "n": int(FT1[int(q.s)][1]) + int(round((gb - ga) / 0.270)), "ft": FT1[int(q.s)][0], "ra": 0.55, "rb": 0.42, "pts": pts}]
	var h: Array = [[ga, PI]]
	var w: Array = [[gb - 0.56, 0.0], [gb - 0.04, 1.0]]
	var k: Array = [[0.0, 0.0]]
	var rel: Array = []
	var mv: Array = [[ga, gb, float(q.k)]]
	if q.has("go2"):
		var e: Array = (q.go2 as Array).duplicate()
		q["go2"] = e
		var P2: Array = [pos] + (e[2] as Array)
		var L2 := length_of(P2)
		e[1] = float(e[0]) + 0.50 + L2 / 4.25
		go.append({"a": e[0], "b": e[1], "n": int(FT2[int(q.s)][1]) + maxi(2, int(round((float(e[1]) - float(e[0])) / lerpf(0.36, 0.285, clampf((L2 / (float(e[1]) - float(e[0])) - 1.6) / 2.4, 0.0, 1.0))))), "ft": FT2[int(q.s)][0], "ra": 0.46, "rb": 0.42, "pts": P2})
		mv.append([e[0], e[1], float(e[3])])
		w.append_array([[float(e[0]) + 0.10, 1.0], [float(e[0]) + 0.44, 0.0], [float(e[1]) - 0.44, 0.0], [float(e[1]) + 0.08, 1.0]])
		rel.append([float(e[0]) - 0.14, float(e[0]) + 0.18])
	var kn := 0.0
	for j in mv.size():
		var g: Dictionary = go[j]
		var sa: float = g.a
		var e: float = g.b
		var tmp := {"go": [g.duplicate(true)]}
		Q.compile(tmp)
		var hf := 0.0      # where it faces when it stops: the middle of its targets
		var cnt := 0
		var nx: float = mv[j + 1][0] if j + 1 < mv.size() else 99.0
		for b: Dictionary in bs:
			if float(b.t) > e - 0.1 and float(b.t) < nx:
				hf += wrapf(atan2(b.at.y - g.pts[-1].y, b.at.x - g.pts[-1].x) - PI, -PI, PI)
				cnt += 1
		hf = PI + (hf / cnt if cnt > 0 else 0.0)
		if cnt == 0:
			hf = atan2(-g.pts[-1].y * 0.6, -20.5 - g.pts[-1].x)
		h.append([sa - 0.05 if j > 0 else sa + 0.01, h[-1][1]])
		var t := sa + (0.22 if j > 0 else 0.45)
		while t < e - 0.44:
			var d := Q.pos(tmp, t + 0.12) - Q.pos(tmp, t - 0.04)
			h.append([t, turn_to(h[-1][1], d.angle())])
			t += 0.14
		h.append([e - 0.03, turn_to(h[-1][1], hf)])
		if kn > 0.0:
			k.append_array([[sa - 0.34, 1.0], [sa + 0.12, 0.0]])
		kn = mv[j][2]
		if kn > 0.0:
			k.append_array([[e - 0.32, 0.0], [e + 0.11, 1.03], [e + 0.22, 1.0]])
	var lk: Array = [[0.0, 0.0], [ga + 0.7, 0.0], [ga + 0.9, 0.35 * s], [ga + 1.15, 0.35 * s], [ga + 1.35, 0.0]]
	if n == 2:
		lk.append_array([[ga + 1.45, -0.55 * s], [gb - 0.6, -0.55 * s], [gb - 0.45, 0.0]])
	var a := {"i": q.s, "n": n, "s": s, "sd": "r" if s < 0.0 else "l", "seed": float(q.s) * 1.7 + 0.4, "go": go, "h": h, "w": w, "k": k, "lo": [[0.0, 0.0]], "sul": [[0.0, 1.0]], "fold": 0.50,
		"hk": [[0.0, 1.0], [12.8, 1.0], [14.6, 0.4]], "look": lk, "lk": [[0.0, -0.10], [3.6, 0.0], [5.0, -0.08]], "ay0": [[0.0, 0.0]], "rel": rel, "bs": bs, "ga": ga, "gb": gb}
	var mk: Array = []
	for b: Dictionary in bs:
		for i in int(b.n):
			mk.append(b.at + Vector3(0, 0.10 * sin(i * 2.1 + b.t * 9.0), 0.06 * sin(i * 3.7 + b.t * 5.0)))
	a["shots"] = Q.bursts(keep)
	a["mark"] = mk
	a["tr"] = Q.trac(keep)
	G.aimkeys(a)
	var c := Q.compile(a)
	for e: String in ["l", "r"]:      # it starts with its feet where it sat
		var f: Dictionary = c.pl[e][0]
		var p := F * Vector3(0.32, -0.17 if e == "l" else 0.17, 0)
		f.s = Vector3(p.x, p.y, 0)
		f.y = PI + (-0.10 if e == "l" else 0.10)
		f["up"] = 0.02
	return settle(c)

## No footfall across the sill or the toe of the ramp.
static func settle(c: Dictionary) -> Dictionary:
	for k: String in ["l", "r"]:
		for q: Dictionary in c.pl[k]:
			var s: Vector3 = q.s
			if absf(s.y) > 0.9 or q.has("up"):
				continue
			var cx := cos(float(q.y))
			var a := minf(0.135 * cx, -0.11 * cx) - 0.02
			var b := maxf(0.135 * cx, -0.11 * cx) + 0.02
			for e: float in [XE, XT]:
				if s.x + a < e and s.x + b > e:
					s.x = e - a if e - a - s.x < s.x - (e - b) else e - b
			q.s = s
	return c

# ---------------------------------------------------------------- floor, ramp and field. st: X (hull), "ramp" 0..1, or "field"
const XE := -3.30
const XT := -4.80
const RIB := 0.018
static func slope(_st: Dictionary) -> float:      # nobody sets foot on it before it is down
	var d := C.ramp_dir(1.0)
	return d.z / d.x

static func surf(x: float, y: float, st: Dictionary) -> Vector2:
	if st.get("field", false) or absf(y) > 0.95:
		return Vector2.ZERO
	var X: Transform3D = st.X
	var tl := X.basis.x.z / X.basis.x.x
	var z := 0.0
	var g := 0.0
	if x >= XE:
		z = C.FLOOR + X.origin.z + tl * x
		g = tl
	elif x > XT - 0.02:
		var ta := slope(st)
		z = C.FLOOR + ta * (x - XE) + RIB + X.origin.z + tl * x
		g = ta + tl
	return Vector2(maxf(z, 0.0), g if z > 0.0 else 0.0)

static func over(x: float, y: float, st: Dictionary) -> float:
	return surf(x, y, st).x

static func ride(P: Vector2, st: Dictionary) -> Vector2:      # height the hips ride at and the slope they feel, smoothed over a stride
	if st.get("field", false) or absf(P.y) > 0.95:
		return Vector2.ZERO
	var X: Transform3D = st.X
	var tl := X.basis.x.z / X.basis.x.x
	var tg := slope(st)
	var fl := C.FLOOR + X.origin.z + tl * P.x
	var l := C.FLOOR + RIB + tg * (P.x - XE) + X.origin.z + tl * P.x
	l = 0.5 * (l + fl - sqrt((l - fl) * (l - fl) + 0.012))
	l = 0.5 * (l + sqrt(l * l + 0.010))
	l = lerpf(0.0, l, R.ss(XT - 0.55, XT + 0.35, P.x))
	return Vector2(l, tg * R.ss(XT - 0.4, XT + 0.4, P.x) * (1.0 - R.ss(XE - 0.45, XE + 0.45, P.x)))

const RUN := {"l": [Vector3(0.210, 0.195, 0.250), Vector3(0.46, -0.76, -0.38), Vector3(0.25, -0.30, 0.9), 0.56],      # across the body, muzzle low over the outer side
	"r": [Vector3(0.215, -0.110, 0.285), Vector3(0.48, 0.72, -0.44), Vector3(0.30, 0.30, 0.90), 0.40]}
const DOOR := [Vector3(0.225, 0.055, 0.235), Vector3(0.66, 0.0, -0.75), Vector3(0.75, 0.0, 0.66), 0.50]      # in the hull and on the ramp: muzzle low, straight ahead between the knees
const STEEP := {"l": [Vector3(0.215, 0.165, 0.250), Vector3(0.10, -0.55, -0.83), Vector3(0.60, -0.55, 0.60), 0.50],      # muzzle down and out
	"r": [Vector3(0.235, -0.020, 0.270), Vector3(0.08, 0.54, -0.84), Vector3(0.85, 0.10, 0.42), 0.42]}

static func planted(q: Dictionary, k: String, c: Dictionary, t: float, st: Dictionary) -> Array:
	var P := Q.plant(q, k, c, t)
	var y: float = P[1]
	var a: float = P[2]
	var f := Vector3(cos(y), sin(y), 0)
	var L := 0.19 if P[4] != null else (0.135 if a < 0.0 else -0.11)
	var pv: Vector3 = q.s
	var g := surf(pv.x, pv.y, st)
	pv.z = g.x + float(q.get("up", 0.0))
	var up := Vector3(-g.y, 0, 1).normalized()
	var fw := (f - up * f.dot(up)).normalized()
	pv += fw * L
	var fa := fw * cos(a) + up * sin(a)
	return [pv - fa * L, fa, up * cos(a) - fw * sin(a), P[3], P[4] if P[4] == null else pv]


static func foot(c: Dictionary, k: String, t: float, st: Dictionary) -> Array:
	var P: Array = c.pl[k]
	for i in P.size():
		var q: Dictionary = P[i]
		if t <= float(q.u):
			if t >= float(q.d):
				return planted(q, k, c, t, st)
			var q0: Dictionary = P[i - 1]
			if not q.has("amp"):      # one smooth arc, just high enough for everything on the way
				var amp := 0.0
				for n in 11:
					var s := 0.10 + 0.08 * n
					var f := air(c, k, q0, q, lerpf(q0.u, q.d, s), st)
					for r: float in [-0.12, 0.0, 0.15]:
						var v: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * r
						amp = maxf(amp, (over(v.x, v.y, st) + 0.030 * sin(PI * s) - v.z) / hump(s))
				q["amp"] = minf(amp, 0.34)
			var o := air(c, k, q0, q, t, st)
			o[0] = (o[0] as Vector3) + Z * float(q.amp) * hump(o[5])
			return o
	return planted(P[-1], k, c, t, st)


static func _need(f: Array, st: Dictionary) -> float:      # how high this foot must be to clear what is under it
	var z := -1e3
	for r: float in [-0.12, 0.0, 0.15]:
		var v: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * r
		z = maxf(z, over(v.x, v.y, st) + 0.02 - (f[1] as Vector3).z * r)
	return z


static func hump(s: float) -> float:
	return R.ss(0.0, 0.34, s) * (1.0 - R.ss(0.62, 1.0, s))


static func air(c: Dictionary, k: String, q0: Dictionary, q: Dictionary, t: float, st: Dictionary) -> Array:      # swinging foot over the blended surface
	var A := planted(q0, k, c, q0.u, st)
	var E := planted(q, k, c, q.d, st)
	var fA := Q.plant(q0, k, c, q0.u)
	var fE := Q.plant(q, k, c, q.d)
	var o := Q.foot(c, k, t)
	var s: float = o[5] if o.size() > 5 else (t - float(q0.u)) / (float(q.d) - float(q0.u))
	var e := s * s * (3.0 - 2.0 * s)
	var hi: float = (o[0] as Vector3).z - lerpf((fA[0] as Vector3).z, (fE[0] as Vector3).z, e)      # its own arc, flatter uphill: the knee is high enough already
	var sl := absf(surf((q.s as Vector3).x, (q.s as Vector3).y, st).y)
	var w: Vector3 = (o[0] as Vector3) - Z * hi * (minf(0.75, 1.6 * sl) if ((E[0] as Vector3) - (A[0] as Vector3)).z < -0.05 else minf(0.45, sl)) + ((A[0] as Vector3) - (fA[0] as Vector3)).lerp((E[0] as Vector3) - (fE[0] as Vector3), e)
	var gA := surf((q0.s as Vector3).x, (q0.s as Vector3).y, st).y
	var gE := surf((q.s as Vector3).x, (q.s as Vector3).y, st).y
	var y: float = o[1]
	var up := Vector3(-lerpf(gA, gE, e), 0, 1).normalized()
	var f := Vector3(cos(y), sin(y), 0)
	var fw := (f - up * f.dot(up)).normalized()
	var a: float = o[2]
	if c.has("fold") and ((E[0] as Vector3) - (A[0] as Vector3)).z < -0.05:      # going down: a flatter foot clears the sill with a lower knee
		a *= 1.0 - 0.62 * minf(1.0, 3.0 * sl) * minf(1.0, 6.0 * s * (1.0 - s))
	return [w, fw * cos(a) + up * sin(a), up * cos(a) - fw * sin(a), "", null, s, y]


static func sink(c: Dictionary, t: float, st: Dictionary, pel: Vector3) -> float:
	var P0 := Q.pos(c, t) - (st.get("X", Transform3D.IDENTITY) as Transform3D).origin.x * Vector2(1, 0)
	if st.get("field", false) or P0.x < XT - 1.5 or P0.x > 1.0:
		return 0.0
	var o := 0.0
	for j in range(-3, 4):
		var u := t + j * 0.035
		var P := Q.pos(c, u)
		var b := Basis(Z, Q.key(c, "h", u))
		var hz := ride(P, st).x + pel.z
		var worst := 0.0
		for k: String in ["l", "r"]:
			var f := foot(c, k, u, st)
			var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * 0.12
			var h := Vector3(P.x, P.y, hz) + b * Vector3(pel.x, pel.y - 0.125 if k == "l" else pel.y + 0.125, 0)
			var e := Vector2(h.x - a.x, h.y - a.y).length()
			worst = maxf(worst, h.z - a.z - sqrt(maxf(0.0, 1.0 - e * e)))
		o += worst * (4 - absi(j)) / 16.0
	return minf(o * 1.30, 0.20) * R.ss(XT - 1.5, XT - 0.6, P0.x)


static func man(c: Dictionary, t: float, st: Dictionary) -> Dictionary:
	var d := Q.actor(c, t)
	var P := Q.pos(c, t)
	var H := Q.key(c, "h", t)
	var inv := Basis(Z, -H)
	var ri := ride(P, st)
	var rz := ri.x
	var w := clampf(Q.key(c, "w", t), 0.0, 1.0)
	var g := ri.y * cos(H)      # + uphill ahead
	d["cpitch"] = float(d.cpitch) - 0.32 * g * (1.0 - 0.7 * w)
	d["ppitch"] = float(d.ppitch) - 0.20 * g
	d["pel"] = (d.pel as Vector3) + Vector3(0.05 * g, 0, -0.020 * absf(g))
	d.pel.z -= sink(c, t, st, d.pel)
	var ft := {"l": foot(c, "l", t, st), "r": foot(c, "r", t, st)}
	if c.has("fold"):      # and never folds up tighter than a runner's leg
		for k: String in ["l", "r"]:
			if ft[k].size() > 5:
				var s: float = ft[k][5]
				var hp := Vector3(P.x, P.y, rz) + Basis(Z, H) * ((d.pel as Vector3) + Vector3(0, -0.125 if k == "l" else 0.125, 0))
				var a: Vector3 = (ft[k][0] as Vector3) + (ft[k][2] as Vector3) * 0.12 - hp
				var L := a.length()
				var lim: float = c.fold
				var want := 0.5 * (L + lim + sqrt((L - lim) * (L - lim) + 0.008))
				var on := minf(1.0, 5.0 * s * (1.0 - s))
				ft[k][0] = (ft[k][0] as Vector3) + (a / L * 0.35 - Z * 0.65).normalized() * (want - L) * on
				var q: Vector3 = ft[k][0]      # nor swings its heel up to the hip: the knee would have no way to point
				var top := hp.z - 0.12 - 0.46
				var low := 0.5 * (q.z + top - sqrt((q.z - top) * (q.z - top) + 0.004))
				ft[k][0] = Vector3(q.x, q.y, lerpf(q.z, maxf(low, minf(q.z, _need(ft[k], st))), on))
	for k: String in ["l", "r"]:      # a swinging foot goes round the standing leg
		var o: Array = ft["r" if k == "l" else "l"]
		if ft[k].size() > 5:
			var e: Vector3 = (ft[k][0] as Vector3) - (o[0] as Vector3)
			e.z = 0.0
			var of := R.fwd(o[6], 0.0) if o.size() > 6 else ((o[1] as Vector3) * Vector3(1, 1, 0)).normalized()
			var out := Vector3(-of.y, of.x, 0) * (-1.0 if k == "l" else 1.0)
			var lat := e.dot(out)
			var lon := (e - out * lat).length() / 0.58
			var need := pow(maxf(0.0, 1.0 - lon * lon), 2.0) * (0.165 - lat)
			if lon < 1.0 and need > 0.0:
				ft[k][0] = (ft[k][0] as Vector3) + out * need * minf(1.0, 6.0 * float(ft[k][5]) * (1.0 - float(ft[k][5])))
	for k: String in ["l", "r"]:
		var f: Array = ft[k]
		d["f" + k] = inv * ((f[0] as Vector3) - Vector3(P.x, P.y, rz))
		var fx: Vector3 = inv * (f[1] as Vector3)
		var fz: Vector3 = inv * (f[2] as Vector3)
		d["f" + k + "yaw"] = atan2(fx.y, fx.x)
		d["f" + k + "pitch"] = asin(clampf(fx.z, -1.0, 1.0))
		if ft[k].size() > 5 or absf((f[1] as Vector3).x * (f[2] as Vector3).x) > 1e-9 and absf(surf(P.x, P.y, st).y) + absf(surf((f[0] as Vector3).x, (f[0] as Vector3).y, st).y) > 1e-4:
			d["f" + k + "B"] = Basis(fx, fz.cross(fx), fz)
		d["c" + k] = f[3]
		if f[4] != null:
			d["pins"] = {"toe " + k: inv * ((f[4] as Vector3) - Vector3(P.x, P.y, rz))}
	Q.legs(d)
	if c.has("fold"):      # the knee keeps pointing square off the leg, even when the shin trails level behind the hip
		var fr := R.frames(d)
		for k: String in ["l", "r"]:
			if ft[k].size() > 5:
				var l: Vector3 = ((fr["ankle_goal_" + k] as Vector3) - (fr["hip_" + k] as Vector3)).normalized()
				var kd: Vector3 = (fr["kd_" + k] as Vector3).normalized()
				d["k" + k] = kd.lerp(Vector3(-l.z, 0.05 * (1.0 if k == "r" else -1.0), l.x).normalized(), minf(1.0, 6.0 * float(ft[k][5]) * (1.0 - float(ft[k][5]))))
	arms(d, c, t, w, g)
	d["root"] = Transform3D(Basis(Z, H), Vector3(P.x, P.y, rz))
	return R.full(d)


static func arms(d: Dictionary, c: Dictionary, t: float, w: float, up := 0.0) -> void:
	var v := (Q.pos(c, t + 0.03) - Q.pos(c, t - 0.03)).length() / 0.06
	var r := Q.run_w(v)
	var lo := Q.key(c, "lo", t) * (1.0 - r)
	var C := Q.carries()
	var sd_: String = c.get("sd", "l" if float(c.get("s", -1.0)) < 0.0 else "r")
	var S: Array = STEEP[sd_].duplicate()
	var rr := R.ss(0.7, 2.3, v) * (1.0 - R.ss(float(c.get("near", 1e3)) - 1.15, float(c.get("near", 1e3)) - 0.60, t))
	for i in 4:
		S[i] = lerp(S[i], RUN[sd_][i], rr)
	var dw := R.ss(XT - 1.1, XT - 0.3, Q.pos(c, t).x) if t < CLEAR else 0.0
	for i in 4:
		S[i] = lerp(S[i], DOOR[i], dw)
	var F: Dictionary = R.frames(d).chest
	var tw := Basis(Z, 0.45 * (float(d.cyaw) - 0.12))
	for i in [1, 2]:
		var x: Vector3 = tw * ((S[i] as Vector3).normalized() + (Vector3(0, 0, 0.55 * maxf(0.0, up)) if i == 1 else Vector3.ZERO)).normalized()
		S[i] = Vector3(x.dot(B.bd(F, Vector3(1, 0, 0))), x.dot(B.bd(F, Vector3(0, 1, 0))), x.dot(B.bd(F, Vector3(0, 0, 1))))
	var su := Q.key(c, "sul", t, 1.0 if not c.has("lo") or not c.has("ay") else 0.0)
	var a: Array = []
	for i in 3:
		a.append((((C.ready[i] as Vector3).lerp(C.low[i], lo)).lerp(C.run[i], r)).lerp(S[i], su))
	var cp := TAU * Q.phase(c, t)
	a[0] += Vector3(0, 0, 0.007 * cos(2.0 * cp - 4.8) * R.ss(0.1, 1.1, v))
	var sd: float = c.get("seed", 0.0)
	var k := Q.kicks(c.get("shots", []), t, 0.040)
	var slow := Q.kicks(c.get("shots", []), t, 0.11)
	var br := sin(t * 4.7 + sd) * (1.0 - R.ss(0.1, 1.1, v))
	var pu := Q.key(c, "gp", t) + 0.006 * k + 0.009 * slow + 0.0025 * br
	var gy := Q.key(c, "ay", t) + 0.004 * slow + 0.002 * sin(t * 3.1 + sd * 2.0)
	d["lgrip"] = lerpf(lerpf(lerpf(0.56, 0.62, lo), S[3], su), 0.63, w)
	Q.gun(d, w, Vector3(cos(gy) * cos(pu), sin(gy) * cos(pu), sin(pu)), 0.016 * k, a[0], a[1], a[2])
	Q.reach(d)
	if w < 1.0:
		if w <= 0.0:
			clear_legs(d)


static func clear_legs(d: Dictionary) -> void:
	for n in 5:
		var f := R.frames(d)
		var a: Vector3 = d.rp
		var x: Vector3 = (d.rd as Vector3).normalized()
		var push := 0.0
		for k: String in ["l", "r"]:
			for e: Array in [[f["hip_" + k], f["knee_" + k], 0.130], [f["knee_" + k], f["ankle_" + k], 0.110]]:
				var q := Geometry3D.get_closest_points_between_segments(a, a + x * 1.07, e[0], e[1])
				push = maxf(push, float(e[2]) - q[0].distance_to(q[1]))
		if push <= 0.0:
			return
		d["rd"] = (x + Vector3(x.x, x.y, 0).normalized() * push * 0.30 + Z * push * 0.9).normalized()
		d["rp"] = a + Z * push * 0.25
		Q.reach(d)


static func into(p: Dictionary, q: Dictionary, w: float, wg := -1.0) -> Dictionary:      # wg = weight for the rifle, when it comes later than the body
	var o := R.mix(p, q, w)
	if wg >= 0.0:
		var g := R.mix(p, q, wg)
		for n in ["rp", "rd", "ru", "lgrip", "polel", "poler"]:
			o[n] = g[n]
	for k: String in ["l", "r"]:
		for e: String in ["", "yaw", "pitch", "B"]:
			var n := "f" + k + e
			if p.has(n):
				o[n] = p[n]
			else:
				o.erase(n)
		o["c" + k] = p.get("c" + k, "")
	o["root"] = p.root
	var a: Vector3 = o.pel
	Q.legs(o)
	o["rp"] = (o.rp as Vector3) + (o.pel as Vector3) - a
	Q.reach(o)
	return o

# ---------------------------------------------------------------- one robot in the world
## Under the roof it keeps its head down: hips low, chest folded over them.
static func stoop(d: Dictionary, a: float, c: Dictionary, t: float) -> void:
	if a <= 0.0:
		return
	d.pel = (d.pel as Vector3) + Vector3(-0.10, 0, -0.17) * a
	d.ppitch = lerpf(d.ppitch, -0.62, a)
	d.cpitch = lerpf(d.cpitch, -0.98, a)
	d.hpitch = lerpf(d.hpitch, -0.22, a)
	var z: float = d.pel.z
	Q.legs(d)
	arms(d, c, t, clampf(Q.key(c, "w", t), 0.0, 1.0), 0.0)

static func rob(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	var P := Q.pos(c, t)
	c["hu"] = Q.c1(c.hk, t)
	if P.x < XT - 2.6 or t > CLEAR:
		return man(c, t, {"field": true})
	var r0: float = float(c.ga) - 0.40
	var w := 1.0 - R.ss(r0, float(c.ga) + 0.30, t)
	var st := rig(t).merged(C.DEF)
	var X := C.body(st)
	var sway: float = 0.0
	var s := C.seat_pose(0.0)
	# the seats shake them: trunks lag the hull
	var a := car(t - 0.05)
	var b := car(t + 0.05)
	var j := ((float(b.v) - float(a.v)) / 0.1) * cos(wrapf(float(Q.c1(DIR, t)) - float(b.yaw), -PI, PI)) if t < 5.1 else 0.0
	s.cpitch = float(s.cpitch) - clampf(j * 0.012, -0.10, 0.10)
	s.hpitch = float(s.hpitch) - clampf(j * 0.020, -0.16, 0.16) + 0.02 * sin(t * 2.3 + i)
	if w >= 1.0:
		s.root = X * C.seat(c.i)
		s.cl = ""      # its feet ride with the hull
		s.cr = ""
		return s
	var q := man(c, t, {"X": Transform3D(X.basis if t > 5.0 else Basis.IDENTITY, Vector3(X.origin.x if t > 5.0 else 0.0, 0, X.origin.z)), "ramp": st.ramp})
	stoop(q, R.ss(-2.75, -1.95, P.x), c, t)
	if t < 5.0:
		q.root = (st.X as Transform3D) * (q.root as Transform3D)
		q.cl = ""
		q.cr = ""
		q.erase("pins")
	if w > 0.0:
		s.root = X * C.seat(c.i)
		q = into(q, s, w, 1.0 - R.ss(float(c.ga) - 0.16, float(c.ga) + 0.29, t))
		q.root = (q.root as Transform3D).interpolate_with(s.root, w)
		q.cl = ""      # the floor under it still rocks
		q.cr = ""
		q.erase("pins")
	return q

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in acts.size():
		var p := rob(i, t)
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
		o.append(p)
	return o

# ================================================================ the enemy
static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var u := R.ss(float(f.up), float(f.up) + 0.35, t)
	for q: Array in f.duck:
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.30, q[1], t)))
	var yaw: float = f.yaw
	var pit := 0.0
	var k := 0.0
	for b: Array in f.b:
		var to: Vector3
		if b[2] is Vector3:
			to = b[2]
		else:
			var c := car(clampf(t, float(b[0]) - 0.35, float(b[0]) + 0.5))
			to = Vector3(c.x, c.y, 1.5)
		var a := to - Vector3(f.at.x, f.at.y, 1.0)
		var w := R.ss(float(b[0]) - 0.35, float(b[0]) - 0.05, t)
		yaw = yaw + wrapf(atan2(a.y, a.x) - yaw, -PI, PI) * w
		pit = lerpf(pit, clampf(atan2(a.z, Vector2(a.x, a.y).length()), -0.15, 0.3), w)
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.10 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	return G.kneel(u, f.at, yaw, k, pit)

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(FOES[i].end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ scenery
const BAGS := [[-13.95, -11.6, -7.5, -1.0], [-19.45, -3.9, 3.9, -1.0], [-13.80, 9.0, 13.1, -1.0]]      # x, y from, y to, side of the wings
const WALLS := [[-9.20, -1.75, 0.20, 0.72, 0.80], [-9.20, 1.80, 0.20, 0.75, 0.82], [-8.95, -4.65, 0.20, 0.62, 1.02], [-8.90, 4.55, 0.20, 0.78, 0.80], [-7.30, -7.55, 0.20, 0.78, 0.80], [-7.30, 7.55, 0.20, 0.72, 0.84], [-14.26, -4.9, 0.20, 0.75, 0.80], [-14.20, 4.8, 0.20, 0.72, 0.80]]
static var EARTH := B.ramp([[52, 50, 38], [70, 68, 50], [88, 86, 64], [103, 102, 78], [118, 117, 91], [134, 132, 105]])

static func near(x: float, y: float, t: float, r := 21.0) -> bool:
	var g := ground(t)
	return Vector2(x - g.x, y - g.y).length() < r

## What is left of a garden wall: full height in the middle where it is needed, broken down at the ends, crumbs at its foot.
static func ruin(S: Array, T: Dictionary, q: Array) -> void:
	var sd: float = float(q[1]) * 1.7 + float(q[0])
	var pt := M.part(S, 0)
	var hx: float = q[2]
	var hy: float = q[3]
	var o := Vector3(q[0], q[1], 0)
	var y := -hy
	var n := 5
	for i in n:
		var w := 2.0 * hy / n * (0.8 + 0.4 * FX.hs(i, sd)) if i < n - 1 else hy - y
		var e := absf(y + w * 0.5) / hy
		var z: float = float(q[4]) * (1.0 - 0.02 * FX.hs(i, sd + 2.0) - (0.18 + 0.36 * FX.hs(i, sd + 4.0)) * R.ss(0.52, 0.85, e))
		var z2 := z - 0.07 * FX.hs(i, sd + 6.0)
		var t := 0.02 * (FX.hs(i, sd + 8.0) - 0.5)
		M.face(pt, T, [o + Vector3(-hx + t, y, 0), o + Vector3(-hx + t, y + w, 0), o + Vector3(-hx + t, y + w, z2), o + Vector3(-hx + t, y, z)], o + Vector3(0, y + w * 0.5, z * 0.4), R.CONCRETE, {"edge": false})
		M.face(pt, T, [o + Vector3(hx + t, y, 0), o + Vector3(hx + t, y + w, 0), o + Vector3(hx + t, y + w, z2), o + Vector3(hx + t, y, z)], o + Vector3(0, y + w * 0.5, z * 0.4), R.CONCRETE, {"edge": false})
		M.face(pt, T, [o + Vector3(-hx + t, y, z), o + Vector3(-hx + t, y + w, z2), o + Vector3(hx + t, y + w, z2), o + Vector3(hx + t, y, z)], o + Vector3(0, y, 0), R.CONCRETE, {"edge": false, "dt": 1 if i % 2 == 0 else 0})
		for v: float in [y, y + w]:
			M.face(pt, T, [o + Vector3(-hx + t, v, 0), o + Vector3(hx + t, v, 0), o + Vector3(hx + t, v, z if v == y else z2), o + Vector3(-hx + t, v, z if v == y else z2)], o + Vector3(0, y + w * 0.5, z * 0.4), R.CONCRETE, {"edge": false})
		y += w
	for j in 7:
		var side := -1.0 if FX.hs(j, sd + 1.0) < 0.62 else 1.0
		var r := 0.035 + 0.075 * pow(FX.hs(j, sd + 3.0), 2.0)
		var c := o + Vector3(side * (hx + 0.08 + 0.35 * FX.hs(j, sd + 5.0)) * (1.0 if side < 0.0 else 0.75), (FX.hs(j, sd + 7.0) * 2.4 - 1.2) * hy, r * 0.8)
		if side > 0.0 and absf(c.y - o.y) < hy * 0.8:
			continue      # not where somebody kneels
		M.box(M.part(S, 0), T, c, Vector3(r * 1.3, r, r * 0.8), R.CONCRETE, Vector3(0.02, 0.02, 0.02))

static func scenery(S: Array, T: Dictionary, t: float) -> void:
	for q: Array in WALLS:
		if near(q[0], q[1], t):
			ruin(S, T, q)
	for q: Array in SLABS:
		if near(q[0], q[1], t):
			var n0 := S.size()
			var e := func(j: int) -> float: return lerpf(0.80, 1.06, FX.hs(j, q[1]))      # broken edges
			var hx: float = q[2]
			var hy: float = q[3]
			M.prism(M.part(S, 0), T, [Vector3(-hx * e.call(1), -hy, q[4]), Vector3(-hx * 0.2, -hy * e.call(2), q[4]), Vector3(hx * e.call(3), -hy * e.call(4), q[4]), Vector3(hx, hy * 0.1, q[4]), Vector3(hx * e.call(5), hy * e.call(6), q[4]), Vector3(-hx * 0.4, hy, q[4]), Vector3(-hx * e.call(7), hy * e.call(8), q[4])], Vector3(0, 0, -float(q[4])), R.CONCRETE)
			for j in 4:      # crumbs
				var c := Vector3(hx * (1.0 + 0.45 * FX.hs(j, 3.0)) * (1.0 if j % 2 == 0 else -1.0), hy * (FX.hs(j, q[0]) * 2.6 - 1.3), 0.05)
				M.box(M.part(S, 0), T, c, Vector3(0.05 + 0.06 * FX.hs(j, 5.0), 0.06, 0.05), R.CONCRETE, Vector3(0.02, 0.02, 0.02))
			R._move(S, n0, S.size(), Transform3D(Basis(Z, 0.16 * sin(float(q[1]) * 3.0)), Vector3(q[0], q[1], 0)))
	for q: Array in BANKS:
		if near(0, q[0], t):
			var pt := M.part(S, 0)
			var nx := 24
			var ny := 10
			var P := func(i: int, j: int) -> Vector3:
				var x := lerpf(q[4], q[5], float(i) / nx)
				var y: float = float(q[0]) + x * tan(float(q[1])) - 0.22 * sin(x * 0.8) + bankw(q, x) * lerpf(-1.0, 1.0, float(j) / ny)
				var z := bank(q, x, y)
				return Vector3(x, y, z + 0.015 * sin(x * 5.1 + j * 2.0) * minf(1.0, z * 8.0))
			for i in nx:
				for j in ny:
					var a: Vector3 = P.call(i, j)
					var b: Vector3 = P.call(i + 1, j)
					var c: Vector3 = P.call(i + 1, j + 1)
					var d: Vector3 = P.call(i, j + 1)
					for f: Array in [[a, b, c], [a, c, d]]:
						if maxf(f[0].z, maxf(f[1].z, f[2].z)) > 0.004:
							var n: Vector3 = ((f[1] as Vector3) - f[0]).cross((f[2] as Vector3) - f[0]).normalized()
							n = n if n.z > 0.0 else -n
							M.face(pt, T, f, (f[0] + f[1] + f[2]) / 3.0 - Z, EARTH, {"edge": false, "t": M.tone(Vector3(n.x * 2.2, n.y * 2.2, n.z).normalized())})
	for q: Array in BAGS:
		if not near(q[0], 0.5 * (float(q[1]) + float(q[2])), t, 24.0):
			continue
		var n := int(round((float(q[2]) - float(q[1])) / 0.51))
		for r in 5:
			var m := n - (r % 2) - (1 if r == 4 else 0)
			for j in m:
				var h := fposmod(sin(j * 12.9 + r * 78.2 + float(q[1]) * 3.1) * 43758.5, 1.0)
				G.bag(S, T, Vector3(float(q[0]) + 0.05 * (h - 0.5), float(q[1]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), 0.090 + 0.172 * r), G.SAND if h > 0.45 else G.SAND2)
			if r < 4:
				for e: float in [0.0, 1.0]:
					for j in (2 if r < 2 else 1):
						G.bag(S, T, Vector3(float(q[0]) + float(q[3]) * (0.34 + 0.51 * j - 0.12 * (r % 2)), lerpf(float(q[1]) - 0.02, float(q[2]) + 0.02, e), 0.090 + 0.172 * r), G.SAND2 if (j + r) % 2 == 0 else G.SAND, true)

## Tyre marks: faint where it rolls, dark and wide where it slides.
static func tracks(S: Array, T: Dictionary, t: float) -> void:
	var pt := M.part(S, -1)
	var dt := 0.05
	for q: Array in [[-0.95, 5.25], [GO, minf(LEN, 13.5)]]:
		var u0: float = maxf(q[0], t - 2.2) if t < 3.0 else float(q[0])
		var n := int((minf(t, q[1]) - u0) / dt)
		for i in n:
			var a := car(u0 + i * dt)
			var b := car(u0 + (i + 1) * dt)
			if Vector2(a.x - b.x, a.y - b.y).length() < 0.02 and absf(float(a.yaw) - float(b.yaw)) < 0.003:
				continue
			if not near(a.x, a.y, t, 20.0):
				continue
			var sl := clampf(float(a.slip) / 3.0, 0.0, 1.0)
			for j in ([0, 2, 3, 5] if sl > 0.12 else [2, 5]):
				var off := Vector2(C.WX[j % 3], -WY2 if j < 3 else WY2)
				var p := Vector2(a.x, a.y) + off.rotated(a.yaw)
				var r := Vector2(b.x, b.y) + off.rotated(b.yaw)
				if earth(p.x, p.y) > 0.01 or earth(r.x, r.y) > 0.01:
					continue
				var d := (r - p).normalized()
				var w := Vector2(-d.y, d.x) * lerpf(0.17, 0.30, sl)
				M.dpoly(pt, T, [Vector3(p.x - w.x, p.y - w.y, 0.004), Vector3(r.x - w.x, r.y - w.y, 0.004), Vector3(r.x + w.x, r.y + w.y, 0.004), Vector3(p.x + w.x, p.y + w.y, 0.004)], Color(0.20, 0.19, 0.14, lerpf(0.16, 0.34, sl)), Z)

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	tracks(S, T, t)
	scenery(S, T, t)
	for i in FOES.size():
		if near(FOES[i].at.x, FOES[i].at.y, t, 24.0):
			V.build(S, T, foe(i, t))
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
	if not gone(t):      # shadow of the transport
		for p: Dictionary in parts(T, t):
			var q := p.duplicate()
			q.dec = []
			q.f = (p.f as Array).map(func(f): return f.merged({"n": Vector3.ZERO}, true))
			S.append(q)

# ================================================================ fire and dust
const VT := 95.0
const DUST := Color(0.63, 0.60, 0.49)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var W := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		var n0 := S.size()
		scenery(S, T, t)
		for i in FOES.size():
			if near(FOES[i].at.x, FOES[i].at.y, t, 24.0):
				V.build(S, T, foe(i, t))
		R._move(S, n0, S.size(), W)
	if not gone(t):
		S.append_array(parts(T, t))
	var gs := gunshots()
	var hits: Array = gs[1]
	FX.cannon(S, T, t, gs[0], func(t0, i): return C.muzzle(scene(t0)), func(t0, i): return (hits[i] as Vector3) - Vector3(ground(t0).x, ground(t0).y, 0), ground, 0.62)
	var first := S.size()
	var pt := M.part(S, 8)
	dust(pt, t)
	# the rocket: from the right-hand nest, in behind the tail
	var ch := car(HIT)
	var to := Vector3(ch.x - 2.2, ch.y - 6.4, 0.0)
	var from := Vector3(-14.4, -7.6, 1.25)
	var ft := from.distance_to(to) / 85.0
	var rd := t - HIT + ft
	if rd > 0.0 and rd < 1.4:
		var ax := (to - from).normalized()
		var tail: Array = []
		var ra: Array = []
		var al: Array = []
		for i in 9:
			var s := minf(from.distance_to(to), 85.0 * rd) * (1.0 - i / 8.0)
			tail.append(from + ax * s + Z * 0.25 * rd * (i / 8.0))
			ra.append(0.05 + 0.10 * rd + 0.02 * i)
			al.append(Color(0.78, 0.78, 0.76, (0.34 - 0.025 * i) * pow(1.0 - rd / 1.4, 1.5)))
		FX.tubes(pt, tail, ra, al, 6)
		if t < HIT:
			var p := from + ax * 85.0 * rd
			M.cyl(pt, T, p, ax, 0.045, 0.30, 6, B.GN)
			R.puff(pt, p - ax * 0.35, 0.16, Color(1.0, 0.72, 0.35, 0.8))
	FX.blast(S, T, to, t - HIT, 0.50)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.045, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var u := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(u)) + Vector3(0, 0, 0.02 + 0.12 * u), 0.032 + 0.055 * sqrt(u), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - u)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.013)
		G.soft(pt, p + x * L, d - L / VT, 0.17, Vector3(0.22, 0, 0.12), 0.42, 0.17)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	var body := C.body(rig(t).merged(C.DEF))
	for s: Dictionary in foeshots:
		var d := t - float(s.t)
		if d < 0.0 or d > 0.8:
			continue
		var p: Vector3 = s.a
		var x := ((s.b as Vector3) - p).normalized()
		var L := p.distance_to(s.b)
		if d < 0.045:
			R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
			R.puff(pt, p + x * 0.04, 0.06, Color(1.0, 0.97, 0.82, 0.9))
		var a := VT * 1.6 * d
		if a < L:
			M.cyl(pt, T, p + x * (a + minf(L, a + 1.8)) * 0.5, x, 0.013, (minf(L, a + 1.8) - a) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
		elif s.hull:      # skips off the armour
			var u := d - L / (VT * 1.6)
			var q := body * (s.L as Vector3)
			var n := (body.basis * (s.n as Vector3)).normalized()
			if u < 0.05:
				R.puff(pt, q + n * 0.04, 0.17, Color(1.0, 0.72, 0.30, 0.45))
				R.puff(pt, q + n * 0.05, 0.08, Color(1.0, 0.97, 0.85, 0.85))
			R.sparks(S, T, s.b, u, 8, 5.5, n, 0.34, int(s.j) + int(s.i) * 5)
		else:
			G.soft(pt, s.b, d - L / (VT * 1.6), 0.20, Vector3(0.15, 0, 0.25), 0.5, 0.18)
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and (q.s as Vector3).x < XT and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					G.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.10, -R.fwd(q.y, 0) * 0.12, 0.34, 0.13)
	for i in FOES.size():
		var d := t - float(FOES[i].end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (falls[i][0].pel as Vector3) + Vector3(0.1, 0, 0.45), (FOES[i].push as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
	R._move(S, first, S.size(), W)

## Dust off the tyres: a thin trail while it rolls, sheets of it while it slides, a burst where it comes down off the bank and where the ramp lands.
static func dust(pt: Dictionary, t: float) -> void:
	var dt := 0.04
	var life := 1.05
	for i in range(int(maxf(-0.9, t - life) / dt) - 1, int(t / dt) + 1):
		var u := i * dt
		var a := t - u
		if a < 0.0 or a > life or (u > 5.0 and u < GO):
			continue
		var c := car(u)
		var sp: float = c.v
		if sp < 0.4 or not near(c.x, c.y, t, 24.0):
			continue
		var c1_ := car(u + 0.02)
		var vel := Vector2(float(c1_.x) - float(c.x), float(c1_.y) - float(c.y)) / 0.02
		var sl := clampf(float(c.slip) / 5.0, 0.0, 1.0)
		var brake := clampf((float(car(u - 0.05).v) - float(car(u + 0.05).v)) / 0.8, 0.0, 1.0)
		var k := 0.045 * clampf(sp / 8.0, 0.2, 1.0) + 0.095 * sl + 0.060 * brake
		var e := a / life
		for j in [2, 5, 0, 3]:
			if j % 3 == 0 and sl + brake < 0.2:
				continue
			var p := Vector2(c.x, c.y) + Vector2(C.WX[j % 3], -WY2 if j < 3 else WY2).rotated(c.yaw)
			var h := FX.hs(i * 6 + j, 2.0)
			var o := Vector3(p.x, p.y, 0.10) + Vector3(vel.x, vel.y, 0) * (0.30 * (1.0 - exp(-3.0 * a))) * (0.35 + 0.5 * h) + Vector3(0.5 * (h - 0.5), 0.5 * (FX.hs(i, j) - 0.5), 0.18 + (0.55 + 0.7 * h) * sqrt(a)) * 1.0
			FX.soft(pt, o, 0.28 + (0.55 + 0.45 * maxf(sl, brake) + 0.3 * h) * sqrt(e), Color(DUST.r, DUST.g, DUST.b, 1.35 * k * minf(1.0, a * 14.0) * pow(1.0 - e, 1.3)))
	var d := t - RAMP[1]
	if d > 0.0 and d < 0.9:
		for j in 9:
			G.soft(pt, Vector3(-4.75 - 0.05 * (j % 2), -0.95 + 0.24 * j, 0.03), d, 0.22, Vector3(-0.45, 0.12 * (j - 4), 0.05), 0.9, 0.13)
