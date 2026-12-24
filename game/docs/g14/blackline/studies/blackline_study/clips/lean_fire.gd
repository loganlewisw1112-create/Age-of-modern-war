extends RefCounted
## Behind the right edge of a wall: high ready in cover -> lean out right, two bursts -> snap back. Loops in cover. Feet never move.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 2.4
const SHOTS := [0.66, 0.74, 0.82, 1.08, 1.16]
const TRACER := [0, 2, 4]
const EDGE := 0.40            # y of the wall's right edge
const WX := 0.95              # middle of the wall's thickness
const FL := [{"d": -1.0, "u": 9.0, "s": Vector3(0.17, -0.27, 0), "y": -0.10}]
const FR := [{"d": -1.0, "u": 9.0, "s": Vector3(-0.15, 0.235, 0), "y": 0.40}]
const PEL := [[0.0, -0.070, -0.100, 0.985], [0.20, -0.070, -0.100, 0.985], [0.31, -0.080, -0.140, 0.955], [0.44, -0.030, 0.050, 0.925], [0.57, 0.000, 0.165, 0.900], [0.63, 0.000, 0.158, 0.905], [1.28, 0.000, 0.158, 0.905],
	[1.36, 0.004, 0.172, 0.895], [1.47, -0.040, 0.020, 0.935], [1.60, -0.078, -0.125, 0.965], [1.72, -0.072, -0.096, 0.982], [1.90, -0.070, -0.100, 0.985]]
const PT := [[0.0, 0.10, -0.12, 0.0], [0.20, 0.10, -0.12, 0.0], [0.32, 0.02, -0.18, 0.05], [0.56, 0.16, -0.20, -0.20], [1.32, 0.16, -0.20, -0.20], [1.62, 0.06, -0.15, 0.05], [1.80, 0.10, -0.12, 0.0]]
const CT := [[0.0, 0.14, -0.20, 0.0], [0.22, 0.14, -0.20, 0.0], [0.34, 0.04, -0.30, 0.10], [0.48, 0.24, -0.40, -0.30], [0.60, 0.36, -0.42, -0.56], [0.67, 0.36, -0.41, -0.53], [1.32, 0.36, -0.41, -0.53], [1.40, 0.36, -0.42, -0.48], [1.62, 0.06, -0.26, 0.09], [1.78, 0.15, -0.19, -0.01], [1.92, 0.14, -0.20, 0.0]]
const HT := [[0.0, 0.10, -0.08, 0.0], [0.12, 0.34, -0.10, 0.0], [0.30, 0.34, -0.12, 0.04], [0.46, 0.10, -0.18, -0.12], [0.58, 0.02, -0.18, -0.14], [1.34, 0.02, -0.18, -0.14], [1.50, 0.16, -0.14, -0.05], [1.66, 0.02, -0.12, 0.02], [1.82, -0.16, -0.08, 0.0], [2.10, -0.16, -0.08, 0.0], [2.34, 0.10, -0.08, 0.0]]
const HO := [[0.24, 0.03, 0.0, -0.01], [0.56, 0.045, 0.045, -0.072], [1.32, 0.045, 0.045, -0.072], [1.58, 0.03, 0.0, -0.01]]
const GUNW := [[0.43, 0.0], [0.50, 0.22], [0.63, 1.0], [1.30, 1.0], [1.49, 0.0]]
const AIM := [[0.86, 0.0], [0.98, 0.070], [1.02, 0.066], [1.30, 0.066], [1.45, 0.0]]

static func info() -> Dictionary:
	return {"title": "Lean out of cover and fire", "len": LEN, "loop": true}

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var ay := c1(AIM, t)
	var k := kicks(SHOTS, t, 0.040)
	var slow := kicks(SHOTS, t, 0.11) * (1.0 - R.ss(1.3, 1.6, t))
	var cover := (1.0 - R.ss(0.2, 0.34, t)) + R.ss(1.75, 2.0, t)
	var br := sin(TAU * 2.0 * t / LEN) * cover
	var d := {"pel": c3(PEL, t) + Vector3(-0.002 * slow, 0, 0.002 * br), "pB": trk(PT, t),
		"cB": Basis(Vector3(0, 0, 1), 0.8 * ay + 0.010 * k) * trk(CT, t) * Basis(Vector3(0, 1, 0), -0.012 * slow - 0.006 * br), "hB": Basis(Vector3(0, 0, 1), ay) * trk(HT, t), "hoff": c3(HO, t)}
	step(d, "l", FL, t)
	step(d, "r", FR, t)
	d["lgrip"] = 0.62
	var w := c1(GUNW, t)
	d["polel"] = Vector3(-0.15, -0.45, -1.0).lerp(Vector3(0.15, -0.30, -1.0), w)
	d["poler"] = Vector3(-0.45, 0.30, -1.0).lerp(Vector3(-0.30, 0.30, -1.0), w)
	var up := 0.006 * k + 0.009 * slow
	gun(d, w, Vector3(cos(ay) * cos(up), sin(ay) * cos(up), sin(up)), 0.016 * k, Vector3(0.235, 0.085, 0.090), Vector3(0.12, -0.12, 0.98), Vector3(-0.96, 0.05, 0.20), Vector3(0, 0.20, 1))
	return d

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)))

static func props(S: Array, T: Dictionary, _t: float) -> void:
	R.block(S, T, Vector3(WX, EDGE - 0.80, 1.30), Vector3(0.15, 0.80, 1.30))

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
