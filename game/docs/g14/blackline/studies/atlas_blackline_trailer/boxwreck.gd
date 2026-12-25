extends RefCounted
## What is left of the box trailer after a big explosion, and what flies off it: gutted hull with torn walls, roof and wall panels, wheels, robot parts.
const V = preload("boxmove.gd")
const X = V.X
const A = V.A
const C = V.C
const L = X.L
const R = V.R
const M = R.M
const RK = preload("../blackline_study/raid_kit.gd")
const Z := Vector3(0, 0, 1)
static func hs(a: float, b: float) -> float:
	return V.FX.hs(a, b)
static func high(s: float, x: float) -> float:      # torn top edge of the walls
	var e := maxf(V.ss(6.6, 8.1, x), V.ss(-6.9, -8.1, x))
	var k := roundf(x / 0.5)
	return X.FL + lerpf(0.22 + 1.25 * hs(k, 3.0 + s) * (0.45 + 0.55 * sin(x * 0.9 + s)), 2.35, e)
## The gutted trailer in its own frame. ramp = how far it hangs open.
static func gutted(S: Array, F: Transform3D, ramp := 1.0, skip := []) -> void:
	V.put(S, V.store("gutted%.2f" % ramp, func(P: Array, T: Dictionary) -> void:
		var Q: Array = []
		C.rng.seed = 77
		C.redl = 0.0
		C.lamp = 0.0
		X._wheels(Q, T, 0.0)
		X._frame(Q, T, {"light": "off"})
		X._ramp(Q, T, ramp, 0.0)
		X._front(Q, T, 0.0)
		var p := M.part(Q, 0)
		var blk := Color8(24, 23, 23)
		A.q(p, T, [Vector3(X.XR, -1.8, X.FL), Vector3(X.XF, -1.8, X.FL), Vector3(X.XF, 1.8, X.FL), Vector3(X.XR, 1.8, X.FL)], blk, Z)
		for i in 26:      # burnt ribs of the walkway and rubbish
			var x := X.XR + 0.3 + i * 0.6
			L.bx(p, T, x, x + 0.05, -0.5, 0.5, X.FL, X.FL + 0.03, C.rp(C.BROWN), Vector3.ZERO, {"edge": false})
			var h := hs(i, 9.0)
			L.bx(p, T, x + 0.1, x + 0.35 + 0.3 * h, -1.3 + 2.4 * hs(i, 4.0), -1.0 + 2.4 * hs(i, 4.0), X.FL, X.FL + 0.05 + 0.16 * h, C.rp([C.DARK, C.PODD, C.BROWN][i % 3]))
		for s: float in [-1.0, 1.0]:
			var w := M.part(Q, 1)
			var x := X.XR + 0.14
			while x < X.XF - 0.2:
				var h := high(s, x)
				X._ribs(w, T, s, x, x + 0.275, X.FL + 0.03, h)
				L.bx(w, T, x, x + 0.275, minf(s * 1.78, s * 1.85), maxf(s * 1.78, s * 1.85), X.FL, h - 0.10 * hs(x, 2.0), C.rp(C.BROWN), Vector3.ZERO, {"edge": false})
				x += 0.275
			for i in 13:      # bent frames
				var b := X.DR0 - X.PITCH * i
				var h := 0.7 + 1.7 * hs(i, 21.0 + s)
				var lean := Vector3(0.5 * (hs(i, 5.0) - 0.5), s * (0.55 * hs(i, 8.0) - 0.12), 0)
				L.beam(w, T, Vector3(b, s * 1.72, X.FL), Vector3(b, s * 1.72, X.FL + h * 0.55), 0.05, 0.06, C.rp(C.OCHRE))
				L.beam(w, T, Vector3(b, s * 1.72, X.FL + h * 0.55), Vector3(b, s * 1.72, X.FL + h) + lean, 0.05, 0.06, C.rp(C.OCHRE))
			for i: int in [1, 3, 4, 6, 9, 11]:      # what is left of the docks
				var at := X.dock(i + (0 if s < 0.0 else 12))
				L.bx(w, T, at.origin.x - 0.16, at.origin.x + 0.16, minf(s * 1.60, s * 1.74), maxf(s * 1.60, s * 1.74), X.FL, X.FL + 0.8 + 0.9 * hs(i, 33.0 + s), C.rp(C.DARK), Vector3(0.0, 0.0, 0.05))
			for e: float in [X.XR, X.XF - 0.14]:
				L.bx(w, T, e, e + 0.14, minf(s * 1.8, s * 1.915), maxf(s * 1.8, s * 1.915), X.FL, X.FL + (1.5 if e < 0.0 else 2.45), A.g(A.GRL))
		P.append_array(Q.slice(8))), F)
	V.trailer_wheels(S, F, 0.4, 1.1, skip)
## A roof sheet (kind 0) or wall sheet (kind 1), thin along its own y.
static func sheet(S: Array, kind: int, w: float, F: Transform3D) -> void:
	V.put(S, V.store("sheet%d%.1f" % [kind, w], func(P: Array, T: Dictionary) -> void:
		var h := 1.80 if kind == 0 else 1.18
		var p := M.part(P, 1)
		L.bx(p, T, -w * 0.5, w * 0.5, -0.045, 0.0, -h, h, C.rp(C.PODD))
		var n := int(w / 0.5)
		for i in n:
			var x := -w * 0.5 + 0.06 + i * w / n
			L.bx(p, T, x, x + w / n * 0.62, 0.0, 0.045, -h * (0.80 + 0.2 * hs(i, 3.0)), h * (0.80 + 0.2 * hs(i, 7.0)), A.g(A.GRL if kind == 0 else A.GRA), Vector3.ZERO, {"edge": false})), F)
static func roof_at(H: Transform3D, x: float) -> Transform3D:
	return H * Transform3D(Basis(Vector3(1, 0, 0), Z, Vector3(0, -1, 0)), Vector3(x, 0, X.RT))
static func wall_at(H: Transform3D, x: float, s: float) -> Transform3D:
	return H * Transform3D(Basis(Z, 0.0 if s > 0.0 else PI), Vector3(x, s * 1.88, 3.0))
## Robot part thrown through the air, comes to rest on the ground. c, v in the world; g shifts into the picture.
static func part_at(S: Array, T: Dictionary, nm: String, c: Vector3, v: Vector3, d: float, seed: float, g: Vector2) -> void:
	if d < 0.0:
		return
	var b := R.bounce(c, v, d, 0.06, 0.32, 0.25, seed * 5.0, 9.0)
	var p: Vector3 = b[0]
	var u: Vector3 = (b[1] as Vector3)
	var air := V.ss(0.08, 0.5, p.z)
	V.V.piece(S, T, nm, Vector3(p.x - g.x, p.y - g.y, maxf(0.0, p.z - 0.06)), atan2(u.y, u.x), 0.9 * air * u.z)
## A wheel that comes off, bounces away rolling and falls over.
static func wheel(S: Array, c: Vector3, v: Vector3, d: float, g: Vector2, stop := 2.6) -> void:
	if d < 0.0:
		return
	var r := 0.62
	var u := minf(d, stop)
	var way := u - u * u / (2.0 * stop) * 0.85
	var z := c.z - r
	var vz := v.z
	var t := d
	for k in 6:
		var tf := (vz + sqrt(vz * vz + 19.62 * maxf(0.0, z))) / 9.81
		if t < tf or k == 5:
			z = maxf(0.0, z + vz * t - 4.905 * t * t)
			break
		t -= tf
		z = 0.0
		vz = absf(vz - 9.81 * tf) * 0.45
	var h := atan2(v.y, v.x)
	var f := V.ss(stop - 0.5, stop + 0.15, d)
	f = f * f
	var lie := f * PI / 2 - 0.10 * absf(sin(9.0 * (d - stop))) * exp(-5.0 * maxf(0.0, d - stop)) * float(d > stop)
	var o := Vector3(c.x + v.x * way - g.x, c.y + v.y * way - g.y, 0.0)
	var up := lerpf(r, 0.27, sin(lie)) + z
	V.tyre(S, 0.50, X.WR, 1.0, Transform3D(Basis(Z, h + 0.5 * f) * Basis(Vector3(1, 0, 0), lie) * Basis(Vector3(0, 1, 0), way * Vector2(v.x, v.y).length() / r), o + Z * up))
## Rolling ball of fire that climbs, darkens and turns into smoke. c = where it starts (picture), length = spread along x.
static func fireball(S: Array, c: Vector3, d: float, size: float, seed: float, length := 0.0) -> void:
	if d < 0.0 or d > 2.8:
		return
	var pt := M.part(S, 8)
	for j in 34:
		var h := hs(j, seed)
		var h2 := hs(j, seed + 5.0)
		var a := j * 2.399 + seed
		var r := sqrt((j + 0.5) / 34.0)
		var g := 1.0 - exp(-(3.4 + 1.5 * h) * d)
		var rise := (0.35 + 1.35 * (1.0 - r)) * size * (1.0 - exp(-1.3 * d)) + 0.35 * d * h
		var p := c + Vector3(cos(a) * r * size * 0.85 * g + (h2 - 0.5) * length * minf(1.0, 0.4 + g), sin(a) * r * size * 0.8 * g, (0.10 + 0.55 * h) * size * g + rise)
		var life := (d - 0.10 * h) / (0.75 + 0.55 * h2)      # 0 white hot .. 1 burnt out
		var col := Color(1.0, 0.93, 0.62).lerp(Color(1.0, 0.56, 0.14), V.ss(0.0, 0.30, life)).lerp(Color(0.72, 0.22, 0.05), V.ss(0.25, 0.75, life)).lerp(Color(0.13, 0.12, 0.12), V.ss(0.55, 1.15, life))
		col.a = (0.60 if life < 0.6 else lerpf(0.60, 0.34, V.ss(0.6, 1.2, life))) * minf(1.0, d * 14.0) * (1.0 - V.ss(1.5, 2.8, d))
		V.FX.soft(pt, p, size * (0.16 + 0.30 * g) * (0.75 + 0.5 * h), col)
	if d < 0.14:
		for j in 7:
			var a := TAU * j / 7.0 + seed
			V.FX.soft(pt, c + Vector3(cos(a) * size * 0.45, sin(a) * size * 0.35, size * 0.3), size * (0.6 + 2.0 * d) * (0.8 + 0.4 * hs(j, seed)), Color(1.0, 0.95, 0.78, 0.30 * (1.0 - d / 0.14)))
static func ring(S: Array, c: Vector3, d: float, size: float) -> void:      # dust pressed out over the ground
	var g := d / 0.8
	if g < 0.0 or g > 1.0:
		return
	for k in 30:
		var a := TAU * k / 30.0
		var r := size * (0.25 + 0.75 * sqrt(g)) * (0.9 + 0.2 * hs(k, 4.0))
		V.FX.soft(M.part(S, 8), c + Vector3(cos(a) * r * 1.35, sin(a) * r, 0.35), 0.9 + 1.1 * g, Color(0.62, 0.58, 0.48, 0.24 * (1.0 - g)))
