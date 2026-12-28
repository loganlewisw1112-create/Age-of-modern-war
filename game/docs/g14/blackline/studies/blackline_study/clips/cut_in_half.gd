extends RefCounted
## A cannon shell takes the waist out. The legs stay standing, sway, and only then buckle; the torso lands on its face, hauls itself one arm's length toward its rifle, gets its fingers on it, and dies. From R.combat().
## The legs are the pose; everything from the ribs up is moved by "xf" from the place the rig puts it to the place where it really is.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const C = preload("collapse.gd")
const LEN := 3.9
const HIT := 0.12
const LAND := 0.60
const BUCKLE := 1.02
const Z := Vector3(0, 0, 1)
const WAIST := Vector3(-0.03, 0.02, 1.10)
static var path: Array = []

static func info() -> Dictionary:
	return {"title": "Cut in half", "len": LEN, "loop": false, "cw": 74, "ch": 42, "px": 0.42, "py": 0.66}

static func bq(v: Vector3) -> Basis:
	return Basis(Z, v.x) * Basis(Vector3(0, 1, 0), -v.y) * Basis(Vector3(1, 0, 0), v.z)

static func tf(F: Dictionary) -> Transform3D:
	return Transform3D(Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Z)), B.bp(F, Vector3.ZERO))

static func chest0() -> Transform3D:
	return tf(R.frames(R.combat()).chest)

# ------------------------------------------------ the torso, in the world
static func pullw(t: float) -> float:      # one haul forward on the left forearm
	return H.trk([[1.62, 0.0], [1.74, 0.05], [2.06, 1.0], [2.14, 0.97]], t)

static func torso(t: float) -> Transform3D:
	var X0 := chest0()
	if t <= HIT:
		return X0
	var d := t - HIT
	var L := LAND - HIT
	var s := minf(d / L, 1.0)
	var end := Vector3(0.36, -0.52, 0.170)
	var o := X0.origin.lerp(end, s)
	o.z = X0.origin.z + (end.z - X0.origin.z) * s * s + 0.17 * 4.0 * s * (1.0 - s) * 0.5
	if d > L:
		var e := d - L
		o += Vector3(0.060, -0.030, 0) * R.ss(0.0, 0.30, e)
		o.z = end.z + 0.030 * sin(PI * clampf(e / 0.16, 0.0, 1.0)) - 0.008 * R.ss(0.16, 0.4, e)
	var pl := pullw(t)
	o += Vector3(0.150, 0.012, 0.0) * pl + Vector3(0, 0, 0.030) * sin(PI * clampf((t - 1.66) / 0.46, 0.0, 1.0))
	var lift: float = H.trk([[1.20, 0.0], [1.50, 1.0], [2.10, 0.9], [2.95, 0.75], [3.12, 0.0, "x"]], t)
	var v: Vector3 = H.trk([[HIT, Vector3(0.36, -0.46, 0.0)], [HIT + 0.07, Vector3(0.10, -0.52, 0.30)], [HIT + 0.28, Vector3(-0.12, -1.05, 0.34)], [LAND + 0.01, Vector3(-0.14, -1.68, 0.10), "x"], [LAND + 0.09, Vector3(-0.13, -1.55, 0.02)], [LAND + 0.18, Vector3(-0.13, -1.62, 0.04), "x"]], t)
	v += Vector3(0.10 * pl, 0.20 * lift, -0.10 * lift + 0.14 * sin(PI * clampf((t - 1.66) / 0.50, 0.0, 1.0)))
	return Transform3D(bq(v), o)

static func gunhold(t: float) -> Array:      # [butt, bore, up] until the hands lose it
	var X := torso(t) * chest0().affine_inverse()
	var c := R.combat()
	return [X * (c.rp as Vector3), X.basis * (c.rd as Vector3), X.basis * Z]

static func drop() -> Array:
	if path.is_empty():
		var b := C.gx(gunhold(HIT + 0.06))
		path = C.sim(b, Vector3(1.75, -0.50, 0.95), Vector3(-2.4, 1.2, 0.35), C.gun_pts(), Vector3(0.45, 0.034, 0.10), LEN, 0.20, 0.60)
	return path

static func gunx(t: float) -> Transform3D:
	return C.gx(gunhold(t)) if t < HIT + 0.06 else C.at(drop(), t - HIT - 0.06)

static func legs(t: float) -> Dictionary:
	var u := 0.0
	if t > HIT:
		u = 0.42 + (t - BUCKLE) if t > BUCKLE else 0.0
	var a := R.full(R.combat())
	var p := a
	if t > HIT:
		# stand: knocked to its left, rocks back, a long slow sway with nothing on top
		var d := t - HIT
		var w := R.ss(0.0, 0.06, d)
		var k := exp(-d / 0.10) * minf(1.0, d / 0.03)
		p = R.full(C.body(maxf(u, 0.42)))
		var m := R.ss(BUCKLE - 0.30, BUCKLE, t)
		var pel: Vector3 = Vector3(-0.055, 0.0, 0.945) + Vector3(-0.02, -0.050, -0.030) * k + Vector3(0.018 * sin(d * 6.5), 0.030 * sin(d * 5.2 + 0.4), -0.006) * w * (1.0 - m)
		var ang := Vector3(0.24 + 0.06 * sin(d * 5.0) * w, -0.16 + 0.10 * k + 0.06 * sin(d * 6.0) * w, -0.12 * k + 0.05 * sin(d * 5.2) * w)
		if t < BUCKLE:
			p.pel = pel.lerp(p.pel, m)
			p.pB = bq(ang).slerp(p.pB, m)
			p.cl = "flat"
			p.cr = "flat"
	return p

static func pose(t: float) -> Dictionary:
	if t <= HIT:
		return R.combat()
	var c := R.full(R.combat())
	var p := legs(t)
	p.erase("cB")
	p.erase("hB")
	for k in ["cyaw", "cpitch", "croll", "hyaw", "hpitch", "hroll", "hoff", "polel", "poler", "lgrip"]:
		p[k] = c[k]
	var W := torso(t)
	# head: whips, lies, then lifts to find the gun, sinks
	var hv: Vector3 = H.trk([[HIT, Vector3(0.02, -0.20, 0.16)], [HIT + 0.09, Vector3(0.20, 0.30, 0.40)], [0.42, Vector3(-0.05, -0.55, 0.20)], [LAND + 0.04, Vector3(-0.25, -1.30, 0.10), "x"], [LAND + 0.14, Vector3(-0.30, -1.10, 0.20)], [0.95, Vector3(-0.32, -1.20, 0.25)], [1.28, Vector3(-0.32, -1.20, 0.25)],
		[1.50, Vector3(0.10, -0.42, 0.05)], [2.2, Vector3(0.24, -0.50, 0.05)], [2.90, Vector3(0.24, -0.58, 0.10)], [3.08, Vector3(0.05, -1.25, 0.28), "x"], [3.16, Vector3(0.03, -1.17, 0.31)], [3.26, Vector3(0.02, -1.23, 0.33)]], t)
	var V := tf(R.frames(p).chest)      # where the rig has the ribs
	var X := W * V.affine_inverse()
	p.hB = X.basis.transposed() * bq(hv)
	p.hoff = X.basis.transposed() * (H.trk([[HIT, X.basis * (c.hoff as Vector3)], [HIT + 0.12, Vector3(0, 0, 0)]], t) as Vector3)
	var G := gunx(t)
	p.rp = G * -C.GC
	p.rd = G.basis.x
	p.ru = G.basis.z
	# hands, worked out in the world and brought back through X
	var sr: Vector3 = W * Vector3(-0.005, 0.222, 0.300)
	var sl: Vector3 = W * Vector3(-0.005, -0.222, 0.300)
	var grip: Dictionary = R.grip(p, "rifle", "r")
	var gl: Dictionary = R.grip(p, "rifle", "l")
	var go: Vector3 = (grip.p as Vector3) + Vector3(-0.055, 0.03, 0.035)      # hand laid over the grip
	go.z = maxf(go.z, 0.065)
	var limp := Vector3(0.40, 0.26, 0)
	var r0: Vector3 = sr + (H.trk([[HIT, (grip.p as Vector3) - sr], [HIT + 0.10, Vector3(0.36, 0.20, -0.10)], [0.42, Vector3(0.30, 0.34, 0.12)], [LAND + 0.06, Vector3(0.34, 0.30, -0.08), "x"], [LAND + 0.2, limp]], t) as Vector3)
	# the reach: out along the ground, falls short, the body follows, the fingers get there
	var rw: float = H.trk([[1.36, 0.0], [1.50, 0.25], [1.66, 0.78], [1.78, 0.74], [2.12, 0.80], [2.42, 1.0], [2.50, 0.985], [2.60, 1.0]], t)
	var wr := r0.lerp(go, rw) + Vector3(0, 0, 0.075) * sin(PI * clampf((t - 1.38) / 0.34, 0.0, 1.0)) + Vector3(0, 0, 0.045) * sin(PI * clampf((t - 2.12) / 0.30, 0.0, 1.0))
	wr += Vector3(-0.028, 0.02, 0) * H.trk([[2.98, 0.0], [3.16, 1.0]], t)
	wr.z = maxf(wr.z, 0.045)
	if (wr - sr).length() > 0.600:
		wr = sr + (wr - sr).normalized() * 0.600
	var l0: Vector3 = sl + (H.trk([[HIT, (gl.p as Vector3) - sl], [HIT + 0.10, Vector3(0.30, -0.26, 0.05)], [0.42, Vector3(0.10, -0.44, 0.16)], [LAND + 0.06, Vector3(0.12, -0.40, -0.04), "x"], [1.18, Vector3(0.12, -0.40, -0.1)], [1.50, Vector3(0.38, -0.10, -0.1)], [1.66, Vector3(0.38, -0.09, -0.1)]], t) as Vector3)
	var plant: Vector3 = (torso(1.66) * Vector3(-0.005, -0.222, 0.300)) + Vector3(0.38, -0.09, 0)
	var wl := l0.lerp(plant, R.ss(1.60, 1.66, t))      # it does the pulling: planted while the body moves
	wl.z = maxf(wl.z * (1.0 - R.ss(1.30, 1.50, t)), 0.052)
	var I := X.affine_inverse()
	var near := R.ss(1.36, 1.66, t)
	var claw: float = H.trk([[LAND, 0.45], [1.36, 0.45], [1.60, 0.10], [2.10, 0.12], [2.40, 0.05], [2.62, 0.72], [2.95, 0.72], [3.16, 0.40]], t)
	var rx := Vector3(0.75, 0.45, -0.25).lerp((grip.p as Vector3) + Vector3(0.10, 0.02, -0.02) - wr if rw > 0.9 else Vector3(1.0, 0.10, -0.06), near).normalized()
	p.rh = {"p": I * wr, "x": I.basis * rx, "z": I.basis * Vector3(0.05, 0.1, 1), "curl": claw}
	p.lh = {"p": I * wl, "x": I.basis * Vector3(0.85, 0.40, -0.10), "z": I.basis * Vector3(0.05, 0, 1), "curl": 0.40 + 0.35 * pullw(t) * (1.0 - R.ss(2.9, 3.1, t))}
	var pr := Vector3(0.0, 1.0, 0.35).lerp(Vector3(0.0, 1.0, 0.55), near)
	p.poler = I.basis * pr
	p.polel = I.basis * Vector3(-0.35, -1.0, 0.45)
	if t < HIT + 0.05:
		p.rh = ["rifle", p.rh, R.ss(HIT, HIT + 0.05, t)]
		p.lh = ["rifle", p.lh, R.ss(HIT, HIT + 0.05, t)]
	p.xf = {"chest": X, "head": X, "arml": X, "armr": X}
	p.hide = ["belly"]
	var fl: float = R.curve([[HIT, 1.0], [HIT + 0.02, 0.1], [0.20, 0.9], [LAND, 0.7], [LAND + 0.03, 0.0], [0.86, 0.0], [0.90, 0.5], [0.94, 0.05], [1.20, 0.1], [1.26, 0.85], [2.6, 0.80], [2.74, 0.25], [2.80, 0.65], [2.96, 0.45], [3.04, 0.05], [3.20, 0.0], [3.30, 0.30], [3.36, 0.0]], t)
	p.lit = fl
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := t - HIT
	if d < 0.0:
		if d > -0.03:
			R.streak(R.M.part(S, 8), T, WAIST + Vector3(0.3, 1.9, 0.05), WAIST + Vector3(0.1, 0.5, 0.02), 0.022)
		return
	var p := pose(t)
	var W := torso(t)
	var P: Dictionary = R.frames(p, T).pelvis
	# what the waist was: struts, spine and hoses on both halves
	var pt := R.M.part(S, 4)
	var hoses := func(o: Array, dir: Vector3, lag: Vector3, n0: int) -> void:
		for i in o.size():
			var a: Vector3 = o[i]
			var L := 0.10 + 0.035 * ((i * 5 + n0) % 4)
			var m := a + dir * L * 0.6 + Vector3(0, 0, 0.01)
			var e := a + dir * L + Vector3(0, 0, -0.07 - 0.012 * (i % 3)) - lag
			m.z = maxf(m.z, 0.015)
			e.z = maxf(e.z, 0.010)
			B.cable(pt, T, [a, m, e], 0.0095 if i % 2 == 0 else 0.0065, [B.CB, R.flat(Color8(150, 40, 30)), B.CB, B.ST][i % 4])
	var pd: Vector3 = B.bd(P, Z)
	B.rod(pt, P, Vector3(-0.02, 0, 0.08), Vector3(-0.025, 0.012, 0.185), 0.036, B.FR, 8, 0.024)
	B.rod(pt, P, Vector3(-0.025, 0.012, 0.185), Vector3(-0.012, 0.030, 0.235), 0.014, B.ST, 6, 0.004)
	for s: float in [-1.0, 1.0]:
		B.rod(pt, P, Vector3(0.045, s * 0.085, 0.09), Vector3(0.050, s * 0.100, 0.155 + 0.03 * s), 0.011, B.ST)
	var lp: Vector3 = (P.pos as Vector3) - (R.frames(pose(t - 0.06)).pelvis.pos as Vector3)
	hoses.call([B.bp(P, Vector3(0.05, 0.05, 0.10)), B.bp(P, Vector3(0.04, -0.07, 0.10)), B.bp(P, Vector3(-0.05, 0.06, 0.10)), B.bp(P, Vector3(-0.05, -0.05, 0.10))], pd * 0.9, lp, 0)
	var F := B.fx(T, W.origin, W.basis.x, W.basis.z)
	B.rod(pt, F, Vector3(-0.02, 0, 0.03), Vector3(-0.03, -0.012, -0.095), 0.034, B.FR, 8, 0.022)
	B.rod(pt, F, Vector3(-0.03, -0.012, -0.095), Vector3(-0.022, -0.036, -0.150), 0.013, B.ST, 6, 0.004)
	var lt := (W.origin - torso(t - 0.06).origin).limit_length(0.10)
	hoses.call([W * Vector3(0.05, 0.06, 0.02), W * Vector3(0.045, -0.06, 0.02), W * Vector3(-0.05, 0.04, 0.02), W * Vector3(-0.05, -0.06, 0.02), W * Vector3(0.0, 0.07, 0.02)], -W.basis.z * 1.1, lt, 1)
	# the shell
	R.flash(S, WAIST, d, 0.62, 0.11)
	R.sparks(S, T, WAIST, d, 26, 5.0, Vector3(-0.1, -1.0, 0.35), 0.55, 1)
	R.sparks(S, T, WAIST, d - 0.01, 14, 3.2, Vector3(0.3, 0.9, 0.5), 0.45, 2)
	var pf := R.M.part(S, 8)
	if d < 1.1:
		var g := d / 1.1
		for j in 10:
			var a := j * 2.399
			var e := 1.0 - pow(1.0 - g, 3.0)
			R.puff(pf, WAIST + Vector3(0.30 * cos(a) * e, -0.75 * e * (0.3 + 0.08 * j) + 0.10 * sin(a), 0.22 * sin(a) * e + 0.40 * g), 0.07 + 0.20 * e, Color(0.21, 0.20, 0.20, 0.20 * (1.0 - g)))
	var dark := R.flat(Color8(48, 51, 58))
	for i in 12:
		var h := fposmod(sin(i * 12.98 + 3.0) * 43758.5, 1.0)
		var h2 := fposmod(h * 9.7, 1.0)
		var b := R.bounce(WAIST, Vector3((h - 0.4) * 2.4, -1.0 - 2.8 * h2, 0.8 + 2.4 * h), d, 0.012, 0.45, 0.30, h * 6.0, 18.0)
		R.M.cyl(pf, T, b[0], b[1], 0.012 + 0.012 * h, 0.020 + 0.030 * h2, 4, dark, {"edge": false})
	# both stumps spit; oil creeps out from under the torso
	for q: Array in [[0.10, 0, 8], [0.26, 1, 7], [0.55, 0, 9], [0.78, 0, 7], [1.06, 1, 8], [1.42, 1, 6], [1.90, 1, 7], [2.38, 0, 5], [2.86, 1, 5]]:
		var t0: float = HIT + float(q[0])
		var e := d - float(q[0])
		if e >= 0.0 and e < 0.36:
			var at: Vector3 = B.bp(R.frames(pose(t0)).pelvis, Vector3(0, 0, 0.18)) if q[1] == 0 else torso(t0) * Vector3(-0.02, 0, -0.10)
			R.sparks(S, T, at, e, q[2], 1.9, (pd if q[1] == 0 else -W.basis.z) + Vector3(0, 0, 0.5), 0.34, int(q[2]) + int(t0 * 10.0))
			if e < 0.07:
				R.puff(pf, at, 0.060, Color(0.72, 0.85, 1.0, 0.36))
	if t > LAND + 0.1:
		var g := R.ss(LAND + 0.1, 3.2, t)
		var o: Vector3 = torso(LAND + 0.3) * Vector3(0.0, 0.0, -0.06)
		var pool: Array = []
		for i in 14:
			var a := i * TAU / 14.0
			pool.append(Vector3(o.x + cos(a) * 0.19 * g * (1.0 + 0.25 * sin(i * 2.7)), o.y + sin(a) * 0.15 * g * (1.0 + 0.25 * cos(i * 3.9)), 0.004))
		R.M.dpoly(R.M.part(S, 0), T, pool, Color(0.05, 0.05, 0.06, 0.55), Z)
	C.dust(S, Vector3(0.62, -0.55, 0.02), t - LAND, 0.30, Vector3(0.08, -0.08, 0), 0.75)
	C.dust(S, Vector3(0.18, 0.18, 0.02), t - BUCKLE - 0.34, 0.16)
	C.dust(S, Vector3(0.30, 0.35, 0.02), t - BUCKLE - 0.98, 0.22, Vector3(0, 0.1, 0), 0.75)
	R.smoke(S, B.bp(P, Vector3(0, 0, 0.16)), t, 0.060, 7.0, Color(0.24, 0.24, 0.26, 0.26), 0.55, HIT + 0.05)
	R.smoke(S, W * Vector3(0, 0, -0.08), t + 0.05, 0.045, 6.0, Color(0.26, 0.26, 0.28, 0.20), 0.45, HIT + 0.05)
