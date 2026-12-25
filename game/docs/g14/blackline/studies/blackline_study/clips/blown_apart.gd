extends RefCounted
## Direct explosion: head, both arms, the left shin and the rifle torn off, each a rigid body with its own arc and bounces; the torso is thrown on its back.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 1.9
const T0 := 0.06            # the blast
const Z := Vector3(0, 0, 1)
const BLAST := Vector3(0.70, -0.22, 0.25)
static var cache := {}

static func info() -> Dictionary:
	return {"title": "Blown apart", "len": LEN, "loop": false, "cw": 104, "ch": 62, "px": 0.55, "py": 0.62}

static func bas(yaw: float, pitch: float, roll := 0.0) -> Basis:
	var d := R.fwd(yaw, pitch)
	var u := Z + Vector3(-d.y, d.x, 0) * -roll
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)

static func cb(ks: Array, t: float) -> Basis:
	if t <= float(ks[0][0]):
		return ks[0][1]
	for i in range(1, ks.size()):
		if t <= float(ks[i][0]):
			var s := (t - float(ks[i - 1][0])) / (float(ks[i][0]) - float(ks[i - 1][0]))
			return (ks[i - 1][1] as Basis).slerp(ks[i][1], R.ease_(s, ks[i][2] if ks[i].size() > 2 else "s"))
	return ks[-1][1]

## Rigid body on the ground plane: pts = contact points round the centre of mass, hs = half size for the inertia. Returns a transform every 1/240 s.
static func sim(X: Transform3D, v: Vector3, w: Vector3, pts: Array, hs: Vector3, secs: float, e := 0.25, mu := 0.5) -> Array:
	var out: Array = [X]
	var dt := 1.0 / 240.0
	var ii := Vector3(3.0 / (hs.y * hs.y + hs.z * hs.z), 3.0 / (hs.x * hs.x + hs.z * hs.z), 3.0 / (hs.x * hs.x + hs.y * hs.y))
	var o := X.origin
	var b := X.basis
	for n in int(secs * 240.0):
		v.z -= 9.81 * dt
		var touch := false
		for it in 5:
			for q: Vector3 in pts:
				var r := b * q
				if o.z + r.z > 0.0005:
					continue
				touch = true
				var vp := v + w.cross(r)
				if vp.z >= 0.0:
					continue
				var I := func(a: Vector3) -> Vector3: return b * ((b.transposed() * a) * ii)
				var kn: float = 1.0 + (I.call(r.cross(Z)) as Vector3).cross(r).z
				var j := -vp.z * (1.0 + (e if it == 0 and vp.z < -0.35 else 0.0)) / kn
				v += Z * j
				w += I.call(r.cross(Z * j))
				vp = v + w.cross(r)
				var vt := Vector3(vp.x, vp.y, 0)
				if vt.length() > 0.0001:
					var u := vt.normalized()
					var kt: float = 1.0 + (I.call(r.cross(u)) as Vector3).cross(r).dot(u)
					var f := -u * minf(mu * j, vt.length() / kt)
					v += f
					w += I.call(r.cross(f))
		if touch:
			v *= 0.992
			w *= 0.975
		o += v * dt
		if w.length() > 0.0001:
			b = (Basis(w.normalized(), w.length() * dt) * b).orthonormalized()
		var lo := 0.0
		for q: Vector3 in pts:
			lo = minf(lo, o.z + (b * q).z)
		o.z -= lo
		out.append(Transform3D(b, o))
	return out

static func at(a: Array, d: float) -> Transform3D:
	var f := clampf(d * 240.0, 0.0, a.size() - 1.001)
	return (a[int(f)] as Transform3D).interpolate_with(a[int(f) + 1], f - int(f))

const GC := Vector3(0.45, 0, -0.03)     # rifle centre of mass from the butt
static func gun_pts() -> Array:
	var o: Array = []
	for y: float in [-0.034, 0.034]:
		for q: Vector2 in [Vector2(0, 0.05), Vector2(0, -0.12), Vector2(0.38, -0.246), Vector2(0.56, -0.246), Vector2(1.06, 0.02), Vector2(1.06, -0.03), Vector2(0.36, 0.126), Vector2(0.52, 0.126)]:
			o.append(Vector3(q.x, y, q.y) - GC)
	return o

# ------------------------------------------------ torso, right leg and left thigh
static func tf(F: Dictionary) -> Transform3D:
	return Transform3D(Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Z)), B.bp(F, Vector3.ZERO))

static func trunk(t: float) -> Dictionary:
	var c := R.full(R.combat())
	var d := t - T0
	if d <= 0.0:
		return c
	var p := c.duplicate()
	var land := 0.55
	var v := Vector3(-2.15, 0.30, 1.35)
	var q := minf(d, land)
	p.pel = (c.pel as Vector3) + v * q - Z * 4.905 * q * q
	var gz: float = p.pel.z
	if d > land:
		var s := d - land          # a small hop, then a slide that friction stops
		var brake := 1.0 - pow(1.0 - minf(s / 0.42, 1.0), 2.0)
		p.pel += Vector3(-0.34, 0.05, 0) * brake
		p.pel.z = maxf(0.128, gz) if s < 0.0 else 0.128 + 0.045 * sin(PI * clampf(s / 0.16, 0.0, 1.0)) + (gz - 0.128) * (1.0 - R.ss(0.0, 0.05, s))
	p.pB = cb([[0.0, bas(0.24, -0.16)], [0.10, bas(0.20, 0.25, -0.1), "o"], [0.30, bas(0.12, 0.75, -0.15)], [0.56, bas(0.10, 1.25, -0.1)], [0.72, bas(0.10, 1.52), "o"]], d)
	p.cB = cb([[0.0, bas(0.36, -0.46)], [0.08, bas(0.20, 0.35, -0.15), "o"], [0.30, bas(0.05, 0.80, -0.2)], [0.56, bas(0.05, 0.95, -0.15)], [0.66, bas(0.02, 1.56, -0.1), "i"], [0.72, bas(0.02, 1.47, -0.1), "o"], [0.80, bas(0.02, 1.56, -0.1), "i"]], d)
	var f := R.frames(p)
	# right leg: whips after the hips, heel hits, knee folds outward
	var hr: Vector3 = f.hip_r
	var ar: Vector3 = R.curve([[0.0, Vector3(0, 0, 0)], [0.22, Vector3(0.45, 0.10, -0.72)], [0.42, Vector3(0.84, 0.12, -0.30)], [0.64, Vector3(0.84, 0.12, -0.03), "i"], [0.70, Vector3(0.84, 0.13, 0.03), "o"], [0.78, Vector3(0.83, 0.15, -0.02), "i"], [1.05, Vector3(0.80, 0.18, -0.02), "o"]], d)
	var a0: Vector3 = (c.fr as Vector3) + Z * B.ANK
	var an := a0.lerp(hr + ar, R.ss(0.0, 0.20, d))
	an.z = maxf(an.z, 0.165)
	p.frB = cb([[0.0, bas(0.55, 0.0)], [0.20, bas(0.45, -0.5)], [0.55, bas(0.45, 0.9)], [0.72, bas(0.65, 1.25), "i"], [0.95, bas(1.15, 1.10)]], d)
	p.fr = an - (p.frB as Basis).z * B.ANK
	p.kr = R.curve([[0.0, Vector3(0.85, 0.5, 0)], [0.30, Vector3(0.6, 0.2, 0.6)], [0.60, Vector3(0.1, 0.25, 1.0)], [1.05, Vector3(0.0, 0.9, 0.6)]], d)
	# left thigh: kicked up, falls back
	var hl: Vector3 = f.hip_l
	var th: Vector3 = R.curve([[0.0, Vector3(0.40, -0.05, -0.32)], [0.12, Vector3(0.9, -0.25, 0.30), "o"], [0.40, Vector3(0.85, -0.25, 0.35)], [0.70, Vector3(0.95, -0.30, 0.10), "i"], [0.78, Vector3(0.95, -0.31, 0.14), "o"], [0.88, Vector3(0.95, -0.32, -0.015), "i"]], d)
	p.flB = Basis(Vector3(1, 0, 0), PI)      # only the thigh is left: this foot is not drawn there
	var w := R.ss(0.0, 0.09, d)
	p.fl = ((c.fl as Vector3) + Z * B.ANK + Vector3(-0.6, 0, 0) * d).lerp(hl + th.normalized() * 1.015, w) - (p.flB as Basis).z * B.ANK
	p.kl = Vector3(1, 0, 0).lerp(Vector3(0.1, 0, 1), w)
	p.erase("cl")
	p.erase("cr")
	# the torn arms keep the shape they had, fixed to the chest frame (xf moves them)
	var m := tf(f.chest) * tf(R.frames(c).chest).affine_inverse()
	for k in ["l", "r"]:
		var g := R.grip(c, "rifle", k)
		p[k + "h"] = {"p": m * (g.p as Vector3), "x": m.basis * (g.x as Vector3), "z": m.basis * (g.z as Vector3), "curl": 0.7}
		p["pole" + k] = m.basis * (c["pole" + k] as Vector3)
	p.lit = R.curve([[0.0, 1.0], [0.03, 0.0], [0.10, 0.8], [0.14, 0.2], [0.24, 0.7], [0.60, 0.5], [0.64, 0.0], [0.70, 0.55], [1.25, 0.0]], d)
	return p

# ------------------------------------------------ pieces
## [frame it hangs on, its solid points at the blast (world) and their radius, velocity, spin]
static func piece(nm: String) -> Dictionary:
	if cache.has(nm):
		return cache[nm]
	var c := R.full(R.combat())
	var f := R.frames(c)
	var o := {}
	var pts: Array = []
	var r := 0.05
	match nm:
		"head":
			var H := tf(f.head)
			for x: float in [-0.150, 0.145]:
				for y: float in [-0.125, 0.115]:
					for z: float in [-0.05, 0.20]:
						pts.append(H * Vector3(x, y, z))
			o = {"on": "head", "v": Vector3(0.45, 1.05, 2.9), "w": Vector3(-7.0, 6.0, 5.0), "e": 0.34}
			r = 0.0
		"arml", "armr":
			var k := nm.right(1)
			var g := R.grip(c, "rifle", k)
			var s := -1.0 if k == "l" else 1.0
			var sh: Vector3 = f["shoulder_" + k]
			pts = [sh + tf(f.chest).basis * Vector3(0, s * 0.03, 0.02), B.ik(sh, g.p, B.UA, B.FA, c["pole" + k])[0], g.p, (g.p as Vector3) + (g.x as Vector3).normalized() * 0.13]
			o = {"on": "chest", "v": Vector3(-1.5, -1.5, 2.7) if k == "l" else Vector3(-1.05, 1.55, 2.3), "w": Vector3(-7.0, -6.0, 5.0) if k == "l" else Vector3(4.0, 5.0, 9.0), "e": 0.26}
		"shinl":
			var h: Vector3 = f.knee_l
			var a: Vector3 = f.ankle_l
			pts = [h, a, a + Vector3(0.135, 0, -0.085), a + Vector3(-0.09, 0, -0.085)]
			o = {"on": "shin_l", "v": Vector3(0.55, -1.75, 2.9), "w": Vector3(7.0, -8.0, -4.0), "e": 0.28}
			r = 0.045
		"rifle":
			var X := Transform3D(Basis(c.rd, (c.ru as Vector3).cross(c.rd), c.ru), (c.rp as Vector3) + GC)
			o = {"path": sim(X, Vector3(1.35, -0.25, 2.5), Vector3(7.0, -5.5, 6.0), gun_pts(), Vector3(0.45, 0.034, 0.10), LEN, 0.26, 0.55)}
			cache[nm] = o
			return o
	var com := Vector3.ZERO
	for q: Vector3 in pts:
		com += q / pts.size()
	var x: Vector3 = (pts[0] as Vector3) - (pts[2] as Vector3) if nm != "head" else tf(f.head).basis.x
	x = x.normalized()
	var z := (Vector3(0.1, 0.2, 1) - x * x.dot(Vector3(0.1, 0.2, 1))).normalized() if nm != "head" else tf(f.head).basis.z
	var X0 := Transform3D(Basis(x, z.cross(x), z), com)
	var loc: Array = []
	for q: Vector3 in pts:
		var l := X0.affine_inverse() * q
		if r == 0.0:
			loc.append(l)
		else:
			var k: float = r if nm == "shinl" else [0.095, 0.080, 0.060, 0.045][pts.find(q)]
			for e: Vector3 in [Vector3(0, k, 0), Vector3(0, -k, 0), Vector3(0, 0, k), Vector3(0, 0, -k)]:
				loc.append(l + e)
	o["path"] = sim(X0, o.v, o.w, loc, Vector3(0.13, 0.12, 0.12) if nm == "head" else Vector3(0.25, 0.09, 0.09), LEN, o.e, 0.6)
	o["fix"] = X0.affine_inverse() * tf(f[o.on])
	cache[nm] = o
	return o

const LOOSE := ["head", "arml", "armr", "shinl"]

static func where(nm: String, d: float) -> Transform3D:
	return at(piece(nm).path, d)

static func pose(t: float) -> Dictionary:
	var p := trunk(t)
	var d := t - T0
	if d <= 0.0:
		return R.combat()
	var f := R.frames(p)
	var xf := {}
	for nm in LOOSE:
		var o := piece(nm)
		xf[nm] = where(nm, d) * (o.fix as Transform3D) * tf(f[o.on]).affine_inverse()
	p.xf = xf
	var X := where("rifle", d)
	p.rp = X * -GC
	p.rd = X.basis.x
	p.ru = X.basis.z
	return p

# ------------------------------------------------ effects
static func h(i: int, s: float) -> float:
	return fposmod(sin(i * 12.9898 + s) * 43758.5453, 1.0)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := t - T0
	if d < 0.0:
		return
	var pt := R.M.part(S, 8)
	# ground ring of dust and the smoke ball
	if d < 1.0:
		for i in 16:
			var a := i * TAU / 16.0 + 0.3 * h(i, 1.0)
			var g := d / 1.0
			var rr := (0.50 + 1.20 * (1.0 - pow(1.0 - g, 3.0))) * (0.8 + 0.35 * h(i, 2.0))
			R.puff(pt, Vector3(BLAST.x + cos(a) * rr, BLAST.y + sin(a) * rr, 0.05 + 0.25 * g), 0.12 + 0.26 * sqrt(g), Color(0.60, 0.57, 0.50, 0.15 * R.ss(0.0, 0.12, g) * (1.0 - g)))
	if d < 1.5:
		for i in 13:
			var g := minf(1.0, d / (0.9 + 0.6 * h(i, 3.0)))
			var u := Vector3(h(i, 4.0) - 0.5, h(i, 5.0) - 0.5, 0.15 + 0.8 * h(i, 6.0))
			var e := 1.0 - pow(1.0 - g, 3.0)
			var c := BLAST + u * (0.55 + 1.15 * e) + Vector3(-0.10 * d, 0, 0.45 * d)
			var hot := maxf(0.0, 1.0 - d / 0.16)
			R.puff(pt, c, 0.13 + 0.26 * e, Color(lerpf(0.20, 1.0, hot), lerpf(0.19, 0.42, hot), lerpf(0.19, 0.12, hot), lerpf(0.14, 0.42, hot) * (1.0 - g)))
	R.flash(S, BLAST, d, 1.0, 0.13)
	R.sparks(S, T, BLAST, d, 26, 5.5, Vector3(-0.2, 0, 1), 0.60, 1)
	R.sparks(S, T, BLAST, d - 0.01, 18, 3.6, Vector3(-0.8, 0.3, 0.6), 0.55, 2)
	# plate splinters
	var dark := R.flat(Color8(44, 46, 52))
	dark[4] = Color8(92, 96, 104)
	for i in 12:
		var a := h(i, 7.0) * TAU
		var v := Vector3(cos(a) * (1.0 + 1.6 * h(i, 8.0)) - 0.4, sin(a) * (1.0 + 1.6 * h(i, 8.0)), 1.6 + 2.6 * h(i, 9.0))
		var b := R.bounce(Vector3(0.0, 0.0, 0.9 + 0.5 * h(i, 10.0)), v, d, 0.012, 0.45, 0.30, h(i, 11.0) * 6.0, 18.0)
		R.M.cyl(pt, T, b[0], b[1], 0.013 + 0.012 * h(i, 12.0), 0.022 + 0.03 * h(i, 13.0), 4, dark, {"edge": false})
	# stumps: short electrical spits, then thin smoke; the flying pieces trail a little
	var f := R.frames(trunk(t))
	var neck: Vector3 = B.bp(f.chest, Vector3(0, 0, 0.46))
	var sl: Vector3 = B.bp(f.chest, Vector3(0, -0.20, 0.30))
	var sr: Vector3 = B.bp(f.chest, Vector3(0, 0.20, 0.30))
	for q: Array in [[0.02, neck, 3], [0.03, sr, 4], [0.04, sl, 5], [0.62, neck, 6], [0.86, sr, 7], [1.08, neck, 8], [1.36, sl, 9]]:
		R.sparks(S, T, q[1], d - float(q[0]), 9, 1.9, Vector3(-0.2, 0.1, 1), 0.30, q[2])
	if d < 0.75:
		for nm in ["head", "armr", "shinl"]:
			for j in 5:
				var e := d - 0.035 * j
				if e > 0.0:
					R.puff(pt, where(nm, e).origin, 0.035 + 0.012 * j, Color(0.32, 0.32, 0.34, 0.20 * (1.0 - j / 5.0) * (1.0 - d / 0.75)))
	var dust := func(c: Vector3, s: float, z0: float) -> void:
		if s >= 0.0 and s < 0.6:
			for j in 6:
				var a := j * 1.05
				R.puff(pt, c + Vector3(cos(a), sin(a), 0) * z0 * (0.4 + sqrt(s / 0.6)) + Z * (0.03 + 0.2 * s), z0 * (0.25 + 0.4 * sqrt(s / 0.6)), Color(0.62, 0.60, 0.52, 0.15 * (1.0 - s / 0.6)))
	dust.call(Vector3(-1.30, 0.17, 0), d - 0.55, 0.28)
	dust.call(Vector3(-1.75, 0.20, 0), d - 0.66, 0.30)
	if d > 0.25:
		var al := 0.30 * R.ss(0.25, 0.8, d)
		R.smoke(S, neck, t, 0.070, 7.0, Color(0.24, 0.24, 0.26, al), 0.55, T0 + 0.25)
		R.smoke(S, sr, t + 0.07, 0.045, 6.0, Color(0.27, 0.27, 0.29, al * 0.8), 0.45, T0 + 0.25)
