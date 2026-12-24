extends RefCounted
## Motion for the Atlas box trailer clips: truck and trailer on a path, the trailer following its coupling pin, springs, wheels, lights, dust. The approved look lives in trailer.gd and ht90.gd and is only called.
## World metres; a clip draws at world minus ground(t). tab = drive(...). x forward, y RIGHT, z up.
const R = preload("../blackline_study/rig.gd")
const B = preload("../blackline_study/blackline_model.gd")
const K = preload("../blackline_study/veh_kit.gd")
const C = preload("../blackline_study/mastodon.gd")
const V = preload("../blackline_study/lifemove.gd")
const NM = preload("../blackline_study/nightmove.gd")
const FX = preload("../blackline_study/ship_fx.gd")
const X = preload("trailer.gd")
const Y = preload("ht90.gd")
const N = preload("ring_gun.gd")
const A = preload("atlas_kit.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const DT := 0.01
const PX := -2.80      # the tractor turns about its rear axles
const TA := -5.22      # and the trailer about its own
const MIDX := 3.35     # middle of the whole rig in the trailer's frame, standing straight

static func ss(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)
static func path(ks: Array, t: float):
	return V.path(ks, t)

# ---------------------------------------------------------------- driving
## speed(t) m/s, curve(t) = turn per metre (+ = right). Rows: x, y of the tractor's turning point, tractor heading, trailer heading, metres rolled: tractor left/right, trailer left/right. hy = trailer heading at the start.
## The trailer stands at 0, 0, heading 0 at time `home` (default 0).
static var _tb := {}
static func drive(tag: String, len: float, speed: Callable, curve: Callable, home := 0.0, hy := 0.0) -> Array:
	if not _tb.has(tag):
		var o: Array = []
		var p := [0.0, 0.0, 0.0, hy, 0.0, 0.0, 0.0, 0.0]
		var L := X.KX - TA
		for n in int(len / DT) + 200:
			o.append(p.duplicate())
			var q := (n + 0.5) * DT
			var v: float = float(speed.call(q)) * DT
			var k: float = curve.call(q)
			var k0 := pin(p)
			var h: float = p[2] + k * v * 0.5
			p[0] += cos(h) * v
			p[1] += sin(h) * v
			p[2] += k * v
			var d := pin(p) - k0
			var h2: float = p[3]
			var dir := Vector2.from_angle(h2)
			var f := d.dot(dir)
			p[3] += dir.cross(d) / L
			var w: float = p[3] - h2
			p[4] += v * (1.0 + k * 1.40)
			p[5] += v * (1.0 - k * 1.40)
			p[6] += f + w * 1.61
			p[7] += f - w * 1.61
		_tb[tag] = o
		var e := van(o, home)
		for r: Array in o:      # put the trailer's place at time `home` on the origin
			var q := Vector2(float(r[0]) - e.x, float(r[1]) - e.y).rotated(-e.z)
			r[0] = q.x
			r[1] = q.y
			r[2] -= e.z
			r[3] -= e.z
	return _tb[tag]
static func pin(p: Array) -> Vector2:
	return Vector2(p[0], p[1]) + Vector2.from_angle(p[2]) * (Y.HX - PX)
static func at(tab: Array, t: float) -> Array:
	var u := t / DT
	var i := clampi(int(floorf(u)), 0, tab.size() - 2)
	var w := minf(1.0, u - i)
	var o: Array = []
	for k in 8:
		o.append(lerpf(tab[i][k], tab[i + 1][k], w))
	return o
static func van(tab: Array, t: float) -> Vector3:      # the trailer's origin and heading
	var p := at(tab, t)
	var q := pin(p) - Vector2.from_angle(p[3]) * X.KX
	return Vector3(q.x, q.y, p[3])
static func truck(tab: Array, t: float) -> Vector3:
	var p := at(tab, t)
	var q := Vector2(p[0], p[1]) - Vector2.from_angle(p[2]) * PX
	return Vector3(q.x, q.y, p[2])
static func fr(p: Vector3) -> Transform3D:
	return Transform3D(Basis(Z, p.z), Vector3(p.x, p.y, 0))
static func mid(tab: Array, t: float) -> Vector2:      # middle of the picture: between the tail and the nose
	var a := fr(van(tab, t)) * Vector3(X.XR, 0, 0)
	var b := fr(truck(tab, t)) * Vector3(5.25, 0, 0)
	return Vector2(a.x + b.x, a.y + b.y) * 0.5
static func acc(tab: Array, t: float, trailer: bool) -> Vector2:      # forward, right
	var h := 0.05
	var f := func(q: float) -> Vector3: return van(tab, q) if trailer else truck(tab, q)
	var a: Vector3 = f.call(t - h)
	var b: Vector3 = f.call(t)
	var c: Vector3 = f.call(t + h)
	return (Vector2(a.x - 2.0 * b.x + c.x, a.y - 2.0 * b.y + c.y) / (h * h)).rotated(-b.z).limit_length(8.0)
static func bump(x: float, y: float) -> float:
	return 0.35 * V.rough(x * 0.8, y * 0.8)

## Spring states: truck [heave, pitch (nose up), roll (+ = left side down)], trailer [rear heave, roll]. more(t) -> 5 numbers added to what the bodies want (kicks, hits). amp scales how much the ground shakes it.
static func body(tag: String, tab: Array, t: float, more := Callable(), amp := 1.0) -> Array:
	var g1 := func(q: float) -> Array:
		var p := fr(truck(tab, q))
		var a := acc(tab, q, false)
		var f := p * Vector3(2.4, 0, 0)
		var r := p * Vector3(-2.8, 0, 0)
		var zf := bump(f.x, f.y) * amp
		var zr := bump(r.x, r.y) * amp
		var o := [(zf + zr) * 0.5, (zf - zr) / 5.2 + a.x * 0.0042, a.y * 0.0100]
		return add(o, more.call(q).slice(0, 3)) if more.is_valid() else o
	var g2 := func(q: float) -> Array:
		var p := fr(van(tab, q))
		var a := acc(tab, q, true)
		var r := p * Vector3(TA, 0, 0)
		var o := [bump(r.x, r.y) * amp, a.y * 0.0150 + 0.25 * (bump(r.x + 1.0, r.y + 5.0) - bump(r.x - 4.0, r.y)) * amp]
		return add(o, more.call(q).slice(3, 5)) if more.is_valid() else o
	return V.spring(tag + "1", g1, t, 8.5, 0.36) + V.spring(tag + "2", g2, t, 6.0, 0.30)
static func add(a: Array, b: Array) -> Array:
	var o := a.duplicate()
	for i in o.size():
		o[i] += float(b[i])
	return o
## The two sprung bodies in the picture (world minus g): [trailer, tractor].
static func hulls(tab: Array, t: float, g := Vector2.ZERO, b := [0.0, 0.0, 0.0, 0.0, 0.0]) -> Array:
	var o := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	var yx := Vector3(0, 1, 0)
	var xx := Vector3(1, 0, 0)
	var tb := Basis(yx, -float(b[1])) * Basis(xx, float(b[2]))
	var c := Vector3(-0.5, 0, 0.9)
	var F1 := o * fr(truck(tab, t)) * Transform3D(tb, c - tb * c + Z * float(b[0]))
	var dk := float(b[0]) + float(b[1]) * (Y.HX + 0.5)      # the coupling carries the trailer's front end
	var p := (dk - float(b[3])) / (X.KX - TA)
	var rb := Basis(yx, -p) * Basis(xx, float(b[4]))
	var c2 := Vector3(TA, 0, 1.2)
	return [o * fr(van(tab, t)) * Transform3D(rb, c2 - rb * c2 + Z * float(b[3])), F1]

# ---------------------------------------------------------------- stored parts: built once, then only moved
static var _st := {}
static var _age: Array = []
## Night clips set this first: only the hoses get a dark tone, or the night colouring would take the red and yellow ones for lamps. All lamps and markers stay lit.
static var dull := false
static func dusk(c: Color) -> Color:
	return c.lerp(Color(0.10, 0.10, 0.11, c.a), 0.72)
static func dim(P: Array) -> void:
	for p: Dictionary in P:
		for l: Array in [p.f, p.dec]:
			for d: Dictionary in l:
				for k: String in d:
					if d[k] is Color:
						d[k] = dusk(d[k])
					elif d[k] is Array and not (d[k] as Array).is_empty() and d[k][0] is Color:
						d[k] = (d[k] as Array).map(dusk)
static func store(key: String, make: Callable) -> Array:
	if not _st.has(key):
		var P: Array = []
		make.call(P, M.pose(Vector2.ZERO, 0.0))
		_st[key] = P
		_age.append(key)
		if _age.size() > 24:
			_st.erase(_age.pop_front())
	return _st[key]
static func put(S: Array, P: Array, X0: Transform3D) -> void:
	for p: Dictionary in P:
		var q := {"f": [], "dec": [], "layer": p.layer, "bias": p.bias, "sum": X0.basis * (p.sum as Vector3) + X0.origin * float(p.n), "n": p.n}
		for fc: Dictionary in p.f:
			var d := fc.duplicate()
			d.w = X0 * (fc.w as PackedVector3Array)
			d.n = X0.basis * (fc.n as Vector3)
			d.c = X0 * (fc.c as Vector3)
			q.f.append(d)
		for e: Dictionary in p.dec:
			var d := e.duplicate()
			for k: String in ["a", "b"]:
				if d.has(k):
					d[k] = X0 * (d[k] as Vector3)
			if d.has("w"):
				d.w = X0 * (d.w as PackedVector3Array)
			if d.n != Vector3.ZERO:
				d.n = X0.basis * (d.n as Vector3)
			q.dec.append(d)
		S.append(q)
static func tyre(S: Array, w: float, r: float, s: float, F: Transform3D) -> void:
	put(S, store("tyre%.2f%.2f%d" % [r, w, int(s)], func(P, T): A.tyre(P, T, s, r, w)), F)

static func wheels(S: Array, tab: Array, t: float, g: Vector2, steer: float, skip := []) -> void:
	var p := at(tab, t)
	var o := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	var F := o * fr(truck(tab, t))
	for i in 5:
		for s: float in [-1.0, 1.0]:
			if skip.has("t%d%d" % [i, int(s)]):
				continue
			var st: float = steer * [1.0, 0.6, 0.0, 0.0, -0.25][i]
			tyre(S, 0.52, Y.WR, s, F * Transform3D(Basis(Z, st) * Basis(Vector3(0, 1, 0), float(p[4 if s < 0.0 else 5]) / Y.WR), Vector3(Y.AX[i], s * 1.40, Y.WR)))
	trailer_wheels(S, o * fr(van(tab, t)), float(p[6]), float(p[7]), skip)
static func trailer_wheels(S: Array, F: Transform3D, l := 0.0, r := 0.0, skip := []) -> void:
	for x: float in X.AX:
		for s: float in [-1.0, 1.0]:
			if not skip.has("r%d%d" % [X.AX.find(x), int(s)]):
				tyre(S, 0.50, X.WR, s, F * Transform3D(Basis(Vector3(0, 1, 0), (l if s < 0.0 else r) / X.WR), Vector3(x, s * 1.61, X.WR)))
static func steer(curve: float) -> float:
	return atan(5.95 * curve)

## Tractor body without its wheels.
static func cab(S: Array, F: Transform3D, lamp := 1.0) -> void:
	put(S, store("cab%.2f" % lamp, func(P: Array, T: Dictionary) -> void:
		var Q: Array = []
		Y.tractor(Q, T, {"lamp": lamp, "plain": true})
		P.append_array(Q.slice(10))), F)
## Trailer body without its wheels. A shut trailer leaves out the inside, which nobody can see. a = the keys of trailer.gd.
static func box(S: Array, F: Transform3D, a := {}) -> void:
	var shut := not a.has("cut") and X.f(a, "ramp") < 0.004 and X.dr(a, -1.0) < 0.004 and X.dr(a, 1.0) < 0.004 and X.f(a, "gun") < 0.004
	var k := {}
	for q: String in a:      # rounded, so that still moments share one stored build
		k[q] = snappedf(float(a[q]), 0.002) if a[q] is float else a[q]
	put(S, store("box" + str(k), func(P: Array, T: Dictionary) -> void:
		var Q: Array = []
		if shut:
			C.rng.seed = 77
			C.redl = 1.0
			C.lamp = 1.0
			B.lit = 1.0
			X._wheels(Q, T, 0.0)
			X._frame(Q, T, k)
			X._ramp(Q, T, 0.0, 0.0)
			X._front(Q, T, X.f(k, "nose"))
			for s: float in [-1.0, 1.0]:
				X._side(Q, T, s, 0.0)
			X._tail(Q, T, 0.0)
			X._roof(Q, T, 0.0, X.f(k, "smoke"))
		else:
			X.trailer(Q, T, k)
		P.append_array(Q.slice(8))), F)
static func hoses(S: Array, F: Array) -> void:
	var q: Vector3 = (F[1] as Transform3D).affine_inverse() * ((F[0] as Transform3D) * Vector3(X.XF + 0.12, 0, 2.15))
	var P: Array = []
	Y.hoses(P, M.pose(Vector2.ZERO, 0.0), q)
	if dull:
		dim(P)
	put(S, P, F[1])
## Everything: b = spring states, a = trailer keys, plus "lamp", "steer".
static func rig(S: Array, tab: Array, t: float, g: Vector2, b: Array, a := {}, steer_ := 0.0, lamp := 1.0) -> Array:
	var F := hulls(tab, t, g, b)
	wheels(S, tab, t, g, steer_)
	cab(S, F[1], lamp)
	hoses(S, F)
	box(S, F[0], a)
	return F

static func hub(tab: Array, t: float, i: int) -> Vector2:      # 0-3 tractor (front, rear), 4-7 trailer
	var q := (fr(truck(tab, t)) * Vector3([2.4, 2.4, -4.0, -4.0][i], 1.45 if i % 2 else -1.45, 0)) if i < 4 else (fr(van(tab, t)) * Vector3([-4.0, -4.0, -7.0, -7.0][i - 4], 1.6 if i % 2 else -1.6, 0))
	return Vector2(q.x, q.y)
static func dust(S: Array, tab: Array, ground: Callable, t: float, size := 0.45, v_min := 1.0) -> void:
	var st := 0.06
	for k in 16:
		var b := (floorf(t / st) - k) * st
		if b < 0.0:
			continue
		var i := posmod(int(round(b / st)) * 3, 8)
		var v := (hub(tab, b + 0.02, i) - hub(tab, maxf(0.0, b - 0.02), i)).length() / 0.04
		if v < v_min:
			continue
		var q := hub(tab, b, i) - (ground.call(t) as Vector2)
		var h := FX.hs(floorf(b / st + 0.5), 2.0)
		R.dust(S, Vector3(q.x + 0.5 * (h - 0.5), q.y + 0.5 * (h - 0.5), 0.07), t - b, size * clampf(v / 9.0, 0.30, 1.0) * (0.8 + 0.4 * h), Vector3(-0.2, 0, 0), 1.0)

# ---------------------------------------------------------------- road and exhaust
## A two-lane road under the truck's own path; off = how far its middle lies to the left of the truck. Straight on before the start and after the end.
static var _rd := {}
static func line(tag: String, tab: Array) -> Array:      # points every metre: [x, y, heading, metres]
	if not _rd.has(tag):
		var o: Array = []
		var a := truck(tab, 0.0)
		for i in 40:
			o.append([a.x - cos(a.z) * (40 - i), a.y - sin(a.z) * (40 - i), a.z, float(i - 40)])
		var last := Vector2(a.x, a.y)
		o.append([a.x, a.y, a.z, 0.0])
		var s := 0.0
		for i in tab.size():
			var p := truck(tab, i * DT)
			if last.distance_to(Vector2(p.x, p.y)) >= 1.0:
				s += last.distance_to(Vector2(p.x, p.y))
				last = Vector2(p.x, p.y)
				o.append([p.x, p.y, p.z, s])
		var e: Array = o[-1]
		for i in 40:
			o.append([e[0] + cos(e[2]) * (i + 1), e[1] + sin(e[2]) * (i + 1), e[2], s + i + 1.0])
		_rd[tag] = o
	return _rd[tag]
## Middle of a road: straight for s0 metres from x0, y0, a bend of radius r through th, straight on. Same rows as line().
static func bend(x0: float, y0: float, s0: float, r: float, th: float) -> Array:
	var o: Array = []
	for i in 180:
		var s := float(i - 40)
		var a := clampf((s - s0) / r, 0.0, absf(th)) * signf(th)
		var e := maxf(0.0, s - s0 - absf(th) * r)
		o.append([x0 + minf(s, s0) + sin(absf(a)) * r + e * cos(a), y0 + (1.0 - cos(a)) * r * signf(th) + e * sin(a), a, s])
	return o
static func road(S: Array, P: Array, g: Vector2, off = 1.9, half = 3.9, reach := 34.0) -> void:      # P = line(...) or bend(...); off, half: numbers, or functions of the metres along it
	var T := M.pose(Vector2.ZERO, 0.0)
	var p := M.part(S, -9)
	var wear := M.part(S, -8)
	var mark := M.part(S, -7)
	var at_ := func(q: Array, y: float) -> Vector3: return Vector3(float(q[0]) + sin(q[2]) * y - g.x, float(q[1]) - cos(q[2]) * y - g.y, 0.0)      # y = metres to the left of the truck
	for i in P.size() - 1:
		var a: Array = P[i]
		var b: Array = P[i + 1]
		if Vector2(float(a[0]) - g.x, float(a[1]) - g.y).length() > reach:
			continue
		var oa: float = off.call(a[3]) if off is Callable else off
		var ob: float = off.call(b[3]) if off is Callable else off
		var ha: float = half.call(a[3]) if half is Callable else half
		var hb: float = half.call(b[3]) if half is Callable else half
		var strip := func(pt: Dictionary, s: float, y0: float, y1: float, c: Color) -> void:      # measured from the middle, or from an edge when s is not 0
			M.dpoly(pt, T, [at_.call(a, oa + s * ha + y0), at_.call(b, ob + s * hb + y0), at_.call(b, ob + s * hb + y1), at_.call(a, oa + s * ha + y1)], c, Z)
		strip.call(p, -1.0, -0.7, 0.0, Color(0.45, 0.43, 0.36, 0.55))      # gravel edges
		strip.call(p, 1.0, 0.0, 0.7, Color(0.45, 0.43, 0.36, 0.55))
		M.dpoly(p, T, [at_.call(a, oa - ha), at_.call(b, ob - hb), at_.call(b, ob + hb), at_.call(a, oa + ha)], Color(0.20, 0.21, 0.22, 0.72), Z)
		var h := FX.hs(i, 5.0)      # worn wheel lanes
		for y: float in [-3.05, -1.25, 0.75, 2.55]:
			strip.call(wear, 0.0, y, y + 0.5, Color(0.10, 0.10, 0.11, 0.18 + 0.08 * h))
		for s: float in [-1.0, 1.0]:
			strip.call(mark, s, -s * 0.32 - 0.07, -s * 0.32 + 0.07, Color(0.80, 0.80, 0.76, 0.62))
		if posmod(i, 6) < 3:
			strip.call(mark, 0.0, -0.07, 0.07, Color(0.80, 0.80, 0.76, 0.66))
## Diesel out of both stacks: thin while it rolls, dark when the driver puts his foot down.
static func exhaust(S: Array, tab: Array, ground: Callable, t: float, running := 1.0) -> void:
	if running <= 0.0:
		return
	var pt := M.part(S, 8)
	var st := 0.07
	for k in 14:
		var b := (floorf(t / st) - k) * st
		var d := t - b
		if b < 0.0 and b < t - 0.9:
			continue
		var q := maxf(b, 0.0)
		var a := acc(tab, q + 0.06, false).x
		var load_ := clampf(0.22 + 0.42 * a, 0.12, 1.0) * running
		for s: float in [-1.0, 1.0]:
			var F := fr(truck(tab, q))
			var h := FX.hs(floorf(b / st + 0.5) + s * 7.0, 3.0)
			var c := F * Vector3(2.14, s * 1.38, 3.90) - Vector3(ground.call(t).x, ground.call(t).y, 0) + Vector3(0.10 * (h - 0.5), 0.12 * d, 1.5 * d * (1.0 - 0.35 * d))
			var f := d / 0.98
			R.puff(pt, c, 0.09 + 0.42 * f, Color(0.24, 0.24, 0.25, 0.34 * load_ * pow(1.0 - minf(f, 1.0), 1.4)))

# ---------------------------------------------------------------- roof smoke, hits
## Smoke tube i (0-3) of corner b (0-3): mouth and direction in the trailer's frame.
static func tube(b: int, i: int) -> Array:
	var s := -1.0 if b % 2 == 0 else 1.0
	var c := Vector3(X.XR + 0.62 if b < 2 else 5.15, s * 1.48, X.RT + 0.012)
	var dir := Vector3((-0.5 + 0.33 * i) * 0.8, s * 0.85, 0.62).normalized()
	return [c + Vector3(-0.165 + 0.11 * i, 0, 0.16) + dir * 0.20, dir]
## A shot lands on the flank: point in the trailer's frame.
static func skin(s: float, x: float, z: float) -> Vector3:
	return Vector3(x, s * (X.OW + 0.02), z)
## Bursts of enemy fire. rows [t0, rounds, from, x range on the flank (or null = misses), flank]; hull(t) = trailer body in world metres.
static func under_fire(S: Array, T: Dictionary, t: float, rows: Array, hull: Callable, ground: Callable) -> void:
	var g: Vector2 = ground.call(t)
	var W := Vector3(-g.x, -g.y, 0)
	var n := 0
	for r: Array in rows:
		for k in int(r[1]):
			n += 1
			var t0: float = float(r[0]) + 0.10 * k
			var d := t - t0
			if d < 0.0 or d > 1.2:
				continue
			var h := FX.hs(k, float(r[0]) * 7.0)
			var h2 := FX.hs(k, float(r[0]) * 11.0)
			var from: Vector3 = r[2]
			var to: Vector3
			var on: bool = r[3] != null
			if on:
				var p := skin(r[4], lerpf(r[3][0], r[3][1], h), 1.9 + 2.1 * h2)
				to = (hull.call(t0 + 0.08) as Transform3D) * p
				var ft := FX.fly_time(from, to)
				to = (hull.call(t0 + ft) as Transform3D) * p
				FX.ricochet(S, T, (hull.call(t) as Transform3D) * p + W, ((hull.call(t) as Transform3D).basis * Vector3(0.2, r[4], 0.35)).normalized(), d - ft, n)
			else:
				to = r[5] + Vector3(6.0 * (h - 0.5), 4.0 * (h2 - 0.5), 2.0 * h2)
			FX.incoming(S, T, t, [[t0, from + W, to + W, on]])

# ---------------------------------------------------------------- roof gun
## Muzzle of the roof gun for fire(): [point, way, way the cases go, where they leave]. H = trailer body.
static func gun_muz(H: Transform3D, yaw: float, el: float) -> Array:
	var G := H * Transform3D(Basis(Z, yaw), Vector3(N.GX, 0, N.RUP)) * Transform3D(Basis(Vector3(0, 1, 0), -el), Vector3(N.TX, 0, N.TZ))
	return [G * Vector3(1.02, 0, 0), G.basis.x, G.basis.y, G * Vector3(0.0, 0.10, -0.04)]
## Turn and rise that lay the gun on a point (trailer frame).
static func gun_lay(p: Vector3) -> Vector2:
	var y := atan2(p.y, p.x - N.GX)
	var d := Vector2(p.x - N.GX, p.y).length() - N.TX
	return Vector2(y, atan2(p.z - N.RUP - N.TZ, d))
static func gun_kick(shots: Array, t: float) -> float:      # climbs a little in a burst, falls back
	var o := 0.0
	for s: float in shots:
		var d := t - s
		if d >= 0.0 and d < 0.5:
			o += 0.0065 * exp(-9.0 * d) * minf(1.0, d * 60.0)
	return o
static func gunfire(S: Array, T: Dictionary, t: float, shots: Array, aim: Callable, hull: Callable, hit: Callable, ground: Callable) -> void:      # aim(t) -> Vector2, hull(t) = trailer body in the picture, hit(t, i) in the picture
	NM.fire(S, T, t, shots, func(q: float) -> Array:
		var a: Vector2 = aim.call(q)
		return gun_muz(hull.call(q), a.x, a.y), hit, ground)
	var pt := M.part(S, 8)
	for s: float in shots:      # a second, bigger flash: this is a heavy machine gun
		var d := t - s
		if d >= 0.0 and d < 0.045:
			var a: Vector2 = aim.call(t)
			var m := gun_muz(hull.call(t), a.x, a.y)
			var x: Vector3 = m[1]
			for e in 4:
				R.puff(pt, (m[0] as Vector3) + x * (0.10 + 0.16 * e), 0.24 - 0.045 * e, [Color(1.0, 0.45, 0.12, 0.20), Color(1.0, 0.62, 0.22, 0.26), Color(1.0, 0.82, 0.45, 0.32), Color(1.0, 0.96, 0.80, 0.45)][e])
## The robot on the lift, u = the gun key. down(t) before it has stepped on is up to the clip.
static func gunner(S: Array, a: Dictionary, F: Transform3D) -> void:
	var p := N.gunner(M.pose(Vector2.ZERO, 0.0), a)
	var h := N.platform(float(a.get("gel", 0.0)))
	var X0: Transform3D = p.root
	X0.origin.z += lerpf(X.FL + 0.13, h, smoothstep(0.75, 1.0, float(a.gun))) - h
	p["root"] = X0
	var n := S.size()
	R.build(S, M.pose(Vector2.ZERO, 0.0), p)
	R._move(S, n, S.size(), F)

# ---------------------------------------------------------------- things inside
const E := preload("../blackline_study/clips/zz_boxtrailer.gd")
## Pair in its docks (1 heavy, 2 spotter, 3 both), mechanics in their walls, gun halves, spare arm, charges. near = opened side, 0 = none.
static func stuff(S: Array, F: Transform3D, near := 0.0, pair := 3, mechs := [-1.0, 1.0], halves := true) -> void:
	if pair > 0:
		put(S, store("pair%d" % pair, func(P, T): E.pair(P, T, pair)), F)
	for s: float in mechs:
		if s != near:
			put(S, store("mech%d" % int(s), func(P, T): E.mechs(P, T, [s])), F)
	if halves:
		put(S, store("halves%d" % int(near), func(P, T): E.gun_halves(P, T, -near)), F)
	if near != 1.0:
		put(S, store("spares", func(P, T): E.spares(P, T)), F)
	if near != -1.0:
		put(S, store("charges", func(P, T): E.charges(P, T)), F)
