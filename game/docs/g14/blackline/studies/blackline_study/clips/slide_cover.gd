extends RefCounted
## Sprint (t = 0: left foot contact, 5 m/s, rifle at port) -> drops onto the right hip and shin, left leg leading -> left sole brakes on the wall
## -> up on the right knee, aiming over it. Ends in the kneeling hold of crouch_fire (its t = 0.60).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 1.65
const V := 5.0
const CYC := 0.56
const T0 := 0.50              # the slide starts to bite
const T1 := 1.05              # sole meets the wall
const T2 := 1.21              # stopped
const V1 := 1.1
const G_END := 5.0 * T0 + (V + V1) * 0.5 * (T1 - T0) + V1 * 0.5 * (T2 - T1)
const WALL := G_END + 0.84    # near face of the wall (world x)
const HALF := 0.17
const HAND_LP := Vector3(0.205, 0.150, 0.030)
const HAND_LD := Vector3(0.30, -0.60, 0.74)
const HAND_LU := Vector3(-0.62, 0.38, 0.56)
const PEL := [[0.0, -0.02, -0.010, 0.955], [0.09, -0.02, -0.018, 0.925], [0.20, -0.02, 0.0, 0.955], [0.29, -0.03, 0.020, 0.915], [0.38, -0.07, 0.025, 0.735], [0.47, -0.11, 0.020, 0.500], [0.56, -0.13, 0.010, 0.290], [0.615, -0.13, 0.010, 0.232], [0.68, -0.12, 0.010, 0.254],
	[1.05, -0.11, 0.010, 0.250], [1.13, -0.075, 0.010, 0.275], [1.24, -0.045, 0.004, 0.440], [1.36, -0.030, 0.004, 0.583], [1.44, -0.040, 0.004, 0.578], [1.54, -0.040, 0.004, 0.581]]
const PT := [[0.0, 0.12, -0.24, 0.0], [0.28, -0.14, -0.20, 0.0], [0.42, -0.05, 0.06, -0.12], [0.60, 0.10, 0.46, -0.26], [1.03, 0.10, 0.42, -0.26], [1.18, 0.16, 0.02, -0.12], [1.36, 0.18, -0.12, 0.0], [1.52, 0.18, -0.07, 0.0]]
const CT := [[0.0, -0.06, -0.34, 0.0], [0.28, 0.10, -0.32, 0.0], [0.46, 0.16, -0.06, -0.06], [0.64, 0.22, 0.24, -0.12], [0.80, 0.22, 0.16, -0.12], [1.04, 0.24, 0.10, -0.12], [1.15, 0.30, -0.26, -0.05], [1.34, 0.36, -0.50, 0.0], [1.44, 0.36, -0.47, 0.0], [1.58, 0.36, -0.44, 0.0]]
const HT := [[0.0, 0.0, -0.08, 0.0], [0.34, 0.0, -0.04, 0.0], [0.62, 0.0, 0.03, 0.0], [0.70, 0.0, -0.04, 0.0], [1.04, 0.0, -0.02, 0.0], [1.16, 0.0, -0.16, 0.05], [1.40, 0.02, -0.20, HROLL]]
const HO := [[0.0, 0.02, 0.0, 0.0], [1.10, 0.02, 0.0, 0.0], [1.40, 0.045, 0.060, -0.062]]

static func info() -> Dictionary:
	return {"title": "Slide into cover", "len": LEN, "loop": false}

static func ground(t: float) -> Vector2:
	var x := V * minf(t, T0)
	if t > T0:
		var a := minf(t, T1) - T0
		x += V * a - (V - V1) * a * a / (2.0 * (T1 - T0))
	if t > T1:
		var b := minf(t, T2) - T1
		x += V1 * b - V1 * b * b / (2.0 * (T2 - T1))
	return Vector2(x, 0)

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, 0, 0)
	var d := {"pel": c3(PEL, t), "pB": trk(PT, t), "cB": trk(CT, t), "hB": trk(HT, t), "hoff": c3(HO, t)}
	var jud := R.ss(0.60, 0.68, t) * (1.0 - R.ss(0.85, 1.10, t))      # the ground hammers through the hip while it slides
	d["pel"] = (d.pel as Vector3) + Vector3(0, 0, 0.0035 * jud * (sin(t * 71.0) + 0.6 * sin(t * 113.0)))
	d["cB"] = (d.cB as Basis) * Basis(Vector3(0, 1, 0), 0.010 * jud * sin(t * 71.0 - 1.0))
	var brake := Vector3(WALL - 0.03 + 0.097, -0.12, 0)
	step(d, "l", [strike(0.0, 0.17, 0.38, -0.085), {"d": T1, "u": 1.13, "s": brake, "y": 0.0, "p": [[T1, 1.45]], "h": 0.10}, {"d": 1.33, "u": 9.0, "s": Vector3(G_END + 0.27, -0.12, 0), "y": -0.04, "p": [[1.33, 0.10], [1.38, 0.0]]}], t, g)
	step(d, "r", [strike(-0.5 * CYC, 0.17, -0.5 * CYC * V + 0.38, 0.085), strike(0.27, 0.18, 0.27 * V + 0.36, 0.10, 0.10), {"d": 1.36, "u": 9.0, "s": Vector3(G_END - 0.70, 0.165, 0), "y": 0.10, "L": 0.19, "p": [[1.36, -1.16]]}], t, g)
	# left leg: swings through low and stays out in front, heel leading, until the sole meets the wall
	if t > 0.17 and t < T1:
		var a := fget(d, "l")
		if true:
			var q := {}
			step(q, "l", [strike(0.0, 0.17, 0.38, -0.085)], 0.17, Vector3.ZERO)
			a = fget(q, "l")
			a[0] = (a[0] as Vector3) - g
		var gb := ground(T1).x
		var pw := _pl({"s": brake, "y": 0.0, "p": [[0.0, lerpf(1.02, 1.45, R.ss(0.80, T1, t))]]}, 0.0)
		var w := R.ss(0.17, 0.50, t)
		var to := [(pw[0] as Vector3) - Vector3(gb, 0, 0) + Vector3(-0.05 * (1.0 - R.ss(0.6, T1, t)), 0, 0.035 * (1.0 - R.ss(0.80, T1, t))), trn(0, pw[2], 0)]
		fput(d, "l", a, to, w)
		d["fl"] = (d.fl as Vector3) + Vector3(0, 0, 0.17 * pow(sin(PI * w), 1.2))
		d.erase("cl")
	# right leg: last push, folds under and out to the side, shin and hip carry the slide; then the toes dig in behind
	if t > 0.45 and t < 1.36:
		var side := [Vector3(-0.150, 0.470, 0.115) - Vector3(0.80, 0.50, 0.12).normalized() * 0.12, bas(Vector3(-0.50, 0.80, -0.10), Vector3(0.80, 0.50, 0.12))]
		if t < 1.10:
			var q := {}
			step(q, "r", [strike(0.27, 0.18, 0.27 * V + 0.36, 0.10, 0.10)], 0.45, Vector3.ZERO)
			var a := fget(q, "r")
			a[0] = (a[0] as Vector3) - g
			var w := R.ss(0.45, 0.62, t)
			fput(d, "r", a, side, w)
			d["fr"] = (d.fr as Vector3) + Vector3(0, 0.05, 0.10) * sin(PI * w)
		else:
			var q := {}
			step(q, "r", [{"d": 0.0, "u": 9.0, "s": Vector3(G_END - 0.70, 0.165, 0), "y": 0.10, "L": 0.19, "p": [[0.0, -1.16]]}], 1.0, g)
			var w := R.ss(1.10, 1.36, t)
			fput(d, "r", side, fget(q, "r"), w)
			d["fr"] = (d.fr as Vector3) + Vector3(0, 0, 0.03) * sin(PI * w)
		d.erase("cr")
	var fold := R.ss(0.30, 0.54, t)
	var rise := R.ss(1.08, 1.34, t)
	d["kr"] = kdef(d, "r").lerp(Vector3(0.75, 0.75, -0.35), fold).lerp(Vector3(0.75, 0.02, -0.75), rise)
	d["kl"] = kdef(d, "l").lerp(Vector3(0.35, -0.12, 1.0), R.ss(0.20, 0.42, t)).lerp(Vector3(1.0, -0.14, 0.15), rise)
	if t < 1.40:
		kfloor(d, "r", lerpf(0.02, 0.085, R.ss(0.44, 0.60, t)))
	var w := R.ss(1.10, 1.42, t)
	d["lgrip"] = lerpf(0.60, 0.63, w)
	d["polel"] = Vector3(-0.2, -0.7, -1.0).lerp(Vector3(0.15, -0.30, -1.0), w)
	d["poler"] = Vector3(-0.6, 0.6, -0.8).lerp(Vector3(-0.25, 0.42, -1.0), w)
	var dip: float = c1([[1.30, 0.0], [1.40, -0.02], [1.52, 0.0]], t)
	gun(d, w, Vector3(cos(dip), 0, sin(dip)), 0.0, HAND_LP, HAND_LD, HAND_LU)
	if t >= 1.38:
		var pn: Dictionary = d.get("pins", {})
		pn["knee r"] = R.frames(d).knee_r
		d["pins"] = pn
	return d

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t).x
	dust(S, Vector3(0.27 * V + 0.40 - g, 0.10, 0), t - 0.40, 0.12, Vector3(-0.10, 0, 0), 0.35)
	for i in 12:      # the whole slide throws dust back and out, thinning as the speed bleeds off
		var u := 0.56 + i * 0.045
		var s := (ground(u + 0.01).x - ground(u - 0.01).x) / 0.02 / V
		if u < T2 - 0.02:
			dust(S, Vector3(ground(u).x - g + (0.10 if i % 2 else -0.10), 0.36 if i % 2 else 0.12, 0), t - u, 0.12 + 0.16 * s, Vector3(0.30 * s, 0.20 if i % 2 else -0.05, 0), 0.40 + 0.25 * s, 0.075)
	dust(S, Vector3(WALL - 0.05 - g, -0.12, 0.03), t - T1, 0.13, Vector3(-0.08, 0, 0.05), 0.45)

static func props(S: Array, T: Dictionary, t: float) -> void:
	R.block(S, T, Vector3(WALL + HALF - ground(t).x, 0.0, 0.5), Vector3(HALF, 1.1, 0.5))

# ---------------------------------------------------------------- shared helpers (same text in every clip of this set)
## Smooth curve through rows [[t, a, b, ...], ...] for every column: flows through the keys, never overshoots, rests on equal keys.
static func ch(ks: Array, t: float) -> Array:
	var n := ks.size()
	var o := []
	if t <= float(ks[0][0]):
		return ks[0].slice(1)
	if t >= float(ks[n - 1][0]):
		return ks[n - 1].slice(1)
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = ks[i + 1][0] - ks[i][0]
	var s := (t - float(ks[i][0])) / h
	for c in range(1, ks[0].size()):
		var a: float = ks[i][c]
		var b: float = ks[i + 1][c]
		var m0 := _tan(ks, i, c) * h
		var m1 := _tan(ks, i + 1, c) * h
		o.append((2 * s * s * s - 3 * s * s + 1) * a + (s * s * s - 2 * s * s + s) * m0 + (3 * s * s - 2 * s * s * s) * b + (s * s * s - s * s) * m1)
	return o

static func _tan(ks: Array, i: int, c: int) -> float:
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var h0: float = ks[i][0] - ks[i - 1][0]
	var h1: float = ks[i + 1][0] - ks[i][0]
	var d0: float = (ks[i][c] - ks[i - 1][c]) / h0
	var d1: float = (ks[i + 1][c] - ks[i][c]) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)

static func c1(ks: Array, t: float) -> float:
	return ch(ks, t)[0]

static func c3(ks: Array, t: float) -> Vector3:
	var a := ch(ks, t)
	return Vector3(a[0], a[1], a[2])

## Body part turned by yaw, pitch, roll (same signs as the rig's angles, also good straight down).
static func trn(y: float, p: float, r: float) -> Basis:
	return Basis(Vector3(0, 0, 1), y) * Basis(Vector3(0, 1, 0), -p) * Basis(Vector3(1, 0, 0), r)

static func trk(ks: Array, t: float) -> Basis:   # rows [t, yaw, pitch, roll]
	var a := ch(ks, t)
	return trn(a[0], a[1], a[2])

const HROLL := 0.1587   # head roll of R.combat() in trn() terms: atan(0.16)

## One planted spell of a foot in the world: {d down, u up, s flat sole point, y yaw, p [[t, pitch]..] (toe up +), L pivot from the ankle to the toe, h lift of the swing after it, tk toe drop in that swing}
static func _pl(q: Dictionary, t: float) -> Array:
	var a := c1(q.get("p", [[0.0, 0.0]]), t)
	var y: float = q.y
	var f := Vector3(cos(y), sin(y), 0)
	var L: float = q.get("L", 0.135) if a < 0.0 else -0.11
	var y2 := c1(q.yk, t) if q.has("yk") else y      # yk: the heel swings while the toe stays put
	return [(q.s as Vector3) + f * L - R.fwd(y2, a) * L, y2, a]

static func step(d: Dictionary, k: String, pl: Array, t: float, g := Vector3.ZERO) -> void:
	for i in pl.size():
		var q: Dictionary = pl[i]
		if t <= float(q.u) or i == pl.size() - 1:
			var r := _pl(q, t)
			if t < float(q.d):   # swing into this plant
				var q0: Dictionary = pl[i - 1]
				var a := _pl(q0, q0.u)
				var b := _pl(q, q.d)
				var s := (t - float(q0.u)) / (float(q.d) - float(q0.u))
				var e := s * s * (3.0 - 2.0 * s)
				var up := pow(sin(PI * pow(s, float(q0.get("sk", 0.85)))), 1.3)
				var x: Vector3 = (a[0] as Vector3).lerp(b[0], e)
				r = [x + Vector3(0, float(q0.get("out", 0.0)) * up, float(q0.get("h", 0.08)) * up), lerpf(a[1], b[1], e), lerpf(a[2], b[2], R.ss(0.05, 0.95, s)) - float(q0.get("tk", 0.0)) * sin(PI * s)]
			else:
				var an: float = r[2]
				if float(q.get("L", 0.135)) == 0.135 or an >= 0.0:
					d["c" + k] = "heel" if an > 0.01 else ("ball" if an < -0.01 else "flat")
				else:
					var pn: Dictionary = d.get("pins", {})
					pn["toe " + k] = (r[0] as Vector3) + R.fwd(r[1], an) * float(q.L) - g
					d["pins"] = pn
			d["f" + k] = (r[0] as Vector3) - g
			d["f" + k + "yaw"] = r[1]
			d["f" + k + "pitch"] = r[2]
			return

## The rig's own knee direction, so a clip can blend from it.
static func kdef(d: Dictionary, k: String) -> Vector3:
	var y: float = d["f" + k + "yaw"]
	return Vector3(cos(y), sin(y), 0) * 0.65 + (d.pB as Basis).x * 0.35

## Rifle: w = 1 hung from the eye along rd (head in the gun), w = 0 carried at lp / ld / lu in the chest's own frame.
static func gun(d: Dictionary, w: float, rd: Vector3, rec: float, lp: Vector3, ld: Vector3, lu: Vector3, ru := Vector3(0, 0, 1)) -> void:
	R.sight(d, rd, rec, ru)
	d["rd"] = (d.rd as Vector3).normalized()
	if w >= 1.0:
		return
	var f: Dictionary = R.frames(d).chest
	d["ru"] = ((d.ru as Vector3) - (d.rd as Vector3) * (d.ru as Vector3).dot(d.rd)).normalized()
	var a := Basis(d.rd, (d.ru as Vector3).cross(d.rd), d.ru)
	var x: Vector3 = B.bd(f, ld).normalized()
	var z: Vector3 = B.bd(f, lu)
	z = (z - x * z.dot(x)).normalized()
	var b := Basis(x, z.cross(x), z)
	var q := b.orthonormalized().slerp(a.orthonormalized(), clampf(w, 0.0, 1.0))
	d["rp"] = (B.bp(f, lp) as Vector3).lerp(d.rp, w)
	d["rd"] = q.x
	d["ru"] = q.z

static func kicks(shots: Array, t: float, tau: float, lp := 0.0) -> float:
	var k := 0.0
	for q: float in shots:
		var d := fposmod(t - q, lp) if lp > 0.0 else t - q
		if d >= 0.0 and d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

## Dust as R.dust, but thinner and wider so it never clumps into a hard-edged blob.
static func dust(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6, al := 0.11) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 7:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.45 + 0.75 * sqrt(g)) * (0.4 + 0.12 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.10 + 0.45 * g) * (0.4 + 0.12 * j))
		R.puff(pt, c + o, size * (0.24 + 0.42 * sqrt(g)), Color(0.62, 0.60, 0.52, al * minf(1.0, 0.15 + d * 9.0) * (1.0 - g)))

## One running footfall: contact at time tn, on the ground for st seconds, sole lands at world x.
static func strike(tn: float, st: float, x: float, y: float, yaw := 0.0, h := 0.27, tk := 0.75) -> Dictionary:
	return {"d": tn, "u": tn + st, "s": Vector3(x, y, 0), "y": yaw, "p": [[tn, 0.13], [tn + 0.22 * st, 0.0], [tn + 0.50 * st, 0.0], [tn + st, -0.80]], "h": h, "tk": tk, "sk": 0.72}

## Foot as one rigid thing [sole point, Basis(toe, right, up)], for legs that leave the ground plane.
static func fget(d: Dictionary, k: String) -> Array:
	var f: Array = R._foot(d, k)
	return [f[0], Basis(f[1], (f[2] as Vector3).cross(f[1]), f[2])]

static func fput(d: Dictionary, k: String, a: Array, b: Array, w: float) -> void:   # blend a -> b
	if w <= 0.0 or w >= 1.0:
		d["f" + k] = (b if w >= 1.0 else a)[0]
		d["f" + k + "B"] = (b if w >= 1.0 else a)[1]
		return
	d["f" + k] = (a[0] as Vector3).lerp(b[0], w)
	d["f" + k + "B"] = ((a[1] as Basis).orthonormalized()).slerp((b[1] as Basis).orthonormalized(), w)

static func bas(toe: Vector3, up: Vector3) -> Basis:
	var x := toe.normalized()
	var z := (up - x * x.dot(up)).normalized()
	return Basis(x, z.cross(x), z)

## Keeps a knee out of the ground: tips its direction up just enough.
static func kfloor(d: Dictionary, k: String, zmin := 0.085) -> void:
	if (R.frames(d)["knee_" + k] as Vector3).z >= zmin:
		return
	var k0: Vector3 = (d["k" + k] as Vector3).normalized()
	var k1 := Vector3(k0.x, k0.y, 0).normalized() * 0.4 + Vector3(0, 0, 1)
	var a := 0.0
	var b := 1.0
	for i in 12:
		var m := (a + b) * 0.5
		d["k" + k] = k0.lerp(k1, m)
		if (R.frames(d)["knee_" + k] as Vector3).z >= zmin:
			b = m
		else:
			a = m
	d["k" + k] = k0.lerp(k1, b)
