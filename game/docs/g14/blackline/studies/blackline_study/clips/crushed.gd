extends RefCounted
## Both legs dead, left shin gone, in the path of a heavy army truck: aimed fire to the last moment, then three axles go over it, one after the other.
## The truck climbs over the body wheel by wheel, the body is pressed flat, rifle and broken armour skid out, oil runs, the eye goes out. One-shot.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const FX = preload("../ship_fx.gd")
const Q = preload("squad_patrol.gd")
const Crawl = preload("crippled_crawl.gd")
const Blown = preload("blown_apart.gd")
const Wall = preload("squad_wallbreach.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 4.0
const VT := 95.0

static func info() -> Dictionary:
	return {"title": "Run over", "len": LEN, "loop": false, "cw": 176, "ch": 92, "px": 0.50, "py": 0.58}

# ================================================================ the truck: it drives along -x; X = where its middle is
const WR := 0.60                 # wheel radius
const AX := [2.35, -0.95, -2.25] # axles, along the truck
const WY := 0.98                 # half track
const TY := -0.88                # its middle runs beside the body, so the near wheels go over it
const VEL := [[0.0, 7.6], [1.42, 7.8], [1.66, 6.3], [1.95, 6.6], [2.20, 6.1], [2.45, 6.3], [2.9, 6.9], [4.2, 8.6]]
const X0 := 14.95
const DT := 0.0025
## the body as the tyres find it: [from, to, height before, height after]
const BODY := [[-1.45, -0.72, 0.17, 0.12], [-0.72, -0.30, 0.30, 0.17], [-0.30, 0.22, 0.40, 0.20], [0.22, 0.50, 0.34, 0.16]]
static var _t: Dictionary = {}
static var log_: Array = []      # [X, roll of the wheels, heave, pitch, roll, 6 wheel heights]

static func under(x: float, n: int) -> float:      # how high the near wheel of axle n rides with its hub at x
	var h := 0.0
	for q: Array in BODY:
		var top := lerpf(q[2], q[3], [0.62, 0.90, 1.0][n])
		var d := maxf(0.0, maxf(float(q[0]) - x, x - float(q[1])))
		if d < WR:
			h = maxf(h, top + sqrt(WR * WR - d * d) - WR)
	return h

static func drive() -> void:
	if not log_.is_empty():
		return
	var X := X0
	var a := 0.0
	var s := [0.0, 0.0, 0.0]      # heave, pitch (nose up +), roll (near side up +)
	var v := [0.0, 0.0, 0.0]
	var was := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var gust := func(i: int, x: float) -> float: return 0.012 * sin(x * 1.7 + i) + 0.008 * sin(x * 4.1 + i * 2.0)
	for n in int((LEN + 0.1) / DT):
		var t := n * DT
		var sp: float = Q.c1(VEL, t)
		X -= sp * DT
		a += sp * DT / WR
		var zw: Array = []
		var acc := [0.0, 0.0, 0.0]
		for i in 6:
			var near := i >= 3
			var x := X - float(AX[i % 3])
			var z: float = maxf(0.0, under(x, i % 3) if near else gust.call(i, x))
			var lx: float = AX[i % 3]
			var ly := 1.0 if near else -1.0
			var top: float = float(s[0]) + lx * float(s[1]) + ly * WY * float(s[2])
			var rate: float = float(v[0]) + lx * float(v[1]) + ly * WY * float(v[2])
			var f := 30.0 * (z - top) + 1.9 * ((z - float(was[i])) / DT * 0.75 - rate) if n > 0 else 0.0
			f = clampf(f, -1.7, 14.0)      # a wheel in the air only pulls with its own weight
			was[i] = z
			zw.append(z)
			acc[0] += f
			acc[1] += f * lx / 4.6
			acc[2] += f * ly * WY / 0.95
		var br := (float(Q.c1(VEL, t + 0.02)) - float(Q.c1(VEL, t - 0.02))) / 0.04
		acc[1] += br * 0.16
		for k in 3:
			v[k] += acc[k] * DT
			s[k] += v[k] * DT
		if n % 2 == 0:
			log_.append([X, a, s[0], s[1], s[2]] + zw)

static func car(t: float) -> Array:
	drive()
	var f := clampf(t / (DT * 2.0), 0.0, log_.size() - 1.001)
	var a: Array = log_[int(f)]
	var b: Array = log_[int(f) + 1]
	var o: Array = []
	for i in a.size():
		o.append(lerpf(a[i], b[i], f - int(f)))
	return o

static func when(x: float, n := 0) -> float:      # when the hub of axle n is over x
	drive()
	for i in log_.size():
		if float(log_[i][0]) - float(AX[n]) <= x:
			return i * DT * 2.0
	return 99.0

static func body(c: Array) -> Transform3D:      # truck space (x = its nose) to world
	var b := Basis(Z, PI) * Basis(Vector3(0, 1, 0), -float(c[3])) * Basis(Vector3(1, 0, 0), -float(c[4]))
	return Transform3D(b, Vector3(c[0], TY, float(c[2])))

static var OD := B.ramp([[38, 42, 28], [54, 59, 39], [71, 77, 51], [88, 95, 63], [104, 111, 76], [126, 133, 95]])
static var OD2 := B.ramp([[46, 45, 33], [64, 62, 46], [82, 80, 59], [99, 97, 72], [114, 112, 85], [134, 131, 103]])
static var CH := B.ramp([[24, 25, 23], [34, 36, 33], [46, 48, 44], [58, 60, 56], [70, 73, 68], [88, 91, 85]])
static var TYRE := B.ramp([[20, 20, 19], [28, 28, 26], [38, 37, 35], [48, 47, 44], [58, 57, 53], [70, 68, 63]])

static func bx(pt, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, rp: Array, bev := 0.02) -> void:
	M.box(pt, _t, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, (z1 - z0) * 0.5), rp, Vector3(bev, bev, bev))

static func truck(S: Array, T: Dictionary, t: float) -> void:
	var c := car(t)
	var n0 := S.size()
	_t = T

	var pt := M.part(S, 0)
	# frame
	for s: float in [-1.0, 1.0]:
		bx(pt, -3.25, 3.25, s * 0.42 - 0.06, s * 0.42 + 0.06, 0.72, 0.94, CH, 0.01)
	for q: float in AX:
		bx(pt, q - 0.10, q + 0.10, -0.80, 0.80, 0.52, 0.72, CH, 0.03)
	bx(pt, 0.35, 1.25, 0.55, 1.12, 0.58, 1.06, OD2, 0.05)      # fuel tank
	bx(pt, 0.35, 1.25, -1.12, -0.55, 0.58, 1.06, OD2, 0.05)
	for x: float in [0.55, 1.05]:
		bx(pt, x - 0.025, x + 0.025, 0.54, 1.135, 0.57, 1.075, CH, 0.05)
	# bumper, tow hooks, nose
	var nose := M.part(S, 0)
	bx(nose, 3.30, 3.52, -1.22, 1.22, 0.62, 0.92, CH, 0.04)
	for s: float in [-1.0, 1.0]:
		bx(nose, 3.50, 3.62, s * 0.62 - 0.05, s * 0.62 + 0.05, 0.68, 0.80, R.STEEL, 0.01)
	var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	var cc := Vector3(2.4, 0, 1.4)
	var sk := {}
	# bonnet: sides, slope, front
	var h := [[3.34, 0.92], [3.34, 1.50], [3.18, 1.62], [2.36, 1.78], [2.36, 0.92]]
	for s: float in [-1.0, 1.0]:
		var side: Array = h.map(func(q): return Vector3(q[0], s * 0.86, q[1]))
		M.face(nose, T, side, cc, OD, sk)
	for i in 3:
		M.face(nose, T, [Vector3(h[i][0], -0.86, h[i][1]), Vector3(h[i][0], 0.86, h[i][1]), Vector3(h[i + 1][0], 0.86, h[i + 1][1]), Vector3(h[i + 1][0], -0.86, h[i + 1][1])], cc, OD, sk)
	K.vent(nose, T, Vector3(3.345, 0, 1.21), Vector3(0, 0.44, 0), Vector3(0, 0, 0.21), Vector3(1, 0, 0), 5)
	for s: float in [-1.0, 1.0]:
		K.seam(nose, T, [Vector3(3.10, s * 0.864, 1.60), Vector3(2.44, s * 0.864, 1.30)], Vector3(0, s, 0), OD[1])
		K.vent(nose, T, Vector3(2.76, s * 0.864, 1.36), Vector3(0.20, 0, 0), Vector3(0, 0, 0.10), Vector3(0, s, 0), 3)
		# headlamp in its guard; the near one is shot out
		var out := s < 0.0 and t > LAMP      # truck space: its left is the near side of the picture... see lamp()
		var lc := Vector3(3.36, s * 0.66, 1.16)
		M.cyl(nose, T, lc, Vector3(1, 0, 0), 0.125, 0.05, 14, CH, {"edge": false})
		B.disc(nose, T, lc + Vector3(0.052, 0, 0), Vector3(1, 0, 0), 0.10, Color8(30, 30, 28) if out else Color8(244, 232, 184), 14)
		# front mudguards
		var g := [[3.20, 1.02], [2.98, 1.30], [2.62, 1.40], [2.10, 1.40], [1.74, 1.28], [1.58, 1.02]]
		for i in g.size() - 1:
			var a := Vector3(g[i][0], 0, g[i][1])
			var b := Vector3(g[i + 1][0], 0, g[i + 1][1])
			var u := Vector3(0, s * 0.80, 0)
			var w := Vector3(0, s * 1.25, 0)
			var d := Vector3(0, 0, -0.05)
			M.face(nose, T, [a + u, a + w, b + w, b + u], Vector3(2.4, s, 0.6), OD, {"edge": false})
			M.face(nose, T, [a + w, b + w, b + w + d, a + w + d], Vector3(2.4, 0, 1.1), OD, {"edge": false})
			M.dline(nose, T, a + w, b + w, OD[5], Vector3(0, s, 1))
	# cab: armoured box with slit windows
	var cab := M.part(S, 0)
	var k := [[2.36, 1.00], [2.36, 1.78], [2.10, 2.52], [0.98, 2.56], [0.92, 1.00]]
	var kc := Vector3(1.6, 0, 1.7)
	for s: float in [-1.0, 1.0]:
		M.face(cab, T, k.map(func(q): return Vector3(q[0], s * (1.10 if q[1] < 2.0 else 0.98), q[1])), kc, OD, sk)
	for i in 4:
		var y0: float = 1.10 if k[i][1] < 2.0 else 0.98
		var y1: float = 1.10 if k[i + 1][1] < 2.0 else 0.98
		M.face(cab, T, [Vector3(k[i][0], -y0, k[i][1]), Vector3(k[i][0], y0, k[i][1]), Vector3(k[i + 1][0], y1, k[i + 1][1]), Vector3(k[i + 1][0], -y1, k[i + 1][1])], kc, OD, sk)
	var fn := Vector3(0.74, 0, 0.26).normalized()
	for s: float in [-1.0, 1.0]:      # windscreen, two panes
		var a := Vector3(2.29, s * 0.10, 1.98)
		var b := Vector3(2.29, s * 0.90, 1.98)
		var e := Vector3(2.165, s * 0.86, 2.335)
		var f := Vector3(2.165, s * 0.10, 2.335)
		K.pl(cab, T, [a + fn * 0.001, b + fn * 0.001, e + fn * 0.001, f + fn * 0.001], fn, 0.03, 0.02, CH, 0.2, false)
		var m := (a + b + e + f) * 0.25 + fn * 0.034
		K.mark(cab, T, [a, b, e, f].map(func(q): return m + (q + fn * 0.034 - m) * Vector3(0.80, 0.86, 0.80)), fn, Color8(40, 52, 56))
		M.dline(cab, T, m + Vector3(-0.03, s * -0.18, 0.09), m + Vector3(0.03, s * -0.05, -0.09), Color8(96, 116, 118), fn)
		# door, window, step, mirror
		var dn := Vector3(0, s, 0.16).normalized()
		K.seam(cab, T, [Vector3(2.16, s * 1.104, 1.06), Vector3(2.16, s * 1.104, 1.80), Vector3(1.98, s * 1.02, 2.40), Vector3(1.20, s * 1.02, 2.42), Vector3(1.20, s * 1.104, 1.06)], Vector3(0, s, 0), OD[0])
		K.mark(cab, T, [Vector3(2.02, s * 1.080, 1.96), Vector3(1.92, s * 1.012, 2.33), Vector3(1.32, s * 1.012, 2.33), Vector3(1.32, s * 1.080, 1.96)], dn, Color8(38, 48, 52))
		bx(cab, 1.34, 1.50, s * 1.115 - 0.012, s * 1.115 + 0.012, 1.62, 1.66, CH, 0.0)
		bx(cab, 1.30, 2.02, s * 1.14 - 0.10, s * 1.14 + 0.10, 0.80, 0.86, CH, 0.01)
		B.rod(cab, T, Vector3(2.26, s * 1.10, 1.94), Vector3(2.36, s * 1.34, 2.06), 0.014, CH, 6)
		bx(cab, 2.33, 2.37, s * 1.36 - 0.07, s * 1.36 + 0.07, 1.94, 2.24, CH, 0.01)
	M.cyl(cab, T, Vector3(1.50, 0.0, 2.60), Z, 0.34, 0.035, 18, OD2, {"edge": false})      # roof hatch
	M.cyl(cab, T, Vector3(0.80, 0.86, 1.95), Z, 0.065, 0.85, 10, CH, {"edge": false})      # exhaust stack
	# load bed with drop sides and a tarpaulin over hoops
	var bed := M.part(S, 0)
	bx(bed, -3.40, 0.66, -1.22, 1.22, 0.96, 1.08, CH, 0.01)
	for s: float in [-1.0, 1.0]:
		bx(bed, -3.40, 0.66, s * 1.20 - 0.03, s * 1.20 + 0.03, 1.08, 1.66, OD, 0.01)
		for i in 5:
			bx(bed, -3.34 + 0.97 * i, -3.26 + 0.97 * i, s * 1.245 - 0.02, s * 1.245 + 0.02, 1.00, 1.68, OD2, 0.0)
	bx(bed, -3.46, -3.40, -1.22, 1.22, 1.08, 1.66, OD, 0.01)
	bx(bed, 0.62, 0.68, -1.22, 1.22, 1.08, 1.70, OD, 0.01)
	var tp := M.part(S, 0)
	var arc: Array = []
	for i in 9:
		var a := PI * i / 8.0
		arc.append(Vector2(-cos(a) * 1.17, 1.66 + (0.86 * pow(sin(a), 0.62))))
	for i in 8:
		var p0: Vector2 = arc[i]
		var p1: Vector2 = arc[i + 1]
		for j in 4:
			var x0 := -3.36 + 0.98 * j
			var x1 := x0 + 0.98
			var mx := (x0 + x1) * 0.5
			var dip := 0.988
			var q0 := Vector2(p0.x * dip, 1.66 + (p0.y - 1.66) * dip)
			var q1 := Vector2(p1.x * dip, 1.66 + (p1.y - 1.66) * dip)
			M.face(tp, T, [Vector3(x0, p0.x, p0.y), Vector3(x0, p1.x, p1.y), Vector3(mx, q1.x, q1.y), Vector3(mx, q0.x, q0.y)], Vector3(mx, 0, 1.2), OD2, {"edge": false})
			M.face(tp, T, [Vector3(mx, q0.x, q0.y), Vector3(mx, q1.x, q1.y), Vector3(x1, p1.x, p1.y), Vector3(x1, p0.x, p0.y)], Vector3(mx, 0, 1.2), OD2, {"edge": false})
	for j in 5:      # hoops showing through, and the rope along the hem
		for i in 8:
			M.dline(tp, T, Vector3(-3.36 + 0.98 * j, (arc[i] as Vector2).x * 1.004, (arc[i] as Vector2).y + 0.004), Vector3(-3.36 + 0.98 * j, (arc[i + 1] as Vector2).x * 1.004, (arc[i + 1] as Vector2).y + 0.004), OD2[1], Vector3(0, (arc[i] as Vector2).x + (arc[i + 1] as Vector2).x, 0.8))
	for s: float in [-1.0, 1.0]:
		for j in 16:
			var x := -3.30 + 0.245 * j
			M.dline(tp, T, Vector3(x, s * 1.236, 1.76), Vector3(x + 0.1, s * 1.236, 1.60), CH[4], Vector3(0, s, 0))
	for x: float in [-3.36, 0.56]:
		M.face(tp, T, arc.map(func(q): return Vector3(x, q.x, q.y)), Vector3(-1.4, 0, 1.8), OD2, {})
	R._move(S, n0, S.size(), body(c))
	# shade as if the truck stood level: its flat panels must not jump between shades while it bounces
	var lv := Basis(Z, PI) * body(c).basis.inverse()
	for i in range(n0, S.size()):
		for f: Dictionary in S[i].f:
			var n: Vector3 = lv * (f.n as Vector3)
			if is_same(S[i], tp) and absf(n.x) < 0.3:
				n = Vector3(0, n.y, n.z).normalized()      # the sagging bays of the tarpaulin share one shade
			f.n = n
	# wheels: each finds its own height
	for i in 6:
		var near := i >= 3
		var s := 1.0 if near else -1.0
		var hub := Vector3(float(c[0]) - float(AX[i % 3]), TY + s * WY, WR + maxf(0.0, float(c[5 + i])))
		tyre(S, hub, s, float(c[1]) + i * 0.4, clampf(float(c[5 + i]) * 0.25, 0.0, 0.05))

static func tyre(S: Array, hub: Vector3, s: float, a0: float, sq: float) -> void:
	var pt := M.part(S, 0)
	var ax := Vector3(0, s, 0)
	var hw := 0.20
	var o := {"edge": false}
	for q: Array in [[0.56, hw, 0.595, hw - 0.05], [0.595, hw - 0.05, 0.595, -hw + 0.05], [0.595, -hw + 0.05, 0.56, -hw], [0.56, hw, 0.36, hw], [0.36, -hw, 0.56, -hw]]:
		K.ring(pt, _t, hub, ax, q[0], q[1], q[2], q[3], TYRE, false, 26)
	K.ring(pt, _t, hub, ax, 0.36, hw, 0.32, hw - 0.09, OD, true, 20)
	K.ring(pt, _t, hub, ax, 0.32, hw - 0.09, 0.13, hw - 0.04, OD, false, 20)
	M.cyl(pt, _t, hub + ax * (hw - 0.02), ax, 0.13, 0.05, 12, OD2, o)
	K.ring(pt, _t, hub, -ax, 0.40, hw - 0.01, 0.0, hw - 0.01, CH, false, 16)
	var c := func(a: float, r: float, y: float) -> Vector3: return hub + Vector3(-cos(a) * r, y, -sin(a) * r)      # turns the way it drives (-x)
	for j in 8:      # wheel nuts and hand holes
		var a := a0 + TAU * j / 8.0
		B.disc(pt, _t, c.call(-a, 0.235, s * (hw - 0.055)), ax, 0.034 if j % 2 == 0 else 0.018, Color8(24, 25, 21) if j % 2 == 0 else Color8(150, 154, 140), 8)
	for j in 20:      # lugs
		var a := -(a0 + TAU * j / 20.0)
		for e: float in [-1.0, 1.0]:
			var b := a + (0.08 if e > 0.0 else -0.08)
			var u: Vector3 = c.call(b, 0.618, e * 0.02)
			var w: Vector3 = c.call(b + 0.10 * e, 0.606, e * (hw - 0.03))
			var g: Vector3 = (c.call(b + 1.5708, 0.035, 0.0) as Vector3) - hub
			g.y = 0.0
			var n: Vector3 = ((u + w) * 0.5 - hub)
			n.y = 0.0
			M.face(pt, _t, [u - g, u + g, w + g, w - g], hub, TYRE, o)
			M.face(pt, _t, [w - g, w + g, w + g - n.normalized() * 0.05, w - g - n.normalized() * 0.05], hub, TYRE, o)

# ================================================================ the robot
const SHOTS := [0.10, 0.18, 0.26, 0.52, 0.60, 0.68, 0.76, 0.96, 1.04, 1.12, 1.20, 1.28, 1.36]
const TRACER := [0, 3, 6, 7, 10, 12]
const LAMP := 0.72               # the headlamp goes
const T1 := 1.405                # tyre on the muzzle
static var gun: Array = []
static var debris: Array = []

static func kick(t: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		if t >= q:
			k += exp(-(t - q) / tau) * minf(1.0, 0.5 + (t - q) / 0.02)
	return k

static func mark_(t: float) -> Vector3:      # what it aims at: the near headlamp, then, too close to raise the gun that far, the tyre that is coming
	var X := body(car(t))
	return X * Vector3(3.40, -0.66, 1.16).lerp(Vector3(2.93, -0.95, 0.44), R.ss(0.77, 0.94, t))

static func firing(t: float) -> Dictionary:
	var p := Crawl.pose(2.995)
	var k := kick(t, 0.040)
	var slow := kick(t, 0.11)
	var at := mark_(t)
	# the gun turns about its magazines, the head goes with it
	var piv: Vector3 = (p.rp as Vector3) + Vector3(0.45, 0, -0.16)
	var m: Vector3 = (p.rp as Vector3) + Vector3(0.9, 0, 0)
	var yaw := clampf(atan2(at.y - m.y, at.x - m.x), -0.10, 0.10)
	var pit := clampf(atan2(at.z - m.z, at.x - m.x), 0.0, 0.20) + 0.004 * k + 0.006 * slow
	var Y := Basis(Z, yaw) * Basis(Vector3(0, 1, 0), -pit)
	p.rp = piv + Y * ((p.rp as Vector3) - piv)
	p.rd = Y * (p.rd as Vector3)
	p.ru = Y * (p.ru as Vector3)
	p.rp = (p.rp as Vector3) - (p.rd as Vector3) * 0.013 * k
	p.hB = Y * (p.hB as Basis)
	var want: Vector3 = p.rp + (p.rd as Vector3) * Crawl.EYE.x + (p.ru as Vector3) * Crawl.EYE.z
	p.hoff = (p.hoff as Vector3) + want - R.eye(p)
	p.lit = 0.95 - 0.35 * maxf(0.0, sin(t * 47.0) * sin(t * 13.0 + 1.0))
	(p.pins as Dictionary).erase("hand r")
	p["hide"] = ["shinl"]
	return p

## 1 while a wheel stands on x, 0 when none does; first: the first wheel has been there.
static func load_at(t: float, x: float) -> float:
	var c := car(t)
	var w := 0.0
	for n in 3:
		var d := absf(float(c[0]) - float(AX[n]) - x)
		w = maxf(w, 1.0 - R.ss(0.10, 0.52, d))
	return w

static func over(t: float, x: float) -> float:
	var u := float(car(t)[0]) - float(AX[0])
	return 1.0 - R.ss(x + 0.02, x + 0.50, u)

## A thin plate does not stay on its edge: as it slows down it tips over onto its nearer face.
static func lay_flat(run: Array, h: Vector3) -> void:
	var n := run.size()
	var stop := n - 1
	var last: Vector3 = (run[n - 1] as Transform3D).origin
	while stop > 0 and (run[stop - 1] as Transform3D).origin.distance_to(last) < 0.012:
		stop -= 1
	stop = mini(stop, n - 12)
	for i in range(maxi(0, stop - 4), n):
		var X: Transform3D = run[i]
		var b := X.basis.orthonormalized()
		var up := b.z if b.z.z >= 0.0 else -b.z
		var ax := up.cross(Z)
		if ax.length() > 0.001:
			var w := clampf((i - stop + 4) / 13.0, 0.0, 1.0)
			b = Basis(ax.normalized(), up.angle_to(Z) * w * w) * b
		var low := absf(b.x.z) * h.x + absf(b.y.z) * h.y + absf(b.z.z) * h.z
		run[i] = Transform3D(b, Vector3(X.origin.x, X.origin.y, maxf(low + 0.003, lerpf(X.origin.z, low + 0.003, clampf((i - stop + 4) / 13.0, 0.0, 1.0)))))

static func setup() -> void:
	if not gun.is_empty():
		return
	drive()
	var p := firing(T1)
	var G := Transform3D(Basis(p.rd, (p.ru as Vector3).cross(p.rd), p.ru), (p.rp as Vector3) + Basis(p.rd, (p.ru as Vector3).cross(p.rd), p.ru) * Blown.GC)
	gun = Blown.sim(G, Vector3(-4.2, 4.4, 1.2), Vector3(-3.0, 2.0, 11.0), Blown.gun_pts(), Vector3(0.45, 0.034, 0.10), LEN - T1 + 0.1, 0.22, 0.55)
	for i in 22:      # broken armour, thrown out from under the tyre on the free side
		var n := i % 3 if i < 18 else 0
		var x0 := [0.30, 0.0, -0.45][i % 3] as float
		var h := FX.hs(i, 1.0)
		var h2 := FX.hs(i, 5.0)
		var big := i < 5
		var sz := Vector3(0.075 + 0.04 * h, 0.055 + 0.03 * h2, 0.012) if big else Vector3(0.018 + 0.028 * h, 0.014 + 0.02 * h2, 0.008 + 0.006 * h)
		var side := 1.0 if i % 5 != 4 else -1.0
		var v := Vector3(-1.6 + 2.4 * h, side * (1.6 + 3.0 * h2) * (0.8 if big else 1.0), 0.8 + 1.7 * FX.hs(i, 8.0)) * (1.0 if n == 0 else 0.7)
		var run: Array = Wall.fly(Vector3(x0, 0.22 * side, 0.12), v, Vector3(h - 0.5, h2 - 0.5, 0.6) * 22.0, sz)
		lay_flat(run, sz)
		debris.append({"t": when(x0 + 0.10, n) - 0.02 + 0.03 * h, "h": sz, "run": run})

static func pose(t: float) -> Dictionary:
	setup()
	if t <= T1:
		return firing(t)
	var a := firing(T1)
	var p := a.duplicate(true)
	p.pins = {}
	p.erase("cl")
	p.erase("cr")
	# the gun is out of its hands
	var g := Blown.at(gun, t - T1)
	p.rd = g.basis.x
	p.ru = g.basis.z
	p.rp = g.origin - g.basis * Blown.GC
	var hd := over(t, 0.30)
	var ch := over(t, -0.02)
	var pe := over(t, -0.50)
	var lh := load_at(t, 0.28)
	var lc := load_at(t, -0.05)
	var lp := load_at(t, -0.55)
	var sh := R.ss(T1, T1 + 0.16, t)      # shoved back before the tyre climbs it
	p.pel = (a.pel as Vector3).lerp(Vector3(-0.47, 0.02, 0.128), maxf(sh * 0.7, pe)) + Vector3(-0.05 * sh, 0, 0)
	p.pB = (a.pB as Basis).slerp(Crawl.pr(0.02, 0.05, 0.10), maxf(ch, pe))
	p.cB = (a.cB as Basis).slerp(Crawl.pr(0.03, -0.10, -0.06), ch).slerp(Crawl.pr(0.30, -0.02, 0.04), 0.35 * sh * (1.0 - ch))
	# face down, turned to the free side, so the eye can still be seen going out
	var hb := Basis(Z, 0.85) * Basis(Vector3(0, 1, 0), 0.30) * Basis(Vector3(1, 0, 0), 0.30)
	p.hB = (a.hB as Basis).slerp(Basis(Z, 0.2) * Basis(Vector3(0, 1, 0), -0.35), 0.8 * sh * (1.0 - hd)).slerp(hb, hd)
	p.hoff = (a.hoff as Vector3).lerp(Vector3(0.03, 0.02, 0.02), sh)
	# arms thrown out, slapping the ground again with every wheel on the chest
	var f := R.frames(p)
	var j2 := lc * (1.0 - R.ss(0.0, 0.10, absf(t - when(-0.05, 0))))
	for q: Array in [["l", -1.0, Vector3(0.40, -0.66, 0.045)], ["r", 1.0, Vector3(0.62, 0.52, 0.045)]]:
		var k: String = q[0]
		var from: Dictionary = R.grip(a, a[k + "h"], k)
		var s: Vector3 = f["shoulder_" + k]
		var to: Vector3 = q[2]
		var w := R.ss(T1 + 0.01, T1 + 0.20, t)
		var bob := 0.0
		for n in range(1, 3):
			bob += 0.09 * sin(PI * clampf((t - when(0.05, n) + 0.03) / 0.17, 0.0, 1.0))
		var h := (from.p as Vector3).lerp(to, w) + Vector3(0, float(q[1]) * 0.10 * sin(PI * w), 0.10 * sin(PI * w) + bob)
		h = s + (h - s).limit_length(0.590)
		p[k + "h"] = {"p": h, "x": (from.x as Vector3).slerp(Vector3(0.75, float(q[1]) * 0.62, -0.05).normalized(), w), "z": (from.z as Vector3).slerp(Vector3(0.05, 0.05, 1).normalized(), w) if (from.z as Vector3).length() > 0.0 else Z, "curl": lerpf(float(from.get("curl", 0.8)), 0.25, w)}
		p["pole" + k] = (a["pole" + k] as Vector3).normalized().lerp(Vector3(-0.35, float(q[1]), 0.12), w)
	# legs: slack, they jump when the hips are pressed
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var up := 0.0
		for n in 3:
			up += (0.16 if n == 0 else 0.08) * sin(PI * clampf((t - when(-0.45, n) + 0.05) / 0.20, 0.0, 1.0))
		var hp: Vector3 = f["hip_" + k]
		var ank: Vector3 = (a["f" + k] as Vector3) + (a["f" + k + "B"] as Basis).z * B.ANK
		var rel := ank - (R.frames(a)["hip_" + k] as Vector3)
		rel = (rel + Vector3(0, s * 0.10 * pe, up)).normalized() * rel.length()
		var an := hp + rel
		an.z = maxf(an.z, 0.07)
		p["f" + k] = an - (p["f" + k + "B"] as Basis).z * B.ANK
	# pressed: everything is squeezed towards the ground, most while the wheel stands on it
	var X := {}
	for q: Array in [["head", hd, lh, 0.60, 0.11], ["chest", ch, lc, 0.60, 0.09], ["belly", maxf(ch, pe), lc, 0.62, 0.08], ["pelvis", pe, lp, 0.64, 0.08], ["arml", ch, lc, 0.80, 0.06], ["armr", ch, lc, 0.80, 0.06], ["legl", pe, lp, 0.74, 0.05], ["legr", pe, lp, 0.74, 0.05]]:
		var z := lerpf(1.0, float(q[3]) - float(q[4]) * float(q[2]), q[1])
		X[q[0]] = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1.0 + 0.10 * (1.0 - z) / 0.4, 0), Vector3(0, 0, z)), Vector3.ZERO)
	X["shinr"] = X["legr"]
	p["xf"] = X
	# the eye: a hard flicker, a dull glow, gone
	var e := t - when(0.30, 0)
	p.lit = R.curve([[0.0, 0.9], [0.05, 0.0], [0.12, 0.75], [0.17, 0.15], [0.30, 0.65], [0.62, 0.60], [0.66, 0.10], [0.74, 0.55], [1.25, 0.42], [2.05, 0.0]], maxf(0.0, e))
	return p

# ================================================================ ground, truck, bits
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var pt := M.part(S, 0)
	var c := car(t)
	# tyre tracks behind it (it comes from +x)
	for s: float in [-1.0, 1.0]:
		var x := float(c[0]) - float(AX[0])
		var y := TY + s * WY
		var i := 0
		while x + i * 0.5 < 12.0:
			var u := x + i * 0.5
			i += 1
			if u < -11.0:
				continue
			M.dpoly(pt, T, [Vector3(u, y - 0.17, 0.004), Vector3(u + 0.5, y - 0.17, 0.004), Vector3(u + 0.5, y + 0.17, 0.004), Vector3(u, y + 0.17, 0.004)], Color(0.20, 0.19, 0.14, 0.30), Z)
	# oil: a pool that creeps out, and prints of it carried on by the wheels
	var d := t - when(-0.05, 0)
	if d > 0.0:
		var g := 1.0 - exp(-d / 0.9)
		for q: Array in [[Vector2(-0.10, 0.10), 0.52, 3.0], [Vector2(-0.52, -0.10), 0.36, 7.0], [Vector2(0.32, 0.06), 0.24, 11.0]]:
			var P: Array = []
			for i in 18:
				var a := TAU * i / 18.0
				var r: float = float(q[1]) * g * (0.78 + 0.22 * sin(a * 3.0 + float(q[2])) + 0.12 * sin(a * 5.0 + float(q[2]) * 2.0))
				P.append(Vector3((q[0] as Vector2).x + cos(a) * r * 1.25, (q[0] as Vector2).y + sin(a) * r, 0.006))
			M.dpoly(pt, T, P, Color(0.045, 0.045, 0.055, 0.80), Z)
		for i in 9:
			var x := -1.55 - 0.42 * i
			if float(c[0]) - float(AX[0]) < x:
				for e: float in [-0.09, 0.08]:
					M.dpoly(pt, T, [Vector3(x, e - 0.05, 0.006), Vector3(x + 0.13, e - 0.05, 0.006), Vector3(x + 0.16, e + 0.05, 0.006), Vector3(x + 0.03, e + 0.05, 0.006)], Color(0.05, 0.05, 0.06, 0.62 * (1.0 - i / 9.0)), Z)
	if float(c[0]) > -13.0 and float(c[0]) < 15.0:
		truck(S, T, t)
	for q: Dictionary in debris:
		var a := t - float(q.t)
		if a < 0.0:
			continue
		var run: Array = q.run
		var f := minf(a * 60.0, run.size() - 1.001)
		var X: Transform3D = (run[int(f)] as Transform3D).interpolate_with(run[int(f) + 1], f - int(f))
		var n := S.size()
		M.box(M.part(S, 0), T, Vector3.ZERO, q.h, B.PL, (q.h as Vector3) * 0.25)
		R._move(S, n, S.size(), X)

# ================================================================ fire, sparks, dust
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var pt := M.part(S, 8)
	R.shots(S, T, t, 0.0, SHOTS, [], func(t0): return R.rifle_muzzle(pose(t0)))
	for i in SHOTS.size():
		var t0: float = SHOTS[i]
		var d := t - t0
		if d < 0.0 or d > 0.6:
			continue
		var m: Dictionary = R.rifle_muzzle(pose(t0))
		var hit := mark_(t0)
		var L := (m.p as Vector3).distance_to(hit)
		var x: Vector3 = (m.x as Vector3).normalized()
		if TRACER.has(i) and 0.12 + VT * d < L:
			R.streak(pt, T, (m.p as Vector3) + x * (0.12 + VT * d), (m.p as Vector3) + x * minf(L, 1.7 + VT * d), 0.012)
		var u := d - L / VT      # they strike the nose and skip off
		if u > 0.0:
			var tyre_hit := i >= 7
			var q := mark_(t0 + L / VT) + Vector3(-0.04, 0.10 * (FX.hs(i, 2.0) - 0.5), 0.12 * (FX.hs(i, 4.0) - 0.5))
			if u < 0.05:
				R.puff(pt, q, 0.07 if tyre_hit else 0.13, Color(1.0, 0.74, 0.34, 0.45))
				R.puff(pt, q, 0.035 if tyre_hit else 0.055, Color(1.0, 0.97, 0.85, 0.85))
			if tyre_hit and u < 0.35:      # rubber torn off
				R.puff(pt, q + Vector3(-0.25 * u, 0.5 * u, 0.3 * u), 0.05 + 0.30 * u, Color(0.16, 0.16, 0.15, 0.45 * (1.0 - u / 0.35)))
			R.sparks(S, T, q, u, 3 if tyre_hit else 7, 3.0 if tyre_hit else 5.0, Vector3(-0.5, 0.6, 0.5) if tyre_hit else Vector3(0.4, 0.2, 0.7), 0.30, i + 3)
	# the headlamp bursts
	var ld := t - LAMP
	if ld > 0.0 and ld < 0.6:
		R.sparks(S, T, body(car(LAMP)) * Vector3(3.46, -0.66, 1.16), ld, 14, 3.4, Vector3(0.5, 0.1, 0.4), 0.5, 21)
	# steel on steel under the tyres
	for n in 3:
		for q: Array in [[0.38, 9, 2.6], [0.10, 14, 3.4], [-0.25, 12, 3.0], [-0.60, 9, 2.4]]:
			var d := t - when(float(q[0]) + 0.12, n)
			R.sparks(S, T, Vector3(q[0], 0.24, 0.12), d, int(q[1]) - n * 3, q[2], Vector3(0.25, 1.0, 0.35), 0.40, n * 9 + int(q[1]))
	for q: Array in [[2.55, 5], [2.86, 6], [3.20, 4]]:      # shorts in the wreck
		R.sparks(S, T, Vector3(-0.15, 0.12, 0.20), t - float(q[0]), q[1], 1.5, Vector3(0.1, 0.5, 0.9), 0.28, q[1])
	# oil that spurts from the chest as it is pressed
	for n in 2:
		var d := t - when(0.0, n)
		if d > 0.0 and d < 0.5:
			for j in 7:
				var h := FX.hs(j, 3.0 + n)
				var v := Vector3(-0.8 + 1.6 * h, 0.9 + 1.6 * FX.hs(j, 7.0 + n), 0.7 + 1.1 * h)
				var p := Vector3(-0.05, 0.22, 0.10) + v * d - Z * 4.905 * d * d
				if p.z > 0.01:
					M.cyl(pt, T, p, v - Z * 9.8 * d, 0.012, 0.028, 5, R.flat(Color8(22, 21, 24)), {"edge": false})
	# dust off the tyres
	var i := int(maxf(0.0, t - 0.9) / 0.05)
	while i * 0.05 < t:
		var u := i * 0.05
		var a := t - u
		i += 1
		if a > 0.9:
			continue
		var c := car(u)
		for s: float in [-1.0, 1.0]:
			var h := FX.hs(i, 4.0 + s)
			var x := float(c[0]) - float(AX[2]) + 0.45
			R.puff(pt, Vector3(x + 0.35 * a, TY + s * (WY + 0.12 * (h - 0.4) + 0.25 * a), 0.10 + 0.55 * a * (0.4 + h)), 0.16 + 0.46 * sqrt(a), Color(0.63, 0.60, 0.49, 0.15 * pow(1.0 - a / 0.9, 1.3)))
	if t > 2.75:
		R.smoke(S, Vector3(-0.10, 0.02, 0.18), t, 0.05, 5.0, Color(0.30, 0.30, 0.32, 0.20), 0.45, 2.75)
