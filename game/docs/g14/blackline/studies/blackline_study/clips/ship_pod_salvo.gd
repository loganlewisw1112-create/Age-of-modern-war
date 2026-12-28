extends RefCounted
## Pod salvo. The dropship runs in low over an enemy position without stopping and fires its six pods in a ripple. They slam in among the enemy; a held breath; the petals
## blow open and twelve Blacklines uncurl in pairs, back to back, each with its own sector. One-shot. World metres; the camera stands still (ground() only shakes).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const P = preload("../pod2.gd")
const FX = preload("../ship_fx.gd")
const Q = preload("squad_patrol.gd")
const V = preload("../victims.gd")
const Kick = preload("kick.gd")
const Bt = preload("battle_18.gd")
const LEN := 16.6
const Z := Vector3(0, 0, 1)
const FALL := 0.92              # seconds from claw to ground
const VT := 95.0

## slot in the ship, release, landing place, the two targets (robot 1 the first, robot 0 the second), petals open
const PODS := [
	{"i": 0, "rel": 2.00, "at": Vector2(-7.2, -1.6), "open": 4.90, "to": [7, 0]},
	{"i": 3, "rel": 2.27, "at": Vector2(-3.7, 4.9), "open": 5.16, "to": [12, 1]},
	{"i": 1, "rel": 2.55, "at": Vector2(-1.8, -5.1), "open": 5.02, "to": [9, 2]},
	{"i": 4, "rel": 2.80, "at": Vector2(2.4, 4.6), "open": 5.40, "to": [8, 3]},
	{"i": 2, "rel": 3.10, "at": Vector2(3.7, -3.9), "open": 5.28, "to": [10, 4]},
	{"i": 5, "rel": 3.38, "at": Vector2(7.7, 1.1), "open": 5.54, "to": [11, 5]}]
const HURL := 2                  # this pod throws the man beside it
const WALL := 3                  # this one comes down on the sandbags

## The enemy: 0-4.. behind the bags in the middle, the others outside. up = stands
const FOES := [
	{"at": Vector2(-11.8, -4.7), "up": true}, {"at": Vector2(-8.3, 8.0), "up": true}, {"at": Vector2(-3.0, -9.7), "up": true}, {"at": Vector2(5.9, 8.6), "up": true}, {"at": Vector2(7.2, -7.9), "up": true}, {"at": Vector2(12.0, 3.4), "up": true},
	{"at": Vector2(-2.75, -3.75), "up": true}, {"at": Vector2(-1.9, 0.7), "up": false}, {"at": Vector2(1.2, 1.8), "up": false}, {"at": Vector2(-1.35, -1.2), "up": false}, {"at": Vector2(0.8, -2.1), "up": false}, {"at": Vector2(4.5, -0.3), "up": true},
	{"at": Vector2(-0.6, 2.5), "up": false}]
const KICKER := 3                # robot 3 = pod 1, robot 1: closes in and kicks
const KT := 9.05
## burst times after "aimed" for robot p*2+k, [seconds, rounds, target or point]; targets left out = own target
const FIRE := [[[0.10, 3], [0.75, 2]], [[0.05, 3], [0.80, 3]], [[0.12, 3], [0.66, 3]], [], [[0.06, 3], [0.60, 2]], [[0.14, 4], [0.95, 2]],
	[[0.04, 3], [0.70, 3]], [[0.12, 3], [0.62, 3]], [[0.10, 3], [0.72, 2]], [[0.05, 3], [0.64, 3]], [[0.08, 4], [0.78, 2]], [[0.10, 3], [0.58, 3]]]
## where each robot goes afterwards: leave, arrive, way points past its own petal, last heading (degrees), knee
const GO := [
	[9.30, 11.70, [Vector2(-10.4, -4.6)], 215.0, 0.0], [9.75, 12.30, [Vector2(-4.9, -3.4)], 235.0, 1.0],
	[9.10, 11.50, [Vector2(-7.0, 7.7)], 140.0, 1.0], [7.35, KT, [], 0.0, 0.0],
	[9.45, 11.60, [Vector2(-2.9, -8.4)], 250.0, 1.0], [9.95, 12.60, [Vector2(-0.4, -2.4), Vector2(0.9, -3.4)], 285.0, 0.0],
	[9.60, 11.80, [Vector2(4.9, 7.2)], 55.0, 0.0], [10.05, 12.60, [Vector2(2.4, 2.2), Vector2(3.9, 2.0), Vector2(4.7, 3.4)], 75.0, 1.0],
	[9.35, 11.50, [Vector2(6.5, -6.7)], 310.0, 1.0], [10.20, 12.70, [Vector2(3.0, -1.5), Vector2(3.05, 0.9)], 100.0, 0.0],
	[9.20, 11.40, [Vector2(10.7, 2.3)], 20.0, 0.0], [9.85, 12.30, [Vector2(6.1, -0.8), Vector2(7.4, -2.2)], 335.0, 1.0]]

static func info() -> Dictionary:
	return {"title": "Pod salvo", "len": LEN, "loop": false, "cw": 430, "ch": 300, "px": 0.5, "py": 0.745, "views": [315, 0], "K": 4}

static func ground(t: float) -> Vector2:      # the hits shake the picture
	var o := Vector2.ZERO
	for q: Dictionary in PODS:
		var d := t - float(q.rel) - FALL
		if d > 0.0 and d < 0.5:
			o += Vector2(sin(d * 71.0 + q.i), cos(d * 63.0 + 2.0 * q.i)) * 0.075 * exp(-d * 9.0)
	return o

# ================================================================ the ship
static func path() -> Dictionary:
	return FX.path("pod_salvo", [[-1.0, -72, 0.6, 9.4, 0], [1.2, -32.4, 0.0, 8.6, 0], [3.4, 7.2, -0.4, 8.8, 0], [4.9, 34, 0, 10.5, -10], [6.7, 47, -13, 13, -100], [8.6, 33, -21, 11.5, -176], [10.6, 13, -13, 9.0, -190], [12.6, 3.0, -10.4, 8.2, -182], [14.6, -0.5, -10.2, 8.1, -179], [17.6, -2.0, -10.3, 8.2, -180]], LEN, {"in": true, "out": false, "bank": 1.0})

static func pods(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for q: Dictionary in PODS:
		o[q.i] = 0.0 if t < float(q.rel) - 0.12 else (0.06 if t < float(q.rel) else 1.5)
	return o

static func ship(t: float) -> Dictionary:
	var st := FX.fly(path(), t, {"pod": pods(t), "gear": 0.0, "fine": 0.0, "t": t, "dim": 1.0 if t < 8.0 else 0.72})
	if t > 8.5:
		var g := {}
		for n: String in ["rear_l", "rear_r"]:
			g[n] = FX.track(n, cover(n), t, st)
		st["guns"] = g
	return st

static func cover(n: String) -> Array:      # far ground on the open side, never toward the friends
	return [[8.5, Vector3(9, -40, 0)], [10.4, Vector3(-6, -34, 0)], [12.4, Vector3(14, -36, 0)], [14.4, Vector3(2, -38, 0)]] if n == "rear_r" else [[8.5, Vector3(30, -20, 0)], [11.0, Vector3(24, 22, 0)], [13.2, Vector3(-22, 26, 0)]]

## The ship's cradle pieces are cached by name: fill the cache with the real pod first and the stand-in is never drawn.
static func seed_tubes(st: Dictionary) -> void:
	for i in 6:
		var dr: float = st.pod[i]
		if dr <= 1.0:
			FX._piece("tube%d" % i, [0.0, dr], false, func(S: Array) -> void:
				var T := M.pose(Vector2.ZERO, 0.0)
				D.tube(S, T, i, dr)
				P.build(S, T, P.CARRIED.merged({"X": D.pod_slot(i, 0.0) * P.HANG})))

# ================================================================ pods
static var land: Array = []      # Transform3D of each landed pod
static func pod_yaw(k: int) -> float:
	var q: Dictionary = PODS[k]
	var a := ((FOES[q.to[0]].at as Vector2) - (q.at as Vector2)).angle()
	var b := ((FOES[q.to[1]].at as Vector2) - (q.at as Vector2)).angle() - PI
	return a + 0.5 * wrapf(b - a, -PI, PI) - P.SPLAY

static func flight(k: int, t: float) -> Transform3D:      # pod k between claw and ground
	var q: Dictionary = PODS[k]
	var u := clampf((t - float(q.rel)) / FALL, 0.0, 1.0)
	var X0: Transform3D = (FX.fly(path(), q.rel).X as Transform3D) * D.pod_slot(q.i, 0.0) * P.HANG
	var L: Transform3D = land[k]
	var d := L.origin - X0.origin
	var m0 := Vector3(18.0, d.y * 1.5, -5.5) * FALL
	var m1 := Vector3(d.x * 0.35, d.y * 0.35, -13.5) * FALL
	var pos := X0.origin.cubic_interpolate(L.origin, L.origin - m0 * 2.0, X0.origin + m1 * 2.0, u)
	var u1 := minf(1.0, u + 0.02)
	var v := (X0.origin.cubic_interpolate(L.origin, L.origin - m0 * 2.0, X0.origin + m1 * 2.0, u1) - pos) / maxf(1e-4, (u1 - u) * FALL)
	var lean := R.ss(0.0, 0.25, u) * (1.0 - R.ss(0.62, 0.97, u))      # nose follows the flight, fins and jets stand it up before the hit
	var ax := Vector3(-v.y, v.x, 0)
	var an := -clampf(Vector2(v.x, v.y).length() / maxf(4.0, -v.z) * 0.42, 0.0, 0.50) * lean
	var bs := Basis(Z, L.basis.get_euler().z)
	bs = X0.basis.orthonormalized().slerp(bs, R.ss(0.0, 0.8, u))
	if ax.length() > 0.01:
		bs = Basis(ax.normalized(), an) * bs
	return Transform3D(bs, pos)

static func pod_state(k: int, t: float) -> Dictionary:
	var q: Dictionary = PODS[k]
	var hit: float = float(q.rel) + FALL
	if t < hit:
		var u := t - float(q.rel)
		return {"X": flight(k, t), "fall": R.ss(0.04, 0.16, u), "burn": R.ss(0.22, 0.34, u), "open": 0.0, "u": 0.0, "crater": 0.0, "scorch": 0.35 + 0.65 * R.ss(0.1, 0.7, u)}
	var s := P.drop(t - hit)
	var w := P.drop(t - float(q.open) + float(P.T_OPEN[0]))      # the petals wait
	return {"X": (land[k] as Transform3D) * (s.X as Transform3D), "fall": s.fall, "burn": s.burn, "crater": s.crater, "open": w.open, "u": w.u, "scorch": 1.0}

static func still(name: String, st: Dictionary) -> Array:
	return FX._piece("salvo_" + name, [0.0], false, func(S: Array) -> void:
		var T := M.pose(Vector2.ZERO, 0.0)
		if name == "shut":
			P.build(S, T, st)
			return
		var skin := P.hot(B.PL, K.SC, 0.08)
		P.base(S, T, 1.0, 0.0)
		for a: float in [90.0, -90.0, 180.0, 0.0]:
			P.petal(S, T, a, 1.0, 1.0, skin)
			if absf(a) == 90.0:
				P.tail(S, T, a, 1.0, 0.0, 1.0, 0.0)
				P.clip(S, T, a, 1.0)
		P.earth(S, T, 1.0)
		K.clip_ground(S, 0))

static func draw_pods(S: Array, T: Dictionary, t: float) -> void:
	for k in 6:
		if t < float(PODS[k].rel):
			continue
		var st := pod_state(k, t)
		var d := t - float(PODS[k].rel) - FALL
		if float(st.open) >= 1.0 and float(st.u) > 0.08:
			FX._put(S, still("open", {}), land[k], 1.0)
			var n0 := S.size()
			for i in 2:
				P.shoes(S, T, i, st.u)
			K.move(S, n0, land[k])
		elif d > 0.40 and float(st.open) <= 0.0:
			FX._put(S, still("shut", {"crater": 1.0}), land[k], 1.0)
		else:
			P.build(S, T, st)

# ================================================================ the twelve
static var acts: Array = []
static var rounds: Array = []
static var ends: Array = []        # when each soldier is hit
static var pushes: Array = []
static var falls: Array = []
static var guns: Array = []

static func home(i: int) -> Dictionary:      # last pose of the unfold, in the world
	var p := P.fold_pose(i % 2, 1.0)
	p["root"] = (land[i / 2] as Transform3D) * (p.root as Transform3D)
	return p

static func who(i: int) -> int: return int(PODS[i / 2].to[1 - i % 2])      # even robots look out, odd ones in
static func aimed(i: int) -> float: return float(PODS[i / 2].open) - float(P.T_OPEN[0]) + P.T_OUT + P.T_FOLD

static func mark(f: int) -> Vector3:
	return Vector3(FOES[f].at.x, FOES[f].at.y, 1.18 if FOES[f].up else 0.95)

static func setup() -> void:
	if not acts.is_empty():
		return
	for k in 6:
		land.append(Transform3D(Basis(Z, pod_yaw(k)), Vector3(PODS[k].at.x, PODS[k].at.y, 0)))
	for i in FOES.size():
		ends.append(99.0)
		pushes.append(Vector3.ZERO)
	for i in 12:
		acts.append(make(i))
	for n in 3:
		for i in 12:
			lay(i)
	for i in 12:
		for b: Dictionary in acts[i].bs:
			for j in int(b.n):
				var t0: float = float(b.t) + 0.08 * j
				var m: Dictionary = R.rifle_muzzle(rob(i, t0))
				var x := (m.x as Vector3).normalized()
				var L: float = (m.p as Vector3).distance_to(b.at)
				rounds.append({"t": t0, "i": i, "j": j, "p": m.p, "d": x, "y": m.y, "port": m.port, "L": L, "f": b.f})
				if int(b.f) >= 0 and j == 1 and t0 + L / VT < float(ends[b.f]):
					ends[b.f] = t0 + L / VT
					pushes[b.f] = Vector3(x.x, x.y, 0.0) * 2.1 + Vector3(0, 0, 0.25)
	ends[6] = float(PODS[HURL].rel) + FALL + 0.02
	var away := ((FOES[6].at as Vector2) - (PODS[HURL].at as Vector2)).normalized()
	pushes[6] = Vector3(away.x * 3.9, away.y * 3.9, 2.8)
	var kd: Vector2 = Vector2.from_angle(kick_yaw())
	ends[12] = KT + Kick.HIT
	pushes[12] = Vector3(kd.x * 3.6, kd.y * 3.6, 0.7)
	for i in FOES.size():
		var p := foe_up(i, ends[i])
		var u: Vector3 = pushes[i]
		var v := {"all": u * 0.30, "chest": u, "sh_l": u * 0.9, "neck": u * 0.8, "crown": u * 0.5}
		if i == 6 or i == 12:
			v = {"all": u * 0.75, "chest": u, "neck": u, "crown": u * 0.8}
		falls.append(V.ragdoll(p, v, 2.4, {"tone": 0.40, "fade": 0.20}))
		guns.append(V.toss(V.gun_x(p), u * 0.40 + Vector3(0, 0, 0.9), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))

static func kick_yaw() -> float:
	var a: Vector2 = Vector2(home(KICKER).root.origin.x, home(KICKER).root.origin.y)
	return ((FOES[12].at as Vector2) - a).angle()

static func make(i: int) -> Dictionary:
	var h0 := home(i)
	var X: Transform3D = h0.root
	var p0 := Vector2(X.origin.x, X.origin.y)
	var y0 := atan2(X.basis.x.y, X.basis.x.x)
	var g: Array = GO[i]
	var ta := aimed(i)
	var bs: Array = []
	for b: Array in FIRE[i]:
		bs.append({"t": ta + float(b[0]), "n": int(b[1]), "at": mark(who(i)), "f": who(i), "ay": 0.0, "gp": 0.0})
	var c0: Vector2 = PODS[i / 2].at
	var out := (land[i / 2].basis * Vector3(1.0 if i % 2 == 1 else -1.0, 0, 0)) as Vector3      # robot 0 leaves over -x
	var e := Vector2(out.x, out.y)
	var pts: Array = [p0]
	var s: float = g[0]
	var t1: float = g[1]
	var hf := deg_to_rad(float(g[3]))
	if i == KICKER:
		hf = kick_yaw()
		pts.append((FOES[12].at as Vector2) - Vector2.from_angle(hf) * 1.62)
	else:
		pts.append(c0 + e * 1.75)
		pts.append_array(g[2])
	var L := 0.0
	for j in pts.size() - 1:
		L += (pts[j] as Vector2).distance_to(pts[j + 1])
	var n := maxi(2, int(round((t1 - s) / lerpf(0.42, 0.32, clampf((L / (t1 - s) - 1.0) / 2.0, 0.0, 1.0)))))
	var a := {"nm": "R%d" % i, "o": 0.13 * i, "seed": 1.7 * i, "go": [{"a": s, "b": t1, "n": n, "ft": "r", "ra": 0.45, "rb": 0.40 if i != KICKER else 0.24, "v0": 0.0, "pts": pts}], "bs": bs}
	var tmp := {"go": [a.go[0].duplicate(true)]}
	Q.compile(tmp)
	var h: Array = [[0.0, y0], [s, y0]]
	if i == KICKER:
		h.append([s + 0.45, y0 + wrapf(hf - y0, -PI, PI)])
	else:
		var t := s + 0.30
		while t < t1 - 0.5:
			var v := Q.pos(tmp, t + 0.10) - Q.pos(tmp, t - 0.04)
			h.append([t, float(h[-1][1]) + wrapf(v.angle() - float(h[-1][1]), -PI, PI)])
			t += 0.16
		h.append([t1, float(h[-1][1]) + wrapf(hf - float(h[-1][1]), -PI, PI)])
	a["h"] = h
	var last: float = ta + (float(FIRE[i][-1][0]) + 0.4 if not FIRE[i].is_empty() else 0.1)
	if i == KICKER:
		a["w"] = [[0.0, 1.0]]
		a["w"] = [[0.0, 1.0], [KT + 1.9, 1.0], [KT + 2.5, 0.0]]
	else:
		a["w"] = [[0.0, 1.0], [maxf(last + 0.25, s - 0.5), 1.0], [maxf(last + 0.7, s - 0.05), 0.0]] + ([[t1 + 0.1, 0.0], [t1 + 0.55, 1.0]] if i % 3 != 1 else [])
	a["lo"] = [[0.0, 1.0]]
	a["ay0"] = [[0.0, 0.0]]
	a["k"] = [[0.0, 0.0]] + ([[t1 - 0.30, 0.0], [t1 + 0.14, 1.03], [t1 + 0.25, 1.0]] if float(g[4]) > 0.0 else [])
	var lk: Array = [[0.0, 0.0], [s + 0.2, 0.0]]
	var sg := 1.0 if i % 2 == 0 else -1.0
	lk.append_array([[s + 0.45, 0.5 * sg], [s + 1.0, 0.5 * sg], [s + 1.25, -0.35 * sg], [t1 - 0.1, -0.3 * sg], [t1 + 0.7, 0.0], [t1 + 1.1 + 0.1 * (i % 4), 0.45 * sg], [t1 + 1.9, 0.45 * sg], [t1 + 2.2, -0.3 * sg], [t1 + 3.4, -0.3 * sg]])
	a["look"] = lk
	a["shots"] = []
	for b: Dictionary in bs:
		for j in int(b.n):
			a.shots.append(float(b.t) + 0.08 * j)
	aimkeys(a, s)
	return Q.compile(a)

static func aimkeys(c: Dictionary, rest: float) -> void:
	c["rest"] = rest
	var ay: Array = [[0.0, 0.0]]
	var gp: Array = [[0.0, 0.0]]
	for b: Dictionary in c.bs:
		var a: float = b.t - 0.05
		var e: float = b.t + 0.08 * int(b.n) + 0.06
		if ay.size() == 1:
			ay.append([a - 0.40, 0.0])
			gp.append([a - 0.40, 0.0])
		ay.append_array([[a, b.ay], [e, b.ay]])
		gp.append_array([[a, b.gp], [e, b.gp]])
	ay.append([maxf(rest, float(ay[-1][0]) + 0.3), ay[-1][1]])
	gp.append([maxf(rest, float(gp[-1][0]) + 0.3), gp[-1][1]])
	ay.append([float(ay[-1][0]) + 0.4, 0.0])
	gp.append([float(gp[-1][0]) + 0.4, 0.0])
	c["ay"] = ay
	c["gp"] = gp

static func lay(i: int) -> void:      # bring every burst onto its mark
	var c: Dictionary = acts[i]
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(rob(i, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	aimkeys(c, c.rest)

static func tread(w: Vector2) -> float:      # height of whatever a foot stands on
	var o := 0.0
	for k in 6:
		if w.distance_to(PODS[k].at) > 2.0:
			continue
		var q: Vector3 = (land[k] as Transform3D).affine_inverse() * Vector3(w.x, w.y, 0)
		var x := maxf(absf(q.x), absf(q.y)) if minf(absf(q.x), absf(q.y)) < 0.36 else 9.0
		if Vector2(q.x, q.y).length() < 0.55:
			o = maxf(o, P.FLOOR)
		elif x < 1.70:
			o = maxf(o, float(P.petal_z(x)[0]) * (1.0 - R.ss(1.60, 1.70, x)))
	return o

static func rob(i: int, t: float) -> Dictionary:
	var ta := aimed(i)
	var k := i / 2
	if t < ta - 0.24:
		var st := pod_state(k, t)
		var f := P.fold_pose(i % 2, st.u)
		f["root"] = (st.X as Transform3D) * (f.root as Transform3D)
		return f
	var c: Dictionary = acts[i]
	var p := Q.actor(c, t)
	var X: Transform3D = p.root
	var hs := {}
	for s: String in ["l", "r"]:
		var w: Vector3 = X * (p["f" + s] as Vector3)
		hs[s] = tread(Vector2(w.x, w.y))
	X.origin.z = 0.5 * (float(hs.l) + float(hs.r))
	p["root"] = X
	for s: String in ["l", "r"]:
		p["f" + s] = (p["f" + s] as Vector3) + Vector3(0, 0, float(hs[s]) - X.origin.z)
	if p.has("pins"):
		p.erase("pins")
	if i == KICKER and t > KT and t < KT + Kick.LEN:
		p = Bt.over(p, Kick.pose(t - KT), minf(R.ss(0.0, 0.07, t - KT), 1.0 - R.ss(Kick.LEN - 0.08, Kick.LEN, t - KT)))
	var w := R.ss(ta - 0.24, ta, t)
	if w < 1.0:
		var f := P.fold_pose(i % 2, pod_state(k, t).u)
		f["root"] = (land[k] as Transform3D) * (f.root as Transform3D)
		var o := R.mix(Bt.parts(f), Bt.parts(p), w)
		o.erase("pins")
		o["root"] = (f.root as Transform3D).interpolate_with(p.root, w)
		return o
	return p

static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	var g := ground(t)
	for i: int in [0, 1, 4, 5, 2, 3, 8, 9, 6, 7, 10, 11]:      # in the order the pods open
		if t < float(PODS[i / 2].open) - 0.02:
			continue      # shut in
		var p := rob(i, t)
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
		o.append(p)
	return o

# ================================================================ the enemy
static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var at: Vector2 = f.at
	var y0 := 2.6 + 0.7 * sin(i * 2.1)      # first they look where the noise comes from
	var near := 0
	for k in 6:
		if at.distance_to(PODS[k].at) < at.distance_to(PODS[near].at):
			near = k
	var y1: float = ((PODS[near].at as Vector2) - at).angle()
	if i == 12:
		y1 = ((PODS[3].at as Vector2) - at).angle()      # has eyes for the wrong pod
	var re := float(PODS[near].rel) + FALL
	var tn := re + 0.45 + 0.13 * (i % 5)
	var yaw := y0 + wrapf(y1 - y0, -PI, PI) * R.ss(tn, tn + 0.55, t)
	var up := R.ss(0.7 + 0.12 * (i % 4), 1.5 + 0.12 * (i % 4), t) * (1.0 - R.ss(re + 0.2, re + 0.7, t))      # head up, following the ship
	var fl := R.ss(re - 0.10, re + 0.06, t) * (1.0 - R.ss(re + 0.5, re + 1.0, t))      # flinch at the hit
	var k := 0.0
	for s: float in foe_shots(i):
		var d := t - s
		if d >= 0.0 and d < 0.4:
			k += exp(-d / 0.05)
	if not f.up:
		var u := R.ss(tn + 0.3, tn + 0.8, t) if i != 12 else R.ss(8.55, 9.0, t)
		var p := Bt.kneel(maxf(u, 0.25 * up) * (1.0 - 0.8 * fl), at, yaw, k)
		p["hpitch"] = float(p.hpitch) + 0.9 * up * (1.0 - u)
		return p
	var a := V.stand()
	a["hpitch"] = 0.65 * up
	a["hyaw"] = 0.5 * up * sin(i * 1.7)
	var b := V.aim()
	b["cpitch"] = float(b.get("cpitch", 0.0)) + 0.03 * k
	var p := R.mix(a, b, R.ss(tn + 0.1, tn + 0.7, t))
	if fl > 0.0:      # knees give, shoulders up
		p["pel"] = (p.pel as Vector3) + Vector3(-0.05, 0, -0.17) * fl
		p["cpitch"] = float(p.get("cpitch", 0.0)) - 0.35 * fl
	p["root"] = V.place(yaw, Vector3(at.x, at.y, 0))
	return p

static func foe_shots(i: int) -> Array:
	if i == 6 or i == 12:
		return []
	var o: Array = []
	var t := 4.75 + 0.17 * ((i * 5) % 7)
	while t < minf(9.0, float(ends[i]) - 0.02 if i < ends.size() else 9.0):
		for j in 3:
			o.append(t + 0.10 * j)
		t += 0.80 + 0.07 * (i % 3)
	return o

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(ends[i])
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ scenery
const BAGS := [[-3.05, 0.35, 1.95], [-1.75, -2.3, -0.3], [2.35, -2.2, -0.2], [2.40, 3.15, 6.05]]      # x, y from, y to. The last one is hit
static func bags(S: Array, T: Dictionary, t: float) -> void:
	var c0: Vector2 = PODS[WALL].at
	var d := t - float(PODS[WALL].rel) - FALL
	for w in BAGS.size():
		var q: Array = BAGS[w]
		var n := int(round((float(q[2]) - float(q[1])) / 0.51))
		for r in 4:
			for j in n - (r % 2) - (1 if r == 3 else 0):
				var h := fposmod(sin(j * 12.9 + r * 78.2 + w * 31.0) * 43758.5, 1.0)
				var c := Vector3(float(q[0]) + 0.05 * (h - 0.5), float(q[1]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 3 else 0.0)), 0.090 + 0.172 * r)
				if w == 3 and d > 0.0:
					var a := Vector2(c.x, c.y) - c0
					var k := clampf(1.7 - a.length(), 0.0, 1.7)
					var dir := (a + Vector2(0.5 if (j + r) % 2 == 0 else -0.5, 0.1)).normalized()
					if a.length() < 1.35 or r > 0:
						var v := Vector3(dir.x, dir.y, 0) * (2.0 + 3.6 * k * (0.6 + 0.6 * h)) + Z * (1.0 + 2.6 * h * k)
						c = R.bounce(c, v, d, 0.090, 1.1, 0.12, h * 6.0)[0]
				M.box(M.part(S, 0), T, c, Vector3(0.150, 0.250, 0.092) if w < 3 or d < 0.0 or h > 0.4 else Vector3(0.250, 0.150, 0.092), Bt.SAND if h > 0.45 else Bt.SAND2, Vector3(0.06, 0.06, 0.06))

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	bags(S, T, t)
	for q: Array in [[-0.2, 0.3, 0.32, 0.45, 0.62], [0.55, 0.45, 0.30, 0.30, 0.42], [-5.4, 1.6, 0.34, 0.50, 0.66], [5.2, -2.0, 0.45, 0.32, 0.60], [9.6, 5.2, 0.45, 0.45, 0.70]]:
		R.block(S, T, Vector3(q[0], q[1], float(q[4]) * 0.5), Vector3(q[2], q[3], float(q[4]) * 0.5))
	for i in FOES.size():
		V.build(S, T, foe(i, t))
	var n1 := S.size()
	draw_pods(S, T, t)
	K.shadow_only(S, n1)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
	if t < 6.4 or t > 8.4:
		var st := ship(t)
		seed_tubes(st)
		FX.shadow(S, st)

# ================================================================ fire, earth, smoke
static func hit_fx(S: Array, T: Dictionary, k: int, d: float) -> void:
	if d < 0.0 or d > 2.6:
		return
	var c := Vector3(PODS[k].at.x, PODS[k].at.y, 0)
	var pt := M.part(S, 8)
	var rp := B.ramp([[38, 34, 28], [56, 50, 41], [76, 68, 56], [94, 85, 70], [110, 100, 84], [132, 122, 104]])
	if d < 1.6:
		for j in 26:      # earth
			var h := fposmod(sin(j * 12.9 + k * 7.1) * 43758.5, 1.0)
			var h2 := fposmod(sin(j * 78.2 + k * 3.3) * 12543.1, 1.0)
			var a := j * 2.399 + k
			var v := Vector3(cos(a), sin(a), 0) * (1.6 + 3.2 * h) + Z * (3.4 + 3.6 * h2)
			var o := R.bounce(c + Vector3(cos(a), sin(a), 0) * 0.62, v, d, 0.02, 0.9, 0.18, h * 6.0)
			var z := 0.035 + 0.055 * h2
			M.cyl(pt, T, o[0], o[1], z, z * 0.8, 5, rp, {"edge": false})
	for j in 16:      # ring of dust, thrown low and then rolling
		var life := 1.5 + 0.9 * fposmod(j * 0.618, 1.0)
		if d > life:
			continue
		var g := d / life
		var a := j * TAU / 16.0 + 0.4 * sin(j * 3.1 + k)
		var r := 0.7 + (1.7 + 0.5 * sin(j * 5.0)) * (1.0 - pow(1.0 - g, 3.0))
		R.puff(pt, c + Vector3(cos(a) * r, sin(a) * r, 0.12 + 0.55 * sqrt(g)), 0.22 + 0.62 * sqrt(g), Color(0.55, 0.49, 0.39, 0.30 * (1.0 - g) * (1.0 - 0.6 * g)))
	for j in 5:      # column straight up the sides
		if d < 0.7:
			var g := d / 0.7
			var a := j * TAU / 5.0 + k
			R.puff(pt, c + Vector3(cos(a) * 0.8, sin(a) * 0.8, 0.3 + 2.0 * (1.0 - pow(1.0 - g, 2.0))), 0.20 + 0.40 * g, Color(0.44, 0.38, 0.30, 0.30 * (1.0 - g)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	draw_pods(S, T, t)
	for k in 6:
		var q: Dictionary = PODS[k]
		var c := Vector3(q.at.x, q.at.y, 0)
		hit_fx(S, T, k, t - float(q.rel) - FALL)
		var o := t - float(q.open)
		if o > -0.02 and o < 0.5:      # bolts blow
			for a: float in [52.0, 128.0, 232.0, 308.0]:
				var e: Vector3 = (land[k] as Transform3D) * P.pt3(a, 0.63, 0.8)
				R.flash(S, e, o, 0.22, 0.07)
				R.sparks(S, T, e, o, 7, 3.4, (e - c - Vector3(0, 0, 0.6)).normalized(), 0.35, int(a) + k)
		var pt := M.part(S, 8)
		if o > 0.22 and o < 1.0:      # petals slap the ground
			for a in 4:
				var e: Vector3 = (land[k] as Transform3D) * P.pt3(90.0 * a, 1.5, 0.02)
				Bt.soft(pt, e, o - 0.22, 0.26, (e - c).normalized() * 0.4, 0.7, 0.16)
		var dk := R.ss(9.3, 10.3, t)      # thinner and paler once the shadow of the ship lies under it: soft cover adds up with the shadow
		var sc := lerpf(0.20, 0.74, dk)
		if o > 0.3:      # hot jets keep smoking on the lying tail
			for s: float in [90.0, -90.0]:
				var e: Vector3 = (land[k] as Transform3D) * P.pt3(s, 2.02, 0.42)
				R.smoke(S, e, t + 0.13 * k, 0.19, 3.2, Color(sc, sc, sc + 0.01, lerpf(0.34, 0.15, dk)), 0.85, float(q.open) + 0.3)
			R.smoke(S, c + Vector3(0, 0, 0.1), t + 0.07 * k, 0.18, 2.4, Color(sc, sc, sc, lerpf(0.24, 0.10, dk)), 0.65, float(q.open) + 0.3)
	var pt := M.part(S, 8)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.045, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var g := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(g)) + Vector3(0, 0, 0.02 + 0.12 * g), 0.032 + 0.055 * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		var a := 0.12 + VT * d
		if a < float(s.L):
			R.streak(pt, T, p + x * a, p + x * minf(s.L, a + 1.7), 0.013)
		if d < 0.8:
			var hh := float((int(s.j) * 37 + int(s.i) * 5) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for i in FOES.size():
		var near := 0
		for k in 6:
			if (FOES[i].at as Vector2).distance_to(PODS[k].at) < (FOES[i].at as Vector2).distance_to(PODS[near].at):
				near = k
		var n := 0
		for t0: float in foe_shots(i):
			n += 1
			var d := t - t0
			if d < 0.0 or d > 0.5 or t0 > float(ends[i]):
				continue
			var p := V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
			var c := Vector3(PODS[near].at.x, PODS[near].at.y, 0)
			var open := t0 > float(PODS[near].open)
			var x := (V.gun_x(foe_up(i, t0)).basis * Vector3(1, 0, 0)).normalized()
			var L := maxf(0.6, p.distance_to(c) - 0.66) if not open else (p.distance_to(c) - 0.95 if t0 > float(PODS[near].open) + 1.1 else p.distance_to(c) + 2.2)      # over the curled pair, then off their chest plates
			var e := p + x * L
			if d < 0.045:
				R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
				R.puff(pt, p + x * 0.04, 0.06, Color(1.0, 0.97, 0.82, 0.9))
			var a := VT * d
			if a < L:
				var q0 := p + x * a
				var q1 := p + x * minf(L, a + 1.4)
				M.cyl(pt, T, (q0 + q1) * 0.5, x, 0.011, q0.distance_to(q1) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
			elif not open or t0 > float(PODS[near].open) + 1.1:
				R.sparks(S, T, e, d - L / VT, 7, 3.0, -x + Vector3(0, 0, 0.5), 0.30, n + i)
		var d := t - float(ends[i])
		if d > 0.0 and d < 1.6:
			if i != 6 and i != 12:
				V.hurt(S, T, (falls[i][0].root * (falls[i][0].pel as Vector3) if falls[i][0].has("root") else falls[i][0].pel) + Vector3(0, 0, 0.4), -(pushes[i] as Vector3).normalized() * 0.4 + Vector3(0, 0, 0.3), d, 0.6, i + 2)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
	if t < 6.4 or t > 8.4:
		var st := ship(t)
		seed_tubes(st)
		FX.ship(S, T, st)
		if t < 5.5:
			FX.downwash(S, T, t, func(t0: float) -> Dictionary: return ship(t0))
