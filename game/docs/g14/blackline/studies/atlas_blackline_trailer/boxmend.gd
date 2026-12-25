extends RefCounted
## The wall mechanic in motion: pushed out of its pocket, fans swing open, flies the checked routes, works on docked robots, comes home. The model in mechanic.gd is only called.
const P = preload("../blackline_study/pairmove.gd")
const X = preload("trailer.gd")
const D = preload("mechanic.gd")
const V = preload("boxmove.gd")
const W = preload("boxwalk.gd")
const R = P.R
const B = P.B
const K = P.K
const M = R.M
const Z := Vector3(0, 0, 1)
const REACH := 0.62
const HZ := 1.32
const CZ := 1.22
const ARM_UP := [Vector3(0.150, -0.285, 0.30), Vector3(0.150, 0.285, 0.30)]      # arms against the slab, as they lie in their slots
const ARM_FLY := [Vector3(0.40, -0.13, -0.30), Vector3(0.40, 0.14, -0.27)]

static func pocket(s: float) -> Vector3:
	return Vector3(X.MX, s * (X.IW - 0.012), X.FL + HZ)
static func hover(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, X.FL + z)
## Hovering place beside dock i (searched for: clear of the neighbours, torch in reach, work in view) and the heading there. Row 12..23 is worked from behind it, facing forward.
static func bench(i: int) -> Array:
	var s := -1.0 if i < 12 else 1.0
	var sh := shoulder(i, -1.0 if s > 0.0 else 1.0)
	return [Vector3(sh.x - 0.44, s * 0.76, X.FL + 1.80), s * (PI / 2.0 - 1.2)]
static func seam(i: int) -> Vector3:      # the place on that shoulder that gets welded
	var s := -1.0 if i < 12 else 1.0
	return shoulder(i, -1.0 if s > 0.0 else 1.0) + Vector3(0.0, -s * 0.15, 0.05)
## World place on the shoulder of the docked robot: e = -1 its left, +1 its right.
static func shoulder(i: int, e: float) -> Vector3:
	var p := R.full(W.docked(i))
	return (p.root as Transform3D) * (R.frames(p)["shoulder_" + ("l" if e < 0.0 else "r")] as Vector3)
## State at time t. m: {"p": [[t, Vector3]..] back of the slab, "yaw": [[t, a]..], "tuck", "open" 0..1 fans, "arm": [[t, reach]..], "s": home wall, "tl"/"tr": [[t, "up"|"fly"|Vector3 world, seconds]..]}
static func state(m: Dictionary, t: float) -> Dictionary:
	var p: Vector3 = P.V.path(m.p, t)
	var open: float = P.V.path(m.open, t)
	var free: float = P.V.path(m.get("free", [[0.0, 1.0]]), t)      # 1 = hangs on its own fans
	var h := 0.09
	var acc := ((P.V.path(m.p, t + h) as Vector3) + (P.V.path(m.p, t - h) as Vector3) - p * 2.0) / (h * h)
	acc = acc.limit_length(4.0) * free
	var se: float = m.get("seed", 0.0)
	p += Vector3(0.008 * sin(t * 2.3 + se), 0.007 * sin(t * 2.9 + 1.0 + se), 0.010 * sin(t * 3.6 + 2.0 + se)) * free
	var up := (Z * 9.8 + acc * Vector3(0.9, 0.9, 0.0) + Vector3(0.12 * sin(t * 2.6 + se), 0.12 * sin(t * 3.1 + se), 0.0) * free).normalized()
	var yaw: float = P.V.path(m.yaw, t)
	var f := Vector3(cos(yaw), sin(yaw), 0)
	f = (f - up * f.dot(up)).normalized()
	var F := Transform3D(Basis(f, up.cross(f), up), p)
	var o := {"F": F, "open": open, "tuck": clampf(P.V.path(m.tuck, t), 0.0, 1.0), "spin": 0.0, "reach": maxf(0.0, P.V.path(m.arm, t)) if m.has("arm") else 0.0, "s": m.get("s", 1.0)}
	var sp := 0.0      # blades run up while the fans open
	var q := 0.0
	while q < t:
		sp += 0.05 * 46.0 * clampf(P.V.path(m.open, q) * 1.6 - 0.4, 0.0, 1.0)
		q += 0.05
	o["spin"] = sp + (t - q) * 46.0 * clampf(open * 1.6 - 0.4, 0.0, 1.0)
	var I := F.affine_inverse()
	for e in 2:
		var ks: Array = m[["tl", "tr"][e]]
		var v := Vector3.ZERO
		for i in ks.size():
			var g: Vector3
			if ks[i][1] is String:
				g = ARM_UP[e] if ks[i][1] == "up" else (ARM_FLY[e] as Vector3) + Vector3(0.010 * sin(t * 2.2 + e), 0, 0.012 * sin(t * 2.7 + e))
			elif ks[i][1] is Callable:
				g = I * (ks[i][1].call(t) as Vector3)
			else:
				g = I * (ks[i][1] as Vector3)
			var w := 1.0 if i == 0 else P.ss(float(ks[i][0]) - float(ks[i][2]), float(ks[i][0]), t)
			v = g if i == 0 else v.lerp(g, w) + Vector3(-0.05, 0, 0) * sin(PI * w)
		o[["tl", "tr"][e]] = v
	return o
## Draws it. The fans turn on their pins from flat on the slab to level.
static func draw(S: Array, T: Dictionary, o: Dictionary) -> void:
	var n := S.size()
	var u: float = o.open
	D.mechanic(S, M.pose(Vector2.ZERO, 0.0), 0.0 if u < 0.02 else 1.0, o.tl, o.tr, o.spin, 1.0, o.tuck)
	if u >= 0.02 and u < 0.999:
		for i in 4:      # fans are the four parts after body and face
			var s := -1.0 if i < 2 else 1.0
			var e := -1.0 if i % 2 == 0 else 1.0
			var th := lerpf(0.86, -0.40, o.tuck)
			var c1 := Vector3(0.05 + e * cos(th) * 0.29, s * (0.31 + sin(th) * 0.29), 0.10)
			var c0 := Vector3(0.135, s * 0.168, -0.19 if e < 0.0 else 0.13)
			var k := 1.0 - smoothstep(0.0, 1.0, u)
			var X0 := Transform3D(Basis(Vector3(0, 1, 0), PI / 2 * k), Vector3.ZERO)
			X0.origin = c1.lerp(c0, k) + Vector3(0.10, 0, 0) * sin(PI * k) - X0.basis * c1
			R._move(S, n + 2 + i, n + 3 + i, X0)
	R._move(S, n, S.size(), o.F)
	if float(o.reach) > 0.03:
		D.launch(S, M.sub(T, pocket(o.s), -float(o.s) * PI / 2.0), o.reach)
## Blue-white welding light, smoke and sparks at a place; k = burning 0..1.
static func weld(S: Array, T: Dictionary, c: Vector3, t: float, t0: float, t1: float, out: Vector3, seed := 0) -> void:
	var on := t > t0 and t < t1 and fposmod(t * 1.9 + seed * 0.37, 1.0) < 0.80
	var s := M.part(S, 6)
	if on:
		var fl := 0.75 + 0.25 * sin(t * 71.0) * sin(t * 43.0)
		R.puff(s, c, 0.20 * fl, Color(0.50, 0.72, 1.0, 0.10))
		R.puff(s, c, 0.09 * fl, Color(0.72, 0.88, 1.0, 0.34))
		R.puff(s, c, 0.035, Color(0.92, 0.98, 1.0, 0.95))
	var k := floorf(t / 0.12)
	for i in 5:
		var b := (k - i) * 0.12
		if b > t0 and b < t1 and fposmod(b * 1.9 + seed * 0.37, 1.0) < 0.80:
			R.sparks(S, T, c, t - b, 6, 1.5, out, 0.55, int(k - i) + seed)
	for i in 9:      # thin smoke
		var b := (floorf(t / 0.22) - i) * 0.22
		var d := t - b
		if b > t0 and b < t1 + 0.1 and d < 1.8:
			R.puff(s, c + Vector3(0.05 * sin(b * 9.0), 0.05 * cos(b * 7.0), 0.05 + 0.42 * d), 0.03 + 0.09 * d, Color(0.62, 0.64, 0.68, 0.16 * (1.0 - d / 1.8)))
## Out of the pocket (starts at t0, free 2.2 s later), and the keys for it.
static func out(s: float, t0: float) -> Dictionary:
	var h := pocket(s)
	var o := h - Vector3(0, s * REACH, 0)
	return {"p": [[t0, h], [t0 + 1.2, o], [t0 + 2.2, o]], "yaw": [[t0, -s * PI / 2], [t0 + 2.2, -s * PI / 2]], "tuck": [[t0, 1.0], [t0 + 2.9, 1.0]], "open": [[t0 + 1.25, 0.0], [t0 + 2.0, 1.0]], "free": [[t0 + 2.0, 0.0], [t0 + 2.4, 1.0]],
		"arm": [[t0, 0.0], [t0 + 1.2, REACH], [t0 + 2.25, REACH], [t0 + 3.2, 0.0]], "s": s, "tl": [[0.0, "up"], [t0 + 2.9, "fly", 0.9]], "tr": [[0.0, "up"], [t0 + 2.9, "fly", 0.9]]}
## Smallest gap between the mechanic's slab and fans and the docked robots (its working arms are left out). Prints one line.
static func gap(m: Dictionary, list: Array, t0: float, t1: float, part: int, parts: int, st := Callable()) -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	var pts := PackedVector3Array()
	var S: Array = []
	for i in list:
		R.build(S, T, i if i is Dictionary else W.docked(i))
	for q in S:
		for fc in q.f:
			for w: Vector3 in fc.w:
				pts.append(w)
	var lo := 9.0
	var at := 0.0
	var arm := 0.0
	var ta := 0.0
	var t := t0 + (t1 - t0) * part / parts
	while t < t0 + (t1 - t0) * (part + 1) / parts:
		var o: Dictionary = st.call(t) if st.is_valid() else state(m, t)
		for e in 2:
			var a := Vector3(0.09, (-0.22 if e == 0 else 0.22), -0.24)
			var l: float = (o[["tl", "tr"][e]] as Vector3).distance_to(a) / 0.72
			if l > arm:
				arm = l
				ta = t
		var s: Array = []
		draw(s, T, o)
		var bx := AABB((o.F as Transform3D).origin, Vector3.ZERO).grow(1.1)
		var near := PackedVector3Array()
		for w in pts:
			if bx.has_point(w):
				near.append(w)
		for i in mini(6, s.size()):
			for fc in s[i].f:
				var w: Vector3 = fc.w[0]
				for q in near:
					var d := w.distance_squared_to(q)
					if d < lo:
						lo = d
						at = t
		t += 0.12
	print("CHK %s mechanic too close -%.3f at %.2f" % ["pass" if sqrt(lo) > 0.03 else "FAIL", sqrt(lo), at])
	print("CHK %s mechanic arm %.3f at %.2f" % ["pass" if arm < 1.0 else "FAIL", arm, ta])
## Smallest gap between two flying mechanics, arms included.
static func between(a: Dictionary, b: Dictionary, t0: float, t1: float) -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	var lo := 9.0
	var at := 0.0
	var t := t0
	while t < t1:
		var v := []
		for m in [a, b]:
			var S: Array = []
			draw(S, T, state(m, t))
			var w := PackedVector3Array()
			for q in S:
				for fc in q.f:
					w.append(fc.w[0])
			v.append(w)
		if (v[0][0] as Vector3).distance_to(v[1][0]) < 2.4:
			for x: Vector3 in v[0]:
				for y: Vector3 in v[1]:
					var d := x.distance_squared_to(y)
					if d < lo:
						lo = d
						at = t
		t += 0.12
	print("CHK %s mechanics apart -%.3f at %.2f" % ["pass" if sqrt(lo) > 0.10 else "FAIL", sqrt(lo), at])
