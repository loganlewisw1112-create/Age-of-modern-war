extends RefCounted
## Rifle flat on its back, it drops to knuckles and toes and gallops, 6 m/s: right fist, left fist, folds up under itself, left foot, right foot,
## stretches out. The spine opens and closes like a spring; the head hangs level and never leaves the prey. One stride per loop.
## Phase 0 = RIGHT fist lands. Join: from sprint.gd with a 0.2 s blend (rifle goes to the back in that blend, or start with it slung).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")

const V := 6.0
const CYC := 0.52
const LEN := 0.52
const FX := -0.500     # middle of a foot's ground path; a fist has 0.265
const HD := 0.165       # share of the stride a fist is on the ground
const FD := 0.300       # ... a foot
const PH := {"hr": 0.0, "hl": 0.115, "fl": 0.475, "fr": 0.585}      # touch-downs
const KN := 0.105       # wrist to the knuckles that carry it

static func info() -> Dictionary:
	return {"title": "Gallop on all fours", "len": LEN, "loop": true, "cw": 52, "ch": 28}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## Contact point of a limb: planted it goes back with the ground, in the air it leaves and lands at ground speed. [point, share of stance 0..1, share of swing 0..1]
static func limb(p: float, dt: float, cx: float, y: float, h: float, sk: float) -> Array:
	p = fposmod(p, 1.0)
	var st := V * CYC * dt
	if p < dt:
		return [Vector3(cx + st * 0.5 - V * CYC * p, y, 0), p / dt, -1.0]
	var s := (p - dt) / (1.0 - dt)
	var dv := V * CYC * (1.0 - dt)
	# ground speed at both ends dies away within a few hundredths of a second, so the limb never shoots past its reach
	var k := 0.35
	var x := (2*s*s*s - 3*s*s + 1) * (cx - st * 0.5) - (s*s*s - 2*s*s + s) * dv * k + (3*s*s - 2*s*s*s) * (cx + st * 0.5) - (s*s*s - s*s) * dv * k
	x += dv * (1.0 - k) * ((1.0 - s) * exp(-(1.0 - s) / 0.055) - s * exp(-s / 0.055))
	return [Vector3(x, y, h * pow(sin(PI * pow(s, sk)), 1.25)), 1.0, s]

static func pose(t: float) -> Dictionary:
	var p := fposmod(t / CYC, 1.0)
	var fold := cos(TAU * (p - 0.42))             # +1 folded up under itself, -1 stretched out
	var hind := cos(TAU * (p - 0.66))             # +1 the legs carry
	var fore := cos(TAU * (p - 0.17))             # +1 the arms carry
	var d := {"pel": Vector3(-0.29 + 0.030 * sin(TAU * (p - 0.60)), 0.008 * sin(TAU * p), 0.750 - 0.045 * hind)}
	d["pB"] = trn(0.05 * sin(TAU * (p - 0.05)), -1.68 + 0.28 * fold, 0.06 * sin(TAU * (p - 0.62)))
	d["cB"] = trn(-0.06 * sin(TAU * (p - 0.02)), -1.93 - 0.17 * fold - 0.05 * fore, -0.07 * sin(TAU * (p - 0.05)))
	d["hB"] = trn(0.0, -0.10 + 0.05 * cos(TAU * (p - 0.30)), 0.0)
	d["hoff"] = Vector3(0.040, 0.0, 0.055)
	d = R.full(d)
	# the neck takes out most of the gallop
	var hz: float = (B.bp(R.frames(d).head, Vector3.ZERO) as Vector3).z
	d["hoff"] = (d.hoff as Vector3) + Vector3(0, 0, clampf(0.70 * (0.575 - hz), -0.05, 0.05))
	for k: String in ["l", "r"]:
		var s := -1.0 if k == "l" else 1.0
		# hind leg: lands on the ball far under the belly, drives through, folds up tight
		var a := limb(p - float(PH["f" + k]), FD, FX, s * 0.245, 0.25, 0.72)
		var q: float = lerpf(-0.42, -1.12, R.ss(0.15, 1.0, a[1])) if float(a[2]) < 0.0 else c1([[0.0, -1.12], [0.22, -1.75], [0.50, -1.55], [0.82, -0.55], [1.0, -0.42]], a[2])
		d["f" + k] = (a[0] as Vector3) - R.fwd(0.0, q) * 0.135
		d["f" + k + "yaw"] = 0.0
		d["f" + k + "pitch"] = q
		d["k" + k] = Vector3(1.0, s * 0.50, 0.10)
		if float(a[2]) < 0.0:
			d["c" + k] = "ball"
		else:
			d["c" + k] = ""
		# fore leg: a fist, arm nearly straight at the strike, wrist rolls over the knuckles, elbow folds back
		var b := limb(p - float(PH["h" + k]), HD, 0.265, s * 0.115, 0.150, 0.80)
		var w: float = lerpf(-1.18, -1.95, a_(b[1])) if float(b[2]) < 0.0 else c1([[0.0, -1.95], [0.25, -2.65], [0.60, -2.05], [0.88, -1.15], [1.0, -1.18]], b[2])
		var x := Vector3(cos(w), 0, sin(w))
		var kn: Vector3 = (b[0] as Vector3) + Vector3(0, 0, 0.012)
		d[k + "h"] = {"p": kn - x * KN, "x": x, "z": Vector3(-sin(w), 0, cos(w)), "curl": 1.0}
		d["pole" + k] = Vector3(-1.0, s * 0.10, 0.25)
		if float(b[2]) < 0.0:
			var pn: Dictionary = d.get("pins", {})
			pn["fist " + k] = kn
			d["pins"] = pn
	var c: Dictionary = R.frames(d).chest
	d["rp"] = B.bp(c, Vector3(-0.182, 0.085, 0.300))
	d["rd"] = (B.bp(R.frames(d).pelvis, Vector3(-0.175, -0.035, -0.02)) - (d.rp as Vector3)).normalized()      # rides on the hips, tied at the shoulder
	d["ru"] = B.bd(c, Vector3(0, 1, 0))
	return d

static func a_(u: float) -> float:
	return u * u * (3.0 - 2.0 * u) * 0.5 + u * 0.5

static func effects(S: Array, T: Dictionary, t: float) -> void:
	# the sling: from the butt over the right shoulder, across the breast, back under the left arm to the hand guard
	var d := pose(t)
	var c: Dictionary = R.frames(d).chest
	var pts := []
	for q: Vector3 in [Vector3(-0.165, 0.080, 0.27), Vector3(-0.120, 0.100, 0.362), Vector3(-0.02, 0.095, 0.392), Vector3(0.095, 0.080, 0.350), Vector3(0.128, 0.0, 0.250), Vector3(0.112, -0.100, 0.160), Vector3(0.02, -0.150, 0.080), Vector3(-0.090, -0.115, 0.010), Vector3(-0.165, -0.010, -0.20)]:
		pts.append(B.bp(c, q))
	B.cable(R.M.part(S, 5), T, pts, 0.010)
	for q: Array in [["hr", 0.115, 0.265, HD, 0.09], ["hl", -0.115, 0.265, HD, 0.09], ["fl", -0.245, FX, FD, 0.13], ["fr", 0.245, FX, FD, 0.13]]:
		var st := V * CYC * float(q[3])
		var age := fposmod(t - (float(PH[q[0]]) + float(q[3]) * 0.6) * CYC, LEN)
		dust(S, Vector3(float(q[2]) - st * 0.1 - V * age, q[1], 0.0), age + 0.03, q[4], Vector3(-0.10, 0, 0.03), 0.40, 0.075)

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
