extends RefCounted
## Combat side-step to the LEFT at 1.6 m/s, chest and gun dead ahead. Not the mirror of the right one: the front (left) foot leads, so the hips open
## to the left under a chest that stays bladed; long reaching step, then the right foot is pulled in fast on its ball BEHIND the left heel (uneven beat).
## Phase 0 = LEFT foot lands. Join: any multiple of CYC, or from R.combat() with a 0.15 s blend.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 1.6
const DIR := Vector2(0, -1)
const CYC := 0.60
const LEN := 3.0
const LAG := 0.56          # the right foot lands this much of a cycle after the left
const SHOTS := [0.34, 0.42, 1.12, 1.20, 1.28, 2.10, 2.18, 2.26]
const TRACER := [0, 2, 4, 5, 7]
const AIM := [[0.0, 0.0], [0.66, 0.0], [0.80, -0.128], [0.84, -0.120], [1.60, -0.120], [1.77, 0.098], [1.81, 0.090], [2.62, 0.090], [2.78, 0.0]]
const FL := {"dt": 0.62, "c": Vector3(0.175, -0.285, 0), "y": -0.62, "a0": 0.20, "u0": 0.16, "a1": -0.38, "u1": 0.66, "h": 0.058}
const FR := {"dt": 0.56, "c": Vector3(-0.200, 0.235, 0), "y": 0.24, "a0": -0.30, "u0": 0.24, "a1": -0.62, "u1": 0.46, "h": 0.046, "sk": 0.75, "arc": Vector3(-0.045, 0, 0)}

static func info() -> Dictionary:
	return {"title": "Strafe left, firing", "len": LEN, "loop": true, "cw": 58, "ch": 36}

static func ground(t: float) -> Vector2:
	return DIR * V * t

## One foot of the gait at its own phase p (0 = touch-down). c = middle of its planted path. dt / ht = share of the cycle on the ground,
## a0 / a1 = foot pitch at touch-down / push-off (toe up +). Planted: it slides back exactly as fast as the body goes on.
static func plant(p: float, q: Dictionary) -> Array:   # [sole point, pitch, contact]
	var u: float = p / float(q.dt)
	var st: float = V * CYC * float(q.dt)
	var g: Vector2 = DIR * (st * 0.5 - V * CYC * p)
	var a := 0.0
	var con := "flat"
	if u < float(q.u0):
		a = float(q.a0) * (1.0 - R.ss(0.0, float(q.u0), u))
		con = "heel" if a > 0.0 else "ball"
	elif u > float(q.u1):
		a = float(q.a1) * pow((u - float(q.u1)) / (1.0 - float(q.u1)), 1.7)
		con = "heel" if a > 0.0 else "ball"
	var L := 0.135 if con != "heel" else -0.11
	var y: float = q.y
	var f := Vector3(cos(y), sin(y), 0)
	return [(q.c as Vector3) + Vector3(g.x, g.y, 0) + f * L - R.fwd(y, a) * L, a, con]

static func foot(p: float, q: Dictionary) -> Array:
	p = fposmod(p, 1.0)
	var dt: float = q.dt
	if p < dt:
		return plant(p, q)
	var s := (p - dt) / (1.0 - dt)
	var a0 := plant(dt - 0.000001, q)
	var a1 := plant(0.0, q)
	var dv: Vector3 = Vector3(DIR.x, DIR.y, 0) * V * CYC * (1.0 - dt)      # leaves and meets the ground at ground speed: no skid
	var q0: Vector3 = a0[0]
	var q1: Vector3 = a1[0]
	var x := (2*s*s*s - 3*s*s + 1) * q0 - (s*s*s - 2*s*s + s) * dv + (3*s*s - 2*s*s*s) * q1 - (s*s*s - s*s) * dv
	x.z = lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + float(q.h) * pow(sin(PI * pow(s, float(q.get("sk", 0.85)))), 1.4)
	x += (q.get("arc", Vector3.ZERO) as Vector3) * sin(PI * s) * sin(PI * s)
	return [x, lerpf(a0[1], a1[1], R.ss(0.05, 0.90, s)) - float(q.get("tk", 0.0)) * sin(PI * s), ""]

static func aim_yaw(t: float) -> float:
	return c1(AIM, fposmod(t, LEN))

## w = 0: the same stance without the walk in it; that is where the eye belongs.
static func body(t: float, w: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var ay := aim_yaw(t)
	var k := kicks(SHOTS, t, 0.040, LEN)
	var slow := kicks(SHOTS, t, 0.11, LEN)
	var side := w * sin(TAU * (p - 0.04))           # + while the left foot carries
	var bob := w * (0.65 * cos(TAU * (p - 0.10)) + 0.5 * cos(2.0 * TAU * (p - 0.08)))      # one deep beat on the long step, one light one on the close
	var push := w * sin(TAU * (p - 0.62))           # the right leg shoves off, the hips glide on
	var z := Vector3(0, 0, 1)
	return {"pel": Vector3(-0.055 - 0.004 * slow, -0.020 * side - 0.014 * push, 0.898 - 0.010 * bob),
		"pyaw": -0.10 + 0.38 * aim_yaw(t + 0.03) - 0.08 * w * cos(TAU * p), "ppitch": -0.20 + 0.012 * push, "proll": 0.050 * side + 0.03,
		"cyaw": 0.37 + ay + 0.010 * k + 0.035 * w * cos(TAU * (p - 0.08)), "cpitch": -0.49 + 0.012 * slow + 0.010 * w * cos(TAU * (p - 0.18)), "croll": 0.040 - 0.022 * w * sin(TAU * (p - 0.12)),
		"hyaw": ay + 0.02, "hpitch": -0.20, "hroll": 0.16, "hoff": Vector3(0.045, 0.060, -0.062).rotated(z, ay),
		"lgrip": 0.63, "polel": Vector3(0.15, -0.30, -1.0).rotated(z, ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(z, ay)}

static func pose(t: float) -> Dictionary:
	var p := t / CYC
	var d := body(t, 1.0)
	d["hoff"] = (d.hoff as Vector3) + R.eye(R.full(body(t, 0.0))) - R.eye(R.full(d))      # the neck soaks up the steps: the eye glides on a rail
	var fl := foot(p, FL)
	var fr := foot(p - LAG, FR)
	for k: Array in [["r", fr, FR], ["l", fl, FL]]:
		d["f" + k[0]] = k[1][0]
		d["f" + k[0] + "pitch"] = k[1][1]
		d["f" + k[0] + "yaw"] = float(k[2].y)
		d["c" + k[0]] = k[1][2]
	var kk := kicks(SHOTS, t, 0.040, LEN)
	var slow := kicks(SHOTS, t, 0.11, LEN)
	var up := 0.006 * kk + 0.009 * slow
	var gy := aim_yaw(t) + 0.004 * slow
	return R.sight(R.full(d), Vector3(cos(gy) * cos(up), sin(gy) * cos(up), sin(up)), 0.016 * kk)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.shots(S, T, t, LEN, SHOTS, TRACER, func(t0): return R.rifle_muzzle(pose(t0)), ground)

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
