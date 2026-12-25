extends RefCounted
## Bounding pairs: one kneels and fires, the other sprints 5 m past it and drops to a knee; then they swap. Loops after both have moved 5 m.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const HALF := 2.5
const LEN := 5.0
const RUN := 5.0                 # metres per bound
const V := RUN / LEN * 1.0       # the picture glides forward at the pair's average speed
const Z := Vector3(0, 0, 1)
const LANE := 0.75
# one robot's own clock u: 0 .. 2.5 bound, 2.5 .. 5 cover. Its path starts at 0 and ends at RUN.
const GO := [[0.06, Vector3(0, 0, 0)], [0.36, Vector3(0.30, 0, 0)], [0.66, Vector3(1.22, 0, 0)], [1.36, Vector3(4.02, 0, 0)], [1.70, Vector3(4.80, 0, 0)], [2.06, Vector3(5.0, 0, 0)]]
const SR := [[0.15, 0.40], [0.60, 0.96], [1.14, 1.48], [1.68, 1.90]]
const SL := [[0.36, 0.68], [0.88, 1.21], [1.42, 1.70]]
const SHOTS := [2.44, 2.52, 2.60, 3.04, 3.12, 3.62, 3.70, 3.78, 4.28, 4.36]
const TRACER := [0, 2, 3, 5, 7, 8]
const AIM := [[0.0, 0.0], [2.24, 0.0], [2.38, 0.06], [2.76, 0.06], [2.90, 0.225], [2.94, 0.215], [3.32, 0.215], [3.46, 0.055], [3.50, 0.065], [3.96, 0.065], [4.10, 0.165], [4.60, 0.160], [4.85, 0.0]]      # always on the side away from the runner
const GP := Vector3(0.205, 0.290, 0.150)      # port arms, from run.gd
const GD := Vector3(0.20, -0.92, 0.12)
const GU := Vector3(-0.25, 0.25, 1.0)

static func info() -> Dictionary:
	return {"title": "Bounding pairs", "len": LEN, "loop": true, "cw": 118, "ch": 72, "py": 0.58}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

static func go(u: float) -> Vector3: return path(GO, u)
static func hd(_u: float) -> float: return 0.0

static func kick(u: float, tau: float) -> float:
	var k := 0.0
	for q: float in SHOTS:
		var d := u - q
		if d > 0.0 and d < 0.6:
			k += exp(-d / tau) * minf(1.0, 0.55 + d / 0.02)
	return k

static func kneel(u: float, out: float) -> Dictionary:      # right knee down, left foot forward, head in the gun
	var k := kick(u, 0.040)
	var slow := kick(u, 0.11)
	var ay: float = out * float(R.curve(AIM, u))
	var early: float = out * float(R.curve(AIM, u + 0.04))
	var br := sin(u * TAU / LEN * 4.0)
	var p := R.full(R.combat(ay))
	p.pel = Vector3(0.030 - 0.004 * slow, 0.060, 0.512 + 0.0015 * br)
	p.pyaw = 0.22 + 0.25 * early
	p.ppitch = -0.12
	p.cyaw = 0.36 + ay + 0.010 * k
	p.cpitch = -0.34 + 0.012 * slow + 0.004 * br
	p.kr = Vector3(1.0, 0.25, -0.75)
	p.kl = Vector3(1.0, -0.12, 0.2)
	var up := 0.006 * k + 0.009 * slow
	return R.sight(p, Vector3(cos(ay) * cos(up), sin(ay) * cos(up), sin(up)), 0.016 * k)

static func sprint(u: float) -> Dictionary:
	var ph := (u - 0.68) / 0.535                       # 0 = left foot strikes
	var side := sin(TAU * (ph + 0.07))
	var up := cos(2.0 * TAU * (ph - 0.43))
	var late := cos(2.0 * TAU * (ph - 0.47))
	var drive: float = R.curve([[0.0, 1.0], [0.40, 1.0], [0.95, 0.0], [1.35, 0.0], [1.66, -1.0], [2.0, -0.7]], u)      # + driving out, - braking
	var amp := R.ss(0.30, 0.60, u) * (1.0 - R.ss(1.45, 1.75, u))
	var p := R.full({"pel": Vector3(-0.02 + 0.05 * drive, -0.018 * side * amp, lerpf(0.90, 0.968, amp) + 0.028 * up * amp),
		"pyaw": 0.17 * cos(TAU * (ph - 0.02)) * amp, "ppitch": -0.34 - 0.20 * drive + 0.03 * late * amp, "proll": 0.055 * side * amp,
		"cyaw": 0.03 - 0.17 * cos(TAU * (ph - 0.05)) * amp, "cpitch": -0.56 - 0.30 * drive + 0.030 * late * amp, "croll": -0.035 * side * amp,
		"hyaw": -0.02, "hpitch": -0.15 - 0.05 * drive, "hoff": Vector3(0.030, 0, -0.022 - 0.010 * up * amp), "kl": Vector3(1, -0.04, 0.25), "kr": Vector3(1, 0.06, 0.25), "lgrip": 0.56})
	var c: Dictionary = R.frames(p).chest
	p.rp = B.bp(c, GP + Vector3(0, 0, 0.012 * late * amp))
	p.rd = B.bd(c, (GD + Vector3(0, 0, 0.05 * cos(2.0 * TAU * (ph - 0.52)) * amp)).normalized())
	p.ru = B.bd(c, GU)
	p.polel = B.bd(c, Vector3(-0.15, -0.75, -0.75))
	p.poler = B.bd(c, Vector3(-0.75, 0.65, -0.55))
	return p

static func mate(u: float, out: float) -> Dictionary:
	u = fposmod(u, LEN)
	var hips := maxf(1.0 - R.ss(0.0, 0.34, u), R.ss(1.76, 2.12, u))       # 1 = down on the knee
	var top := maxf(1.0 - R.ss(0.04, 0.36, u), R.ss(1.72, 2.16, u))       # chest and head
	var gun := maxf(1.0 - R.ss(0.06, 0.32, u), R.ss(1.82, 2.22, u))       # rifle: last down, last up
	if u < 1.0:
		hips = pow(hips, 1.2)
	var a := kneel(u, out)
	var b := sprint(u)
	if hips >= 1.0 and top >= 1.0 and gun >= 1.0:
		b = a
	var ph := R.mix(b, a, hips)
	var pt := R.mix(b, a, top)
	var pg := R.mix(b, a, gun)
	var p := pt.duplicate()
	for k in ["pel", "pyaw", "ppitch", "proll", "kl", "kr"]:
		p[k] = ph[k]
	var g := go(u)
	# landing on the knee: a small sink and return
	var hit := u - 2.12
	if hit > 0.0 and hit < 0.4:
		p.pel.z -= 0.014 * sin(PI * minf(hit / 0.20, 1.0))
		p.cpitch = float(p.cpitch) - 0.05 * sin(PI * minf(hit / 0.26, 1.0))
	p.pel += g
	# rifle travels with the chest, so blend it in the body's own space
	for k in ["rd", "ru", "lgrip", "polel", "poler"]:
		p[k] = pg[k]
	var fa: Dictionary = R.frames(a).chest
	var fb: Dictionary = R.frames(b).chest
	var fp: Dictionary = R.frames(p).chest
	var la: Vector3 = _inv(fa, a.rp)
	var lb: Vector3 = _inv(fb, b.rp)
	p.rp = B.bp(fp, lb.lerp(la, gun))
	if gun >= 1.0:
		R.sight(p, a.rd, 0.016 * kick(u, 0.040))
	# feet
	var lf := [Vector3(0.300, -0.160, 0), -0.12]
	var rf := [Vector3(-0.440, 0.150, 0), 0.30]
	var off := Vector3(RUN, 0, 0)
	var fl := step(u, SL, go, hd, -1.0, 0.075, lf, [lf[0] + off, lf[1]])
	var fr := step(u, SR, go, hd, 1.0, 0.075, rf, [rf[0] + off, rf[1]])
	p.fl = fl[0]
	p.flyaw = fl[1]
	p.flpitch = fl[2]
	p.cl = fl[3]
	p.fr = fr[0]
	p.fryaw = fr[1]
	p.frpitch = fr[2]
	p.cr = fr[3]
	var kd := maxf(1.0 - R.ss(0.04, 0.30, u), R.ss(1.86, 2.12, u))
	if kd > 0.0:      # rear foot up on its toes while the knee is on the ground
		var pit := float(p.frpitch) * (1.0 - kd) - 1.35 * kd
		p.fr += (R.fwd(p.fryaw, p.frpitch) - R.fwd(p.fryaw, pit)) * 0.135 + Z * 0.075 * kd
		p.frpitch = pit
		p.cr = ""
	return p

static func _inv(F: Dictionary, w: Vector3) -> Vector3:
	var d := w - (B.bp(F, Vector3.ZERO) as Vector3)
	return Vector3(d.dot(B.bd(F, Vector3(1, 0, 0))), d.dot(B.bd(F, Vector3(0, 1, 0))), d.dot(B.bd(F, Z)))

## Where robot n's own path starts in the picture at time t, and its own clock.
static func where(n: int, t: float) -> Array:
	var c := t + HALF * n
	var lap := floorf(c / LEN)
	return [Vector3(RUN * lap - 0.5 * RUN * n - 2.5 + 0.0 - V * t, LANE if n == 0 else -LANE, 0), c - lap * LEN]

static func one(n: int, t: float) -> Dictionary:
	var w := where(n, t)
	var p := mate(w[1], 1.0 if n == 0 else -1.0)
	p.root = Transform3D(Basis(), w[0])
	return p

static func squad(t: float) -> Array:
	return [one(0, t), one(1, t)]

static func effects(S: Array, T: Dictionary, t: float) -> void:
	for n in 2:
		var times: Array = SHOTS.map(func(q): return fposmod(float(q) - HALF * n, LEN))
		R.shots(S, T, t, LEN, times, TRACER, func(t0): return R.rifle_muzzle(one(n, t0)), ground)
		var w := where(n, t)
		var u: float = w[1]
		var o: Vector3 = w[0]
		for q: Array in [[0.40, 0.13], [0.68, 0.14], [0.95, 0.14], [1.21, 0.14], [1.48, 0.15], [1.70, 0.18], [2.12, 0.18]]:
			var at := go(float(q[0]) + 0.08) + Vector3(0.05, 0, 0)
			dust(S, o + Vector3(at.x, 0, 0), u - float(q[0]), q[1], Vector3(-0.12, 0, 0.02), 0.55)

static func dust(S: Array, c: Vector3, d: float, size: float, dir: Vector3, life: float) -> void:      # thinner than R.dust, so it never clots into an outline
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 5:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.5 + 1.1 * sqrt(g)) * (0.6 + 0.1 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.15 + 0.5 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.35 + 0.60 * sqrt(g)), Color(0.62, 0.60, 0.52, 0.12 * (1.0 - g)))

# ------------------------------------------------ walking on world footsteps (same text in door_stack and bounding_pairs)
## Smooth path through timed points [[t, value], ...] (float or Vector3), at rest at both ends.
static func path(ks: Array, t: float):
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[n - 1][0]):
		return ks[n - 1][1]
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h := float(ks[i + 1][0]) - float(ks[i][0])
	var u := (t - float(ks[i][0])) / h
	var m0 = _slope(ks, i)
	var m1 = _slope(ks, i + 1)
	return ks[i][1] * (2*u*u*u - 3*u*u + 1) + m0 * (h * (u*u*u - 2*u*u + u)) + ks[i + 1][1] * (3*u*u - 2*u*u*u) + m1 * (h * (u*u*u - u*u))

static func _slope(ks: Array, j: int):
	if j == 0 or j == ks.size() - 1:
		return ks[0][1] * 0.0
	var a := float(ks[j][0]) - float(ks[j - 1][0])
	var b := float(ks[j + 1][0]) - float(ks[j][0])
	return ((ks[j][1] - ks[j - 1][1]) * (b / a) + (ks[j + 1][1] - ks[j][1]) * (a / b)) / (a + b)

## One foot. st = [[lift, land], ...]; go(t) -> ground point under the body, hd(t) -> heading; a0, a1 = [sole point, yaw] at the start and the end.
## Between steps the foot stands still in the world, under where the body is halfway through that stance. Returns [sole, yaw, pitch, contact].
static func step(t: float, st: Array, go: Callable, hd: Callable, side: float, wide: float, a0: Array, a1: Array) -> Array:
	var i := 0
	while i < st.size() and t >= float(st[i][1]):
		i += 1
	var here := _plant(i, st, go, hd, side, wide, a0, a1)
	if i < st.size() and t > float(st[i][0]):
		var nx := _plant(i + 1, st, go, hd, side, wide, a0, a1)
		var far := (here[0] as Vector3).distance_to(nx[0])
		var s := (t - float(st[i][0])) / (float(st[i][1]) - float(st[i][0]))
		var b := _off(far)
		var a := _on(far)
		var q0 := _roll(here, b)
		var q1 := _roll(nx, a)
		var e := R.ss(0.0, 1.0, s)
		var run := clampf((far - 1.1) / 1.2, 0.0, 1.0)
		var z := lerpf(q0.z, q1.z, e) + (0.045 + 0.05 * minf(far, 1.0)) * pow(sin(PI * pow(s, 0.85)), 1.5) + 0.30 * run * pow(sin(PI * pow(s, 0.62)), 2.0)
		var q := q0.lerp(q1, e)
		return [Vector3(q.x, q.y, z), lerpf(here[1], nx[1], e), lerpf(b, a, R.ss(0.05, 0.85, s)) - 0.75 * run * sin(PI * pow(s, 0.6)), ""]
	var pit := 0.0
	if i > 0:
		var far0 := (here[0] as Vector3).distance_to(_plant(i - 1, st, go, hd, side, wide, a0, a1)[0])
		pit = _on(far0) * (1.0 - R.ss(0.0, 0.07, t - float(st[i - 1][1])))
	if i < st.size():
		var far1 := (here[0] as Vector3).distance_to(_plant(i + 1, st, go, hd, side, wide, a0, a1)[0])
		pit += _off(far1) * R.ss(-0.11, 0.0, t - float(st[i][0]))
	return [_roll(here, pit), here[1], pit, "flat" if absf(pit) < 0.001 else ("ball" if pit < 0.0 else "heel")]

static func _off(far: float) -> float:
	return -0.62 * clampf(far / 0.8, 0.0, 1.35)

static func _on(far: float) -> float:
	return 0.20 * clampf(far / 0.8 - 0.2, 0.0, 1.0)

static func _roll(a: Array, pit: float) -> Vector3:      # sole point of a foot rolled about its ball (toe down) or heel (toe up)
	var c := 0.135 if pit < 0.0 else -0.11
	return (a[0] as Vector3) + R.fwd(a[1], 0.0) * c - R.fwd(a[1], pit) * c

static func _plant(i: int, st: Array, go: Callable, hd: Callable, side: float, wide: float, a0: Array, a1: Array) -> Array:
	if i <= 0:
		return a0
	if i >= st.size():
		return a1
	var m := (float(st[i - 1][1]) + float(st[i][0])) * 0.5
	var h: float = hd.call(m)
	return [(go.call(m) as Vector3) + Vector3(0.04, side * wide, 0).rotated(Vector3(0, 0, 1), h), h + side * 0.08]
