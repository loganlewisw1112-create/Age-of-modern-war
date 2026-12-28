extends RefCounted
## Story "land": the frigate comes down on its lift jets, takes its weight on eight legs, lowers the great ramp, and the column drives out.
## The ship never moves in this file: the ground does (place(t)). Points of the ground are given as if the ship already stood on it.
const V = preload("film.gd")
const BE = preload("belly.gd")
const PM = preload("../blackline_study/pairmove.gd")
const RIG = preload("../blackline_study/rig.gd")
const BM = preload("../blackline_study/blackline_model.gd")
const NI = preload("../blackline_study/nightline.gd")
const MD = preload("../blackline_study/mastodon.gd")
const H = BE.H
const F = BE.F
const K = BE.K
const M = BE.M
const B = BE.B
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)
const XX := Vector3(1, 0, 0)
const GND := -48.0
const FD := -34.0
const TT := 11.0                     # the pads touch
const E0 := 2.2                      # how far the legs give
const TR := 16.0                     # the ramp starts to come down
const TP := 21.6                     # the end pieces start to slide
const TG := 25.2                     # the first vehicles go
const JX := [69.0, 1.0, -67.0, -135.0]      # lift jets, both sides
const LX := [103.0, 35.0, -33.0, -101.0]
const DU := Color(0.60, 0.50, 0.375)
const SUN := [32.0, 2.6]
static var shot := {}

static func shots() -> Array: return [
	{"name": "a_descend", "t0": 0.0, "t1": 10.4, "shadow": [Vector3(0, 0, -20), 300.0, 7000], "sun": SUN, "amb": 0.36, "land": 0.00022},
	{"name": "b_touch", "t0": 8.0, "t1": 14.6, "shadow": [Vector3(100, 50, -36), 80.0, 7000], "sun": SUN, "amb": 0.36, "land": 0.00022},
	{"name": "c_ramp", "t0": 15.6, "t1": 25.0, "shadow": [Vector3(110, 0, -36), 90.0, 7000], "sun": SUN, "amb": 0.40, "land": 0.00022},
	{"name": "d_inside", "t0": 23.6, "t1": 30.6, "shadow": [Vector3(100, 0, -36), 80.0, 7000], "sun": SUN, "amb": 0.34, "land": 0.00022},
	{"name": "e_column", "t0": 34.6, "t1": 45.4, "shadow": [Vector3(130, 0, -36), 85.0, 7000], "sun": SUN, "amb": 0.40, "land": 0.00022},
	{"name": "f_wide", "t0": 54.0, "t1": 64.0, "shadow": [Vector3(90, 0, -20), 340.0, 8000], "sun": SUN, "amb": 0.36, "land": 0.00022},
	{"name": "chk", "t0": 10.0, "t1": 50.0, "shadow": [Vector3.ZERO, 10.0]},
]
static func camera(sh: Dictionary, t: float) -> Dictionary:
	var u: float = (t - sh.t0) / (sh.t1 - sh.t0)
	var e := smoothstep(0.0, 1.0, u)
	var o := ground(t)
	match String(sh.name):
		"a_descend":
			var k := pow(high(t) / high(0.0), 0.85)
			return {"eye": Vector3(395, 210, GND + 5.0) + o, "at": Vector3(395, 210, GND + 5.0) + o + (Vector3(20, 0, -14) + Vector3(-60, 0, high(0.0) * 0.72) * k - Vector3(395, 210, GND + 5.0)), "fov": 72.0}
		"b_touch": return {"eye": Vector3(143, 101, GND + 2.6) + o, "at": Vector3(101, 56, GND + 9.5) + Vector3(0, 0, 0.16 * high(t)) + o, "fov": 66.0}
		"c_ramp": return {"eye": Vector3(193, 25, GND + 10.0).lerp(Vector3(184, 23, GND + 7.0), e), "at": Vector3(104, 0, -39.0).lerp(Vector3(112, 0, -41.0), e), "fov": 54.0}
		"d_inside": return {"eye": Vector3(53.4, 3.9, FD + 6.4).lerp(Vector3(55.0, 3.9, FD + 6.0), e), "at": Vector3(100, -1.0, FD - 5.0), "fov": 76.0}
		"e_column": return {"eye": Vector3(163, 23.5, GND + 2.0).lerp(Vector3(166, 22.0, GND + 2.4), e), "at": Vector3(116, 1.0, -42.0).lerp(Vector3(130, 3.0, -44.0), e), "fov": 62.0}
		"f_wide": return {"eye": Vector3(318, 118, -34).lerp(Vector3(392, 196, 40), e), "at": Vector3(150, 0, -22).lerp(Vector3(160, 0, -32), e), "fov": 58.0}
	return {"eye": Vector3(300, 0, 100), "at": Vector3.ZERO, "fov": 50.0}

# ------------------------------------------------------------ coming down
static func high(t: float) -> float:      # metres the ship is above where it will stand
	var a := TT - t
	if a > 0.0: return E0 + 1.6 * a + 1.75 * a * a
	return (E0 + (1.6 * E0 - 1.6) * -a) * exp(1.6 * a)
static func ahead(t: float) -> float:
	var a := maxf(TT - 1.5 - t, 0.0)
	return 0.95 * a * a
static func ground(t: float) -> Vector3: return Vector3(ahead(t), 0, -high(t))      # where the ground is now, seen from the ship
static func push(t: float) -> float:      # lift jets, 0..1
	if t < TT: return 0.62 + 0.30 * smoothstep(TT - 8.0, TT - 2.5, t) - 0.22 * smoothstep(TT - 1.6, TT, t)
	return 0.70 * (1.0 - smoothstep(TT + 0.7, TT + 2.6, t))

# ------------------------------------------------------------ what never moves
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func scenery(_kind: String) -> Array:
	var S: Array = []
	BE.start(V.T)
	BE.TAN = false
	F.build(S, V.T, {"door": 0.0, "thrust": 0.0, "ramp": 1.0, "legs": 1.0, "tower": "", "ships": false})
	BE.hole(S, S.size(), BE.HX - 0.4, BE.FWD + 0.4, 17.0, -33.0)
	BE.front(S, BE.CE)
	BE.ceiling(S, BE.D0, BE.FWD, -34.0, 34.0)
	for s: float in [-1.0, 1.0]:
		BE.wallx(S, BE.D0, BE.FWD, s * 34.4, BE.CE)
		BE.deck(S, BE.D0, BE.D1, minf(s * BE.DW, s * 34.0), maxf(s * BE.DW, s * 34.0))
	for i in 3: BE.doors(S, i, 0.0)
	BE.lidless(S, BE.CE)
	BE.crates(S)
	for s: float in [-1.0, 1.0]:
		for x: float in LX: _well(S, x, s)
		for x: float in JX: _jet(S, x, s)
	return S
static func low(x: float, s: float, off: float) -> Array:      # a point on the lower side of the hull: [place, out, up along the side]
	var n := Vector3(0, -s * 0.682, -0.731)
	return [q(x, s * 49.5, -22.4) + n * off, n, Vector3(0, -s * 0.731, 0.682)]
static func _well(S, x: float, s: float) -> void:      # leg bay with its two doors swung out, as in belly.gd leg()
	var pt := M.part(S)
	var w := low(x, s, 0.35)
	var c: Vector3 = w[0]
	var n: Vector3 = w[1]
	var hu: Vector3 = w[2] * 11.5
	K.fc(pt, V.T, [c - XX * 9.0 - hu, c + XX * 9.0 - hu, c + XX * 9.0 + hu, c - XX * 9.0 + hu], c - n * 9.0, F.BK)
	for e: float in [-1.0, 1.0]:
		F.slab(pt, V.T, [c + XX * e * 9.0 - hu, c + XX * e * 9.0 + hu, c + XX * e * 11.0 + hu * 0.96 + n * 8.6, c + XX * e * 11.0 - hu * 0.96 + n * 8.6], XX * e * 0.7, F.N1)
		F.bar(pt, V.T, c + XX * e * 9.1 - hu + n * 0.2, c + XX * e * 9.1 + hu + n * 0.2, 0.9, n, F.HAZ)
		F.bar(pt, V.T, c + XX * e * 8.6 + hu * 0.97 * e + n * 0.05, c - XX * e * 8.6 + hu * 0.97 * e + n * 0.05, 0.5, n, H.WARM)
	BE.rod(pt, q(x, s * 47.5, -23.0) - XX * 3.4, q(x, s * 47.5, -23.0) + XX * 3.4, 2.1, F.BK, 20)
	for e: float in [-1.0, 1.0]: BE.rod(pt, q(x + e * 8.0 - 0.9, s * 43.6, -28.6), q(x + e * 8.0 + 0.9, s * 43.6, -28.6), 1.2, F.BK, 16)
static func jax(s: float) -> Vector3: return Vector3(0, -s * 0.26, -0.966)
static func jat(x: float, s: float) -> Vector3: return low(x, s, 0.0)[0] + jax(s) * 6.4
static func _jet(S, x: float, s: float) -> void:      # lift jet let down out of the lower side, between the legs; blows down and a little outward
	var pt := M.part(S)
	var w := low(x, s, 0.35)
	var c: Vector3 = w[0]
	var hu: Vector3 = w[2] * 7.2
	K.fc(pt, V.T, [c - XX * 7.0 - hu, c + XX * 7.0 - hu, c + XX * 7.0 + hu, c - XX * 7.0 + hu], c - w[1] * 9.0, F.BK)
	for e: float in [-1.0, 1.0]:
		F.bar(pt, V.T, c + XX * e * 7.3 - hu * 1.05, c + XX * e * 7.3 + hu * 1.05, 0.8, w[1], F.HAZ)
	var ax := jax(s)
	var o := low(x, s, 0.0)[0] as Vector3
	K.ring(pt, V.T, o, ax, 4.3, -2.0, 4.3, 3.0, F.N1, false, 28)
	K.ring(pt, V.T, o, ax, 4.3, 3.0, 3.6, 3.4, F.BK, false, 28)
	K.ring(pt, V.T, o, ax, 3.2, 3.2, 4.1, 6.4, F.N2, false, 28)
	K.ring(pt, V.T, o, ax, 4.1, 6.4, 3.8, 6.4, F.MT, false, 28)
	K.ring(pt, V.T, o, ax, 3.8, 6.4, 2.4, 3.4, F.BK, true, 28)
	B.disc(pt, V.T, o + ax * 3.5, ax, 2.4, Color8(40, 46, 56), 24)
	for k in 10:
		var a := TAU * k / 10.0
		var y := ax.cross(XX).normalized()
		var d := XX * cos(a) + y * sin(a)
		BE.rod(pt, o + ax * 3.0 + d * 4.0, o + ax * 6.0 + d * 4.05, 0.16, F.MT, 6)

# ------------------------------------------------------------ legs
static func _leg(S, x: float, s: float, e: float) -> void:      # e = metres the pad hangs lower than when the ship stands
	var pt := M.part(S)
	var top := q(x, s * 47.5, -23.0)
	var foot := q(x, s * 57.5, GND + 1.9 - e)
	var d := (foot - top).normalized()
	var L := 25.2
	BE.rod(pt, top, top + d * L * 0.60, 1.95, F.N2, 24)
	for t: float in [0.16, 0.34, 0.585]: BE.rod(pt, top + d * (L * t - 0.5), top + d * (L * t + 0.5), 2.25, F.BK if t < 0.5 else BE.I.YEL, 24)
	BE.rod(pt, top + d * L * 0.60, foot, 1.3, H.SHUT, 22)
	var kn := top + d * L * 0.55
	for g: float in [-1.0, 1.0]:
		var p := q(x + g * 8.0, s * 43.6, -28.6)
		BE.rod(pt, p, p.lerp(kn, 0.62), 0.85, F.N1, 16)
		BE.rod(pt, p.lerp(kn, 0.62), kn, 0.56, H.SHUT, 14)
		B.cable(pt, V.T, [top + d * 4.0 + XX * g * 2.1, top + d * L * 0.4 + XX * g * 3.4, top + d * L * 0.62 + XX * g * 2.0], 0.22, H.RUB, 7)
	var z := GND - e
	BE.rod(pt, foot - UP * 0.9, foot + UP * 0.9, 1.9, F.BK, 20)
	K.ring(pt, V.T, Vector3(foot.x, foot.y, z), UP, 6.6, -0.6, 6.6, 0.55, F.N1, false, 28)
	K.ring(pt, V.T, Vector3(foot.x, foot.y, z), UP, 6.6, 0.55, 2.0, 1.7, F.N2, false, 28)
	for i in 8:
		var w := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0)
		BE.rod(pt, foot + w * 1.7 - UP * 0.2, Vector3(foot.x, foot.y, z + 0.7) + w * 5.9, 0.32, F.BK, 8)
static func legs(t: float) -> void:
	V.tag = "legs"
	var e := snappedf(clampf(high(t), 0.0, E0), 0.02)
	for s: float in [-1.0, 1.0]:
		var id := V.piece("leg %d %.2f" % [s, e], func(S: Array) -> void: _leg(S, 0.0, s, e))
		for x: float in LX: V.put(id, V.at(Vector3(x, 0, 0)))

# ------------------------------------------------------------ the ground
static func _soil() -> Array:
	var c := Color8(128, 113, 90)
	return [c.darkened(0.58), c.darkened(0.34), c.darkened(0.14), c, c.lightened(0.06), c.lightened(0.14)]
static func _land(S) -> void:
	var rp := _soil()
	var pt := M.part(S)
	var a := 60.0
	for sz: float in [60.0, 240.0, 960.0, 3840.0]:      # finer near the ship
		var m := 10 if sz == 60.0 else 6
		for i in range(-m, m):
			for j in range(-m, m):
				if sz > 60.0 and absf((i + 0.5) * sz) < a and absf((j + 0.5) * sz) < a: continue
				var p := Vector3(i * sz, j * sz, GND)
				K.fc(pt, V.T, [p, p + XX * sz, p + (XX + N) * sz, p + N * sz], p - UP * 9.0, rp, {"edge": false})
		a = m * sz
		if sz == 60.0: a = 600.0
	for f in pt.f:
		f["soil"] = true
		f["nocast"] = true
	F.rng.seed = 11
	var st := M.part(S)
	for i in 420:
		var w := F.rr(0, TAU)
		var d := F.rr(40.0, 520.0)
		var c := Vector3(100.0 + d * cos(w), d * sin(w), GND)
		if absf(c.y) < 24.0 + maxf(0.0, c.x - 140.0) * 0.32 and c.x > 60.0: continue
		if absf(absf(c.y) - 57.5) < 9.5 and c.x > -112.0 and c.x < 114.0: continue
		var h := F.rr(0.25, 1.3) * (1.8 if i % 9 == 0 else 1.0)
		var u := F.rr(0, TAU)
		F.blk(st, V.T, c - UP * h * 0.25, Vector3(cos(u), sin(u), 0) * h * 1.3, Vector3(-sin(u), cos(u), 0) * h, UP * h * 0.85, rp, F.rr(0.45, 0.7))
	for f in st.f: f["soil"] = true
static func soil(t: float) -> void:
	V.tag = "ground"
	V.put(V.piece("ground", func(S: Array) -> void: _land(S)), V.at(ground(t)))

# ------------------------------------------------------------ dust
static func dust(t: float) -> void:
	var fine := 0.045
	var n1 := int(floor(minf(t, TT + 1.8) / fine))
	var n0 := int(ceil(maxf(t - 11.0, 0.0) / fine))
	for n in range(n0, n1 + 1):      # blown out in a low flat sheet by the jets, slowed by the air, then it hangs and thins
		var tb := n * fine
		var hb := high(tb)
		var k := push(tb) * smoothstep(62.0, 14.0, hb)
		if k < 0.02: continue
		var a := t - tb
		var j := n % 8
		var s := -1.0 if j < 4 else 1.0
		var w := (V.hs(n, 1.0) - 0.5) * 4.6
		var d := Vector3(sin(w), -s * cos(w), 0)
		var v0 := (20.0 + 30.0 * V.hs(n, 2.0)) * (0.35 + 0.65 * k)
		var r := 5.0 + v0 * (1.0 - exp(-a * 0.62)) / 0.62
		var up := 1.4 + (1.6 + 5.4 * V.hs(n, 3.0)) * (1.0 - exp(-a * 0.5)) / 0.5 * 0.75
		var p := Vector3(JX[j % 4], -s * 55.0, GND + up) - ground(tb) + d * r
		p.z = GND + up
		var rad := 3.4 + 7.6 * pow(a, 0.75) * (0.7 + 0.6 * V.hs(n, 4.0))
		V.dust(p + ground(t), rad, Color(DU.r, DU.g, DU.b, 0.95 * k * smoothstep(0.0, 0.35, a) * exp(-a / 3.6) * (1.0 - smoothstep(8.0, 11.0, a))), n)
	for i in 8:      # each pad presses a ring of dust out from under itself
		var a := t - TT
		if a <= 0.0 or a > 5.0: continue
		var c := Vector3(LX[i % 4], 57.5 * (1.0 if i < 4 else -1.0), GND)
		for m in 22:
			var w := TAU * (m + V.hs(m, i)) / 22.0
			var r := 6.0 + 9.0 * (0.6 + 0.8 * V.hs(m, i + 9.0)) * (1.0 - exp(-a * 1.7))
			V.dust(c + Vector3(cos(w) * r, sin(w) * r, 0.5 + 1.3 * a * V.hs(m, i + 4.0)) + ground(t), 1.3 + 2.4 * sqrt(a), Color(DU.r, DU.g, DU.b, 0.75 * smoothstep(0.0, 0.12, a) * exp(-a / 1.9)), 300 + i * 22 + m)
	var a := t - TP - 3.0      # the end pieces reach the ground
	if a > 0.0 and a < 4.0:
		for m in 46:
			var x := 137.4 + (0.3 + 3.2 * V.hs(m, 5.0)) * (1.0 - exp(-a * 2.2))
			V.dust(q(x, -14.5 + 29.0 * V.hs(m, 6.0), GND + 0.3 + 0.7 * a * V.hs(m, 7.0)), 0.7 + 1.3 * sqrt(a), Color(DU.r, DU.g, DU.b, 0.6 * smoothstep(0.0, 0.1, a) * exp(-a / 1.4)), 600 + m)

# ------------------------------------------------------------ jets
static func jets(t: float) -> void:
	var k := push(t)
	if k < 0.01: return
	var i := 0
	for s: float in [-1.0, 1.0]:
		for x: float in JX:
			var kk := k * (1.0 + 0.04 * sin(t * 9.0 + i * 1.9))
			V.flame(jat(x, s) - jax(s) * 2.2, jax(s), 3.2, kk, t, 40 + i, Color(0.32, 0.56, 1.0), Color(0.80, 0.92, 1.0))
			V.lamp(jat(x, s) + jax(s) * 5.0, 9.0, Color(0.45, 0.66, 1.0), kk * 1.1)
			i += 1

# ------------------------------------------------------------ the great ramp
static func fall(t: float) -> float: return BE.ang() * V.glide((t - TR) / 5.4, 0.2)
static func slide(t: float) -> float: return 16.0 * V.glide((t - TP) / 3.0, 0.25)
static func ramp(t: float) -> void:
	V.tag = "ramp"
	var a := snappedf(fall(t), 0.0004)
	var e := snappedf(slide(t), 0.04)
	V.put(V.piece("leaf %.2f" % e, func(S: Array) -> void: BE.leaf(S, 0.0, e)), Transform3D(Basis.IDENTITY, Vector3(BE.HX, 0, FD)) * Transform3D(Basis(N, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(-BE.HX, 0, -FD)))
	V.tag = "rams"
	V.put(V.piece("rams %.4f" % a, func(S: Array) -> void: BE.rams(S, a)), Transform3D.IDENTITY)
	for i in 12:      # locks let go
		var s := -1.0 if i % 2 else 1.0
		V.vapour(q(76.0 + int(i / 2.0) * 8.4, s * 16.6, -36.6), Vector3(0, -s * 0.5, -1.0), t - TR + 0.25 - 0.03 * i, 1.4, i, 1.1, 1.3)
	if t > TR - 0.8 and t < TP + 3.4:      # amber lamps turn while it moves
		for i in 4:
			var ph := fposmod(t * 1.3 + i * 0.25, 1.0)
			var k := 0.25 + 0.75 * pow(maxf(0.0, cos(TAU * ph)), 3.0)
			var p := q([74.0, 120.6][i % 2], (1.0 if i < 2 else -1.0) * 17.3, -36.9)
			V.beacon(p, Color(1.0, 0.58, 0.12), k, 1.2)
			V.lamp(p, 3.5, Color(1.0, 0.55, 0.14), 0.7 * k)

# ------------------------------------------------------------ the column
static func prof(x: float) -> float:      # top of deck, ramp and ground
	if x <= BE.HX: return FD
	var a := BE.ang()
	var z := FD - (x - BE.HX) * tan(a)
	if x > BE.HX + 48.0: z -= 0.53 * clampf((x - BE.HX - 48.0) / 1.57, 0.0, 1.0)
	return maxf(GND, z)
static func across(x: float, v0: float) -> float:
	var g := maxf(0.0, x - 145.0)
	var v := v0 + signf(v0) * 0.17 * g * g / (g + 60.0)
	return lerpf(signf(v0) * 29.2, v, smoothstep(52.5, 74.0, x)) if v0 != 0.0 else 0.0
static var ROAD := {}
static func road(v0: float) -> PackedFloat32Array:      # metres along the way at every quarter metre of x, counted from x = 66
	if ROAD.has(v0): return ROAD[v0]
	var o := PackedFloat32Array()
	var s := 0.0
	for i in 3200:
		var x := -60.0 + i * 0.25
		o.append(s)
		s += Vector3(0.25, across(x + 0.25, v0) - across(x, v0), prof(x + 0.25) - prof(x)).length()
	var z := o[int(126 / 0.25)]
	for i in o.size(): o[i] -= z
	ROAD[v0] = o
	return o
static func xof(v0: float, s: float) -> float:
	var o := road(v0)
	var i := clampi(o.bsearch(s) - 1, 0, o.size() - 2)
	return -60.0 + 0.25 * (i + (s - o[i]) / maxf(o[i + 1] - o[i], 0.001))
static func run(a: float) -> float:      # metres driven a seconds after setting off: 5 m/s on the ramp, 8 m/s in the open
	if a <= 0.0: return 0.0
	var d := 0.5 * 1.25 * minf(a, 4.0) * minf(a, 4.0)
	if a > 4.0: d += 5.0 * (a - 4.0)
	if a > 17.0: d += 0.25 * minf(a - 17.0, 6.0) * minf(a - 17.0, 6.0) + maxf(0.0, a - 23.0) * 3.0
	return d
const KINDS := {"mbt": [2.6, 0.0], "ifv": [2.2, 0.0], "mastodon": [4.2, -1.85], "nightline": [3.29, -0.34]}      # half the length that rests on the ground, its middle
static func column() -> Array:      # [kind, lane, gap to the front, sets off]
	var o: Array = []
	for i in 7: o.append(["mbt" if i < 4 else "ifv", -9.8, i * 11.5, TG + 0.5 + i * 1.3])
	for i in 5: o.append(["mastodon", 0.0, 1.5 + i * 15.5, TG + i * 1.9])
	for i in 7: o.append(["nightline", 9.8, i * 11.0, TG + 1.1 + i * 1.3])
	return o
static func stand(c: Array, t: float) -> Dictionary:      # where a vehicle is and how it lies on the way
	var s: float = run(t - c[3]) - c[2]
	var x := xof(c[1], s)
	var L: float = KINDS[c[0]][0]
	var m: float = KINDS[c[0]][1]
	var dy := -(across(x + 1.0, c[1]) - across(x - 1.0, c[1])) * 0.5
	var c0 := 1.0 / sqrt(1.0 + dy * dy)
	var zf := prof(x + (m + L) * c0)
	var zb := prof(x + (m - L) * c0)
	var th := atan2(zf - zb, 2.0 * L)
	var z := -1e9
	var pts: Array = [-L, L] if c[0] in ["mastodon", "nightline"] else [-L, -L * 0.75, -L * 0.5, -L * 0.25, 0.0, L * 0.25, L * 0.5, L * 0.75, L]
	for e: float in pts: z = maxf(z, prof(x + (m + e) * c0) - (m + e) * tan(th))
	var X := Transform3D(Basis(UP, atan2(dy, 1.0)) * Basis(N, -th), q(x, across(x, c[1]), z))
	var ac := (run(t - c[3] + 0.1) - 2.0 * run(t - c[3]) + run(t - c[3] - 0.1)) / 0.01
	return {"X": X, "s": s + c[2], "x": x, "v": (run(t - c[3] + 0.05) - run(t - c[3] - 0.05)) / 0.1, "ac": ac}
static func body(S: Array, k: String) -> void:
	match k:
		"mastodon":
			var W: Array = []
			for i in 4: MD.pod(W, V.T, Vector3.ZERO, 0.0, true, i < 2)
			var o: Array = []
			MD.mastodon(o, V.T, {"hk": 2, "lamp": 1.0})
			S.append_array(o.slice(W.size()))
		"nightline": NI.nightline(S, V.T, {"lamp": 1.0, "skip": ["wheel0", "wheel1", "wheel2", "wheel3"]})
static func vehicle(c: Array, n: int, t: float) -> void:
	var w := stand(c, t)
	if w.x < 42.0: return
	V.tag = "%s %d" % [c[0], n]
	var X: Transform3D = w.X
	var on := smoothstep(0.0, 3.0, float(w.v))
	match String(c[0]):
		"mbt", "ifv":
			var p := posmod(int(round(float(w.s) / 2.345 * 24.0)), 24)
			var k: String = c[0]
			var id := V.piece("%s %d" % [k, p], func(S: Array) -> void:
				BE.G.U1.P.a = {"ph": p * 2.345 / 24.0}
				(BE.G.VEH[k] as GDScript).call(k, S, V.T, {})
				BE.G.U1.P.a = {})
			V.put(id, Transform3D(X.basis * Basis(N, -0.010 * float(w.ac)), X.origin + X.basis.z * (0.012 * on * sin(t * 21.0 + n))))
		"mastodon":
			var ph := posmod(int(round(float(w.s) / (TAU * MD.WR) * 48.0)), 48)
			for i in 4:
				var sd := -1.0 if i % 2 == 0 else 1.0
				var id := V.piece("pod %d %d" % [i, ph], func(S: Array) -> void: MD.pod(S, V.T, Vector3(MD.FX if i < 2 else MD.RX, sd * MD.WY, MD.WR), 0.0, true, i < 2, -TAU * ph / 48.0))
				V.put(id, X)
			var f := Transform3D(Basis(N, -0.016 * float(w.ac) + 0.006 * on * sin(t * 5.3 + n)) * Basis(XX, 0.008 * on * sin(t * 4.1 + n * 2.0)), Vector3(0, 0, 0.03 * on * sin(t * 6.7 + n)))
			V.put(V.piece("mastodon", func(S: Array) -> void: body(S, "mastodon")), X * f)
		"nightline":
			var ph := posmod(int(round(float(w.s) / (TAU * NI.WR) * 32.0)), 32)
			for i in 2:
				var sd := -1.0 if i % 2 == 0 else 1.0
				var id := V.piece("wheel %d %d" % [i, ph], func(S: Array) -> void: NI._wheel(S, V.T, Vector3(NI.FX, sd * NI.WY, NI.WR), 0.0, {"spin": TAU * ph / 32.0}, i))
				V.put(id, X)
				V.put(id, X * V.at(Vector3(NI.RX - NI.FX, 0, 0)))
			var f := Transform3D(Basis(N, -0.012 * float(w.ac) + 0.005 * on * sin(t * 6.9 + n)), Vector3(0, 0, 0.015 * on * sin(t * 8.3 + n) + 0.11 * smoothstep(56.0, 64.0, float(w.x)) * (1.0 - smoothstep(130.0, 142.0, float(w.x)))))      # stands taller on its springs over the ramp, or its long belly scrapes the hinge and the step
			V.put(V.piece("nightline", func(S: Array) -> void: body(S, "nightline")), X * f)
	if float(w.x) > 128.0:      # dust from the rear wheels, once they are on the ground
		for m in 22:
			var tb := (floorf(t / 0.13) - m) * 0.13
			var b := stand(c, tb)
			var bx: float = b.x + KINDS[c[0]][1] - KINDS[c[0]][0]
			if bx < 137.5: continue
			var a := t - tb
			var sd := -1.0 if (int(round(tb / 0.13)) % 2) else 1.0
			var i := int(round(tb / 0.13)) * 31 + n * 7
			var o: Vector3 = (b.X as Transform3D) * Vector3(KINDS[c[0]][1] - KINDS[c[0]][0] - 0.8 - 1.5 * a, sd * (2.4 if c[0] == "mastodon" else 1.4) * (1.0 + 0.35 * a), 0.3)
			V.dust(Vector3(o.x, o.y, GND + 0.35 + 0.85 * a), 0.55 + 1.35 * a, Color(DU.r, DU.g, DU.b, 0.62 * clampf(float(b.v) / 7.0, 0.0, 1.0) * smoothstep(0.0, 0.2, a) * (1.0 - a / 2.9)), absi(i))
static func marks(t: float) -> void:      # tracks pressed into the soil behind the first vehicle of each lane
	V.tag = "marks"
	var C := column()
	for l: Array in [[0, 1.5, 0.62], [7, 2.5, 0.95], [12, 1.19, 0.34]]:
		var c: Array = C[l[0]]
		var end: float = float(stand(c, t).x) + KINDS[c[0]][1] - KINDS[c[0]][0]
		var i := 0
		while true:
			var x := 139.0 + i * 3.0
			if x + 3.0 > end or i > 160: break
			var id := V.piece("mark %d %d" % [l[0], i], func(S: Array) -> void:
				var pt := M.part(S)
				var dy := (across(x + 3.0, c[1]) - across(x, c[1])) / 3.0
				for e: float in [-1.0, 1.0]: BE.strip(pt, q(x, across(x, c[1]) + e * l[1], GND + 0.02), q(x + 3.02, across(x + 3.02, c[1]) + e * l[1], GND + 0.02), l[2], UP, Color8(96, 84, 66)))
			V.put(id, Transform3D.IDENTITY)
			i += 1

# ------------------------------------------------------------ robots and marshals
static func squads(t: float) -> void:
	const SP := 2.1
	const CY := 0.92
	for g in 2:
		for i in 6:
			var x := 73.0 + SP * (t - TP - 3.6) - int(i / 2.0) * 2.3 - g * 9.5
			if x < 53.5: continue
			var v := 5.75 + (0.5 if i % 2 else -0.5) * 1.25
			if g == 1: v = -v
			var ph := posmod(int(floor((t / CY + (0.5 if i % 2 else 0.0) + int(i / 2.0) * 0.13) * 24.0)), 24)
			var sl := 1 if x > BE.HX and prof(x) > GND + 0.3 else 0
			V.tag = "robot %d" % (g * 6 + i)
			V.put(V.piece("robot %d %d" % [ph, sl], func(S: Array) -> void: _walk(S, ph / 24.0, SP, CY, -tan(BE.ang()) * sl)), V.at(q(x, v, prof(x))))
static func _walk(S, p: float, v: float, cyc: float, slope: float) -> void:
	var o: Dictionary = BM.low_ready()
	var l := PM.gait(p, -0.11, v, cyc, 0.58)
	var r := PM.gait(p + 0.5, 0.11, v, cyc, 0.58)
	var c := cos(TAU * p)
	for w: Array in [["fl", l], ["fr", r]]:
		var f: Vector3 = w[1][0]
		o[w[0]] = f + Vector3(0, 0, f.x * slope)
		o[w[0] + "pitch"] = w[1][1]
		o[w[0] + "yaw"] = 0.0
	o["pel"] = Vector3(0.02, 0, 1.075 - 0.018 * cos(2.0 * TAU * (p - 0.05)))
	o["pyaw"] = 0.10 * c
	o["cyaw"] = 0.05 - 0.09 * c
	o["cpitch"] = -0.08
	RIG.build(S, V.T, RIG.full(o))
static func _marshal(S, k: float) -> void:      # both lit wands beckon: up and forward, then back over the shoulders
	var keep := [H.VI.UN, H.VI.HM]
	var c: Array = H.CLOTH["yellow"]
	var rp: Array = [0.26, 0.46, 0.70, 0.92, 1.12, 1.45].map(func(g): return Color8(int(minf(c[0] * g, 255)), int(minf(c[1] * g, 255)), int(minf(c[2] * g, 255))))
	H.VI.UN = rp
	H.VI.HM = rp
	var a := lerpf(0.25, 1.75, k)
	var dir := Vector3(cos(a), 0, sin(a))
	var o := {"rifle": false, "root": Transform3D.IDENTITY}
	o["root"] = H.VI.place(0.0, Vector3.ZERO)
	for s: float in [-1.0, 1.0]: o["rh" if s > 0.0 else "lh"] = {"p": Vector3(lerpf(0.42, 0.16, k), s * 0.32, lerpf(1.46, 1.74, k)), "x": dir, "z": Vector3(-sin(a), 0, cos(a)), "curl": 0.7}
	H.VI.build(S, V.T, H.VI.full(o))
	var W := [Color(1.0, 0.45, 0.12), Color(1.0, 0.45, 0.12), Color(1.0, 0.5, 0.15), Color(1.0, 0.55, 0.2), Color(1.0, 0.6, 0.25), Color(1.0, 0.7, 0.35)]
	for s: float in [-1.0, 1.0]:
		var p := Vector3(lerpf(0.42, 0.16, k), s * 0.32, lerpf(1.46, 1.74, k))
		B.rod(M.part(S, 6), V.T, p + dir * 0.06, p + dir * 0.46, 0.028, W, 6)
	H.VI.UN = keep[0]
	H.VI.HM = keep[1]
static func marshals(t: float) -> void:
	if t < 30.0: return
	for i in 2:
		V.tag = "marshal %d" % i
		var k := snappedf(0.5 - 0.5 * cos(TAU * (t * 0.95 + i * 0.4)), 0.05)
		V.put(V.piece("marshal %.2f" % k, func(S: Array) -> void: _marshal(S, k)), Transform3D(Basis(UP, PI + (0.25 if i else -0.25)), q(143.5, 16.6 if i else -16.6, GND)))

static func frame(sh: Dictionary, t: float) -> void:
	if sh.name != "chk": soil(t)
	legs(t)
	jets(t)
	ramp(t)
	if sh.name != "chk": dust(t)
	if t > 14.0:
		var C := column()
		for i in C.size(): vehicle(C[i], i, t)
		if sh.name != "chk": marks(t)
		if t > TP + 2.0: squads(t)
		marshals(t)
	if sh.name in ["c_ramp", "d_inside", "e_column"]:
		for x: float in [58.0, 82.0, 106.0]: for v: float in [-11.0, 11.0]: V.lamp(q(x, v, -23.0), 11.0, Color(1.0, 0.92, 0.80), 0.42)
