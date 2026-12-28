extends RefCounted
## LIFELINE, the Blackline recovery vehicle, second design: low wide armoured body, six wheels in armoured pods, each with its own arm, spring, hub motor and
## steering. Two huge arms stand on the shoulders and lie folded over the back like a scorpion's tail. Work bay under a low sliding cover. Tail doors swing
## out as shield walls, a gun hides in the hood, a clearing blade in front.
## Entry: lifeline(S, T, a). Metres: x forward, y right, z up. Paint and small parts come from the approved mastodon.gd.
## Keys: g [6] ground height under each wheel (L1, L2, L3, R1, R2, R3; 1 = front), st [6] steering angle of each wheel, lost = wheel index torn off (-1),
##       dark 0..1 lights out, roofless = the cover is gone, spin (wheel roll), heave, pitch (nose up), roll, cover 0..1, ramp 0..1, arms [left, right] = {} stowed or {"x": carriage, "to": wrist point, "dir": tool direction, "ax": jaw axis, "r": grip},
##       fill 0..1 parts bin, pickers [bool, bool] on their docks, light bool, cut {"near": -1 | 1}, walls 0..1 tail shields, gun 0..1, gyaw
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("mastodon.gd")
const K = preload("veh_kit.gd")
const B = preload("blackline_model.gd")
const V = preload("transport.gd")
const N = preload("nightline.gd")

const WR := 0.70
const WY := 1.86
const WX := [2.35, 0.0, -2.35]
const ARM := 0.75          # swing arm
const KP := 0.90           # steering head above the hub
const PZ := 1.42           # arm pivots on the body (middle of the pair)
const PY := 1.22           # plane of the arms and springs
const FLOOR := 0.84
const XT := -3.24          # ramp hinge
const RL := 1.24
const FW := 0.90           # wall between bay and nose
const IW := 0.90           # inner wall, low; 1.02 above the shoulder
const TOP := 1.76
const DZ := 0.24            # the bay parts below are written for a higher floor and drawn this much lower
const RAILY := 0.94
const BX0 := -3.12         # bunks
const BX1 := -0.98
const BUNK := [1.00, 1.56]
const OUT := 0.56          # paint: darker than the first design
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)
const L1 := 2.10
const L2 := 2.15
const AX := -1.00          # shoulder of the big arms
const AY := 1.30
const AZ := 2.06

# half sections: keel, low, shoulder, flare, top as (y, z)
const ST := [
	[-3.26, [0.74, 0.36, 0.97, 0.56, 0.97, 1.34, 1.05, 1.41, 1.05, 1.76]],
	[0.95, [0.74, 0.36, 0.97, 0.56, 0.97, 1.34, 1.05, 1.41, 1.05, 1.76]],
	[2.25, [0.74, 0.38, 0.93, 0.58, 0.93, 1.24, 0.98, 1.32, 0.92, 1.66]],
	[2.95, [0.66, 0.46, 0.84, 0.62, 0.84, 1.06, 0.87, 1.13, 0.77, 1.36]],
	[3.42, [0.50, 0.60, 0.68, 0.70, 0.68, 0.92, 0.71, 0.97, 0.62, 1.13]],
]

static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))
static func rolled(a: Dictionary, i: int) -> float:      # spin: one angle for all wheels, or a list of six
	var v = a.get("spin", 0.0)
	return float(v[i]) if v is Array else float(v)
static func flat(T: Dictionary) -> Dictionary:      # upright world frame: points come from M.wm()
	return M.pose(T.o, 0.0)
static func body(T: Dictionary, a: Dictionary) -> Dictionary:
	var c := Vector3(0, 0, 1.0)
	return M.sub(M.sub(T, c + Vector3(0, 0, f(a, "heave")), 0.0, f(a, "pitch"), f(a, "roll")), -c)

static func bayf(T: Dictionary, a: Dictionary) -> Dictionary:
	return M.sub(body(T, a), Vector3(0, 0, -DZ))

static func sv(x: float, j: int) -> Vector2:
	for i in ST.size() - 1:
		if x <= float(ST[i + 1][0]) or i == ST.size() - 2:
			var t := clampf((x - float(ST[i][0])) / (float(ST[i + 1][0]) - float(ST[i][0])), 0.0, 1.0)
			var p: Array = ST[i][1]
			var q: Array = ST[i + 1][1]
			return Vector2(lerpf(p[j * 2], q[j * 2], t), lerpf(p[j * 2 + 1], q[j * 2 + 1], t))
	return Vector2.ZERO
## Point on side strip j (0 keel bevel, 1 lower side, 2 shoulder, 3 upper side), u 0..1 up the strip, e metres proud.
static func hp(s: float, x: float, j: int, u: float, e := 0.0) -> Vector3:
	var a := sv(x, j)
	var b := sv(x, j + 1)
	var p := a.lerp(b, u)
	var n := Vector2(b.y - a.y, a.x - b.x).normalized()
	return Vector3(x, s * (p.x + n.x * e), p.y + n.y * e)
static func roof(x: float, y: float, e := 0.0) -> Vector3:
	return Vector3(x, y, sv(x, 4).y + e)
static func pl(S, T, s: float, x0: float, x1: float, j: int, u0: float, u1: float, th: float, col: Color, sk := 0.0) -> Dictionary:
	return C.plate(S, T, [hp(s, x0, j, u0, th), hp(s, x1, j, u0, th), hp(s, x1 + sk, j, u1, th), hp(s, x0 + sk, j, u1, th)], th, col, true, Vector3(0, s, 0.2 if j != 0 else -0.4), true, 0.45, 1 if j == 1 else 0)
static func mk(pt, T, s: float, x0: float, x1: float, j: int, u0: float, u1: float, col: Color, e: float, sk := 0.0, team := false) -> void:
	M.dpoly(pt, T, [hp(s, x0, j, u0, e), hp(s, x1, j, u0, e), hp(s, x1 + sk, j, u1, e), hp(s, x0 + sk, j, u1, e)], col, Vector3(0, s, 0), team)
static func stencil(pt, T, s: float, x0: float, x1: float, j: int, u: float, h: float, rows: int, e: float) -> void:
	for r in rows:
		var x := x0
		while x < x1:
			var w := C.rng.randf_range(0.02, 0.06)
			if C.rng.randf() < 0.85:
				mk(pt, T, s, x, minf(x + w, x1), j, u - r * h * 1.7, u - r * h * 1.7 + h, Color8(88, 92, 100), e)
			x += w + 0.018
static func ybx(pt, T, x0: float, x1: float, s: float, y0: float, y1: float, z0: float, z1: float, col: Color, bev := Vector3.ZERO) -> void:
	L.bx(pt, T, x0, x1, minf(s * y0, s * y1), maxf(s * y0, s * y1), z0, z1, C.rp(col), bev)

# ---------------------------------------------------------------- vehicle
static var seq: Array = []      # scratch seed of every section on the closed vehicle: worn paint stays put while things move
static var seq_fill := -9.0
static var rec := false
static func at(i: int) -> void:
	if rec:
		seq.append(C.rng.state)
	else:
		C.rng.state = seq[i]

static func lifeline(S: Array, T: Dictionary, a := {}) -> void:
	if not rec and seq_fill != f(a, "fill"):
		seq_fill = f(a, "fill")
		seq = []
		rec = true
		lifeline([], T, {"fill": seq_fill})
		rec = false
	C.rng.seed = 43
	B.lit = 1.0 - f(a, "dark")      # a dead robot drawn before must not switch the vehicle's own lights off
	C.redl = 1.0 - f(a, "dark")
	C.lamp = C.redl
	C.shade = OUT
	var cut: Dictionary = a.get("cut", {})
	var near := float(cut.get("near", 0.0))
	var Bd := body(T, a)
	for i in 6:
		at(i)
		var s := -1.0 if i < 3 else 1.0
		if s == near and i % 3 > 0:
			continue
		_corner(S, T, Bd, i, a)
	at(6)
	_under(S, Bd, near)
	at(7)
	_bay(S, bayf(T, a), a, near)
	at(8)
	_hull(S, Bd, near)
	for s: float in [-1.0, 1.0]:
		at(9 if s < 0.0 else 11)
		_side_front(S, Bd, s)
		at(10 if s < 0.0 else 12)
		if s != near:
			_side_rear(S, Bd, s, a)
	at(13)
	_nose(S, Bd)
	_jaw(S, Bd)
	at(14)
	_gun(S, Bd, a)
	at(15)
	_pods(S, Bd, a)
	_ramp(S, T, bayf(T, a), f(a, "ramp"))
	at(16)
	_walls(S, Bd, f(a, "walls"))
	at(17)
	if near == 0.0 and not a.get("roofless", false):
		_cover(S, Bd, f(a, "cover"))
	var ar: Array = a.get("arms", [{}, {}])
	for i in 2:
		at(18 + i)
		var s := -1.0 if i == 0 else 1.0
		if s != near:
			_lift(S, T, Bd, s, ar[i])

## One wheel station: two parallel swing arms on the body, spring to a tower above, steering head, fork leg, hub motor, tyre and its own mudguard.
static func _corner(S, T, Bd, i: int, a: Dictionary) -> void:
	var s := -1.0 if i < 3 else 1.0
	var x: float = WX[i % 3]
	var d := -1.0 if i % 3 == 0 else 1.0            # pivot lies behind the front wheel, ahead of the other two
	var g: float = (a.get("g", [0, 0, 0, 0, 0, 0]) as Array)[i]
	var st: float = (a.get("st", [0, 0, 0, 0, 0, 0]) as Array)[i]
	var lost := int(a.get("lost", -1)) == i
	var I := flat(T)
	var pb := Vector3(x + 0.74 * d, s * PY, PZ)
	var P := M.wm(Bd, pb)
	var W0 := M.wm(T, Vector3(x, s * WY, 0))
	var kz := (WR + g + KP - 0.03) if not lost else (WR + 0.40 + KP)
	var v := clampf(kz - P.z, -ARM * 0.8, ARM * 0.8)
	var fw := (M.wm(T, XU) - M.wm(T, Vector3.ZERO)).normalized()
	var out := (M.wm(T, Vector3(0, s, 0)) - M.wm(T, Vector3.ZERO)).normalized()
	var u := (-fw * d * sqrt(ARM * ARM - v * v) + ZU * v) / ARM
	var E := P + u * ARM      # elbow
	var H := Vector3(W0.x, W0.y, 0) + fw * ((E - W0).dot(fw)) + ZU * E.z      # steering head, straight above the tyre
	if absf(v) > 0.4 or i == 3:
		print("INFO wheel %d: arm %.0f deg, moved %.2f m" % [i, rad_to_deg(asin(v / ARM)), g])
	var p := M.part(S, 1)
	ybx(p, Bd, pb.x - 0.20, pb.x + 0.20, s, 1.00, 1.11, PZ - 0.24, PZ + 0.24, C.CREAM, Vector3(0.03, 0.01, 0.04))
	# armoured swing arm: one thick box that runs through its pivot and presses the spring with its short end
	var n := (ZU - u * u.z).normalized()
	slab(p, I, P, u, n, out, [[-0.36, 0.06], [-0.10, 0.15], [0.30, 0.16], [ARM + 0.12, 0.10], [ARM + 0.12, -0.10], [0.30, -0.13], [-0.10, -0.15], [-0.36, -0.06]], -0.095, 0.095, C.CREAM)
	slab(p, I, P, u, n, out, [[0.14, 0.12], [0.62, 0.075], [0.62, -0.06], [0.14, -0.10]], 0.095, 0.130, C.TAN)
	for q: Array in [[P, 0.150, 0.15], [E, 0.105, 0.13]]:
		L.rod(p, I, q[0] - out * q[2] * 0.8, q[0] + out * q[2], q[1], C.rp(C.PODD), 18)
		C.disc(p, I, q[0] + out * (q[2] + 0.003), out, q[1] * 0.60, C.BLK, 14)
		C.disc(p, I, q[0] + out * (q[2] + 0.006), out, q[1] * 0.30, Color8(66, 70, 77), 10)
	# coil spring under the short end
	var up := P - u * 0.27 - n * 0.09
	var lb := Vector3(pb.x + 0.24 * d, s * PY, 0.74)
	_coil(S, I, M.wm(Bd, lb), up)
	var t := M.part(S, 1)
	ybx(t, Bd, lb.x - 0.13, lb.x + 0.13, s, 0.96, 1.35, 0.64, 0.74, C.CREAM, Vector3(0.02, 0.02, 0.02))
	# beam out over the tyre and the steering head
	var h := M.part(S, 1)
	L.beam(h, I, E + out * 0.04, H, 0.26, 0.17, C.rp(C.TAN.lightened(0.05)))
	L.rod(h, I, H - ZU * 0.05, H + ZU * 0.13, 0.190, C.rp(C.PODD), 18)
	L.rod(h, I, H + ZU * 0.13, H + ZU * 0.17, 0.150, C.rp(C.DARK), 18)
	C.disc(h, I, H + ZU * 0.172, ZU, 0.080, Color8(56, 59, 65), 14)
	for k in 8:
		C.bolt(h, I, H + ZU * 0.130 + Vector3(cos(k * TAU / 8), sin(k * TAU / 8), 0) * 0.170, ZU, 0.013)
	C.hose(h, I, [M.wm(Bd, Vector3(pb.x - 0.05 * d, s * 1.06, PZ + 0.22)), P.lerp(E, 0.45) + ZU * 0.26, E + ZU * 0.20 + out * 0.10, H + ZU * 0.10 - out * 0.17], 0.022, C.BLK, 5)
	if lost:
		for k in 6:      # torn stub
			var r := C.rng.randf_range(-0.12, 0.12)
			L.rod(h, I, H + fw * r - ZU * 0.04, H + fw * r * 1.6 - ZU * C.rng.randf_range(0.14, 0.30) + out * C.rng.randf_range(-0.08, 0.08), 0.024, C.rp(C.STEEL.darkened(0.3)), 5)
		return
	# everything below the head turns with the wheel
	var hub := H - ZU * KP
	var W := M.sub(I, hub, atan2(fw.y, fw.x) + st)
	var n0: int = S.size()
	V.draw_wheel(S, W, s, 0.13 + i * 0.21 + rolled(a, i))
	var ax := (M.wm(W, Vector3(0, 1, 0)) - hub).normalized()
	_grow(S, n0, S.size(), hub, ax, 1.11, 1.30)
	for k in range(n0, S.size()):      # no red on the wheels
		for dd in S[k].dec:
			if dd.k == "poly" and dd.col.r > 0.5 and dd.col.g < 0.3:
				dd.col = Color8(40, 42, 47)
	var w := M.part(S, 2)
	C.disc(w, W, Vector3(0, s * 0.282, 0), Vector3(0, s, 0), 0.050, Color8(56, 59, 65), 12)
	# back of the wheel: the borrowed wheel has only an outside, and a steered wheel shows both
	var bk := M.part(S, 1)
	var iy := Vector3(0, -s, 0)
	L.rod(bk, W, iy * 0.06, iy * 0.235, 0.645, C.rp(Color8(30, 29, 32)), 32)
	C.disc(bk, W, iy * 0.237, iy, 0.600, Color8(38, 37, 41), 32)
	C.disc(bk, W, iy * 0.239, iy, 0.455, Color8(74, 80, 90), 32)
	C.disc(bk, W, iy * 0.241, iy, 0.425, Color8(24, 26, 30), 32)
	for k in 10:
		var c0 := cos(k * TAU / 10.0 + rolled(a, i))
		var s0 := -sin(k * TAU / 10.0 + rolled(a, i))
		L.beam(bk, W, iy * 0.240 + Vector3(c0, 0, s0) * 0.17, iy * 0.240 + Vector3(c0, 0, s0) * 0.43, 0.035, 0.03, C.rp(C.PODD))
	L.beam(w, W, Vector3(0, -s * 0.02, KP - 0.07), Vector3(0, -s * 0.36, KP - 0.09), 0.24, 0.07, C.rp(C.BROWN))
	L.beam(w, W, Vector3(0, -s * 0.36, KP - 0.06), Vector3(0, -s * 0.36, -0.12), 0.08, 0.22, C.rp(C.PODD))
	L.rod(w, W, Vector3(0, -s * 0.40, 0), Vector3(0, -s * 0.20, 0), 0.19, C.rp(C.CREAM), 18)
	# armoured pod: thick facets over the tyre, a cheek plate on the outside, slots like the Mastodon's
	var y0 := minf(-s * 0.25, s * 0.34)
	var y1 := maxf(-s * 0.25, s * 0.34)
	var dg := [12.0, 42.0, 72.0, 108.0, 138.0, 168.0]
	C.arc(w, W, dg, 0.755, 0.835, y0, y1, C.CREAM, C.DARK)
	C.arc(w, W, dg, 0.520, 0.850, minf(s * 0.325, s * 0.365), maxf(s * 0.325, s * 0.365), C.TAN, C.DARK)
	for k in dg.size() - 1:
		var m: float = (dg[k] + dg[k + 1]) * 0.5
		var o := C.pol(m, 0.808, 0.0)      # middle of the facet
		var nr := o.normalized()
		var tg := nr.cross(Vector3(0, 1, 0)).normalized()
		for e: float in [-0.10, 0.17]:
			var c := o + nr * 0.004 + Vector3(0, s * e, 0)
			M.dpoly(w, W, [c - tg * 0.030 + Vector3(0, -0.055, 0), c + tg * 0.030 + Vector3(0, -0.055, 0), c + tg * 0.030 + Vector3(0, 0.055, 0), c - tg * 0.030 + Vector3(0, 0.055, 0)], C.BLK, nr)
		C.wear(w, W, C.pol(dg[k] + 2.0, 0.848, s * 0.366), C.pol(dg[k + 1] - 2.0, 0.848, s * 0.366), Vector3(0, s, 0), -nr, 0.05, 0.9)
		for e: float in [-9.0, 9.0]:
			C.bolt(w, W, C.pol(m + e, 0.775, s * 0.366), Vector3(0, s, 0), 0.014)
		if k == 1 or k == 3:
			for e: float in [-4.0, 4.0]:
				M.dpoly(w, W, [C.pol(m + e - 1.6, 0.58, s * 0.368), C.pol(m + e + 1.6, 0.58, s * 0.368), C.pol(m + e + 1.6, 0.71, s * 0.368), C.pol(m + e - 1.6, 0.71, s * 0.368)], C.BLK, Vector3(0, s, 0))
	if absf(st) > 0.3:
		var inner := 9.0
		for k in range(n0, S.size()):
			for fc in S[k].f:
				for q: Vector3 in fc.w:
					inner = minf(inner, absf(q.y))
		print("INFO wheel %d turned %.0f deg: innermost point %.2f m from the middle, body side 0.97 to 1.00" % [i, rad_to_deg(st), inner])

## Flat-sided block: outline prof as [along u, along n] from point a, reaching from y0 to y1 along side.
static func slab(p, I, a: Vector3, u: Vector3, n: Vector3, side: Vector3, prof: Array, y0: float, y1: float, col: Color) -> Array:
	var q: Array = []
	for v: Array in prof:
		q.append(a + u * v[0] + n * v[1] + side * y1)
	M.prism(p, I, q, side * (y0 - y1), C.rp(col))
	return q
static func _grow(S, a: int, b: int, o: Vector3, ax: Vector3, k: float, kw: float) -> void:      # bigger and wider wheel
	var m := Basis(XU * k + ax * ax.x * (kw - k), Vector3(0, k, 0) + ax * ax.y * (kw - k), ZU * k + ax * ax.z * (kw - k))
	var X := Transform3D(m, o - m * o)
	for i in range(a, b):
		var pt: Dictionary = S[i]
		pt.sum = m * (pt.sum as Vector3) + X.origin * float(pt.n)
		for fc in pt.f:
			fc.w = X * (fc.w as PackedVector3Array)
			fc.n = (m * (fc.n as Vector3)).normalized() * (fc.n as Vector3).length()
			fc.c = X * (fc.c as Vector3)
		for d in pt.dec:
			for q in ["a", "b"]:
				if d.has(q):
					d[q] = X * (d[q] as Vector3)
			if d.has("w"):
				d.w = X * (d.w as PackedVector3Array)

## Damper with a real wound spring round it.
static func _coil(S, I, a: Vector3, b: Vector3) -> void:
	var p := M.part(S, 1)
	var d := (b - a).normalized()
	var u := d.cross(Vector3(0, 1, 0)).normalized()
	var v := d.cross(u)
	var m := a.lerp(b, 0.52)
	L.rod(p, I, a, m, 0.050, C.rp(C.DARK), 10)
	L.rod(p, I, m, b, 0.028, C.rp(C.STEEL.lightened(0.2)), 8)
	L.rod(p, I, a + d * 0.02, a + d * 0.05, 0.112, C.rp(C.CREAM), 14)
	var q := M.part(S, 1)
	var a1 := a + d * 0.06
	var b1 := b - d * 0.08
	var n := 60
	var o := a1 + u * 0.092
	for i in n:
		var t := (i + 1.0) / n
		var g := t * TAU * 5.0
		var e := a1.lerp(b1, t) + (u * cos(g) + v * sin(g)) * 0.092
		L.rod(q, I, o, e, 0.0165, C.rp(C.STEEL.lightened(0.12)), 5)
		o = e

static func _under(S, T, near: float) -> void:
	var p := M.part(S, 0)
	L.bx(p, T, XT + 0.02, 2.80, -0.72, 0.72, 0.30, 0.42, C.rp(C.DARK), Vector3(0.10, 0.08, 0.0))
	for i in 7:
		L.bx(p, T, -2.85 + i * 0.85, -2.77 + i * 0.85, -0.74, 0.74, 0.285, 0.42, C.rp(C.BROWN))
	if near != 0.0:
		var c := C.rp(C.SECT)
		L.bx(p, T, XT, FW, minf(near * 0.74, near * 0.96), maxf(near * 0.74, near * 0.96), 0.42, 0.62, C.rp(C.TAN))
		M.dpoly(p, T, [Vector3(XT, near * 0.74, 0.624), Vector3(FW, near * 0.74, 0.624), Vector3(FW, near * 0.96, 0.624), Vector3(XT, near * 0.96, 0.624)], C.SECT, ZU)
		M.prism(p, T, [Vector3(FW - 0.02, near * 0.90, 0.60), Vector3(FW - 0.02, near * 0.98, 0.60), Vector3(FW - 0.02, near * 0.98, 1.34), Vector3(FW - 0.02, near * 1.06, 1.41), Vector3(FW - 0.02, near * 1.06, 1.76), Vector3(FW - 0.02, near * 0.99, 1.76), Vector3(FW - 0.02, near * 0.99, 1.43), Vector3(FW - 0.02, near * 0.90, 1.36)], Vector3(0.08, 0, 0), c)

static func _hull(S, T, near: float) -> void:
	var pt := M.part(S, 1)
	var secs: Array = []
	var skip: Array = []
	for i in ST.size():
		var p: Array = ST[i][1]
		var v := PackedVector2Array([Vector2(-p[0], p[1])])
		for j in 5:
			v.append(Vector2(p[j * 2], p[j * 2 + 1]))
		for j in [4, 3, 2, 1]:
			v.append(Vector2(-p[j * 2], p[j * 2 + 1]))
		secs.append([ST[i][0], v])
	skip.append([0, 5])      # the bay is open on top
	if near != 0.0:
		for k in ([1, 2, 3, 4] if near > 0.0 else [6, 7, 8, 9]):
			skip.append([0, k])
	M.loft(pt, T, secs, C.rp(C.TAN), {"edge": false, "skip": skip, "cap0": false})

# ---------------------------------------------------------------- outside
static func _side_rear(S, T, s: float, a: Dictionary) -> void:
	for v: Array in [[-3.22, -2.62], [-2.58, -1.84], [-1.80, -1.30], [-1.27, -0.62], [-0.58, 0.16], [0.20, 0.92]]:
		pl(S, T, s, v[0], v[1], 1, 0.03, 0.97, 0.035, C.TAN.lightened(0.03))
	pl(S, T, s, -3.22, 0.92, 0, 0.05, 0.95, 0.02, C.DARK)
	pl(S, T, s, -3.22, -1.50, 2, 0.05, 0.95, 0.02, C.CREAM)
	pl(S, T, s, -1.46, 0.92, 2, 0.05, 0.95, 0.02, C.CREAM)
	var win := s > 0.0
	for v: Array in ([[-3.22, -1.86], [0.50, 0.92]] if win else [[-3.22, -1.86], [-0.66, 0.08], [0.12, 0.92]]):
		var p := pl(S, T, s, v[0], v[1], 3, 0.05, 0.95, 0.035, C.CREAM)
		if v[0] < -3.0:
			mk(p, T, s, -3.12, -2.96, 3, 0.12, 0.88, Color8(60, 64, 70), 0.040, 0.14)
			mk(p, T, s, -2.20, -2.02, 3, 0.34, 0.66, Color.WHITE, 0.040, 0.0, true)
		elif not win and v[0] < 0.0:
			stencil(p, T, s, -0.56, -0.06, 3, 0.62, 0.11, 3, 0.040)
	var q := M.part(S, 2)
	if win:
		_window(S, T, s, f(a, "fill", 0.0))
	ybx(q, T, -3.24, FW, s, 1.00, 1.095, TOP - 0.03, TOP + 0.02, C.PODD)      # wall top the cover slides on
	# smoke tubes at the rear corner
	var c := Vector3(-3.08, s * 1.14, 1.84)
	ybx(q, T, c.x - 0.17, c.x + 0.17, s, 1.06, 1.22, 1.76, 1.88, C.DARK.lightened(0.08), Vector3(0.02, 0.02, 0.02))
	for i in 3:
		var d := Vector3(-0.60 + 0.35 * i, s * (0.55 + 0.15 * i), 0.62).normalized()
		var o := c + Vector3(-0.10 + 0.10 * i, 0, 0.0)
		L.rod(q, T, o, o + d * 0.19, 0.045, C.rp(C.PODD), 12)
		L.rod(q, T, o + d * 0.16, o + d * 0.20, 0.051, C.rp(C.BLK), 12)
		C.disc(q, T, o + d * 0.203, d, 0.034, Color8(60, 64, 70), 12)
	# picker dock between the second and third wheel, under the arm shoulder
	var dk := M.part(S, 1)
	for x: float in [-1.20, -0.74]:
		L.beam(dk, T, Vector3(x, s * 0.93, 0.48), Vector3(x, s * 1.46, 0.36), 0.05, 0.06, C.rp(C.BROWN))
	ybx(dk, T, -1.28, -0.66, s, 1.00, 1.46, 0.335, 0.365, C.DARK.lightened(0.06), Vector3(0.01, 0.01, 0.0))
	ybx(dk, T, -1.28, -0.66, s, 1.43, 1.46, 0.335, 0.42, C.PODD)
	if (a.get("pickers", [true, true]) as Array)[0 if s < 0.0 else 1]:
		picker(S, M.sub(T, Vector3(-0.97, s * 1.23, 0.365)), {})
	for v: Array in [[-2.9, 1, 0.4], [-2.3, 1, 0.75], [-0.35, 1, 0.55], [-2.75, 3, 0.5], [0.55, 1, 0.3], [0.70, 3, 0.4]]:
		_hits(dk, T, s, v[0], v[1], v[2])
	for v: Array in [[-2.55, 0.42, 1, 0.70], [-0.30, 0.50, 1, 0.30]]:      # long scrapes from wreckage
		for k in 4:
			var x: float = v[0] + k * 0.03
			mk(dk, T, s, x, x + v[1] * C.rng.randf_range(0.5, 1.0), v[2], v[3] + k * 0.035, v[3] + 0.012 + k * 0.035, C.CHIP.darkened(C.rng.randf_range(0.1, 0.45)), 0.040)

## A burst of bullet strikes on hull strip j round x, u: dark dents with bright broken paint.
static func _dent(p, T, c: Vector3, n: Vector3, r: float) -> void:
	var dn := (Vector3(0, 0, -1) - n * -n.z)
	dn = dn.normalized() if dn.length() > 0.2 else Vector3(-1, 0, 0)
	C.disc(p, T, c + dn * r * 0.30, n, r * 1.12, C.CHIP.darkened(C.rng.randf_range(0.10, 0.40)), 7)
	C.disc(p, T, c + n * 0.003, n, r, Color8(10, 11, 13), 7)
static func _hits(p, T, s: float, x: float, j: int, u: float) -> void:
	for k in 3:
		var xx := x + C.rng.randf_range(-0.16, 0.16)
		var uu := clampf(u + C.rng.randf_range(-0.22, 0.22), 0.12, 0.88)
		var r := C.rng.randf_range(0.014, 0.026)
		var nn := Vector3(0, s, 0)
		_dent(p, T, hp(s, xx, j, uu, 0.040), nn, r)

static func _window(S, T, s: float, fill: float) -> void:      # the parts bin shows through armoured glass
	var p := M.part(S, 2)
	var x0 := -0.62
	var x1 := 0.46
	mk(p, T, s, x0, x1, 3, 0.02, 0.98, C.BLK, 0.006)
	var x := x0 + 0.08
	while x < x1 - 0.10:      # broken limbs, plates and joints lying in it
		if absf(x + 0.08) > 0.06:
			var u := 0.16
			while u < 0.16 + 0.70 * fill:
				var w := C.rng.randf_range(0.05, 0.10)
				var t := C.rng.randf_range(-0.10, 0.10)
				var col: Color = ([C.PODD, C.CREAM, C.STEEL, C.TAN][C.rng.randi() % 4] as Color).darkened(C.rng.randf_range(0.30, 0.55))
				M.dpoly(p, T, [hp(s, x, 3, u + t, 0.010), hp(s, x + w, 3, u - t, 0.010), hp(s, x + w, 3, u + 0.13 - t, 0.010), hp(s, x, 3, u + 0.13 + t, 0.010)], col, Vector3(0, s, 0))
				u += C.rng.randf_range(0.09, 0.16)
		x += C.rng.randf_range(0.045, 0.080)
	for v: Array in [[x0, x1, 0.0, 0.15], [x0, x1, 0.86, 1.0], [x0, x0 + 0.06, 0.1, 0.9], [x1 - 0.06, x1, 0.1, 0.9], [-0.11, -0.05, 0.1, 0.9]]:
		pl(S, T, s, v[0], v[1], 3, v[2], v[3], 0.045, C.CREAM.lightened(0.05))

static func _side_front(S, T, s: float) -> void:
	pl(S, T, s, 0.99, 1.52, 1, 0.03, 0.97, 0.035, C.TAN)
	pl(S, T, s, 1.56, 2.23, 1, 0.03, 0.97, 0.035, C.TAN.lightened(0.05))
	pl(S, T, s, 2.27, 2.93, 1, 0.03, 0.97, 0.035, C.TAN.lightened(0.02))
	pl(S, T, s, 2.97, 3.40, 1, 0.03, 0.97, 0.030, C.TAN.lightened(0.05))
	pl(S, T, s, 0.98, 2.23, 2, 0.05, 0.95, 0.02, C.CREAM)
	pl(S, T, s, 2.27, 3.40, 2, 0.05, 0.95, 0.02, C.CREAM)
	var p := pl(S, T, s, 0.98, 1.36, 3, 0.05, 0.95, 0.035, C.CREAM)
	pl(S, T, s, 1.40, 2.23, 3, 0.05, 0.95, 0.035, C.CREAM)
	var q := pl(S, T, s, 2.27, 2.93, 3, 0.08, 0.94, 0.035, C.CREAM)
	pl(S, T, s, 2.97, 3.40, 3, 0.08, 0.94, 0.030, C.CREAM)
	mk(p, T, s, 1.02, 1.32, 3, 0.16, 0.84, C.BLK, 0.038)      # cooling slats
	for i in 5:
		mk(p, T, s, 1.03, 1.31, 3, 0.20 + i * 0.125, 0.26 + i * 0.125, Color8(56, 59, 66), 0.041)
	stencil(q, T, s, 2.36, 2.76, 3, 0.60, 0.15, 2, 0.040)
	_hits(q, T, s, 1.90, 1, 0.6)
	_hits(q, T, s, 2.60, 1, 0.5)
	_hits(q, T, s, 1.75, 3, 0.5)
	_hits(q, T, s, 3.15, 1, 0.5)

static func _nose(S, T) -> void:
	for s: float in [-1.0, 1.0]:
		C.plate(S, T, [roof(0.98, s * 0.03, 0.03), roof(0.98, s * 1.02, 0.03), roof(2.23, s * 0.90, 0.03), roof(2.23, s * 0.03, 0.03)], 0.035, C.TAN, true, ZU)
		C.plate(S, T, [roof(2.27, s * 0.03, 0.04), roof(2.27, s * 0.90, 0.04), roof(2.93, s * 0.76, 0.04), roof(2.93, s * 0.03, 0.04)], 0.045, C.CREAM, true, ZU, true, 0.8)
		C.plate(S, T, [roof(2.97, s * 0.03, 0.04), roof(2.97, s * 0.75, 0.04), Vector3(3.50, s * 0.66, 1.135), Vector3(3.53, s * 0.03, 1.13)], 0.07, C.CREAM, true, ZU, true, 1.0)      # brow
		var v := M.part(S, 1)
		L.beam(v, T, roof(0.96, s * 1.01, 0.05), Vector3(2.42, s * 1.01, TOP + 0.03), 0.05, 0.05, C.rp(C.PODD))      # rails the cover slides onto
		L.beam(v, T, Vector3(2.36, s * 0.90, 1.58), Vector3(2.36, s * 1.01, TOP), 0.05, 0.05, C.rp(C.PODD))
		for i in 3:      # slots in the brow
			var x := 3.08 + i * 0.075
			M.dpoly(v, T, [roof(x, s * 0.30, 0.046), roof(x + 0.036, s * 0.30, 0.046), roof(x + 0.036, s * 0.58, 0.046), roof(x, s * 0.58, 0.046)], C.BLK, Vector3(0.5, 0, 1))
		for k in 5:      # strikes on the brow
			var c := roof(C.rng.randf_range(2.32, 3.36), s * C.rng.randf_range(0.10, 0.62), 0.047)
			var rr := C.rng.randf_range(0.014, 0.026)
			_dent(v, T, c, Vector3(0.35, 0, 1).normalized(), rr)
	# the face: a black slot under the brow with one deep red eye
	var p := M.part(S, 2)
	L.bx(p, T, 3.30, 3.45, -0.66, 0.66, 0.60, 1.09, C.rp(C.DARK), Vector3(0.0, 0.0, 0.04))
	M.dpoly(p, T, [Vector3(3.454, -0.62, 0.82), Vector3(3.454, 0.62, 0.82), Vector3(3.454, 0.60, 1.07), Vector3(3.454, -0.60, 1.07)], C.BLK, XU)
	for s: float in [-1.0, 1.0]:
		M.prism(p, T, [Vector3(3.56, s * 0.74, 1.09), Vector3(3.62, s * 0.50, 1.09), Vector3(3.56, s * 0.44, 0.80), Vector3(3.50, s * 0.74, 0.80)], Vector3(-0.12, 0, 0), C.rp(C.CREAM))      # cheeks
		K.strip(p, T, Vector3(3.460, s * 0.30, 0.95), Vector3(3.460, s * 0.38, 0.95), 0.022, XU, 0.02)
	var e := Vector3(3.44, 0, 0.955)
	L.rod(p, T, e, e + XU * 0.09, 0.130, C.rp(C.DARK), 20)
	L.rod(p, T, e + XU * 0.07, e + XU * 0.11, 0.108, C.rp(C.PODD), 20)
	C.disc(p, T, e + XU * 0.112, XU, 0.090, C.BLK, 20)
	C.disc(p, T, e + XU * 0.116, XU, 0.062, C.rl(), 18)
	C.disc(p, T, e + XU * 0.120 + Vector3(0, 0.014, 0.018), XU, 0.024, Color8(30, 16, 15).lerp(B.HOT, C.redl), 12)
	C.disc(p, T, e + XU * 0.126, XU, 0.17, Color(1.0, 0.12, 0.07, 0.10 * C.redl), 20)

## Clearing blade: a thick V in front of the wheels that shoves wreckage aside. Teeth below, a bent-back lip on top.
static func _jaw(S, T) -> void:
	for s: float in [-1.0, 1.0]:
		var tp := func(k: float, e := 0.0) -> Vector3: return Vector3(3.80 - 0.40 * k + e, s * (0.03 + 1.72 * k), 0.57 + 0.12 * k)
		var bt := func(k: float, e := 0.0) -> Vector3: return Vector3(3.93 - 0.40 * k + e, s * (0.03 + 1.72 * k), 0.24)
		var n := Vector3(1, s * 0.23, 0.2)
		for v: Array in [[0.0, 0.32], [0.335, 0.66], [0.675, 1.0]]:
			C.plate(S, T, [bt.call(v[0]), bt.call(v[1]), tp.call(v[1]), tp.call(v[0])], 0.075, C.TAN.lightened(0.05), true, n, true, 1.0)
			var l0: Vector3 = tp.call(v[0])
			var l1: Vector3 = tp.call(v[1])
			C.plate(S, T, [l0, l1, l1 + Vector3(-0.13, 0, 0.10), l0 + Vector3(-0.13, 0, 0.10)], 0.05, C.CREAM, true, Vector3(1, 0, 1), false, 1.0)
		var p := M.part(S, 2)
		for i in 7:      # teeth
			var c: Vector3 = (bt.call((i + 0.5) / 7.0) as Vector3)
			M.prism(p, T, [c + Vector3(0.02, -0.085, 0.10), c + Vector3(0.02, 0.085, 0.10), c + Vector3(0.09, 0.045, -0.08), c + Vector3(0.09, -0.045, -0.08)], Vector3(-0.07, 0, 0), C.rp(C.STEEL))
		for v: Array in [[0.18, 0.55], [0.55, 0.62]]:      # arms that carry it
			var q: Vector3 = (tp.call(v[0]) as Vector3).lerp(bt.call(v[0]), 0.5)
			L.beam(p, T, Vector3(2.95, s * v[1], 0.62), q - XU * 0.05, 0.12, 0.12, C.rp(C.PODD))
		for k in 5:      # scrapes across the blade
			var u := C.rng.randf_range(0.08, 0.80)
			var h := C.rng.randf_range(0.15, 0.80)
			var a0: Vector3 = (bt.call(u, 0.006) as Vector3).lerp(tp.call(u, 0.006), h)
			var a1: Vector3 = (bt.call(u + 0.12, 0.006) as Vector3).lerp(tp.call(u + 0.12, 0.006), h + C.rng.randf_range(-0.06, 0.06))
			M.dpoly(p, T, [a0, a1, a1 + ZU * 0.012, a0 + ZU * 0.018], C.CHIP.darkened(C.rng.randf_range(0.0, 0.35)), n)

## Gun hidden in the hood: two flush doors, the same gun the Nightline hides in its roof.
static func _gun(S, T, a: Dictionary) -> void:
	var u := f(a, "gun")
	var c := Vector3(2.76, 0.0, 1.60)
	var p := M.part(S, 3)
	var o := lerpf(0.0, 1.75, smoothstep(0.0, 0.4, u))
	M.prism(p, T, [Vector3(c.x - 0.34, -0.42, c.z), Vector3(c.x + 0.27, -0.42, c.z), Vector3(c.x + 0.76, -0.42, c.z - 0.36), Vector3(c.x + 0.20, -0.42, c.z - 0.36), Vector3(c.x - 0.34, -0.42, c.z - 0.10)], Vector3(0, 0.84, 0), C.rp(C.TAN))
	C.plate(S, T, [Vector3(c.x + 0.29, -0.40, c.z + 0.012), Vector3(c.x + 0.29, 0.40, c.z + 0.012), Vector3(c.x + 0.76, 0.34, c.z - 0.333), Vector3(c.x + 0.76, -0.34, c.z - 0.333)], 0.03, C.CREAM, true, ZU, true, 1.0)
	M.dpoly(p, T, [Vector3(c.x - 0.27, -0.36, c.z + 0.004), Vector3(c.x + 0.24, -0.36, c.z + 0.004), Vector3(c.x + 0.24, 0.36, c.z + 0.004), Vector3(c.x - 0.27, 0.36, c.z + 0.004)], C.BLK, ZU)
	for i in 3:      # intake slots down the ridge
		var x := c.x + 0.40 + i * 0.10
		var z := c.z + 0.016 - (x - c.x - 0.29) * 0.734
		M.dpoly(p, T, [Vector3(x, -0.20, z), Vector3(x, 0.20, z), Vector3(x + 0.045, 0.20, z - 0.033), Vector3(x + 0.045, -0.20, z - 0.033)], C.BLK, Vector3(0.6, 0, 1))
	for s: float in [-1.0, 1.0]:
		var R := M.sub(T, Vector3(c.x, s * 0.37, c.z + 0.012), 0.0, 0.0, o * s)
		L.bx(p, R, -0.26, 0.23, minf(0.0, -s * 0.362), maxf(0.0, -s * 0.362), -0.01, 0.025, C.rp(C.CREAM), Vector3(0.01, 0.01, 0.01))
		C.rivets(p, R, Vector3(-0.22, -s * 0.05, 0.022), Vector3(0.20, -s * 0.05, 0.022), ZU)
		C.rivets(p, R, Vector3(-0.22, -s * 0.32, 0.022), Vector3(0.20, -s * 0.32, 0.022), ZU)
	if u > 0.35:
		var h := lerpf(-0.42, 0.12, smoothstep(0.35, 1.0, u))
		L.cylz(p, T, c.x, 0.0, c.z - 0.05, c.z + h + 0.02, 0.115, C.rp(C.STEEL.darkened(0.2)), 18, {"edge": false})
		C._door_gun(S, M.sub(T, Vector3(c.x + 0.42, -1.60, c.z + h - 3.68)), 1.0, {"dgyaw": -PI / 2 + f(a, "gyaw"), "dgel": f(a, "gel", 0.04), "bare": true}, true)

## Two pop-out missile pods in the hood, one each side of the gun ridge: three tubes in a row under one flush lid.
## Keys: pods 0..1 (or [left, right]), shot = list of empty tubes, 0..2 left pod, 3..5 right pod.
const MR := 0.040            # missile radius
const PODC := Vector3(2.78, 0.61, 1.80)      # middle of a raised pod
const PODUP := 0.07          # it points this far up
static func pod_u(a: Dictionary, i: int) -> float:
	var v = a.get("pods", 0.0)
	return float(v[i]) if v is Array else float(v)
static func pod_frame(T: Dictionary, s: float, u: float) -> Dictionary:
	var k := smoothstep(0.30, 1.0, u)
	return M.sub(T, Vector3(lerpf(2.69, PODC.x, k), s * PODC.y, lerpf(1.36, PODC.z, k)), 0.0, lerpf(-0.405, PODUP, smoothstep(0.45, 1.0, u)))
static func _pods(S, T, a: Dictionary) -> void:
	var keep: int = C.rng.state      # leaves every scratch elsewhere where it was
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var u := pod_u(a, i)
		var p := M.part(S, 4)
		var q := [roof(2.46, s * 0.45, 0.060), roof(2.46, s * 0.845, 0.060), roof(2.92, s * 0.760, 0.060), roof(2.92, s * 0.45, 0.060)]
		var n := Vector3(0.39, 0, 0.92)
		# frame round the opening
		for j in 4:
			L.beam(p, T, (q[j] as Vector3) - n * 0.008, (q[(j + 1) % 4] as Vector3) - n * 0.008, 0.026, 0.030, C.rp(C.PODD))
		# lid, hinged on the outer edge
		var h0: Vector3 = q[1]
		var h1: Vector3 = q[2]
		var ax := (h1 - h0).normalized()
		var B0 := Basis(ax, -s * lerpf(0.0, 1.95, smoothstep(0.0, 0.35, u)))
		var w: Array = []
		for v: Vector3 in q:
			w.append(h0 + B0 * (v + n * 0.014 - h0))
		C.plate(S, T, w, 0.028, C.CREAM, true, B0 * n, true, 0.8)
		for e: float in [0.18, 0.82]:
			var hc := h0.lerp(h1, e) + n * 0.004
			L.rod(p, T, hc - ax * 0.04, hc + ax * 0.04, 0.020, C.rp(C.PODD.lightened(0.1)), 10)
		if u < 0.05:
			continue
		M.dpoly(M.part(S, 2), T, [(q[0] as Vector3) - n * 0.006, (q[1] as Vector3) - n * 0.006, (q[2] as Vector3) - n * 0.006, (q[3] as Vector3) - n * 0.006], C.BLK, n)
		if u < 0.32:
			continue
		var F := pod_frame(T, s, u)
		var g := M.part(S, 5)
		var o := Vector3.ZERO
		# two struts in front, a short ram behind
		for y: float in [-0.11, 0.11]:
			var top := M.wm(F, Vector3(0.17, y, -0.075))
			var ft := M.wm(T, roof(2.80, s * PODC.y + y, 0.02))
			L.rod(g, flat(T), ft, top, 0.020, C.rp(C.STEEL), 10)
			L.rod(g, flat(T), ft, ft.lerp(top, 0.5), 0.029, C.rp(C.PODD), 10)
			var bk := M.wm(F, Vector3(-0.17, y, -0.075))
			L.rod(g, flat(T), M.wm(T, roof(2.52, s * PODC.y + y, 0.02)), bk, 0.022, C.rp(C.PODD), 10)
		var b := M.part(S, 6)
		L.bx(b, F, -0.27, 0.24, -0.163, 0.163, -0.080, 0.070, C.rp(C.TAN.lightened(0.05)), Vector3(0.012, 0.018, 0.018))
		C.plate(S, F, [Vector3(-0.24, -0.135, 0.082), Vector3(0.21, -0.135, 0.082), Vector3(0.21, 0.135, 0.082), Vector3(-0.24, 0.135, 0.082)], 0.014, C.CREAM, true, ZU, true, 0.7)
		for t in 3:
			var c := o + Vector3(0.0, (t - 1) * 0.103, -0.004)
			L.rod(b, F, c + XU * 0.20, c + XU * 0.275, 0.050, C.rp(C.PODD.lightened(0.12)), 18)
			C.disc(b, F, c + XU * 0.277, XU, 0.043, C.BLK, 18)
			C.disc(b, F, c - XU * 0.272, -XU, 0.036, C.BLK, 14)
			if not (i * 3 + t) in a.get("shot", []):
				C.disc(b, F, c + XU * 0.279, XU, 0.032, Color8(96, 101, 111), 16)      # missile nose inside the tube
				C.disc(b, F, c + XU * 0.281, XU, 0.013, Color8(30, 34, 42), 10)
	C.rng.state = keep

## Small guided missile, 0.52 m long, 8 cm thick, tail at c, along +x. fins = folded out in flight.
static func missile(p, F, c: Vector3, fins: bool) -> void:
	var g := C.rp(Color8(92, 97, 106))
	L.rod(p, F, c, c + XU * 0.43, MR, g, 16)
	L.rod(p, F, c + XU * 0.43, c + XU * 0.49, MR * 0.86, g, 16)
	C.disc(p, F, c + XU * 0.491, XU, MR * 0.80, Color8(44, 48, 56), 16)
	C.disc(p, F, c + XU * 0.493 + Vector3(0, 0.008, 0.010), XU, MR * 0.30, Color8(104, 114, 130), 10)      # seeker glass
	L.rod(p, F, c + XU * 0.33, c + XU * 0.345, MR + 0.001, C.rp(C.BLK.lightened(0.05)), 16)
	if fins:
		for i in 4:
			var d := Vector3(0, cos(PI / 4 + i * PI / 2), sin(PI / 4 + i * PI / 2))
			for v: Array in [[0.02, 0.10, 0.085], [0.22, 0.27, 0.075]]:
				var nn := d.cross(XU)
				M.prism(p, F, [c + XU * float(v[0]) + d * MR * 0.9, c + XU * float(v[1]) + d * MR * 0.9, c + XU * (float(v[1]) - 0.03) + d * float(v[2]), c + XU * float(v[0]) + d * float(v[2])], nn * 0.006, C.rp(C.PODD))

## Tail doors: thick armour that swings back into two shield walls beside the ramp; a second leaf slides out of each.
static func _walls(S, T, o: float) -> void:
	for s: float in [-1.0, 1.0]:
		var F := M.sub(T, Vector3(XT - 0.18, s * 1.10, 0.0), -s * deg_to_rad(lerpf(90.0, 192.0, smoothstep(0.0, 0.7, o))))
		var y := -s      # outer face when shut
		var p := M.part(S, 2)
		var sl := lerpf(0.0, 0.92, smoothstep(0.6, 1.0, o))
		for v: Array in [[0.0, 0.0, 0.055, C.CREAM, 1.80], [sl, -0.060, -0.015, C.TAN, 1.70]]:
			var x0: float = 0.03 + v[0]
			var z1: float = v[4]
			var ps := [Vector3(x0, 0, 0.42), Vector3(x0 + 1.04, 0, 0.42), Vector3(x0 + 1.04, 0, z1 - 0.16), Vector3(x0 + 0.90, 0, z1), Vector3(x0, 0, z1)]
			var q: Array = []
			for w: Vector3 in ps:
				q.append(w + Vector3(0, y * float(v[2]), 0))
			if v[1] < 0.0 and o < 0.05:
				continue
			C.plate(S, F, q, float(v[2]) - float(v[1]), v[3], true, Vector3(0, y, 0), true, 1.0)
		L.rod(p, F, Vector3(0, 0, 0.46), Vector3(0, 0, 1.76), 0.050, C.rp(C.PODD), 12)
		var m := M.part(S, 3)
		var e := y * 0.060
		var nn := Vector3(0, y, 0)
		M.dpoly(m, F, [Vector3(0.22, e, 0.55), Vector3(0.38, e, 0.55), Vector3(0.80, e, 1.62), Vector3(0.64, e, 1.62)], Color8(58, 62, 68), nn)
		M.dpoly(m, F, [Vector3(0.12, e, 1.20), Vector3(0.19, e, 1.20), Vector3(0.19, e, 1.60), Vector3(0.12, e, 1.60)], C.BLK, nn)
		K.strip(m, F, Vector3(0.155, y * 0.064, 1.26), Vector3(0.155, y * 0.064, 1.54), 0.026, nn, 0.03)
		for k in 9:
			var c := Vector3(C.rng.randf_range(0.15, 0.95), e, C.rng.randf_range(0.55, 1.55))
			var rr := C.rng.randf_range(0.014, 0.026)
			_dent(m, F, c, nn, rr)
		_step(S, F, y)

## Sentry step on the outside of a tail door: tread, two gusset ends, a grab rail and two upright bars. Moves with the door.
const STEP := 0.48           # top of the tread (above the ground when level)
const RAIL := Vector3(0, 0.175, 1.66)      # grab rail in the door's frame: distance from the hinge plane, height
static func _step(S, F, y: float) -> void:
	var p := M.part(S, 3)
	var d := C.rp(C.PODD)
	ybx(p, F, 0.05, 1.03, y, 0.05, 0.47, STEP - 0.065, STEP - 0.012, C.TAN)
	ybx(p, F, 0.05, 1.03, y, 0.455, 0.49, STEP - 0.085, STEP + 0.004, C.PODD.lightened(0.16))      # worn front lip
	for i in 11:      # cleats
		ybx(p, F, 0.085 + i * 0.084, 0.123 + i * 0.084, y, 0.075, 0.445, STEP - 0.012, STEP, C.OCHRE.lightened(0.10))
	var q := M.part(S, 4)
	for x: float in [0.035, 1.015]:
		M.prism(q, F, [Vector3(x, y * 0.05, STEP - 0.07), Vector3(x, y * 0.47, STEP - 0.07), Vector3(x, y * 0.47, STEP + 0.02), Vector3(x, y * 0.12, STEP + 0.26), Vector3(x, y * 0.05, STEP + 0.26)], Vector3(0.03, 0, 0), C.rp(C.TAN.lightened(0.05)))
	var g := M.part(S, 5)
	var hl := C.rp(C.PODD.lightened(0.22))
	var yy := y * RAIL.y
	L.rod(g, F, Vector3(0.24, yy, RAIL.z), Vector3(0.99, yy, RAIL.z), 0.025, hl, 10)
	for x: float in [0.24, 0.99]:
		L.rod(g, F, Vector3(x, yy, 0.92), Vector3(x, yy, RAIL.z), 0.025, hl, 10)
		for z: float in [0.92, RAIL.z]:
			L.rod(g, F, Vector3(x, y * 0.045, z), Vector3(x, yy, z), 0.024, d, 10)
			ybx(g, F, x - 0.05, x + 0.05, y, 0.052, 0.072, z - 0.05, z + 0.05, C.PODD)
		L.rod(g, F, Vector3(x, yy, 1.10), Vector3(x, yy, 1.46), 0.031, C.rp(C.BLK.lightened(0.10)), 10)      # rubber sleeve
	L.rod(g, F, Vector3(0.40, yy, RAIL.z), Vector3(0.83, yy, RAIL.z), 0.031, C.rp(C.BLK.lightened(0.10)), 10)

## A point given in the frame of a shut tail door, in body space. s = side, x = distance from the hinge, out = from the hinge plane.
static func door_pt(s: float, x: float, out: float, z: float) -> Vector3:
	return Vector3(XT - 0.18 - out, s * (1.10 - x), z)

## Three nested armour shells. 0 = shut over the bay, 1 = stacked on the nose deck.
static func _cover(S, T, o: float) -> void:
	var ln := 1.46
	for k in 3:      # 0 = rear and outermost
		var e := 0.045 * k
		var x0 := lerpf(-3.25 + 1.42 * k, 0.98, o)
		var x1 := x0 + ln
		var pr := [Vector2(1.075 - e, 1.79), Vector2(1.01 - e, 1.92 - e * 0.3), Vector2(0.50 - e * 0.6, 2.10 - e)]
		for s: float in [-1.0, 1.0]:
			C.plate(S, T, [Vector3(x0, s * pr[0].x, pr[0].y), Vector3(x1, s * pr[0].x, pr[0].y), Vector3(x1, s * pr[1].x, pr[1].y), Vector3(x0, s * pr[1].x, pr[1].y)], 0.030, C.TAN.lightened(0.04), true, Vector3(0, s, 0.3), false, 0.8, 1)
			C.plate(S, T, [Vector3(x0, s * pr[1].x, pr[1].y), Vector3(x1, s * pr[1].x, pr[1].y), Vector3(x1, s * pr[2].x, pr[2].y), Vector3(x0, s * pr[2].x, pr[2].y)], 0.030, C.TAN.lightened(0.10), true, Vector3(0, s, 1), true, 0.8)
		C.plate(S, T, [Vector3(x0, -pr[2].x, pr[2].y), Vector3(x1, -pr[2].x, pr[2].y), Vector3(x1, pr[2].x, pr[2].y), Vector3(x0, pr[2].x, pr[2].y)], 0.030, C.TAN, true, ZU, true, 0.6)
		var p := M.part(S, 3)
		var z: float = pr[2].y
		for x: float in [x0 + 0.05]:      # one heavy hoop per shell
			for s: float in [-1.0, 1.0]:
				L.beam(p, T, Vector3(x, s * (pr[0].x + 0.012), 1.80), Vector3(x, s * (pr[1].x + 0.012), pr[1].y), 0.09, 0.03, C.rp(C.PODD))
				L.beam(p, T, Vector3(x, s * (pr[1].x + 0.008), pr[1].y + 0.01), Vector3(x, s * pr[2].x, z + 0.012), 0.09, 0.03, C.rp(C.PODD))
			L.beam(p, T, Vector3(x, -pr[2].x, z + 0.012), Vector3(x, pr[2].x, z + 0.012), 0.09, 0.03, C.rp(C.PODD))
		if o > 0.24 and k > 0:      # the panel behind has slid over these fittings
			continue
		for i in 3:
			var c := Vector3(x0 + C.rng.randf_range(0.2, 1.3), C.rng.randf_range(-0.42, 0.42), z + 0.004)
			var rr := C.rng.randf_range(0.014, 0.026)
			_dent(p, T, c, ZU, rr)
		match k:
			0:
				M.prism(p, T, [Vector3(x0, -1.05, 1.80), Vector3(x0, 1.05, 1.80), Vector3(x0, 0.99, 1.91), Vector3(x0, 0.49, 2.08), Vector3(x0, -0.49, 2.08), Vector3(x0, -0.99, 1.91)], Vector3(0.04, 0, 0), C.rp(C.TAN))
				_slats(p, T, Vector3(x0 + 0.78, 0.0, z + 0.004), 0.42, 0.26)
			1:
				L.cylz(p, T, x0 + 0.74, 0.0, z, z + 0.06, 0.32, C.rp(C.PODD), 24, {"edge": false})
				L.cylz(p, T, x0 + 0.74, 0.0, z + 0.06, z + 0.09, 0.28, C.rp(C.TAN), 24, {"edge": false}, 0.23)
				C.disc(p, T, Vector3(x0 + 0.74, 0.0, z + 0.094), ZU, 0.090, C.BLK, 18)
				C.disc(p, T, Vector3(x0 + 0.74, 0.0, z + 0.098), ZU, 0.026, C.rl(), 14)
			2:
				_slats(p, T, Vector3(x0 + 0.78, 0.0, z + 0.004), 0.42, 0.26)

static func _slats(p, T, c: Vector3, hx: float, hy: float) -> void:
	L.bx(p, T, c.x - hx - 0.04, c.x + hx + 0.04, c.y - hy - 0.04, c.y + hy + 0.04, c.z - 0.01, c.z + 0.05, C.rp(C.TAN.lightened(0.08)), Vector3(0.02, 0.02, 0.02))
	M.dpoly(p, T, [c + Vector3(-hx, -hy, 0.053), c + Vector3(hx, -hy, 0.053), c + Vector3(hx, hy, 0.053), c + Vector3(-hx, hy, 0.053)], C.BLK, ZU)
	var n := int(hx * 2.0 / 0.085)
	for i in n:
		var x := c.x - hx + 0.02 + i * 0.085
		M.dpoly(p, T, [Vector3(x, c.y - hy, c.z + 0.056), Vector3(x + 0.035, c.y - hy, c.z + 0.056), Vector3(x + 0.035, c.y + hy, c.z + 0.056), Vector3(x, c.y + hy, c.z + 0.056)], Color8(62, 65, 73), ZU)

## Rear gate, ramp and spade in one: its toothed edge digs in and holds the vehicle while it lifts or winches.
static func _ramp(S, T, Bd, o: float) -> void:
	var h := M.wm(Bd, Vector3(XT, 0, FLOOR - 0.01))
	var fw := M.wm(Bd, XU) - M.wm(Bd, Vector3.ZERO)
	var yaw := atan2(fw.y, fw.x)
	var dn := asin(clampf((h.z + 0.02) / (RL + 0.10), 0.02, 0.95))
	var up := PI / 2 + asin(clampf(-fw.z, -0.5, 0.5))
	var R := M.sub(flat(T), h, yaw + PI, lerpf(up, -dn, o))
	if o > 0.9:
		print("INFO ramp angle %.0f deg, bay floor at the hinge %.2f m" % [rad_to_deg(dn), h.z])
	var p := M.part(S, 1)
	var W := 0.86
	L.bx(p, R, 0.0, RL, -W, W, -0.07, 0.012, C.rp(C.TAN))
	L.cylr(p, R, 0.0, -0.03, -W, W, 0.050, C.rp(C.OCHRE), 12, {"edge": false})
	for i in 9:
		if absf(i - 4.0) > -1.0:
			L.bx(p, R, 0.10 + i * 0.125, 0.13 + i * 0.125, -W + 0.08, W - 0.08, 0.012, 0.026, C.rp(C.OCHRE))
	for s: float in [-1.0, 1.0]:      # guide rails for the sled
		L.bx(p, R, 0.03, RL - 0.05, s * 0.36 - 0.02, s * 0.36 + 0.02, 0.012, 0.05, C.rp(C.PODD))
		C.plate(S, R, [Vector3(0.08, s * 0.04, -0.10), Vector3(0.08, s * 0.82, -0.10), Vector3(RL - 0.10, s * 0.82, -0.10), Vector3(RL - 0.10, s * 0.04, -0.10)], 0.035, C.TAN.lightened(0.05), true, -ZU, true, 0.45, 1)
		var q := M.part(S, 1)
		M.dpoly(q, R, [Vector3(0.24, s * 0.46, -0.104), Vector3(0.24, s * 0.62, -0.104), Vector3(0.98, s * 0.32, -0.104), Vector3(0.98, s * 0.16, -0.104)], Color8(66, 70, 77), -ZU)
		M.dpoly(q, R, [Vector3(0.62, s * 0.70, -0.104), Vector3(0.62, s * 0.76, -0.104), Vector3(0.98, s * 0.76, -0.104), Vector3(0.98, s * 0.70, -0.104)], C.BLK, -ZU)
		K.strip(q, R, Vector3(0.76, s * 0.73, -0.106), Vector3(0.95, s * 0.73, -0.106), 0.024, -ZU, 0.03)
	for i in 7:
		var y := -0.72 + i * 0.24
		M.prism(p, R, [Vector3(RL - 0.04, y - 0.075, 0.0), Vector3(RL + 0.02, y - 0.075, 0.0), Vector3(RL + 0.13, y, -0.02), Vector3(RL + 0.02, y + 0.075, 0.0), Vector3(RL - 0.04, y + 0.075, 0.0)], Vector3(0, 0, -0.05), C.rp(C.STEEL))
	if o > 0.02:
		var I := flat(T)
		for s: float in [-1.0, 1.0]:
			var e := M.wm(R, Vector3(0.62, -s * 0.83, 0.02))
			var b := M.wm(Bd, Vector3(XT + 0.10, s * 0.90, 1.62))
			K.ram(p, I, b, e, 0.036, b.distance_to(e) * 0.55)

# ---------------------------------------------------------------- lifting arms
## s = side, w = {} stowed along the wall under the cover. All joints are solved so the links keep their length.
static func _lift(S, T, Bd, s: float, w: Dictionary) -> void:
	var I := flat(T)
	# shoulder: armoured block grown out of the flank, with the turning drum on top
	var p := M.part(S, 1)
	M.prism(p, Bd, [Vector3(AX - 0.40, s * 1.56, 1.66), Vector3(AX + 0.40, s * 1.56, 1.66), Vector3(AX + 0.40, s * 1.54, 1.26), Vector3(AX + 0.24, s * 1.42, 0.98), Vector3(AX - 0.24, s * 1.42, 0.98), Vector3(AX - 0.40, s * 1.54, 1.26)], Vector3(0, -s * 0.48, 0), C.rp(C.TAN))
	C.plate(S, Bd, [Vector3(AX - 0.36, s * 1.595, 1.62), Vector3(AX + 0.36, s * 1.595, 1.62), Vector3(AX + 0.36, s * 1.575, 1.30), Vector3(AX - 0.36, s * 1.575, 1.30)], 0.04, C.CREAM, true, Vector3(0, s, 0), true, 1.0)
	C.plate(S, Bd, [Vector3(AX - 0.40, s * 1.05, 1.80), Vector3(AX + 0.40, s * 1.05, 1.80), Vector3(AX + 0.40, s * 1.56, 1.69), Vector3(AX - 0.40, s * 1.56, 1.69)], 0.05, C.CREAM, true, ZU, true, 0.8)
	var t := M.part(S, 2)
	for i in 17:      # a tick for every robot it brought home
		var x := AX - 0.27 + (i % 10) * 0.052 + (0.03 if i % 10 > 4 else 0.0)
		var z := 1.485 if i < 10 else 1.345
		M.dpoly(t, Bd, [Vector3(x, s * 1.600, z), Vector3(x + 0.018, s * 1.600, z), Vector3(x + 0.018, s * 1.602, z + 0.095), Vector3(x, s * 1.602, z + 0.095)], Color8(118, 122, 130), Vector3(0, s, 0))
	L.cylz(t, Bd, AX, s * AY, 1.70, 1.84, 0.320, C.rp(C.DARK), 24, {"edge": false})
	L.cylz(t, Bd, AX, s * AY, 1.82, 1.90, 0.295, C.rp(C.PODD), 24, {"edge": false})
	for k in 10:
		C.bolt(t, Bd, Vector3(AX + cos(k * TAU / 10) * 0.272, s * AY + sin(k * TAU / 10) * 0.272, 1.90), ZU, 0.014)
	var A := M.wm(Bd, Vector3(AX, s * AY, AZ))
	var E: Vector3
	var W: Vector3
	var td: Vector3
	var ax: Vector3
	var zero := M.wm(Bd, Vector3.ZERO)
	var out := (M.wm(Bd, Vector3(0, s, 0)) - zero).normalized()
	if w.has("E"):
		E = w.E
		W = w.W
		td = w.td
		ax = w.ax
	elif w.is_empty():      # folded: elbow high over the tail, claw forward above the back
		var eb := Vector3(AX, s * AY, AZ) + Vector3(-0.80, -s * 0.03, 0.60).normalized() * L1
		E = M.wm(Bd, eb)
		W = M.wm(Bd, eb + Vector3(0.95, -s * 0.12, -0.30).normalized() * L2)
		td = (M.wm(Bd, Vector3(0.95, -s * 0.05, -0.30)) - zero).normalized()
		ax = (M.wm(Bd, Vector3(0.30, 0, 0.95)) - zero).normalized()
	else:
		W = M.wm(T, w.to)
		td = (w.get("dir", -ZU) as Vector3).normalized()
		ax = (w.get("ax", XU) as Vector3).normalized()
		var d := W - A
		var ln := d.length()
		print("INFO arm %.0f reaches %.2f m of %.2f" % [s, ln, L1 + L2])
		if ln > (L1 + L2) * 0.995:
			print("ERROR arm %.0f cannot reach: %.2f m of %.2f" % [s, ln, L1 + L2])
		ln = minf(ln, (L1 + L2) * 0.995)
		var u := d.normalized()
		var n := (ZU - u * ZU.dot(u)).normalized()
		var c := (L1 * L1 + ln * ln - L2 * L2) / (2.0 * ln)
		E = A + u * c + n * sqrt(maxf(0.0, L1 * L1 - c * c))
		W = A + u * ln
	var u1 := (E - A).normalized()
	var u2 := (W - E).normalized()
	var sd := u1.cross(ZU).normalized()
	if sd.dot(out) < 0.0:
		sd = -sd
	var n1 := (ZU - u1 * u1.z).normalized()
	var n2 := (ZU - u2 * u2.z).normalized()
	var s2 := u2.cross(ZU).normalized()
	if s2.dot(out) < 0.0:
		s2 = -s2
	if w.has("E"):
		sd = w.sd
		s2 = w.s2
		n1 = w.n1
		n2 = w.n2
	C.shade = OUT + 0.14      # the arms stand out a little against the body
	var j := M.part(S, 2)
	for e: float in [-1.0, 1.0]:      # fork on the drum
		slab(j, I, A - ZU * 0.14, w.get("fd", (u1 - ZU * u1.z).normalized()), ZU, sd, [[-0.26, 0.0], [0.26, 0.0], [0.17, 0.30], [-0.17, 0.30]], e * 0.255 - 0.045, e * 0.255 + 0.045, C.PODD)
	_upper(S, I, A, u1, n1, sd)
	_fore(S, I, E, u2, n2, s2)
	var q := M.part(S, 2)
	for v: Array in [[A, 0.215, 0.32, sd], [E, 0.285, 0.29, sd], [W, 0.160, 0.21, s2]]:
		L.rod(q, I, v[0] - v[3] * v[2], v[0] + v[3] * v[2], v[1], C.rp(C.PODD), 22)
		for e: float in [-1.0, 1.0]:
			var c: Vector3 = v[0] + v[3] * e * (v[2] + 0.003)
			C.disc(q, I, c, v[3] * e, v[1] * 0.70, C.BLK, 18)
			C.disc(q, I, c + v[3] * e * 0.003, v[3] * e, v[1] * 0.42, Color8(66, 70, 77), 14)
			for k in 6:
				C.bolt(q, I, c + (u1 * cos(k * TAU / 6) + n1 * sin(k * TAU / 6)) * v[1] * 0.85, v[3] * e, 0.012)
	# big rams: shoulder to upper arm, upper arm to forearm
	var fd: Vector3 = w.get("fd", (u1 - ZU * u1.z).normalized())
	for e: float in [-0.07, 0.07]:
		K.ram(q, I, A + fd * 0.26 - ZU * 0.12 + sd * e, A + u1 * 1.00 - n1 * 0.26 + sd * e, 0.055, 0.50)
	K.ram(q, I, A + u1 * 0.75 + n1 * 0.36, E + n1 * 0.30 - u1 * 0.08, 0.070, 0.72)
	C.hose(q, I, [A + ZU * 0.20 - sd * 0.14, A.lerp(E, 0.45) + n1 * 0.40 - sd * 0.17, E + ZU * 0.33 - sd * 0.17, E.lerp(W, 0.35) + n2 * 0.34 - s2 * 0.16, E.lerp(W, 0.75) + n2 * 0.25 - s2 * 0.13, W + n2 * 0.14], 0.030, C.BLK, 6)
	_hand(S, I, W, td, ax, float(w.get("r", 0.25)))
	C.shade = OUT

static func _upper(S, I, a: Vector3, u: Vector3, n: Vector3, sd: Vector3) -> void:
	var p := M.part(S, 1)
	slab(p, I, a, u, n, sd, [[-0.20, 0.134], [0.05, 0.268], [0.45, 0.335], [1.45, 0.268], [L1 - 0.05, 0.174], [L1 - 0.05, -0.161], [1.40, -0.214], [0.40, -0.255], [-0.20, -0.134]], -0.17, 0.17, C.CREAM)
	for e: float in [-1.0, 1.340]:
		var y0 := e * 0.17 if e > 0.0 else -0.240
		var q := slab(p, I, a, u, n, sd, [[0.38, 0.255], [1.30, 0.214], [1.62, 0.067], [1.50, -0.134], [0.46, -0.188], [0.28, 0.000]], y0, y0 + 0.070, C.TAN)
		var c := a + u * 0.95 + sd * e * 0.242
		_edges(p, I, q, sd * e, sd * e * (0.0 if e > 0.0 else 0.070))
		for k in 3:
			var o := c + u * (k * 0.13 - 0.30)
			M.dpoly(p, I, [o - n * 0.06, o + u * 0.05 - n * 0.06, o + u * 0.09 + n * 0.08, o + u * 0.04 + n * 0.08], C.BLK, sd * e)

## Forearm with the big shield plate on its outer side: it covers whatever the claw is holding.
static func _fore(S, I, a: Vector3, u: Vector3, n: Vector3, sd: Vector3) -> void:
	var p := M.part(S, 1)
	slab(p, I, a, u, n, sd, [[-0.16, 0.161], [0.35, 0.281], [1.30, 0.228], [L2 - 0.02, 0.114], [L2 - 0.02, -0.114], [1.30, -0.174], [0.35, -0.214], [-0.16, -0.161]], -0.15, 0.15, C.CREAM)
	for x: float in [0.62, 1.45]:
		slab(p, I, a, u, n, sd, [[x, 0.09], [x + 0.10, 0.09], [x + 0.10, -0.09], [x, -0.09]], 0.14, 0.25, C.PODD)
	var g := M.part(S, 2)
	for v: Array in [[[[0.30, 0.134], [0.55, 0.456], [1.06, 0.482], [1.06, -0.536], [0.60, -0.509], [0.34, -0.188]], C.TAN], [[[1.09, 0.482], [1.62, 0.429], [2.02, 0.161], [1.92, -0.268], [1.50, -0.509], [1.09, -0.536]], C.TAN.lightened(0.06)]]:
		var q := slab(g, I, a, u, n, sd, v[0], 0.25, 0.32, v[1])
		_edges(g, I, q, sd, Vector3.ZERO)
	C._chev(g, I, a + u * 1.22 - n * 0.02 + sd * 0.316, -u, sd)
	for x: float in [0.70, 1.62]:      # vision slots
		var o := a + u * x + n * 0.14 + sd * 0.324
		M.dpoly(g, I, [o, o + u * 0.22, o + u * 0.22 + n * 0.035, o + n * 0.035], C.BLK, sd)
	for k in 9:
		var c := a + u * C.rng.randf_range(0.6, 1.75) + n * C.rng.randf_range(-0.36, 0.30) + sd * 0.324
		var rr := C.rng.randf_range(0.014, 0.028)
		_dent(g, I, c, sd, rr)
static func _edges(p, I, q: Array, nn: Vector3, off: Vector3) -> void:      # worn rim and bolts on a side plate
	var m := Vector3.ZERO
	for v: Vector3 in q:
		m += v
	m /= q.size()
	for i in q.size():
		var a: Vector3 = q[i]
		var b: Vector3 = q[(i + 1) % q.size()]
		var o := nn * 0.0
		if off != Vector3.ZERO:      # the slab's far face is the visible one
			o = off
		C.wear(p, I, a + o, b + o, nn, m - (a + b) * 0.5, 0.05, 1.0)
		C.rivets(p, I, a.lerp(m, 0.14) + o, b.lerp(m, 0.14) + o, nn)

## Clamp: two pairs of padded fingers that close round a body, and a small cutter between them.
static func _hand(S, I, w: Vector3, d: Vector3, ax: Vector3, r: float) -> void:
	var p := M.part(S, 2)
	ax = (ax - d * ax.dot(d)).normalized()
	var s := d.cross(ax).normalized()
	L.rod(p, I, w, w + d * 0.16, 0.135, C.rp(C.STEEL.darkened(0.15)), 16)
	slab(p, I, w + d * 0.10, d, s, ax, [[0.0, 0.16], [0.10, 0.24], [0.19, 0.24], [0.19, -0.24], [0.10, -0.24], [0.0, -0.16]], -0.21, 0.21, C.CREAM)
	for e: float in [-0.135, 0.135]:
		for q: float in [-1.0, 1.0]:
			var a := w + ax * e + d * 0.22
			var k := s * q
			var t := (r * 1.0 + 0.10)
			slab(p, I, a, d, k, ax, [[-0.04, 0.08], [0.06, t + 0.13], [0.16, t + 0.14], [0.14, t - 0.02], [0.05, 0.03]], -0.060, 0.060, C.PODD)      # first link
			slab(p, I, a, d, k, ax, [[0.08, t + 0.14], [0.20 + r * 0.9, t + 0.12], [0.20 + r * 0.9, t - 0.03], [0.10, t - 0.01]], -0.048, 0.048, C.TAN.lightened(0.10))
			slab(p, I, a, d, k, ax, [[0.16 + r * 0.9, t + 0.13], [0.24 + r * 1.5, t * 0.72 + 0.09], [0.26 + r * 2.1, t * 0.30], [0.20 + r * 1.45, t * 0.62], [0.17 + r * 0.9, t - 0.03]], -0.065, 0.065, C.STEEL)      # hooked tip
			for c: Array in [[0.11, t + 0.05], [0.18 + r * 0.9, t + 0.03]]:
				var o: Vector3 = a + d * c[0] + k * c[1]
				L.rod(p, I, o - ax * 0.085, o + ax * 0.085, 0.052, C.rp(C.DARK), 12)
	L.rod(p, I, w + d * 0.26, w + d * 0.36, 0.030, C.rp(C.STEEL), 8)

# ---------------------------------------------------------------- work bay
## Where robot i lies: 0 low left, 1 high left, 2 low right, 3 high right. Head toward the nose.
static func bunk(i: int) -> Transform3D:
	return K.at(Vector3(-2.00, (-1.0 if i < 2 else 1.0) * 0.590, BUNK[i % 2]), PI)
static func cradle() -> Transform3D:      # robot under repair: back to the front wall, legs toward the ramp
	return K.at(Vector3(0.36, -0.50, FLOOR + 0.05), PI)

static func _bay(S, T, a: Dictionary, near: float) -> void:
	C.shade = 0.80
	var w := M.part(S, 0)
	var wc := Color8(58, 62, 68)
	var F := FLOOR
	C._wall(w, T, [Vector3(XT, -IW, F), Vector3(FW, -IW, F), Vector3(FW, IW, F), Vector3(XT, IW, F)], ZU, C.DARK.lightened(0.10))
	C._wall(w, T, [Vector3(FW, -IW, F), Vector3(FW, IW, F), Vector3(FW, IW, 1.60), Vector3(FW, 1.02, 1.68), Vector3(FW, 1.02, 1.98), Vector3(FW, -1.02, 1.98), Vector3(FW, -1.02, 1.68), Vector3(FW, -IW, 1.60)], -XU, wc)
	var co := M.part(S, 1)      # low coaming at the front of the bay, inside the cover
	M.prism(co, T, [Vector3(FW - 0.005, -0.955, 1.88), Vector3(FW - 0.005, 0.955, 1.88), Vector3(FW - 0.005, 0.95, 2.03), Vector3(FW - 0.005, 0.90, 2.11), Vector3(FW - 0.005, 0.43, 2.22), Vector3(FW - 0.005, -0.43, 2.22), Vector3(FW - 0.005, -0.90, 2.11), Vector3(FW - 0.005, -0.95, 2.03)], Vector3(0.09, 0, 0), C.rp(C.CREAM))
	for i in 3:
		M.dpoly(co, T, [Vector3(FW + 0.090, -0.36, 2.04 + i * 0.05), Vector3(FW + 0.090, 0.36, 2.04 + i * 0.05), Vector3(FW + 0.090, 0.36, 2.065 + i * 0.05), Vector3(FW + 0.090, -0.36, 2.065 + i * 0.05)], C.BLK, XU)
	# sled track down the middle
	var k := M.part(S, 0)
	for i in 15:
		L.bx(k, T, XT + 0.08 + i * 0.245, XT + 0.12 + i * 0.245, -0.26, 0.26, F, F + 0.012, C.rp(C.BROWN))
	for s: float in [-1.0, 1.0]:
		L.bx(k, T, XT + 0.02, 0.40, s * 0.285 - 0.015, s * 0.285 + 0.015, F, F + 0.045, C.rp(C.PODD))
	for s: float in [-1.0, 1.0]:
		if s == near:
			continue
		var ny := Vector3(0, -s, 0)
		for v: Array in [[IW, F, IW, 1.60], [IW, 1.60, 1.02, 1.68], [1.02, 1.68, 1.02, 1.98]]:
			C._wall(w, T, [Vector3(XT, s * v[0], v[1]), Vector3(FW, s * v[0], v[1]), Vector3(FW, s * v[2], v[3]), Vector3(XT, s * v[2], v[3])], ny, wc.lightened(0.05))
		var b := M.part(S, 0)
		for x: float in [-3.18, -2.05, -0.92, 0.30]:
			L.beam(b, T, Vector3(x, s * (IW - 0.015), F), Vector3(x, s * (IW - 0.015), 1.60), 0.06, 0.04, C.rp(C.BROWN))
			L.beam(b, T, Vector3(x, s * 1.005, 1.68), Vector3(x, s * 1.005, 1.97), 0.06, 0.04, C.rp(C.BROWN))
		L.rod(b, T, Vector3(BX0, s * 0.975, 1.90), Vector3(FW - 0.10, s * 0.975, 1.90), 0.022, C.rp(Color8(236, 242, 246) if a.get("light", true) else Color8(66, 70, 76)), 6)
	for i in 4:
		if (-1.0 if i < 2 else 1.0) != near or bool((a.get("cut", {}) as Dictionary).get("bunks", true)):
			if i in a.get("fold", []):      # upper rack swung up flat against the wall, so the lower one can be loaded from above
				var q := -1.0 if i < 2 else 1.0
				var c := Vector3(0, q * 0.885, BUNK[i % 2] - 0.04)
				_bunk(S, M.sub(M.sub(T, c, 0.0, 0.0, -q * deg_to_rad(84.0)), -c), i)
			else:
				_bunk(S, T, i)
	_bin(S, T, f(a, "fill"))
	_cradle(S, T)
	_winch(S, T)
	_spares(S, T)
	C.shade = OUT

static func _bunk(S, T, i: int) -> void:
	var s := -1.0 if i < 2 else 1.0
	var z: float = BUNK[i % 2]
	var p := M.part(S, 1)
	var y0 := 0.325
	var y1 := 0.885
	ybx(p, T, BX0, BX1, s, y0, y1, z - 0.065, z - 0.020, Color8(74, 79, 86), Vector3(0.01, 0.01, 0.01))
	for v: Array in [[-3.06, -2.42], [-2.38, -1.72], [-1.68, -1.04]]:      # pads: legs, back, head
		ybx(p, T, v[0], v[1], s, y0 + 0.05, y1 - 0.04, z - 0.022, z, C.DARK.lightened(0.10), Vector3(0.02, 0.02, 0.01))
	L.rod(p, T, Vector3(BX0, s * y0, z - 0.03), Vector3(BX1, s * y0, z - 0.03), 0.026, C.rp(C.PODD), 8)
	for x: float in [BX0 + 0.03, BX1 - 0.03]:
		L.rod(p, T, Vector3(x, s * y0, z - 0.03), Vector3(x, s * 0.89, z - 0.03), 0.022, C.rp(C.PODD), 8)
		if i % 2 == 0:
			L.beam(p, T, Vector3(x, s * y0, FLOOR), Vector3(x, s * y0, BUNK[1] - 0.03), 0.045, 0.045, C.rp(C.BROWN))
	# lead from the wall that keeps the memory core alive
	C.hose(p, T, [Vector3(-1.10, s * 0.88, z + 0.34), Vector3(-1.16, s * 0.82, z + 0.36), Vector3(-1.30, s * 0.74, z + 0.26)], 0.013, C.BLK, 5)
	ybx(p, T, -1.20, -1.04, s, 0.84, 0.90, z + 0.28, z + 0.42, C.DARK)
static func strap(S, T, i: int, x: float, h: float) -> void:      # belt over a robot in bunk i
	var s := -1.0 if i < 2 else 1.0
	var z: float = BUNK[i % 2]
	var p := M.part(S, 2)
	var q := [Vector3(x, s * 0.33, z - 0.01), Vector3(x, s * 0.42, z + h * 0.8), Vector3(x, s * 0.52, z + h), Vector3(x, s * 0.71, z + h), Vector3(x, s * 0.81, z + h * 0.8), Vector3(x, s * 0.88, z)]
	for k in q.size() - 1:
		L.beam(p, T, q[k], q[k + 1], 0.055, 0.014, C.rp(C.OCHRE.darkened(0.2)))
	L.bx(p, T, x - 0.045, x + 0.045, minf(s * 0.58, s * 0.66), maxf(s * 0.58, s * 0.66), z + h, z + h + 0.022, C.rp(C.STEEL))

## Glass-sided parts bin on the right wall, open at the top so the arms and pickers can drop pieces in.
const BIN := [-0.84, 0.10, 0.44, 0.90, 1.56]      # x, x, y, y, top
static func _bin(S, T, fill: float) -> void:
	var p := M.part(S, 1)
	var F := FLOOR
	var gc := Color(0.55, 0.62, 0.70, 0.13)
	for x: float in [BIN[0], BIN[1]]:
		for y: float in [BIN[2], BIN[3] - 0.02]:
			L.beam(p, T, Vector3(x, y, F), Vector3(x, y, BIN[4]), 0.045, 0.045, C.rp(C.PODD))
		L.beam(p, T, Vector3(x, BIN[2], BIN[4]), Vector3(x, BIN[3], BIN[4]), 0.045, 0.045, C.rp(C.PODD))
		L.beam(p, T, Vector3(x, BIN[2], F + 0.06), Vector3(x, BIN[3], F + 0.06), 0.045, 0.10, C.rp(C.TAN))
	L.beam(p, T, Vector3(BIN[0], BIN[2], BIN[4]), Vector3(BIN[1], BIN[2], BIN[4]), 0.045, 0.045, C.rp(C.PODD))
	L.beam(p, T, Vector3(BIN[0], BIN[2], F + 0.06), Vector3(BIN[1], BIN[2], F + 0.06), 0.045, 0.10, C.rp(C.TAN))
	var g := M.part(S, 3)
	M.dpoly(g, T, [Vector3(BIN[0], BIN[2] - 0.024, F + 0.12), Vector3(BIN[1], BIN[2] - 0.024, F + 0.12), Vector3(BIN[1], BIN[2] - 0.024, BIN[4] - 0.03), Vector3(BIN[0], BIN[2] - 0.024, BIN[4] - 0.03)], gc, Vector3(0, -1, 0))
	M.dpoly(g, T, [Vector3(BIN[0] - 0.024, BIN[2], F + 0.12), Vector3(BIN[0] - 0.024, BIN[3], F + 0.12), Vector3(BIN[0] - 0.024, BIN[3], BIN[4] - 0.03), Vector3(BIN[0] - 0.024, BIN[2], BIN[4] - 0.03)], gc, Vector3(-1, 0, 0))
	for i in 5:      # level marks
		var z := F + 0.20 + i * 0.12
		M.dpoly(g, T, [Vector3(BIN[1] - 0.10, BIN[2] - 0.026, z), Vector3(BIN[1] - 0.04, BIN[2] - 0.026, z), Vector3(BIN[1] - 0.04, BIN[2] - 0.026, z + 0.018), Vector3(BIN[1] - 0.10, BIN[2] - 0.026, z + 0.018)], Color8(130, 135, 143), Vector3(0, -1, 0))
	if fill > 0.0:      # small scrap at the bottom; whole limbs are laid on top by the scene
		var q := M.part(S, 1)
		for i in int(90 * fill):
			var c := Vector3(C.rng.randf_range(BIN[0] + 0.08, BIN[1] - 0.08), C.rng.randf_range(BIN[2] + 0.06, BIN[3] - 0.08), F + 0.05 + 0.48 * fill * C.rng.randf())
			var d := Vector3(C.rng.randf_range(-1, 1), C.rng.randf_range(-1, 1), C.rng.randf_range(-0.4, 0.4)).normalized() * C.rng.randf_range(0.03, 0.08)
			L.beam(q, T, c - d, c + d, C.rng.randf_range(0.03, 0.07), C.rng.randf_range(0.02, 0.05), C.rp([C.PODD, C.CREAM, C.TAN, C.STEEL.darkened(0.2)][i % 4]))

## Repair cradle on the left: reclined frame, and two slim arms on the front wall with a welder and a gripper.
static func _cradle(S, T) -> void:
	var p := M.part(S, 1)
	var o := cradle().origin
	L.bx(p, T, -0.72, 0.52, -0.86, -0.18, FLOOR, FLOOR + 0.05, C.rp(C.TAN), Vector3(0.02, 0.02, 0.01))
	L.beam(p, T, Vector3(o.x + 0.20, o.y, FLOOR + 0.06), Vector3(o.x + 0.42, o.y, FLOOR + 0.92), 0.24, 0.06, C.rp(Color8(82, 87, 95)))
	L.beam(p, T, Vector3(o.x + 0.45, o.y, FLOOR + 0.90), Vector3(FW, o.y, FLOOR + 0.90), 0.08, 0.06, C.rp(C.BROWN))
	for s: float in [-1.0, 1.0]:
		L.rod(p, T, Vector3(o.x + 0.36, o.y + s * 0.12, FLOOR + 0.62), Vector3(o.x + 0.30, o.y + s * 0.31, FLOOR + 0.62), 0.022, C.rp(C.PODD), 8)
static func slim_arm(S, T, a: Vector3, b: Vector3, c: Vector3, tip: Vector3) -> void:
	var p := M.part(S, 2)
	for v: Array in [[a, b, 0.032], [b, c, 0.026]]:
		L.rod(p, T, v[0], v[1], v[2], C.rp(C.CREAM.lightened(0.08)), 10)
	for v: Array in [[a, 0.055], [b, 0.046], [c, 0.036]]:
		C.ball(p, T, v[0], Vector3.ONE * v[1], C.PODD, 10)
	L.rod(p, T, c, c.lerp(tip, 0.7), 0.020, C.rp(C.PODD), 8)
	L.rod(p, T, c.lerp(tip, 0.6), tip, 0.008, C.rp(C.STEEL), 6)

const DRUM := Vector3(0.66, 0.0, 1.02)
static func _winch(S, T) -> void:
	var p := M.part(S, 1)
	L.bx(p, T, 0.50, 0.84, -0.14, 0.24, FLOOR, FLOOR + 0.06, C.rp(C.TAN))
	for y: float in [-0.12, 0.20]:
		L.bx(p, T, 0.52, 0.80, y - 0.02, y + 0.02, FLOOR + 0.05, FLOOR + 0.36, C.rp(C.CREAM), Vector3(0.04, 0, 0.04))
	L.rod(p, T, Vector3(DRUM.x, -0.10, DRUM.z), Vector3(DRUM.x, 0.18, DRUM.z), 0.085, C.rp(C.STEEL.darkened(0.25)), 16)
	for i in 7:
		L.rod(p, T, Vector3(DRUM.x, -0.09 + i * 0.038, DRUM.z), Vector3(DRUM.x, -0.066 + i * 0.038, DRUM.z), 0.094, C.rp(C.STEEL), 16)
	L.bx(p, T, 0.56, 0.78, 0.22, 0.36, FLOOR + 0.08, FLOOR + 0.30, C.rp(C.DARK), Vector3(0.02, 0.02, 0.02))
static func cable(S, T, a := {}, to := Vector3.ZERO) -> void:      # winch line to a point in the world
	var p := M.part(S, 1)
	var I := flat(T)
	var Bd := bayf(T, a)
	var b := M.wm(Bd, DRUM + Vector3(-0.02, 0.0, 0.09))
	var h := M.wm(Bd, Vector3(XT + 0.02, 0.0, FLOOR + 0.06))
	L.rod(p, I, b, h, 0.011, C.rp(C.STEEL.lightened(0.15)), 6)
	L.rod(p, I, h, M.wm(T, to), 0.011, C.rp(C.STEEL.lightened(0.15)), 6)

static func _spares(S, T) -> void:      # rack on the front wall, right of the winch: two shelves; the scene hangs real limbs on it
	var p := M.part(S, 1)
	for z: float in [1.30, 1.72]:
		L.bx(p, T, FW - 0.20, FW - 0.01, 0.30, 0.98, z, z + 0.03, C.rp(C.OCHRE))
	L.bx(p, T, FW - 0.05, FW - 0.01, -0.80, -0.20, 1.60, 1.94, C.rp(C.DARK), Vector3(0, 0.02, 0.02))      # status panel
	for i in 4:
		M.dpoly(p, T, [Vector3(FW - 0.053, -0.74 + i * 0.13, 1.66), Vector3(FW - 0.053, -0.65 + i * 0.13, 1.66), Vector3(FW - 0.053, -0.65 + i * 0.13, 1.70 + 0.05 * ((i * 2) % 4)), Vector3(FW - 0.053, -0.74 + i * 0.13, 1.70 + 0.05 * ((i * 2) % 4))], Color8(130, 176, 190), -XU)

# ---------------------------------------------------------------- helpers it carries
## Picker: knee-high four-wheeled collector. F = on the ground, x forward. a.reach 0 = arm folded, 1 = gripper on the ground ahead; a.load = pieces in its tray.
static func picker(S, F, a: Dictionary) -> void:
	var p := M.part(S, 1)
	for x: float in [-0.19, 0.19]:
		for s: float in [-1.0, 1.0]:
			L.rod(p, F, Vector3(x, s * 0.135, 0.095), Vector3(x, s * 0.200, 0.095), 0.095, C.rp(C.DARK.darkened(0.2)), 16)
			C.disc(p, F, Vector3(x, s * 0.202, 0.095), Vector3(0, s, 0), 0.052, Color8(62, 65, 73), 12)
			C.disc(p, F, Vector3(x, s * 0.204, 0.095), Vector3(0, s, 0), 0.020, C.BLK, 8)
	L.bx(p, F, -0.29, 0.29, -0.13, 0.13, 0.07, 0.22, C.rp(C.TAN.lightened(0.08)), Vector3(0.04, 0.02, 0.03))
	# tray
	for v: Array in [[-0.29, 0.04, -0.17, -0.15], [-0.29, 0.04, 0.15, 0.17], [-0.29, -0.27, -0.17, 0.17], [0.02, 0.04, -0.17, 0.17]]:
		L.bx(p, F, v[0], v[1], v[2], v[3], 0.21, 0.34, C.rp(C.CREAM))
	L.bx(p, F, -0.28, 0.03, -0.16, 0.16, 0.21, 0.23, C.rp(C.DARK))
	if a.get("load", false):
		for i in 14:
			var c := Vector3(-0.13 + 0.10 * sin(i * 2.1), 0.10 * cos(i * 3.7), 0.27 + 0.007 * i)
			var d := Vector3(cos(i * 1.7), sin(i * 1.7), 0.2) * 0.055
			L.beam(p, F, c - d, c + d, 0.045, 0.035, C.rp([C.PODD, C.STEEL.darkened(0.2), C.CREAM][i % 3]))
	# head with one small eye
	L.bx(p, F, 0.17, 0.30, -0.075, 0.075, 0.22, 0.32, C.rp(C.CREAM.lightened(0.05)), Vector3(0.02, 0.02, 0.02))
	C.disc(p, F, Vector3(0.302, 0.0, 0.275), XU, 0.030, C.BLK, 12)
	C.disc(p, F, Vector3(0.305, 0.0, 0.275), XU, 0.015, C.rl(), 10)
	var r: float = a.get("reach", 0.0)
	var s0 := Vector3(0.10, 0.10, 0.26)
	var e := s0 + Vector3(-0.22, 0, 0.10).lerp(Vector3(0.20, 0, 0.20), r)
	var w := e + Vector3(0.24, 0, 0.02).lerp(Vector3(0.17, -0.06, -0.24), r)
	L.rod(p, F, s0 - ZU * 0.05, s0, 0.040, C.rp(C.PODD), 10)
	L.rod(p, F, s0, e, 0.022, C.rp(C.PODD), 8)
	L.rod(p, F, e, w, 0.018, C.rp(C.CREAM.lightened(0.1)), 8)
	for q: Vector3 in [s0, e, w]:
		L.rod(p, F, q - Vector3(0, 0.03, 0), q + Vector3(0, 0.03, 0), 0.028, C.rp(C.DARK), 10)
	var d2 := XU.lerp(Vector3(0.35, 0, -1), r).normalized()
	for s: float in [-1.0, 1.0]:
		L.rod(p, F, w, w + d2 * 0.05 + Vector3(0, s * 0.045, 0), 0.011, C.rp(C.STEEL), 6)
		L.rod(p, F, w + d2 * 0.05 + Vector3(0, s * 0.045, 0), w + d2 * 0.12 + Vector3(0, s * 0.020, 0), 0.010, C.rp(C.STEEL), 6)

## Sled: a shallow tub on two runners, pulled by the winch. F = on the ground, x toward the vehicle.
static func sled(S, F) -> void:
	var p := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		L.beam(p, F, Vector3(-1.02, s * 0.22, 0.025), Vector3(0.98, s * 0.22, 0.025), 0.05, 0.05, C.rp(C.STEEL.darkened(0.2)))
		L.beam(p, F, Vector3(0.98, s * 0.22, 0.025), Vector3(1.16, s * 0.16, 0.12), 0.05, 0.05, C.rp(C.STEEL.darkened(0.2)))
		L.beam(p, F, Vector3(-1.04, s * 0.275, 0.13), Vector3(1.04, s * 0.275, 0.13), 0.035, 0.10, C.rp(C.CREAM))
	L.bx(p, F, -1.04, 1.04, -0.27, 0.27, 0.05, 0.085, C.rp(C.TAN.lightened(0.06)))
	for x: float in [-1.04, 1.04]:
		L.beam(p, F, Vector3(x, -0.28, 0.13), Vector3(x, 0.28, 0.13), 0.035, 0.10, C.rp(C.CREAM))
	L.rod(p, F, Vector3(1.16, -0.17, 0.12), Vector3(1.16, 0.17, 0.12), 0.022, C.rp(C.PODD), 8)
