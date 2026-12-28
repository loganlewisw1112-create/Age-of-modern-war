extends RefCounted
## Jetpack drop engine (made by `jet`): twelve robots out of the bay of a hovering dropship, one plan row each. Used by clips/ship_jet_drop.gd and ship_hot_drop.gd.
##   const K2 = preload("../drop_kit.gd")      one clip per process: the plans are cached in static vars.
##   K2.setup(plan, ship)     plan = rows (below), ship = Callable(t) -> state dictionary of FX.fly
##   K2.rob(i, t)             finished pose of robot i in the world ("root" included), from the rack to its place in the ring
##   K2.packs(S, T, t, shadow)   every jetpack, worn or thrown      K2.fx(S, T, t)   burns, smoke, landing dust, shots
## ROW  off: time its last foot leaves the door | rack 0-11 | y: its lane on the door | land: Vector2 | H: way it faces on landing | hop: m/s up off the edge | free: seconds of free fall
##      v2: speed at burn-out | h3: height of burn-out | fist: 1 left hand catches, 0 legs only | pop: seconds after touch-down | side: -1..1 way the pack falls
##      mv: [[start after touch-down, seconds, [Vector2 ..], way it faces then, knee 0/1, {..}], ..]   up: seconds after touch-down the rifle is in the shoulder
##      fire: [[seconds after touch-down, rounds, Vector3], ..]   sweep: [[t, angle], ..] slow search at the end (absolute time) | seed
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const M = R.M
const Q = preload("clips/squad_patrol.gd")
const D = preload("dropship2.gd")
const K = preload("veh_kit.gd")
const J = preload("jetpack.gd")
const Z := Vector3(0, 0, 1)
const G := 9.81
const XH := -8.96                 # hinge of the door, ship frame
const XE := -11.788               # its edge
const VT := 70.0                  # tracer speed as drawn

static var bots: Array = []
static var ship: Callable
static var rounds: Array = []

static func deck(x: float) -> float:      # height of the surface under a point, ship frame
	return D.FLOOR if x > XH + 0.02 else D.HB + 0.045 + 0.030 * (x - XH)

static func ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

# ================================================================ planning
static func setup(plan: Array, ship_: Callable) -> void:
	if not bots.is_empty():
		return
	ship = ship_
	for q: Dictionary in plan:
		bots.append(_make(q))
	for n in 3:
		for i in bots.size():
			_lay(i)
	for i in bots.size():
		var b: Dictionary = bots[i]
		var X0 := J.worn(rob(i, b.tp))
		var v := (J.worn(rob(i, b.tp)).origin - J.worn(rob(i, float(b.tp) - 0.03)).origin) / 0.03
		v.z = minf(v.z, 0.6)
		var k := J.kick(X0, v, b.side, b.get("kick", 1.0))
		b["toss"] = J.toss(X0, k[0], k[1], 4.0)
		var tr: Array = b.gnd.get("tr", [])
		for j in (b.gnd.get("shots", []) as Array).size():
			var t0: float = b.gnd.shots[j]
			var m: Dictionary = R.rifle_muzzle(rob(i, t0))
			var at: Vector3 = b.gnd.mark[j]
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": (at - (m.p as Vector3)).length(), "tr": tr.has(j), "j": j, "at": at})

static func _make(q: Dictionary) -> Dictionary:
	var b := q.duplicate()
	b["seed"] = float(q.get("seed", float(q.rack) * 1.7 + 0.3))
	_deck_walk(b)
	# ---- the fall. At the last touch of the foot the body carries on with the speed it had
	var t0: float = b.off
	var X0 := _deck_root(b, t0)
	var X1 := _deck_root(b, t0 - 0.04)
	var v0 := (X0.origin - X1.origin) / 0.04
	v0.z = clampf(v0.z, -0.3, 0.3) + float(q.hop)
	var z0 := X0.origin.z
	var tf: float = q.free
	var z1 := z0 + v0.z * tf - 0.5 * G * tf * tf
	var v1 := v0.z - G * tf
	var v2 := -float(q.v2)
	var h3: float = q.h3
	var a2 := (v1 * v1 - v2 * v2) / (2.0 * (z1 - h3))
	var tb := (v2 - v1) / a2
	var t3 := (v2 + sqrt(v2 * v2 + 2.0 * G * h3)) / G
	b.merge({"p0": X0.origin, "v0": v0, "R0": X0.basis.orthonormalized(), "a2": a2, "z1": z1, "v1": v1, "t1": t0 + tf, "t2": t0 + tf + tb, "T": t0 + tf + tb + t3, "vT": -v2 + G * t3})
	var T: float = b.T
	b["tp"] = T + float(q.pop)
	# ---- on the ground
	var L: Vector2 = q.land
	var go: Array = []
	var h: Array = [[0.0, q.H], [T + 0.30, q.H]]
	var k: Array = [[0.0, 0.0]]
	var at := L
	for m: Array in q.mv:
		var o: Dictionary = m[5] if m.size() > 5 else {}
		var a := T + float(m[0])
		var e := a + float(m[1])
		var pts: Array = [at] + (m[2] as Array)
		var len := 0.0
		for i in pts.size() - 1:
			len += (pts[i] as Vector2).distance_to(pts[i + 1])
		var n: int = o.get("n", maxi(2, int(round(float(m[1]) / lerpf(0.36, 0.285, clampf((len / float(m[1]) - 1.6) / 2.4, 0.0, 1.0))))))
		var g := {"a": a, "b": e, "n": n, "ft": o.get("ft", "r"), "ra": minf(0.40, float(m[1]) * 0.42), "rb": minf(0.40, float(m[1]) * 0.42), "pts": pts}
		go.append(g)
		var h0: float = h[-1][1]
		if float(k[-1][1]) > 0.5:
			k.append_array([[a - 0.14, 1.0], [a + 0.26, 0.0]])
		h.append([a - 0.06, h0])
		if len > 2.0 and not o.has("face"):      # turns into the run, then onto its sector
			var y := ((pts[-1] as Vector2) - (pts[0] as Vector2)).angle()
			y = h0 + wrapf(y - h0, -PI, PI)
			h.append([a + 0.42, y])
			h.append([maxf(a + 0.46, e - 0.62), y])
			h0 = y
		h.append([e - 0.05, h0 + wrapf(float(m[3]) - h0, -PI, PI)])
		if float(m[4]) > 0.0:
			k.append_array([[e - 0.30, 0.0], [e + 0.14, 1.03], [e + 0.26, 1.0]])
		at = pts[-1]
	var up: float = T + float(q.up)
	var c := {"go": go, "h": h, "k": k, "lo": [[0.0, 1.0]], "w": [[0.0, 0.0], [T - 0.40, 0.0], [T - 0.36, 1.0]], "hu": 1.0, "seed": float(b.seed) * 5.0, "o": 0.0, "ay": [[0.0, 0.0]], "gp": [[0.0, 0.0]]}
	c = Q.compile(c)      # the stance it lands in is the wide fighting stance ..
	c["w"] = [[0.0, 0.0], [up - 0.26, 0.0], [up, 1.0]]      # .. the rifle comes up later
	for r: Array in q.get("low", []):      # stretches with the rifle down, for a hard run
		c.w.append_array([[T + float(r[0]) - 0.15, 1.0], [T + float(r[0]) + 0.12, 0.0], [T + float(r[1]) - 0.28, 0.0], [T + float(r[1]), 1.0]])
	c["look"] = [[0.0, 0.0], [T + 0.30, 0.0], [T + 0.42, 0.35 * signf(q.side)], [T + 0.80, 0.30 * signf(q.side)], [T + 1.0, 0.0]]
	var bs: Array = []
	for f: Array in q.get("fire", []):
		bs.append({"t": T + float(f[0]), "n": int(f[1]), "at": f[2], "ay": 0.0, "gp": 0.0})
	c["bs"] = bs
	c["shots"] = Q.bursts(bs.map(func(x): return [x.t, x.n]))
	c["tr"] = Q.trac(bs.map(func(x): return [x.t, x.n]))
	var mk: Array = []
	for x: Dictionary in bs:
		for i in int(x.n):
			mk.append((x.at as Vector3) + Vector3(0, 0.05 * sin(i * 2.1 + float(x.t) * 9.0), 0.05 * sin(i * 3.7 + float(x.t) * 5.0)))
	c["mark"] = mk
	b["gnd"] = c
	_aimkeys(b)
	return b

static func _aimkeys(b: Dictionary) -> void:
	var c: Dictionary = b.gnd
	var ay: Array = [[0.0, 0.0]]
	var gp: Array = [[0.0, 0.0]]
	for x: Dictionary in c.bs:
		var a: float = x.t - 0.07
		var e: float = x.t + 0.08 * int(x.n) + 0.08
		var s := maxf(a - 0.26, float(ay[-1][0]) + 0.01)
		ay.append_array([[s, ay[-1][1]], [a, x.ay], [e, x.ay]])
		gp.append_array([[s, gp[-1][1]], [a, x.gp], [e, x.gp]])
	if not (c.bs as Array).is_empty():
		ay.append([float(ay[-1][0]) + 0.40, 0.0])
		gp.append([float(gp[-1][0]) + 0.40, 0.0])
	for x: Array in b.get("sweep", []):
		if float(x[0]) > float(ay[-1][0]) + 0.05:
			ay.append([x[0], x[1]])
	c["ay"] = ay
	c["gp"] = gp

static func _lay(i: int) -> void:      # bring every burst onto its mark: measure the bore, correct the aim
	var b: Dictionary = bots[i]
	if (b.gnd.bs as Array).is_empty():
		return
	for x: Dictionary in b.gnd.bs:
		var m: Dictionary = R.rifle_muzzle(rob(i, float(x.t)))
		var w: Vector3 = (x.at as Vector3) - (m.p as Vector3)
		var d: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		x["ay"] = float(x.ay) + f * wrapf(atan2(w.y, w.x) - atan2(d.y, d.x), -PI, PI)
		x["gp"] = float(x.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(d.z, -1.0, 1.0)))
	_aimkeys(b)

# ================================================================ in the ship
## Walk from the rack to the door edge, in the ship's own frame. The last stance puts the ball of the foot right on the edge, and no foot stands across the step at the hinge.
static func _deck_walk(b: Dictionary) -> void:
	var X := D.rack(b.rack)
	var s := signf(X.origin.y)
	var p0 := Vector2(X.origin.x, X.origin.y)
	var y: float = b.y
	var best := 1e9
	for v: float in [2.0, 1.9, 2.1, 1.8, 2.2]:
		var end := XE - 1.9
		var way := (p0.x - end)
		var c := {}
		var n := int(round(way / v / 0.33))
		var q := {}
		for it in 4:
			var dur := (p0.x - end) / v + 0.2
			c = {"go": [{"a": 0.0, "b": dur, "n": n, "ft": "r" if s < 0.0 else "l", "ra": 0.40, "rb": 0.0, "pts": [p0, Vector2(p0.x - 0.42, lerpf(p0.y, y, 0.72)), Vector2(p0.x - 1.15, y), Vector2(end, y)]}],
				"h": [[0.0, -s * PI / 2.0], [0.05, -s * PI / 2.0], [0.62, -s * PI]], "lo": [[0.0, 0.0]], "hu": 0.85, "seed": b.seed, "o": 0.0, "look": [[0.0, 0.0], [0.15, -0.5 * s], [0.5, 0.0]], "lk": [[0.0, -0.15], [dur - 1.2, -0.45]]}
			c = Q.compile(c)
			q = {}
			for k: String in ["l", "r"]:
				for w: Dictionary in c.pl[k]:
					if not w.rest and (q.is_empty() or absf((w.s as Vector3).x - XE - 0.12) < absf((q.s as Vector3).x - XE - 0.12)):
						q = w
			end -= ((q.s as Vector3).x - (XE + 0.12))
		var bad := 0.0
		for k: String in ["l", "r"]:
			for w: Dictionary in c.pl[k]:
				var x: float = (w.s as Vector3).x
				if float(w.d) < float(q.u):
					bad += maxf(0.0, 0.16 - absf(x - XH + 0.01))
		if bad < best - 1e-4:
			best = bad
			b["dk"] = c
			b["du"] = float(q.u) - 0.015      # clip time off = this moment on the walk's own clock
			b["bad"] = bad
		if best < 0.001:
			break
	b["ta"] = float(b.off) - float(b.du)      # it steps out of the rack

static func _deck_pose(b: Dictionary, t: float) -> Dictionary:      # in the ship frame, root included
	var c: Dictionary = b.dk
	var u := t - float(b.ta)
	var X := D.rack(b.rack)
	if u < -0.45:
		var r := K.rack_pose(0.01 * sin(t * 2.0 + float(b.seed)))
		r["root"] = X
		return r
	var p := Q.actor(c, maxf(u, 0.0))
	var P := Q.pos(c, maxf(u, 0.0))
	var H: float = Q.key(c, "h", maxf(u, 0.0))
	# the floor steps down 0.37 m at the hinge
	var zr := lerpf(deck(P.x - 0.30), deck(P.x + 0.22), 0.5)
	zr = lerpf(D.FLOOR, D.HB + 0.045 + 0.030 * minf(0.0, P.x - XH), ss(XH + 0.42, XH - 0.34, P.x))
	for k: String in ["l", "r"]:
		var f := _deck_foot(c, k, maxf(u, 0.0))
		p["f" + k] = (p["f" + k] as Vector3) + Z * (f - zr)
	p["root"] = Transform3D(Basis(Z, H), Vector3(P.x, P.y, zr))
	p.erase("pins")
	for k: String in ["l", "r"]:      # past the edge there is nothing to step on: the leg reaches out, the hips do not follow it
		var past := ss(XE + 0.10, XE - 0.25, ((p.root as Transform3D) * (p["f" + k] as Vector3)).x)
		if past > 0.0:
			var hip: Vector3 = p.pel + Vector3(0, -0.125 if k == "l" else 0.125, 0)
			p["f" + k] = (p["f" + k] as Vector3).lerp(hip + ((p["f" + k] as Vector3) - hip).limit_length(0.92), past)
			for n in ["c" + k]:
				p.erase(n)
	Q.legs(p)
	if u < 0.0:      # out of the clamps: from the rack stance into the walking carry
		var r := K.rack_pose(0.01 * sin(t * 2.0 + float(b.seed)))
		r["root"] = X
		var w := ss(-0.45, 0.0, u)
		var o := R.mix(parts(r), parts(p), w)
		o["root"] = X.interpolate_with(p.root, w)
		o.erase("pins")
		return o
	return p

static func _deck_foot(c: Dictionary, k: String, u: float) -> float:
	var P: Array = c.pl[k]
	for i in P.size():
		var q: Dictionary = P[i]
		if u <= float(q.u):
			if u >= float(q.d) or i == 0:
				return deck((q.s as Vector3).x)
			var a := deck((P[i - 1].s as Vector3).x)
			var b := deck((q.s as Vector3).x)
			var s := (u - float(P[i - 1].u)) / (float(q.d) - float(P[i - 1].u))
			return lerpf(a, b, ss(0.35, 1.0, s)) + (0.05 * sin(PI * s) if a - b > 0.2 else 0.0)
	return deck((P[-1].s as Vector3).x)

static func _deck_root(b: Dictionary, t: float) -> Transform3D:
	return (ship.call(t).X as Transform3D) * (_deck_pose(b, t).root as Transform3D)

# ================================================================ in the air
static func height(b: Dictionary, t: float) -> float:
	var u := t - float(b.off)
	if t < float(b.t1):
		return (b.p0 as Vector3).z + (b.v0 as Vector3).z * u - 0.5 * G * u * u
	if t < float(b.t2):
		var x := t - float(b.t1)
		return float(b.z1) + float(b.v1) * x + 0.5 * float(b.a2) * x * x
	if t < float(b.T):
		var x := t - float(b.t2)
		return float(b.h3) - float(b.v2) * x - 0.5 * G * x * x
	return 0.0

static func _flat(b: Dictionary, t: float) -> Vector2:      # free until the burn, then steered onto the landing point
	var p0 := Vector2(b.p0.x, b.p0.y)
	var v0 := Vector2(b.v0.x, b.v0.y)
	var t1: float = float(b.t1) - 0.06
	if t <= t1:
		return p0 + v0 * (t - float(b.off))
	var p1 := p0 + v0 * (t1 - float(b.off))
	var h := float(b.T) - t1
	var s := clampf((t - t1) / h, 0.0, 1.0)
	var L: Vector2 = b.land
	return p1 * (2 * s * s * s - 3 * s * s + 1) + v0 * h * (s * s * s - 2 * s * s + s) + L * (3 * s * s - 2 * s * s * s) + Vector2.ZERO * (s * s * s - s * s)

static func burn(b: Dictionary, t: float) -> float:
	var a := t - float(b.t1)
	var e := float(b.t2) - t
	if a < -0.05 or e < -0.03:
		return 0.0
	return clampf((a + 0.05) / 0.09, 0.0, 1.0) * clampf((e + 0.03) / 0.07, 0.0, 1.0) * (0.92 + 0.08 * sin(t * 61.0 + float(b.seed))) * (1.12 - 0.22 * ss(0.0, 0.35, a))

static func ring(b: Dictionary, t: float, f := 1.7, d := 3.2) -> float:      # damped swing started by the ignition
	var a := t - float(b.t1)
	return 0.0 if a < 0.0 else sin(TAU * f * a) * exp(-d * a) * ss(0.0, 0.09, a)

## Trunk, legs and arms from the step off the edge to the first step on the ground. Body frame, feet on the plane of touch-down at z = 0.
static func _air(b: Dictionary, t: float) -> Dictionary:
	var o: float = b.off
	var t1: float = b.t1
	var t2: float = b.t2
	var T: float = b.T
	var sd: float = b.seed
	var va := sin(sd * 3.1)
	var vb := cos(sd * 5.3)
	var fist: float = b.fist
	var swing := ring(b, t)
	var jerk := exp(-pow((t - t1 - 0.07) / 0.06, 2.0))
	#            time        pel z   ppitch  cpitch  cyaw   croll  hpitch  hyaw   pyaw
	var deep := lerpf(0.565, 0.490, fist) + 0.02 * va
	var rows := [
		[o,           1.00,   -0.10,  -0.22,  0.10,  0.00,  -0.45,  0.0, 0.10],
		[o + 0.22,    1.00,    0.06,  -0.20 + 0.06 * va,  0.08,  0.03 * vb,  -0.62,  0.0, 0.08],
		[t1 - 0.02,   1.00,    0.10,  -0.10 + 0.05 * vb,  0.10,  -0.04 * va,  -0.78,  0.05 * va, 0.08],
		[t1 + 0.16,   1.00,    0.02,   0.10,  0.12,  0.0,  -0.80,  0.05 * va, 0.10],
		[t2,          0.99,    0.04,  -0.04,  0.16,  0.0,  -0.70,  0.0, 0.14],
		[T,           0.985,  -0.12,  -0.28,  0.26,  0.0,  -0.62,  0.0, 0.16],
		[T + 0.155,   deep,   lerpf(-0.52, -0.88, fist),  lerpf(-0.88, -1.30, fist),  lerpf(0.20, -0.12, fist),  0.40 * fist,  lerpf(-0.62, -0.98, fist),  0.05, 0.05],
		[T + 0.30,    deep - 0.012,   lerpf(-0.50, -0.90, fist),  lerpf(-0.84, -1.28, fist),  lerpf(0.22, -0.12, fist),  0.40 * fist,  lerpf(-0.10, -0.20, fist),  0.02, 0.05],
		[T + 0.62,    0.80,  -0.36,  -0.66,  0.28,  0.0,  -0.10,  0.0, 0.14]]
	var c := Q.ch(rows, t)
	var p := {"pel": Vector3(-0.02, 0, c[0]), "ppitch": c[1], "cpitch": c[2] + 0.10 * swing, "cyaw": c[3], "croll": c[4], "hpitch": c[5] - 0.20 * jerk, "hyaw": c[6], "pyaw": c[7], "proll": 0.0, "hroll": 0.05 * va}
	if t > T:      # the legs take the fall: the speed of touch-down runs out smoothly
		var h := 0.155
		var s := (t - T) / h
		if s < 1.0:
			p.pel.z = 0.985 * (2 * s * s * s - 3 * s * s + 1) - minf(float(b.vT), 5.2) * h * 0.80 * (s * s * s - 2 * s * s + s) + deep * (3 * s * s - 2 * s * s * s)
	# legs: [angle forward, hip to sole] of each
	var lead := -1.0 if int(sd * 10.0) % 2 == 0 else 1.0
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var fr := s == lead
		var g := Q.ch([[o, 0.05, 0.94], [o + 0.24, 0.46 if fr else 0.10, 0.80 if fr else 0.90], [t1 - 0.04, (0.26 if fr else 0.06) + 0.05 * vb, 0.86 if fr else 0.95], [t1 + 0.10, 0.12 if fr else -0.02, 1.02],
			[t1 + 0.42, 0.30 if fr else 0.16, 0.84 if fr else 0.90], [t2, 0.24 if fr else 0.05, 0.92], [T - 0.06, 0.18 if fr else 0.0, 1.0]], t)
		var a := float(g[0]) + (0.42 if fr else 0.34) * swing
		var hip: Vector3 = p.pel + Vector3(0, s * 0.125, 0)
		p["f" + k] = hip + Vector3(sin(a) * float(g[1]), s * (0.015 + 0.03 * absf(va)), -cos(a) * float(g[1]))
		p["f" + k + "pitch"] = Q.c1([[o, -0.5], [o + 0.25, -0.62 + 0.1 * s], [t1, -0.55], [t2, -0.45], [T - 0.05, -0.22]], t) + a * 0.5
		p["f" + k + "yaw"] = s * 0.08
	# rifle tight across the chest, both hands on it; on the landing it swings clear on the right
	var C := Q.carries()
	var w := ss(T - 0.02, T + 0.14, t)
	var r0: Vector3 = (C.ready[0] as Vector3) + Vector3(-0.005, 0, 0.0)
	var r1 := Vector3(0.16, 0.26, 0.20)
	var d0: Vector3 = C.ready[1]
	Q.gun(p, 0.0, Vector3(1, 0, 0), 0.0, r0.lerp(r1, w * fist), d0.slerp(Vector3(0.62, 0.05, 0.60).normalized(), w * fist), (C.ready[2] as Vector3).lerp(Vector3(-0.6, 0, 0.7), w * fist))
	p["lgrip"] = 0.56
	var F: Dictionary = R.frames(p).chest
	p["polel"] = B.bd(F, Vector3(-0.35, -1, -0.5))
	p["poler"] = B.bd(F, Vector3(-0.6, 0.9, -0.5))
	return p

static func parts(p: Dictionary) -> Dictionary:      # trunk angles as turned parts: blends evenly
	var o := R.full(p)
	var F := R.frames(o)
	for q: Array in [["pB", "pelvis"], ["cB", "chest"], ["hB", "head"]]:
		o[q[0]] = Basis(B.bd(F[q[1]], Vector3(1, 0, 0)), B.bd(F[q[1]], Vector3(0, 1, 0)), B.bd(F[q[1]], Z)).orthonormalized()
	return o

static func _legkeys(o: Dictionary, a: Dictionary, ks := ["l", "r"]) -> void:
	for k: String in ks:
		for n in ["f" + k, "f" + k + "yaw", "f" + k + "pitch", "k" + k, "c" + k]:
			if a.has(n):
				o[n] = a[n]
			else:
				o.erase(n)

# ================================================================ the whole way
static var _seen := {}
static func rob(i: int, t: float) -> Dictionary:      # remembered: the smoke trails and the packs ask for the same moments again and again
	var key := i * 1000000 + int(round(t * 10000.0))
	if not bots[i].has("toss"):
		return _rob(i, t)
	if not _seen.has(key):
		if _seen.size() > 3000:
			_seen.clear()
		_seen[key] = _rob(i, t)
	return (_seen[key] as Dictionary).duplicate()

static func _rob(i: int, t: float) -> Dictionary:
	var b: Dictionary = bots[i]
	var o: float = b.off
	var T: float = b.T
	if t <= o:
		var p := _deck_pose(b, t)
		p["root"] = (ship.call(t).X as Transform3D) * (p.root as Transform3D)
		for k in ["cl", "cr"]:
			p.erase(k)
		return p
	if t < T:
		var a := _air(b, t)
		# last quarter second: the feet reach for the stance they land in
		var g0 := Q.actor(b.gnd, T)
		var w := ss(T - 0.30, T - 0.01, t)
		for k: String in ["l", "r"]:
			a["f" + k] = (a["f" + k] as Vector3).lerp(g0["f" + k], w)
			a["f" + k + "yaw"] = lerpf(a["f" + k + "yaw"], g0["f" + k + "yaw"], w)
			a["f" + k + "pitch"] = lerpf(a["f" + k + "pitch"], -0.16, w)
			a["f" + k] += Z * 0.0215 * w      # toes first
		var u := t - o
		if u < 0.26:      # still in the stride it left the door with
			var d := _deck_pose(b, o)
			var e := ss(0.0, 0.26, u)
			a = R.mix(parts(d), parts(a), e)
			a.erase("pins")
		var xy := _flat(b, t)
		var yw: float = atan2((b.R0 as Basis).x.y, (b.R0 as Basis).x.x)
		var hw := ss(o + 0.15, T - 0.12, t)
		var acc := (_flat(b, t + 0.06) - 2.0 * _flat(b, t) + _flat(b, t - 0.06)) / 0.0036 if t > float(b.t1) and t < float(b.t2) else Vector2.ZERO
		var ln := Basis(Vector3(-acc.y, acc.x, 0).normalized(), minf(0.16, acc.length() * 0.018)) if acc.length() > 0.2 else Basis.IDENTITY
		var up := (b.R0 as Basis).orthonormalized().slerp(Basis(Z, yw), ss(0.0, 0.5, u))
		var rt := Basis(Z, wrapf(float(b.H) - yw, -PI, PI) * hw) * up
		a["root"] = Transform3D(rt, Vector3(xy.x, xy.y, height(b, t)))
		for k in ["cl", "cr", "pins", "kl", "kr"]:
			a.erase(k)
		Q.legs(a)
		Q.reach(a)
		return a
	var g := Q.actor(b.gnd, t)
	var u := t - T
	if u < 0.95:
		var w := ss(0.34, 0.92, u)
		var a := _air(b, t)
		var m := R.mix(parts(a), parts(g), w)
		_legkeys(m, g)
		# the heels take it one after the other; the rear foot stays on its ball while it is down
		var hold := 1.0 - ss(0.0, 0.10, t - float(b.gnd.go[0].a) + 0.12)
		for k: String in ["l", "r"]:
			if m.get("c" + k, "") == "":
				continue
			var pit := (Q.c1([[0.0, -0.16], [0.05, 0.0]], u) if k == "l" else Q.c1([[0.0, -0.16], [0.045, -0.10], [0.20, -0.66], [0.40, -0.60]], u)) * hold
			if absf(pit) > absf(float(m["f" + k + "pitch"])):
				var y: float = m["f" + k + "yaw"]
				var f0: Vector3 = (g["f" + k] as Vector3)
				var bl := f0 + R.fwd(y, float(g["f" + k + "pitch"])) * 0.135
				bl.z = 0.0
				m["f" + k] = bl - R.fwd(y, pit) * 0.135
				m["f" + k + "pitch"] = pit
				m["c" + k] = "ball" if pit < -0.004 else "flat"
		m["root"] = g.root
		m.erase("pins")
		Q.legs(m)
		if float(b.fist) > 0.5:
			_hand_down(b, m, g, u)
		var dip := _dip(b, t)
		if dip != 0.0:
			m.cB = (m.cB as Basis) * Basis(Vector3(0, 1, 0), dip)
		Q.reach(m)
		return m
	var dip := _dip(b, t)
	if dip != 0.0 and float(Q.key(b.gnd, "w", t)) < 0.02:
		g["cpitch"] = float(g.cpitch) - dip
	return g

static func _dip(b: Dictionary, t: float) -> float:      # the charge kicks the shoulders forward
	var a := t - float(b.tp)
	return 0.0 if a < 0.0 or a > 0.5 else 0.13 * sin(PI * clampf(a / 0.10, 0.0, 1.0) * 0.5) * exp(-9.0 * a)

## Left hand to the ground beside the front foot, holds the body, then back to the rifle.
static func _hand_down(b: Dictionary, m: Dictionary, g: Dictionary, u: float) -> void:
	var X := (Transform3D(Basis(Z, float(b.H)), Vector3(b.land.x, b.land.y, 0)))
	var spot := X * Vector3(0.365, -0.27, 0.105)
	var P := (m.root as Transform3D).affine_inverse() * spot
	var hand := {"p": P, "x": Vector3(0.25, -0.05, -1), "z": Vector3(1, 0, 0.25), "curl": 0.5}
	var on := ss(0.02, 0.135, u)
	var off := ss(0.36, 0.62, u)
	if off >= 1.0:
		return
	var hw := on * (1.0 - ss(0.36, 0.48, u))
	if hw > 0.0:
		var q0: Vector3 = m.pel
		for n in 4:
			var v: Vector3 = P - (R.frames(m).shoulder_l as Vector3)
			if v.length() > 0.597:
				m.pel += v.normalized() * (v.length() - 0.597)
		m.pel = q0.lerp(m.pel, hw)
	var sh: Vector3 = R.frames(m).shoulder_l
	var it: Dictionary
	if u < 0.36:
		it = R.mix_item(R.grip(m, "rifle", "l"), hand, on)
	else:
		it = R.mix_item(hand, R.grip(m, "rifle", "l"), off)
		it.p += Vector3(0.02, -0.08, 0) * sin(PI * off)
	it.p = sh + ((it.p as Vector3) - sh).limit_length(0.598)
	m["lh"] = it
	if u > 0.14 and u < 0.36:
		m["pins"] = {"hand l": it.p}
	m["polel"] = Vector3(-0.5, -0.9, 0.1).lerp(m.polel, ss(0.36, 0.66, u))

# ================================================================ jetpacks
static func pack(i: int, t: float) -> Transform3D:
	var b: Dictionary = bots[i]
	return J.worn(rob(i, t)) if t < float(b.tp) else J.at(b.toss, t - float(b.tp))

## Robots that have not left the door yet, without a shadow of their own. For effects(); squad() takes over 0.35 s after the step off the edge.
static func aboard(S: Array, T: Dictionary, t: float) -> void:
	if t < bay_open:
		return
	for i in bots.size():
		if t <= float(bots[i].off) + 0.35:
			R.build(S, T, rob(i, t))

static func packs(S: Array, T: Dictionary, t: float, shadow := false) -> void:
	for i in bots.size():
		var b: Dictionary = bots[i]
		if t < float(b.ta) - 0.3 and not seen_in_bay(t):
			continue
		var a := t - float(b.tp)
		var X := pack(i, t)
		var bu := burn(b, t)
		var hot: float = 0.0 if t < float(b.t2) else maxf(0.0, 0.9 - 0.45 * (t - float(b.t2)))
		var n := S.size()
		J.build(S, T, X, {"burn": bu, "vec": J.down(X, 0.10), "hot": hot, "t": t + float(b.seed), "lit": J.light(a) if a > 0.0 else 1.0, "latch": ss(-0.06, 0.0, a), "flame": not shadow, "beacon": 0.0 if a < 0.0 else 1.0 - ss(1.4, 1.9, a)})
		if shadow:
			K.shadow_only(S, n)

static var bay_open := 0.0      # packs and robots still in their racks are drawn from this time on
static func seen_in_bay(t: float) -> bool:
	return t >= bay_open

# ================================================================ effects
static func soft(pt: Dictionary, c: Vector3, d: float, size: float, dir: Vector3, life: float, al := 0.13) -> void:
	if d < 0.0 or d > life:
		return
	var g := d / life
	for j in 4:
		var a := j * 2.399 + c.x * 9.0 + c.y * 5.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.4 + 0.9 * sqrt(g)) * (0.55 + 0.15 * j) + dir * sqrt(g) + Z * size * (0.15 + 0.5 * g) * (0.5 + 0.15 * j)
		R.puff(pt, c + o, size * (0.35 + 0.55 * sqrt(g)), Color(0.70, 0.67, 0.57, al * (1.0 - g)))

static func fx(S: Array, T: Dictionary, t: float) -> void:
	var pt := M.part(S, 8)
	for i in bots.size():
		var b: Dictionary = bots[i]
		if t > float(b.t1) - 0.1 and t < float(b.T) + 1.4:
			J.trail(S, func(x): return pack(i, x), t, b.t1, b.t2, 14, 1.1)
			if t < float(b.t2):
				var X := pack(i, t)
				J.scorch(S, X.origin, X.origin.z - 0.2, burn(b, t), t + float(b.seed))
		var u := t - float(b.T)
		var L := Vector3(b.land.x, b.land.y, 0)
		if u > 0.0 and u < 0.9:
			for j in 7:
				var a := TAU * j / 7.0 + float(b.seed)
				var d := Vector3(cos(a), sin(a), 0)
				soft(pt, L + d * 0.28, u, 0.24, d * 1.0, 0.85, 0.10)
		var a := t - float(b.tp)
		if a >= 0.0:
			var X := J.at(b.toss, a)
			J.pop(S, T, J.at(b.toss, 0.0), a)
			J.smolder(S, X, a, t, 14.0)
			if a < 1.5:
				soft(pt, J.at(b.toss, _first_hit(b)).origin * Vector3(1, 1, 0), a - _first_hit(b), 0.14, Vector3(0, 0, 0.05), 0.5, 0.12)
		for k: String in ["l", "r"]:      # a breath of dust where a runner pushes off
			for q: Dictionary in b.gnd.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.4 and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.09, -R.fwd(q.y, 0) * 0.12, 0.34, 0.12)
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
			var g := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(g)) + Z * (0.02 + 0.12 * g), 0.032 + 0.055 * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.013)
		if d < 0.9:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Z * (1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})

static func _first_hit(b: Dictionary) -> float:
	if not b.has("hit"):
		b["hit"] = 0.5
		var a: Array = b.toss
		for i in range(2, a.size()):
			if (a[i].origin.z - a[i - 1].origin.z) > (a[i - 1].origin.z - a[i - 2].origin.z) + 0.004:
				b["hit"] = i / 120.0
				break
	return b.hit
