extends RefCounted
## Blacklines on foot in and around the Atlas box trailer: out of the docks, along the walkway, over the rear ramp or down the side steps, and back in again.
## The method is the approved one from the Mastodon's unloading clip; the floor, ramp and steps here are the trailer's. The trailer stands at 0, 0, heading 0.
const R = preload("../blackline_study/rig.gd")
const B = preload("../blackline_study/blackline_model.gd")
const K = preload("../blackline_study/veh_kit.gd")
const Q = preload("../blackline_study/clips/squad_patrol.gd")
const G = preload("../blackline_study/clips/battle_18.gd")
const X = preload("trailer.gd")
const V = preload("boxmove.gd")
const M = R.M
const FR = preload("../blackline_study/clips/full_reload.gd")
const Z := Vector3(0, 0, 1)
const XE := X.XR + 0.03      # ramp hinge
const XT := -12.72           # where its tip meets the ground
const RIB := 0.02
const YR := 1.62             # half width of the ramp
const DX := 4.98             # middle of the side doors
const FOLD := 0.52
static func slope() -> float:
	return tan(X.ramp_ang())
## Tread i (0-5) of the side steps: [middle, height], measured on the open door.
static func tread(i: int) -> Vector2:
	var t := 0.30 + i * 0.36
	return Vector2(1.939 + 0.728 * t, 1.811 - 0.686 * t)

const RUN := {"l": [Vector3(0.210, 0.195, 0.250), Vector3(0.46, -0.76, -0.38), Vector3(0.25, -0.30, 0.9), 0.56],
	"r": [Vector3(0.215, -0.110, 0.285), Vector3(0.48, 0.72, -0.44), Vector3(0.30, 0.30, 0.90), 0.40]}
const DOOR := [Vector3(0.225, 0.055, 0.235), Vector3(0.66, 0.0, -0.75), Vector3(0.75, 0.0, 0.66), 0.50]      # indoors, on the ramp and on the steps: muzzle low, straight ahead
const STEEP := {"l": [Vector3(0.215, 0.165, 0.250), Vector3(0.10, -0.55, -0.83), Vector3(0.60, -0.55, 0.60), 0.50],
	"r": [Vector3(0.235, -0.020, 0.270), Vector3(0.08, 0.54, -0.84), Vector3(0.85, 0.10, 0.42), 0.42]}

## Height of the ground under a point and its slope along x.
static func surf(x: float, y: float, _st: Dictionary) -> Vector2:
	var a := absf(y)
	if x >= XE and x < X.XF and a < 1.90:
		return Vector2(X.FL, 0.0)
	if x < XE and x > XT - 0.02 and a < YR:
		var z := X.FL + slope() * (x - XE) + RIB
		return Vector2(maxf(z, 0.0), slope() if z > 0.0 else 0.0)
	if x > X.DX0 - 0.05 and x < X.DX1 + 0.05 and a < 3.68:
		for i in 6:
			if a < tread(i).x + 0.13:
				return Vector2(tread(i).y, 0.0)
	return Vector2.ZERO
static func over(x: float, y: float, st: Dictionary) -> float:
	return surf(x, y, st).x
static func low(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b - sqrt((a - b) * (a - b) + k))
static func high(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k))
static func ride(P: Vector2, _st: Dictionary) -> Vector2:      # height the hips ride at and the slope they feel, smoothed over a stride
	var a := absf(P.y)
	if P.x > X.DX0 - 0.7 and P.x < X.DX1 + 0.7 and a > 0.9:      # side steps
		var l := low(X.FL, X.FL - 0.850 * (a - 1.95), 0.030)
		return Vector2(high(l, 0.0, 0.020) - 0.004, 0.0)
	if P.x > XE + 1.2:
		return Vector2(X.FL if a < 1.9 and P.x < X.XF else 0.0, 0.0)
	if P.x < XT - 0.9 or a > YR + 0.2:
		return Vector2.ZERO
	var tg := slope()
	var h := high(low(X.FL + RIB + tg * (P.x - XE), X.FL, 0.012), 0.0, 0.010)
	h = lerpf(0.0, h, R.ss(XT - 0.55, XT + 0.35, P.x))
	return Vector2(h, tg * R.ss(XT - 0.4, XT + 0.4, P.x) * (1.0 - R.ss(XE - 0.45, XE + 0.45, P.x)))
static func inside(P: Vector2) -> float:      # 1 in the trailer, on the ramp and on the steps
	var a := absf(P.y)
	var r := R.ss(XT - 1.1, XT - 0.3, P.x) * (1.0 - R.ss(1.75, 2.1, a)) * (1.0 - R.ss(X.XF, X.XF + 0.5, P.x))
	return maxf(r, R.ss(X.DX0 - 0.6, X.DX0, P.x) * (1.0 - R.ss(X.DX1, X.DX1 + 0.6, P.x)) * (1.0 - R.ss(3.7, 4.4, a)))

static func turn_to(a: float, b: float) -> float:
	return a + wrapf(b - a, -PI, PI)
static func length_of(P: Array) -> float:
	var l := 0.0
	for i in P.size() - 1:
		l += (P[i] as Vector2).distance_to(P[i + 1])
	return l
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
static func stair(v: Vector3) -> bool:
	return v.x > X.DX0 - 0.05 and v.x < X.DX1 + 0.05 and absf(v.y) > 1.6 and absf(v.y) < 4.1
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
	var dz: float = (E[0] as Vector3).z - (A[0] as Vector3).z
	if sl < 0.01 and absf(dz) > 0.10 and (stair(q0.s) or stair(q.s)):      # side steps: down = out first, then down; up = lift first, then forward
		var g := 1.0 - pow(1.0 - minf(1.0, s / 0.86), 1.7) if dz < 0.0 else pow(s, 1.5)
		var o2 := Q.foot(c, k, lerpf(float(q0.u) + 0.0005, float(q.d) - 0.0005, g))
		var ed := R.ss(0.42, 1.0, s) if dz < 0.0 else R.ss(0.0, 0.62, s)
		var eg := g * g * (3.0 - 2.0 * g)
		var flat := ((A[0] as Vector3) - (fA[0] as Vector3)).lerp((E[0] as Vector3) - (fE[0] as Vector3), eg)
		w = Vector3((o2[0] as Vector3).x + flat.x, (o2[0] as Vector3).y + flat.y, lerpf((A[0] as Vector3).z, (E[0] as Vector3).z, ed) + 0.35 * maxf(hi, 0.0))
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
	var P0 := Q.pos(c, t)
	var on := near(P0)
	if on <= 0.0:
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
	return minf(o * 1.30, 0.24) * on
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
	var dw := inside(Q.pos(c, t))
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

static func into(p: Dictionary, q: Dictionary, w: float, wg := -1.0, X = null) -> Dictionary:      # wg = weight for the rifle, when it comes later than the body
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
	if X != null:      # the body slides off the seat while the feet stay where they stand
		o["root"] = (p.root as Transform3D).interpolate_with(X, w)
		var mv: Vector3 = (o.root as Transform3D).basis.inverse() * ((p.root as Transform3D).origin - (o.root as Transform3D).origin)
		for k: String in ["l", "r"]:
			o["f" + k] = (o["f" + k] as Vector3) + mv
	var a: Vector3 = o.pel
	Q.legs(o)
	o["rp"] = (o.rp as Vector3) + (o.pel as Vector3) - a
	Q.reach(o)
	return o

## Where feet and floor need extra care: close to the ramp and the side steps.
static func near(P: Vector2) -> float:
	var a := absf(P.y)
	var r := R.ss(XT - 1.5, XT - 0.6, P.x) * (1.0 - R.ss(XE + 0.9, XE + 1.8, P.x)) * (1.0 - R.ss(1.8, 2.2, a))
	return maxf(r, R.ss(X.DX0 - 0.7, X.DX0 - 0.2, P.x) * (1.0 - R.ss(X.DX1 + 0.2, X.DX1 + 0.7, P.x)) * R.ss(0.9, 1.3, a) * (1.0 - R.ss(4.0, 4.6, a)))
## Feet stay off the hinge line and the ramp's tip, and land in the middle of a tread: every second one, the first and last on floor and ground.
static func settle(c: Dictionary) -> Dictionary:
	var all: Array = []
	for k: String in ["l", "r"]:
		for q: Dictionary in c.pl[k]:
			var s: Vector3 = q.s
			if q.has("up"):
				continue
			var a := absf(s.y)
			if s.x > X.DX0 - 0.25 and s.x < X.DX1 + 0.25 and a > 1.50 and a < 4.1:
				all.append(q)
				continue
			if a > YR:
				continue
			var cx := cos(float(q.y))
			var lo := minf(0.135 * cx, -0.11 * cx) - 0.02
			var hi := maxf(0.135 * cx, -0.11 * cx) + 0.02
			for e: float in [XE, XT]:
				if s.x + lo < e and s.x + hi > e:
					s.x = e - lo if e - lo - s.x < s.x - (e - hi) else e - hi
			q.s = s
	all.sort_custom(func(u, v): return u.d < v.d)
	var rows := [1.70, tread(1).x, tread(3).x, tread(5).x, 3.98]
	if all.size() > 1 and absf((all[0].s as Vector3).y) > absf((all[-1].s as Vector3).y):
		rows.reverse()      # going up
	var last := -1
	for q: Dictionary in all:      # nearest free row, in order
		var s: Vector3 = q.s
		var best := mini(last + 1, 4)
		for i in range(last + 1, 5):
			if absf(absf(s.y) - float(rows[i])) < absf(absf(s.y) - float(rows[best])):
				best = i
		best = mini(best, last + 1) if last >= 0 else best
		last = best
		q.s = Vector3(clampf(s.x, X.DX0 + 0.22, X.DX1 - 0.22), signf(s.y) * (float(rows[best]) + 0.02), s.z)
	return c

# ================================================================ one robot leaves its dock
## q: i = dock, ga = moment it steps off, pts = way after the walkway (Vector2, last = where it stands), v = speed, k = 1 kneels there, look = [[t, Vector2]..] what it covers, side = true: out of the side door
static func leave(q: Dictionary) -> Dictionary:
	var i: int = q.i
	var s := -1.0 if i < 12 else 1.0
	var D := X.dock(i).origin
	var ga: float = q.ga
	var door: bool = q.get("side", false)
	var f := 1.0 if door else -1.0      # forward to the doors, back to the ramp
	var pts: Array = [Vector2(D.x, D.y), Vector2(D.x + f * 0.12, s * 0.92), Vector2(D.x + f * 0.75, s * 0.50)]
	var go: Array = []
	var gb: float
	if door:
		var e := [Vector2(DX - 0.62, s * 0.46), Vector2(DX - 0.10, s * 0.88), Vector2(DX, s * 1.55), Vector2(DX, s * 3.10), Vector2(DX, s * 4.30)]
		var a: Array = pts.slice(0, 2 if D.x + 0.75 > DX - 0.8 else 3) + e
		var v0: float = q.get("vs", 2.05)
		var La := length_of(a)
		var t1 := ga + La / v0 + 0.25
		go.append({"a": ga, "b": t1, "n": int(round((t1 - ga) * v0 / 0.537)), "ft": "r", "ra": 0.5, "rb": 0.0, "pts": a})
		var b: Array = [a[-1]] + (q.pts as Array)
		var Lb := length_of(b)
		gb = t1 + (Lb - 0.5 * v0 * 0.4) / float(q.get("v", 3.1)) + 0.41
		go.append({"a": t1, "b": gb, "n": int(round((gb - t1) / 0.300)), "ft": "r" if int(go[0].n) % 2 == 0 else "l", "ra": 0.4, "rb": 0.42, "v0": v0, "pts": b})
	else:
		pts.append_array([Vector2(minf(D.x - 1.4, -7.4), s * 0.50), Vector2(-9.0, s * 0.52), Vector2(-12.9, s * 0.58)])
		if D.x - 0.75 < -7.4:
			pts.remove_at(3)
		pts.append_array(q.pts)
		gb = ga + length_of(pts) / float(q.get("v", 3.0)) + 0.45
		go.append({"a": ga, "b": gb, "n": int(round((gb - ga) / (0.300 if float(q.get("v", 3.0)) > 2.6 else 0.335))), "ft": "r", "ra": 0.55, "rb": 0.42, "pts": pts})
	return finish(q, go, ga, gb, PI / 2 if s < 0.0 else 1.5 * PI, s, X.dock(i), 0.025)
## Shared: headings along the way, aim points, feet. y0 = heading at the start, F = where it stands before (null = on the ground).
static func finish(q: Dictionary, go: Array, ga: float, gb: float, y0: float, s: float, F = null, up := 0.0) -> Dictionary:
	var tmp := {"go": go.map(func(g): return (g as Dictionary).duplicate(true))}
	Q.compile(tmp)
	var bs: Array = []
	for f: Array in q.look:
		if not bs.is_empty() and maxf(float(f[0]), gb + 0.25) < float(bs[-1].t) + 0.9:
			continue
		bs.append({"t": maxf(float(f[0]), gb + 0.25), "n": int(f[2]) if f.size() > 2 else 0, "at": Vector3(f[1].x, f[1].y, 1.0), "ay": 0.0, "gp": 0.0})
	var h: Array = [[ga - 0.02, y0]]
	var t := ga + 0.20
	while t < gb - 0.44:
		var d := Q.pos(tmp, t + 0.16) - Q.pos(tmp, t - 0.02)
		if d.length() > 0.02:
			h.append([t, turn_to(h[-1][1], d.angle())])
		t += 0.14
	var pos: Vector2 = (go[-1].pts as Array)[-1]
	h.append([gb - 0.03, turn_to(h[-1][1], atan2((bs[0].at as Vector3).y - pos.y, (bs[0].at as Vector3).x - pos.x) if not bs.is_empty() else float(q.get("yaw", h[-1][1])))])
	var w: Array = [[gb - 0.56, 0.0], [gb + 0.10, 1.0]] if q.get("aim", true) else [[0.0, 0.0]]
	var k: Array = [[0.0, 0.0]]
	if float(q.get("k", 0.0)) > 0.0:
		k.append_array([[gb - 0.32, 0.0], [gb + 0.13, 1.03], [gb + 0.26, 1.0]])
	var a := {"i": q.get("i", 0), "s": s, "sd": q.get("sd", "r" if s < 0.0 else "l"), "seed": float(q.get("i", 0)) * 1.7 + 0.4, "go": go, "h": h, "w": w, "k": k, "lo": [[0.0, 0.0]], "sul": [[0.0, 1.0]], "fold": FOLD,
		"hk": [[0.0, float(q.get("hu", 0.6))]], "look": [[0.0, 0.0]], "lk": [[0.0, -0.10]], "ay0": [[0.0, 0.0]], "rel": [], "bs": bs, "ga": ga, "gb": gb, "shots": [], "mark": [], "tr": []}
	if not bs.is_empty():
		G.aimkeys(a)
	var c := Q.compile(a)
	if F != null:
		for e: String in ["l", "r"]:      # it starts with its feet where the dock held them
			var f: Dictionary = c.pl[e][0]
			var p := (F as Transform3D) * Vector3(0.0, -0.14 if e == "l" else 0.14, 0)
			f.s = Vector3(p.x, p.y, 0)
			f.y = y0 + (-0.06 if e == "l" else 0.06)
			f["up"] = up
	return settle(c)
## The robot of leave() at time t: hanging in its dock, stepping out of it, walking, covering.
static func rob(c: Dictionary, t: float) -> Dictionary:
	c["hu"] = Q.c1(c.hk, t)
	var ga: float = c.ga
	var w := 1.0 - R.ss(ga - 0.38, ga + 0.32, t)
	if w <= 0.0:
		return man(c, t, {})
	var s := docked(int(c.i))
	if w >= 1.0:
		return s
	var q := man(c, t, {})
	q = into(q, s, w, 1.0 - R.ss(ga - 0.12, ga + 0.36, t), s.root)
	q.cl = ""
	q.cr = ""
	q.erase("pins")
	return q
static func docked(i: int) -> Dictionary:
	var p := K.rack_pose([0.0, 0.03, -0.02, 0.02][i % 4])
	p["hyaw"] = [0.0, 0.08, -0.07, 0.05, 0.0][i % 5]
	p["root"] = X.dock(i)
	return p
## Turn the aim so that the muzzle really points at what it covers. Call a few times.
static func lay(c: Dictionary) -> void:
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(rob(c, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	G.aimkeys(c)
## Docks still full at time t, drawn from stored parts; the walking ones come back as poses.
static func crowd(S: Array, acts: Array, t: float, F := Transform3D.IDENTITY) -> Array:
	var o: Array = []
	for c: Dictionary in acts:
		if t < float(c.ga) - 0.38:
			dock(S, int(c.i), F)
		else:
			o.append(rob(c, t))
	return o
static func dock(S: Array, i: int, F := Transform3D.IDENTITY) -> void:
	V.put(S, V.store("dock%d" % i, func(P: Array, T: Dictionary) -> void: R.build(P, T, docked(i))), F)
## Clamp opening for each dock: they let go just before the robot moves.
static func clamps(acts: Array, t: float) -> Array:
	var o: Array = []
	o.resize(24)
	o.fill(1.0)
	for c: Dictionary in acts:
		if c.has("i"):
			o[int(c.i)] = snappedf(1.0 - R.ss(float(c.ga) - 0.62, float(c.ga) - 0.30, t), 0.02)
	return o
## Moment the last of them is clear of the ramp and the side steps.
static func all_out(acts: Array) -> float:
	var m := 0.0
	for c: Dictionary in acts:
		var t := float(c.gb)
		while t > float(c.ga):
			var P := Q.pos(c, t)
			if surf(P.x, P.y, {}).x > 0.0 or (P.x > XT - 0.6 and P.x < XE and absf(P.y) < YR + 0.4) or (absf(P.x - DX) < 1.0 and absf(P.y) < 4.2):
				break
			t -= 0.02
		m = maxf(m, t)
	return m
## Check of one share of the robots: legs and arms within reach, planted feet stay put, nothing under the floor, distance to the others. part = [k, n]: every n-th robot from k.
static func pose_of(c: Dictionary, t: float) -> Dictionary:
	return home(c, t, float(c.get("arm", -1.0))) if c.has("in") else rob(c, t)
static func report(acts: Array, t0: float, t1: float, step := 0.02, part := [0, 1]) -> void:
	var w := {}
	var worse := func(k: String, v: float, t: float, who: String) -> void:
		if not w.has(k) or v > float(w[k][0]):
			w[k] = [v, t, who]
	for m in acts.size():
		if m % int(part[1]) != int(part[0]):
			continue
		if m == 0:
			print("NOTE last one clear of ramp and steps at %.2f" % all_out(acts))
		var c: Dictionary = acts[m]
		var old := {}
		var t := t0 if c.has("in") else maxf(t0, float(c.ga) - 0.4)
		while t < t1:
			var p := pose_of(c, t)
			var f := R.frames(p)
			var H: Transform3D = p.root
			var nm := "robot %s" % str(c.i)
			worse.call("pelvis under", 0.10 - ((H * (p.pel as Vector3)).z - surf(H.origin.x, H.origin.y, {}).x), t, nm)
			for k: String in ["l", "r"]:
				worse.call("leg", (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03, t, nm + k)
				worse.call("arm", (f["shoulder_" + k] as Vector3).distance_to((R.grip(p, p[k + "h"], k) as Dictionary).p) / 0.61, t, nm + k)
				var ft: Array = R._foot(p, k)
				for e: float in [0.135, -0.11]:
					var q: Vector3 = H * ((ft[0] as Vector3) + (ft[1] as Vector3) * e)
					worse.call("foot under", surf(q.x, q.y, {}).x - q.z, t, nm + k)
				var con: String = p.get("c" + k, "")
				if con != "":
					var q: Vector3 = H * ((ft[0] as Vector3) + (ft[1] as Vector3) * (-0.11 if con == "heel" else 0.135))
					var key := k + ("h" if con == "heel" else "b")
					if old.has(key) and absf(float(old[key][1]) - (t - step)) < 0.001:
						worse.call("slip", q.distance_to(old[key][0]), t, nm + k)
					old[key] = [q, t]
			for n in m:
				var u := Q.pos(c, t).distance_to(Q.pos(acts[n], t))
				worse.call("gap", -u, t, nm + " and %s" % str(acts[n].i))
			t += step
	var lim := {"leg": 0.995, "arm": 0.995, "slip": 0.004, "foot under": 0.03, "pelvis under": 0.0, "gap": -0.62}
	for k: String in w:
		print("CHK %s %s %.3f at %.2f %s" % ["pass" if float(w[k][0]) <= float(lim[k]) else "FAIL", k, w[k][0], w[k][1], w[k][2]])

# ================================================================ coming back
## A robot that comes back in: over the ramp, along the walkway to its dock, turns its back to the wall and steps into it (method of the approved ship_load clip).
## q = {i, a start time, pts (outside, up to the foot of the ramp), v, hold: 0 = already running at a; 1 = stands or kneels at pts[0] covering before a, at (Vector3 it covers), k kneels, from = time it is needed}
static func board(q: Dictionary) -> Dictionary:
	var i: int = q.i
	var s := -1.0 if i < 12 else 1.0
	var n := i % 12
	var rx := X.dock(i).origin.x
	var a: float = q.a
	var v: float = q.get("v", 3.0) + 0.05 * sin(n * 1.7 + s)
	var h: float = [0.0, 0.35, 0.8, 0.15, 0.6][n % 5]
	var y0: float = float(q.get("y", 0.50))
	var P: Array = (q.pts as Array) + [Vector2(XT - 0.3, s * 0.62), Vector2(-9.0, s * (y0 + 0.02)), Vector2(rx - 0.10, s * y0)]
	var hold: float = q.get("hold", 0.0)
	var b := a + length_of(P) / v + (0.30 if hold == 0.0 else 0.55)
	var face := -s * PI / 2.0
	var c := {"i": i, "s": s, "sd": "r" if s < 0.0 else "l", "seed": i * 1.7, "hu": 0.55, "hk": [[0.0, 0.55]], "fold": FOLD, "sul": [[0.0, 1.0]], "ay0": [[0.0, 0.0]], "rel": [], "bs": [], "shots": [], "mark": [], "tr": [], "ga": a, "gb": b,
		"w": [[0.0, 0.0]], "lo": [[0.0, 0.0]], "k": [[0.0, 0.0]],
		"go": [{"a": a, "b": b, "n": int(round((b - a) / (0.305 if v > 2.6 else 0.36))), "ft": "l" if (n + (0 if s < 0.0 else 1)) % 2 == 0 else "r", "ra": 0.5 if hold > 0.0 else 0.0, "rb": 0.60, "pts": P},
			{"a": b + 0.03 + 0.04 * h, "b": b + 1.08 + 0.06 * h, "n": 3, "ft": "l" if s < 0.0 else "r", "ra": 0.32, "rb": 0.34, "pts": [P[-1], Vector2(rx, X.dock(i).origin.y)]}],
		"look": [[0.0, 0.0], [b - 0.9, 0.0], [b - 0.45, -0.45 * s], [b + 0.2, 0.0]], "lk": [[0.0, -0.10], [a + 1.4 + h, 0.02], [b - 0.8, -0.10]]}
	var tmp := {"go": (c.go as Array).map(func(g): return (g as Dictionary).duplicate(true))}
	Q.compile(tmp)
	var hd: Array = []
	if hold > 0.0:      # covers first
		var d: Vector3 = (q.at as Vector3) - Vector3(P[0].x, P[0].y, 1.0)
		hd = [[a - 0.05, atan2(d.y, d.x)]]
		c["w"] = [[a - 0.15, 1.0], [a + 0.35, 0.0]]
		if float(q.get("k", 0.0)) > 0.0:
			c["k"] = [[a - 0.42, 1.0], [a + 0.04, 0.0]]
	var t := a + (0.45 if hold > 0.0 else 0.0)
	while t < b - 0.62:
		var d := Q.pos(tmp, t + 0.16) - Q.pos(tmp, t - 0.02)
		if d.length() > 0.02:
			hd.append([t, d.angle() if hd.is_empty() else turn_to(hd[-1][1], d.angle())])
		t += 0.16
	var u: float = turn_to(hd[-1][1], 0.0)
	hd.append_array([[b - 0.50, u], [b, u + face * 0.62], [b + 0.42, u + face]])
	c["h"] = hd
	var o := Q.compile(c)
	for e: String in ["l", "r"]:      # last footfalls stand in the dock's shoes
		var f: Dictionary = o.pl[e][-1]
		var p := X.dock(i) * Vector3(0, -0.14 if e == "l" else 0.14, 0)
		f.s = Vector3(p.x, p.y, 0)
		f.y = u + face + (-0.06 if e == "l" else 0.06)
		f["up"] = 0.025
	o["in"] = float(c.go[1].b)
	o["shut"] = float(c.go[1].b) + 0.44 + 0.03 * (n % 4)
	return settle(o)
## The robot of board() at time t. arm = time it starts changing its magazines (or < 0).
static func home(c: Dictionary, t: float, arm := -1.0) -> Dictionary:
	c["hu"] = Q.c1(c.hk, t)
	var i: int = c.i
	var into_: float = c["in"]
	var p: Dictionary
	if t > into_ + 0.48:
		p = docked(i)
		if arm > 0.0 and t > arm and t < arm + 2.6:
			p = rearm(i, t - arm)
	else:
		p = man(c, t, {})
		var w := R.ss(into_ - 0.42, into_ + 0.30, t)
		if w > 0.0:
			p = into(p, docked(i), w, R.ss(into_ - 0.12, into_ + 0.47, t), p.root)
	var d := t - float(c.shut) - 0.16      # the clamps bite
	if d > 0.0 and d < 1.2:
		var kn := 0.030 * exp(-d / 0.13) * sin(d * 26.0)
		p["cpitch"] = float(p.cpitch) + kn
		p["hpitch"] = float(p.hpitch) + kn * 1.6
	return p
## Clip index (trailer key "taken") the robot in dock i takes its fresh pair from: the one at its left hand. 0 = none in reach.
static func clip_of(i: int) -> int:
	return i if i < 12 else i + 1
## In the clamps: left hand pulls the empty pair, hangs it on the belt, takes a fresh pair off the wall clip, pushes it in, slaps it. e = seconds since start, 2.6 long.
const OUT := 0.42
const BELT := 0.92
const TAKE := 1.42
const SEAT := 2.02
static func pairmid(p: Dictionary, down: float) -> Dictionary:
	var a := R.magslot(p, 0)
	var b := R.magslot(p, 1)
	return R.item((a.p as Vector3).lerp(b.p, 0.5) - (a.z as Vector3).normalized() * down, a.x, a.z)
static func grasp(m: Dictionary, curl := 0.72) -> Dictionary:
	return R._g(R._itf(m), Vector3(-0.030, -0.040, -0.030), Vector3(0.9, 0.05, 0.1), Vector3(0, -1, 0), curl)
static func rearm(i: int, e: float) -> Dictionary:
	var p := docked(i)
	var X0: Transform3D = p.root
	var s := -1.0 if i < 12 else 1.0
	var lean := R.ss(0.95, 1.35, e) * (1.0 - R.ss(1.55, 1.95, e))
	p["hyaw"] = float(p.hyaw) - 0.75 * lean - 0.10 * R.ss(0.1, 0.4, e) * (1.0 - R.ss(2.2, 2.6, e))
	p["hpitch"] = float(p.hpitch) - 0.24 * R.ss(0.1, 0.4, e) * (1.0 - R.ss(2.2, 2.6, e)) + 0.16 * lean
	p["cyaw"] = float(p.cyaw) - 0.10 * lean
	p["croll"] = float(p.croll) + 0.0 * lean
	var seated := pairmid(p, 0.0)
	var low := pairmid(p, 0.060)
	var wall: Vector3 = X0.affine_inverse() * Vector3(X.dock(i).origin.x - s * 0.45, s * (X.IW - 0.085), X.FL + 1.20)
	var clip := R.item(wall + Vector3(0.0, 0.041, 0.0) , Vector3(0, 1, 0), Vector3(0, 0, 1))
	var off := R.item(wall + Vector3(0.13, 0.05, 0.10), Vector3(0.25, 1, 0), Vector3(-0.1, 0, 1))
	var belt := R.item(Vector3(0.03, -0.225, 1.17), Vector3(1, 0, 0.1), Vector3(0, -0.1, 1))
	var seq := func(ks: Array, t: float) -> Dictionary:
		var o: Dictionary = ks[0][1]
		for n in range(1, ks.size()):
			if t > float(ks[n - 1][0]):
				o = R.mix_item(ks[n - 1][1], ks[n][1], R.ss(float(ks[n - 1][0]), float(ks[n][0]), t))
		return o
	var it := {}
	if e > OUT - 0.10 and e < BELT:
		it = seq.call([[OUT - 0.10, seated], [OUT + 0.12, low], [BELT, belt]], e)
	elif e >= TAKE and e < SEAT:
		it = seq.call([[TAKE, clip], [TAKE + 0.16, off], [SEAT - 0.14, low], [SEAT, seated]], e)
	var full := e < OUT - 0.10 or e >= SEAT
	p["mags"] = [full, full]
	if not it.is_empty():
		var l: Array = []
		for k: float in [-1.0, 1.0]:
			l.append(R.item((it.p as Vector3) + (it.x as Vector3).normalized() * 0.0385 * k, it.x, it.z))
		p["loose"] = l
	var well := grasp(seated)
	var at_low := grasp(low)
	var at_clip := grasp(clip)
	p["lh"] = FR.hand(p, [[0.0, "rifle"], [OUT - 0.12, well], [OUT + 0.12, at_low], [BELT, grasp(belt)], [TAKE - 0.06, at_clip, "s", Vector3(0.10, 0, 0.04)], [TAKE, at_clip], [TAKE + 0.16, grasp(off)], [SEAT - 0.14, at_low], [SEAT, well], [SEAT + 0.12, grasp(low, 0.2)], [SEAT + 0.20, well], [2.60, "rifle"]], e)
	return p
# ================================================================ rifle fire of the robots on foot
## Muzzle flashes, tracers and cases. list = [[pose(t) -> Dictionary in the trailer's / world frame, shot times, far m], ...]; hits lie where the muzzle really points.
static func rifles(S: Array, T: Dictionary, t: float, list: Array, ground: Callable) -> void:
	for q: Array in list:
		var P: Callable = q[0]
		var sh: Array = (q[1] as Array).filter(func(s): return t >= float(s) and t < float(s) + 1.5)
		if sh.is_empty():
			continue
		var far: float = q[2] if q.size() > 2 else 30.0
		var muz := func(u: float) -> Array:
			var p: Dictionary = P.call(u)
			var m: Dictionary = R.rifle_muzzle(p)
			var x: Vector3 = (m.x as Vector3).normalized()
			var g: Vector2 = ground.call(u)
			var w: Vector3 = (m.p as Vector3) - Vector3(g.x, g.y, 0)
			return [w, x, x.cross(Z).normalized() * -1.0, w - x * 0.45]
		V.NM.fire(S, T, t, sh, muz, func(u: float, i: int) -> Vector3:
			var m: Array = muz.call(u)
			var h: Vector3 = (m[0] as Vector3) + (m[1] as Vector3) * far + Vector3(0, 1.4 * (V.FX.hs(i, 2.0) - 0.5), 1.0 * (V.FX.hs(i, 5.0) - 0.5))
			h.z = maxf(h.z, 0.05)
			return h, ground)
