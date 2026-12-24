extends RefCounted
## Prone, dug in, three aimed bursts. Starts and ends on the last frame of prone_dive.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 2.4
const SHOTS := [0.34, 0.42, 0.50, 1.06, 1.14, 1.74, 1.82, 1.90]
const TRACER := [0, 2, 3, 5, 7]
const AIM := [[0.12, 0.0, 0.0], [0.25, -0.150, 0.010], [0.29, -0.144, 0.010], [0.80, -0.144, 0.010], [0.93, 0.130, -0.004], [0.97, 0.124, -0.004], [1.46, 0.124, -0.004], [1.59, -0.006, 0.012], [1.63, 0.0, 0.012], [2.08, 0.0, 0.012], [2.30, 0.0, 0.0]]   # [t, yaw, pitch]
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

static func info() -> Dictionary:
	return {"title": "Firing from prone", "len": LEN, "loop": true}

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var g := Vector3(G_END, 0, 0)
	var a := ch(AIM, t)
	var early: float = ch(AIM, t + 0.03)[0]
	var ay: float = a[0]
	var k := kicks(SHOTS, t, 0.040, LEN)
	var slow := kicks(SHOTS, t, 0.12, LEN)
	slow *= R.ss(0.0, 0.2, t) * (1.0 - R.ss(2.15, 2.4, t))
	k *= 1.0 - R.ss(2.15, 2.4, t)
	var br := sin(TAU * 2.0 * t / LEN)                # hydraulics idle: 2-3 mm at the chest, zero at both ends
	var z := Vector3(0, 0, 1)
	var d := {"pel": P_PEL - g + Vector3(-0.0015 * slow, -0.010 * early, 0), "pB": Basis(z, 0.15 * early) * trn(P_PT[0], P_PT[1], P_PT[2]),
		"cB": Basis(z, 0.35 * early + 0.35 * ay + 0.004 * slow) * trn(P_CT[0], P_CT[1] + 0.010 * slow + 0.006 * br, P_CT[2] - 0.10 * ay) * Basis(z, P_TW),
		"hB": Basis(z, ay) * trn(P_HB[0], P_HB[1] + 0.5 * float(a[1]) + 0.006 * slow, P_HB[2]), "hoff": P_HOFF.rotated(z, ay) + Vector3(-0.002 * slow, 0, 0)}
	step(d, "l", FL, 5.0, g)
	step(d, "r", FR, 5.0, g)
	d["kr"] = KR
	d["kl"] = KL
	d["lgrip"] = 0.60
	d["polel"] = EL.rotated(z, ay)
	d["poler"] = ER.rotated(z, ay)
	var up: float = float(a[1]) + 0.005 * k + 0.007 * slow
	var gy := ay + 0.003 * slow
	return R.sight(d, Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up)), 0.016 * k)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)))
	for i: int in [0, 3, 5]:      # muzzle blast lifts a little dust off the ground under the suppressor
		var m: Vector3 = R.rifle_muzzle(pose(SHOTS[i])).p
		dust(S, Vector3(m.x + 0.05, m.y, 0), fposmod(t - float(SHOTS[i]) - 0.02, LEN), 0.11, Vector3(0.10, 0, 0), 0.5)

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
