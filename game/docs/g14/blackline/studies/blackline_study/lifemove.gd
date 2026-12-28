extends RefCounted
## Motion for the Lifeline clips: smooth paths, the big arms solved joint by joint, springs of the body, and the robots it carries.
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const K = preload("veh_kit.gd")
const D = preload("lifeline.gd")
const BR = preload("clips/being_repaired.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("mastodon.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const GRIP := 0.64            # wrist above the middle of the body it holds

static func ss(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)
## Smooth path through keys [[t, value], ...]: speed never jumps, never overshoots a key.
static func path(ks: Array, t: float):
	if t <= float(ks[0][0]):
		return ks[0][1]
	for i in range(1, ks.size()):
		if t <= float(ks[i][0]):
			var h := float(ks[i][0]) - float(ks[i - 1][0])
			var s := (t - float(ks[i - 1][0])) / h
			if ks[0][1] is Vector3:
				var o := Vector3.ZERO
				for q in 3:
					o[q] = _her(ks, i, s, h, q)
				return o
			return _her(ks, i, s, h, -1)
	return ks[-1][1]
static func _val(ks: Array, i: int, q: int) -> float:
	return float(ks[i][1][q]) if q >= 0 else float(ks[i][1])
static func _tan(ks: Array, i: int, q: int) -> float:
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var h0 := float(ks[i][0]) - float(ks[i - 1][0])
	var h1 := float(ks[i + 1][0]) - float(ks[i][0])
	var d0 := (_val(ks, i, q) - _val(ks, i - 1, q)) / h0
	var d1 := (_val(ks, i + 1, q) - _val(ks, i, q)) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)
static func _her(ks: Array, i: int, s: float, h: float, q: int) -> float:
	var s2 := s * s
	var s3 := s2 * s
	return (2 * s3 - 3 * s2 + 1) * _val(ks, i - 1, q) + (s3 - 2 * s2 + s) * h * _tan(ks, i - 1, q) + (3 * s2 - 2 * s3) * _val(ks, i, q) + (s3 - s2) * h * _tan(ks, i, q)

## Weighted spring: follows goal(t) (an Array of floats) with frequency w and damping z. One cache per tag.
static var _sp := {}
static func spring(tag: String, goal: Callable, t: float, w := 9.0, z := 0.42) -> Array:
	var c: Dictionary = _sp.get(tag, {})
	if c.is_empty() or t < float(c.t) - 0.0001:
		var g0: Array = goal.call(0.0)
		c = {"t": 0.0, "x": g0.duplicate(), "v": g0.map(func(_q): return 0.0)}
	while float(c.t) + 0.005 <= t + 0.0001:
		c.t += 0.005
		var g: Array = goal.call(c.t)
		for i in g.size():
			c.v[i] += (w * w * (float(g[i]) - float(c.x[i])) - 2.0 * z * w * float(c.v[i])) * 0.005
			c.x[i] += float(c.v[i]) * 0.005
	_sp[tag] = c
	return (c.x as Array).duplicate()

static func frame(Bd: Dictionary) -> Transform3D:
	var o := M.wm(Bd, Vector3.ZERO)
	return Transform3D(Basis(M.wm(Bd, Vector3(1, 0, 0)) - o, M.wm(Bd, Vector3(0, 1, 0)) - o, M.wm(Bd, Z) - o), o)

static func dir(al: float, e: float) -> Vector3:
	return Vector3(cos(al) * cos(e), sin(al) * cos(e), sin(e))
## One big arm. s = side, want = wrist point (world), f1 / f2 = how folded the upper arm / forearm still is (1 = stowed), r = jaw opening.
## The upper arm turns on its shoulder drum; the forearm swings round the outside, so the links never pass through each other.
static func arm(Bd: Dictionary, s: float, want: Vector3, f1: float, f2: float, r: float, ax := Vector3(1, 0, 0), td := Vector3(0, 0, -1)) -> Dictionary:
	if f1 >= 1.0 and f2 >= 1.0:
		return {}
	var X := frame(Bd)
	var q := X.affine_inverse() * want      # body frame, seen as a left arm
	q.y *= -s
	var A := Vector3(D.AX, -D.AY, D.AZ)
	var v := q - A
	var al := atan2(v.y, v.x)
	if al > 0.35:
		al -= TAU
	var rho := Vector2(v.x, v.y).length()
	var ln := sqrt(rho * rho + v.z * v.z)
	if ln > (D.L1 + D.L2) * 0.995 or ln < 0.35:
		print("ERROR arm %.0f reach %.2f" % [s, ln])
		ln = clampf(ln, 0.35, (D.L1 + D.L2) * 0.995)
	var th := atan2(v.z, rho)
	var e1 := th + acos(clampf((D.L1 * D.L1 + ln * ln - D.L2 * D.L2) / (2.0 * D.L1 * ln), -1, 1))
	var e2 := th - acos(clampf((D.L2 * D.L2 + ln * ln - D.L1 * D.L1) / (2.0 * D.L2 * ln), -1, 1))
	var F1 := Vector3(-0.80, 0.03, 0.60).normalized()      # stowed directions, as drawn in the stills
	var F2 := Vector3(0.95, 0.12, -0.30).normalized()
	var a1 := lerpf(al, atan2(F1.y, F1.x) - TAU, f1)
	var a2 := lerpf(al, atan2(F2.y, F2.x), f2)
	e1 = lerpf(e1, asin(F1.z), f1)
	e2 = lerpf(e2, asin(F2.z), f2)
	var u1 := dir(a1, e1)
	var u2 := dir(a2, e2)
	var o1 := Vector3(cos(a1), sin(a1), 0)
	var o2 := Vector3(cos(a2), sin(a2), 0)
	var h1 := Z.cross(o1)
	var h2 := -Z.cross(o2)
	var n1 := (h1.cross(u1)).normalized()
	if n1.dot(Z * cos(e1) - o1 * sin(e1)) < 0.0:
		n1 = -n1
	var n2 := (Z * cos(e2) - o2 * sin(e2)).normalized()
	var I := X.basis.inverse()
	var tq := I * td
	var xq := I * ax
	tq.y *= -s
	xq.y *= -s
	var b0 := _tool(tq, xq)
	var b1 := _tool(Vector3(0.95, 0.05, -0.30), Vector3(0.30, 0, 0.95))
	var b := Basis(b0.get_rotation_quaternion().slerp(b1.get_rotation_quaternion(), f2))
	var E := A + u1 * D.L1
	var W := E + u2 * D.L2
	var o := {"r": r}
	for k: Array in [["E", E, 1], ["W", W, 1], ["sd", h1, 0], ["s2", h2, 0], ["n1", n1, 0], ["n2", n2, 0], ["fd", o1, 0], ["td", b.x, 0], ["ax", b.y, 0]]:
		var g: Vector3 = k[1]
		g.y *= -s
		o[k[0]] = X * g if k[2] == 1 else (X.basis * g).normalized()
	return o
static func _tool(d: Vector3, x: Vector3) -> Basis:
	d = d.normalized()
	x = (x - d * x.dot(d)).normalized()
	return Basis(d, x, d.cross(x))

# ---------------------------------------------------------------- robots
static func lb(d: Vector3, u: Vector3) -> Basis:
	d = d.normalized()
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)
## On its back, face up, head toward -x, hips at the origin. kind: "rack" arms at its sides, "strap" arms crossed, "sprawl" as it fell.
static func lying(kind := "strap", turn := 0.0) -> Dictionary:
	var b := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	var p := R.full({"pel": Vector3.ZERO, "pB": b, "cB": b, "hB": lb(Vector3(0.12, 0.25 * turn, 1), Vector3(-1, 0, 0.05)), "rifle": false, "lit": 0.0,
		"fl": Vector3(0.985 + B.ANK, -0.15, -0.09), "fr": Vector3(0.985 + B.ANK, 0.15, -0.09), "flB": lb(Vector3(0.35, -0.35, 1), Vector3(-1, 0, 0.3)), "frB": lb(Vector3(0.35, 0.35, 1), Vector3(-1, 0, 0.3)),
		"kl": Vector3(0, -0.3, 1), "kr": Vector3(0, 0.3, 1),
		"lh": {"p": Vector3(-0.20, -0.13, 0.21), "x": Vector3(0.55, 0.80, -0.10), "z": Vector3(0, 0.1, 1), "curl": 0.45}, "polel": Vector3(0.35, -0.16, -1.0),
		"rh": {"p": Vector3(-0.13, 0.13, 0.21), "x": Vector3(0.55, -0.80, -0.10), "z": Vector3(0, -0.1, 1), "curl": 0.45}, "poler": Vector3(0.35, 0.16, -1.0)})
	p.erase("cl")
	p.erase("cr")
	if kind == "rack":
		p.lh = {"p": Vector3(0.06, -0.27, -0.03), "x": Vector3(1, 0.1, 0), "z": Vector3(0, -0.5, 1), "curl": 0.4}
		p.rh = {"p": Vector3(0.06, 0.27, -0.03), "x": Vector3(1, -0.1, 0), "z": Vector3(0, 0.5, 1), "curl": 0.4}
		p.polel = Vector3(0, -1.0, 0.1)
		p.poler = Vector3(0, 1.0, 0.1)
	elif kind == "sprawl":
		p.lh = {"p": Vector3(-0.10, -0.66, -0.10), "x": Vector3(0.5, -0.8, 0), "z": Vector3(0, 0, 1), "curl": 0.4}
		p.rh = {"p": Vector3(-0.72, 0.60, -0.10), "x": Vector3(-0.5, 0.8, 0), "z": Vector3(0, 0, 1), "curl": 0.4}
		p.polel = Vector3(-1, -0.5, 0.1)
		p.poler = Vector3(1, 0.7, 0.1)
		p.fl = Vector3(0.96 + B.ANK, -0.30, -0.09)
	return p
## Held from above by chest and hips: head, arms and legs hang and swing. sw = how far they swing (m, in the robot's own frame).
static func limp(sw := Vector3.ZERO) -> Dictionary:
	var p := lying()
	p.hB = lb(Vector3(-0.62, 0.15, 0.78) + sw * 0.5, Vector3(-0.78, 0, -0.62))
	p.lh = {"p": Vector3(-0.44, -0.27, -0.56) + sw, "x": Vector3(0.15, 0.1, -1) + sw * 1.6, "z": Vector3(-0.3, -1, 0), "curl": 0.35}
	p.rh = {"p": Vector3(-0.56, 0.24, -0.57) + sw * 0.9, "x": Vector3(0.05, -0.1, -1) + sw * 1.6, "z": Vector3(-0.3, 1, 0), "curl": 0.35}
	p.polel = Vector3(-0.6, -1.0, 0)
	p.poler = Vector3(-0.6, 1.0, 0)
	p.fl = Vector3(0.70, -0.17, -0.55) + sw
	p.fr = Vector3(0.78, 0.15, -0.47) + sw * 1.1
	p.flB = lb(Vector3(0.80, -0.1, -0.60), Vector3(-0.30, 0, 0.95))
	p.frB = lb(Vector3(0.75, 0.1, -0.66), Vector3(-0.38, 0, 0.92))
	p.kl = Vector3(0.7, 0, 0.7)
	p.kr = Vector3(0.7, 0, 0.7)
	return p
## Swing of hanging limbs behind the claw: a damped pendulum driven by the claw's path (world metres).
static func swing(tag: String, at: Callable, t: float) -> Vector3:
	var g := func(q: float) -> Array:
		var h := 0.06
		var a: Vector3 = ((at.call(q + h) as Vector3) - 2.0 * (at.call(q) as Vector3) + (at.call(q - h) as Vector3)) / (h * h)
		var v: Vector3 = ((at.call(q + h) as Vector3) - (at.call(q - h) as Vector3)) / (2.0 * h)
		return [clampf(-a.x * 0.022 - v.x * 0.03, -0.2, 0.2), clampf(-a.y * 0.022 - v.y * 0.03, -0.2, 0.2)]
	var x := spring(tag, g, t, 5.2, 0.30)
	return Vector3(x[0], x[1], 0)
## A robot held by the claw, from where it lay (rest height z0) to where it is put (rest height z1).
static func held(S: Array, T: Dictionary, P: Vector3, z0: float, z1: float, sw: Vector3, hide: Array, turn := 0.0) -> void:
	var w := smoothstep(0.0, 0.62, P.z - z0)
	var p := R.mix(lying("sprawl", turn), limp(Vector3(-sw.x, -sw.y, 0)), w)
	if z1 > 0.0:
		var h := smoothstep(0.0, 0.62, P.z - z1)
		if h < 1.0:
			p = R.mix(lying("rack", turn), limp(Vector3(-sw.x, -sw.y, 0)), h)
	p["hide"] = hide
	p["root"] = K.at(P, PI)
	R.build(S, T, p)
const REST := 0.19            # hips above what it lies on
static func rack(i: int) -> Vector3:      # hips of a robot in rack i, in the body's frame
	return D.bunk(i).origin + Vector3(0, 0, REST - D.DZ)
static func strap(S: Array, T: Dictionary, i: int, x: float, h: float, k: float) -> void:      # a belt that runs over from the wall, k 0..1
	var s := -1.0 if i < 2 else 1.0
	var z: float = D.BUNK[i % 2]
	var p := M.part(S, 2)
	var q := [Vector3(x, s * 0.88, z), Vector3(x, s * 0.81, z + h * 0.8), Vector3(x, s * 0.71, z + h), Vector3(x, s * 0.52, z + h), Vector3(x, s * 0.42, z + h * 0.8), Vector3(x, s * 0.33, z - 0.01)]
	for n in 5:
		var u := clampf(k * 5.0 - n, 0.0, 1.0)
		if u > 0.0:
			L.beam(p, T, q[n], (q[n] as Vector3).lerp(q[n + 1], u), 0.055, 0.014, C.rp(C.OCHRE.darkened(0.2)))
	if k > 0.6:
		L.bx(p, T, x - 0.045, x + 0.045, minf(s * 0.58, s * 0.66), maxf(s * 0.58, s * 0.66), z + h, z + h + 0.022, C.rp(C.STEEL))
## Everything the bay holds, moving with the body. bunks = [[rack, hide, turn, kind, strap 0..1], ...]
static func inside(S: Array, T: Dictionary, a: Dictionary, t: float, bunks: Array, patient := true) -> void:
	if D.f(a, "cover") < 0.01 and D.f(a, "ramp") < 0.02 and D.f(a, "walls") < 0.02:
		return
	var n: int = S.size()
	for b: Array in bunks:
		var p := lying(b[3], b[2])
		p["hide"] = (b[1] as Array) + ["rifle"]
		p["root"] = K.at(rack(b[0]) + Vector3(0, 0, D.DZ), PI)
		R.build(S, T, p)
		strap(S, T, b[0], -1.70, 0.40, b[4])
		strap(S, T, b[0], -2.55, 0.27, b[4])
	if patient:
		var q := BR.patient(1.3)
		q["rifle"] = false
		q["root"] = D.cradle()
		q["hide"] = ["arml"]
		R.build(S, T, q)
		var c := Vector3(0.20, -0.36, 1.38) + Vector3(0.03 * sin(t * 1.9), 0.02 * sin(t * 2.7), 0.03 * sin(t * 1.3))
		D.slim_arm(S, T, Vector3(D.FW - 0.04, -0.16, 1.62), Vector3(0.58, -0.02, 1.80), Vector3(0.16, -0.16, 1.64), c)
		D.slim_arm(S, T, Vector3(D.FW - 0.04, -0.86, 1.56), Vector3(0.62, -0.86, 1.86), Vector3(0.20, -0.80, 1.66), Vector3(0.24, -0.68, 1.42))
		if fposmod(t, 1.3) < 0.85:
			var g := 0.75 + 0.25 * sin(t * 61.0)
			var pt := M.part(S, 8)
			R.puff(pt, c, 0.10 * g, Color(0.62, 0.80, 1.0, 0.16))
			R.puff(pt, c, 0.045 * g, Color(0.78, 0.90, 1.0, 0.45))
			R.puff(pt, c, 0.018, Color(1, 1, 1, 0.95))
			R.sparks(S, T, c, fposmod(t, 0.36), 7, 1.4, Vector3(-0.6, 0.2, 0.5), 0.40, 4 + int(t / 0.36))
	for v: Array in [["arml", 1.33], ["armr", 1.75]]:
		piece(S, T, v[0], Vector3(D.FW - 0.11, 0.64, v[1]), PI / 2)
	if D.f(a, "fill") > 0.3:
		for v: Array in [["armr", 0.0, 0.62, 0.40, 0.2], ["legl", -0.36, 0.72, 0.42, 0.06], ["head", -0.60, 0.58, 0.46, 0.8], ["arml", -0.42, 0.56, 0.50, -0.12]]:
			piece(S, T, v[0], Vector3(-0.37 + (v[1] + 0.36) * 0.4, v[2], D.FLOOR + v[3]), v[4])
	if a.get("sled_in", true):
		D.sled(S, M.sub(T, Vector3(-1.95, 0, D.FLOOR + 0.012)))
	R._move(S, n, S.size(), frame(D.bayf(T, a)))
const ALL := ["pelvis", "belly", "chest", "head", "legl", "legr", "arml", "armr", "rifle", "mag", "carry"]
static var _pc := {}
static func piece(S: Array, T: Dictionary, nm: String, c: Vector3, yaw: float, tip := 0.0) -> void:      # one torn-off part, lying along x then turned
	var n: int = S.size()
	var p := lying("rack")
	p["rifle"] = nm == "rifle"
	p.lh = {"p": Vector3(0.0, -0.24, 0.16), "x": Vector3(1, 0, 0), "z": Z, "curl": 0.5}
	p.rh = {"p": Vector3(0.0, 0.24, 0.16), "x": Vector3(1, 0, 0), "z": Z, "curl": 0.5}
	if nm == "rifle":
		p.rp = Vector3(0, 0, 0)
		p.rd = Vector3(1, 0, 0)
		p.ru = Vector3(0, -1, 0)
	p["hide"] = ALL.filter(func(q): return q != nm)
	R.build(S, T, p)
	var lo := Vector3(99, 99, 99)
	var hi := -lo
	for i in range(n, S.size()):
		for fc in S[i].f:
			for w: Vector3 in fc.w:
				lo = lo.min(w)
				hi = hi.max(w)
	var m := (lo + hi) * 0.5
	var b := Basis(Z, yaw) * Basis(Vector3(0, 1, 0), tip)
	R._move(S, n, S.size(), Transform3D(b, c - b * Vector3(m.x, m.y, lo.z)))

# ---------------------------------------------------------------- driving
## Uneven ground, a few centimetres high, as a function of the world position: gives every wheel its own work to do.
static func rough(x: float, y: float) -> float:
	return 0.022 * sin(x * 1.31 + y * 2.1) + 0.016 * sin(x * 2.63 - y * 1.3 + 1.0)
static func wheels(g: Vector2, k := 1.0) -> Array:
	var o: Array = []
	for i in 6:
		var y := (-1.0 if i < 3 else 1.0) * D.WY
		o.append(maxf(0.0, 0.035 + rough(D.WX[i % 3] + g.x, y + g.y)) * k)
	return o
static func acc(ground: Callable, t: float) -> float:
	var h := 0.03
	return ((ground.call(t + h) as Vector2).x - 2.0 * (ground.call(t) as Vector2).x + (ground.call(t - h) as Vector2).x) / (h * h)
## Distance after d seconds when speed goes smoothly from v0 to v1 in T seconds.
static func ramp(v0: float, v1: float, T: float, d: float) -> float:
	var s := clampf(d / T, 0.0, 1.0)
	return v0 * T * s + (v1 - v0) * T * (s * s * s - 0.5 * s * s * s * s)
static func mirror(S: Array, a: int) -> void:
	R._move(S, a, S.size(), Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Z), Vector3.ZERO))
	for i in range(a, S.size()):
		for fc in S[i].f:
			var w: PackedVector3Array = fc.w
			w.reverse()
			fc.w = w
static func wheel_dust(S: Array, ground: Callable, t: float, v_min := 1.2, size := 0.40) -> void:
	var st := 0.11
	for k in 9:
		var b := (floorf(t / st) - k) * st
		var v := ((ground.call(b + 0.02) as Vector2) - (ground.call(b - 0.02) as Vector2)).x / 0.04
		if absf(v) < v_min:
			continue
		var g := (ground.call(b) as Vector2).x - (ground.call(t) as Vector2).x
		var n := posmod(int(round(b / st)), 3)
		for y: float in [-1.86, 1.86]:
			R.dust(S, Vector3([-2.8, -0.4, -2.8][n] + g, y, 0.06), t - b, size * clampf(absf(v) / 6.0, 0.4, 1.0), Vector3(-0.3, 0, 0), 0.95)

# ---------------------------------------------------------------- damage
const FX = preload("ship_fx.gd")
static var _dk := {}
## Scorches everything drawn from part a on: k 0..1.
static func scorch(S: Array, a: int, k: float) -> void:
	var q := int(round(k * 10.0))
	if q <= 0:
		return
	var m := 1.0 - 0.032 * q
	for i in range(a, S.size()):
		for fc in S[i].f:
			var key := [fc.rp, q]
			if not _dk.has(key):
				var o: Array = []
				for c: Color in fc.rp:
					var l := c.get_luminance()
					var g := c.lerp(Color(l * 1.12 + 0.012, l * 0.99 + 0.008, l * 0.88 + 0.004), 0.75 * k) * m
					o.append(Color(g.r, g.g, g.b, c.a))
				_dk[key] = o
			fc.rp = _dk[key]
		for d in S[i].dec:
			if d.k != "puff" and d.has("col"):
				var c: Color = d.col
				d.col = Color(c.r * m, c.g * m, c.b * m, c.a)
## Fire at a point that may move: at(time) -> place in the scene. Flames lick up, black smoke leans away with the wind.
static func burn(S: Array, T: Dictionary, at: Callable, t: float, since: float, size := 1.0, smoke := 1.0, seed := 0) -> void:
	var d := t - since
	if d < 0.0:
		return
	var pt := M.part(S, 8)
	var p: Vector3 = at.call(t)
	var on := minf(1.0, d * 2.5)
	var back := ((at.call(t - 0.1) as Vector3) - p) * 10.0
	var wind := back.limit_length(8.0) * 0.10 + Vector3(-0.10, 0.12, 0)
	for j in 4:
		var h := FX.hs(j + seed * 5, floorf(t * 11.0 + j * 0.37))
		var o := p + Vector3(cos(j * 1.7 + seed), sin(j * 1.7 + seed), 0) * (0.0 if j == 0 else 0.42) * size
		var l := (0.75 + 0.65 * h) * on * size
		var e := (Z + wind + Vector3(sin(t * 9.0 + j * 2.0), cos(t * 8.0 + j), 0) * 0.20) * l
		for q: Array in [[0.30, 1.0, Color(1.0, 0.33, 0.07, 0.13)], [0.20, 0.75, Color(1.0, 0.58, 0.16, 0.17)], [0.11, 0.5, Color(1.0, 0.92, 0.65, 0.24)]]:
			var c: Color = q[2]
			FX.tubes(pt, [o, o + e * 0.35 * float(q[1]), o + e * 0.75 * float(q[1]), o + e * float(q[1])], [float(q[0]) * 0.7 * size, float(q[0]) * size, float(q[0]) * 0.6 * size, 0.02], [c, c, c, Color(c.r, c.g * 0.8, c.b * 0.7, 0.0)])
	if smoke > 0.0:
		var pts: Array = []
		var r0: Array = []
		var r1: Array = []
		var c0: Array = []
		for j in 13:
			var a := minf(0.17 * j, d)
			pts.append((at.call(t - a) as Vector3) + (Z * (0.45 + 1.05 * a) + Vector3(-0.22, 0.26, 0) * a * a * 0.6) * size + Vector3(sin((t - a) * 3.7 + seed) + 0.5 * sin((t - a) * 8.1 + seed * 2.0), sin((t - a) * 3.1 + seed * 1.7) + 0.5 * sin((t - a) * 7.3), 0) * 0.13 * a * size)
			r0.append((0.24 + 0.42 * a) * size)
			r1.append((0.13 + 0.25 * a) * size)
			c0.append(Color(0.13, 0.12, 0.12, 0.36 * smoke * on * pow(1.0 - j / 12.0, 0.8) * minf(1.0, a * 3.0)))
		for j in range(12, 0, -1):      # round billows, the big faint ones behind
			var h := FX.hs(j, 3.0 + seed)
			var c: Color = c0[j]
			var w: float = r0[j]
			R.puff(pt, pts[j], w * (0.95 + 0.25 * h), Color(c.r, c.g, c.b, c.a * 0.62))
			R.puff(pt, (pts[j] as Vector3).lerp(pts[j - 1], 0.5) + Vector3(0.3 * (h - 0.5), 0.3 * (0.5 - h), 0) * w, float(r1[j]) * 1.15, Color(c.r * 0.8, c.g * 0.8, c.b * 0.8, c.a * 0.75))
	var n := floorf(t * 2.3 + seed * 0.4)
	R.sparks(S, T, p, (t * 2.3 + seed * 0.4 - n) / 2.3, 4, 2.6, Z + wind, 0.40, int(n) + seed * 7)
## One loose wheel (approved wheel, both sides), hub at the origin of X, axle along y.
static func loose_wheel(S: Array, T: Dictionary, X: Transform3D, a := 0.0) -> void:
	var n: int = S.size()
	D.V.draw_wheel(S, T, 1.0, a)
	D._grow(S, n, S.size(), Vector3.ZERO, Vector3(0, 1, 0), 1.11, 1.30)
	for k in range(n, S.size()):
		for dd in S[k].dec:
			if dd.k == "poly" and dd.col.r > 0.5 and dd.col.g < 0.3:
				dd.col = Color8(40, 42, 47)
	var bk := M.part(S, 1)
	L.rod(bk, T, Vector3(0, -0.06, 0), Vector3(0, -0.235, 0), 0.645, C.rp(Color8(30, 29, 32)), 32)
	C.disc(bk, T, Vector3(0, -0.237, 0), Vector3(0, -1, 0), 0.455, Color8(74, 80, 90), 32)
	C.disc(bk, T, Vector3(0, -0.239, 0), Vector3(0, -1, 0), 0.425, Color8(24, 26, 30), 32)
	R._move(S, n, S.size(), X)
## The approved kneeling fire, going round: aims at three targets again and again until stop, then rises. [pose, clock of the kneel clip]
static func covering(KN, t: float, stop: float) -> Array:
	const A := 0.60
	const E := 2.04
	var P := E - A + 0.20
	if t >= stop:
		var c := minf(2.80, E + (t - stop))
		return [KN.pose(c), c]
	var u := fposmod(t - stop, P)      # so that it ends a round exactly at stop
	var c := A + u - 0.20
	if u < 0.20:
		var a := R.full(KN.pose(E))
		var b := R.full(KN.pose(A))
		a.erase("pins")
		b.erase("pins")
		return [R.mix(a, b, smoothstep(0.0, 0.20, u)), -1.0]
	return [KN.pose(c), c]
