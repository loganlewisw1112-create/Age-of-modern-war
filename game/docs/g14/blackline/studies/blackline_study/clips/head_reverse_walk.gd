extends RefCounted
## Patrol walk, 1.5 m/s, that never breaks step while the head turns right round: three locks over the right shoulder to dead astern, watches,
## tilts, then whips back to the front. The shoulders and the gun do not react at all. Five strides. Phase 0 = LEFT heel strike, same gait and same
## first pose as walk.gd (join at any multiple of CYC while the head is forward: t < 0.5 or t > 4.2).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 1.5
const CYC := 1.04
const LEN := 5.2
const DUTY := 0.61
const TOE := -0.62      # heel lift at push-off
const HEELA := 0.27     # toe lift at heel strike
const FRONT := -0.10
# [t, yaw, pitch, roll] of the head: lock, lock, lock ... track ... tilt ... whip
const HEAD := [[0.0, FRONT, -0.133, 0.0], [0.56, FRONT, -0.133, 0.0], [0.60, FRONT - 0.05, -0.12, 0.0], [0.80, 1.02, -0.06, 0.0], [0.90, 1.02, -0.06, 0.0], [1.08, 2.10, -0.04, 0.0], [1.18, 2.10, -0.04, 0.0], [1.37, 3.17, -0.10, 0.0], [1.43, PI, -0.10, 0.0],
	[1.92, PI, -0.10, 0.0], [2.02, 3.50, -0.12, 0.0], [2.50, 3.50, -0.12, 0.0], [2.64, 2.86, -0.10, 0.0], [2.98, 2.86, -0.10, 0.0], [3.12, 2.90, -0.14, 0.24], [3.58, 2.90, -0.14, 0.24], [3.66, 2.96, -0.10, 0.0], [3.70, 2.96, -0.10, 0.0], [3.98, FRONT - 0.07, -0.13, 0.0], [4.08, FRONT, -0.133, 0.0], [LEN, FRONT, -0.133, 0.0]]

static func info() -> Dictionary:
	return {"title": "Head turns backwards, walking", "len": LEN, "loop": true, "cw": 52, "ch": 36}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## One foot at cycle phase p (0 = heel strike): [sole point, pitch].
static func foot(p: float, y: float) -> Array:
	var st := V * CYC * DUTY
	var x0 := st * 0.5 - 0.005
	const BALL := 0.135
	const HEEL := 0.11
	if p < DUTY:
		var u := p / DUTY
		var gx := x0 - V * CYC * p
		if u < 0.17:
			var a := HEELA * (1.0 - R.ss(0.0, 0.17, u))
			return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a]
		var b := TOE * pow(clampf((u - 0.52) / 0.48, 0.0, 1.0), 1.9)
		return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = foot(DUTY - 0.00001, y)[0]
	var q1: Vector3 = foot(0.0, y)[0]
	var dv := V * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x - (s*s*s - 2*s*s + s) * dv + (-2*s*s*s + 3*s*s) * q1.x - (s*s*s - s*s) * dv
	var z := lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + 0.050 * pow(sin(PI * pow(s, 0.72)), 1.4)
	var a := lerpf(TOE, HEELA, R.ss(0.10, 0.86, s)) - 0.16 * sin(PI * clampf(s / 0.30, 0.0, 1.0))
	return [Vector3(x, y - signf(y) * 0.018 * sin(PI * s), z), a]

static func contact(p: float) -> String:
	return "" if p >= DUTY else ("heel" if p / DUTY < 0.17 else ("flat" if p / DUTY < 0.52 else "ball"))

## Rifle and elbows of a rest pose, carried along by the moving chest.
static func carry(p: Dictionary, rest: Dictionary, shift := Vector3.ZERO, tip := 0.0) -> void:
	var a: Dictionary = R.frames(rest).chest
	var b: Dictionary = R.frames(p).chest
	var X: Vector3 = B.bd(a, Vector3(1, 0, 0))
	var Y: Vector3 = B.bd(a, Vector3(0, 1, 0))
	var Z: Vector3 = B.bd(a, Vector3(0, 0, 1))
	var o: Vector3 = B.bp(a, Vector3.ZERO)
	var loc := func(v: Vector3) -> Vector3: return Vector3(v.dot(X), v.dot(Y), v.dot(Z))
	p.rp = B.bp(b, loc.call((rest.rp as Vector3) - o) + shift)
	for k in ["rd", "ru", "polel", "poler"]:
		p[k] = B.bd(b, loc.call(rest[k]))
	p.rd = ((p.rd as Vector3).normalized() + Vector3(0, 0, tip)).normalized()
	p.lgrip = rest.lgrip

static func body(t: float, w: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var side := w * sin(TAU * (p - 0.06))             # + while the left leg carries
	var up := w * cos(2.0 * TAU * (p - 0.30))         # highest over the planted leg, lowest just after heel strike
	return {"pel": Vector3(0.006 * w * sin(2.0 * TAU * (p - 0.05)), -0.026 * side, 1.052 + 0.014 * up),
		"pyaw": 0.11 * w * cos(TAU * (p - 0.02)), "ppitch": -0.07, "proll": 0.045 * w * sin(TAU * (p - 0.02)),
		"cyaw": 0.12 - 0.085 * w * cos(TAU * (p - 0.07)), "cpitch": -0.18 + 0.014 * w * cos(2.0 * TAU * (p - 0.14)), "croll": -0.022 * w * sin(TAU * (p - 0.10)),
		"hoff": Vector3(0.034, 0.010 * side, -0.016 - 0.006 * up)}

static func pose(t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var p := fposmod(t / CYC, 1.0)
	var pr := fposmod(p + 0.5, 1.0)
	var fl := foot(p, -0.095)
	var fr := foot(pr, 0.095)
	var d := body(t, 1.0)
	var h := ch(HEAD, t)
	d["hyaw"] = h[0]
	d["hpitch"] = h[1]
	d["hroll"] = float(h[2]) + 0.05 * FRONT * (1.0 - R.ss(0.5, 0.8, t) + R.ss(3.8, 4.1, t))
	# while it looks back the head hangs still in the air, the walk goes on underneath it
	var still := R.ss(0.60, 1.30, t) * (1.0 - R.ss(3.70, 4.10, t))
	var gap: Vector3 = B.bp(R.frames(R.full(body(t, 0.0))).head, Vector3.ZERO) - B.bp(R.frames(R.full(d)).head, Vector3.ZERO)
	d["hoff"] = (d.hoff as Vector3) + gap * still + Vector3(-0.030, 0.0, 0.022) * still
	for q: Array in [["fl", fl[0]], ["fr", fr[0]], ["flpitch", fl[1]], ["frpitch", fr[1]], ["flyaw", -0.06], ["fryaw", 0.10], ["cl", contact(p)], ["cr", contact(pr)]]:
		d[q[0]] = q[1]
	d = R.full(d)
	carry(d, R.ready(), Vector3(0.0, 0.0, 0.007 * cos(2.0 * TAU * (p - 0.38))), 0.022 * cos(2.0 * TAU * (p - 0.42)))
	return d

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
