extends RefCounted
## Motion for the Mastodon clips: four wheels that all steer and climb, a heavy sprung body, turret, missiles, door guns, smoke, damage. The approved look lives in mastodon.gd and is only called.
## World metres; a clip draws at world minus ground(t).
const R = preload("rig.gd")
const K = preload("veh_kit.gd")
const C = preload("mastodon.gd")
const V = preload("lifemove.gd")
const NM = preload("nightmove.gd")
const FX = preload("ship_fx.gd")
const L = preload("res://tools/art/g12_lib.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const DT := 0.01
const CX := (C.FX + C.RX) * 0.5      # middle between the axles

static func ss(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)
static func path(ks: Array, t: float):
	return V.path(ks, t)
static func wx(i: int) -> float:
	return C.FX if i < 2 else C.RX
static func wy(i: int) -> float:
	return -C.WY if i % 2 == 0 else C.WY

# ---------------------------------------------------------------- driving
## way(t) -> [A, B, w]: the way it goes, [forward, right, turn per metre] seen from the middle, with the wheels turned a fraction w from A to B (B only counts while it stands still).
## speed(t) in m/s. Rows of the table: x, y (middle), heading, then metres rolled by each wheel.
static func wheel_v(d: Vector3, i: int) -> Vector2:
	return Vector2(d.x - d.z * wy(i), d.y + d.z * (wx(i) - CX))
static func ang(d: Vector3, i: int) -> float:
	var v := wheel_v(d, i)
	var a := v.angle()
	return wrapf(a + PI, -PI, PI) if absf(a) > PI / 2 else a
static func go(q: Array) -> Vector3:
	return q[0] if float(q[2]) < 0.5 else q[1]
static var _tb := {}
static func drive(tag: String, len: float, speed: Callable, way: Callable) -> Dictionary:
	if not _tb.has(tag):
		var o: Array = []
		var p := [CX, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for n in int(len / DT) + 100:
			o.append(p.duplicate())
			var q := (n + 0.5) * DT
			var v: float = float(speed.call(q)) * DT
			var d := go(way.call(q))
			var h: float = p[2] + d.z * v * 0.5
			p[0] += (d.x * cos(h) - d.y * sin(h)) * v
			p[1] += (d.x * sin(h) + d.y * cos(h)) * v
			p[2] += d.z * v
			for i in 4:
				var w := wheel_v(d, i)
				p[3 + i] += w.dot(Vector2.from_angle(ang(d, i))) * v
		_tb[tag] = {"r": o, "way": way}
	return _tb[tag]
static func at(D: Dictionary, t: float) -> Array:
	var r: Array = D.r
	var u := t / DT
	var o: Array = []
	var i := clampi(int(floorf(u)), 0, r.size() - 2)
	for k in 7:      # before the clip it came straight in
		o.append(lerpf(r[i][k], r[i + 1][k], minf(1.0, u - i)))
	return o
static func place(D: Dictionary, t: float) -> Vector3:      # the vehicle's own origin and heading
	var p := at(D, t)
	return Vector3(float(p[0]) - CX * cos(p[2]), float(p[1]) - CX * sin(p[2]), p[2])
static func mid(D: Dictionary, t: float) -> Vector2:
	var p := at(D, t)
	return Vector2(p[0], p[1])
static func hub(D: Dictionary, t: float, i: int) -> Vector2:
	var p := place(D, t)
	return Vector2(p.x, p.y) + Vector2(wx(i), wy(i)).rotated(p.z)
static func steers(D: Dictionary, t: float) -> Array:
	var q: Array = (D.way as Callable).call(t)
	var o: Array = []
	for i in 4:
		o.append(lerpf(ang(q[0], i), ang(q[1], i), q[2]))
	return o
static func spins(D: Dictionary, t: float) -> Array:      # tread angle grows against the roll
	var p := at(D, t)
	var o: Array = []
	for i in 4:
		o.append(-float(p[3 + i]) / C.WR)
	return o
static func rough(x: float, y: float) -> float:
	return maxf(0.0, 0.020 + 0.7 * V.rough(x * 0.8, y * 0.8))
static func wheels(D: Dictionary, t: float, lift := Callable()) -> Array:
	var o: Array = []
	for i in 4:
		var q := hub(D, t, i)
		o.append(maxf(rough(q.x, q.y), float(lift.call(q.x, q.y)) if lift.is_valid() else 0.0))
	return o
## What the body wants before the springs: [heave, pitch (nose up), roll (right side down)].
static func want(D: Dictionary, t: float, g: Array) -> Array:
	var h := 0.05
	var a := at(D, t - h)
	var b := at(D, t)
	var c := at(D, t + h)
	var acc := Vector2(float(a[0]) - 2.0 * float(b[0]) + float(c[0]), float(a[1]) - 2.0 * float(b[1]) + float(c[1])) / (h * h)
	acc = acc.rotated(-float(b[2])).limit_length(9.0)
	return [(g[0] + g[1] + g[2] + g[3]) * 0.25 * 0.9, (g[0] + g[1] - g[2] - g[3]) * 0.5 / (C.FX - C.RX) * 0.95 + acc.x * 0.0070, (g[1] + g[3] - g[0] - g[2]) * 0.5 / (2.0 * C.WY) * -0.8 + acc.y * -0.0085]
static func base(D: Dictionary, tag: String, load_: Callable, t: float, w := 6.4, z := 0.40, lift := Callable()) -> Dictionary:
	var q := V.spring(tag, load_, t, w, z)
	return {"light": "red", "dgel": -0.12, "g": wheels(D, t, lift), "steers": steers(D, t), "spin": spins(D, t), "heave": q[0], "pitch": q[1], "roll": q[2]}
static func stand(T: Dictionary, D: Dictionary, t: float, g: Vector2, skid := 0.0) -> Dictionary:
	var p := place(D, t)
	return M.sub(T, Vector3(p.x - g.x, p.y - g.y, 0), p.z + skid)
## The sprung body as a transform, in the picture's space (world minus g).
static func hull(D: Dictionary, t: float, g: Vector2, a: Dictionary, skid := 0.0) -> Transform3D:
	return V.frame(C.body(stand(M.pose(Vector2.ZERO, 0.0), D, t, g, skid), a))
static func dust(S: Array, D: Dictionary, ground: Callable, t: float, size := 0.60, v_min := 0.8) -> void:
	var st := 0.08
	for k in 13:
		var b := (floorf(t / st) - k) * st
		if b < -1.0:
			continue
		var i := posmod(int(round(b / st)) * 3, 4)
		var v := (hub(D, b + 0.02, i) - hub(D, b - 0.02, i)).length() / 0.04
		if v < v_min:
			continue
		var q := hub(D, b, i) - (ground.call(t) as Vector2)
		var h := FX.hs(floorf(b / st + 0.5), 2.0)
		R.dust(S, Vector3(q.x + 0.5 * (h - 0.5), q.y + 0.6 * (h - 0.5), 0.08), t - b, size * clampf(v / 6.0, 0.35, 1.0) * (0.8 + 0.4 * h), Vector3(-0.2, 0, 0), 1.02)

# ---------------------------------------------------------------- weapons. X = the body as a transform (hull)
static func turret(X: Transform3D, yaw: float) -> Transform3D:
	return X * Transform3D(Basis(Z, yaw), C.TC)
## Turn and rise that lay the twin guns on a point.
static func lay(X: Transform3D, p: Vector3) -> Vector2:
	var q := X.affine_inverse() * p - C.TC
	var y := atan2(q.y, q.x)
	var f := Vector2(q.x, q.y).length() - 0.74
	return Vector2(y, atan2(q.z - 0.31, f))
static func muzzle(X: Transform3D, yaw: float, el: float, k: int) -> Dictionary:
	var G := turret(X, yaw) * Transform3D(Basis(Vector3(0, 1, 0), -el), Vector3(0.74, 0, 0.31))
	var s := -1.0 if k % 2 == 0 else 1.0
	return {"p": G * Vector3(2.19, 0.135 * s, 0), "x": G.basis.x, "y": G.basis.y * s, "port": G * Vector3(0.1, 0.30 * s, 0.05)}
static func kicks(shots: Array, t: float) -> Array:      # the two barrels take turns: short hard recoil, slower return
	var o := [0.0, 0.0]
	for i in shots.size():
		var d := t - float(shots[i])
		if d >= 0.0 and d < 0.17:
			o[i % 2] = maxf(o[i % 2], 0.15 * minf(1.0, d / 0.014) * (1.0 - R.ss(0.02, 0.165, d)))
	return o
static func bursts(b: Array, gap := 0.10) -> Array:
	var o: Array = []
	for q: Array in b:
		for k in int(q[1]):
			o.append(float(q[0]) + gap * k)
	return o
static func rise(t: float, up: float, down := 99.0, tu := 0.95, td := 1.2) -> float:      # up with a hard stop, down slowly
	var u := clampf((t - up) / tu, 0.0, 1.0)
	var d := clampf((t - down) / td, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u) * (1.0 - d * d * (3.0 - 2.0 * d))
## Mouth of missile tube k (0, 1 left box, 2, 3 right box) with the boxes up.
static func tube(X: Transform3D, yaw: float, k: int) -> Array:
	var s := -1.0 if k < 2 else 1.0
	var off := Vector3(-cos(1.27) * 0.52 + cos(0.12) * 0.52, 0, sin(1.27) * 0.52 - sin(0.12) * 0.52)
	var B := turret(X, yaw) * Transform3D(Basis(Vector3(0, 1, 0), -0.10), Vector3(-0.27, s * 0.83, 0.31) + off)
	return [B * Vector3(0.63, -0.085 if k % 2 == 0 else 0.085, 0), B.basis.x]
## Door gun of side s laid on a point: [dgyaw, dgel]; and where its rounds leave.
static func dlay(X: Transform3D, s: float, p: Vector3) -> Vector2:
	var q := X.affine_inverse() * p - Vector3(-0.42, s * 1.60, 3.99)
	return Vector2(s * wrapf(atan2(q.y, q.x) - s * PI / 2, -PI, PI), atan2(q.z, Vector2(q.x, q.y).length()))
static func dmuzzle(X: Transform3D, s: float, a: Vector2) -> Array:
	var G := X * Transform3D(Basis(Z, s * PI / 2 + s * a.x) * Basis(Vector3(0, 1, 0), -a.y), Vector3(-0.42, s * 1.60, 3.99))
	return [G * Vector3(0.79, 0, 0), G.basis.x, G.basis.y * -1.0, G * Vector3(0.0, 0.12, 0.0)]

# ---------------------------------------------------------------- smoke
const BANK := [[2.98, 1.0], [2.98, -1.0], [-6.72, 1.0], [-6.72, -1.0]]
static func smoke_tube(b: int, i: int) -> Array:      # mouth and direction in the body's frame, same numbers as the tubes on the roof
	var v: Array = BANK[b]
	var fr: float = signf(float(v[0]) + 1.0)
	var s: float = v[1]
	var e := C.sv(v[0], 3)
	var d := Vector3(fr * (0.55 - 0.18 * i), s * (0.40 + 0.18 * i), 0.62).normalized()
	return [Vector3(v[0], s * (e.x + 0.06), e.y + 0.06) + Vector3(fr * (0.18 - 0.12 * i), s * 0.01, 0.02) + d * 0.26, d]
## One grenade: o, v in the world, d = its age, W = world to picture. It flies, bursts near the ground and boils up.
static func grenade(S: Array, T: Dictionary, o: Vector3, v: Vector3, d: float, W: Vector3, fly: float, size: float, seed: float) -> void:
	if d < 0.0:
		return
	var pt := M.part(S, 8)
	var x := v.normalized()
	if d < 0.06:
		R.puff(pt, o + W + x * 0.14, 0.22, Color(1.0, 0.62, 0.28, 0.5 * (1.0 - d / 0.06)))
	if d < 0.9:
		var e := d / 0.9
		for j in 4:
			R.puff(pt, o + W + x * (0.18 + (0.40 + 0.34 * j) * sqrt(e)) + Z * 0.4 * e, 0.09 + (0.24 + 0.06 * j) * sqrt(e), Color(0.80, 0.80, 0.79, 0.20 * (1.0 - e)))
	var where := func(a: float) -> Vector3: return o + v * a - Z * 4.905 * a * a
	if d < fly:
		var u := Vector3(cos(d * 14.0), 0.3, sin(d * 14.0)).normalized()
		M.cyl(M.part(S, 7), T, (where.call(d) as Vector3) + W, u, 0.045, 0.085, 8, C.rp(C.PODD))
		var pts: Array = []
		var ra: Array = []
		var al: Array = []
		for j in 7:
			var a := maxf(0.0, d - 0.045 * j)
			pts.append((where.call(a) as Vector3) + W + Z * 0.06 * j * d)
			ra.append(0.03 + 0.024 * j)
			al.append(Color(0.82, 0.82, 0.80, 0.34 * (1.0 - j / 6.0) * minf(1.0, d * 6.0)))
		FX.tubes(pt, pts, ra, al, 6)
		return
	var c: Vector3 = where.call(fly)
	c.z = maxf(0.2, c.z)
	var e := d - fly
	if e < 0.10:
		R.flash(S, c + W, e, 0.55, 0.10)
	if e < 0.6:
		for j in 6:
			var h := FX.hs(j, seed)
			var a := TAU * j / 6.0 + h
			var l := 2.2 * (1.0 - exp(-5.0 * e))
			var q := Color(0.88, 0.88, 0.86, 0.32 * (1.0 - e / 0.6))
			FX.tubes(pt, [c + W, c + W + Vector3(cos(a), sin(a), 0.5 * h) * l * 0.55, c + W + Vector3(cos(a), sin(a), 0.35 * h) * l - Z * 1.5 * e * e], [0.10, 0.16 + 0.3 * e, 0.05], [q, q, Color(q.r, q.g, q.b, 0.0)])
	NM.cloud(S, Vector3(c.x, c.y, 0.0) + W, e, size, seed, 14.0, 1.0)

# ---------------------------------------------------------------- damage
## A torn hole: c, n = middle and outward way in frame F; black inside, bent bright rim, glowing for a while.
static func wound(S: Array, F: Dictionary, c: Vector3, n: Vector3, r: float, d: float, seed := 1.0) -> void:
	if d < 0.0:
		return
	var p := M.part(S, 3)
	n = n.normalized()
	var u := Vector3(1, 0, 0)
	u = (u - n * u.dot(n)).normalized()
	var w := n.cross(u)
	var soot: Array = []
	var rim: Array = []
	var hole: Array = []
	for k in 11:
		var h := FX.hs(k, seed)
		var a := TAU * (k + 0.45 * (FX.hs(k, seed + 9.0) - 0.5)) / 11.0
		var e := (u * (cos(a) * 1.35 + 0.3 * sin(a)) + w * sin(a) * 0.95) * (0.62 + 0.75 * h if k % 2 == 0 else 0.95 + 0.35 * h) * r
		soot.append(c + e * (1.7 + 0.9 * h) + n * 0.012)
		rim.append(c + e * (1.0 + 0.10 * h) + n * 0.018)
		hole.append(c + e * 0.90 + n * 0.024)
	M.dpoly(p, F, soot, Color(0.03, 0.03, 0.035, 0.55), n)
	M.dpoly(p, F, rim, Color8(70, 74, 82), n)
	M.dpoly(p, F, hole, Color8(9, 9, 11), n)
	var hot := exp(-0.55 * d)
	for k in 11:
		var a: Vector3 = rim[k]
		var b: Vector3 = rim[(k + 1) % 11]
		var h := FX.hs(k, seed + 5.0)
		if h > 0.35:
			var o := (((a + b) * 0.5) - c).normalized()
			M.prism(M.part(S, 3), F, [a, b, (a + b) * 0.5 + o * (0.06 + 0.12 * h) + n * (0.08 + 0.14 * h)], n * 0.014, C.rp([C.TAN, C.PODD, C.CREAM][k % 3]))
		if hot > 0.06:
			M.dline(p, F, hole[k], hole[(k + 1) % 11], Color(1.0, 0.35 + 0.35 * hot, 0.10 + 0.25 * hot * hot, 1.0).lerp(Color8(40, 30, 28), 1.0 - hot))
## An enemy rocket from -> to (picture space at the hit); t0 = the moment it strikes.
static func rocket(S: Array, T: Dictionary, t: float, t0: float, from: Vector3, to: Vector3, back: Vector3, v := 78.0) -> void:
	var l := from.distance_to(to)
	var rd := t - t0 + l / v
	if rd < 0.0 or rd > 1.6:
		return
	var pt := M.part(S, 8)
	var ax := (to - from) / l
	var pts: Array = []
	var ra: Array = []
	var al: Array = []
	for i in 10:
		var s := minf(l, v * rd) * (1.0 - i / 9.0)
		pts.append(from + ax * s + back + Z * 0.3 * rd * (i / 9.0))
		ra.append(0.06 + 0.15 * rd + 0.016 * i)
		al.append(Color(0.80, 0.80, 0.78, 0.36 * (1.0 - 0.08 * i) * pow(1.0 - rd / 1.6, 1.4)))
	FX.tubes(pt, pts, ra, al, 7)
	if t < t0:
		var p := from + ax * v * rd + back
		M.cyl(pt, T, p, ax, 0.06, 0.42, 7, C.rp(C.PODD))
		R.puff(pt, p - ax * 0.5, 0.22, Color(1.0, 0.70, 0.32, 0.8))
