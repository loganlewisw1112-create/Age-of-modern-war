extends RefCounted
## A rocket strikes the front left, right on the ammunition locker. The rounds go off, but the weak wall panel gives way first: the blast goes out through the wall, the ceiling nozzles smother the fire, and the truck keeps driving.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const MV = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const X = V.X
const A = V.A
const C = V.C
const L = X.L
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 9.6
const H := 1.70        # it strikes
const B := 1.82        # the panel goes
const NOZ := 2.35      # nozzles open
const OUT := 3.75      # fire out
const PC := Vector3(7.575, -1.88, 2.78)      # middle of the panel
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: hit on the ammunition locker", "len": LEN, "loop": false, "cw": 350, "ch": 210, "px": 0.5, "py": 0.60, "K": 6, "views": [135, 100]}
static func speed(t: float) -> float:
	return V.path([[0.0, 8.0], [H, 8.0], [H + 0.5, 7.0], [H + 1.6, 7.2], [H + 4.5, 9.2], [LEN + 1.0, 10.2]], t)
static func curve(t: float) -> float:
	return 0.016 * V.ss(H + 0.15, H + 0.5, t) * (1.0 - V.ss(H + 0.7, H + 1.1, t)) - 0.016 * V.ss(H + 1.0, H + 1.4, t) * (1.0 - V.ss(H + 1.6, H + 2.0, t))
static func tab() -> Array:
	return V.drive("hit", LEN, speed, curve)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t)
const COOK := [2.02, 2.17, 2.38, 2.52, 2.80, 3.05]
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	if t > H and t < H + 0.05:
		o[4] -= 0.12
		o[0] -= 0.06
	if t > B and t < B + 0.09:
		o[4] -= 0.42
		o[0] += 0.16
		o[3] += 0.05
	for c: float in COOK:
		if t > c and t < c + 0.04:
			o[4] -= 0.09
	return o
static func springs(t: float) -> Array:
	return V.body("hit", tab(), t, more, 1.3)
static func hull(t: float) -> Transform3D:
	return V.hulls(tab(), t, ground(t), springs(t))[0]
static func on(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return hull(q) * p
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func squad(_t: float) -> Array:
	return []
## The hole where the panel was: burnt-out locker with its shelves, shutter still shut behind it.
static func hole(S: Array, t: float) -> void:
	var T := M.pose(Vector2.ZERO, 0.0)
	var p := M.part(S, 3)
	var n := Vector3(0, -1, 0)
	var y := -1.906
	var x0 := 7.055
	var x1 := 8.095
	var z0 := X.FL + 0.10
	var z1 := X.FL + 2.10
	var hot := exp(-0.9 * maxf(0.0, t - NOZ))
	var q := func(a: float, b: float, c: float, d: float, col: Color, o := 0.0) -> void: M.dpoly(p, T, [Vector3(a, y - o, c), Vector3(b, y - o, c), Vector3(b, y - o, d), Vector3(a, y - o, d)], col, n)
	var soot: Array = []
	for k in 16:
		var a := TAU * k / 16.0
		var h := FX.hs(k, 4.0)
		soot.append(Vector3(clampf(7.575 + cos(a) * (0.95 + 0.45 * h), 5.7, 8.22), y + 0.001, clampf(2.85 + sin(a) * (1.35 + 0.35 * h), 1.72, 4.22)))
	M.dpoly(p, T, soot, Color(0.03, 0.03, 0.035, 0.62), n)
	q.call(x0, x1, z0, z1, Color8(12, 12, 14))
	for i in 20:      # slats of the armoured shutter at the back, scorched
		var z := z0 + 0.06 + i * 0.094
		q.call(x0 + 0.10, x1 - 0.06, z, z + 0.070, Color8(27, 26, 27).lerp(Color8(196, 74, 22), hot * (0.35 + 0.4 * FX.hs(i, 2.0)) * (1.0 - i / 26.0)))
	for i in 4:      # shelves, bent down
		var z := X.FL + 0.28 + i * 0.46
		M.dline(p, T, Vector3(x0 + 0.02, y - 0.002, z), Vector3(7.5, y - 0.002, z - 0.10 - 0.06 * FX.hs(i, 7.0)), Color8(74, 70, 66), n)
		M.dline(p, T, Vector3(7.5, y - 0.002, z - 0.10 - 0.06 * FX.hs(i, 7.0)), Vector3(x1 - 0.02, y - 0.002, z + 0.02), Color8(74, 70, 66), n)
	var e := M.part(S, 3)      # torn strip left along the seam
	for k in 15:
		var h := FX.hs(k, 31.0)
		var side := k % 3
		var f := (k / 3 + 0.5) / 5.0
		var c := Vector3(x0 if side == 0 else (x1 if side == 1 else lerpf(x0, x1, f)), y, lerpf(z0, z1, f) if side < 2 else z1)
		var d := Vector3(0, 0, 1) if side < 2 else Vector3(1, 0, 0)
		var w := Vector3(-1, 0, 0) if side == 0 else (Vector3(1, 0, 0) if side == 1 else Vector3(0, 0, 1))
		M.prism(e, T, [c - d * (0.10 + 0.08 * h), c + d * (0.10 + 0.08 * h), c + w * (0.03 + 0.05 * h) + n * (0.07 + 0.13 * h)], n * 0.012, C.rp([C.TAN, C.PODD, C.CREAM][k % 3]))
## The panel in one piece: blown out flat, tumbling, skids to rest beside the road.
static func slab(S: Array, t: float) -> void:
	var d := t - B
	if d < 0.0:
		return
	var land := 1.02
	var u := minf(d, land)
	var k := u / land
	var vz := (0.10 - PC.z + 4.905 * land * land) / land
	var v := (V.van(tab(), B + 0.01) - V.van(tab(), B - 0.01)) / 0.02
	var s := 1.0 - exp(-2.2 * maxf(0.0, d - land))
	var p := PC + Vector3(v.x * 0.72 * u + 1.6 * s, -8.6 * u - 1.9 * s, vz * u - 4.905 * u * u + 0.12 * absf(sin(8.0 * (d - land))) * exp(-4.0 * maxf(0.0, d - land)) * float(d > land))
	var b := Basis(Z, 1.9 * k + 0.5 * s) * Basis(Vector3(1, 0, 0), (PI * 2.5) * k)
	var P: Array = []
	var T := M.pose(Vector2.ZERO, 0.0)
	X._ribs(M.part(P, 1), T, -1.0, 7.06, 8.09, X.FL + 0.10, X.FL + 2.10)
	L.bx(M.part(P, 1), T, 7.06, 8.09, -1.865, -1.84, X.FL + 0.10, X.FL + 2.10, C.rp(C.PODD))
	A.q(M.part(P, 2), T, [Vector3(7.10, -1.90, 2.62), Vector3(7.62, -1.90, 2.62), Vector3(7.62, -1.90, 3.06), Vector3(7.10, -1.90, 3.06)], Color.WHITE, Vector3(0, -1, 0), 0.010, true)
	V.V.scorch(P, 0, 0.6)
	var W := V.hulls(tab(), B, ground(B), springs(B))[0] as Transform3D
	var o := Transform3D(Basis.IDENTITY, back(B, t)) * Transform3D(W.basis, W.origin) * Transform3D(b, p) * Transform3D(Basis.IDENTITY, -PC)
	if (o * PC).length() < 21.0:
		V.put(S, P, o)
static func props(S: Array, _T: Dictionary, t: float) -> void:
	V.road(S, V.bend(0.0, -1.9, 200.0, 10.0, 0.0), ground(t), 0.0, 3.9, 46.0)
	var F: Array = V.rig(S, tab(), t, ground(t), springs(t), {}, V.steer(curve(t)))
	if t >= B:
		var n := S.size()
		hole(S, t)
		R._move(S, n, S.size(), F[0])
	elif t >= H:
		var n := S.size()
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), PC + Vector3(0, -0.026, 0), Vector3(0, -1, 0), 0.16, t - H, 3.0)
		R._move(S, n, S.size(), F[0])
	slab(S, t)
static func jet(S: Array, t: float) -> void:      # the locker burns out sideways through the hole
	var d := t - B
	if d < 0.0 or t > OUT + 0.3:
		return
	var k := maxf(1.0 - d / 0.9, 0.0) * 1.15
	for c: float in COOK:
		if t >= c and t < c + 0.35:
			k = maxf(k, 0.80 * (1.0 - (t - c) / 0.35))
	k = maxf(k, 0.30 * (1.0 - V.ss(NOZ + 0.4, OUT, t)))
	if k < 0.02:
		return
	var pt := M.part(S, 8)
	var X0 := hull(t)
	for j in 5:
		var h := FX.hs(j, floorf(t * 22.0))
		var o := X0 * Vector3(7.20 + 0.19 * j, -1.90, 2.1 + 1.25 * FX.hs(j, 9.0))
		var e := X0.basis * Vector3(-0.35 - 0.3 * h, -1.0, 0.22 + 0.25 * h) * (1.8 + 6.4 * k) * (0.7 + 0.5 * h) * minf(1.0, k * 2.4)
		for q: Array in [[0.78, 1.0, Color(1.0, 0.34, 0.07, 0.17)], [0.50, 0.78, Color(1.0, 0.60, 0.18, 0.22)], [0.26, 0.52, Color(1.0, 0.94, 0.70, 0.30)]]:
			var c: Color = q[2]
			c.a *= minf(1.0, 0.4 + k)
			var w := float(q[0]) * (0.40 + 0.95 * k)
			FX.tubes(pt, [o, o + e * 0.35 * float(q[1]), o + e * 0.75 * float(q[1]), o + e * float(q[1])], [w * 0.6, w, w * 0.8, 0.04], [c, c, c, Color(c.r, c.g * 0.7, c.b * 0.6, 0.0)])
static func fog(S: Array, t: float) -> void:      # white extinguishing cloud pours out of the hole, then grey steam
	var st := 0.045
	for k in 46:
		var b := (floorf(t / st) - k) * st
		if b < NOZ + 0.12 or b > NOZ + 5.2:
			continue
		var d := t - b
		var i := int(roundf(b / st))
		var h := FX.hs(i, 2.0)
		var h2 := FX.hs(i, 6.0)
		var full := 1.0 - V.ss(NOZ + 1.7, NOZ + 3.0, b)
		var o: Vector3 = hull(b) * Vector3(7.12 + 0.9 * h, -1.92, 1.95 + 1.75 * h2) + back(b, t)
		var v := Vector3(2.6 * full, -(1.2 + 3.2 * full) * (0.7 + 0.6 * h), 0.30 + 0.5 * h2 - 0.5 * full)
		var c := o + v * (1.0 - exp(-1.9 * d)) / 1.9 + Z * 0.25 * d
		c.z = maxf(c.z, 0.35)
		var g := lerpf(0.52, 0.90, full)
		FX.soft(M.part(S, 8), c, 0.26 + 0.80 * (1.0 - exp(-1.3 * d)) * (0.7 + 0.5 * h), Color(g, g, g * 1.01, lerpf(0.24, 0.56, full) * maxf(0.0, 1.0 - d / 2.05)))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.22)
	V.exhaust(S, tab(), ground, t)
	var hitp: Vector3 = on(PC).call(H)
	MV.rocket(S, T, t, H, Vector3(16.0, -34.0, 2.4), hitp, back(H, t))
	FX.blast(S, T, hitp + back(H, t), t - H, 0.40, {"air": true})
	FX.blast(S, T, (on(PC + Vector3(0, -0.9, 0.1)).call(B) as Vector3) + back(B, t), t - B, 1.55, {"air": true})
	jet(S, t)
	V.NM.scraps(S, T, on(PC).call(B), Vector3(0.3, -1.1, 0.1), t - B, 16, 5.0, back(B, t), 1.1)
	for i in COOK.size():
		var c: float = COOK[i]
		var p: Vector3 = on(PC + Vector3(0.3 * (FX.hs(i, 3.0) - 0.5), -0.5, 0.8 * (FX.hs(i, 5.0) - 0.5))).call(c)
		if t >= c and t < c + 0.09:
			R.flash(S, on(PC + Vector3(0, -0.3, 0)).call(t), t - c, 0.55, 0.09)
		R.sparks(S, T, p + back(c, t), t - c, 16, 8.5, Vector3(0.1, -1.0, 0.25), 0.55, i + 3)
		for j in 5:      # rounds that go off and whip away
			var d := t - c - 0.015 * j
			if d < 0.0 or d > 0.5:
				continue
			var v := Vector3(1.6 * (FX.hs(j, i + 1.0) - 0.4), -1.0, 0.9 * FX.hs(j, i + 4.0) - 0.15).normalized() * (34.0 + 20.0 * FX.hs(j, i + 6.0))
			var a := p + back(c, t) + v * d - Z * 3.0 * d * d
			if a.z > 0.05:
				M.dline(M.part(S, 8), T, a, a - v * 0.028, Color(1.0, 0.72, 0.30, 0.9 * (1.0 - d / 0.5)), Vector3.ZERO)
	fog(S, t)
	var d := t - B - 1.02
	for k in 4:
		var c := back(B, t) + (V.hulls(tab(), B, ground(B), springs(B))[0] as Transform3D) * Vector3(PC.x + 5.9 + 0.5 * k, -10.6, 0.05)
		R.dust(S, Vector3(c.x, c.y, 0.05), d - 0.03 * k, 0.55, Vector3(0.4, -0.5, 0), 1.0)
