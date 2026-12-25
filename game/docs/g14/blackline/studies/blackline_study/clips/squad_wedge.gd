extends RefCounted
## Assault in a wedge, straight at the enemy, 3 m/s with every head in its gun; somebody starts a burst every quarter second. The point takes rounds in the chest and
## does not break step, kills the last man from an arm's length, and the wedge goes over the position (one hurdles the bags) and closes up again without slowing.
## 0 .. LOOP is a loop of the advance alone (cut there for endless use); the last frame is the first one again, LEN * SP further on, so it also chains to itself.
## The lower half is the shooting kit the other squad3 clips preload: bursts brought onto marks, rounds that stop there, men who are hit.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const Q = preload("squad_patrol.gd")
const V = preload("../victims.gd")
const Bt = preload("battle_18.gd")
const LEN := 7.04
const LOOP := 1.92
const SP := 3.0
const ST := 0.32                # one step
const BAGX := 16.45
const FA := Vector2(17.20, -2.38)
const FB := Vector2(17.05, 0.80)
const DA := 3.92                # they die
const DB := 4.88
const HITS := [[2.44, Vector3(0.13, -0.12, 0.25), 1.0], [3.02, Vector3(0.12, 0.11, 0.18), -1.0], [3.42, Vector3(0.10, -0.17, 0.30), 1.0], [4.60, Vector3(0.13, 0.06, 0.22), -1.0]]      # on the point: time, place on the chest, side

static var acts: Array = []
static var rounds: Array = []
static var fall := {}

static func info() -> Dictionary:
	return {"title": "Squad: wedge assault", "len": LEN, "loop": false, "cw": 156, "ch": 92, "px": 0.44, "py": 0.655}

static func ground(t: float) -> Vector2:
	return Vector2(SP * t - 0.6, 0)

## x, y in the wedge; o = stride offset; via = [[time, y]..] round the position; ay = lane while they only advance; fire = [t, rounds, mark | null = own lane]
static func cast() -> Array:
	var a := Vector3(FA.x, FA.y, 1.02)
	var b := Vector3(FB.x, FB.y, 1.02)
	var ba := Vector3(BAGX - 0.15, FA.y, 0.62)
	var bb := Vector3(BAGX - 0.15, FB.y, 0.60)
	return [
		{"x": 0.0, "y": 0.0, "o": 0.10, "ay": 0.02, "via": [[3.6, 0.0], [4.6, -0.22], [5.3, -0.38], [5.9, -0.34], [6.5, -0.10]], "fire": [[1.92, 3, 0.02], [3.36, 3, bb], [4.80, 4, b], [5.76, 3, Vector3(32, 1.5, 1.0)]]},
		{"x": -1.10, "y": -1.90, "o": 0.18, "ay": -0.03, "via": [[3.9, -1.88], [4.8, -1.60], [5.6, -1.38], [5.95, -1.41], [6.4, -1.66]], "fire": [[2.88, 3, ba], [3.84, 4, a], [5.24, 2, Vector3(30, -3.0, 1.0)]]},
		{"x": -1.60, "y": 1.75, "o": 0.355, "ay": 0.04, "via": [[4.0, 1.75], [4.9, 1.95], [5.6, 2.08], [6.15, 2.03]], "fire": [[2.40, 3, bb], [4.08, 3, bb], [5.02, 2, Vector3(28, 2.6, 1.0)]]},
		{"x": -2.30, "y": -3.70, "o": 0.02, "ay": -0.05, "via": [], "fire": [[2.16, 3, -0.05], [3.60, 3, ba], [5.50, 3, Vector3(29, -6.5, 1.0)]]},
		{"x": -3.15, "y": 3.45, "o": 0.56, "ay": 0.06, "via": [], "fire": [[3.12, 3, bb], [4.32, 3, bb], [6.02, 2, Vector3(28, 7.0, 1.0)]]},
		{"x": -3.55, "y": -5.45, "o": 0.34, "ay": -0.09, "via": [], "fire": [[2.64, 3, ba], [4.56, 3, Vector3(30, -6.0, 1.0)], [6.24, 2, Vector3(28, -9.5, 1.0)]]}]

const SLOTS := [0, 3, 2, 5, 1, 4, 0, 2]      # who starts a burst, every 0.24 s of the endless advance

static func setup() -> void:
	if not acts.is_empty():
		return
	var i := 0
	for q: Dictionary in cast():
		var c := {"seed": i * 2.1 + 0.4, "h": [[0.0, 0.0]], "w": [[0.0, 1.0]], "still": true}
		var o: float = q.o
		var line := func(t: float, y: float) -> Vector2: return Vector2(float(q.x) + SP * t, y)
		var t0 := -o - 4.0 * ST
		var t3 := -o + ST * 28.0
		if (q.via as Array).is_empty():
			c["go"] = [seg(t0, t3, [line.call(t0, q.y), line.call(t3, q.y)], "l", 0.0)]
		else:
			var t1 := -o + ST * 10.0
			var t2 := -o + ST * 22.0
			var P: Array = [line.call(t1, q.y)]
			for k: Array in q.via:
				P.append(line.call(k[0], k[1]))
			P.append(line.call(t2, q.y))
			c["go"] = [seg(t0, t1, [line.call(t0, q.y), P[0]], "l", 0.0), seg(t1, t2, P, "l", SP), seg(t2, t3, [P[-1], line.call(t3, q.y)], "l", SP)]
		var f: Array = []
		for s in range(-8, 8):
			if SLOTS[posmod(s, 8)] == i:
				f.append([0.24 * s, 3, float(q.ay)])
		f.append_array(q.fire)
		for s in range(-3, 4):
			if SLOTS[posmod(s, 8)] == i:
				f.append([LEN + 0.24 * s, 3, float(q.ay)])
		c["ay0"] = [[LEN - 0.02, LEN + 0.10, float(q.ay)]]
		arm(c, f)
		acts.append(Q.compile(c))
		i += 1
	lay_all(acts, one)
	rounds = shotlist(acts, one)
	fall["a"] = drop(foe(0, DA), Vector3(2.0, -0.7, 0.2))
	fall["b"] = drop(foe(1, DB), Vector3(3.2, 0.5, 0.5), 0.45)

static func seg(a: float, b: float, P: Array, ft: String, v0: float) -> Dictionary:
	return {"a": a, "b": b, "n": int(round((b - a) / ST)), "ft": ft, "ra": 0.0, "rb": 0.0, "v0": v0, "pts": P}

static func one(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	var d := Q.actor(c, t)
	if i == 0:
		for h: Array in HITS:
			jolt(d, t - float(h[0]), h[2], 1.0)
	elif i == 2:
		hurdle(d, c, t, BAGX, 0.17, 0.58)
	return d

## A round in the plates: chest and head are knocked back, the gun comes straight back on line; the legs never notice.
static func jolt(d: Dictionary, u: float, s: float, power := 1.0) -> void:
	if u < 0.0 or u > 0.45:
		return
	var k := (1.0 - exp(-u / 0.018)) * exp(-u / 0.075) * 1.25 * power
	var late := (u / 0.05) * exp(1.0 - u / 0.05) * power
	var g := -0.5 * Q.kicks([0.0], u, 0.1)
	d.cyaw = float(d.cyaw) - 0.34 * s * k
	d.cpitch = float(d.cpitch) + 0.20 * k
	d.croll = float(d.croll) + 0.10 * s * k
	d.pyaw = float(d.pyaw) - 0.10 * s * late
	d.hroll = float(d.hroll) - 0.16 * s * late
	d.hpitch = float(d.hpitch) + 0.08 * late
	d.hoff = (d.hoff as Vector3) + Vector3(-0.030, -0.012 * s, 0.006) * late
	var rd := (d.rd as Vector3).rotated(Vector3(0, 0, 1), -0.05 * s * late).rotated(Vector3(0, 1, 0), -0.05 * late)
	R.sight(d, rd, 0.012 * k)
	Q.reach(d)
	if g > 9.0:
		return

## Over a low wall at world x = bx without breaking stride: whatever foot is in the air there goes above it, and the hips go up with it.
static func hurdle(d: Dictionary, c: Dictionary, t: float, bx: float, half: float, h: float) -> void:
	var X: Transform3D = d.root
	var near := absf(X.origin.x - bx)
	d.pel = (d.pel as Vector3) + Vector3(0, 0, 0.055 * (1.0 - R.ss(0.2, 0.9, near)))
	for k in ["l", "r"]:
		if String(d.get("c" + k, "")) != "":
			continue
		var w: Vector3 = X * (d["f" + k] as Vector3)
		var e := 1.0 - R.ss(half + 0.15, half + 1.0, absf(w.x - bx))
		for j in range(1, c.pl[k].size()):      # up off the ground first, down again before it lands
			var u: float = c.pl[k][j - 1].u
			var z: float = c.pl[k][j].d
			if t > u and t < z:
				e *= R.ss(0.0, 0.24, (t - u) / (z - u)) * (1.0 - R.ss(0.74, 1.0, (t - u) / (z - u)))
		if e > 0.0:
			w.z = w.z + maxf(0.0, h + 0.05 - w.z) * e
			d["f" + k] = X.affine_inverse() * w
			d["f" + k + "pitch"] = lerpf(float(d["f" + k + "pitch"]), -0.25, 0.6 * e)
	Q.legs(d)
	R.sight(d, d.rd, 0.0)

## On the run the gun stays in the shoulder, muzzle at the ground four metres ahead; "dip" keys lower it further (the engine's own carry hangs it down past the left thigh, which a crouched runner lifts into it).
static func runcarry(d: Dictionary, c: Dictionary, t: float, yaw := 0.0) -> void:
	var w := clampf(Q.key(c, "w", t), 0.0, 1.0)
	var dip := Q.key(c, "dip", t)
	var pu := Q.key(c, "gp", t) - dip
	var ay := Q.key(c, "ay", t)
	if w >= 1.0:
		if dip > 0.0:
			R.sight(d, Vector3(cos(ay) * cos(pu), sin(ay) * cos(pu), sin(pu)), 0.0)
		return
	var F: Dictionary = R.frames(d).chest
	var X := Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1))).transposed()
	var up := 0.012 * sin(2.0 * TAU * Q.phase(c, t)) * R.ss(0.5, 2.0, Q._speedat(c, t))
	d["lgrip"] = 0.62
	Q.gun(d, w, Vector3(cos(ay) * cos(pu), sin(ay) * cos(pu), sin(pu)), 0.0, Vector3(0.150, 0.165, 0.330 + up), X * R.fwd(yaw - 0.10, -0.30 + up - dip), X * Vector3(0.25, -0.12, 0.95))
	d["polel"] = (B.bd(F, Vector3(0.0, -0.45, -1.0)) as Vector3).lerp(Vector3(0.15, -0.30, -1.0), w)
	d["poler"] = (B.bd(F, Vector3(-0.25, 0.55, -0.9)) as Vector3).lerp(Vector3(-0.25, 0.42, -1.0), w)
	Q.reach(d)

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in acts.size():
		var d := one(i, t)
		d.root = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (d.root as Transform3D)
		o.append(d)
	return o

# ================================================================ the two men
static func foe(i: int, t: float) -> Dictionary:
	var end := DA if i == 0 else DB
	if t > end:
		return fallen(fall["a" if i == 0 else "b"], t - end)
	var at := FA if i == 0 else FB
	var u := 1.0
	if i == 1:
		u = 1.0 - R.ss(3.42, 3.62, t) * (1.0 - R.ss(4.16, 4.42, t))
	var k := 0.0
	for s: Array in shots_of(i):
		var d := t - float(s[0])
		if d >= 0.0 and d < 0.4:
			k += exp(-d / 0.05)
	var p := Vector2(SP * t, 0.0) - at      # he follows the point with his gun
	return Bt.kneel(u, at, PI + wrapf(p.angle() - PI, -PI, PI), k, 0.02 + 0.02 * R.ss(3.5, 4.6, t))

## His rounds: [time, hits the point?]
static func shots_of(i: int) -> Array:
	if i == 0:
		return [[1.30, 0], [1.40, 0], [1.50, 0], [2.24, 0], [2.34, 0], [2.41, 1], [3.20, 0], [3.30, 0], [3.40, 1], [3.72, 0], [3.82, 0]]
	return [[0.70, 0], [0.80, 0], [0.90, 0], [1.76, 0], [1.86, 0], [2.90, 0], [3.00, 1], [3.10, 0], [4.50, 0], [4.59, 1], [4.70, 0]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	bags(S, T, BAGX, -3.02, -1.72, [4, 4], [0, 1])
	bags(S, T, BAGX, 0.28, 2.60, [4, 4, 3, 3], [0])
	for i in 2:
		V.build(S, T, foe(i, t))
	V.hurt(S, T, Vector3(FA.x - 0.1, FA.y, 1.12), Vector3(1, -0.2, 0.3), t - DA, 0.9, 3)
	V.hurt(S, T, Vector3(FB.x - 0.1, FB.y, 1.15), Vector3(1, 0.2, 0.4), t - DB, 1.2, 7)
	V.thud(S, fall.a.at, t - DA - float(fall.a.land), 0.20)
	V.thud(S, fall.b.at, t - DB - float(fall.b.land), 0.22)
	for i in 2:
		var j := 0
		for s: Array in shots_of(i):
			var h := Vector3(SP * float(s[0]), 0, 0)
			var e := h + Vector3(0.1, 0.02, 1.30) if s[1] else h + Vector3(-9.0, 0.7 * sin(j * 2.3 + i) + 0.65 * (1 if (j + i) % 2 == 0 else -1), 0.75 + 0.45 * (j % 3))
			foe_round(S, T, t - float(s[0]), foe(i, s[0]), e, s[1] == 0)
			j += 1
	shift(S, first, t)

static func shift(S: Array, first: int, t: float) -> void:
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	draw(S, T, t, rounds)
	feet(S, t, acts)
	for h: Array in HITS:
		var d := t - float(h[0])
		if d >= 0.0 and d < 0.8:
			var p := one(0, t)
			var c: Vector3 = (p.root as Transform3D) * (B.bp(R.frames(p).chest, h[1]) as Vector3)
			R.flash(S, c, d, 0.13, 0.07)
			R.sparks(S, T, c, d, 14, 3.4, Vector3(0.2, -0.5 * float(h[2]), 0.7), 0.34, int(float(h[0]) * 10.0))
			R.smoke(S, c, t, 0.022, 14.0, Color(0.5, 0.5, 0.5, 0.16 * (1.0 - R.ss(0.25, 0.7, d))), 0.3, h[0])
	shift(S, first, t)

# ================================================================ the shooting kit
## f = [[t, rounds, mark, seconds of the swing onto it?], ...] in time order (0 rounds = only looks there); mark = Vector3 in the world, or a number = keep that lane (radians off its heading).
static func arm(c: Dictionary, f: Array) -> void:
	c["bs"] = []
	c["shots"] = []
	c["tr"] = []
	c["mark"] = []
	for b: Array in f:
		var q := {"t": float(b[0]), "n": int(b[1]), "at": b[2], "ay": (float(b[2]) if b[2] is float else 0.0), "gp": 0.0}
		if b.size() > 3:
			q["sw"] = b[3]
		c.bs.append(q)
		for j in q.n:
			if j == 0 or j == q.n - 1:
				c.tr.append(c.shots.size())
			c.shots.append(q.t + 0.08 * j)
			c.mark.append(b[2])
	aimkeys(c)

static func aimkeys(c: Dictionary) -> void:      # swings onto each mark just before its burst; c.ay0 / c.gp0 = [[t, v]..] keys of its own, "sw" = seconds a swing takes
	var ay: Array = []
	var gp: Array = []
	for b: Dictionary in c.bs:
		var a: float = b.t - 0.07
		var e: float = b.t + 0.08 * int(b.n) + 0.04
		if not ay.is_empty():
			var s: float = maxf(a - float(b.get("sw", c.get("sw", 0.30))), float(ay[-1][0]) + 0.01)
			if s < a - 0.02:
				ay.append([s, ay[-1][1]])
				gp.append([s, gp[-1][1]])
		ay.append_array([[a, b.ay], [e, b.ay]])
		gp.append_array([[a, b.gp], [e, b.gp]])
	for q: Array in c.get("ay0", []):      # [from, to, yaw]: between bursts it watches somewhere else
		ay = ay.filter(func(k): return float(k[0]) < float(q[0]) or float(k[0]) > float(q[1]))
		gp = gp.filter(func(k): return float(k[0]) < float(q[0]) or float(k[0]) > float(q[1]))
		for w in 2:
			ay.append([q[w], q[2]])
			gp.append([q[w], q[3] if q.size() > 3 else 0.0])
		ay.sort_custom(func(x, y): return x[0] < y[0])
		gp.sort_custom(func(x, y): return x[0] < y[0])
	if ay.is_empty():
		ay = [[0.0, 0.0]]
		gp = [[0.0, 0.0]]
	c["ay"] = ay
	c["gp"] = gp

## Brings every burst onto its mark: measures the bore, corrects the aim. pose = func(i, t).
static func lay_all(cs: Array, pose: Callable) -> void:
	for n in 4:
		for i in cs.size():
			var c: Dictionary = cs[i]
			for b: Dictionary in c.bs:
				if not b.at is Vector3:
					continue
				var m: Dictionary = R.rifle_muzzle(pose.call(i, float(b.t)))
				var w: Vector3 = (b.at as Vector3) - (m.p as Vector3)
				var x: Vector3 = m.x
				var f := w.length() / (w.length() + 1.15)
				b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
				b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
			aimkeys(c)

static func shotlist(cs: Array, pose: Callable) -> Array:
	var o: Array = []
	for i in cs.size():
		var c: Dictionary = cs[i]
		for j in c.shots.size():
			var m: Dictionary = R.rifle_muzzle(pose.call(i, float(c.shots[j])))
			var at = c.mark[j]
			o.append({"t": float(c.shots[j]), "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "v": Q._speedat(c, c.shots[j]), "h": Q.key(c, "h", c.shots[j]),
				"L": ((at as Vector3) - (m.p as Vector3)).length() if at is Vector3 else 60.0, "hit": at is Vector3 and absf((at as Vector3).x) < 26.0, "tr": (c.tr as Array).has(j), "j": j})
	return o

const VT := 80.0
static func draw(S: Array, T: Dictionary, t: float, rs: Array) -> void:      # world space
	var pt := M.part(S, 8)
	for s: Dictionary in rs:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.040, Color(1.0, 0.36, 0.14, 0.46))
		if d < 0.34:
			var g := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(g)) + Vector3(0, 0, 0.02 + 0.12 * g), 0.032 + 0.055 * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L and a < 14.0:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.7), 0.012)
		if s.hit:
			Bt.soft(pt, p + x * (L - 0.05), d - L / VT, 0.13, Vector3(-0.15, 0, 0.12), 0.40, 0.13)
		var hh := float((int(s.j) * 37) % 11) / 11.0
		var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(cos(s.h), sin(s.h), 0) * float(s.v) * 0.8 + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
		M.cyl(pt, T, c[0], c[1], 0.0078, 0.027, 4, R.flat(Color8(196, 150, 70)), {"edge": false})

static func feet(S: Array, t: float, cs: Array, lim := 2.4) -> void:      # a breath of dust where a runner pushes off
	var pt := M.part(S, 8)
	for c: Dictionary in cs:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > lim and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					Bt.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.085, -R.fwd(q.y, 0) * 0.14, 0.34, 0.12)

## A man's carbine: flash, pale tracer, dust where it lands (miss) - world space. p = his pose when he fired.
static func foe_round(S: Array, T: Dictionary, d: float, p0: Dictionary, e: Vector3, miss := true) -> void:
	if d < 0.0 or d > 0.6 or V.none():
		return
	var pt := M.part(S, 8)
	var p := V.gun_x(p0) * Vector3(0.86, 0, 0)
	var x := (e - p).normalized()
	var L := p.distance_to(e)
	if d < 0.045:
		R.puff(pt, p + x * 0.06, 0.12, Color(1.0, 0.80, 0.38, 0.55))
		R.puff(pt, p + x * 0.04, 0.055, Color(1.0, 0.97, 0.82, 0.9))
	var a := VT * d
	if a < L:
		M.cyl(pt, T, p + x * (a + minf(L, a + 1.5)) * 0.5, x, 0.010, (minf(L, a + 1.5) - a) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
	if miss and e.z < 0.4:
		Bt.soft(pt, e, d - L / VT, 0.16, Vector3(-0.1, 0, 0.2), 0.45, 0.15)

## A man shot out of pose p: body and rifle fall on their own. push in m/s at the chest.
static func drop(p: Dictionary, push: Vector3, whole := 0.32, opt := {}) -> Dictionary:
	var b: Array = []
	for n in 10:      # the solver can blow a cramped pose apart: take the first fall that behaves
		var pu := push * (1.0 - 0.05 * n) + Vector3(0, 0.12 * n * (1 if n % 2 == 0 else -1), 0)
		var v := {"all": pu * whole, "chest": pu, "sh_l": pu * 0.9, "neck": pu * 0.8, "crown": pu * 0.45}
		b = V.ragdoll(p, v, 2.2, {"tone": 0.40, "fade": 0.20}.merged(opt, true))
		var bad := 0.0
		for i in range(1, b.size()):
			var a: Vector3 = b[i].pel
			bad = maxf(bad, a.distance_to(b[i - 1].pel) * 120.0 - 4.6)
			if i > 60:
				bad = maxf(bad, a.z - 0.34)
			if i > 130:
				bad = maxf(bad, maxf((b[i].cB as Basis).z.z - 0.30, a.z - 0.19))      # nor may he end up sitting or on his knees
		if bad <= 0.0:
			break
		if n == 9:
			print("OK WARNING no calm fall")
	var land := 0.0
	for i in b.size():
		if (b[i].pel as Vector3).z < 0.20:
			land = i / 120.0
			break
	var rest := b.size() - 1      # once he is down he stays down
	for i in range(60, b.size() - 12):
		if (b[i].pel as Vector3).distance_to(b[i + 12].pel) < 0.012 and (b[i].cB as Basis).z.z < 0.35 and (b[i].cB as Basis).z.distance_to((b[i + 12].cB as Basis).z) < 0.03:
			rest = i
			break
	if OS.get_cmdline_user_args().has("--say=1"):
		print("OK fall lands %.2f rests %.2f up %.2f" % [land, rest / 120.0, (b[rest].cB as Basis).z.z])
	return {"rest": rest / 120.0, "b": b, "g": V.toss(V.gun_x(p), push * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 2.6, 1.0), 2.0), "land": land, "at": b[-1].pel}

static func fallen(f: Dictionary, d: float) -> Dictionary:
	var e: float = f.rest
	var p := V.at(f.b, d if d < e else e + 0.12 * (1.0 - exp(-(d - e) / 0.12)))
	V.put_gun(p, V.at_x(f.g, d))
	return p

## Sandbag parapet along y at x. rows = height of each quarter along it; wing = which ends turn back.
static func bags(S: Array, T: Dictionary, x: float, y0: float, y1: float, rows: Array, wing: Array) -> void:
	var n := int(round((y1 - y0) / 0.51))
	for r in 5:
		for j in n - (r % 2):
			var f := (j + 0.5 * (r % 2) + 0.5) / n
			if r >= int(rows[mini(rows.size() - 1, int(f * rows.size()))]):
				continue
			var h := fposmod(sin(j * 12.9 + r * 78.2 + y0 * 3.1) * 43758.5, 1.0)
			Bt.bag(S, T, Vector3(x + 0.05 * (h - 0.5), y0 + 0.51 * f * n, 0.090 + 0.172 * r), Bt.SAND if h > 0.45 else Bt.SAND2)
	for e: int in wing:
		for r in 3:
			Bt.bag(S, T, Vector3(x + 0.36 - 0.08 * (r % 2), lerpf(y0 + 0.12, y1 - 0.12, e), 0.090 + 0.172 * r), Bt.SAND2 if r % 2 == 0 else Bt.SAND, true)
