extends RefCounted
## Critical hits: joints lose power one after another, the right knee gives, it folds onto its right side; the eye goes out last.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const LEN := 2.4
const HITS := [0.06, 0.17, 0.30]
const DROP := 0.40          # the right hand opens
const Z := Vector3(0, 0, 1)
static var path: Array = []

static func info() -> Dictionary:
	return {"title": "Collapse", "len": LEN, "loop": false, "cw": 72, "ch": 44, "py": 0.66}

# ------------------------------------------------ helpers
static func bas(yaw: float, pitch: float, roll := 0.0) -> Basis:
	var d := R.fwd(yaw, pitch)
	var u := Z + Vector3(-d.y, d.x, 0) * -roll
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)

## Lying on the right side: body axis = the right of heading yaw; rho > 0 turns the front toward the ground, tilt lifts the head end.
static func lie(yaw: float, rho: float, tilt := 0.0) -> Basis:
	var f := Vector3(cos(yaw), sin(yaw), 0)
	var b := Basis(f, -PI / 2 + tilt) * Basis(Z, yaw)
	return Basis(b.z, rho) * b

## Knee direction for leg k, swung round the hip-ankle line toward side just far enough to keep the knee lo above the ground.
static func knee_up(p: Dictionary, k: String, side: Vector3, lo: float) -> Vector3:
	var f := R.frames(p)
	var hip: Vector3 = f["hip_" + k]
	var u := ((f["ankle_" + k] as Vector3) - hip).normalized()
	var kn: Vector3 = f["knee_" + k]
	if kn.z >= lo:
		return p["k" + k]
	var m := hip + u * (kn - hip).dot(u)
	var v := kn - m
	var q := u.cross(v)
	if q.dot(side) < 0.0:
		q = -q
	var a := 0.0
	var b := PI / 2
	for n in 16:
		var c := (a + b) * 0.5
		if m.z + v.z * cos(c) + q.z * sin(c) < lo:
			a = c
		else:
			b = c
	return v * cos(b) + q * sin(b)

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

# ------------------------------------------------ the fall
static func kick(t: float, t0: float, tau: float) -> float:   # sharp hit, soft return
	var d := t - t0
	return 0.0 if d < 0.0 else minf(1.0, d / 0.025) * exp(-d / tau)

static func body(t: float) -> Dictionary:
	var c := R.combat()
	var h0 := kick(t, HITS[0], 0.10)
	var h1 := kick(t, HITS[1], 0.11)
	var h2 := kick(t, HITS[2], 0.10)
	var shake := (kick(t, 0.78, 0.09) + kick(t, 1.40, 0.07)) * sin(t * 90.0)
	var p := {"cl": "flat", "cr": "flat"}
	p.pel = R.curve([[0.0, c.pel], [0.10, Vector3(-0.070, 0.005, 0.940)], [0.30, Vector3(-0.095, 0.030, 0.915)], [0.40, Vector3(-0.085, 0.040, 0.880)],
		[0.76, Vector3(0.010, 0.060, 0.500), "i"], [0.86, Vector3(0.020, 0.064, 0.485), "o"], [1.02, Vector3(0.035, 0.080, 0.490)], [1.40, Vector3(0.250, 0.270, 0.262), "i"], [1.47, Vector3(0.268, 0.285, 0.274), "o"], [1.58, Vector3(0.272, 0.290, 0.262), "i"]], t)
	p.pel += Vector3(-0.020 * h0 - 0.012 * h2, 0.010 * h1 + 0.02 * h2, 0)
	p.pB = cb([[0.0, bas(0.24, -0.16)], [0.32, bas(0.42, -0.06, 0.06)], [0.76, bas(0.30, -0.22, 0.16), "i"], [1.00, bas(0.24, -0.34, 0.22)], [1.41, lie(-0.75, 0.10, 0.02), "i"], [1.60, lie(-0.78, 0.14, 0.0), "o"]], t)
	p.cB = cb([[0.0, bas(0.36, -0.46)], [0.09, bas(0.52, -0.26)], [0.15, bas(0.50, -0.30)], [0.21, bas(0.78, -0.16, 0.10), "o"], [0.42, bas(0.60, -0.30, 0.14)],
		[0.74, bas(0.42, -0.40, 0.12)], [0.88, bas(0.36, -0.80, 0.20), "o"], [1.04, bas(0.30, -0.78, 0.26)], [1.44, lie(-0.98, 0.26, 0.06), "i"], [1.52, lie(-1.00, 0.18, 0.09), "o"], [1.64, lie(-1.00, 0.24, 0.05), "i"]], t)
	p.hB = cb([[0.0, bas(0.02, -0.20, 0.16)], [0.09, bas(0.16, 0.16, 0.05), "o"], [0.17, bas(0.10, -0.05, 0.10)], [0.24, bas(-0.30, 0.10, -0.15), "o"], [0.46, bas(0.10, -0.15, 0.10)],
		[0.76, bas(0.18, -0.10, 0.10)], [0.92, bas(0.26, -1.05, 0.20), "o"], [1.08, bas(0.22, -0.95, 0.30)], [1.45, lie(-1.05, 0.0, 0.30), "i"], [1.51, lie(-1.15, -0.25, -0.12), "i"], [1.59, lie(-1.12, -0.42, 0.05), "o"], [1.74, lie(-1.15, -0.85, -0.06), "s"]], t)
	p.hoff = R.curve([[0.0, c.hoff], [0.12, Vector3(-0.01, 0.02, -0.01)], [0.9, Vector3(0.03, 0, -0.03)], [1.40, Vector3(0.0, 0.0, -0.02)], [1.52, Vector3(0.0, 0.0, -0.120), "i"]], t)
	p.hB = Basis(Vector3(0, 1, 0), 0.05 * shake) * (p.hB as Basis)
	# legs: right knee drops to the ground and stays there; the left lets go as the body tips
	p.fr = R.curve([[0.0, c.fr], [0.42, c.fr], [0.76, Vector3(-0.410, 0.155, 0.172), "i"], [1.05, Vector3(-0.410, 0.155, 0.172)], [1.45, Vector3(-0.50, -0.03, 0.060), "i"]], t)
	p.frB = cb([[0.0, bas(0.55, 0.0)], [0.42, bas(0.55, 0.0)], [0.76, bas(0.40, -1.35), "i"], [1.05, bas(0.40, -1.35)], [1.45, lie(-1.10, 0.0, 0.0), "i"]], t)
	p.kr = R.curve([[0.0, Vector3(0.88, 0.42, 0)], [0.42, Vector3(0.88, 0.42, 0)], [0.76, Vector3(1.0, 0.25, -0.75)], [0.92, Vector3(1.0, 0.25, -0.75)], [1.24, Vector3(0.6, -0.9, -0.1)], [1.45, Vector3(0.6, -0.8, 0.05)]], t)
	p.fl = R.curve([[0.0, c.fl], [1.05, c.fl], [1.30, Vector3(0.00, -0.26, 0.09), "i"], [1.48, Vector3(-0.32, -0.39, 0.07), "o"], [1.60, Vector3(-0.35, -0.40, 0.058)]], t)
	p.flB = cb([[0.0, bas(-0.04, 0.0)], [1.02, bas(-0.04, 0.0)], [1.48, lie(-0.95, 0.0, 0.10), "i"], [1.60, lie(-0.95, 0.0, 0.0)]], t)
	p.kl = R.curve([[0.0, Vector3(1.0, 0.0, 0)], [1.0, Vector3(1.0, 0.05, 0.1)], [1.48, Vector3(0.6, -0.7, -0.45), "i"]], t)
	p.kr = knee_up(p, "r", Vector3(0.3, -1, 0), 0.050)
	p.kl = knee_up(p, "l", Vector3(0.6, -0.8, 0), 0.075)
	if t > 0.42:
		p.erase("cr")
	if t > 1.02:
		p.erase("cl")
	return p

static func gun(t: float) -> Array:   # [butt, bore, up] while it is still held
	var p := body(t)
	var k := kick(t, HITS[1], 0.15)
	var a := R.sight(R.full(p), R.fwd(0.10 * kick(t, HITS[0], 0.08), 0.05 * kick(t, HITS[0], 0.08)))
	var s: Vector3 = R.frames(p).shoulder_r
	var pit: float = R.curve([[0.10, 0.0], [0.28, 0.12], [0.50, -0.45, "i"]], t)
	var yw: float = R.curve([[0.10, 0.0], [0.24, 0.40], [0.50, 0.0]], t)
	var rd := R.fwd(yw, pit)
	var off: Vector3 = R.curve([[0.10, Vector3(0.07, -0.07, 0.03)], [0.50, Vector3(0.14, -0.04, -0.12)]], t)
	var w := R.ss(0.08, 0.30, t)
	return [(a.rp as Vector3).lerp(s + off, w), R._dir(a.rd, rd, w), (Z + Vector3(0, 0.35 * w, 0)).normalized() + rd * 0.0 + Vector3(0, 0, 0.1 * k)]

static func gx(g: Array) -> Transform3D:
	var d: Vector3 = (g[1] as Vector3).normalized()
	var u: Vector3 = g[2]
	u = (u - d * u.dot(d)).normalized()
	var b := Basis(d, u.cross(d), u)
	return Transform3D(b, (g[0] as Vector3) + b * GC)

static func drop() -> Array:
	if path.is_empty():
		var a := gx(gun(DROP - 0.02))
		var b := gx(gun(DROP))
		var q := (b.basis * a.basis.transposed()).get_rotation_quaternion()
		path = sim(b, (b.origin - a.origin) / 0.02 + Vector3(1.0, -0.95, 0.5), q.get_axis() * q.get_angle() / 0.02 + Vector3(-3.4, 0.4, -0.8), gun_pts(), Vector3(0.45, 0.034, 0.10), 2.4, 0.22, 0.45)
	return path

static func pose(t: float) -> Dictionary:
	if t <= 0.0:
		return R.combat()
	var p := R.full(body(t))
	if t < DROP:
		var g := gun(t)
		p.rp = g[0]
		p.rd = g[1]
		p.ru = g[2]
	else:
		var X := at(drop(), t - DROP)
		p.rp = X * -GC
		p.rd = X.basis.x
		p.ru = X.basis.z
	var c := R.combat()
	p.lgrip = c.lgrip
	var f := R.frames(p)
	# arms: limp, swinging from the shoulders, a beat behind the body
	var sr: Vector3 = f.shoulder_r
	var sl: Vector3 = f.shoulder_l
	var ro: Vector3 = R.curve([[0.40, Vector3(0.30, 0.03, -0.36)], [0.66, Vector3(0.05, 0.10, -0.57), "i"], [0.82, Vector3(0.06, 0.08, -0.57)], [0.98, Vector3(0.20, 0.03, -0.55)], [1.14, Vector3(0.24, 0.08, -0.50)], [1.42, Vector3(0.44, -0.10, -0.08), "i"], [1.60, Vector3(0.46, -0.12, -0.075)]], t)
	var lo: Vector3 = R.curve([[0.24, Vector3(0.40, -0.05, -0.20)], [0.46, Vector3(0.18, -0.16, -0.50), "i"], [0.62, Vector3(0.02, -0.12, -0.56)], [0.82, Vector3(0.18, -0.05, -0.56)], [1.02, Vector3(0.14, -0.04, -0.57)], [1.32, Vector3(-0.05, -0.36, -0.40)], [1.56, Vector3(0.18, -0.36, -0.40), "i"], [1.66, Vector3(0.18, -0.36, -0.42), "o"]], t)
	var wr := sr + ro
	var wl := sl + lo
	wr.z = maxf(wr.z, 0.088)
	wl.z = maxf(wl.z, 0.064)
	var hr := {"p": wr, "x": R.curve([[0.40, Vector3(0.6, 0, -0.7)], [0.66, Vector3(0.15, 0, -0.95)], [1.05, Vector3(0.35, 0, -0.9)], [1.45, Vector3(0.8, 0.35, -0.02)]], t), "z": R.curve([[0.6, Vector3(0.2, 1, 0)], [1.05, Vector3(0.2, 1, 0)], [1.45, Vector3(-0.3, 0.6, 0.6)]], t), "curl": R.curve([[0.4, 0.6], [1.6, 0.42]], t)}
	var hl := {"p": wl, "x": R.curve([[0.24, Vector3(0.7, 0, -0.6)], [0.5, Vector3(0.25, 0, -0.95)], [1.10, Vector3(0.3, 0, -0.95)], [1.56, Vector3(0.75, -0.65, -0.12)]], t), "z": R.curve([[0.24, Vector3(0.2, -1, 0)], [1.10, Vector3(0.2, -1, 0)], [1.56, Vector3(-0.1, -0.1, 1)]], t), "curl": 0.45}
	p.rh = "rifle" if t < DROP else ["rifle", hr, R.ss(DROP, DROP + 0.05, t)] if t < DROP + 0.05 else hr
	p.lh = "rifle" if t < 0.20 else ["rifle", hl, R.ss(0.20, 0.34, t)] if t < 0.34 else hl
	p.polel = R.curve([[0.15, c.polel], [0.45, Vector3(-0.6, -0.5, -0.5)], [1.10, Vector3(-0.7, -0.5, -0.3)], [1.50, Vector3(-0.4, -0.3, 0.5)]], t)
	p.poler = R.curve([[0.15, c.poler], [0.45, Vector3(-0.8, 0.5, -0.4)], [1.10, Vector3(-0.7, 0.5, -0.3)], [1.45, Vector3(0.8, 0.3, 0.05)]], t)
	# lights stutter with the hits, sag, flare once, and fade
	var fl: float = R.curve([[0.0, 1.0], [0.06, 1.0], [0.08, 0.2], [0.12, 1.0], [0.17, 1.0], [0.19, 0.25], [0.24, 0.9], [0.30, 0.9], [0.32, 0.15], [0.38, 0.8], [0.76, 0.75], [0.78, 0.2], [0.84, 0.7], [1.40, 0.62], [1.43, 0.1], [1.50, 0.75], [1.62, 0.55], [1.66, 0.8], [2.25, 0.0]], t)
	p.lit = fl
	return p

static func on(t0: float, g: String, q: Vector3) -> Vector3:
	return B.bp(R.frames(pose(t0))[g], q)

static func dust(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6) -> void:   # thinner than R.dust
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 6:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.35 + 0.95 * sqrt(g)) * (0.6 + 0.1 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.10 + 0.40 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.20 + 0.36 * sqrt(g)), Color(0.62, 0.60, 0.52, 0.15 * (1.0 - g)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	R.sparks(S, T, on(HITS[0], "chest", Vector3(0.14, -0.03, 0.26)), t - HITS[0], 14, 3.0, Vector3(1, -0.2, 0.4), 0.40, 1)
	R.flash(S, on(HITS[0], "chest", Vector3(0.14, -0.03, 0.26)), t - HITS[0], 0.10, 0.07)
	R.sparks(S, T, on(HITS[1], "chest", Vector3(0.10, 0.20, 0.32)), t - HITS[1], 14, 3.0, Vector3(0.7, 0.7, 0.5), 0.40, 2)
	R.flash(S, on(HITS[1], "chest", Vector3(0.10, 0.20, 0.32)), t - HITS[1], 0.10, 0.07)
	R.sparks(S, T, on(HITS[2], "pelvis", Vector3(0.08, 0.13, 0.0)), t - HITS[2], 16, 3.2, Vector3(0.8, 0.4, 0.3), 0.45, 3)
	R.flash(S, on(HITS[2], "pelvis", Vector3(0.08, 0.13, 0.0)), t - HITS[2], 0.11, 0.07)
	R.sparks(S, T, B.bp(R.frames(pose(0.44)).thigh_r, Vector3(0.05, 0.05, 0)), t - 0.44, 9, 2.0, Vector3(0.3, 1, 0.4), 0.35, 4)   # the knee servo lets go
	R.sparks(S, T, on(1.03, "pelvis", Vector3(0, -0.13, 0)), t - 1.03, 8, 1.8, Vector3(0.2, -1, 0.5), 0.35, 5)
	R.sparks(S, T, on(1.45, "chest", Vector3(0.12, 0, 0.42)), t - 1.45, 10, 1.6, Vector3(0.6, 0.2, 0.8), 0.35, 6)
	dust(S, Vector3(0.18, 0.18, 0.02), t - 0.76, 0.16)
	dust(S, Vector3(0.35, 0.35, 0.02), t - 1.40, 0.30, Vector3(0, 0.1, 0), 0.75)
	dust(S, Vector3(0.80, 0.75, 0.02), t - 1.46, 0.24, Vector3(0.05, 0.15, 0), 0.75)
	if t > 0.3:
		R.smoke(S, B.bp(R.frames(pose(t)).chest, Vector3(0.10, 0.02, 0.28)), t, 0.055, 7.0, Color(0.30, 0.30, 0.32, 0.26 * R.ss(0.3, 0.9, t)), 0.5, 0.3)
