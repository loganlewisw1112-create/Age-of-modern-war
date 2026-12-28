extends RefCounted
## Staggered double file on the march, 1.5 m/s. Point and slack watch the front, the middle pair the flanks, the tail man swings right round, walks backwards
## three steps with his rifle up and turns in again. Loop. The lower half of this file is the squad engine: the other squad_* clips preload it.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 6.24
const V := 1.5
const N := 8.0                 # walking on for this long before and after the loop

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: patrol march", "len": LEN, "loop": true, "cw": 150, "ch": 74, "px": 0.5, "py": 0.60}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## x, y in the file, stride offset in seconds, keys: ay (where the muzzle and chest point), look (head), lo (1 = shouldered low ready, 0 = rifle across the body)
static func cast() -> Array:
	return [
		{"x": 4.45, "y": -1.45, "o": 0.00, "lo": [[0.0, 1.0]], "ay": lp([[0.7, 0.0], [1.1, -0.30], [2.6, -0.30], [3.1, 0.22], [4.9, 0.22], [5.5, 0.0]]), "look": lp([[0.55, 0.0], [0.80, -0.55], [2.40, -0.50], [2.70, 0.45], [4.70, 0.38], [5.05, 0.0]])},
		{"x": 2.75, "y": 1.50, "o": 0.30, "lo": [[0.0, 1.0]], "ay": lp([[0.4, 0.55], [2.0, 0.55], [2.6, 0.85], [4.3, 0.85], [5.0, 0.55]]), "look": lp([[0.4, 0.50], [1.75, 0.55], [2.02, 1.25], [4.05, 1.15], [4.35, 0.15], [5.40, 0.15], [5.65, 0.50]])},
		{"x": 0.85, "y": -1.60, "o": 0.71, "lo": [[0.0, 0.0]], "ay": [[0.0, 0.0]], "look": lp([[0.9, -0.75], [1.15, -1.25], [2.9, -1.15], [3.2, -0.35], [4.0, -0.30], [4.3, -0.75]])},
		{"x": -0.95, "y": 1.40, "o": 0.20, "lo": [[0.0, 1.0]], "ay": lp([[1.2, 0.90], [1.8, 0.62], [3.4, 0.62], [4.1, 0.90]]), "look": lp([[1.0, 1.25], [1.28, 0.45], [3.1, 0.50], [3.4, 1.35], [5.2, 1.30], [5.45, 1.05], [5.9, 1.25]])},
		{"x": -2.85, "y": -1.50, "o": 0.55, "lo": [[0.0, 0.0]], "ay": [[0.0, 0.0]], "look": lp([[0.3, -1.05], [0.6, -0.20], [1.5, -0.20], [1.8, -1.05], [3.7, -1.15], [4.0, -1.40], [5.0, -1.40], [5.3, -1.05]])},
		{"x": -4.60, "y": 1.35, "o": 0.45, "h": [[0.45, 0.0], [2.05, PI], [3.75, PI], [5.45, TAU]], "lo": [[0.0, 1.0]], "ay": [[0.0, 0.05], [0.9, 0.35], [2.0, 0.0], [2.6, -0.25], [3.2, 0.25], [3.8, 0.20], [4.6, 0.30], [5.6, 0.05]],
			"look": [[0.05, 0.0], [0.40, 1.00], [1.2, 0.90], [2.0, 0.05], [2.35, -0.35], [2.7, -0.30], [2.95, 0.40], [3.4, 0.45], [3.75, 0.95], [4.7, 0.90], [5.5, 0.0]], "w": [[1.75, 0.0], [2.10, 1.0], [3.55, 1.0], [3.90, 0.0]]}]

## Closes a key list over the loop.
static func lp(ks: Array) -> Array:
	var o := ks.duplicate()
	if float(ks[0][0]) > 0.0:
		o.push_front([0.0, ks[-1][1]] if ks[0][1] == ks[-1][1] else [0.0, ks[0][1]])
	return o

static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in cast():
		var a := q.duplicate()
		var t0 := -float(q.o)
		a["go"] = [{"a": t0 - 4.16, "b": t0 + 4.16 * 3.0, "n": 32, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(q.x + V * (t0 - 4.16), q.y), Vector2(q.x + V * (t0 + 12.48), q.y)]}]
		acts.append(compile(a))

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return actor(c, t, ground(t)))

# ================================================================ the squad engine
## One robot is a dictionary; angles in radians, time in seconds, places in world metres:
##  go    [{a, b, pts [Vector2..] (or two pts and bez = two handles), v0 (speed it comes in with), ra, rb (seconds to speed up / brake), n (steps), ft (foot that moves first), }] its moves; between them it stands
##  ex    [[lift, land, "l"|"r"]] extra steps while it stands (to turn)
##  h     heading keys [[t, yaw]..] (hips and feet), ay = aim relative to it, gp = aim pitch, look = head yaw when it is not aiming, lk = head pitch
##  w     0 carried .. 1 head in the gun; lo = 1 carries it shouldered, muzzle low; k = 1 right knee on the ground
##  shots [times], tr [tracer indices]
static func compile(a: Dictionary) -> Dictionary:
	var c := a.duplicate()
	var sw := {"l": [], "r": []}
	var gi := 0
	for g: Dictionary in c.get("go", []):
		var P: Array = g.pts
		var tab: Array = [[0.0, P[0]]]
		var L := 0.0
		if g.has("bez"):
			for j in range(1, 49):
				var q: Vector2 = (P[0] as Vector2).bezier_interpolate(g.bez[0], g.bez[1], P[1], j / 48.0)
				L += q.distance_to(tab[-1][1])
				tab.append([L, q])
		elif P.size() == 2:
			L = (P[0] as Vector2).distance_to(P[1])
			tab.append([L, P[1]])
		else:
			for i in P.size() - 1:
				for j in range(1, 25):
					var q: Vector2 = (P[i] as Vector2).cubic_interpolate(P[i + 1], P[maxi(i - 1, 0)], P[mini(i + 2, P.size() - 1)], j / 24.0)
					L += q.distance_to(tab[-1][1])
					tab.append([L, q])
		g["tab"] = tab
		g["L"] = L
		g["ra"] = float(g.get("ra", 0.45))
		g["rb"] = float(g.get("rb", 0.40))
		g["v0"] = float(g.get("v0", 0.0))
		g["V"] = (L - 0.5 * float(g.v0) * float(g.ra)) / (float(g.b) - float(g.a) - 0.5 * float(g.ra) - 0.5 * float(g.rb))
		# phase: steps come faster the faster it moves
		var M_ := 200
		var ph: Array = [0.0]
		for i in M_:
			var v := _speed(g, lerpf(g.a, g.b, (i + 0.5) / M_)) / float(g.V)
			ph.append(float(ph[-1]) + 0.45 + 0.55 * v)
		var n: int = g.n
		for i in M_ + 1:
			ph[i] = float(ph[i]) / float(ph[M_]) * n if i < M_ else float(n)
		g["ph"] = ph
		for i in n:
			var k: String = g.ft if i % 2 == 0 else ("r" if g.ft == "l" else "l")
			var v := _speed(g, _at(g, i + 0.5))
			var sg := 1.0 - duty(v)
			var free: bool = float(g.ra) == 0.0      # an endless march is not clipped to its ends
			(sw[k] as Array).append({"u": _at(g, maxf(0.0, i + 0.5 - sg)), "d": _at(g, minf(n, i + 0.5 + sg)), "g": gi, "v": v})
			if free and i == n - 1:
				pass
		gi += 1
	for e: Array in c.get("ex", []):
		(sw[e[2]] as Array).append({"u": e[0], "d": e[1], "g": -1, "v": 0.6})
	var pl := {}
	for k: String in sw:
		var S: Array = sw[k]
		S.sort_custom(func(x, y): return x.u < y.u)
		var o: Array = []
		for i in S.size() + 1:
			var A = S[i - 1] if i > 0 else null
			var Z = S[i] if i < S.size() else null
			var d: float = A.d if A != null else -1e6
			var u: float = Z.u if Z != null else 1e6
			var rest: bool = A == null or Z == null or A.g != Z.g or A.g == -1
			if rest and A != null and Z != null and A.g >= 0 and Z.g >= 0 and float(c.go[Z.g].v0) > 0.0:
				rest = false      # rolls straight on into the next move
			var tm := (d + u) * 0.5
			if rest:
				if A == null:
					tm = float(c.go[Z.g].a) if Z != null and Z.g >= 0 else (u - 0.001 if Z != null else 0.0)
				else:
					tm = d if A.g == -1 else float(c.go[A.g].b)
			var h := key(c, "h", tm if A != null else tm - 0.35, 0.0)
			var kn := key(c, "k", minf(tm + 0.45, maxf(u - 0.2, tm)), 0.0)
			if A == null and rest:      # how it stood before it set off
				kn = key(c, "k", tm - 0.35, 0.0)
			var kn0 := maxf(kn, key(c, "k", u - 0.25, 0.0)) if u < 1e5 else kn
			var w := key(c, "w", minf(tm + 0.35, maxf(u - 0.05, tm)) if A != null else tm - 0.35, 0.0)
			var off := Vector3(0, -0.090 if k == "l" else 0.090, 0)
			var yw := -0.05 if k == "l" else 0.09
			if rest:
				off = (Vector3(0.09, -0.175, 0) if k == "l" else Vector3(-0.09, 0.175, 0)).lerp(Vector3(0.27, -0.12, 0) if k == "l" else Vector3(-0.31, 0.15, 0), w)
				yw = lerpf(-0.22, -0.04, w) if k == "l" else lerpf(0.30, 0.55, w)
				if k == "r" and kn0 > 0.5:
					off = Vector3(-0.700, 0.165, 0)
					yw = 0.10
			else:
				off.x = -0.005 - 0.080 * run_w(_speedat(c, tm))
				off.y *= 1.0 + 0.65 * R.ss(0.4, 2.2, absf(key(c, "h", tm + 0.1) - key(c, "h", tm - 0.1)) / 0.2)      # wider while it turns
			var pp := pos(c, tm)
			var vv := (pos(c, tm + 0.02) - pos(c, tm - 0.02)) / 0.04
			var fw := vv.rotated(-h).x
			o.append({"d": d, "u": u, "rest": rest, "s": Vector3(pp.x, pp.y, 0) + off.rotated(Vector3(0, 0, 1), h), "y": h + yw, "v": vv.length(),
				"back": R.ss(0.0, 0.5, -fw) if not rest else 0.0, "kn": rest and k == "r" and kn0 > 0.5, "v0": A.v if A != null else 0.0, "v1": Z.v if Z != null else 0.0})
		for i in o.size() - 1:       # a step from or into a stand going backwards also lands on the toes
			if o[i].rest:
				o[i]["back1"] = o[i + 1].back
			if o[i + 1].rest:
				o[i + 1]["back0"] = o[i].back
		pl[k] = o
	c["pl"] = pl
	return c

static func key(c: Dictionary, k: String, t: float, def := 0.0) -> float:
	return c1(c[k], t) if c.has(k) else def

static func duty(v: float) -> float:
	return lerpf(0.61, 0.38, clampf((v - 1.5) / 2.7, 0.0, 1.0))

static func run_w(v: float) -> float:
	return R.ss(1.9, 3.7, v)

static func _speed(g: Dictionary, t: float) -> float:
	var a: float = g.a
	var b: float = g.b
	if t < a or t > b:
		return 0.0
	return lerpf(g.v0, g.V, R.ss(a, a + float(g.ra), t) if float(g.ra) > 0.0 else 1.0) * ((1.0 - R.ss(b - float(g.rb), b, t)) if float(g.rb) > 0.0 else 1.0)

static func _speedat(c: Dictionary, t: float) -> float:
	for g: Dictionary in c.get("go", []):
		if t >= float(g.a) and t <= float(g.b):
			return _speed(g, t)
	return 0.0

static func _si(u: float) -> float:      # integral of smoothstep
	u = clampf(u, 0.0, 1.0)
	return u * u * u - 0.5 * u * u * u * u

static func _at(g: Dictionary, s: float) -> float:      # time at which phase s is reached
	var ph: Array = g.ph
	var lo := 0
	var hi := ph.size() - 1
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if float(ph[m]) <= s: lo = m
		else: hi = m
	var f := (s - float(ph[lo])) / (float(ph[hi]) - float(ph[lo]))
	return lerpf(g.a, g.b, (lo + clampf(f, 0.0, 1.0)) / (ph.size() - 1))

static func pos(c: Dictionary, t: float) -> Vector2:
	var go: Array = c.get("go", [])
	if go.is_empty():
		return c.at
	var p: Vector2 = go[0].pts[0]
	for g: Dictionary in go:
		var a: float = g.a
		var b: float = g.b
		if t < a:
			return p
		if t >= b:
			p = g.pts[-1]
			continue
		var ra: float = g.ra
		var rb: float = g.rb
		var x := t - a
		var d := x
		var e := 0.0      # way covered with the speed it came in with
		if ra > 0.0:
			d = (ra * _si(x / ra)) if x < ra else (x - ra * 0.5)
			e = float(g.v0) * (minf(x, ra) - ra * _si(x / ra))
		if rb > 0.0 and t > b - rb:
			var y := (t - (b - rb)) / rb
			d = (b - a) - ra * 0.5 - rb + rb * y - rb * _si(y)
		var s := clampf(d * float(g.V) + e, 0.0, g.L)
		var tab: Array = g.tab
		var i := 1
		while i < tab.size() - 1 and float(tab[i][0]) < s:
			i += 1
		return (tab[i - 1][1] as Vector2).lerp(tab[i][1], (s - float(tab[i - 1][0])) / maxf(1e-6, float(tab[i][0]) - float(tab[i - 1][0])))
	return p

## Stride phase 0..1 (0 = left foot lands).
static func phase(c: Dictionary, t: float) -> float:
	for g: Dictionary in c.get("go", []):
		if t >= float(g.a) and t <= float(g.b):
			var ph: Array = g.ph
			var x := (t - float(g.a)) / (float(g.b) - float(g.a)) * (ph.size() - 1)
			var i := mini(int(x), ph.size() - 2)
			var s := lerpf(ph[i], ph[i + 1], x - i)
			return fposmod((s - (0.0 if g.ft == "l" else 1.0) - 0.5 - (1.0 - duty(_speed(g, t)))) * 0.5, 1.0)
	return 0.0

## A planted foot in the world at time t: [sole point, yaw, pitch, contact, toe pin or null]
static func plant(q: Dictionary, k: String, c: Dictionary, t: float) -> Array:
	var y: float = q.y
	var f := Vector3(cos(y), sin(y), 0)
	var dur: float = minf(1.0, float(q.u) - float(q.d))
	var r := run_w(q.v0)
	var r1 := run_w(q.v1)
	var b0: float = q.get("back0", q.back)
	var b1: float = q.get("back1", q.back)
	var a := 0.0
	if float(q.d) > -1e5:
		var tl: float = clampf(0.17 * dur, 0.035, 0.11)
		a += lerpf(lerpf(0.27, 0.10, r) if not q.rest else 0.12, -0.36, b0) * (1.0 - R.ss(0.0, tl, t - float(q.d)))
	if float(q.u) < 1e5:
		var tq: float = clampf((0.48 if not q.rest else 0.24) * dur, 0.10, 0.30)
		a += lerpf(lerpf(-0.62, -1.0, r1) if not q.rest else lerpf(-0.55, -0.90, r1), 0.16, b1) * pow(clampf((t - float(q.u) + tq) / tq, 0.0, 1.0), 1.9)
	if q.kn:
		a = minf(a, 0.0)
		a = minf(a, -1.16 * R.ss(0.05, 0.85, key(c, "k", t)))
		return [(q.s as Vector3) + f * 0.19 - R.fwd(y, a) * 0.19, y, a, "", (q.s as Vector3) + f * 0.19]
	var L := 0.135 if a < 0.0 else -0.11
	return [(q.s as Vector3) + f * L - R.fwd(y, a) * L, y, a, "heel" if a > 0.004 else ("ball" if a < -0.004 else "flat"), null]

static func foot(c: Dictionary, k: String, t: float) -> Array:
	var P: Array = c.pl[k]
	for i in P.size():
		var q: Dictionary = P[i]
		if t <= float(q.u):
			if t >= float(q.d):
				return plant(q, k, c, t)
			var q0: Dictionary = P[i - 1]
			var A := plant(q0, k, c, q0.u)
			var Z := plant(q, k, c, q.d)
			var s := (t - float(q0.u)) / (float(q.d) - float(q0.u))
			var v: float = q0.v1
			var r := run_w(v)
			var bk: float = maxf(q.back, q0.back)
			var dist: float = (A[0] as Vector3).distance_to(Z[0])
			var o := (A[0] as Vector3).lerp(Z[0], s * s * (3.0 - 2.0 * s))
			o.z += lerpf(0.050 + 0.02 * bk, 0.40, r) * pow(sin(PI * pow(s, lerpf(0.72, 0.80, r))), 1.4) * clampf(0.55 + dist, 0.0, 1.0)
			var pit := lerpf(A[2], Z[2], R.ss(0.10, lerpf(0.86, 0.95, r), s)) - lerpf(0.16, 0.55, r) * (1.0 - bk) * sin(PI * clampf(s / lerpf(0.30, 0.62, r), 0.0, 1.0))
			o.z = maxf(o.z, maxf(0.135 * sin(-pit), 0.11 * sin(pit)) + 0.001 * sin(PI * s))
			return [o, lerp_angle(A[1], Z[1], s * s * (3.0 - 2.0 * s)), pit, "", null, s]
	return plant(P[-1], k, c, t)

static func locs(p: Dictionary) -> Array:      # rifle as seen from the chest of a pose: butt, bore, up
	var F: Dictionary = R.frames(p).chest
	var o: Vector3 = B.bp(F, Vector3.ZERO)
	var X: Vector3 = B.bd(F, Vector3(1, 0, 0))
	var Y: Vector3 = B.bd(F, Vector3(0, 1, 0))
	var Z: Vector3 = B.bd(F, Vector3(0, 0, 1))
	var f := func(v: Vector3) -> Vector3: return Vector3(v.dot(X), v.dot(Y), v.dot(Z))
	return [f.call((p.rp as Vector3) - o), f.call((p.rd as Vector3).normalized()), f.call(p.ru)]

static var _carry := {}
static func carries() -> Dictionary:
	if _carry.is_empty():
		_carry["ready"] = locs(R.ready())
		_carry["run"] = [Vector3(0.205, 0.230, 0.210), Vector3(0.44, -0.66, -0.50).normalized(), Vector3(0.25, -0.35, 0.9)]      # muzzle at the ground, never at a teammate
		var q := {"cyaw": 0.32, "cpitch": -0.24, "rp": Vector3.ZERO, "rd": Vector3(0.84, -0.06, -0.54), "ru": Vector3(0.5, -0.12, 0.84)}
		var l := locs(R.full(q))
		_carry["low"] = [Vector3(0.150, 0.165, 0.330), l[1], l[2]]
	return _carry

## The pose of robot c at time t, "root" included; g = how far the picture has moved with the group.
static func actor(c: Dictionary, t: float, g := Vector2.ZERO) -> Dictionary:
	var P := pos(c, t)
	var H := key(c, "h", t)
	var sd: float = c.get("seed", float(c.get("o", 0.0)) * 7.0)
	var vel := (pos(c, t + 0.03) - pos(c, t - 0.03)) / 0.06
	var acc := ((pos(c, t + 0.12) - pos(c, t)) - (pos(c, t) - pos(c, t - 0.12))) / 0.0144
	acc = acc.rotated(-H).limit_length(9.0)
	var v := vel.length()
	var fw := vel.rotated(-H).x
	var p := phase(c, t)
	var m := R.ss(0.1, 1.1, v)
	var r := run_w(v)
	var w := clampf(key(c, "w", t), 0.0, 1.0)
	var lo := key(c, "lo", t) * (1.0 - r)
	var kn := key(c, "k", t)
	var ay := key(c, "ay", t)
	var early := key(c, "ay", t + 0.04)
	var k := kicks(c.get("shots", []), t, 0.040)
	var slow := kicks(c.get("shots", []), t, 0.11)
	var br := 0.0 if c.has("still") else sin(t * 4.7 + sd) * (1.0 - m)
	var cp := TAU * p
	var side := lerpf(sin(cp - 0.38), sin(cp + 0.44), r) * m
	var up := cos(2.0 * cp - 3.77) * m
	var upr := cos(2.0 * cp - 5.40) * m
	var look := key(c, "look", t)
	var bk := signf(fw) if absf(fw) > 0.3 else fw / 0.3
	# hips
	var z0 := lerpf(lerpf(1.115, 1.052 + 0.014 * up, m), 0.995 + 0.030 * upr, r)
	var z1 := lerpf(lerpf(0.945, 0.915 - 0.007 * cos(2.0 * cp - 0.75), m), 0.950 + 0.024 * upr, r)
	var hu: float = c.get("hu", 0.0) * (1.0 - w)      # 1 = under fire: everything it does without aiming is done crouched
	z0 -= hu * lerpf(lerpf(0.150, 0.100, m), 0.060, r)
	var pel := Vector3(-0.055 * w * (1.0 - r) - 0.02 * r, -0.022 * side, lerpf(z0, z1, w))
	var d := {}
	d["pyaw"] = lerpf(lerpf(0.11, 0.17, r) * cos(cp - 0.12) * m * bk + 0.25 * lo * ay, 0.24 - 0.10 * m + 0.38 * early - 0.10 * cos(cp) * m * bk, w)
	d["ppitch"] = lerpf(lerpf(-0.07 * m, -0.28, r), lerpf(-0.16 - 0.04 * m, -0.26, r), w)
	d["proll"] = lerpf(0.045 * sin(cp - 0.12) * m, 0.030 * side, w)
	d["cyaw"] = lerpf(lerpf(0.12, 0.32 + ay, lo) - lerpf(0.085, 0.17, r) * cos(cp - 0.40) * m * bk - 0.09 * r, 0.36 - 0.02 * m + 0.45 * early + 0.55 * ay + 0.012 * k, w)
	d["cpitch"] = lerpf(lerpf(lerpf(-0.05, -0.18 + 0.014 * cos(2.0 * cp - 1.76), m) - 0.05 * lo, -0.42 + 0.03 * upr, r), -0.46 - 0.04 * m + 0.012 * slow + 0.004 * br, w)
	d["croll"] = lerpf(-0.022 * sin(cp - 0.63) * m, -0.010 * side, w)
	d.cpitch -= hu * lerpf(0.26, 0.20, r)
	d.ppitch -= hu * lerpf(0.13, 0.07, r)
	# speeding up throws the chest forward, braking sits it back
	d.cpitch -= clampf(acc.x * 0.022, -0.17, 0.12) * (1.0 - 0.45 * w)
	d.ppitch -= clampf(acc.x * 0.018, -0.16, 0.10)
	d.croll += clampf(acc.y * 0.022, -0.16, 0.16)
	d.proll += clampf(acc.y * 0.014, -0.10, 0.10)
	pel.z -= 0.006 * minf(8.0, acc.length()) * (1.0 - kn)
	d["hyaw"] = lerpf(look, ay + 0.02, w)
	d["hpitch"] = lerpf(key(c, "lk", t, -0.13) - 0.03 * absf(look) * (1.0 - r), -0.20, w)
	d["hroll"] = lerpf(0.04 * look, 0.16 + 0.010 * slow, w)
	d["hoff"] = Vector3(0.034, 0.010 * side, -0.018 - 0.006 * up).lerp(Vector3(0.045, 0.060, -0.062).rotated(Vector3(0, 0, 1), ay), w)
	# knee down
	if kn > 0.0:
		var kz := R.ss(0.0, 1.0, kn)
		pel = pel.lerp(Vector3(-0.040, 0.004, 0.581 + 0.002 * br), kn)
		d.pyaw = lerpf(d.pyaw, 0.18 + 0.25 * early, kz)
		d.ppitch = lerpf(d.ppitch, -0.07, kz) - 0.16 * sin(PI * clampf(kn, 0.0, 1.0))
		d.cpitch = lerpf(d.cpitch, lerpf(-0.12, -0.44, w), kz) - 0.07 * sin(PI * clampf(kn, 0.0, 1.0))
	d["pel"] = pel + Vector3(-0.004 * slow, 0, 0.002 * br * (1.0 - kn))
	# feet from the world into the body; a swinging foot goes round the standing leg, never through it
	var ft := {"l": foot(c, "l", t), "r": foot(c, "r", t)}
	for q: String in ["l", "r"]:
		var o: Array = ft["r" if q == "l" else "l"]
		if ft[q].size() > 5:
			var e: Vector3 = (ft[q][0] as Vector3) - (o[0] as Vector3)
			var out := Vector3(0, -1 if q == "l" else 1, 0).rotated(Vector3(0, 0, 1), o[1])
			var lat := e.dot(out)
			var lon := (e - out * lat).length() / 0.34
			var need := pow(maxf(0.0, 1.0 - lon * lon), 2.0) * (0.165 - lat)
			if lon < 1.0 and need > 0.0:
				ft[q][0] = (ft[q][0] as Vector3) + out * need * minf(1.0, 6.0 * float(ft[q][5]) * (1.0 - float(ft[q][5])))
	for q: String in ["l", "r"]:
		var f: Array = ft[q]
		var lf := ((f[0] as Vector3) - Vector3(P.x, P.y, 0)).rotated(Vector3(0, 0, 1), -H)
		d["f" + q] = lf
		d["f" + q + "yaw"] = wrapf(float(f[1]) - H, -PI, PI)
		d["f" + q + "pitch"] = f[2]
		d["c" + q] = f[3]
		if f[4] != null:
			d["pins"] = {"toe " + q: ((f[4] as Vector3) - Vector3(P.x, P.y, 0)).rotated(Vector3(0, 0, 1), -H)}
	legs(d)
	for q: String in ["l", "r"]:      # knees follow the foot, but never turn further from the hips than a leg can
		var y: float = float(d.pyaw) + 0.65 * clampf(wrapf(float(d["f" + q + "yaw"]) - float(d.pyaw), -PI, PI), -1.1, 1.1)
		var kd := Vector3(cos(y), sin(y), 0.35 * sin(d.ppitch))
		var kk := Vector3(0.75, 0.02, -0.75) if q == "r" else Vector3(1.0, -0.14, 0.15)
		d["k" + q] = kd.lerp(Vector3(1, -0.04 if q == "l" else 0.06, 0.25), r).lerp(kk, R.ss(0.1, 0.8, kn))
	# rifle
	var C := carries()
	var a: Array = []
	for i in 3:
		a.append(((C.ready[i] as Vector3).lerp(C.low[i], lo)).lerp(C.run[i], r))
	a[0] += Vector3(0, 0, 0.007 * cos(2.0 * cp - 4.8) * m)
	var pu := key(c, "gp", t) + 0.006 * k + 0.009 * slow + 0.0025 * br
	var gy := ay + 0.004 * slow + (0.0 if c.has("still") else 0.002 * sin(t * 3.1 + sd * 2.0))
	d["lgrip"] = lerpf(lerpf(0.56, 0.62, lo), 0.63, w)
	gun(d, w, Vector3(cos(gy) * cos(pu), sin(gy) * cos(pu), sin(pu)), 0.016 * k, a[0], a[1], a[2])
	var F: Dictionary = R.frames(d).chest
	var el := Vector3(-0.35, -1, -0.5).normalized().lerp(Vector3(0.0, -0.45, -1.0), lo)
	var er := Vector3(-0.6, 0.9, -0.5).normalized().lerp(Vector3(-0.25, 0.55, -0.9), lo)
	d["polel"] = (B.bd(F, el) as Vector3).lerp(Vector3(0.15, -0.30, -1.0).rotated(Vector3(0, 0, 1), ay), w)
	d["poler"] = (B.bd(F, er) as Vector3).lerp(Vector3(-0.25, 0.42, -1.0).rotated(Vector3(0, 0, 1), ay), w)
	if w < 1.0:
		reach(d)
	d["root"] = Transform3D(Basis(Vector3(0, 0, 1), H), Vector3(P.x - g.x, P.y - g.y, 0))
	return R.full(d)

## Shots and running dust for every robot. len = 0 for a one-shot clip. gr = the clip's ground().
static func fx(S: Array, T: Dictionary, t: float, cs: Array, gr := Callable()) -> void:
	var g: Vector2 = gr.call(t) if gr.is_valid() else Vector2.ZERO
	for c: Dictionary in cs:
		if c.has("shots"):
			var f := func(t0): return R.rifle_muzzle(actor(c, t0, gr.call(t0) if gr.is_valid() else Vector2.ZERO))
			R.shots(S, T, t, 0.0, c.shots, c.get("tr", []), f, gr)
		kickup(S, c, t, g)

static func kickup(S: Array, c: Dictionary, t: float, g: Vector2) -> void:      # dust where a running foot pushes off
	for k: String in ["l", "r"]:
		for q: Dictionary in c.pl[k]:
			if float(q.u) < 1e5 and float(q.v1) > 2.4 and t > float(q.u) - 0.04 and t < float(q.u) + 0.4:
				R.dust(S, (q.s as Vector3) + Vector3(-g.x, -g.y, 0) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.10, -R.fwd(q.y, 0) * 0.10, 0.36)

## Bursts: [[start, rounds], ...] -> shot times; tr() = which of them trace (first and last round of a burst)
static func bursts(bs: Array) -> Array:
	var o := []
	for b: Array in bs:
		for i in int(b[1]):
			o.append(float(b[0]) + 0.08 * i)
	return o

static func trac(bs: Array) -> Array:
	var o := []
	var n := 0
	for b: Array in bs:
		o.append(n)
		n += int(b[1])
		if int(b[1]) > 2:
			o.append(n - 1)
	return o

# ---------------------------------------------------------------- small helpers
static func ch(ks: Array, t: float) -> Array:      # smooth curve through rows [[t, a, b..]..]: flows through the keys, never overshoots
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0].slice(1)
	if t >= float(ks[n - 1][0]):
		return ks[n - 1].slice(1)
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = ks[i + 1][0] - ks[i][0]
	var s := (t - float(ks[i][0])) / h
	var o := []
	for c in range(1, ks[0].size()):
		o.append((2 * s * s * s - 3 * s * s + 1) * float(ks[i][c]) + (s * s * s - 2 * s * s + s) * _tan(ks, i, c) * h + (3 * s * s - 2 * s * s * s) * float(ks[i + 1][c]) + (s * s * s - s * s) * _tan(ks, i + 1, c) * h)
	return o

static func _tan(ks: Array, i: int, c: int) -> float:
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var h0: float = ks[i][0] - ks[i - 1][0]
	var h1: float = ks[i + 1][0] - ks[i][0]
	var d0: float = (float(ks[i][c]) - float(ks[i - 1][c])) / h0
	var d1: float = (float(ks[i + 1][c]) - float(ks[i][c])) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)

static func c1(ks: Array, t: float) -> float:
	return ch(ks, t)[0]

static func gun(d: Dictionary, w: float, rd: Vector3, rec: float, lp_: Vector3, ld: Vector3, lu: Vector3) -> void:   # w = 1 hung from the eye, 0 = carried in the chest's frame
	R.sight(d, rd, rec)
	if w >= 1.0:
		return
	var f: Dictionary = R.frames(d).chest
	var u: Vector3 = d.ru
	var ax: Vector3 = d.rd
	u = (u - ax * u.dot(ax)).normalized()
	var a := Basis(ax, u.cross(ax), u)
	var x: Vector3 = (B.bd(f, ld) as Vector3).normalized()
	var z: Vector3 = B.bd(f, lu)
	z = (z - x * z.dot(x)).normalized()
	var q := Basis(x, z.cross(x), z).slerp(a, w)
	d["rp"] = (B.bp(f, lp_) as Vector3).lerp(d.rp, w)
	d["rd"] = q.x
	d["ru"] = q.z

static func kicks(shots: Array, t: float, tau: float) -> float:
	var k := 0.0
	for q: float in shots:
		var d := t - q
		if d >= 0.0 and d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

static func legs(p: Dictionary, mx := 1.012) -> void:      # hips never further from a foot than the leg is long: they sink
	for n in 4:
		var f := R.frames(p)
		for k in ["l", "r"]:
			var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
			if v.length() > mx:
				p.pel += v.normalized() * (v.length() - mx)

static func reach(p: Dictionary, mx := 0.598) -> void:     # the rifle never leaves the reach of the hands that hold it
	for n in 5:
		var f := R.frames(p)
		for k in ["r", "l"]:
			var h: Dictionary = R.grip(p, "rifle", k)
			var v: Vector3 = f["shoulder_" + k] - h.p
			if v.length() > mx:
				p.rp += v.normalized() * (v.length() - mx)
