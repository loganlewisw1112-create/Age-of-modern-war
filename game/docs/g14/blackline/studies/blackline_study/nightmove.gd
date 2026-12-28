extends RefCounted
## Motion for the Nightline clips: a van that steers along a drawn line, four wheels on springs, the roof gun, damage. The approved look lives in nightline.gd and is only called.
const R = preload("rig.gd")
const K = preload("veh_kit.gd")
const N = preload("nightline.gd")
const V = preload("lifemove.gd")
const FX = preload("ship_fx.gd")
const C = preload("mastodon.gd")
const L = preload("res://tools/art/g12_lib.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const WB := N.FX - N.RX      # wheelbase
const DT := 0.01

static func ss(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)
static func wx(i: int) -> float:
	return N.FX if i < 2 else N.RX
static func wy(i: int) -> float:
	return -N.WY if i % 2 == 0 else N.WY

## Drives the van: speed(t) and steer(t) of the front wheels give the line. Rows: x, y (rear axle), heading, metres rolled. tag = one table per clip.
static var _tb := {}
static func drive(tag: String, len: float, speed: Callable, steer: Callable) -> Array:
	if not _tb.has(tag):
		var o: Array = []
		var p := [N.RX, 0.0, 0.0, 0.0]
		for i in int(len / DT) + 80:
			o.append(p.duplicate())
			var q := (i + 0.5) * DT
			var v: float = speed.call(q)
			var w := v * tan(float(steer.call(q))) / WB
			var h: float = p[2] + w * DT * 0.5
			p[0] += v * cos(h) * DT
			p[1] += v * sin(h) * DT
			p[2] += w * DT
			p[3] += v * DT
		_tb[tag] = o
	return _tb[tag]
static func at(tab: Array, t: float) -> Array:
	var u := t / DT
	var o: Array = []
	if u < 0.0:      # before the clip it came straight in
		var d: float = (float(tab[1][3]) - float(tab[0][3])) * u
		return [float(tab[0][0]) + d, tab[0][1], tab[0][2], d]
	var i := mini(int(u), tab.size() - 2)
	for k in 4:
		o.append(lerpf(tab[i][k], tab[i + 1][k], minf(1.0, u - i)))
	return o
## Van's own origin on the ground, and its heading.
static func place(tab: Array, t: float) -> Vector3:
	var p := at(tab, t)
	return Vector3(float(p[0]) - N.RX * cos(p[2]), float(p[1]) - N.RX * sin(p[2]), p[2])
static func hub(tab: Array, t: float, i: int) -> Vector2:
	var p := place(tab, t)
	return Vector2(p.x, p.y) + Vector2(wx(i), wy(i)).rotated(p.z)

## Uneven ground under each wheel (always a little, never below 0).
static func rough(x: float, y: float) -> float:
	return maxf(0.0, 0.014 + 0.5 * V.rough(x, y))
static func wheels(tab: Array, t: float, lift := Callable()) -> Array:
	var o: Array = []
	for i in 4:
		var q := hub(tab, t, i)
		o.append(maxf(rough(q.x, q.y), float(lift.call(q.x, q.y)) if lift.is_valid() else 0.0))
	return o
## What the body wants to do: [heave, pitch (nose up), roll], before the springs.
static func want(tab: Array, t: float, g: Array) -> Array:
	var h := 0.04
	var v := func(q: float) -> float: return (float(at(tab, q + h)[3]) - float(at(tab, q - h)[3])) / (2.0 * h)
	var ax: float = (float(v.call(t + h)) - float(v.call(t - h))) / (2.0 * h)
	var w := (float(at(tab, t + h)[2]) - float(at(tab, t - h)[2])) / (2.0 * h)
	var ay: float = float(v.call(t)) * w
	return [(g[0] + g[1] + g[2] + g[3]) * 0.25 * 0.85, (g[0] + g[1] - g[2] - g[3]) * 0.5 / WB * 0.9 + ax * 0.0075, (g[1] + g[3] - g[0] - g[2]) * 0.5 / (2.0 * N.WY) * 0.7 * 1.0 + ay * 0.0085]
## The springs only reach so far down: past that the wheels leave the ground with the body.
static func hang(a: Dictionary, reach := 0.15) -> Dictionary:
	var Bd := N.body(M.pose(Vector2.ZERO, 0.0), a)
	var g: Array = (a.g as Array).duplicate()
	for i in 4:
		g[i] = maxf(g[i], M.wm(Bd, Vector3(wx(i), wy(i), N.WR)).z - N.WR - reach)
	a["g"] = g
	return a
static func spin(tab: Array, t: float) -> Array:      # outer wheels roll further
	var p := at(tab, t)
	var o: Array = []
	for i in 4:
		o.append((float(p[3]) - wy(i) * float(p[2])) / N.WR)
	return o

## Dust off the tyres. World -> scene with g = ground(t).
static func dust(S: Array, tab: Array, ground: Callable, t: float, size := 0.34, v_min := 1.2) -> void:
	var st := 0.09
	for k in 11:
		var b := (floorf(t / st) - k) * st
		var v := (float(at(tab, b + 0.02)[3]) - float(at(tab, b - 0.02)[3])) / 0.04
		if absf(v) < v_min or b < -0.9:
			continue
		var i := posmod(int(round(b / st)) * 3, 4)
		var q := hub(tab, b, i if i > 1 else i + 2 * (k % 2)) - (ground.call(t) as Vector2)
		R.dust(S, Vector3(q.x, q.y, 0.05), t - b, size * clampf(absf(v) / 8.0, 0.35, 1.0), Vector3(-0.2, 0, 0), 0.95)

# ---------------------------------------------------------------- roof gun
## Up with a hard stop, away more slowly.
static func rise(t: float, up: float, down := 99.0) -> float:
	var u := clampf((t - up) / 0.60, 0.0, 1.0)
	var d := clampf((t - down) / 0.85, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u) * (1.0 - d * d * (3.0 - 2.0 * d))
static func kick(shots: Array, t: float) -> float:
	var o := 0.0
	for s: float in shots:
		var d := t - s
		if d >= 0.0 and d < 0.09:
			o = maxf(o, minf(1.0, d / 0.012) * (1.0 - R.ss(0.012, 0.085, d)))
	return o
## Turns [yaw, elevation] so that the barrel points at a place in the scene.
static func aim(Bd: Dictionary, p: Vector3) -> Vector2:
	var q := V.frame(Bd).affine_inverse() * p - Vector3(2.02, 0.26, 3.42)
	return Vector2(atan2(q.y, q.x), atan2(q.z, Vector2(q.x, q.y).length()))
## Silenced fire: a small flash, a breath of gas, a thin red tracer, dirt where it lands. shots = times; muz(t0) -> N.muzzle(...); hit(t0, i) -> scene place at t0.
static func fire(S: Array, T: Dictionary, t: float, shots: Array, muz: Callable, hit: Callable, ground: Callable) -> void:
	var pt := M.part(S, 8)
	for i in shots.size():
		var t0: float = shots[i]
		var d := t - t0
		if d < 0.0 or d > 1.5:
			continue
		var m: Array = muz.call(t0)
		var back := R.gshift(ground, t0, d)
		var p: Vector3 = m[0]
		var x: Vector3 = m[1]
		if d < 0.032:
			var q: Vector3 = (muz.call(t) as Array)[0]
			R.puff(pt, q + x * 0.04, 0.10, Color(1.0, 0.42, 0.15, 0.40))
			R.puff(pt, q + x * 0.03, 0.05, Color(1.0, 0.92, 0.70, 0.75))
		if d < 0.55:
			var g := d / 0.55
			for j in 3:
				R.puff(pt, p + back * 0.7 + x * (0.08 + (0.22 + 0.18 * j) * sqrt(g)) + Z * 0.25 * g, 0.05 + (0.11 + 0.03 * j) * sqrt(g), Color(0.80, 0.81, 0.82, 0.13 * (1.0 - g)))
		var h: Vector3 = hit.call(t0, i)
		var far := p.distance_to(h)
		var r := (h - p) / far
		var s := 1.0 + 190.0 * d
		if s < far and i % 2 == 0:
			FX.streak(S, T, p + back + r * maxf(0.4, s - 2.6), p + back + r * s, 0.020, Color8(255, 62, 38), Color8(255, 205, 170))
		elif s >= far:
			FX.strike(S, T, h + back, d - (far - 1.0) / 190.0, i + 3, 0.42)
		if d < 1.3:
			var j := FX.hs(i, 4.0)
			var c := R.bounce(m[3], FX._vel(ground, t0) + (m[2] as Vector3) * (1.5 + 0.7 * j) - x * 0.4 + Z * (0.9 + 0.6 * j), d, 0.012, 0.4, 0.3, j * 6.0, 18.0)
			M.cyl(pt, T, (c[0] as Vector3) + back, c[1], 0.012, 0.042, 5, R.flat(Color8(196, 150, 70)), {"edge": false})
static func bursts(b: Array) -> Array:      # [[start, rounds], ...] -> times
	var o: Array = []
	for q: Array in b:
		for k in int(q[1]):
			o.append(float(q[0]) + 0.085 * k)
	return o

# ---------------------------------------------------------------- smoke
## One smoke grenade from tube k of side s: [mouth, direction] in the body's frame (same numbers as the tubes in nightline.gd).
static func tube(s: float, k: int) -> Array:
	var c := Vector3(-4.00, s * 1.08, 2.98)
	var d := Vector3(-0.75 + 0.22 * k, s * (0.30 + 0.20 * k), 0.62).normalized()
	return [c + Vector3(-0.14 + 0.095 * k, 0, 0.02) + d * 0.19, d]
## A cloud that boils up out of nothing, leans with the wind and thins out. d = its age.
static func cloud(S: Array, c: Vector3, d: float, size: float, seed: float, life := 9.0, dense := 1.0) -> void:
	if d < 0.0 or d > life:
		return
	var pt := M.part(S, 8)
	var grow := 1.0 - exp(-1.7 * d)
	var out := clampf((life - d) / (life * 0.45), 0.0, 1.0) * minf(1.0, d * 4.0) * dense
	for j in 24:
		var h := FX.hs(j, seed)
		var h2 := FX.hs(j, seed + 3.0)
		var a := j * 2.399 + seed + 0.10 * d * (h - 0.5)
		var r := sqrt((j + 0.5) / 24.0)
		var o := Vector3(cos(a) * r, sin(a) * r, 0) * 1.75 * size * grow
		var top := 0.5 + 0.5 * sin(j * 1.9 + seed)
		o.z = (0.25 + 1.75 * top * (1.0 - 0.6 * r)) * size * grow + 0.08 * d * top
		o += Vector3(-0.06, 0.10, 0) * d + Vector3(sin(d * 0.8 + j), cos(d * 0.7 + j * 1.7), 0.5 * sin(d * 0.6 + j)) * 0.12 * size
		var w := (0.30 + 0.62 * grow) * size * (0.65 + 0.70 * h2)
		var g := 0.50 + 0.27 * top + 0.07 * h      # shaded underneath, light on the crowns
		FX.soft(pt, c + o, w, Color(g, g, g * 1.01, (0.34 + 0.16 * h) * out))

# ---------------------------------------------------------------- damage
## A torn hole in the flank: black inside, bent bright edges, plates curled outward, still glowing for a while. In the body's frame.
static func wound(S: Array, Bd: Dictionary, s: float, x: float, z: float, r: float, d: float, seed := 1.0) -> void:
	if d < 0.0:
		return
	var y := func(q: float) -> float: return lerpf(1.40, 1.34, clampf((q - 1.50) / 0.92, 0.0, 1.0)) if q > 1.5 else 1.40
	var p := M.part(S, 2)
	var n := Vector3(0, s, 0.05).normalized()
	var soot: Array = []
	var rim: Array = []
	var hole: Array = []
	for k in 11:
		var h := FX.hs(k, seed)
		var a := TAU * (k + 0.45 * (FX.hs(k, seed + 9.0) - 0.5)) / 11.0
		var e := Vector2(cos(a) * 1.45 + 0.30 * sin(a), sin(a) * 0.95) * (0.62 + 0.75 * h if k % 2 == 0 else 0.95 + 0.35 * h)
		var pt := func(f: float, o: float) -> Vector3: return Vector3(x + e.x * r * f, s * (float(y.call(z + e.y * r * f)) + o), z + e.y * r * f)
		soot.append(pt.call(1.7 + 0.9 * h, 0.050))
		rim.append(pt.call(1.0 + 0.10 * h, 0.054))
		hole.append(pt.call(0.90, 0.058))
	M.dpoly(p, Bd, soot, Color(0.03, 0.03, 0.035, 0.55), n)
	M.dpoly(p, Bd, rim, Color8(70, 74, 82), n)
	M.dpoly(p, Bd, hole, Color8(9, 9, 11), n)
	var hot := exp(-0.55 * d)
	for k in 11:      # curled petals of armour round the hole
		var a: Vector3 = rim[k]
		var b: Vector3 = rim[(k + 1) % 11]
		var h := FX.hs(k, seed + 5.0)
		if h > 0.35:
			var c := Vector3(x, a.y, z)
			var u := (((a + b) * 0.5) - c).normalized()
			M.prism(M.part(S, 2), Bd, [a, b, (a + b) * 0.5 + u * (0.05 + 0.10 * h) + Vector3(0, s * (0.07 + 0.12 * h), 0)], Vector3(0, s * 0.012, 0), C.rp([C.TAN, C.PODD, C.CREAM][k % 3]))
		if hot > 0.06:
			M.dline(p, Bd, hole[k], hole[(k + 1) % 11], Color(1.0, 0.35 + 0.35 * hot, 0.10 + 0.25 * hot * hot, 1.0).lerp(Color8(40, 30, 28), 1.0 - hot))
## Loose plates thrown from place c (scene at time of the hit), sliding back with the ground.
static func scraps(S: Array, T: Dictionary, c: Vector3, dir: Vector3, d: float, n: int, seed: float, back: Vector3, size := 1.0) -> void:
	if d < 0.0:
		return
	for i in n:
		var h := FX.hs(i, seed)
		var h2 := FX.hs(i, seed + 7.0)
		var a := h * TAU
		var v := dir * (2.0 + 3.5 * h2) + Vector3(cos(a), sin(a), 0) * 2.2 * h + Z * (2.2 + 3.6 * h)
		var b := R.bounce(c, v, d, 0.03, 0.4, 0.28, h * 6.0, 13.0)
		var p: Vector3 = (b[0] as Vector3) + back
		if p.length() > 15.0:
			continue
		var u: Vector3 = (b[1] as Vector3).normalized()
		var w := u.cross(Vector3(0.3, 0.2, 1)).normalized()
		var s := (0.09 + 0.15 * h2) * size
		M.prism(M.part(S, 1), T, [p - u * s - w * s * 0.6, p + u * s - w * s * 0.7, p + u * s * 0.8 + w * s * 0.6, p - u * s * 0.9 + w * s * 0.5], u.cross(w) * 0.03, C.rp([C.CREAM, C.TAN, C.PODD][i % 3]))
