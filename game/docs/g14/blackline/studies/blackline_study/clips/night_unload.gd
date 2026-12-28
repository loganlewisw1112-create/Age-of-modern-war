extends RefCounted
## The Nightline brings a full team in: brakes, drops its ramp and slides both side doors open while the roof gun comes up. Six Blacklines leave over the ramp in pairs and set up all round.
## The heavy ducks out of the left door with half a BG-60 in each hand, joins them, swings the gun onto its back and draws its carbine; the spotter leaves by the right door. Then the van shuts up and slips away.
## World: the van stops at 0, 0 and faces +x. Walking over floor, ramp and ground: the same method as the approved transport clip (ship_transport_storm.gd).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const N = preload("../nightline.gd")
const NM = preload("../nightmove.gd")
const P = preload("../pairmove.gd")
const H = preload("../breaker_gun.gd")
const Q = preload("squad_patrol.gd")
const G = preload("battle_18.gd")
const TR = preload("../transport.gd")
const ST = preload("zz_nightline.gd")      # stores on the walls
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 13.4
const STOP := 2.05
const RAMP := [2.02, 2.74]
const DOOR_T := [2.02, 2.62]
const SHUT := [8.70, 9.70]
const GO := 9.75
const CLEAR := 8.4      # nobody on the ramp from here on
const KH := P.KH

static func info() -> Dictionary:
	return {"title": "Nightline: unloads the squad", "len": LEN, "loop": false, "cw": 200, "ch": 130, "px": 0.5, "py": 0.56, "views": [165, 325], "K": 7}

# ================================================================ the van
static func speed(t: float) -> float:
	return P.V.path([[0.0, 7.6], [0.55, 7.2], [1.85, 0.7], [STOP, 0.0], [GO, 0.0], [GO + 1.2, 2.4], [GO + 3.2, 7.0], [LEN + 1.0, 9.0]], t)
static func steer(t: float) -> float:
	return 0.13 * R.ss(GO + 1.0, GO + 2.2, t)
static func tab() -> Array:
	return NM.drive("unload", LEN, speed, steer)
static func van(t: float) -> Vector3:
	var p := NM.place(tab(), t)
	var e := NM.place(tab(), STOP + 0.5)
	return Vector3(p.x - e.x, p.y - e.y, p.z)
static func ground(t: float) -> Vector2:
	var p := van(t)
	return Vector2(p.x - 1.0, 0).lerp(Vector2(-3.6, 0), R.ss(1.0, 3.6, t))
static func load_(t: float) -> Array:
	var o := NM.want(tab(), t, NM.wheels(tab(), t))
	if t > RAMP[1] and t < RAMP[1] + 0.05:      # ramp lands
		o[1] += 0.03
	for q: Array in [[3.05, 0.05], [3.12, 0.05], [3.60, 0.05], [3.68, 0.05], [4.15, 0.05]]:      # weight leaves
		if t > q[0] and t < float(q[0]) + 0.05:
			o[1] += 0.012
	if t > 3.55 and t < 3.65:      # the heavy steps off the left
		o[2] += 0.045
	return o
static func car(t: float) -> Dictionary:
	var q := P.V.spring("nunload", load_, t, 9.0, 0.45)
	var r: float = R.curve([[RAMP[0], 0.0], [RAMP[1], 1.0, "i"], [RAMP[1] + 0.07, 0.975, "o"], [RAMP[1] + 0.14, 1.0, "i"], [SHUT[0], 1.0], [SHUT[1], 0.0]], t)
	var d := R.ss(DOOR_T[0], DOOR_T[1], t) * (1.0 - R.ss(SHUT[0] + 0.1, SHUT[1] - 0.1, t))
	var w := R.ss(2.95, 3.6, t)
	var yw: float = P.V.path([[2.95, -PI / 2], [3.7, -2.85], [5.0, -3.25], [6.4, -2.70], [7.6, -3.05], [8.6, -PI / 2]], t)
	return {"light": "off", "g": NM.wheels(tab(), t), "steer": steer(t), "spin": NM.spin(tab(), t), "heave": q[0], "pitch": q[1], "roll": q[2], "ramp": clampf(r, 0.0, 1.0), "door": d,
		"gun": NM.rise(t, 2.35, 8.65), "gyaw": yw, "gel": 0.02 - 0.05 * w * (1.0 - R.ss(7.6, 8.6, t)), "clamp": 0.0}
static func stand(T: Dictionary, t: float) -> Dictionary:
	var p := van(t)
	return M.sub(T, Vector3(p.x, p.y, 0), p.z)
static func hull(t: float) -> Transform3D:
	return P.V.frame(N.body(stand(M.pose(Vector2.ZERO, 0.0), t), car(t)))

# ================================================================ the six. s = seat (0-2 left, 3-5 right, 0 nearest the ramp), n = pair, look = [time, point] each covers in turn
static var FT := {0: ["r", 1], 1: ["r", 1], 2: ["l", 0], 3: ["r", 1], 4: ["r", 1], 5: ["r", 1]}      # first foot, extra steps: no overlong last stride
static func plan() -> Array:
	return [
		{"s": 0, "n": 0, "pos": Vector2(-10.6, -1.55), "k": 1.0, "look": [[6.6, Vector2(-30, -9)], [8.4, Vector2(-32, 1)], [10.6, Vector2(-30, -12)]]},
		{"s": 3, "n": 0, "pos": Vector2(-10.6, 1.60), "k": 1.0, "look": [[6.9, Vector2(-31, 10)], [9.0, Vector2(-30, 2)], [11.4, Vector2(-30, 13)]]},
		{"s": 1, "n": 1, "pos": Vector2(-9.0, -4.55), "k": 1.0, "look": [[7.4, Vector2(-20, -24)], [9.4, Vector2(-26, -16)], [11.8, Vector2(-14, -27)]]},
		{"s": 4, "n": 1, "pos": Vector2(-9.0, 4.55), "k": 0.0, "look": [[7.7, Vector2(-22, 22)], [9.9, Vector2(-14, 27)], [12.0, Vector2(-26, 17)]]},
		{"s": 2, "n": 2, "pos": Vector2(-6.0, -4.45), "k": 0.0, "look": [[8.1, Vector2(-8, -28)], [10.0, Vector2(2, -27)], [12.1, Vector2(-9, -28)]]},
		{"s": 5, "n": 2, "pos": Vector2(-6.0, 4.45), "k": 1.0, "look": [[8.3, Vector2(-7, 28)], [10.4, Vector2(3, 27)], [12.4, Vector2(-8, 28)]]}]
static var acts: Array = []
static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in plan():
		acts.append(make(q))
	for n in 3:
		for i in acts.size():
			lay(i)
static func seat(k: int) -> Transform3D:
	return N.seat([3, 2, 1, 7, 6, 5][k])
static func make(q: Dictionary) -> Dictionary:
	var s := -1.0 if int(q.s) < 3 else 1.0
	var n: int = q.n
	var F := seat(q.s)
	var sx := F.origin.x
	var ga: float = 2.72 + 0.62 * n + (0.0 if s < 0.0 else 0.14)
	var pos: Vector2 = q.pos
	var pts: Array = [Vector2(sx, s * 0.44), Vector2(-3.75, s * 0.42), Vector2(-5.2, s * 0.44), Vector2(-6.5, s * (0.55 + 0.12 * n))]
	if n == 0:
		pts.append(Vector2(-8.6, s * 1.15))
	elif n == 1:
		pts.append(Vector2(-8.0, s * 1.75))
	else:
		pts.append(Vector2(-7.35, s * 1.70))
		pts.append(Vector2(-7.05, s * 3.25))
	pts.append(pos)
	var L := length_of(pts)
	var gb := ga + L / 2.75 + 0.45
	var bs: Array = []
	for f: Array in q.look:
		bs.append({"t": maxf(float(f[0]), gb + 0.25), "n": 0, "at": Vector3(f[1].x, f[1].y, 1.0), "ay": 0.0, "gp": 0.0})
	var y0 := PI / 2 if s < 0.0 else 1.5 * PI      # sits facing the aisle
	var go: Array = [{"a": ga, "b": gb, "n": int(FT[int(q.s)][1]) + int(round((gb - ga) / 0.300)), "ft": FT[int(q.s)][0], "ra": 0.55, "rb": 0.42, "pts": pts}]
	var h: Array = [[ga - 0.02, y0], [ga + 0.46, PI]]
	var w: Array = [[gb - 0.56, 0.0], [gb + 0.10, 1.0]]
	var k: Array = [[0.0, 0.0]]
	var tmp := {"go": [(go[0] as Dictionary).duplicate(true)]}
	Q.compile(tmp)
	var a0: Vector3 = bs[0].at
	var hf := atan2(a0.y - pos.y, a0.x - pos.x)
	var t := ga + 0.62
	while t < gb - 0.44:
		var d := Q.pos(tmp, t + 0.12) - Q.pos(tmp, t - 0.04)
		h.append([t, turn_to(h[-1][1], d.angle())])
		t += 0.14
	h.append([gb - 0.03, turn_to(h[-1][1], hf)])
	if float(q.k) > 0.0:
		k.append_array([[gb - 0.32, 0.0], [gb + 0.13, 1.03], [gb + 0.26, 1.0]])
	var lk: Array = [[0.0, 0.0], [ga + 1.2, 0.0], [ga + 1.45, 0.45 * s], [ga + 1.9, 0.45 * s], [ga + 2.2, 0.0]]
	var a := {"i": q.s, "n": n, "s": s, "sd": "r" if s < 0.0 else "l", "seed": float(q.s) * 1.7 + 0.4, "go": go, "h": h, "w": w, "k": k, "lo": [[0.0, 0.0]], "sul": [[0.0, 1.0]], "fold": 0.50,
		"hk": [[0.0, 1.0], [12.0, 0.6]], "look": lk, "lk": [[0.0, -0.10], [3.6, 0.0], [5.0, -0.08]], "ay0": [[0.0, 0.0]], "rel": [], "bs": bs, "ga": ga, "gb": gb, "shots": [], "mark": [], "tr": []}
	G.aimkeys(a)
	var c := Q.compile(a)
	for e: String in ["l", "r"]:      # it starts with its feet where it sat
		var f: Dictionary = c.pl[e][0]
		var p := F * Vector3(0.32, -0.17 if e == "l" else 0.17, 0)
		f.s = Vector3(p.x, p.y, 0)
		f.y = y0 + (-0.10 if e == "l" else 0.10)
		f["up"] = 0.02
	return settle(c)

# ---------------------------------------------------------------- floor, ramp and field
const XE := N.XT - 0.01
const XT := XE - 1.985
const RIB := 0.03
static func slope(_st: Dictionary) -> float:
	return tan(N.ramp_ang({}))

const RUN := {"l": [Vector3(0.210, 0.195, 0.250), Vector3(0.46, -0.76, -0.38), Vector3(0.25, -0.30, 0.9), 0.56],      # across the body, muzzle low over the outer side
	"r": [Vector3(0.215, -0.110, 0.285), Vector3(0.48, 0.72, -0.44), Vector3(0.30, 0.30, 0.90), 0.40]}
const DOOR := [Vector3(0.225, 0.055, 0.235), Vector3(0.66, 0.0, -0.75), Vector3(0.75, 0.0, 0.66), 0.50]      # in the hull and on the ramp: muzzle low, straight ahead between the knees
const STEEP := {"l": [Vector3(0.215, 0.165, 0.250), Vector3(0.10, -0.55, -0.83), Vector3(0.60, -0.55, 0.60), 0.50],      # muzzle down and out
	"r": [Vector3(0.235, -0.020, 0.270), Vector3(0.08, 0.54, -0.84), Vector3(0.85, 0.10, 0.42), 0.42]}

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

static func surf(x: float, y: float, st: Dictionary) -> Vector2:
	if st.get("field", false) or absf(y) > 0.95:
		return Vector2.ZERO
	var X: Transform3D = st.X
	var tl := X.basis.x.z / X.basis.x.x
	var z := 0.0
	var g := 0.0
	if x >= XE:
		z = N.FLOOR + X.origin.z + tl * x
		g = tl
	elif x > XT - 0.02:
		var ta := slope(st)
		z = N.FLOOR + ta * (x - XE) + RIB + X.origin.z + tl * x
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
	var fl := N.FLOOR + X.origin.z + tl * P.x
	var l := N.FLOOR + RIB + tg * (P.x - XE) + X.origin.z + tl * P.x
	l = 0.5 * (l + fl - sqrt((l - fl) * (l - fl) + 0.012))
	l = 0.5 * (l + sqrt(l * l + 0.010))
	l = lerpf(0.0, l, R.ss(XT - 0.55, XT + 0.35, P.x))
	return Vector2(l, tg * R.ss(XT - 0.4, XT + 0.4, P.x) * (1.0 - R.ss(XE - 0.45, XE + 0.45, P.x)))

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
	var dw := R.ss(XT - 1.1, XT - 0.3, Q.pos(c, t).x) * (1.0 - R.ss(0.8, 1.3, absf(Q.pos(c, t).y))) if t < CLEAR else 0.0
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
	var P0 := Q.pos(c, t)
	c["hu"] = Q.c1(c.hk, t)
	if P0.x < XT - 2.6 or t > CLEAR:
		return man(c, t, {"field": true})
	var r0: float = float(c.ga) - 0.42
	var w := 1.0 - R.ss(r0, float(c.ga) + 0.34, t)
	var X := hull(t)
	var s := TR.seat_pose(0.0)
	var acc := (speed(t + 0.05) - speed(t - 0.05)) / 0.1 if t < 2.4 else 0.0      # braking rocks them along the bench
	s["croll"] = clampf(acc * 0.012, -0.10, 0.10) * (-1.0 if int(c.i) < 3 else 1.0)
	s.hpitch = float(s.hpitch) + 0.02 * sin(t * 2.3 + i)
	s["hyaw"] = 0.5 * float(c.s) * R.ss(1.9, 2.3, t)      # heads turn to the ramp
	s.root = X * seat(c.i)
	if w >= 1.0:
		s.cl = ""
		s.cr = ""
		return s
	var q := man(c, t, {"X": Transform3D(X.basis, Vector3(X.origin.x, 0, X.origin.z))})
	stoop(q, 0.30 * R.ss(-5.3, -4.7, P0.x) * R.ss(float(c.ga), float(c.ga) + 0.3, t), c, t)
	if w > 0.0:
		q = into(q, s, w, 1.0 - R.ss(float(c.ga) - 0.16, float(c.ga) + 0.33, t))
		q.root = (q.root as Transform3D).interpolate_with(s.root, w)
		q.cl = ""
		q.cr = ""
		q.erase("pins")
	return q

# ================================================================ the heavy: out of the left door
const T_JOIN := 6.15      # barrel drops home
const T_HIP := 7.05       # gun on the hip rail
const T_BACK := 8.05      # locked on its back
const T_DRAW := 7.95
static func hroot(t: float) -> Vector3:
	return P.V.path([[2.70, Vector3(0.78, -0.42, 0)], [3.05, Vector3(0.735, -0.72, 0)], [3.48, Vector3(0.72, -1.18, 0)], [3.95, Vector3(0.72, -1.86, 0)], [4.42, Vector3(0.75, -2.42, 0)], [4.80, Vector3(0.78, -2.56, 0)]], t)
static func hfeet(d: Dictionary, X0: Transform3D, t: float) -> void:
	var y := -PI / 2
	var l := [{"d": -9.0, "u": 3.08, "s": Vector3(0.55, -0.72, 0.70), "y": y - 0.06, "p": [[2.86, 0.0], [3.08, -0.35]], "h": 0.10},
		{"d": 3.46, "u": 4.00, "s": Vector3(0.51, -1.47, 0.40), "y": y - 0.05, "p": [[3.46, 0.05], [3.56, 0.0], [3.78, 0.0], [4.00, -0.55]], "h": 0.10},
		{"d": 4.38, "u": 99.0, "s": Vector3(0.55, -2.82, 0), "y": y - 0.06, "p": [[4.38, 0.14], [4.50, 0.0]]}]
	var r := [{"d": -9.0, "u": 2.72, "s": Vector3(1.00, -0.28, 0.70), "y": y + 0.12, "p": [[2.55, 0.0], [2.72, -0.40]], "h": 0.08},
		{"d": 3.04, "u": 3.52, "s": Vector3(0.95, -1.06, 0.70), "y": y + 0.10, "p": [[3.04, 0.05], [3.12, 0.0], [3.30, 0.0], [3.52, -0.60]], "h": 0.12, "sk": 0.70},
		{"d": 3.96, "u": 99.0, "s": Vector3(1.03, -2.30, 0), "y": y + 0.24, "p": [[3.96, 0.10], [4.10, 0.0]]}]
	P.feet(d, X0, y, l, r, t, KH)
static func hbody(t: float) -> Dictionary:
	var a := P.k_cqb(1.0)
	var c := P.k_cqb(0.0)
	var duck := {"pel": Vector3(-0.10, 0, 1.40 / KH), "ppitch": -0.62, "pyaw": 0.0, "proll": 0.0, "cyaw": 0.0, "cpitch": -1.02, "croll": 0.0, "hyaw": 0.0, "hpitch": -0.10, "hroll": 0.0, "hoff": Vector3.ZERO,
		"kr": Vector3(1.0, 0.16, 0.10), "kl": Vector3(1.0, -0.12, 0.10), "polel": Vector3(-0.5, -0.9, -0.3), "poler": Vector3(-0.5, 0.9, -0.3)}
	var ks := [[0.0, duck], [2.70, duck], [3.05, {"pel": Vector3(-0.08, 0.02, 1.38 / KH)}], [3.48, {"pel": Vector3(-0.06, -0.02, 1.33 / KH), "ppitch": -0.60, "cpitch": -1.02, "hpitch": -0.05}],
		[3.95, {"pel": Vector3(-0.03, 0.02, 1.09 / KH), "ppitch": -0.42, "cpitch": -0.72, "hpitch": -0.08}],
		[4.42, {"pel": Vector3(-0.02, 0.0, 1.20 / KH), "ppitch": -0.20, "cpitch": -0.36, "hyaw": -0.25}],
		[4.85, {"pel": Vector3(-0.02, 0, 1.01), "ppitch": -0.14, "cpitch": -0.26, "hyaw": 0.0, "hpitch": -0.30}],
		[5.35, {"pel": Vector3(-0.05, 0.01, 0.985), "ppitch": -0.18, "cpitch": -0.34, "cyaw": 0.06, "hpitch": -0.34}],
		[T_JOIN - 0.28, {"pel": Vector3(-0.03, 0, 1.03), "cpitch": -0.18, "cyaw": 0.12, "hpitch": -0.06}],
		[T_JOIN, {"pel": Vector3(-0.03, 0, 1.00), "cpitch": -0.28, "hpitch": -0.22}],
		[T_JOIN + 0.45, {"cyaw": 0.36, "cpitch": -0.24}],
		[T_HIP, {"pel": Vector3(-0.03, 0, 1.02), "ppitch": -0.10, "cyaw": 0.56, "cpitch": -0.16, "hyaw": -0.10, "hpitch": -0.10}],
		[T_HIP + 0.55, {"cyaw": 0.10, "hyaw": -0.30}],
		[T_BACK, a], [T_BACK + 0.10, {"pel": (a.pel as Vector3) + Vector3(0.014, 0, -0.016)}], [T_BACK + 0.45, a], [9.10, a], [9.75, c]]
	return P.flow(ks, t)
static func top_hold(g: Dictionary, x: float, s: float, up: float) -> Dictionary:      # palm over the top, carried like a case
	return P.on(g, Vector3(x, 0.0, up), Vector3(0.05, -0.93 * s, -0.35), Vector3(0, -0.35 * s, 0.93), 1.0, 1.0 / KH)
static func heavy(t: float) -> Dictionary:
	var d := hbody(t)
	var rt := hroot(t)
	var X0 := K.at(rt, -PI / 2)
	d["root"] = X0
	hfeet(d, X0, t)
	d.erase("pins")
	d["rifle"] = false
	var u := R.ss(T_HIP + 0.02, T_BACK, t)
	d["railu"] = u
	d = R.full(d)
	var f := R.frames(d)
	# the two halves: hanging from the hands, then upright in front, then one gun
	var hr := P.hang(d, f, 1.0, 0.16)
	var hl := P.hang(d, f, -1.0, 0.16)
	var g1 := {"p": (hr.p as Vector3) * KH + Vector3(-1.185, 0.02, -0.225), "x": Vector3(1, 0, 0.02), "z": Z}
	var g2 := {"p": (hl.p as Vector3) * KH + Vector3(-1.72, -0.02, -0.050), "x": Vector3(1, 0, 0.0), "z": Z}
	var up := {"p": Vector3(0.46, 0.05, 0.02), "x": Vector3(0, 0, 1), "z": Vector3(-1, 0, 0)}
	var over_ := {"p": Vector3(0.46, 0.05, 0.36), "x": Vector3(0, 0, 1), "z": Vector3(-1, 0, 0)}
	var hip := P.rail(d, u)
	var gun := swing(P.seq([[0.0, g1], [5.30, up, 0.60, Vector3(0.10, 0, 0.10)]], t), hip, P.ss(T_JOIN + 0.12, T_HIP, t))
	var bar := P.seq([[0.0, g2], [5.84, over_, 0.80, Vector3(0.0, -0.10, 0.05)], [T_JOIN, up, 0.24]], t)
	d["hr"] = gun
	d["_bar"] = bar
	d["gun"] = {"recoil": 0.20 * R.ss(0.0, 0.3, u), "handle": clampf(1.0 - 4.0 * u, 0.0, 1.0), "only": "body" if t < T_JOIN else ""}
	# carbine: from the waist to the shoulder, as in the approved packing clip
	var sgw := P.waist(d)
	if t > T_DRAW:
		var yw: float = P.V.path([[9.1, 0.0], [9.9, -0.40], [11.0, -0.34], [12.0, 0.42], [13.4, 0.38]], t)
		var w := P.ss(9.10, 9.70, t)
		d["cyaw"] = float(d.cyaw) + 0.8 * yw
		d["hyaw"] = yw
		var q := P.carbine(d, P.LOW.lerp(Vector3(cos(yw), sin(yw), 0), w), w)
		f = R.frames(q)
		var mid := {"p": B.bp(f.chest, Vector3(0.300, -0.02, 0.05)) * KH, "x": B.bd(f.chest, Vector3(0.75, -0.62, -0.20)), "z": B.bd(f.chest, Vector3(0.2, 0.0, 1.0)), "fold": 0.35}
		q["sg"] = P.seq([[0.0, sgw], [T_DRAW + 0.55, mid, 0.53, Vector3(0.05, -0.10, 0.0)], [T_DRAW + 1.10, q.sg, 0.55, Vector3(0.04, 0, 0)]], t)
		d = q
	var sl: Dictionary = P.sg_l(d.sg) if d.has("sg") else P.sg_l(sgw)
	var sr: Dictionary = P.sg_r(d.sg) if d.has("sg") else P.sg_r(sgw)
	if t >= T_JOIN:      # one gun from here on
		bar = gun
	var hb := P.on(bar, Vector3(1.52, -0.070, 0.02), Vector3(0.0, 0.15, -0.95), Vector3(0, -1, 0), 1.0, 1.0 / KH)
	var side := P.on(gun, Vector3(1.38, 0.085, 0.02), Vector3(0.0, -0.15, -0.95), Vector3(0, 1, 0), 1.0, 1.0 / KH)
	d["rh"] = P.seq([[0.0, top_hold(gun, 1.185, 1.0, 0.262)], [5.45, side, 0.45], [6.66, P.on(gun, Vector3(0.95, 0.085, 0.0), Vector3(0.35, -0.10, -0.90), Vector3(0, 1, 0), 1.0, 1.0 / KH), 0.34], [T_HIP + 0.04, P.hr_r(gun), 0.34, Vector3(0, 0.05, 0)], [T_HIP + 0.62, P.hang(d, f, 1.0, 0.16), 0.34], [T_DRAW + 0.66, sr, 0.50, Vector3(0.05, 0, 0)]], t)
	d["lh"] = P.seq([[0.0, top_hold(bar, 1.72, -1.0, 0.085)], [5.60, hb, 0.55], [6.62, P.on(bar, Vector3(1.05, -0.085, 0.0), Vector3(0.3, 0.10, -0.90), Vector3(0, -1, 0), 1.0, 1.0 / KH), 0.34], [T_HIP, P.hr_l(gun), 0.36, Vector3(0, -0.05, 0)], [T_HIP + 0.42, P.hang(d, f, -1.0, 0.16), 0.36], [T_DRAW - 0.02, sl, 0.40, Vector3(-0.02, -0.08, 0)]], t)
	return d
## From item a to item b, turning about the middle of the gun's body, so that the hands on it hardly travel.
static func swing(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0 or w >= 1.0:
		return a if w <= 0.0 else b
	var c := Vector3(0.86, 0, 0)
	var o := P.mixi(a, b, w)
	var m := B.bp(P.fr(a), c).lerp(B.bp(P.fr(b), c), w) + Vector3(0.02, 0.03, 0.30) * sin(PI * pow(w, 0.75))
	o.p = Vector3.ZERO
	o.p = m - B.bp(P.fr(o), c)
	return o
static func heavy_o(t: float) -> Dictionary:
	return {"t": t, "out": R.ss(T_HIP + 0.55, T_BACK - 0.08, t), "jaw": R.ss(T_BACK - 0.12, T_BACK + 0.08, t)}

# ================================================================ the spotter: out of the right door
static func sroot(t: float) -> Vector3:
	return P.V.path([[2.76, Vector3(0.78, 0.50, 0)], [3.08, Vector3(0.67, 0.78, 0)], [3.44, Vector3(0.65, 1.18, 0)], [3.86, Vector3(0.65, 1.78, 0)], [4.24, Vector3(0.65, 2.42, 0)], [4.62, Vector3(0.65, 2.74, 0)]], t)
static func spotter(t: float) -> Dictionary:
	var y := PI / 2
	var duck := {"pel": Vector3(-0.08, 0, 1.36), "ppitch": -0.50, "pyaw": 0.0, "proll": 0.0, "cyaw": 0.05, "cpitch": -0.86, "croll": 0.0, "hyaw": 0.0, "hpitch": -0.10, "hroll": 0.0, "hoff": Vector3.ZERO,
		"kr": Vector3(1.0, 0.14, 0.10), "kl": Vector3(1.0, -0.12, 0.10), "polel": Vector3(-0.35, -1, -0.5), "poler": Vector3(-0.6, 0.9, -0.5)}
	var e := P.k_stand()
	var ks := [[0.0, duck], [2.76, duck], [3.44, {"pel": Vector3(-0.05, -0.02, 1.30), "ppitch": -0.50, "cpitch": -0.86}], [3.86, {"pel": Vector3(-0.02, 0.02, 0.93), "ppitch": -0.30, "cpitch": -0.50}],
		[4.24, {"pel": Vector3(-0.01, 0, 0.97), "ppitch": -0.16, "cpitch": -0.26, "hyaw": 0.35, "hpitch": -0.10}], [4.75, e],
		[5.6, {"hyaw": -0.55, "cyaw": -0.05}], [6.7, {"hyaw": -0.50, "cyaw": -0.05}], [7.4, {"hyaw": 0.45, "cyaw": 0.30}], [8.9, {"hyaw": 0.40, "cyaw": 0.30}], [9.5, {"hyaw": -0.20, "cyaw": 0.05}], [11.2, {"hyaw": -0.15, "cyaw": 0.05}], [11.8, {"hyaw": 0.55, "cyaw": 0.32}], [13.4, {"hyaw": 0.50, "cyaw": 0.32}]]
	var d := P.flow(ks, t)
	d.pel += Vector3(0, 0, 0.003 * sin(t * 2.0))
	var X0 := K.at(sroot(t), y)
	d["root"] = X0
	var l := [{"d": -9.0, "u": 3.10, "s": Vector3(0.90, 0.80, 0.70), "y": y - 0.06, "p": [[2.90, 0.0], [3.10, -0.35]], "h": 0.10},
		{"d": 3.42, "u": 3.90, "s": Vector3(0.77, 1.48, 0.40), "y": y - 0.05, "p": [[3.42, 0.05], [3.52, 0.0], [3.70, 0.0], [3.90, -0.55]], "h": 0.10},
		{"d": 4.22, "u": 99.0, "s": Vector3(0.80, 2.88, 0), "y": y - 0.10, "p": [[4.22, 0.16], [4.34, 0.0]]}]
	var r := [{"d": -9.0, "u": 2.76, "s": Vector3(0.66, 0.36, 0.70), "y": y + 0.10, "p": [[2.60, 0.0], [2.76, -0.40]], "h": 0.08},
		{"d": 3.06, "u": 3.48, "s": Vector3(0.54, 1.10, 0.70), "y": y + 0.08, "p": [[3.06, 0.05], [3.14, 0.0], [3.30, 0.0], [3.48, -0.60]], "h": 0.12, "sk": 0.70},
		{"d": 3.86, "u": 4.30, "s": Vector3(0.51, 2.08, 0), "y": y + 0.10, "p": [[3.86, 0.10], [3.98, 0.0], [4.12, 0.0], [4.30, -0.55]], "h": 0.07},
		{"d": 4.62, "u": 99.0, "s": Vector3(0.48, 2.60, 0), "y": y + 0.28, "p": [[4.62, 0.10], [4.74, 0.0]]}]
	P.feet(d, X0, y, l, r, t)
	d["lgrip"] = 0.56
	P.put_rifle(d, P.ready_rifle(d))
	return d
static func spot_o(t: float) -> Dictionary:
	return {"t": t, "plate": true, "radar": R.ss(5.0, 6.2, t), "ryaw": 0.9 * sin(maxf(0.0, t - 6.0) * 0.8) * R.ss(6.0, 7.0, t), "lens": 0.0}

# ================================================================ picture
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	for i in acts.size():
		if t < 1.95:
			continue
		var p := rob(i, t)
		p["root"] = shift(t) * (p.root as Transform3D)
		o.append(p)
	return o
static func props(S: Array, T: Dictionary, t: float) -> void:
	var n0: int = S.size()
	N.nightline(S, stand(T, t), car(t))
	var a := car(t)
	if a.ramp > 0.0 or a.door > 0.0:
		var n: int = S.size()
		ST.stores(S, T, 0.0, false)
		R._move(S, n, S.size(), hull(t))
	if t > 1.95:
		var h := heavy(t)
		var n: int = S.size()
		P.heavy(S, T, h, heavy_o(t))
		if t < T_JOIN:
			n = S.size()
			H.rifle(S, B.fx(T, h._bar.p, h._bar.x, h._bar.z), {"only": "barrel"})
			R._move(S, n, S.size(), h.root)
		P.spotter(S, T, spotter(t), spot_o(t))
	R._move(S, n0, S.size(), shift(t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var n: int = S.size()
	for k in 11:      # tyre dust in the world, then moved with the camera
		var st := 0.09
		var b := (floorf(t / st) - k) * st
		var v := speed(maxf(b, 0.0))
		if v < 1.2 or b < -0.9:
			continue
		var p := van(b)
		var i := posmod(int(round(b / st)), 2)
		var q := Vector2(p.x, p.y) + Vector2(N.RX if k % 2 else N.FX, -N.WY if i else N.WY).rotated(p.z)
		R.dust(S, Vector3(q.x, q.y, 0.05), t - b, 0.40 * clampf(v / 7.0, 0.35, 1.0), Vector3(0.25 if b < STOP else -0.2, 0, 0), 0.95)
	for k in 4:      # the ramp lands
		R.dust(S, Vector3(XT + 0.05, 0.6 * (k - 1.5), 0.03), t - RAMP[1], 0.34, Vector3(-0.5, 0.15 * (k - 1.5), 0), 0.8)
	for q: Array in [[3.96, Vector3(1.03, -2.30, 0), 0.20], [4.38, Vector3(0.55, -2.82, 0), 0.16], [3.86, Vector3(0.51, 2.08, 0), 0.13], [4.22, Vector3(0.80, 2.88, 0), 0.11], [5.30, Vector3(0.84, -3.22, 0), 0.10]]:
		R.dust(S, q[1], t - float(q[0]), q[2], Vector3(0, 0, 0.02), 0.6)
	var pt := M.part(S, 8)
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 1.8 and (q.s as Vector3).x < XT and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					G.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.09, -R.fwd(q.y, 0) * 0.10, 0.34, 0.11)
	R._move(S, n, S.size(), shift(t))
static func dbg() -> void:
	setup()
	for c: Dictionary in acts:
		print("CHK seat %d leaves %.2f stops %.2f" % [c.i, c.ga, c.gb])
	var lo := {}
	for i in acts.size():      # planted feet must not slide; heads must clear the lintel; nobody walks through anybody
		var t := 2.0
		while t < 9.0:
			var p := rob(i, t)
			var f := R.frames(p)
			var hd: Vector3 = (p.root as Transform3D) * B.bp(f.head, Vector3(0, 0, 0.22))
			if hd.x > N.XT - 0.25 and hd.x < N.XT + 0.25:
				lo[i] = maxf(lo.get(i, 0.0), hd.z - N.FLOOR)
			t += 0.04
		print("CHK seat %d head at the opening %.2f above the floor (lintel 2.10)" % [i, lo.get(i, 0.0)])
	var m := 9.0
	var at := ""
	var t := 2.0
	while t < 9.0:
		for i in acts.size():
			for j in i:
				var a := (rob(i, t).root as Transform3D).origin
				var b := (rob(j, t).root as Transform3D).origin
				if Vector2(a.x - b.x, a.y - b.y).length() < m and t > 2.4:
					m = Vector2(a.x - b.x, a.y - b.y).length()
					at = "%.2f: %d %d" % [t, i, j]
		t += 0.08
	print("CHK closest two %.2f m at %s" % [m, at])
