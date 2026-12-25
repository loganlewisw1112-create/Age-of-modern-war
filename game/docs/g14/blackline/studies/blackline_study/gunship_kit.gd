extends RefCounted
## Helpers of the two fire-support clips (ship_gunship, ship_missile_defence), made by `gunship`. World metres, x forward, y RIGHT, z up.
## Planner, kneeling enemy and signs are copied from clips/battle_18.gd and made free of its data; new: guns with real swing speed, sandbags and masonry that blow apart, a heavy machine gun.
##   K.make(q) -> robot: q = {at, h0, k0, o, look, hu [[t, crouch]], up [[t0, t1]] rifle up while it waits, mv [[from, to, points, knee, {wr low lo hf th n ft ra rb rel}]], fire [[t, rounds, Vector3]]}
##   K.settle(acts) aims every burst exactly.   K.rob(c, t) pose with root in world metres.   K.rounds(acts) every shot.   K.draw_rounds / K.steps draw them
##   K.swing(gun, rows, base, len) -> table: rows [[t, Callable(t) -> world point | Vector2 fixed | null = rest], ...]; speed and acceleration are limited.  K.look(table, t)
##   K.stack(...) bricks or bags; K.burst_apart(bags, blasts); K.draw_bags(S, T, bags, t)
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const M = R.M
const Q = preload("clips/squad_patrol.gd")
const V = preload("victims.gd")
const FX = preload("ship_fx.gd")
const Z := Vector3(0, 0, 1)

# ================================================================ robots
static func settle(acts: Array) -> void:
	for n in 3:      # bring every burst onto its mark: measure the bore, correct the aim
		for c: Dictionary in acts:
			lay(c)

static func lay(c: Dictionary) -> void:
	for b: Dictionary in c.bs:
		var p := rob(c, b.t)
		var m: Dictionary = R.rifle_muzzle(p)
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)      # the bore turns about the shoulder, not the muzzle
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	aimkeys(c)

static func aimkeys(c: Dictionary) -> void:
	var ay: Array = c.ay0.duplicate()
	var gp: Array = [[0.0, 0.0]]
	for b: Dictionary in c.bs:
		var a: float = b.t - 0.06
		var e: float = b.t + 0.08 * int(b.n) + 0.06
		if int(b.n) == 1 and float(ay[-1][0]) > b.t - 0.20:
			while float(ay[-1][0]) > b.t - 0.079:
				ay.pop_back()
				gp.pop_back()
			ay.append([b.t, b.ay])
			gp.append([b.t, b.gp])
			continue
		var sw: float = maxf(a - 0.26, float(ay[-1][0]) + 0.01)
		if sw < a - 0.02:
			ay.append([sw, ay[-1][1]])
			gp.append([sw, gp[-1][1]])
		ay.append_array([[a, b.ay], [e, b.ay]])
		gp.append_array([[a, b.gp], [e, b.gp]])
	for q: Array in c.rel:      # on the run the gun comes back to the middle
		var o: Array = []
		var done := false
		for k: Array in ay:
			if float(k[0]) > float(q[0]) and not done:
				o.append_array([[q[0], Q.c1(ay, q[0])], [q[1], 0.0]])
				done = true
			if float(k[0]) <= float(q[0]) or float(k[0]) > float(q[1]):
				o.append(k)
		if not done:
			o.append_array([[q[0], ay[-1][1]], [q[1], 0.0]])
		ay = o
	for k: Array in c.get("ay1", []):      # looks over its sector again after the last burst
		ay.append(k)
		gp.append([k[0], 0.0])
	c["ay"] = ay
	c["gp"] = gp

static func make(q: Dictionary) -> Dictionary:
	var a := q.duplicate()
	var mv: Array = q.get("mv", [])
	var h: Array = [[0.0, float(q.get("h0", 0.0))]]
	var kn: float = q.get("k0", 1.0)
	var k: Array = [[0.0, kn]]
	var w: Array = [[0.0, 1.0 if q.get("w0", false) else 0.0]]
	for u: Array in q.get("up", []):
		if float(u[0]) > 0.0:
			w.append_array([[float(u[0]) - 0.34, w[-1][1]], [float(u[0]) - 0.02, 1.0]])
		if float(u[1]) < 90.0:
			w.append_array([[u[1], 1.0], [float(u[1]) + 0.30, 0.0]])
	var lo: Array = q.get("lo0", [[0.0, 1.0]]).duplicate()
	var rel: Array = q.get("rel", []).duplicate()
	var go: Array = []
	var at: Vector2 = q.at
	var bs: Array = []
	for f: Array in q.get("fire", []):
		bs.append({"t": float(f[0]), "n": int(f[1]), "at": f[2], "ay": 0.0, "gp": 0.0})
	for j in mv.size():
		var r: Array = mv[j]
		var o: Dictionary = r[4]
		var s: float = r[0]
		var e: float = r[1]
		var pts: Array = [at] + (r[2] as Array)
		var L := 0.0
		for i in pts.size() - 1:
			L += (pts[i] as Vector2).distance_to(pts[i + 1])
		var steps: int = o.get("n", maxi(2, int(round((e - s) / lerpf(0.36, 0.285, clampf((L / (e - s) - 1.6) / 2.4, 0.0, 1.0))))))
		var g := {"a": s, "b": e, "n": steps, "ft": o.get("ft", "r"), "ra": o.get("ra", minf(0.48, (e - s) * 0.42)), "rb": o.get("rb", minf(0.42, (e - s) * 0.42)), "v0": o.get("v0", 0.0), "pts": pts}
		go.append(g)
		var hf: float = float(o.hf) if o.has("hf") else (deg_to_rad(float(o.th)) if o.has("th") else NAN)
		if is_nan(hf):
			hf = 0.0
			var cnt := 0
			var nx: float = mv[j + 1][0] if j + 1 < mv.size() else 99.0
			for b: Dictionary in bs:
				if float(b.t) > e - 0.1 and float(b.t) < nx:
					hf += atan2(b.at.y - pts[-1].y, b.at.x - pts[-1].x)
					cnt += 1
			hf = hf / cnt if cnt > 0 else 0.0
		var tmp := {"go": [g.duplicate(true)]}
		Q.compile(tmp)
		var h0: float = h[-1][1]
		if o.has("hd"):
			h.append_array([[s, h0], [e, o.hd]])
		elif L > 2.0:
			h.append([s - 0.10, h0])
			var t := s + 0.20
			while t < e - 0.44:
				var v := Q.pos(tmp, t + 0.10) - Q.pos(tmp, t - 0.04)
				h.append([t, float(h[-1][1]) + wrapf(v.angle() - float(h[-1][1]), -PI, PI)])
				t += 0.14
			h.append([e - 0.03 + (0.16 if absf(wrapf(hf - float(h[-1][1]), -PI, PI)) > 1.4 else 0.0), float(h[-1][1]) + wrapf(hf - float(h[-1][1]), -PI, PI)])
		else:
			h.append_array([[s, h0], [e - 0.03, h0 + wrapf(hf - h0, -PI, PI)]])
		var hot: bool = float(w[-1][1]) > 0.5
		if o.has("wr"):
			w.append_array([[s - 0.06, w[-1][1]], [s + 0.26, 1.0]])
		else:
			if hot:
				w.append_array([[s - 0.18, 1.0], [s + 0.12, 0.0]])
			if o.has("lo"):
				w.append([e, 0.0])
			else:
				var up: float = o.get("raise", e - 0.03)
				w.append_array([[up - 0.37, 0.0], [up, 1.0]])
		if not o.has("wr"):
			rel.append([s - 0.14, s + 0.16])
		if kn > 0.0:
			k.append_array([[s - 0.14, 1.0], [s + 0.26, 0.0]])
		kn = r[3]
		if kn > 0.0:
			k.append_array([[e - 0.32, 0.0], [e + 0.11, 1.03], [e + 0.22, 1.0]])
		at = pts[-1]
	for g: Array in q.get("turns", []):      # [t0, t1, heading]
		h.append_array([[g[0], h[-1][1]], [g[1], g[2]]])
	a["go"] = go
	a["h"] = h
	a["w"] = w
	a["k"] = k
	a["lo"] = lo
	a["hk"] = q.get("hu", [[0.0, 0.0]])
	a["look"] = q.get("look", [[0.0, 0.0]])
	a["lk"] = q.get("lk", [[0.0, -0.13]])
	a["seed"] = float(q.o) * 31.0 + (q.at as Vector2).y
	a["ay0"] = q.get("ay0", [[0.0, 0.0]])
	a["rel"] = rel
	a["bs"] = bs
	var mk: Array = []
	for b: Dictionary in bs:
		for i in int(b.n):
			mk.append(b.at + Vector3(0, 0.10 * sin(i * 2.1 + b.t * 9.0), 0.06 * sin(i * 3.7 + b.t * 5.0)))
	a["shots"] = Q.bursts(q.get("fire", []))
	a["mark"] = mk
	a["tr"] = Q.trac(q.get("fire", []))
	aimkeys(a)
	return Q.compile(a)

static func rob(c: Dictionary, t: float) -> Dictionary:
	var hu := Q.c1(c.hk, t)
	c["hu"] = minf(hu, 1.0)
	var p := Q.actor(c, t)
	var d := (hu - 1.0) / 1.3 * (1.0 - R.ss(0.0, 0.8, Q.key(c, "w", t))) * R.ss(0.3, 1.0, Q.key(c, "k", t))
	if d > 0.0:      # folds up small behind its cover
		var l: Vector3 = Q.locs(p)[0]
		var br := 0.012 * sin(t * 2.1 + float(c.seed))
		p.cpitch = float(p.cpitch) - (0.66 + br) * d
		p.ppitch = float(p.ppitch) - 0.34 * d
		p.pel = (p.pel as Vector3) + Vector3(-0.17, 0, -0.055) * d
		p.hpitch = float(p.hpitch) - 0.10 * d
		Q.legs(p)
		p.rp = B.bp(R.frames(p).chest, l + Vector3(0.03, 0, -0.02) * d)
		Q.reach(p)
	return p

static func rounds(acts: Array) -> Array:
	var o: Array = []
	for i in acts.size():
		var c: Dictionary = acts[i]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(rob(c, t0))
			o.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": ((c.mark[j] as Vector3) - (m.p as Vector3)).length(), "tr": (c.tr as Array).has(j), "j": j})
	return o

const VT := 95.0                 # tracer speed on screen, m/s
static func draw_rounds(S: Array, T: Dictionary, t: float, rs: Array, dirt := true) -> void:
	var pt := M.part(S, 8)
	for s: Dictionary in rs:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.05, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var g := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(g)) + Vector3(0, 0, 0.02 + 0.12 * g), 0.032 + 0.055 * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.016)
		if dirt:
			soft(pt, p + x * L, d - L / VT, 0.17, Vector3(-0.22, 0, 0.12), 0.42, 0.15)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})

static func steps(S: Array, t: float, acts: Array) -> void:      # a breath of dust where a runner pushes off
	var pt := M.part(S, 8)
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.09, -R.fwd(q.y, 0) * 0.12, 0.34, 0.12)

## Trunk angles written as turned parts, so a pose with angles and a pose with parts blend evenly.
static func parts(p: Dictionary) -> Dictionary:
	var o := R.full(p)
	var F := R.frames(o)
	for q: Array in [["pB", "pelvis"], ["cB", "chest"], ["hB", "head"]]:
		o[q[0]] = Basis(B.bd(F[q[1]], Vector3(1, 0, 0)), B.bd(F[q[1]], Vector3(0, 1, 0)), B.bd(F[q[1]], Vector3(0, 0, 1))).orthonormalized()
	return o

static func over(a: Dictionary, b: Dictionary, w: float) -> Dictionary:      # pose b on top of a, where a stands
	if not b.has("root"):
		b["root"] = a.root
	if w >= 1.0:
		return R.full(b)
	var o := R.mix(a, b, w)
	o.erase("pins")
	return o

static func sign_(p: Dictionary, t: float, t0: float, ks: Array) -> void:
	var u := t - t0
	var e: float = ks[-1][0]
	var w := R.ss(-0.24, 0.0, u) * (1.0 - R.ss(e, e + 0.24, u))
	if w <= 0.0:
		return
	var s: Vector3 = R.frames(p).shoulder_l
	var v: Vector3 = R.curve(ks, u)
	var to := {"p": s + v, "x": v.normalized(), "z": Vector3(-0.3, -0.9, 0.2), "curl": 1.0 - R.ss(0.36, 0.5, u)}
	var m := R.mix_item(R.grip(p, "rifle", "l"), to, w)
	m.p = s + ((m.p as Vector3) - s).limit_length(0.590)
	p["lh"] = m
	p["polel"] = (p.polel as Vector3).lerp(Vector3(-0.2, -1.0, -0.5), w)

# ================================================================ ship guns with weight
## How low a rear gun may look: ray-tested against the real hull. Free: aft, and a window 20 to 36 degrees off the nose on its own side.
static func low(gun: String, yaw: float) -> float:
	if gun == "chin":
		return FX.low(gun, yaw)
	var off := PI - FX._out(gun, yaw)      # 0 = straight ahead, + = outward
	var win := R.ss(0.27, 0.35, off) * (1.0 - R.ss(0.62, 0.69, off))
	return lerpf(FX.low(gun, yaw), -0.62, win)

static func swing(gun: String, rows: Array, base: Callable, len: float, vmax := Vector2(2.7, 1.9), amax := Vector2(14.0, 11.0)) -> PackedVector2Array:
	var o := PackedVector2Array()
	const H := 0.01
	var chin := gun == "chin"
	var sg := 1.0 if gun == "rear_r" else -1.0
	var x: Vector2 = Vector2(FX.REST[gun].x if chin else FX._out(gun, FX.REST[gun].x), FX.REST[gun].y)
	var v := Vector2.ZERO
	var last := x
	var row := -1
	for i in int(len / H) + 2:
		var t := i * H
		while row + 1 < rows.size() and t >= float(rows[row + 1][0]):
			row += 1
			last = Vector2(1e9, 0)
		var q = null if row < 0 else rows[row][1]
		if q is Callable:
			q = q.call(t)
		var g: Vector2 = FX.REST[gun]
		if q is Vector3:
			g = FX.aim(base.call(t), gun, q)
		elif q is Vector2:
			g = q
		g = Vector2(g.x if chin else FX._out(gun, g.x), clampf(g.y, low(gun, g.x), 0.10 if chin else 1.35))
		if last.x > 1e8:
			last = g
		var gv := ((g - last) / H).limit_length(3.0)
		last = g
		for c in 2:      # drive: as fast as it can still stop
			var e: float = g[c] - x[c]
			var want: float = gv[c] + signf(e) * minf(minf(vmax[c], sqrt(2.0 * amax[c] * 0.55 * absf(e))), absf(e) * 14.0)
			v[c] += clampf(want - v[c], -amax[c] * H, amax[c] * H)
			x[c] += v[c] * H
		var yw: float = x.x if chin else sg * (PI - x.x)
		var y := maxf(x.y, low(gun, yw))
		o.append(Vector2(yw, y))
	for i in range(o.size() - 2, -1, -1):      # rises early enough to clear its own ship without a jump
		o[i] = Vector2(o[i].x, maxf(o[i].y, o[i + 1].y - vmax.y * H))
	for i in range(1, o.size()):      # and comes down again no faster than it can
		o[i] = Vector2(o[i].x, maxf(o[i].y, o[i - 1].y - vmax.y * H))
	return o

static func look(tab: PackedVector2Array, t: float) -> Vector2:
	var f := clampf(t / 0.01, 0.0, tab.size() - 1.001)
	return tab[int(f)].lerp(tab[int(f) + 1], f - int(f))

## Shots of one gun: bursts [[t0, rounds, from point, to point], ...] -> [{t, mark}], and the moving point it should look at
static func walk(bs: Array, gap := 0.1) -> Array:
	var o: Array = []
	for b: Array in bs:
		for i in int(b[1]):
			o.append({"t": float(b[0]) + gap * i, "at": (b[2] as Vector3).lerp(b[3], float(i) / maxf(1.0, int(b[1]) - 1.0))})
	return o

static func walk_rows(bs: Array, gap := 0.1, lead := 1.0) -> Array:      # rows for swing(): on each burst's line from `lead` s before it
	var o: Array = []
	for j in bs.size():
		var b: Array = bs[j]
		var e0: float = -1.0 if j == 0 else float(bs[j - 1][0]) + gap * int(bs[j - 1][1])
		o.append([maxf(float(b[0]) - lead, e0), func(t: float) -> Vector3: return (b[2] as Vector3).lerp(b[3], clampf((t - float(b[0])) / (gap * maxf(1.0, int(b[1]) - 1.0)), 0.0, 1.0))])
	return o

# ================================================================ things that blow apart
const SAND := [Color8(70, 62, 44), Color8(98, 87, 62), Color8(124, 111, 80), Color8(146, 132, 97), Color8(164, 150, 113), Color8(184, 171, 134)]
const SAND2 := [Color8(64, 60, 44), Color8(90, 84, 62), Color8(114, 107, 80), Color8(135, 127, 96), Color8(152, 144, 111), Color8(173, 164, 130)]
const BRICK := [Color8(52, 50, 47), Color8(78, 75, 70), Color8(102, 98, 91), Color8(124, 120, 111), Color8(143, 138, 128), Color8(170, 165, 154)]
const BRICK2 := [Color8(56, 50, 45), Color8(84, 75, 67), Color8(108, 97, 86), Color8(130, 117, 104), Color8(148, 134, 120), Color8(174, 160, 145)]

static func hs(a: float, b := 0.0) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)

## Sandbag wall along y at x, 5 rows, wings bent back at the ends that ask for it.
static func bags(x: float, y0: float, y1: float, rows := 5, wings := true) -> Array:
	var o: Array = []
	var n := int(round((y1 - y0) / 0.51))
	for r in rows:
		var m := n - (r % 2) - (1 if r == 4 else 0)
		for j in m:
			var h := hs(j + y0 * 0.31, r)
			o.append({"p": Vector3(x + 0.05 * (h - 0.5), y0 + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), 0.090 + 0.172 * r), "h": Vector3(0.250, 0.150, 0.092), "x": Vector3(0, 1, 0), "c": SAND if h > 0.45 else SAND2, "r": r, "bev": 0.06})
		if wings and r < 4:
			for e: float in [0.0, 1.0]:
				for j in (2 if r < 2 else 1):
					o.append({"p": Vector3(x + 0.34 + 0.51 * j - 0.12 * (r % 2), lerpf(y0 - 0.02, y1 + 0.02, e), 0.090 + 0.172 * r), "h": Vector3(0.250, 0.150, 0.092), "x": Vector3(1, 0, 0), "c": SAND2 if (j + r) % 2 == 0 else SAND, "r": r, "bev": 0.06})
	return o

## Masonry along y at x; top = Callable(y) -> height there: courses above it are missing.
static func bricks(x: float, y0: float, y1: float, top: Callable, th := 0.17) -> Array:
	var o: Array = []
	var lh := 0.20
	for r in 9:
		var y := y0 - (0.30 if r % 2 == 1 else 0.0)
		while y < y1 - 0.05:
			var a := maxf(y, y0)
			var b := minf(y + 0.60, y1)
			y += 0.60
			if b - a < 0.08 or lh * (r + 0.6) > float(top.call((a + b) * 0.5)):
				continue
			var h := hs(a, r)
			o.append({"p": Vector3(x + 0.012 * (h - 0.5), (a + b) * 0.5, lh * (r + 0.5)), "h": Vector3((b - a) * 0.5 - 0.004, th + 0.008 * h, lh * 0.5), "x": Vector3(0, 1, 0), "c": BRICK if h > 0.35 else BRICK2, "r": r, "bev": 0.018})
	return o

## blasts [{t, p, size}]: what is near flies, what loses its support drops. keep = Callable(point) -> true where nothing may come to rest.
static func burst_apart(bs: Array, blasts: Array, keep := Callable()) -> void:
	for i in bs.size():
		var b: Dictionary = bs[i]
		for q: Dictionary in blasts:
			var d := (b.p as Vector3) - (q.p as Vector3)
			var l := d.length()
			var rad: float = 1.55 * float(q.get("size", 1.0))
			if l < rad and (not b.has("t") or float(b.t) > float(q.t)):
				var f := 1.0 - l / rad
				b["t"] = float(q.t) + 0.01
				b["v"] = (d * Vector3(1, 1, 0)).normalized() * (1.0 + 5.0 * f * hs(i, 1.0) + 1.6 * f) + Vector3(hs(i, 2.0) - 0.35, hs(i, 3.0) - 0.5, 0) * 2.2 + Z * (1.2 + 5.2 * f * (0.45 + 0.55 * hs(i, 4.0)))
	for n in 9:
		for i in bs.size():
			var b: Dictionary = bs[i]
			if int(b.r) == 0 or b.has("t"):
				continue
			var held := 0
			var late := 0.0
			for c: Dictionary in bs:
				if int(c.r) == int(b.r) - 1 and absf((c.p as Vector3).y - (b.p as Vector3).y) < 0.40 and absf((c.p as Vector3).x - (b.p as Vector3).x) < 0.42:
					if c.has("t"):
						late = maxf(late, c.t)
					else:
						held += 1
			if late > 0.0 and held < 2:
				b["t"] = late + 0.03 + 0.05 * hs(i, 5.0)
				b["v"] = Vector3(1.1 * (hs(i, 6.0) - 0.4), 1.3 * (hs(i, 7.0) - 0.5), 0.25)
	for i in bs.size():
		var b: Dictionary = bs[i]
		if b.has("t"):
			for n in 30:
				var e: Vector3 = _fly(b, float(b.t) + 6.0, i)[0]
				if keep.is_valid() and keep.call(e):
					b["v"] = (b.v as Vector3).rotated(Z, 0.35 * (n + 1) * (1.0 if n % 2 == 0 else -1.0)) * Vector3(1.05, 1.05, 1.0)
				else:
					break

static func _fly(b: Dictionary, t: float, i: int) -> Array:
	return R.bounce(b.p, b.v, t - float(b.t), float((b.h as Vector3).z), 0.42, 0.22, hs(i, 8.0) * 6.0, 9.0)

## Copies parts and shifts them by o: for things that stand still, built once.
static func put(S: Array, parts_: Array, o: Vector3) -> void:
	var X := Transform3D(Basis.IDENTITY, o)
	for p in parts_:
		var fs: Array = []
		for f in p.f:
			fs.append({"w": X * (f.w as PackedVector3Array), "n": f.n, "c": (f.c as Vector3) + o, "rp": f.rp, "team": f.team, "t": f.t, "dt": f.dt, "edge": f.edge, "glass": f.glass})
		var ds: Array = []
		for d in p.dec:
			var q: Dictionary = d.duplicate()
			for k in ["a", "b"]:
				if q.has(k):
					q[k] = (q[k] as Vector3) + o
			if q.has("w"):
				q.w = X * (q.w as PackedVector3Array)
			ds.append(q)
		S.append({"layer": p.layer, "bias": p.bias, "f": fs, "dec": ds, "sum": (p.sum as Vector3) + o * float(p.n), "n": p.n})

static var _still := {}
static func still(S: Array, key: String, o: Vector3, make_: Callable) -> void:
	if not _still.has(key):
		var P: Array = []
		make_.call(P)
		_still[key] = P
	put(S, _still[key], o)

static func draw_wall(S: Array, T: Dictionary, nm: String, bs: Array, t: float, o: Vector3) -> void:
	var rest: Array = []
	var go: Array = []
	var n := 0
	for i in bs.size():
		var b: Dictionary = bs[i]
		if b.has("t") and t > float(b.t) and t < float(b.t) + 3.0:
			go.append(i)
		else:
			rest.append(i)
			n += i * i + 1 + (977 * i if b.has("t") and t >= float(b.t) + 3.0 else 0)
	still(S, "%s/%d/%d" % [nm, rest.size(), n], o, func(P: Array) -> void: draw_bags(P, T, bs, t, rest))
	var first := S.size()
	draw_bags(S, T, bs, t, go)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o))

static func draw_bags(S: Array, T: Dictionary, bs: Array, t: float, which: Array) -> void:
	for i: int in which:
		var b: Dictionary = bs[i]
		var p: Vector3 = b.p
		var x: Vector3 = b.x
		var up := Z
		if b.has("t") and t > float(b.t):
			var f := _fly(b, t, i)
			p = f[0]
			x = (b.x as Vector3).slerp(f[1], R.ss(0.0, 0.12, t - float(b.t))) if (b.x as Vector3).dot(f[1]) > -0.95 else f[1]
			x = x.normalized()
			if p.z < float((b.h as Vector3).z) + 0.011:
				x = (x * Vector3(1, 1, 0)).normalized()
			if absf(x.z) > 0.92:
				up = Vector3(1, 0, 0)
		M.box(M.part(S, 0), B.fx(T, p, x, up), Vector3.ZERO, b.h, b.c, Vector3.ONE * float(b.bev))

## Burnt ground under a hit.
static func scorch(S: Array, p: Vector3, d: float, r: float) -> void:
	if d < 0.03:
		return
	var pt := M.part(S, 0)
	pt["bias"] = -50.0
	for e in 3:
		var w := PackedVector3Array()
		for i in 14:
			var a := TAU * i / 14.0
			var q := r * (1.0 - 0.26 * e) * (0.74 + 0.5 * hs(i + p.y * 3.0, e + p.x)) * minf(1.0, 0.5 + d * 6.0)
			w.append(Vector3(p.x + cos(a) * q, p.y + sin(a) * q, 0.004 + 0.002 * e))
		pt.dec.append({"k": "poly", "w": w, "col": Color(0.13, 0.11, 0.08, 0.16), "team": false, "n": Vector3.ZERO})

## Heavy machine gun, frame = like a rifle: butt at the origin, bore forward. legs: where it stands, or it lies there without a stand.
static func hmg(S: Array, F: Dictionary) -> void:
	var pt := M.part(S, 5)
	B.bx(pt, F, 0.00, 0.10, -0.030, 0.030, -0.070, 0.045, V.GU, 0.006)
	B.bx(pt, F, 0.10, 0.56, -0.045, 0.045, -0.060, 0.060, V.GU, 0.008)
	B.bx(pt, F, 0.14, 0.52, -0.036, 0.036, 0.060, 0.082, V.CR, 0.005)
	B.bx(pt, F, 0.24, 0.42, -0.200, -0.050, -0.170, 0.010, V.CR, 0.010)      # belt box
	B.bx(pt, F, 0.12, 0.18, -0.014, 0.014, -0.150, -0.060, V.GU, 0.004)
	B.rod(pt, F, Vector3(0.56, 0, 0.010), Vector3(0.92, 0, 0.010), 0.034, V.GU, 10)
	B.rod(pt, F, Vector3(0.92, 0, 0.010), Vector3(1.24, 0, 0.010), 0.018, V.GU, 8)
	B.rod(pt, F, Vector3(1.24, 0, 0.010), Vector3(1.34, 0, 0.010), 0.030, V.GU, 8)

static func tripod(S: Array, T: Dictionary, top: Vector3, yaw: float) -> void:
	var pt := M.part(S, 1)
	for a: float in [0.0, 2.35, -2.35]:
		var f := Vector3(cos(yaw + a), sin(yaw + a), 0) * (0.55 if a == 0.0 else 0.42)
		B.rod(pt, T, top, Vector3(top.x + f.x, top.y + f.y, 0.02), 0.022, V.GU, 6)

# ================================================================ enemies
static var _off := {}
## Kneeling behind cover: u = 0 ducked .. 1 up and aiming along yaw (world).
static func kneel(u: float, at: Vector2, yaw: float, k := 0.0, pit := 0.0) -> Dictionary:
	if _off.is_empty():      # where the butt sits from the head when he aims
		var a := V.aim()
		_off["v"] = (a.rp as Vector3) - (B.bp(V.frames(a).head, Vector3.ZERO) as Vector3)
	var e := R.ss(0.0, 1.0, u)
	var d := V.full({"pel": Vector3(-0.02, 0, lerpf(0.42, 0.52, e)), "pyaw": 0.30, "ppitch": lerpf(-0.35, -0.05, e), "cyaw": lerpf(0.15, 0.40, e) + 0.01 * k, "cpitch": lerpf(-1.05, -0.20, e) + 0.03 * k,
		"hyaw": 0.03, "hpitch": lerpf(-0.75, -0.08, e), "hroll": 0.16 * e, "hoff": Vector3(0.03, 0.03, -0.03) * e,
		"fl": Vector3(0.36, -0.13, 0), "fr": Vector3(-0.38, 0.12, 0.045), "flyaw": -0.06, "fryaw": 0.25, "frpitch": -1.05, "kl": Vector3(1, -0.15, 0.6), "kr": Vector3(0.6, 0.10, -0.8),
		"polel": Vector3(0.1, -0.4, -1), "poler": Vector3(-0.35, 0.7, -0.8)})
	d.rd = R._dir(Vector3(0.45, -0.55, 0.70), Vector3(cos(pit), 0, sin(pit)), e)
	d.ru = R._dir(Vector3(-0.75, 0.1, 0.6), Z, e)
	var f := V.frames(d)
	var A: Vector3 = (B.bp(f.head, Vector3.ZERO) as Vector3) + (_off.v as Vector3) - (d.rd as Vector3) * 0.02 * k
	d.rp = (B.bp(f.chest, Vector3(0.16, 0.08, 0.10)) as Vector3).lerp(A, e)
	d["root"] = V.place(yaw, Vector3(at.x, at.y, 0))
	return d

## A soldier: f = {at, face (yaw), up [t, seconds] or missing = up from the start, b [[t, rounds, Vector3 target], ...], duck [[from, to]], end, vel (for the ragdoll)}
static func foe_up(f: Dictionary, t: float) -> Dictionary:
	var u := 1.0
	if f.has("up"):
		u = R.ss(float(f.up), float(f.up) + 0.45, t)
	for q: Array in f.get("duck", []):
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.32, q[1], t)))
	var yaw: float = f.get("face", PI)
	var pit := 0.0
	var k := 0.0
	for b: Array in f.get("b", []):
		var a := (b[2] as Vector3) - Vector3(f.at.x, f.at.y, 1.12)
		var w := R.ss(float(b[0]) - 0.40, float(b[0]) - 0.06, t)
		yaw = lerpf(yaw, yaw + wrapf(atan2(a.y, a.x) - yaw, -PI, PI), w)
		pit = lerpf(pit, atan2(a.z, Vector2(a.x, a.y).length()), w)
		for j in int(b[1]):
			var d := t - float(b[0]) - float(f.get("gap", 0.10)) * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	var p := kneel(u, f.at, yaw, k, pit * R.ss(0.3, 1.0, u))
	if f.has("hmg"):
		p["rifle"] = false
	p["cyaw"] = float(p.cyaw) + 0.01 * sin(t * 2.3 + f.at.y * 3.0)
	p["hyaw"] = float(p.hyaw) + (1.0 - u) * 0.35 * sin(t * 1.9 + f.at.y * 5.0)
	return p

static func fall(f: Dictionary, secs := 2.4) -> void:      # fills f.fall and f.gun
	var p := foe_up(f, f.end)
	var v: Vector3 = f.vel
	f["fall"] = V.ragdoll(p, {"all": v * float(f.get("whole", 0.35)), "chest": v * 0.8, "sh_l": v * float(f.get("twist", 0.8)), "neck": v * 0.7, "crown": v * 0.45}, secs, {"tone": 0.4, "fade": 0.2})
	f["gun"] = V.toss(V.gun_x(p), v * 0.45 + Vector3(0, 0, 0.9), Vector3(1.5, 3.0 - fposmod(f.at.y, 3.0), 1.0), 2.4)

static func draw_foe(S: Array, T: Dictionary, nm: String, f: Dictionary, t: float, o: Vector3) -> void:
	if t > float(f.end) + 2.4:
		still(S, nm, o, func(P: Array) -> void: V.build(P, T, foe(f, t)))
		return
	var p := foe(f, t)
	p["root"] = Transform3D(Basis.IDENTITY, o) * (p.get("root", Transform3D.IDENTITY) as Transform3D)
	V.build(S, T, p)

static func foe(f: Dictionary, t: float) -> Dictionary:
	var d := t - float(f.end)
	if d < 0.0:
		return foe_up(f, t)
	var p := V.at(f.fall, d)
	V.put_gun(p, V.at_x(f.gun, d))
	if f.has("hmg"):
		p["rifle"] = false
	return p

static func foe_shots(S: Array, T: Dictionary, t: float, f: Dictionary, seed: int) -> void:
	var pt := M.part(S, 8)
	var gap: float = f.get("gap", 0.10)
	var big := 1.7 if f.has("hmg") else 1.0
	for b: Array in f.get("b", []):
		for j in int(b[1]):
			var t0 := float(b[0]) + gap * j
			var d := t - t0
			if d < 0.0 or d > 0.8 or t0 > float(f.end):
				continue
			var X := V.gun_x(foe_up(f, t0))
			var p := X * Vector3(1.36 if f.has("hmg") else 0.86, 0, 0)
			var at: Vector3 = b[2]
			var e := at + Vector3(0, 0.55 * sin(j * 2.3 + seed), 0.18 * sin(j * 4.1 + seed * 2.0)) * (1.0 if at.z < 3.0 else 2.0)
			var x := (e - p).normalized()
			var L := p.distance_to(e) + (60.0 if at.z > 3.0 else 0.0)
			if d < 0.045:      # flash: a short star, no ball
				var sd := x.cross(Z).normalized()
				for q: Array in [[x, 0.62], [sd + x * 0.4, 0.27], [x * 0.4 - sd, 0.27], [Z + x * 0.4, 0.24]]:
					var e2: Vector3 = (q[0] as Vector3).normalized() * float(q[1]) * big
					FX.tubes(pt, [p, p + e2 * 0.4, p + e2], [0.025 * big, 0.065 * big, 0.006], [Color(1.0, 0.95, 0.78, 0.38), Color(1.0, 0.80, 0.42, 0.34), Color(1.0, 0.52, 0.18, 0.14)], 6)
			var a := VT * 1.15 * d
			if a < L:
				var q0 := p + x * a
				var q1 := p + x * minf(L, a + 1.7 * big)
				M.cyl(pt, T, (q0 + q1) * 0.5, x, 0.012 * big, q0.distance_to(q1) * 0.5, 4, R.flat(Color8(214, 240, 120)), {"edge": false})
			if at.z < 3.0:
				soft(pt, e, d - L / (VT * 1.15), 0.20 * sqrt(big), Vector3(-0.25, 0, 0.25), 0.5, 0.17)
				if j % 2 == 0:
					chips(pt, T, e, d - L / (VT * 1.15), j + seed * 7)

static func chips(pt: Dictionary, T: Dictionary, p: Vector3, d: float, seed: int) -> void:      # stone splinters off a wall
	if d < 0.0 or d > 0.5:
		return
	for i in 3:
		var v := Vector3(0.6 - 2.2 * hs(seed, i), 2.6 * (hs(i, seed) - 0.5), 1.0 + 2.0 * hs(seed + i, 3.0))
		var q := p + v * d - Z * 4.9 * d * d
		if q.z > 0.0:
			M.dline(pt, T, q, q + v * 0.02, Color8(70, 66, 60))

static func soft(pt: Dictionary, c: Vector3, d: float, size: float, dir: Vector3, life: float, al := 0.16) -> void:      # thin dust that never clumps
	if d < 0.0 or d > life:
		return
	var g := d / life
	for j in 4:
		var a := j * 2.399 + c.x * 9.0 + c.y * 5.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.3 + 0.7 * sqrt(g)) * (0.5 + 0.18 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.15 + 0.6 * g) * (0.4 + 0.25 * j))
		R.puff(pt, c + o, size * (0.26 + 0.42 * sqrt(g)), Color(0.64, 0.61, 0.52, al * (1.0 - g)))


# The renderer drops the team colour of a pixel as soon as any smoke lies over it (the panel jumps from blue to grey). Ship panels are therefore
# drawn as ordinary faces whose colour comes out as the same blue, so smoke covers them like the rest of the hull.
static var _blue: Array = [Color(0.232, 0.367, 0.517), Color(0.260, 0.412, 0.580), Color(0.288, 0.456, 0.642), Color(0.310, 0.490, 0.690), Color(0.330, 0.521, 0.733), Color(0.341, 0.539, 0.759)]
static func panels(S: Array, first: int) -> void:
	for i in range(first, S.size()):
		for f in S[i].f:
			if f.team:
				f.team = false
				f.rp = _blue
