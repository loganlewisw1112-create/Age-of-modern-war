extends RefCounted
## The power core runs away: the chest light climbs from red to white, it staggers, drops the rifle, claws at its own chest, is forced upright by the light coming out of it, and detonates. Only the legs and the head come down whole. From R.combat().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")       # trk, foot, legs, gun
const X = preload("blown_apart.gd")    # rigid bodies, tf
const E = preload("emp_reboot.gd")     # arcs, jit
const C = preload("collapse.gd")
const LEN := 4.0
const T0 := 2.36            # detonation
const DROP := 0.96          # the rifle leaves the hand
const Z := Vector3(0, 0, 1)
const CORE := Vector3(0.10, -0.03, 0.215)      # chest frame
static var cache := {}

static func info() -> Dictionary:
	return {"title": "Core overload", "len": LEN, "loop": false, "cw": 96, "ch": 58, "px": 0.50, "py": 0.66}

static func bq(v: Vector3) -> Basis:
	return Basis(Z, v.x) * Basis(Vector3(0, 1, 0), -v.y) * Basis(Vector3(1, 0, 0), v.z)

static func heat(t: float) -> float:      # 0 normal .. 1 white; climbs in surges
	return H.trk([[0.10, 0.0], [0.18, 0.22], [0.34, 0.14], [0.62, 0.20], [0.72, 0.45], [0.95, 0.36], [1.24, 0.46], [1.36, 0.70], [1.60, 0.62], [1.84, 0.74], [2.06, 0.94], [T0, 1.0]], t)

static func shake(t: float) -> float:
	return R.ss(0.10, 0.16, t) * (0.25 + 0.75 * heat(t)) if t < T0 else 0.0

static func alive(t: float) -> Dictionary:
	var c := R.full(R.combat())
	if t <= 0.10:
		return c
	var p := R.full({"pel": c.pel, "lgrip": c.lgrip, "polel": c.polel, "poler": c.poler})
	var sh := shake(t)
	# three steps: right foot catches it going back, left follows wide, right again out to the side
	H.put_foot(p, "r", H.foot([[0.0, 0.62, c.fr, 0.55, 0.07], [0.88, 1.40, Vector3(-0.55, 0.20, 0), 0.62, 0.06], [1.64, 9.0, Vector3(-0.62, 0.34, 0), 0.72, 0.0]], [[0.55, 0.0], [0.62, -0.30], [0.80, -0.10], [0.88, 0.0], [1.34, 0.0], [1.40, -0.25], [1.56, -0.05], [1.64, 0.0]], [[0.0, 0.0]], t))
	H.put_foot(p, "l", H.foot([[0.0, 0.94, c.fl, -0.04, 0.07], [1.22, 9.0, Vector3(-0.06, -0.20, 0), -0.16, 0.0]], [[0.88, 0.0], [0.94, -0.22], [1.12, 0.10], [1.22, 0.0]], [[0.0, 0.0]], t))
	p.pel = H.trk([[0.10, c.pel], [0.20, Vector3(-0.075, 0.005, 0.930)], [0.42, Vector3(-0.070, 0.0, 0.950)], [0.62, Vector3(-0.14, 0.01, 0.955)], [0.90, Vector3(-0.29, 0.05, 0.880)], [1.10, Vector3(-0.31, 0.03, 0.905)], [1.28, Vector3(-0.32, -0.02, 0.850)], [1.46, Vector3(-0.34, 0.01, 0.890)], [1.70, Vector3(-0.38, 0.10, 0.820)], [1.90, Vector3(-0.36, 0.09, 0.840)], [2.16, Vector3(-0.31, 0.07, 0.985)], [T0, Vector3(-0.31, 0.07, 1.000)]], t)
	p.pB = bq(H.trk([[0.10, Vector3(0.24, -0.16, 0)], [0.62, Vector3(0.26, -0.10, 0)], [0.90, Vector3(0.30, -0.22, 0.05)], [1.28, Vector3(0.22, -0.30, -0.06)], [1.70, Vector3(0.30, -0.36, 0.08)], [2.14, Vector3(0.26, 0.10, 0.0)], [T0, Vector3(0.26, 0.14, 0.0)]], t))
	p.cB = bq(H.trk([[0.10, Vector3(0.36, -0.46, 0)], [0.17, Vector3(0.42, -0.24, 0.05)], [0.34, Vector3(0.38, -0.42, 0)], [0.62, Vector3(0.36, -0.44, 0)], [0.71, Vector3(0.50, -0.12, 0.10)], [0.94, Vector3(0.36, -0.66, 0.08)], [1.24, Vector3(0.24, -0.86, -0.08)], [1.36, Vector3(0.18, -0.62, -0.14)], [1.70, Vector3(0.34, -1.02, 0.12)], [1.88, Vector3(0.34, -0.98, 0.10)], [2.14, Vector3(0.30, 0.34, 0.0)], [T0, Vector3(0.30, 0.44, 0.0)]], t))
	# head: looks down at its own chest, turns to the wound, is thrown back at the end
	p.hB = bq(H.trk([[0.10, Vector3(0.02, -0.20, 0.16)], [0.18, Vector3(0.05, -0.05, 0.05)], [0.32, Vector3(0.10, -0.62, -0.05)], [0.60, Vector3(0.12, -0.80, -0.08)], [0.72, Vector3(0.35, 0.02, 0.10)], [0.96, Vector3(0.20, -1.00, 0.10)], [1.24, Vector3(0.10, -1.18, -0.12)], [1.36, Vector3(-0.10, -0.60, -0.25)], [1.70, Vector3(0.40, -1.20, 0.25)], [1.90, Vector3(0.40, -1.10, 0.20)], [2.14, Vector3(0.30, 0.78, 0.0)], [T0, Vector3(0.30, 0.92, 0.0)]], t))
	p.hoff = H.trk([[0.10, c.hoff], [0.32, Vector3(0.035, 0, -0.01)], [1.90, Vector3(0.045, 0, -0.01)], [2.14, Vector3(-0.03, 0, 0)]], t)
	p.pel += Vector3(E.jit(t * 1.4, 1.0), E.jit(t * 1.4, 2.0), 0) * 0.008 * sh
	p.cB = Basis(Vector3(0, 1, 0), E.jit(t * 1.5, 3.0) * 0.045 * sh) * Basis(Z, E.jit(t * 1.5, 4.0) * 0.040 * sh) * (p.cB as Basis)
	p.hB = Basis(Vector3(1, 0, 0), E.jit(t * 1.7, 5.0) * 0.10 * sh) * (p.hB as Basis)
	H.legs(p)
	return p

static func gunhold(t: float) -> Array:      # shoulder -> hanging from the right fist
	var p := alive(t)
	var c := R.combat()
	var f := R.frames(p)
	var w: float = H.trk([[0.10, 0.0], [0.34, 0.12], [0.62, 0.20], [0.86, 1.0]], t)
	var g0: Dictionary = R.grip(c, "rifle", "r")
	var h0: Vector3 = (g0.p as Vector3) + ((p.pel as Vector3) - (c.pel as Vector3))
	var h: Vector3 = h0.lerp((f.shoulder_r as Vector3) + Vector3(0.20, 0.14, -0.52), w)
	var x := R.fwd(-0.10 * w, -0.10 * H.trk([[0.10, 0.0], [0.34, 1.0]], t) - 1.05 * w)
	H.gun(p, h, x, Vector3(0.2, 0, 1))
	return [p.rp, p.rd, p.ru]

static func drop() -> Array:
	if not cache.has("gun"):
		var a := C.gx(gunhold(DROP - 0.02))
		var b := C.gx(gunhold(DROP))
		var q := (b.basis * a.basis.transposed()).get_rotation_quaternion()
		cache["gun"] = C.sim(b, (b.origin - a.origin) / 0.02 + Vector3(0.45, 0.45, 0.0), q.get_axis() * q.get_angle() / 0.02 + Vector3(0.6, 0.4, -0.8), C.gun_pts(), Vector3(0.45, 0.034, 0.10), LEN, 0.20, 0.55)
	return cache["gun"]

static func before(t: float) -> Dictionary:
	if t <= 0.10:
		return R.combat()
	var c := R.full(R.combat())
	var p := alive(t)
	p.lgrip = float(c.lgrip) - 0.03 * R.ss(0.10, 0.18, t)
	var g := gunhold(minf(t, DROP))
	if t > DROP:
		var G := C.at(drop(), t - DROP)
		g = [G * -C.GC, G.basis.x, G.basis.z]
	p.rp = g[0]
	p.rd = g[1]
	p.ru = g[2]
	var f := R.frames(p)
	var F: Dictionary = f.chest
	var j := Vector3(E.jit(t * 1.6, 8.0), E.jit(t * 1.6, 9.0), 0) * 0.012 * shake(t)
	# left claw over the core, right hand joins it; then both arms are blown open
	var cl := {"p": B.bp(F, Vector3(0.270, -0.105, 0.115)) + j, "x": B.bd(F, Vector3(-0.35, 0.55, 0.80)), "z": B.bd(F, Vector3(0.90, -0.10, 0.35)), "curl": 0.42}
	var cr := {"p": B.bp(F, Vector3(0.265, 0.115, 0.150)) - j, "x": B.bd(F, Vector3(-0.25, -0.85, 0.45)), "z": B.bd(F, Vector3(0.95, 0.10, 0.20)), "curl": 0.45}
	var ol := {"p": (f.shoulder_l as Vector3) + Vector3(-0.10, -0.52, 0.08) + j, "x": Vector3(0.1, -0.8, 0.5), "z": Vector3(-0.2, -0.4, 0.9), "curl": 0.12}
	var rr := {"p": (f.shoulder_r as Vector3) + Vector3(-0.06, 0.53, 0.04) - j, "x": Vector3(0.1, 0.8, 0.5), "z": Vector3(-0.2, 0.4, 0.9), "curl": 0.12}
	var op: float = H.trk([[1.90, 0.0], [2.14, 1.0]], t)
	var la: float = H.trk([[0.48, 0.0], [0.80, 1.0]], t)
	var ra: float = H.trk([[DROP, 0.0], [1.24, 1.0]], t)
	var arc := func(a: Dictionary, b: Dictionary, w: float, out: Vector3) -> Dictionary:
		var m := R.mix_item(a, b, w)
		m.p = (m.p as Vector3) + out * sin(PI * w)
		return m
	var L: Dictionary = arc.call(cl, ol, op, Vector3(0.16, -0.05, 0.02))
	var RR: Dictionary = arc.call(cr, rr, op, Vector3(0.16, 0.05, 0.02))
	p.lh = "rifle" if la <= 0.0 else arc.call(R.grip(p if t < DROP else c, "rifle", "l"), L, la, Vector3(0.05, -0.04, 0.0)) if la < 1.0 else L
	if t > DROP:
		var free := {"p": (f.shoulder_r as Vector3) + Vector3(0.20, 0.14, -0.52), "x": Vector3(0.4, 0, -0.9), "z": Vector3(0.2, 1, 0), "curl": 0.5}
		p.rh = arc.call(free, RR, ra, Vector3(0.10, 0.06, 0.0)) if ra < 1.0 else RR
	p.polel = (c.polel as Vector3).lerp(Vector3(-0.2, -1.0, -0.35), la).lerp(Vector3(-0.8, -0.2, -0.6), op)
	p.poler = (c.poler as Vector3).lerp(Vector3(-0.2, 1.0, -0.35), R.ss(0.7, 1.2, t)).lerp(Vector3(-0.8, 0.2, -0.6), op)
	for k in ["l", "r"]:      # never further than the arm
		if p.get(k + "h", "rifle") is Dictionary:
			var v: Vector3 = (p[k + "h"].p as Vector3) - (f["shoulder_" + k] as Vector3)
			p[k + "h"].p = (f["shoulder_" + k] as Vector3) + v.limit_length(0.597)
	return p

# ------------------------------------------------ after: legs thrown on their back, head and arms as rigid bodies
static func trunk(d: float) -> Dictionary:
	var c := before(T0)
	var p := c.duplicate()
	var land := 0.44
	var v := Vector3(-1.30, 0.10, 0.10)
	var q := minf(d, land)
	p.pel = (c.pel as Vector3) + v * q + Z * (v.z * q - 4.4 * q * q)
	p.pel.z = maxf(p.pel.z, 0.128)
	if d > land:
		var s := d - land
		p.pel += Vector3(-0.16, 0.02, 0) * (1.0 - pow(1.0 - minf(s / 0.35, 1.0), 2.0))
		p.pel.z = lerpf(p.pel.z, 0.128, R.ss(0.0, 0.05, s)) + 0.030 * sin(PI * clampf(s / 0.15, 0.0, 1.0))
	p.pB = (c.pB as Basis).slerp(bq(Vector3(0.20, 1.30, 0.06)), R.ss(0.0, 0.42, d)).slerp(bq(Vector3(0.20, 1.50, 0.06)), R.ss(0.40, 0.60, d))
	var f := R.frames(p)
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		var hp: Vector3 = f["hip_" + k]
		var a0: Vector3 = R.frames(c)["ankle_" + k]
		var lag := 0.0 if k == "l" else 0.06
		var e := maxf(0.0, d - lag)
		var way: Vector3 = R.curve([[0.0, a0 - (R.frames(c)["hip_" + k] as Vector3)], [0.26, Vector3(0.62, 0.12 * s, -0.62)], [0.46, Vector3(0.90, 0.17 * s, 0.02)], [0.62, Vector3(0.93, 0.20 * s, 0.30) if k == "l" else Vector3(0.88, 0.24 * s, 0.08)], [0.86, Vector3(0.94, 0.22 * s, 0.03), "i"], [0.93, Vector3(0.94, 0.225 * s, 0.075), "o"], [1.02, Vector3(0.94, 0.23 * s, 0.03), "i"]] if k == "l" else [[0.0, a0 - (R.frames(c)["hip_" + k] as Vector3)], [0.26, Vector3(0.55, 0.16, -0.66)], [0.46, Vector3(0.76, 0.24, -0.10)], [0.56, Vector3(0.74, 0.28, 0.03), "i"], [0.90, Vector3(0.70, 0.36, 0.03), "o"]], e)
		var an := a0.lerp(hp + way, R.ss(0.0, 0.16, e))
		an.z = maxf(an.z, 0.165)
		var b0 := Basis(Z, float(c["f" + k + "yaw"]))
		p["f" + k + "B"] = b0.slerp(bq(Vector3(0.20 + 0.35 * s, 1.18, 0.25 * s)), R.ss(0.02, 0.55, e))
		p["f" + k] = an - (p["f" + k + "B"] as Basis).z * B.ANK
		p["k" + k] = (R.frames(c)["kd_" + k] as Vector3).normalized().lerp(Vector3(0.1, 0.20 * s if k == "l" else 0.9, 1), R.ss(0.0, 0.4, e))
		p.erase("c" + k)
	for n in 3:      # legs can't be longer than they are
		var g := R.frames(p)
		for k: String in ["l", "r"]:
			var v2: Vector3 = g["ankle_goal_" + k] - g["hip_" + k]
			if v2.length() > 1.015:
				p["f" + k] = (p["f" + k] as Vector3) - v2.normalized() * (v2.length() - 1.015)
	return p

static func piece(nm: String) -> Dictionary:
	if cache.has(nm):
		return cache[nm]
	var c := before(T0)
	var f := R.frames(c)
	var o := {}
	var pts: Array = []
	if nm == "head":
		var M := X.tf(f.head)
		for x: float in [-0.150, 0.145]:
			for y: float in [-0.125, 0.115]:
				for z: float in [-0.05, 0.20]:
					pts.append(M * Vector3(x, y, z))
		o = {"on": "head", "v": Vector3(1.45, -0.60, 2.9), "w": Vector3(-2.0, 7.0, 3.0), "e": 0.20}
	else:
		var k := nm.right(1)
		var s := -1.0 if k == "l" else 1.0
		var g := R.grip(c, c[k + "h"], k)
		var sh: Vector3 = f["shoulder_" + k]
		pts = [sh + X.tf(f.chest).basis * Vector3(0, s * 0.03, 0.02), B.ik(sh, g.p, B.UA, B.FA, c["pole" + k])[0], g.p, (g.p as Vector3) + (g.x as Vector3).normalized() * 0.13]
		o = {"on": "chest", "v": Vector3(-0.8, -2.5, 1.7) if k == "l" else Vector3(0.2, 2.3, 2.1), "w": Vector3(-4.5, 3.5, 6.0) if k == "l" else Vector3(5.0, -3.0, -5.0), "e": 0.15}
	var com := Vector3.ZERO
	for q: Vector3 in pts:
		com += q / pts.size()
	var x: Vector3 = X.tf(f.head).basis.x if nm == "head" else ((pts[0] as Vector3) - (pts[2] as Vector3)).normalized()
	var z: Vector3 = X.tf(f.head).basis.z if nm == "head" else (Vector3(0.1, 0.2, 1) - x * x.dot(Vector3(0.1, 0.2, 1))).normalized()
	var X0 := Transform3D(Basis(x, z.cross(x), z), com)
	var loc: Array = []
	for i in pts.size():
		var l := X0.affine_inverse() * (pts[i] as Vector3)
		if nm == "head":
			loc.append(l)
		else:
			var k: float = [0.095, 0.080, 0.060, 0.045][i]
			for e: Vector3 in [Vector3(0, k, 0), Vector3(0, -k, 0), Vector3(0, 0, k), Vector3(0, 0, -k)]:
				loc.append(l + e)
	o["path"] = C.sim(X0, o.v, o.w, loc, Vector3(0.13, 0.12, 0.12) if nm == "head" else Vector3(0.25, 0.09, 0.09), LEN - T0 + 0.1, o.e, 0.6)
	o["fix"] = X0.affine_inverse() * X.tf(f[o.on])
	cache[nm] = o
	return o

static func pose(t: float) -> Dictionary:
	if t <= T0:
		var p := before(t)
		p.lit = 1.0 if t < 0.10 else clampf(0.75 + 0.35 * E.jit(t * 1.3, 6.0) + 0.3 * heat(t), 0.15, 1.0)
		return p
	var d := t - T0
	var c := before(T0)
	var p := trunk(d)
	var f := R.frames(p)
	var m := X.tf(f.chest) * X.tf(R.frames(c).chest).affine_inverse()
	for k in ["l", "r"]:      # the torn arms keep the shape they had
		var g: Dictionary = c[k + "h"]
		p[k + "h"] = {"p": m * (g.p as Vector3), "x": m.basis * (g.x as Vector3), "z": m.basis * (g.z as Vector3), "curl": g.curl}
		p["pole" + k] = m.basis * (c["pole" + k] as Vector3)
	var xf := {}
	for nm in ["head", "arml", "armr"]:
		var o := piece(nm)
		xf[nm] = C.at(o.path, d) * (o.fix as Transform3D) * X.tf(f[o.on]).affine_inverse()
	p.xf = xf
	p.hide = ["chest", "belly"]
	var G := C.at(drop(), t - DROP)      # the blast shoves the rifle along the ground
	var sl := 0.32 * (1.0 - pow(1.0 - minf(d / 0.40, 1.0), 2.0))
	p.rp = G * -C.GC + Vector3(0.75, 0.35, 0) * sl
	p.rd = G.basis.x
	p.ru = G.basis.z
	p.lit = R.curve([[0.0, 1.0], [0.30, 0.8], [0.62, 0.7], [0.66, 0.1], [0.72, 0.6], [1.10, 0.55], [1.14, 0.0], [1.22, 0.45], [1.30, 0.0]], d)
	return p

# ------------------------------------------------ light and fire
static func hot(k: float) -> Color:      # red -> orange -> white
	var a := Color(1.0, 0.16, 0.08)
	var b := Color(1.0, 0.62, 0.22)
	var c := Color(1.0, 0.97, 0.88)
	return a.lerp(b, k / 0.5) if k < 0.5 else b.lerp(c, (k - 0.5) / 0.35) if k < 0.85 else c

static func pool(S: Array, T: Dictionary, o: Vector3, r: float, col: Color) -> void:      # light lying on the ground
	for q: Array in [[1.0, 0.18], [0.84, 0.20], [0.69, 0.22], [0.55, 0.24], [0.42, 0.26], [0.28, 0.28]]:
		var e: Array = []
		for i in 18:
			var a := i * TAU / 18.0
			e.append(Vector3(o.x + cos(a) * r * float(q[0]), o.y + sin(a) * r * float(q[0]), 0.004))
		R.M.dpoly(R.M.part(S, 0), T, e, Color(col.r, col.g, col.b, col.a * float(q[1])), Z)

## Directions of the picture in body space: [right, up, toward the viewer].
static func eyeaxes(T: Dictionary) -> Array:
	var F := B.fx(T, Vector3.ZERO, Vector3(1, 0, 0), Z)
	var look := Vector3(0.6124, 0.6124, 0.5)
	var n := Vector3(R.M.wdir(F, Vector3(1, 0, 0)).dot(look), R.M.wdir(F, Vector3(0, 1, 0)).dot(look), R.M.wdir(F, Z).dot(look)).normalized()
	var u := Z.cross(n).normalized()
	return [u, n.cross(u).normalized(), n]

## The blast: ONE torn mass. Every skin is a whole jagged shape laid over the darker one before it, so there are no edges inside it; it bursts out in a tenth of a second, is ripped open from below and burns away upward into the smoke.
static func ball(pt: Dictionary, T: Dictionary, c: Vector3, d: float) -> void:
	var A := eyeaxes(T)
	var N := 25
	if d < 0.034:      # a single hard white frame
		for i in N:
			var a := i * TAU / N + 0.12 * X.h(i, 20.0)
			var L := 0.72 + 0.95 * X.h(i, 21.0) * X.h(i, 22.0) + (0.35 if i % 4 == 0 else 0.0)
			for q in 46:
				var w := q / 45.0
				R.puff(pt, c + ((A[0] as Vector3) * cos(a) + (A[1] as Vector3) * sin(a)) * L * w + (A[2] as Vector3) * 0.5, maxf(0.012, 0.34 * pow(1.0 - w, 1.5)), Color(1.0, 0.99, 0.95, 1.0))
		return
	var out := 1.0 - pow(1.0 - minf(1.0, d / 0.13), 3.0)
	# [size, burnt out after, colour]
	var skins := [[1.00, 0.44, Color8(104, 32, 20)], [0.90, 0.40, Color8(196, 52, 18)], [0.74, 0.32, Color8(250, 118, 28)], [0.54, 0.235, Color8(255, 206, 92)], [0.34, 0.15, Color8(255, 250, 226)]]
	for k in skins.size():
		var life: float = skins[k][1]
		if d >= life:
			continue
		var g := d / life
		var full := float(skins[k][0]) * sqrt(maxf(0.0, 1.0 - pow(g, 2.6)))
		var ctr: Vector3 = c + (A[1] as Vector3) * (0.10 * d + 1.0 * d * d) + (A[2] as Vector3) * (0.10 + 0.09 * k)
		var body := 0.44 * full * (0.35 + 0.65 * out)
		var open := R.ss(0.55, 1.0, g)      # torn from the middle
		for q in 9:      # the solid middle, itself uneven
			var a := q * 2.399 + 0.8
			R.puff(pt, ctr + ((A[0] as Vector3) * cos(a) + (A[1] as Vector3) * (sin(a) + 0.5 * open)) * body * (0.42 + 0.50 * open), body * (0.72 - 0.42 * open) * (0.8 + 0.4 * X.h(q, 33.0 + k)), skins[k][2])
		for i in N:
			var h1 := X.h(i, 23.0)
			var h2 := X.h(i, 24.0)
			var a := (i + 0.7 * h2) * TAU / N
			var die := clampf(1.0 - maxf(0.0, g - 0.45 - 0.4 * h1) / 0.25, 0.0, 1.0)
			if die <= 0.0:
				continue
			var L := (0.62 + 0.55 * h1 + (0.30 if i % 5 == 1 else 0.0)) * full * (0.25 + 0.75 * out) * lerpf(1.0, 0.8, 1.0 - die)
			var wid := (0.125 + 0.075 * h2) * full * (0.5 + 0.5 * out) * die
			var bend := (h1 - 0.5) * 1.3 * g
			for q in 17:
				var w := 0.25 + 0.75 * q / 16.0
				var an := a + bend * w * w
				var rr := wid * pow(1.0 - w, 0.80) * 1.55 * (1.0 + 0.28 * sin(w * 15.0 + i * 2.0))
				if rr > 0.013:
					R.puff(pt, ctr + ((A[0] as Vector3) * cos(an) + (A[1] as Vector3) * (sin(an) + 0.55 * g * w)) * L * w, rr, skins[k][2])

static func smoke(pt: Dictionary, T: Dictionary, c: Vector3, d: float) -> void:      # dark, rolls up out of the fire
	if d < 0.10 or d > 1.62:
		return
	var A := eyeaxes(T)
	for i in 40:
		var t0 := 0.10 + 0.34 * X.h(i, 40.0)
		var g := (d - t0) / (0.85 + 0.45 * X.h(i, 41.0))
		if g <= 0.0 or g >= 1.0:
			continue
		var a := i * 2.399
		var e := 1.0 - pow(1.0 - g, 2.0)
		var o := (A[0] as Vector3) * cos(a) * (0.26 + 0.42 * e) * (0.35 + 0.65 * X.h(i, 42.0)) + (A[1] as Vector3) * sin(a) * 0.30 * (0.6 + e)
		R.puff(pt, c + o + Z * (0.10 + 1.05 * e * (0.55 + 0.6 * X.h(i, 43.0))) + (A[2] as Vector3) * 0.05, 0.12 + 0.20 * e, Color(0.08, 0.075, 0.075, 0.115 * minf(1.0, g * 7.0) * pow(1.0 - g, 0.8)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var pt := R.M.part(S, 8)
	if t < T0:
		if t <= 0.10:
			return
		var p := before(t)
		var f := R.frames(p)
		var F: Dictionary = f.chest
		var k := heat(t)
		var fl := clampf(k * (1.0 + 0.22 * E.jit(t * 2.0, 7.0)), 0.0, 1.05)
		var col := hot(clampf(fl, 0.0, 1.0))
		var c: Vector3 = B.bp(F, CORE)
		var n: Vector3 = B.bd(F, Vector3(1, -0.1, 0.05))
		pool(S, T, Vector3(c.x + n.x * 0.25, c.y + n.y * 0.25, 0), 0.35 + 0.85 * fl, Color(col.r, col.g, col.b, 0.22 * fl))
		# the core itself: burns through the plate
		var core := c + n * 0.055
		R.puff(pt, core, 0.020 + 0.075 * fl * fl, Color(col.r, col.g, col.b, 1.0))
		if k > 0.4:
			R.puff(pt, core + n * 0.02, 0.055 * fl * fl, Color(1, 1, 1, 1.0))
		for i in 6:      # glow, thinning outward
			R.puff(pt, core + n * 0.05, (0.08 + 0.30 * fl) * (1.0 - i * 0.14), Color(col.r, col.g, col.b, 0.085 * minf(1.0, fl * 2.0)))
		# it leaks from every seam of the rib cage, and shines through the back
		var seams := [Vector3(0.02, 0.165, 0.18), Vector3(0.02, -0.165, 0.18), Vector3(-0.14, 0.05, 0.22), Vector3(-0.14, -0.06, 0.14), Vector3(0.06, 0.0, 0.40), Vector3(0.10, 0.09, 0.06), Vector3(0.10, -0.10, 0.05), Vector3(-0.13, 0.0, 0.33)]
		var rays := int(lerpf(0.0, 8.99, R.ss(0.34, 0.95, k)))
		for i in seams.size():
			if i >= rays:
				break
			var q: Vector3 = seams[i]
			var a: Vector3 = B.bp(F, q)
			var u := (B.bd(F, (q - Vector3(0, 0, 0.21)).normalized()) as Vector3)
			u = (u + Vector3(E.jit(t * 0.5, i * 3.1), E.jit(t * 0.5, i * 4.7), 0.15) * 0.22).normalized()
			var L := (0.22 + 0.55 * fl) * (0.75 + 0.25 * E.jit(t * 1.2, i * 2.3))
			R.puff(pt, a + u * 0.015, 0.016 + 0.014 * fl, Color(1.0, 0.95, 0.82, 1.0))
			for s in 22:      # a beam: soft patches that widen and thin out
				var w := (s + 0.5) / 22.0
				R.puff(pt, a + u * (0.02 + L * w), 0.020 + 0.050 * w, Color(col.r, col.g, col.b, 0.15 * (1.0 - w) * fl))
		if fmod(t, 0.09) < 0.05 and k > 0.18:
			E.arcs(S, T, f, int(t / 0.09), 1 + int(k * 4.0))
		for q: Array in [[0.12, 9, 2.4], [0.66, 14, 3.0], [1.28, 16, 3.2], [1.66, 8, 2.2], [1.92, 14, 3.0], [2.10, 18, 3.4]]:
			var F0: Dictionary = R.frames(before(float(q[0]))).chest
			R.sparks(S, T, B.bp(F0, CORE) + B.bd(F0, Vector3(0.06, 0, 0)), t - float(q[0]), q[1], q[2], B.bd(F0, Vector3(1, 0, 0.5)), 0.42, q[1])
		R.smoke(S, B.bp(F, Vector3(-0.02, 0.0, 0.42)), t, 0.045, 9.0, Color(0.30, 0.29, 0.29, 0.24), 0.65, 0.68)
		C.dust(S, Vector3(-0.55, 0.20, 0.02), t - 0.88, 0.13)
		C.dust(S, Vector3(-0.62, 0.34, 0.02), t - 1.64, 0.13)
		return
	var d := t - T0
	var F: Dictionary = R.frames(before(T0)).chest
	var c: Vector3 = B.bp(F, CORE)
	var g0 := Vector3(c.x, c.y, 0)
	smoke(pt, T, c, d)
	ball(pt, T, c, d)
	pool(S, T, g0, 1.7, Color(1.0, 0.72, 0.38, 0.42 * maxf(0.0, 1.0 - d / 0.30)))
	if d > 0.02 and d < 0.26:      # the shock: a thin ring, gone in a quarter of a second
		var g := (d - 0.02) / 0.24
		var r := 0.30 + 2.05 * (1.0 - pow(1.0 - g, 2.0))
		for i in 230:
			var a := i * TAU / 230.0
			R.puff(pt, g0 + Vector3(cos(a) * r, sin(a) * r, 0.03), 0.040, Color(0.96, 0.92, 0.82, 0.17 * (1.0 - g)))
	if d < 0.75:      # dust driven out flat along the ground, in streaks
		for i in 22:
			var a := (i + 0.6 * X.h(i, 50.0)) * TAU / 22.0
			var g := d / (0.45 + 0.30 * X.h(i, 51.0))
			if g < 1.0:
				var far := (0.9 + 1.1 * X.h(i, 52.0)) * (1.0 - pow(1.0 - g, 3.0))
				for q in 6:
					var rr := 0.25 + far * (0.45 + 0.11 * q)
					R.puff(pt, g0 + Vector3(cos(a) * rr, sin(a) * rr, 0.035 + 0.07 * g), 0.045 + 0.085 * g + 0.008 * q, Color(0.66, 0.62, 0.53, 0.17 * (1.0 - g)))
	if d < 1.15:
		for i in 16:      # dust the ring leaves behind
			var a := i * TAU / 16.0 + 0.3 * X.h(i, 1.0)
			var g := d / 1.15
			var r := (0.40 + 1.25 * (1.0 - pow(1.0 - g, 3.0))) * (0.8 + 0.35 * X.h(i, 2.0))
			R.puff(pt, g0 + Vector3(cos(a) * r, sin(a) * r, 0.05 + 0.25 * g), 0.12 + 0.24 * sqrt(g), Color(0.60, 0.57, 0.50, 0.15 * R.ss(0.0, 0.12, g) * (1.0 - g)))
	R.sparks(S, T, c, d, 34, 6.5, Vector3(0, 0, 0.6), 0.70, 1)
	R.sparks(S, T, c, d - 0.01, 22, 4.0, Vector3(0.6, 0.2, 0.9), 0.60, 2)
	# rib cage plates, big and small; the big ones land smoking
	var dark := R.flat(Color8(44, 46, 52))
	dark[4] = Color8(92, 96, 104)
	for i in 18:
		var a := X.h(i, 7.0) * TAU
		var big := i < 5
		var sp := (1.0 + 1.9 * X.h(i, 8.0)) * (0.7 if big else 1.0)
		var v := Vector3(cos(a) * sp, sin(a) * sp, 1.0 + (1.6 if big else 2.4) * X.h(i, 9.0))
		var b := R.bounce(c, v, d, 0.022 if big else 0.012, 0.45, 0.17, X.h(i, 11.0) * 6.0, 10.0 if big else 18.0)
		if big:
			R.M.cyl(pt, T, b[0], b[1], 0.070 + 0.025 * X.h(i, 12.0), 0.026, 6, dark, {"edge": true})
			if d < 1.3:
				for s in 4:
					var e := d - 0.04 * s
					if e > 0.0:
						R.puff(pt, R.bounce(c, v, e, 0.022, 0.45, 0.17, 0.0, 10.0)[0], 0.03 + 0.014 * s, Color(0.30, 0.30, 0.31, 0.18 * (1.0 - s / 4.0) * (1.0 - d / 1.3)))
		else:
			R.M.cyl(pt, T, b[0], b[1], 0.012 + 0.012 * X.h(i, 12.0), 0.022 + 0.03 * X.h(i, 13.0), 4, dark, {"edge": false})
	# scorch on the ground, the stump of the waist
	var sc: Array = []
	for i in 20:
		var a := i * TAU / 20.0
		sc.append(g0 + Vector3(cos(a), sin(a), 0) * (0.42 + 0.16 * X.h(i, 14.0)) + Z * 0.003)
	R.M.dpoly(R.M.part(S, 0), T, sc, Color(0.09, 0.085, 0.08, 0.42 * R.ss(0.0, 0.1, d)), Z)
	var p := trunk(d)
	var P: Dictionary = R.frames(p, T).pelvis
	var p4 := R.M.part(S, 4)
	B.rod(p4, P, Vector3(-0.02, 0, 0.08), Vector3(-0.030, 0.012, 0.170), 0.036, B.FR, 8, 0.024)
	for i in 4:
		var q: Vector3 = [Vector3(0.05, 0.05, 0.10), Vector3(0.04, -0.07, 0.10), Vector3(-0.05, 0.06, 0.10), Vector3(-0.05, -0.05, 0.10)][i]
		var a: Vector3 = B.bp(P, q)
		var u: Vector3 = B.bd(P, Vector3(q.x * 2.0, q.y * 2.0, 0.9))
		var e := a + u * (0.13 + 0.03 * i)
		e.z = maxf(e.z - 0.05, 0.010)
		B.cable(p4, T, [a, a + u * 0.08, e], 0.0095 if i % 2 == 0 else 0.0065, [B.CB, R.flat(Color8(150, 40, 30)), B.ST, B.CB][i])
	var st: Vector3 = B.bp(P, Vector3(0, 0, 0.14))
	for q: Array in [[0.50, 7], [0.74, 6], [1.06, 8], [1.36, 5]]:
		R.sparks(S, T, B.bp(R.frames(trunk(float(q[0]))).pelvis, Vector3(0, 0, 0.15)), d - float(q[0]), q[1], 1.8, Vector3(-0.4, 0, 0.9), 0.32, q[1])
	if d < 0.8:
		for nm in ["head", "armr", "arml"]:
			for s in 5:
				var e := d - 0.035 * s
				if e > 0.0:
					R.puff(pt, C.at(piece(nm).path, e).origin, 0.035 + 0.012 * s, Color(0.32, 0.32, 0.34, 0.20 * (1.0 - s / 5.0) * (1.0 - d / 0.8)))
	C.dust(S, Vector3(st.x, st.y, 0.02), d - 0.44, 0.26, Vector3(-0.1, 0, 0), 0.7)
	R.smoke(S, st, t, 0.065, 7.0, Color(0.24, 0.24, 0.26, 0.28), 0.55, T0 + 0.35)
