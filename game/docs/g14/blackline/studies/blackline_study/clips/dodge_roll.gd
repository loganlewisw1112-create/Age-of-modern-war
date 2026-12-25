extends RefCounted
## R.combat() -> dives over the right shoulder, one full roll 2 m forward with the rifle hugged to the chest -> up into R.combat() on target.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 0.95
const DIST := 2.0
const TURN0 := 0.17           # feet let go / roll starts
const TURN1 := 0.66           # upright again
const LP := Vector3(0.215, 0.120, 0.060)     # butt low on the right, muzzle past the left ear: inside the ball
const LD := Vector3(0.10, -0.42, 0.90)
const LU := Vector3(-0.90, 0.30, 0.25)
const FL := [{"d": -1.0, "u": 0.27, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[0.08, 0.0], [0.27, -0.70]]}]
const FR := [{"d": -1.0, "u": 0.15, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[0.03, 0.0], [0.15, -0.60]]}]
const FL2 := [{"d": 0.0, "u": 9.0, "s": Vector3(DIST + 0.27, -0.12, 0), "y": -0.04, "p": [[0.62, -0.25], [0.70, 0.0]]}]
const FR2 := [{"d": 0.0, "u": 9.0, "s": Vector3(DIST - 0.31, 0.15, 0), "y": 0.55, "p": [[0.71, -0.62], [0.83, 0.0]]}]
# angle of the whole body, rad
const ANG := [[0.10, 0.0], [0.19, 0.60], [0.29, 1.95], [0.39, 3.25], [0.50, 4.60], [0.60, 5.85], [0.68, TAU]]
# hips in the body's own (unrolled) frame
const PEL := [[0.0, -0.055, 0.0, 0.945], [0.07, -0.050, 0.0, 0.850], [0.17, 0.060, 0.0, 0.740], [0.30, 0.0, 0.0, 0.700], [0.55, 0.0, 0.0, 0.700], [0.66, -0.060, 0.0, 0.660], [0.78, -0.045, 0.0, 0.900], [0.86, -0.052, 0.0, 0.956], [0.95, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0.0], [0.10, 0.05, -0.40, 0.0], [0.28, -0.25, 0.10, 0.35], [0.38, -0.22, 0.20, 0.30], [0.50, -0.20, 0.25, 0.0], [0.66, 0.15, -0.10, 0.0], [0.80, 0.24, -0.20, 0.0], [0.92, 0.24, -0.16, 0.0]]
const CT := [[0.0, 0.36, -0.46, 0.0], [0.10, 0.05, -0.85, 0.0], [0.25, -0.45, -1.00, 0.75], [0.36, -0.40, -1.00, 0.70], [0.48, -0.30, -0.85, 0.15], [0.62, 0.20, -0.72, 0.0], [0.74, 0.36, -0.62, 0.0], [0.86, 0.36, -0.44, 0.0], [0.95, 0.36, -0.46, 0.0]]
const HT := [[0.0, 0.02, -0.20, HROLL], [0.10, -0.10, -0.50, 0.0], [0.24, -0.45, -1.35, 0.90], [0.38, -0.40, -1.35, 0.85], [0.48, -0.25, -1.20, 0.20], [0.60, 0.0, -0.45, 0.0], [0.72, 0.02, -0.20, 0.10], [0.82, 0.02, -0.20, HROLL]]
const HO := [[0.0, 0.045, 0.060, -0.062], [0.25, 0.060, -0.060, -0.120], [0.42, 0.060, -0.050, -0.120], [0.58, 0.040, 0.0, -0.040], [0.76, 0.045, 0.060, -0.062]]

static func info() -> Dictionary:
	return {"title": "Combat roll", "len": LEN, "loop": false}

static func ground(t: float) -> Vector2:
	return Vector2(c1([[0.04, 0.0], [0.16, 0.28], [0.30, 0.82], [0.46, 1.36], [0.62, 1.86], [0.76, DIST]], t), 0)

static func body(t: float) -> Dictionary:
	return {"pel": c3(PEL, t), "pB": trk(PT, t), "cB": trk(CT, t), "hB": trk(HT, t), "hoff": c3(HO, t)}

## Points on the hard outside of the robot, for finding the ground under a tumbling body.
static func hull(f: Dictionary) -> Array:
	var o := []
	for q: Array in [["chest", Vector3(-0.125, 0.10, 0.30)], ["chest", Vector3(-0.125, -0.10, 0.30)], ["chest", Vector3(-0.125, 0.10, 0.10)], ["chest", Vector3(-0.125, -0.10, 0.10)], ["chest", Vector3(0.0, 0.29, 0.33)], ["chest", Vector3(0.0, -0.29, 0.33)], ["chest", Vector3(-0.06, 0.27, 0.36)], ["chest", Vector3(-0.06, -0.27, 0.36)],
		["pelvis", Vector3(-0.115, 0.075, 0.10)], ["pelvis", Vector3(-0.115, -0.075, 0.10)], ["pelvis", Vector3(-0.09, 0.09, -0.05)], ["pelvis", Vector3(-0.09, -0.09, -0.05)], ["head", Vector3(-0.13, 0.10, 0.18)], ["head", Vector3(-0.13, -0.10, 0.18)], ["head", Vector3(0.14, 0.10, 0.18)], ["head", Vector3(0.14, -0.10, 0.18)]]:
		o.append(B.bp(f[q[0]], q[1]))
	return o

static func root(t: float) -> Array:   # [transform, lowest point before lifting]
	var a := c1(ANG, t)
	if a <= 0.0 or a >= TAU - 0.0001:
		return [Transform3D.IDENTITY, 0.0]
	var c := Vector3(0.02, 0, 0.72)
	# the axis is tipped so the line of contact runs from the right shoulder to the left hip
	var w := sin(a * 0.5)
	var ax := Vector3(-0.30 * w, 1.0, 0.0).normalized()
	var X: Transform3D = R.turn(ax, a, c)
	var mn := 9.0
	for q: Vector3 in hull(R.frames(tuck(t))):
		mn = minf(mn, (X * q).z)
	return [X, mn]

static func tuck(t: float) -> Dictionary:   # body with its legs folded, no ground contact
	var d := body(t)
	var o := R.ss(0.38, 0.62, t)
	d["fl"] = Vector3(0.23, -0.13, 0.36).lerp(Vector3(0.27, -0.12, 0.16), o)
	d["fr"] = Vector3(0.12, 0.15, 0.40).lerp(Vector3(-0.10, 0.15, 0.20), o)
	d["flB"] = trn(-0.05, -0.55, 0)
	d["frB"] = trn(0.15, -0.70, 0)
	return d

static func pose(t: float) -> Dictionary:
	var g := Vector3(ground(t).x, 0, 0)
	var d := tuck(t)
	var rt := root(t)
	var X: Transform3D = rt[0]
	# while it tumbles the lowest hard point rides on the ground; going in and coming out the legs carry it
	var on := R.ss(0.20, 0.30, t) * (1.0 - R.ss(0.52, 0.66, t))
	if t > TURN0 - 0.08 and t < TURN1 + 0.02 and X != Transform3D.IDENTITY:
		X.origin.z += lerpf(maxf(0.0, 0.004 - float(rt[1])), 0.004 - float(rt[1]), on)
	var air0 := {"l": fget(d, "l"), "r": fget(d, "r")}
	for pass_ in 3:      # pose the legs, see whether a knee digs in, lift the body by that much, pose them again
		var inv := X.affine_inverse()
		# feet: planted in the world, seen from inside the rolling body
		for k: String in ["l", "r"]:
			var left := k == "l"
			var t_off := 0.27 if left else 0.15
			var t_on := 0.60 if left else 0.71
			var air: Array = air0[k]
			var q := {}
			var w := 0.0
			if t < 0.45:
				step(q, k, FL if left else FR, minf(t, t_off), Vector3.ZERO)
				w = R.ss(t_off, t_off + 0.14, t)
			else:
				step(q, k, FL2 if left else FR2, maxf(t, t_on), Vector3.ZERO)
				w = 1.0 - R.ss(t_on - (0.15 if left else 0.19), t_on, t)
			var a := fget(q, k)
			var tw := minf(t, t_off) if t < 0.45 else maxf(t, t_on)
			var hold := g if (t <= t_off or t >= t_on) else Vector3(ground(tw).x, 0, 0).lerp(g, 0.5)
			var p := [inv * ((a[0] as Vector3) - hold), inv.basis * (a[1] as Basis)]
			fput(d, k, p, air, w)
			if w > 0.0:      # a foot in the air never dips into the ground
				var fw := fget(d, k)
				var lo := 9.0
				for e: Vector3 in [Vector3(0.20, 0, 0.0), Vector3(0.135, 0, 0), Vector3(-0.11, 0, 0)]:
					lo = minf(lo, (X * ((fw[0] as Vector3) + (fw[1] as Basis) * e)).z)
				if lo < 0.005:
					d["f" + k] = (d["f" + k] as Vector3) + inv.basis * Vector3(0, 0, 0.005 - lo)
			if t <= t_off or t >= t_on:
				d["c" + k] = q["c" + k]
		var tight := R.ss(0.10, 0.26, t) * (1.0 - R.ss(0.52, 0.72, t))
		for k: String in ["l", "r"]:
			var s := -1.0 if k == "l" else 1.0
			var q := {}
			step(q, k, (FL if k == "l" else FR) if t < 0.45 else (FL2 if k == "l" else FR2), t, g)
			q["pB"] = d.pB
			d["k" + k] = kdef(q, k).lerp(Vector3(0.8, 0.10 * s, 0.75), tight)
		if X == Transform3D.IDENTITY:
			break
		var fr := R.frames(d)
		var kz := minf((X * (fr.knee_l as Vector3)).z, (X * (fr.knee_r as Vector3)).z)
		if kz >= 0.08:
			break
		X.origin.z += 0.08 - kz
	d["root"] = X
	# rifle: aimed -> pulled in to the chest -> back up to the eye as the head comes level
	var aim := (1.0 - R.ss(0.02, 0.17, t)) + R.ss(0.58, 0.83, t)
	d["lgrip"] = lerpf(0.60, 0.63, aim)
	d["polel"] = Vector3(-0.1, -0.7, -0.8).lerp(Vector3(0.15, -0.30, -1.0), aim)
	d["poler"] = Vector3(-0.3, 0.5, -0.9).lerp(Vector3(-0.25, 0.42, -1.0), aim)
	gun(d, aim, Vector3(1, 0, 0), 0.0, LP, LD, LU)
	return d

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t).x
	for q: Array in [[0.27, 0.30, 0.22, 0.17], [0.34, 0.20, 0.10, 0.16], [0.42, 0.05, -0.05, 0.14], [0.50, -0.10, -0.15, 0.12], [0.62, 0.30, -0.12, 0.13]]:
		dust(S, Vector3(ground(q[0]).x + float(q[1]) - g, q[2], 0), t - float(q[0]), q[3], Vector3(-0.08, 0.10 * signf(q[2]), 0), 0.5, 0.08)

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
