extends RefCounted
## R.combat() -> right knee, left hand, chest -> stable prone aim. ground() carries it 1.05 m forward. prone_fire continues from the last frame.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 1.10
# ---------------------------------------------------------------- the stable prone aim (identical in prone_dive and prone_fire)
const G_END := 1.05                          # metres the dive travels
const P_PEL := Vector3(0.900, 0.0, 0.140)    # world of the dive
const P_PT := [0.08, -1.50, 0.0]
const P_CT := [0.34, -1.02, 0.0]
const P_TW := 0.12
const P_HB := [0.02, -0.06, 0.14]
const P_HOFF := Vector3(0.045, 0.070, 0.012)
const FL := [{"d": -1.0, "u": 0.30, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[0.12, 0.0], [0.30, -0.75]], "h": 0.13, "tk": 0.3},
	{"d": 0.61, "u": 9.0, "s": Vector3(-0.310, -0.250, 0), "y": -0.22, "L": 0.19, "p": [[0.61, -1.15], [0.73, -1.40]]}]
const FR := [{"d": -1.0, "u": 9.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "yk": [[0.05, 0.55], [0.55, 0.26]], "L": 0.19, "p": [[0.04, 0.0], [0.38, -1.00], [0.64, -1.38], [0.76, -1.40]]}]
const KL := Vector3(0.10, -1.0, -0.62)
const KR := Vector3(0.10, 1.0, -0.55)
const EL := Vector3(-0.15, -0.55, -1.0)
const ER := Vector3(-0.10, 0.75, -1.0)

# the fall: load onto the front foot, topple, right knee takes the ground at 0.38, hips swing over it, chest lands at 0.63
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.09, -0.020, -0.006, 0.905], [0.20, 0.120, 0.0, 0.800], [0.30, 0.300, 0.010, 0.655], [0.38, 0.460, 0.015, 0.560], [0.46, 0.640, 0.010, 0.478], [0.54, 0.800, 0.0, 0.320], [0.61, 0.888, 0.0, 0.158],
	[0.65, 0.902, 0.0, 0.128], [0.74, 0.900, 0.0, 0.146], [0.86, 0.900, 0.0, 0.140]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.10, 0.18, -0.34, 0.0], [0.24, 0.08, -0.62, 0.0], [0.38, 0.03, -0.86, 0.0], [0.52, 0.02, -1.24, 0.0], [0.64, 0.03, -1.54, 0.0], [0.80, 0.08, -1.50, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.11, 0.32, -0.66, 0.0], [0.26, 0.20, -0.90, 0.0], [0.42, 0.10, -1.02, 0.0], [0.56, 0.06, -1.14, 0.0], [0.67, 0.08, -1.24, 0.0], [0.82, 0.30, -0.98, 0.0], [0.94, 0.34, -1.02, 0.0]]
const TW := [[0.10, 0.0], [0.34, 0.42], [0.50, 0.42], [0.68, 0.12], [0.80, 0.12]]
const HT := [[0.0, 0.02, -0.20, HROLL], [0.16, 0.02, -0.26, 0.10], [0.40, 0.0, -0.10, 0.0], [0.60, 0.0, 0.02, 0.0], [0.67, 0.0, -0.10, 0.02], [0.86, 0.02, -0.06, 0.14]]
const HO := [[0.0, 0.045, 0.060, -0.062], [0.30, 0.030, 0.020, 0.0], [0.62, 0.030, 0.020, 0.010], [0.90, 0.045, 0.070, 0.012]]
const PALM := Vector3(1.40, -0.30, 0.035)

static func info() -> Dictionary:
	return {"title": "Dive to prone", "len": LEN, "loop": false}

static func ground(t: float) -> Vector2:
	return Vector2(c1([[0.06, 0.0], [0.20, 0.16], [0.38, 0.55], [0.54, 0.92], [0.68, G_END]], t), 0)

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, 0, 0)
	var d := {"pel": c3(PEL, t) - g, "pB": trk(PT, t), "cB": trk(CT, t) * Basis(Vector3(0, 0, 1), c1(TW, t)), "hB": trk(HT, t), "hoff": c3(HO, t)}
	step(d, "l", FL, t, g)
	step(d, "r", FR, t, g)
	var kn := R.ss(0.08, 0.36, t)
	var fl := R.ss(0.44, 0.64, t)
	d["kr"] = kdef(d, "r").lerp(Vector3(0.7, 0.15, -0.75), kn).lerp(KR, fl)
	d["kl"] = kdef(d, "l").lerp(Vector3(0.9, -0.35, -0.25), R.ss(0.25, 0.45, t)).lerp(KL, fl)
	d["lgrip"] = lerpf(0.63, 0.60, R.ss(0.3, 0.6, t))
	var up := R.ss(0.70, 0.95, t)
	var rel := R.ss(0.06, 0.26, t) * (1.0 - R.ss(0.70, 0.93, t))
	# the rifle: never leaves the target line, rides ahead of the right shoulder on one hand, muzzle high as the chest hits
	R.sight(d, Vector3(1, 0, 0))
	if rel > 0.0:
		var sh: Vector3 = R.frames(d).shoulder_r
		var lift := 0.16 + 0.10 * R.ss(0.45, 0.62, t) - 0.12 * R.ss(0.64, 0.74, t)
		var rd := Vector3(cos(lift), 0.05, sin(lift)).normalized()
		d["rd"] = (d.rd as Vector3).slerp(rd, rel)
		d["ru"] = (Vector3(0, 0.12 * rel, 1) - (d.rd as Vector3) * (d.rd as Vector3).dot(Vector3(0, 0.12 * rel, 1))).normalized()
		d["rp"] = (d.rp as Vector3).lerp(sh + Vector3(0.09, -0.015, 0.075), rel)
	d["polel"] = Vector3(0.15, -0.30, -1.0).lerp(Vector3(-0.55, -1.0, -0.02), R.ss(0.1, 0.4, t)).lerp(EL, up)
	d["poler"] = Vector3(-0.25, 0.42, -1.0).lerp(Vector3(-0.3, 1.0, -0.75), R.ss(0.1, 0.4, t)).lerp(ER, up)
	# left hand: off the rifle, out front, palm takes the fall, elbow folds, back to the rifle
	var reach := {"p": PALM - g, "x": Vector3(1, -0.25, 0.0), "z": Vector3(0, 0, 1), "curl": 0.10}
	var out := R.ss(0.08, 0.50, t)
	if t < 0.50:
		reach.p += Vector3(0, -0.05, 0.10) * sin(PI * out)
		reach.x = Vector3(1, -0.25, 0.9 * (1.0 - R.ss(0.34, 0.50, t)))
		reach.z = Vector3(-0.9 * (1.0 - R.ss(0.34, 0.50, t)), 0, 1)
		var sl: Vector3 = R.frames(d).shoulder_l
		reach.p = sl + ((reach.p as Vector3) - sl).limit_length(0.585)
		d["lh"] = "rifle" if out <= 0.0 else ["rifle", reach, out]
	elif t < 0.74:
		d["lh"] = reach
		var pn: Dictionary = d.get("pins", {})
		pn["palm l"] = reach.p
		d["pins"] = pn
	else:
		var b := R.ss(0.74, 0.97, t)
		reach.p += Vector3(0, -0.02, 0.05) * sin(PI * b)
		d["lh"] = "rifle" if b >= 1.0 else [reach, "rifle", b]
	return d

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := Vector3(ground(t).x, 0, 0)
	dust(S, Vector3(0.46, 0.16, 0) - g, t - 0.38, 0.14, Vector3(0.05, 0.08, 0), 0.5)
	dust(S, PALM * Vector3(1, 1, 0) - g, t - 0.50, 0.12, Vector3(0.05, -0.08, 0), 0.45)
	for e: float in [-1.0, 1.0]:
		dust(S, Vector3(1.10, 0.24 * e, 0) - g, t - 0.62, 0.24, Vector3(0.06, 0.26 * e, 0), 0.48)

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
