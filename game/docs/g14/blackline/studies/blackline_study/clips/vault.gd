extends RefCounted
## Runs at 4 m/s, takes off from the left foot, left palm on the wall, both legs swing through on its right, lands right-left and runs on.
## Starts and ends at right foot contact of the same run cycle (0.56 s), rifle at port.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V := 4.0
const CYC := 0.56
const LEN := 1.42
const ST := 0.19
const LOSS := 0.16            # metres the hand plant costs
const WX0 := 2.52             # wall faces, world x
const WX1 := 2.92
const PALM := Vector3(2.69, -0.45, 1.042)
const H0 := 0.565             # palm down
const H1 := 0.760             # palm off
const LAND := 0.86
const LP := Vector3(0.205, 0.150, 0.030)
const LD := Vector3(0.30, -0.60, 0.74)
const LU := Vector3(-0.62, 0.38, 0.56)
const LP2 := Vector3(0.190, 0.200, 0.120)
const LD2 := Vector3(0.80, -0.12, 0.58)
const LU2 := Vector3(-0.50, -0.45, 0.70)
const PEL := [[-0.10, -0.03, 0.0, 0.975], [0.0, -0.03, 0.012, 0.962], [0.09, -0.03, 0.018, 0.935], [0.20, -0.03, 0.0, 0.968], [0.28, -0.05, -0.014, 0.930], [0.36, -0.06, -0.010, 0.880], [0.48, -0.01, 0.030, 1.010], [0.58, 0.0, 0.090, 1.185], [0.66, 0.0, 0.110, 1.245], [0.75, 0.0, 0.080, 1.170],
	[0.86, -0.02, 0.040, 0.945], [0.95, -0.05, 0.025, 0.885], [1.06, -0.03, 0.0, 0.950], [1.14, -0.03, -0.012, 0.962], [1.23, -0.03, -0.018, 0.935], [1.34, -0.03, 0.0, 0.972], [1.42, -0.03, 0.012, 0.962], [1.51, -0.03, 0.018, 0.935]]
const PT := [[-0.14, 0.0, -0.22, 0.0], [0.0, -0.12, -0.22, 0.0], [0.28, 0.12, -0.20, 0.0], [0.46, -0.10, -0.16, 0.16], [0.60, -0.16, -0.08, 0.74], [0.68, -0.10, -0.06, 0.82], [0.78, -0.06, -0.10, 0.42], [0.88, -0.10, -0.24, 0.05], [0.97, -0.06, -0.30, 0.0], [1.14, 0.12, -0.22, 0.0], [1.42, -0.12, -0.22, 0.0], [1.56, 0.0, -0.22, 0.0]]
const CT := [[-0.14, 0.0, -0.30, 0.0], [0.0, 0.07, -0.30, 0.0], [0.28, -0.06, -0.30, 0.0], [0.42, 0.10, -0.44, 0.10], [0.58, 0.16, -0.60, 0.76], [0.68, 0.10, -0.58, 0.88], [0.80, 0.0, -0.48, 0.46], [0.92, 0.02, -0.52, 0.06], [1.00, 0.02, -0.50, 0.0], [1.14, -0.06, -0.33, 0.0], [1.42, 0.07, -0.30, 0.0], [1.56, 0.0, -0.30, 0.0]]
const HT := [[0.0, 0.0, -0.08, 0.0], [0.30, 0.0, -0.18, 0.0], [0.60, 0.0, -0.12, 0.30], [0.70, 0.0, -0.16, 0.34], [0.90, 0.0, -0.14, 0.0], [1.20, 0.0, -0.08, 0.0]]
# soles in the air, body space
const AR := [[0.22, -0.38, 0.08, 0.30], [0.32, -0.10, 0.15, 0.48], [0.42, 0.25, 0.32, 0.88], [0.52, 0.48, 0.54, 1.16], [0.64, 0.50, 0.64, 1.20], [0.72, 0.52, 0.50, 0.98], [0.86, 0.40, 0.16, 0.12]]
const AL := [[0.45, -0.34, -0.06, 0.30], [0.53, -0.42, 0.06, 0.64], [0.62, -0.28, 0.33, 1.09], [0.69, -0.09, 0.48, 1.18], [0.77, 0.06, 0.42, 1.06], [0.88, 0.02, 0.06, 0.62], [1.00, 0.10, -0.06, 0.32]]

static func info() -> Dictionary:
	return {"title": "One-hand vault", "len": LEN, "loop": false}

static func ground(t: float) -> Vector2:
	return Vector2(V * t - LOSS * R.ss(0.42, 0.96, t), 0)

static func foot_at(d: Dictionary, k: String, pl: Array, air: Array, t: float, w: float, roll: float, pitch: float) -> void:
	var g := Vector3(ground(t).x, 0, 0)
	step(d, k, pl, t, g)
	if w > 0.0:
		var a := fget(d, k)
		fput(d, k, a, [c3(air, t), trn(0.05, pitch, roll)], w)
		d.erase("c" + k)

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, 0, 0)
	var d := {"pel": c3(PEL, t), "pB": trk(PT, t), "cB": trk(CT, t), "hB": trk(HT, t), "hoff": Vector3(0.02, 0, 0)}
	var gl := V * LAND - LOSS * R.ss(0.42, 0.96, LAND)
	var ge := V - 0.0
	var rs := [strike(0.0, ST, 0.36, 0.085), strike(LAND, 0.21, gl + 0.35, 0.10), strike(LEN, ST, ge * LEN - LOSS + 0.36, 0.085)]
	var ls := [strike(-0.28, ST, -0.28 * V + 0.36, -0.085), strike(0.28, 0.165, 0.28 * V + 0.38, -0.085), strike(1.14, ST, 1.14 * V - LOSS + 0.36, -0.085), strike(1.70, ST, 1.70 * V - LOSS + 0.36, -0.085)]
	foot_at(d, "r", rs, AR, t, R.ss(0.185, 0.32, t) * (1.0 - R.ss(0.70, LAND, t)), 0.80 * R.ss(0.36, 0.54, t) * (1.0 - R.ss(0.68, 0.84, t)), 0.10)
	foot_at(d, "l", ls, AL, t, R.ss(0.445, 0.54, t) * (1.0 - R.ss(0.84, 1.08, t)), 0.80 * R.ss(0.48, 0.62, t) * (1.0 - R.ss(0.72, 0.88, t)), -0.30)
	var air := R.ss(0.44, 0.55, t) * (1.0 - R.ss(0.84, 1.00, t))
	d["kl"] = kdef(d, "l").normalized().lerp(Vector3(0.90, 0.40, 0.15).lerp(Vector3(0.60, 0.30, 0.90), R.ss(0.54, 0.70, t)).normalized(), air)
	d["kr"] = kdef(d, "r").normalized().lerp(Vector3(0.75, 0.22, 0.55).normalized(), R.ss(0.20, 0.46, t) * (1.0 - R.ss(0.70, 0.84, t)))
	var one := R.ss(0.34, 0.52, t) * (1.0 - R.ss(0.78, 1.00, t))
	d["lgrip"] = 0.60
	d["polel"] = Vector3(-0.2, -0.7, -1.0).lerp(Vector3(-0.9, -0.6, 0.1), one)
	d["poler"] = Vector3(-0.6, 0.6, -0.8)
	gun(d, 0.0, Vector3(1, 0, 0), 0.0, LP.lerp(LP2, one), LD.lerp(LD2, one), LU.lerp(LU2, one))
	# left hand: rifle -> wall -> rifle
	var plant := {"p": PALM - g, "x": Vector3(1, -0.30, 0), "z": Vector3(0, 0, 1), "curl": 0.12}
	if t > 0.32 and t < 1.02:
		if t < H0:
			var w := R.ss(0.32, H0, t)
			plant.p = PALM - Vector3(ground(H0).x, 0, 0) + Vector3(0, 0, 0.10) * sin(PI * w)
			plant.x = Vector3(1, -0.30, 0.7 * (1.0 - R.ss(0.46, H0, t)))
			plant.z = Vector3(-0.7 * (1.0 - R.ss(0.46, H0, t)), 0, 1)
			d["lh"] = ["rifle", plant, w]
		elif t <= H1:
			d["lh"] = plant
			var pn: Dictionary = d.get("pins", {})
			pn["palm l"] = plant.p
			d["pins"] = pn
		else:
			var w := R.ss(H1, 1.02, t)
			d["lh"] = [plant, "rifle", w]
			plant.p = PALM - Vector3(ground(H1).x + 0.35 * R.ss(H1 - 0.12, H1 + 0.16, t) - 0.35 * R.ss(H1 - 0.12, H1 + 0.16, H1), 0, 0)
	return d

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t).x
	dust(S, Vector3(0.28 * V + 0.52 - g, -0.085, 0), t - 0.44, 0.11, Vector3(-0.10, 0, 0), 0.4)
	dust(S, Vector3(PALM.x - g, PALM.y, 1.01), t - H0, 0.06, Vector3(0.03, 0, 0), 0.3)
	dust(S, Vector3(ground(LAND).x + 0.45 - g, 0.10, 0), t - LAND, 0.15, Vector3(0.04, 0.04, 0), 0.5)

static func props(S: Array, T: Dictionary, t: float) -> void:
	R.block(S, T, Vector3((WX0 + WX1) * 0.5 - ground(t).x, 0.05, 0.5), Vector3((WX1 - WX0) * 0.5, 1.15, 0.5))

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
