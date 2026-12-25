extends RefCounted
## BLACKLINE slim jetpack: a black blade between the shoulders. It only brakes a fall (about 1 s of burn), then the latches snap and it is thrown away.
##   const J = preload("../jetpack.gd")
## A pack is a Transform3D X: origin on the spine between the shoulder blades, x forward (into the back), y right, z up. Metres. 0.51 tall, 0.37 wide, 0.10 deep.
## WORN      J.worn(p)            X of the pack on pose p, "root" included (world space, the same space R.build draws in)
##           J.build(S, T, X, o)  draws it. o: burn 0..1 or [left, right] | vec = way the jet blows, WORLD direction or [left, right] (default straight out of the pack; the bells turn, 40 degrees at most)
##                                | lit 0..1 status light | beacon 0..1 wide red glow for a pack flying free | latch 0 shut .. 1 thrown open | hot 0..1 bells still glowing (default = burn) | t seconds (flicker) | flame false = no fire (draw it elsewhere)
##           Draw it from effects(); for a shadow draw it again in props() and hand it to K.shadow_only.
## THRUST    J.down(X, splay)     world vectors [left, right] that blow straight down, splayed outwards by splay rad: the usual vec for a descent.
##           J.trail(S, X_at, t, t0, t1, n)   thin smoke left in the air by a burn from t0 to t1. X_at = Callable(time) -> X
##           J.scorch(S, ground point, h, burn, t)   dust pushed out where the jets reach the ground, h = height of the bells
## LET GO    J.toss(X0, v, w, secs) -> Array of X at 120 Hz: real rigid body (gravity, hits, bounce, slide, roll, rest). X0 = J.worn(pose at release).
##           J.kick(X0, vel, side) -> [v, w] of the usual release: spring charge throws it up and back off the shoulders. vel = speed of the robot then, side -1..1 = which way it falls
##           J.at(list, age) -> X    Cache the list in a static var.   J.pop(S, T, X0, age) the two latch flashes and the puff of the charge
##           J.smolder(S, X, age, t, life)   smoke from the hot bells of a pack that lies there; J.light(age) its status light: blinks and dies
## TIMES that look right: latch 0 to 1 in 0.05 s, release right after it, light dead 2.2 s later, smoke for 6-8 s.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")
const K = preload("veh_kit.gd")
const FX = preload("ship_fx.gd")
const BIG := Vector3(1.12, 1.26, 1.24)      # drawn small, then grown by this; the claws keep their size because the shoulders do
const SEAT := Vector3(-0.152, 0, 0.202)      # on the chest frame
const COM := Vector3(-0.050, 0, 0.013)
const BELL := Vector3(-0.047, 0.088, -0.118)      # gimbal of the right bell
const BL := 0.066                      # bell length
const HINGE := Vector3(-0.020, 0.104, 0.183)
const Z := Vector3(0, 0, 1)
static var DK := B.ramp([[11, 11, 13], [20, 21, 24], [31, 32, 36], [45, 47, 53], [66, 69, 76], [140, 146, 156]])
static var SH := B.ramp([[16, 17, 19], [30, 31, 35], [45, 47, 53], [64, 67, 75], [90, 95, 104], [172, 178, 188]])
static var HI := B.ramp([[20, 21, 24], [38, 40, 45], [58, 61, 68], [84, 88, 97], [116, 121, 131], [200, 206, 215]])
const EM := {"edge": false}

# ---------------------------------------------------------------- where it sits
static func worn(p: Dictionary) -> Transform3D:
	var F: Dictionary = R.frames(p).chest
	var X := Transform3D(Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Z)), B.bp(F, SEAT))
	return (p.root as Transform3D) * X if p.has("root") else X

static func down(X: Transform3D, splay := 0.12) -> Array:
	var y := X.basis.y
	y = (y - Z * y.z).normalized()
	var a := -X.basis.x * 0.10
	return [(-Z - y * splay + a).normalized(), (-Z + y * splay + a).normalized()]

## Direction of bell s in pack space, turned at most 40 degrees off the pack's own axis.
static func aim(X: Transform3D, vec, s: float) -> Vector3:
	var d := Vector3(-0.10, s * 0.10, -1).normalized()
	if vec == null:
		return d
	var w: Vector3 = vec[0 if s < 0.0 else 1] if vec is Array else vec
	w = (X.basis.inverse() * w).normalized()
	var a := d.angle_to(w)
	return w if a < 0.70 else d.slerp(w, 0.70 / a)

static func bell(s: float) -> Vector3:      # middle of the gimbal, real size
	return Vector3(BELL.x, BELL.y * s, BELL.z) * BIG

# ---------------------------------------------------------------- drawing
static func build(S: Array, T: Dictionary, X: Transform3D, o := {}) -> void:
	var lit0 := B.lit
	B.lit = float(o.get("lit", 1.0))
	B.rng.seed = 23
	var F := B.fx(T, X.origin, X.basis.x, X.basis.z)
	var pt := M.part(S, 3)
	var pc := M.part(S, 3)      # claws
	var bu = o.get("burn", 0.0)
	var burn: Array = bu if bu is Array else [bu, bu]
	var back := Vector3(-1, 0, 0)
	# seat plate and keel: a long ridge that runs out into a point
	B.lz(pt, F, [[-0.150, -0.014, 0, 0.013, 0.030, 0.008], [0.145, -0.014, 0, 0.013, 0.056, 0.008]], B.FR)
	B.lz(pt, F, [[-0.205, -0.030, 0, 0.007, 0.008, 0.003], [-0.130, -0.044, 0, 0.026, 0.026, 0.010], [0.030, -0.050, 0, 0.036, 0.034, 0.013], [0.110, -0.046, 0, 0.030, 0.031, 0.011], [0.152, -0.030, 0, 0.012, 0.018, 0.006]], SH)
	for s: float in [-1.0, 1.0]:
		# blade: thick at the keel, sharp at the outer edge, swept down to a tip beside the bell
		var a := [Vector3(-0.066, s * 0.034, 0.112), Vector3(-0.026, s * 0.146, 0.205), Vector3(-0.020, s * 0.146, 0.060), Vector3(-0.026, s * 0.134, -0.150), Vector3(-0.064, s * 0.052, -0.066)]
		var c := Vector3(-0.030, s * 0.080, 0.05)
		var fl := a.map(func(v: Vector3) -> Vector3: return Vector3(-0.004 if absf(v.y) < 0.1 else -0.012, v.y, v.z))
		for i in 5:
			var k := (i + 1) % 5
			M.face(pt, F, [a[i], a[k], fl[k], fl[i]], c, DK)
		M.face(pt, F, fl, c, DK)
		var n: Vector3 = ((a[1] - a[0]) as Vector3).cross(a[3] - a[0]).normalized()
		if n.x > 0.0:
			n = -n
		M.face(pt, F, [a[0], a[1], a[2]], c, HI)
		M.face(pt, F, [a[0], a[2], a[4]], c, SH)
		M.face(pt, F, [a[4], a[2], a[3]], c, HI)
		if B.fine:
			M.dline(pt, F, a[1] + back * 0.003, a[2] + back * 0.003, B.PH[5], back)      # honed edge
			M.dline(pt, F, a[2] + back * 0.003, a[3] + back * 0.003, B.PH[4], back)
			B.seam(pt, F, [(a[0] as Vector3).lerp(a[1], 0.30) + n * 0.001, (a[4] as Vector3).lerp(a[3], 0.30) + n * 0.001], n)
			for i in 3:      # three gill slots
				var u := (a[2] as Vector3).lerp(a[4], 0.16 + 0.0 * i) + Vector3(-0.004, 0, -0.012 - 0.022 * i)
				M.dline(pt, F, u, u + Vector3(-0.012, -s * 0.030, 0.006), B.SEAM, back)
			B.wear(pt, F, a[1], a[2], n, 0.35)
		# small steering jet under the upper corner
		B.rod(pt, F, Vector3(-0.026, s * 0.112, 0.150), Vector3(-0.034, s * 0.134, 0.138), 0.010, B.FR, 6)
		# bell on its gimbal: ball, collar, flared cone, hot throat
		var d := aim(X, o.get("vec"), s)
		var g := Vector3(BELL.x, BELL.y * s, BELL.z)
		var bi: float = burn[0 if s < 0.0 else 1]
		var hot: float = maxf(bi, float(o.get("hot", 0.0)))
		B.rod(pt, F, g + Vector3(0.004, 0, 0.052), g + Vector3(0, 0, 0.008), 0.024, B.FR, 8)
		M.cyl(pt, F, g, Vector3(0, 1, 0), 0.021, 0.026, 8, B.ST)
		M.cyl(pt, F, g + d * (BL * 0.55), d, 0.017, BL * 0.45, 10, B.FR if hot < 0.35 else HB_, {"caps": false}, 0.0, 0.033)
		B.disc(pt, F, g + d * (BL - 0.006), d, 0.031, Color8(10, 9, 10).lerp(Color8(255, 118, 44), hot), 10)
		if hot > 0.05:
			B.disc(pt, F, g + d * (BL - 0.004), d, 0.018, Color8(60, 20, 12).lerp(Color8(255, 226, 180), hot), 8)
		# latch: a claw over the shoulder plate, hinged at the back
		var q := deg_to_rad(118.0) * float(o.get("latch", 0.0))
		var h := Vector3(HINGE.x, HINGE.y * s, HINGE.z)
		var L := func(x: float, z: float, e: float) -> Vector3: return h + Vector3(x * cos(q) - z * sin(q), e, x * sin(q) + z * cos(q))
		M.cyl(pc, F, h, Vector3(0, 1, 0), 0.013, 0.017, 8, B.ST)
		var pr := [[0.0, -0.008], [0.010, 0.030], [0.060, 0.040], [0.118, 0.024], [0.132, -0.004], [0.120, -0.002], [0.106, 0.014], [0.056, 0.026], [0.020, 0.018]]
		var A := pr.map(func(v): return L.call(v[0], v[1], -0.010))
		var C := pr.map(func(v): return L.call(v[0], v[1], 0.010))
		for i in 4:      # four short solid links along the claw
			var j := 8 - i
			var qa := [A[i], A[i + 1], A[j - 1] if i < 3 else A[5], A[j] if i > 0 else A[8]]
			var qc := [C[i], C[i + 1], C[j - 1] if i < 3 else C[5], C[j] if i > 0 else C[8]]
			var m := Vector3.ZERO
			for v: Vector3 in qa + qc:
				m += v / 8.0
			M.face(pc, F, qa, m, B.PH)
			M.face(pc, F, qc, m, B.PH)
			for e in 4:
				M.face(pc, F, [qa[e], qa[(e + 1) % 4], qc[(e + 1) % 4], qc[e]], m, B.PH)
	# status light down the keel
	var w := 0.0055 if B.fine else 0.012
	var l0 := Vector3(-0.0865, 0, -0.050)
	var l1 := Vector3(-0.0865, 0, 0.055)
	M.dpoly(pt, F, [l0 + Vector3(0, -w * 1.9, -0.006), l0 + Vector3(0, w * 1.9, -0.006), l1 + Vector3(0, w * 1.9, 0.006), l1 + Vector3(0, -w * 1.9, 0.006)], B.SEAM, back)
	M.dpoly(pt, F, [l0 + Vector3(-0.002, -w, 0), l0 + Vector3(-0.002, w, 0), l1 + Vector3(-0.002, w, 0), l1 + Vector3(-0.002, -w, 0)], Color8(44, 12, 11).lerp(B.RED, B.lit), back)
	if B.lit > 0.3:
		for i in 2:
			var e := w * (2.4 + 2.0 * i)
			M.dpoly(pt, F, [l0 + Vector3(-0.006, -e, -e), l0 + Vector3(-0.006, e, -e), l1 + Vector3(-0.006, e, e), l1 + Vector3(-0.006, -e, e)], Color(1.0, 0.12, 0.07, 0.12 * B.lit), back)
	if float(o.get("beacon", 0.0)) > 0.0 and B.lit > 0.3:      # flying free: the light throws a wide red glow whenever it turns to the viewer
		for i in 3:
			B.disc(pt, F, Vector3(-0.092 - 0.002 * i, 0, 0.0), back, 0.10 - 0.028 * i, Color(1.0, 0.16, 0.09, 0.20 * float(o.beacon)), 12)
	_grow(pt, X)
	B.lit = lit0
	if o.get("flame", true):
		flame(S, T, X, burn, o.get("vec"), float(o.get("t", 0.0)))

static var HB_ := B.ramp([[70, 26, 16], [120, 42, 22], [170, 62, 30], [214, 92, 44], [240, 130, 70], [255, 190, 130]])      # glowing bell

static func _grow(pt: Dictionary, X: Transform3D) -> void:
	var Y := X * Transform3D(Basis.from_scale(BIG), Vector3.ZERO) * X.affine_inverse()
	pt.sum = Vector3.ZERO
	for f in pt.f:
		f.w = Y * (f.w as PackedVector3Array)
		f.c = Y * (f.c as Vector3)
		pt.sum += f.c
	for d in pt.dec:
		for k in ["a", "b"]:
			if d.has(k):
				d[k] = Y * (d[k] as Vector3)
		if d.has("w"):
			d.w = Y * (d.w as PackedVector3Array)

static func _n(x: float) -> float:
	return fposmod(sin(x * 91.7) * 43758.5453, 1.0)

## The two jets, drawn with the ship's own flame so they belong together. SIZE = length at full burn (m). Dims itself over a ship shadow unless SHIP_LAYERS=1 (see ship_fx.gd).
const SIZE := 2.0
static func flame(S: Array, _T: Dictionary, X: Transform3D, burn: Array, vec, t: float) -> void:
	for s: float in [-1.0, 1.0]:
		var b: float = burn[0 if s < 0.0 else 1]
		if b < 0.03:
			continue
		var d := (X.basis * aim(X, vec, s)).normalized()
		var g := X * (bell(s) + aim(X, vec, s) * BL * 1.27)
		FX.flame(S, g, d, 0.064, b, t, 3 + int(s), SIZE * 1.2 / 0.064)

static func trail(S: Array, X_at: Callable, t: float, t0: float, t1: float, n := 16, life := 1.3) -> void:
	if t < t0 or t > t1 + life:
		return
	var pt := M.part(S, 8)
	for j in n:
		var b := t0 + (t1 - t0) * (j + 0.5) / n
		var a := t - b
		if a < 0.04 or a > life:
			continue
		var X: Transform3D = X_at.call(b)
		var c := X * Vector3(-0.05, 0.10 * (1.0 if j % 2 == 0 else -1.0), -0.25) + Vector3(0, 0, -0.75 - 0.9 * (1.0 - exp(-a * 3.0)))
		c += Vector3(_n(j + b) - 0.5, _n(j * 3.1 + b) - 0.5, 0) * 0.5 * a
		c.z = maxf(c.z, 0.12)
		var g := a / life
		R.puff(pt, c, 0.07 + 0.30 * sqrt(g), Color(0.66, 0.66, 0.66, 0.12 * (1.0 - g) * minf(1.0, a * 8.0)))

static func scorch(S: Array, c: Vector3, h: float, burn: float, t: float) -> void:
	var w := burn * (1.0 - R.ss(0.6, 3.2, h))
	if w < 0.03:
		return
	var pt := M.part(S, 8)
	for j in 12:
		var ph := fposmod(t * 2.4 + j * 0.381966, 1.0)
		var a := j * 2.39996 + floorf(t * 2.4 + j * 0.381966) * 1.7
		R.puff(pt, Vector3(c.x, c.y, 0) + Vector3(cos(a), sin(a), 0) * (0.25 + 1.5 * ph) + Z * (0.08 + 0.22 * ph), 0.12 + 0.26 * ph, Color(0.68, 0.65, 0.56, 0.10 * w * sin(PI * clampf(ph * 1.1, 0.0, 1.0))))

# ---------------------------------------------------------------- after release
## Spring charge: up and back in the pack's own frame, on top of the robot's speed.
static func kick(X0: Transform3D, vel := Vector3.ZERO, side := 0.3, power := 1.0) -> Array:
	var f := X0.basis
	var bk := -f.x
	bk = (bk - Z * bk.z).normalized()
	var y := Z.cross(-bk)
	return [vel * 0.92 + (bk * 1.75 + y * side * 0.9 + Z * 4.10) * power, f.y * (9.0 + 2.0 * side) * power + f.z * side * 5.0 + f.x * side * 3.0]

static var HULL: Array = _hull()
static func _hull() -> Array:      # corners that touch the ground, real size
	var a: Array = HULL0.map(func(v: Vector3): return v * BIG)
	a.append_array([Vector3(-0.09, 0.104, 0.285), Vector3(-0.09, -0.104, 0.285)])      # open claws
	return a
const HULL0 := [Vector3(-0.014, 0.146, 0.205), Vector3(-0.014, -0.146, 0.205), Vector3(-0.024, 0.146, 0.06), Vector3(-0.024, -0.146, 0.06), Vector3(-0.020, 0.134, -0.150), Vector3(-0.020, -0.134, -0.150),
	Vector3(-0.030, 0, 0.152), Vector3(-0.086, 0.020, 0.030), Vector3(-0.086, -0.020, 0.030), Vector3(-0.070, 0.020, -0.12), Vector3(-0.070, -0.020, -0.12), Vector3(-0.030, 0, -0.205),
	Vector3(-0.076, 0.100, -0.184), Vector3(-0.076, -0.100, -0.184), Vector3(-0.024, 0.100, -0.184), Vector3(-0.024, -0.100, -0.184), Vector3(-0.001, 0.05, 0.16), Vector3(-0.001, -0.05, 0.16), Vector3(-0.001, 0.03, -0.15), Vector3(-0.001, -0.03, -0.15)]

static func toss(X0: Transform3D, v: Vector3, w: Vector3, secs: float, e := 0.34, mu := 0.42) -> Array:
	var out: Array = [X0]
	var bs := X0.basis.orthonormalized()
	var c := X0 * COM
	var ii := Vector3(12.0 / (0.46 * 0.46 + 0.33 * 0.33), 12.0 / (0.46 * 0.46 + 0.10 * 0.10), 12.0 / (0.33 * 0.33 + 0.10 * 0.10))      # per unit of mass
	var n := 5
	var dt := 1.0 / (120.0 * n)
	for i in int(secs * 120.0):
		for q in n:
			v.z -= 9.81 * dt
			c += v * dt
			var a := w.length()
			if a > 1e-5:
				bs = Basis(w / a, a * dt) * bs
			var deep := 0.0
			var inv := bs * Basis.from_scale(ii) * bs.transposed()
			var hit := false
			for it in 2:
				for h: Vector3 in HULL:
					var r := bs * (h - COM)
					var z := c.z + r.z
					if z > 0.0:
						continue
					deep = maxf(deep, -z)
					hit = true
					var u := v + w.cross(r)
					if u.z >= 0.0:
						continue
					var k := 1.0 + (inv * r.cross(Z)).cross(r).z
					var j := -(1.0 + (e if u.z < -0.9 else 0.0)) * u.z / k
					var tv := Vector3(u.x, u.y, 0)
					var J := Z * j
					if tv.length() > 1e-4:
						var td := tv.normalized()
						var kt := 1.0 + (inv * r.cross(td)).cross(r).dot(td)
						J -= td * minf(mu * j, tv.length() / kt)
					v += J
					w += inv * r.cross(J)
			if hit:
				c.z += deep * 0.25
				w *= 1.0 - 1.6 * dt
				if v.length() < 0.10 and w.length() < 0.5:
					w *= 1.0 - 14.0 * dt
					v *= 1.0 - 14.0 * dt
		bs = bs.orthonormalized()
		out.append(Transform3D(bs, c - bs * COM))
	return out

static func at(a: Array, age: float) -> Transform3D:
	var x := clampf(age * 120.0, 0.0, a.size() - 1.0)
	var i := mini(int(x), a.size() - 2)
	return (a[i] as Transform3D).interpolate_with(a[i + 1], x - i)

static func light(age: float) -> float:
	if age < 0.0:
		return 1.0
	if age < 1.5:
		return 1.0 if fposmod(age, 0.30) < 0.17 else 0.15
	return maxf(0.0, 0.8 * (1.0 - R.ss(1.5, 2.2, age)))

static func pop(S: Array, T: Dictionary, X0: Transform3D, age: float) -> void:
	if age < 0.0 or age > 0.5:
		return
	for s: float in [-1.0, 1.0]:
		var c := X0 * Vector3(-0.01, 0.12 * s, 0.21)
		R.flash(S, c, age, 0.19, 0.10)
		R.sparks(S, T, c, age, 9, 3.2, Z * 0.8 - X0.basis.x * 0.6, 0.24, 3 + int(s))
	var pt := M.part(S, 8)
	var g := age / 0.5
	for j in 6:
		var a := j * 2.39996
		R.puff(pt, X0 * (Vector3(-0.02, cos(a) * 0.10, sin(a) * 0.12)) + (Vector3(0, cos(a), 0.5) * 0.28 - X0.basis.x * 0.20) * sqrt(g), 0.08 + 0.20 * sqrt(g), Color(0.84, 0.84, 0.84, 0.17 * (1.0 - g)))

static func smolder(S: Array, X: Transform3D, age: float, t: float, life := 13.0) -> void:
	var w := R.ss(0.0, 0.5, age) * (1.0 - R.ss(life * 0.5, life, age))
	if w < 0.01:
		return
	var o := X * Vector3(-0.05, 0.04, -0.20)
	var top := minf(1.0, age / 1.6)
	var pts: Array = []
	var rad: Array = []
	var col: Array = []
	for i in 11:      # one soft thread that curls as it climbs
		var u := i / 10.0 * top
		var h := 1.5 * u
		pts.append(o + Vector3(sin(t * 2.1 - u * 7.0 + o.x * 5.0) * 0.10 * u + 0.12 * u, sin(t * 1.7 - u * 6.0 + o.y * 7.0) * 0.10 * u, h))
		rad.append(0.035 + 0.16 * u)
		col.append(Color(0.74, 0.74, 0.74, 0.42 * w * pow(1.0 - u, 0.8) * minf(1.0, 0.4 + u * 6.0)))
	FX.tubes(M.part(S, 8), pts, rad, col, 7)
