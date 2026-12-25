extends RefCounted
## Actors for the big raid clips (ship_raid, ship_rooftop, ship_sabotage, ship_fob): robots and men written as short scripts, on any height, riding in a ship.
##   c = unit({"at": Vector2, "h": yaw, "t": start, "hz": height, "do": [...]})     u = pose(c, t)      steps of a script, one after the other on its own clock (c.end = the clock at the end):
##     ["run", [pts], {v 4.2, hf | to, kn, lo}]    rifle down, runs; hf = heading at the end, to = Vector2 it looks at then, kn 1 = ends on a knee, lo = keeps the rifle low
##     ["walk", [pts], {v 1.9, hf | to, hd, kn, fire [[seconds after the start, rounds, Vector3], ..]}]     rifle up, head in the gun; hd = heading it keeps (sideways, backward)
##     ["jump", Vector2, z0, z1, {hop 0.3, hz, hf, kn}]    down (or over) from height z0 to z1 at Vector2, knees take it; hz = the heights from then on
##     ["face", yaw]  ["till", t]  ["wait", s]  ["fire", rounds, Vector3, lead 0.24]
##     run/walk option hz [[nr of a point, Callable], ..]: other heights from that point on (stairs, floors)
##   hz = Callable(Vector2, foot: bool) -> height under it.   on_ship(X, ramp, else hz) = floor, ramp and door of a ship standing at X
##   ride = {"X": Callable(t) -> Transform3D, "X0": where it stands, "till": t, "from": t}: moves with the ship before till / after from
##   f = man({"at", "h", "t", "z", "look", "do": [...], "end": t, "vel": Vector3})  same steps for a soldier (plus ["aim", Vector3] and ["pose", Dictionary]); fpose(f, t);  draw_man(D, f, t)
const R = preload("rig.gd")
const B = preload("blackline_model.gd")
const K = preload("gunship_kit.gd")
const Q = preload("clips/squad_patrol.gd")
const V = preload("victims.gd")
const FX = preload("ship_fx.gd")
const SD = preload("dropship2.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const XH := -8.96
const XE := -11.788

static func ss(a: float, b: float, x: float) -> float: return R.ss(a, b, x)
static func dir() -> String: return ((new() as RefCounted).get_script() as Script).resource_path.replace("\\", "/").get_base_dir()
## A second copy of a kit that keeps its state in static variables.
static func copy(name: String) -> GDScript:
	var s := GDScript.new()
	s.source_code = FileAccess.get_file_as_string(dir() + "/" + name).replace('preload("res://', 'PRE_RES').replace('preload("', 'preload("' + dir() + "/").replace('PRE_RES', 'preload("res://')
	s.reload()
	return s

# ================================================================ heights
static func flat(z: float) -> Callable: return func(_p: Vector2, _f: bool) -> float: return z
static func deckz(x: float, ramp: float, foot: bool) -> float:
	var out := SD.HB + 0.03 + tan(SD.door_ang(1.0, ramp)) * (XH - x)
	return (SD.FLOOR if x > XH + 0.02 else out) if foot else lerpf(SD.FLOOR, SD.HB + 0.03 + tan(SD.door_ang(1.0, ramp)) * maxf(0.0, XH - x), ss(XH + 0.42, XH - 0.34, x))
static func on_ship(X: Transform3D, ramp: float, other: Callable) -> Callable:
	var I := X.affine_inverse()
	return func(p: Vector2, foot: bool) -> float:
		var q := I * Vector3(p.x, p.y, X.origin.z)
		var g: float = other.call(p, foot)
		if absf(q.y) > 2.0 or q.x > 4.0:
			return g
		var z := X.origin.z + deckz(q.x, ramp, foot)
		if ramp > 0.5:
			return (maxf(z, g) if q.x > -16.4 else g) if foot else lerpf(maxf(z, g), g, ss(-16.0, -16.9, q.x))
		return (z if q.x > XE else g) if foot else lerpf(z, g, ss(XE + 0.30, XE - 0.42, q.x))

# ================================================================ robots
static func unit(q: Dictionary) -> Dictionary:
	var t: float = q.get("t", 0.0)
	var at: Vector2 = q.at
	var h: float = q.get("h", 0.0)
	var mv: Array = []
	var fire: Array = []
	var rel: Array = []
	var air: Array = []
	var lv: Array = []
	var kn: float = q.get("k0", 0.0)
	for s: Array in q.do:
		match s[0]:
			"jump":
				var o: Dictionary = s[4] if s.size() > 4 else {}
				var hop: float = o.get("hop", 0.3)
				var vz := sqrt(2.0 * 9.81 * hop)
				var tf := (vz + sqrt(vz * vz + 2.0 * 9.81 * maxf(0.0, float(s[2]) - float(s[3])))) / 9.81
				var hd: float = o.get("hf", h)
				var a := t + 0.16
				mv.append([t, a + tf + 0.12, [s[1]], o.get("kn", 0.0), {"n": 2, "hd": h + wrapf(hd - h, -PI, PI), "lo": 1, "ra": 0.14, "rb": 0.16}])
				air.append([a, a + tf, float(s[2]), float(s[3]), vz])
				if o.has("hz"):
					lv.append([a + tf * 0.5, o.hz])
				kn = o.get("kn", 0.0)
				at = s[1]
				h = hd
				t = a + tf + 0.30
			"till": t = maxf(t, float(s[1]))
			"wait": t += float(s[1])
			"fire":
				var a: float = t + (float(s[3]) if s.size() > 3 else 0.24)
				fire.append([a, s[1], s[2]])
				t = a + 0.08 * int(s[1]) + 0.10
			"face":
				var d := Vector2.from_angle(h) * 0.04
				mv.append([t, t + 0.46, [at + d], s[2] if s.size() > 2 else kn, {"n": 2, "wr": 1, "hd": h + wrapf(float(s[1]) - h, -PI, PI), "ra": 0.1, "rb": 0.1}])
				rel.append([t - 0.05, t + 0.40])
				at += d
				h = float(s[1])
				kn = s[2] if s.size() > 2 else kn
				t += 0.50
			"run", "walk":
				var o: Dictionary = s[2] if s.size() > 2 else {}
				var up: bool = s[0] == "walk"
				var v: float = o.get("v", 1.9 if up else 4.2)
				var L := 0.0
				var p := at
				for x: Vector2 in s[1]:
					L += p.distance_to(x)
					p = x
				var ra := minf(0.45, 0.4 * L / v)
				var dur: float = o.get("dur", L / v + ra)
				var e: Vector2 = s[1][-1]
				var hd: float = (e - (s[1][-2] if s[1].size() > 1 else at)).angle()
				if o.has("to"):
					hd = ((o.to as Vector2) - e).angle()
				if o.has("hf"):
					hd = o.hf
				var x := {"hf": hd, "ra": ra, "rb": ra}
				if o.has("n"):
					x["n"] = o.n
				if up:
					x["wr"] = 1
				if o.has("lo"):
					x["lo"] = 1
				if o.has("hd"):
					x["hd"] = h + wrapf(float(o.hd) - h, -PI, PI)
					hd = o.hd
				mv.append([t, t + dur, s[1], o.get("kn", 0.0), x])
				if up and not o.has("keep"):
					rel.append([t - 0.05, t + 0.30])
				for f: Array in o.get("fire", []):
					fire.append([t + float(f[0]), f[1], f[2]])
				for q2: Array in o.get("hz", []):      # [nr of the point, heights from there on]
					lv.append([t + ra * 0.5 + plen(at, (s[1] as Array).slice(0, int(q2[0]) + 1)) / v, q2[1]])
				kn = o.get("kn", 0.0)
				at = e
				h = hd
				t += dur
	var c := q.duplicate()
	c.erase("do")
	c.merge({"o": q.get("o", 0.0), "h0": q.get("h", 0.0), "k0": q.get("k0", 0.0), "w0": q.get("w0", true), "mv": mv, "fire": fire, "rel": rel, "lo0": [[0.0, 1.0]]}, true)
	c.erase("h")
	c["air"] = air
	c["lv"] = lv
	c = K.make(c)
	c["end"] = t
	c["last"] = [at, h]
	for n in 3:
		lay(c)
	return c

static func lay(c: Dictionary) -> void:
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(pose(c, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	K.aimkeys(c)

static func pose(c: Dictionary, t: float) -> Dictionary:
	var p := K.rob(c, t)
	var g: Transform3D = p.root
	if c.has("hz"):
		var hz := _hz(c, t)
		var P := Q.pos(c, t)
		var zr: float = hz.call(P, false)
		var fz := {"l": _foot(c, "l", t, hz), "r": _foot(c, "r", t, hz)}
		for w: Array in c.get("air", []):
			var u := t - float(w[0])
			var T: float = float(w[1]) - float(w[0])
			if u > 0.0 and u < T:
				zr = float(w[2]) + float(w[4]) * u - 4.905 * u * u
				var q := sin(PI * clampf(u / T, 0.0, 1.0))
				fz = {"l": zr + 0.24 * q, "r": zr + 0.12 * q}      # knees come up, then reach for the ground
			if u > -0.16 and u < 0.0:      # loads the legs
				p.pel = (p.pel as Vector3) - Z * 0.10 * ss(-0.16, -0.03, u)
			if u >= T - 0.02 and u < T + 0.9:      # and takes the landing in the knees
				var d := u - T + 0.02
				var k := minf(0.30, 0.055 * sqrt(maxf(0.0, 19.6 * (float(w[2]) - float(w[3])))))
				p.pel = (p.pel as Vector3) - Z * k * ss(0.0, 0.10, d) * exp(-3.8 * maxf(0.0, d - 0.10))
				p["cpitch"] = float(p.cpitch) - 0.5 * k * ss(0.0, 0.12, d) * exp(-4.0 * maxf(0.0, d - 0.12))
		for k: String in ["l", "r"]:
			p["f" + k] = (p["f" + k] as Vector3) + Z * (float(fz[k]) - zr)
		g.origin.z += zr
		p["root"] = g
		p.erase("pins")
		Q.legs(p)
	if c.has("ride"):
		var r: Dictionary = c.ride
		var w := maxf(1.0 - ss(float(r.till) - 0.4, r.till, t) if r.has("till") else 0.0, ss(r.from, float(r.from) + 0.4, t) if r.has("from") else 0.0)
		if w > 0.0:
			var x := (r.X.call(t) as Transform3D) * (r.X0 as Transform3D).affine_inverse() * g
			p["root"] = x if w >= 1.0 else g.interpolate_with(x, w)
			p.erase("pins")
	if c.has("mod"):
		p = c.mod.call(p, t)
	return p

static func _hz(c: Dictionary, t: float) -> Callable:
	var h: Callable = c.hz
	for q: Array in c.get("lv", []):
		if t >= float(q[0]):
			h = q[1]
	return h
static func _foot(c: Dictionary, k: String, t: float, hz: Callable) -> float:
	var P: Array = c.pl[k]
	var h := func(q: Dictionary) -> float: return hz.call(Vector2(q.s.x, q.s.y), true)
	for i in P.size():
		var q: Dictionary = P[i]
		if t <= float(q.u):
			if t >= float(q.d) or i == 0:
				return h.call(q)
			var a: float = h.call(P[i - 1])
			var b: float = h.call(q)
			var s := (t - float(P[i - 1].u)) / (float(q.d) - float(P[i - 1].u))
			return lerpf(a, b, ss(0.0, 0.62, s) if b > a else ss(0.38, 1.0, s))
	return h.call(P[-1])

## Heights its shadow can fall on.
static func planes(z: float) -> Array: return [0.0] if z < 0.3 else [snappedf(z, 0.01)]
static func draw(D, c: Dictionary, t: float, o := {}) -> Dictionary:
	var p := pose(c, t)
	D.robot(p, c.planes.call(t) if c.has("planes") else planes((p.root as Transform3D).origin.z), o)
	return p

static func rounds(acts: Array) -> Array:
	var o: Array = []
	for i in acts.size():
		var c: Dictionary = acts[i]
		for j in c.shots.size():
			var m: Dictionary = R.rifle_muzzle(pose(c, c.shots[j]))
			o.append({"t": c.shots[j], "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": ((c.mark[j] as Vector3) - (m.p as Vector3)).length(), "tr": (c.tr as Array).has(j), "j": j})
	return o

## One file through one point: rows [earliest start, metres to the point] -> start times: nearest goes first, nobody starts before the one ahead has left or comes closer than gap seconds behind it.
static func queue(rows: Array, v: float, gap: float, floor_t := -1e9, lead := 0.34) -> Array:
	var ix := range(rows.size())
	ix.sort_custom(func(a, b): return float(rows[a][1]) < float(rows[b][1]))
	var o := []
	o.resize(rows.size())
	var arr := floor_t - gap
	var go := -1e9
	for j: int in ix:
		var d := float(rows[j][1]) / v
		arr = maxf(maxf(arr + gap, go + lead + d), float(rows[j][0]) + d)
		go = arr - d
		o[j] = go
	return o
## When to start so that he passes the end of pts at time arr (run at v).
static func gotime(at: Vector2, pts: Array, v: float, arr: float) -> float:
	var L := plen(at, pts)
	return arr - L / v - minf(0.225, 0.2 * L / v)
static func plen(a: Vector2, pts: Array) -> float:
	var L := 0.0
	for p: Vector2 in pts:
		L += a.distance_to(p)
		a = p
	return L

# ================================================================ men
static func gait(d: float, r: float, sd: float) -> Dictionary:      # d = metres covered, r 0 walk .. 1 run
	var cyc := lerpf(1.46, 2.70, r)
	var DU := lerpf(0.60, 0.32, r)
	var ph := fposmod(d / cyc + sd, 1.0)
	var bob := cos(2.0 * TAU * (ph - 0.05))
	var p := V.full({})
	var f0 := lerpf(0.42, 0.36, r)
	p.pel = Vector3(0.02 * r, 0.0, lerpf(0.900, 0.855, r) - lerpf(0.012, 0.030, r) * bob)
	p.pyaw = lerpf(0.09, 0.16, r) * cos(TAU * ph)
	p.ppitch = -0.20 * r - 0.02
	p.cyaw = -lerpf(0.08, 0.14, r) * cos(TAU * ph) + 0.08
	p.cpitch = lerpf(-0.07, -0.34, r) + 0.02 * bob * r
	p.hpitch = -0.04
	for k: String in ["l", "r"]:
		var q := fposmod(ph + (0.0 if k == "l" else 0.5), 1.0)
		var x: float
		var z := 0.0
		var a := 0.0
		var up := lerpf(0.10, 0.12, r)
		if q < DU:
			var u := q / DU
			x = lerpf(f0, f0 - cyc * DU, u)
			a = lerpf(0.26, 0.18, r) * (1.0 - ss(0.0, 0.2, u)) - lerpf(0.62, 0.75, r) * ss(0.55, 1.0, u)
			z = up * ss(0.55, 1.0, u)
		else:
			var u := (q - DU) / (1.0 - DU)
			x = lerpf(f0 - cyc * DU, f0, ss(0.0, 1.0, u)) - 0.12 * r * sin(PI * u) * (1.0 - u)
			z = lerpf(up, 0.0, u) + lerpf(0.06, 0.34, r) * pow(sin(PI * pow(u, 0.85)), 1.3)
			a = lerpf(lerpf(-0.62, -0.75, r), lerpf(0.26, 0.18, r), ss(0.25, 0.95, u))
		p["f" + k] = Vector3(x, -0.095 if k == "l" else 0.095, z)
		p["f" + k + "pitch"] = a
	if r > 0.3:
		p.rp = Vector3(0.150, 0.140, 1.20 - 0.015 * bob)
		p.rd = Vector3(0.62, -0.62, -0.30)
		p.ru = Vector3(0.35, -0.25, 0.9)
	return p

static func man(q: Dictionary) -> Dictionary:
	var f := q.duplicate()
	var t: float = q.get("t", 0.0)
	var at: Vector2 = q.at
	var h: float = q.get("h", 0.0)
	var go: Array = []
	var hk: Array = [[t, h]]
	var aw: Array = [[t, float(q.get("a0", 0.0))]]
	var pk: Array = [[t, 0.0]]
	var b: Array = []
	for s: Array in q.get("do", []):
		match s[0]:
			"till": t = maxf(t, float(s[1]))
			"wait": t += float(s[1])
			"face":
				hk.append_array([[t, h], [t + 0.40, h + wrapf(float(s[1]) - h, -PI, PI)]])
				h = hk[-1][1]
				t += 0.40
			"aim", "fire":
				var g: Vector3 = s[1] if s[0] == "aim" else s[2]
				var y := h + wrapf((Vector2(g.x, g.y) - at).angle() - h, -PI, PI)
				var turn := clampf(absf(y - h) * 0.22, 0.16 if float(aw[-1][1]) > 0.5 else 0.42, 0.65)
				hk.append_array([[t, h], [t + turn, y]])
				if float(aw[-1][1]) < 0.5:
					aw.append_array([[t, 0.0], [t + turn, 1.0]])
				h = y
				t += turn
				if s[0] == "fire":
					b.append([t + 0.05, s[1], g])
					t += 0.05 + 0.10 * int(s[1]) + 0.12
			"run", "walk":
				var o: Dictionary = s[2] if s.size() > 2 else {}
				var v: float = o.get("v", 1.25 if s[0] == "walk" else 4.0)
				var P: Array = [at] + (s[1] as Array)
				var L := 0.0
				for i in P.size() - 1:
					L += (P[i] as Vector2).distance_to(P[i + 1])
				var ra := minf(0.35, 0.4 * L / v)
				var e := t + L / v + ra
				go.append({"a": t, "b": e, "P": P, "L": L, "v": v, "ra": ra, "r": clampf((v - 1.4) / 2.0, 0.0, 1.0)})
				if float(aw[-1][1]) > 0.5:
					aw.append_array([[t - 0.05, 1.0], [t + 0.25, 0.0]])
				hk.append([t - 0.10, h])
				var d := 0.0
				for i in P.size() - 1:
					var y := h + wrapf(((P[i + 1] as Vector2) - (P[i] as Vector2)).angle() - h, -PI, PI)
					hk.append([t + ra * 0.5 + d / v + 0.18, y])
					d += (P[i] as Vector2).distance_to(P[i + 1])
					hk.append([maxf(t + ra * 0.5 + d / v - 0.12, float(hk[-1][0]) + 0.01), y])
					h = y
				at = P[-1]
				t = e
	f.merge({"go": go, "hk": hk, "aw": aw, "b": b, "clock": t, "sd": fposmod(float(q.at.x) * 0.37 + float(q.at.y) * 0.61, 1.0)}, true)
	return f

static func _li(ks: Array, t: float) -> float:
	if t <= float(ks[0][0]):
		return ks[0][1]
	for i in ks.size() - 1:
		if t < float(ks[i + 1][0]):
			return lerpf(ks[i][1], ks[i + 1][1], ss(ks[i][0], ks[i + 1][0], t))
	return ks[-1][1]

static func alive(f: Dictionary, t: float) -> Dictionary:
	var at: Vector2 = f.at
	var d := 0.0
	var v := 0.0
	var r := 0.0
	for g: Dictionary in f.go:
		if t < float(g.a):
			break
		var u := minf(t, g.b) - float(g.a)
		var D: float = float(g.b) - float(g.a)
		var ra: float = g.ra
		var s: float = float(g.v) * (u * u / (2.0 * ra) if u < ra else (u - ra * 0.5 if u < D - ra else D - ra - (D - u) * (D - u) / (2.0 * ra)))
		v = float(g.v) * minf(1.0, minf(u / ra, (D - u) / ra)) if t < float(g.b) else 0.0
		r = g.r
		var x := s
		for i in g.P.size() - 1:
			var l: float = (g.P[i] as Vector2).distance_to(g.P[i + 1])
			if x <= l or i == g.P.size() - 2:
				at = (g.P[i] as Vector2).lerp(g.P[i + 1], clampf(x / l, 0.0, 1.0))
				break
			x -= l
		d += s
	var a := _li(f.aw, t)
	var p := V.stand()
	p["cyaw"] = 0.05 * sin(t * 0.7 + float(f.sd) * 9.0)
	p["hyaw"] = 0.45 * sin(t * 0.53 + float(f.sd) * 20.0) * (1.0 - a)
	p["cpitch"] = -0.04 + 0.008 * sin(t * 1.9 + float(f.sd) * 7.0)
	if f.has("idle"):
		p = V.full(f.idle.call(t))
	if a > 0.0:
		var e := V.aim()
		var k := 0.0
		var pit := 0.0
		for b: Array in f.b:
			for j in int(b[1]):
				var x := t - float(b[0]) - 0.10 * j
				if x >= 0.0 and x < 0.4:
					k += exp(-x / 0.05)
			if t > float(b[0]) - 0.5:
				var g: Vector3 = b[2]
				pit = clampf(atan2(g.z - float(f.get("z", 0.0)) - 1.40, (Vector2(g.x, g.y) - at).length()), -0.6, 0.7)
		e.rp = (e.rp as Vector3) - Vector3(0.018, 0, 0) * k
		e.cpitch = float(e.cpitch) + 0.02 * k
		if pit != 0.0:
			e.rd = Vector3(cos(pit), 0, sin(pit))
			e.ru = Vector3(-sin(pit), 0, cos(pit))
			e.cpitch = float(e.cpitch) + pit * 0.5
		p = e if a >= 1.0 else V.full(R.mix(p, e, a))
	if v > 0.0:
		var w := clampf(v / 1.1, 0.0, 1.0)
		var g := gait(d, r, f.sd)
		if f.has("hands"):
			for k in ["rh", "lh", "rifle", "polel", "poler"]:
				if p.has(k):
					g[k] = p[k]
		p = g if w >= 1.0 else V.full(R.mix(p, g, w))
	p["root"] = V.place(_li(f.hk, t), Vector3(at.x, at.y, 0))
	if f.has("mod"):
		p = f.mod.call(p, t)
	return p

static func fpose(f: Dictionary, t: float) -> Dictionary:      # standing on z = 0: the caller lifts him by f.z
	var d := t - float(f.get("end", 1e9))
	if d < 0.0:
		return alive(f, t)
	if not f.has("fall"):
		var p := alive(f, f.end)
		var v: Vector3 = f.get("vel", Vector3(1.5, 0, 0.2))
		f["fall"] = V.ragdoll(p, {"all": v * 0.35, "chest": v * 0.8, "sh_l": v * 0.8, "neck": v * 0.7, "crown": v * 0.45}, 2.2, {"tone": 0.4, "fade": 0.2})
		f["gun"] = V.toss(V.gun_x(p), v * 0.4 + Z * 0.8, Vector3(1.5, 2.0 - float(f.sd) * 3.0, 1.0), 2.2) if p.get("rifle", true) else []
	var p := V.at(f.fall, d)
	if f.gun.is_empty():
		p["rifle"] = false
	else:
		V.put_gun(p, V.at_x(f.gun, d))
	return p

static func draw_man(D, f: Dictionary, t: float) -> void:
	if t < float(f.get("show", -1e9)) or t > float(f.get("hide", 1e9)):
		return
	var p := fpose(f, t)
	var z: float = f.get("z", 0.0)
	if z != 0.0:
		p["root"] = Transform3D(Basis.IDENTITY, Z * z) * (p.get("root", Transform3D.IDENTITY) as Transform3D)
	D.man(p, planes(z), f.get("look", ""))

const VT := 105.0
static func man_shots(S: Array, T: Dictionary, f: Dictionary, t: float) -> void:
	var pt := M.part(S, 8)
	for b: Array in f.b:
		for j in int(b[1]):
			var t0 := float(b[0]) + 0.10 * j
			var d := t - t0
			if d < 0.0 or d > 0.8 or t0 > float(f.get("end", 1e9)):
				continue
			var o := Z * float(f.get("z", 0.0))
			var p := V.gun_x(alive(f, t0)) * Vector3(0.86, 0, 0) + o
			var g: Vector3 = b[2]
			var sd := float(f.sd) * 40.0
			var e := g + Vector3(0.3 * sin(j * 3.1 + sd), 0.5 * sin(j * 2.3 + sd), 0.22 * sin(j * 4.1 + sd * 2.0))
			var x := (e - p).normalized()
			var L := p.distance_to(e)
			if d < 0.045:
				var s := x.cross(Z).normalized()
				for q: Array in [[x, 0.62], [s + x * 0.4, 0.27], [x * 0.4 - s, 0.27], [Z + x * 0.4, 0.24]]:
					var e2: Vector3 = (q[0] as Vector3).normalized() * float(q[1])
					FX.tubes(pt, [p, p + e2 * 0.4, p + e2], [0.025, 0.065, 0.006], [Color(1.0, 0.95, 0.78, 0.38), Color(1.0, 0.80, 0.42, 0.34), Color(1.0, 0.52, 0.18, 0.14)], 6)
				R.puff(pt, p + x * 0.1, 0.16, Color(1.0, 0.75, 0.40, 0.45))
			var a := VT * d
			if a < L:
				var q0 := p + x * a
				var q1 := p + x * minf(L, a + 1.8)
				M.cyl(pt, T, (q0 + q1) * 0.5, x, 0.014, maxf(0.02, q0.distance_to(q1) * 0.5), 4, R.flat(Color8(214, 240, 120)), {"edge": false})
			K.soft(pt, e, d - L / VT, 0.18, Vector3(0, 0, 0.2), 0.45, 0.16)

# ================================================================ air
## Smoke column that keeps rising: birth points, wind along w. dark 0.07 oil fire .. 0.35 dust. Seen from far away: few big soft balls.
static func column(S: Array, c: Vector3, t: float, h: float, r: float, seed: float, w := Vector3(3.2, 0.6, 0), dark := 0.10, n := 70, a := 0.115) -> void:
	var pt := M.part(S, 6)
	var life := 9.0
	for i in n:
		var u := fposmod(t / life + float(i) / n + seed * 0.37, 1.0)
		var k := floorf(t / life + float(i) / n + seed * 0.37)
		var x := FX.hs(i + k * 7.0, seed) - 0.5
		var y := FX.hs(seed + k, i) - 0.5
		var s := u * life
		var p := c + Vector3(x * r * (0.6 + 1.6 * u), y * r * (0.6 + 1.6 * u), h * (1.0 - pow(1.0 - u, 1.6))) + w * s * (0.25 + 0.75 * u)
		var v := maxf(0.158, dark * (0.85 + 0.5 * FX.hs(i, seed + 5.0)) + 0.07 + 0.09 * u)
		var al := a * ss(0.0, 0.05, u) * (1.0 - ss(0.30, 1.0, u))
		if al > 0.004:      # a big faint body and a lighter shoulder where the low sun catches it
			var q := r * (0.62 + 1.75 * pow(u, 0.7)) * (0.8 + 0.4 * FX.hs(i, seed + 8.0))
			FX.soft(pt, p, q, Color(v, v * 0.96, v * 0.92, al))
			if i % 2 == 0:
				FX.soft(pt, p + Vector3(-0.38, 0.1, 0.42) * q, q * 0.55, Color(v + 0.17, v + 0.13, v + 0.09, al * 0.7))
static func blaze(S: Array, c: Vector3, t: float, r: float, seed: float, k := 1.0) -> void:      # open fire at the foot of a column
	var pt := M.part(S, 7)
	for i in 14:
		var u := fposmod(t * (1.5 + 0.5 * FX.hs(i, seed)) + FX.hs(seed, i), 1.0)
		var a := TAU * FX.hs(i, seed + 2.0)
		var p := c + Vector3(cos(a), sin(a), 0) * r * 0.7 * FX.hs(i, seed + 3.0) * (1.0 - 0.6 * u) + Z * r * 2.0 * u
		R.puff(pt, p, r * 0.42 * (1.0 - 0.75 * u), Color(1.0, 0.72 - 0.45 * u, 0.26 - 0.2 * u, 0.42 * k * (1.0 - u)))

# ================================================================ hands of a man
static func hands_up(t := 0.0) -> Dictionary:
	var p := V.stand().merged({"rifle": false}, true)
	var w := 0.01 * sin(t * 5.0)
	p.merge({"rh": {"p": Vector3(0.24, 0.27, 1.60 + w), "x": Vector3(0.25, 0.12, 0.95), "z": Vector3(-0.95, 0, 0.25), "curl": 0.08}, "lh": {"p": Vector3(0.24, -0.27, 1.60 - w), "x": Vector3(0.25, -0.12, 0.95), "z": Vector3(-0.95, 0, 0.25), "curl": 0.08},
		"poler": Vector3(-0.1, 1.0, -0.6), "polel": Vector3(-0.1, -1.0, -0.6), "hpitch": -0.05}, true)
	return p
static func bound(_t := 0.0) -> Dictionary:      # wrists tied in the small of the back, bent forward a little
	var p := V.stand().merged({"rifle": false}, true)
	p.merge({"rh": {"p": Vector3(-0.21, 0.035, 0.98), "x": Vector3(0.05, -0.75, -0.65), "z": Vector3(-1, 0, 0), "curl": 0.5}, "lh": {"p": Vector3(-0.21, -0.035, 1.00), "x": Vector3(0.05, 0.75, -0.65), "z": Vector3(-1, 0, 0), "curl": 0.5},
		"poler": Vector3(-0.7, 1.0, 0.1), "polel": Vector3(-0.7, -1.0, 0.1), "cpitch": -0.20, "hpitch": -0.30}, true)
	return p
## A robot's left hand leaves the rifle and takes hold of a world point (w 0..1).
static func hold(p: Dictionary, world: Vector3, w: float) -> Dictionary:
	if w <= 0.0:
		return p
	var X: Transform3D = p.root
	var s: Vector3 = R.frames(p).shoulder_l
	var g := X.affine_inverse() * world
	var to := {"p": g, "x": (g - s).normalized(), "z": Vector3(0, 0, 1) - (g - s).normalized() * (g - s).normalized().z, "curl": 0.55}
	var m := R.mix_item(R.grip(p, "rifle", "l"), to, w)
	m.p = s + ((m.p as Vector3) - s).limit_length(0.590)
	p["lh"] = m
	return p

# ================================================================ the ship's weapons
## base(t) = ship state without turning guns. g = {"chin": [[t, rounds, from, to], ..], "rear_l": .., "rear_r": ..}; rest = {"chin": [[t, Vector2], ..]} idle looks; salvo = [[t, tube "belly_l"/"belly_r"/"roof", nr, target, size], ..]
static func arm(base: Callable, len: float, g: Dictionary, salvo := [], rest := {}) -> Dictionary:
	var A := {"base": base, "g": {}, "shots": [], "fly": []}
	for gun: String in ["chin", "rear_l", "rear_r"]:
		var rows: Array = (rest.get(gun, []) as Array) + K.walk_rows(g.get(gun, []), 0.1, 0.9)
		if rows.is_empty():
			rows = [[0.0, null]]
		rows.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
		A.g[gun] = K.swing(gun, rows, base, len)
	for gun: String in g:
		for s: Dictionary in K.walk(g[gun]):
			var m := FX.muzzle(armed(A, s.t), gun, 0)
			var p: Vector3 = m.p
			var x: Vector3 = m.x
			var hit: Vector3 = p + x * p.distance_to(s.at)
			if hit.z < 0.05 and x.z < 0.0:
				hit = p + x * ((p.z - 0.05) / -x.z)
			A.shots.append({"t": s.t, "m": m, "hit": hit})
	for q: Array in salvo:
		var m := FX.tube(base.call(q[0]), q[1], q[2])
		var opt := {"v0": 16.0, "acc": 95.0, "speed": 62.0, "bow": 0.34, "size": 1.0, "smoke": 0.5, "t0": q[0]}
		A.fly.append([q[0], m.p, m.x, q[3], opt, float(q[0]) + FX.missile_time(m.p, m.x, q[3], opt), q[4] if q.size() > 4 else 1.0])
	return A
static func armed(A: Dictionary, t: float) -> Dictionary:
	var st: Dictionary = A.base.call(t)
	var o := {}
	for k: String in A.g:
		o[k] = K.look(A.g[k], t)
	st["guns"] = o
	return st
static func draw_arms(S: Array, T: Dictionary, A: Dictionary, t: float) -> void:
	for q: Array in A.fly:
		var d := t - float(q[0])
		if d >= 0.0 and d < 4.0:
			FX.missile(S, T, d, q[1], q[2], q[3], q[4])
		FX.blast(S, T, q[3], t - float(q[5]), q[6])
	var sh: Array = A.shots
	if not sh.is_empty():
		FX.cannon(S, T, t, sh.map(func(s): return s.t), func(_t0, i): return sh[i].m, func(_t0, i): return sh[i].hit)

# ================================================================ doors
## Small door charge: flash, smoke pushed out along n, splinters. d = seconds since.
static func breach(S: Array, T: Dictionary, p: Vector3, n: Vector3, d: float, k := 1.0) -> void:
	if d < 0.0 or d > 3.0:
		return
	var pt := M.part(S, 8)
	if d < 0.09:
		R.puff(pt, p, 1.1 * k, Color(1.0, 0.86, 0.55, 0.85 * (1.0 - d / 0.09)))
		R.puff(pt, p, 2.1 * k, Color(1.0, 0.55, 0.22, 0.45 * (1.0 - d / 0.09)))
	for i in 26:
		var a := TAU * FX.hs(i, 1.0)
		var v := n * (1.2 + 3.4 * FX.hs(i, 2.0)) + (n.cross(Z) if absf(n.z) < 0.9 else Vector3(1, 0, 0)).normalized() * 1.6 * cos(a) + Z * (0.5 + 0.7 * sin(a))
		var g := 1.0 - exp(-3.0 * d)
		var life := 1.2 + 1.6 * FX.hs(i, 3.0)
		if d < life:
			FX.soft(pt, p + v * 0.55 * g * k + Z * 0.18 * d, (0.30 + 0.75 * g) * k, Color(0.56, 0.54, 0.50, 0.20 * (1.0 - d / life) * ss(0.0, 0.05, d)))
	for i in 14:
		var v := n * (3.0 + 5.0 * FX.hs(i, 4.0)) + Vector3(FX.hs(i, 5.0) - 0.5, FX.hs(i, 6.0) - 0.5, FX.hs(i, 7.0) * 0.9) * 4.0
		var q := p + v * d * 0.8 + Z * (-4.9 * d * d)
		if d < 0.8 and q.z > 0.05:
			M.cyl(pt, T, q, v.normalized(), 0.018, 0.10, 4, R.flat(Color8(120, 100, 74)), {"edge": false})
## A flat thing thrown from X0 (door leaf, hatch): flies, falls, lies on height z. half = half thickness.
static func thrown(X0: Transform3D, v: Vector3, w: Vector3, z: float, d: float, half := 0.05) -> Transform3D:
	if d <= 0.0:
		return X0
	var h := X0.origin.z - z - half
	var tf := (v.z + sqrt(v.z * v.z + 19.62 * maxf(0.01, h))) / 9.81
	var u := minf(d, tf)
	var o := X0.origin + Vector3(v.x, v.y, 0) * (u + 0.25 * (1.0 - exp(-5.0 * maxf(0.0, d - tf))) * 0.5) + Z * (v.z * u - 4.905 * u * u)
	var b := Basis(w.normalized(), w.length() * u) * X0.basis
	var n := b.y if absf(b.y.z) > 0.0 else b.y      # leaf: thin along its own y
	var q := Quaternion(n, Z if n.z >= 0.0 else -Z) if absf(n.dot(Z)) < 0.9999 else Quaternion.IDENTITY
	o.z = maxf(o.z, z + half)
	return Transform3D(Basis(Quaternion.IDENTITY.slerp(q, ss(tf - 0.12, tf + 0.10, d))) * b, o)
