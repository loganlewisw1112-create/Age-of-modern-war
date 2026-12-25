extends RefCounted
## Belly deck of the war frigate, in the ship's own metres (x to the bow, v = -y out to port, z up).
## Scenes: bdeck (whole deck, lid off), bramp (great ramp seen from the ground), landed (whole ship on its legs), bdrop (launch bay over a planet),
## bhangar (down the Blackline hangar), bsteps (how the ramp folds out). Check only: bchk_ramp, bchk_drop, bchk_black.
const G = preload("garage.gd")
const BA = G.BA
const H = G.H
const M = G.M
const F = G.F
const I = G.I
const K = G.K
const B = G.B
const A = I.A
const MD = G.MD
const NI = preload("../blackline_study/nightline.gd")
const LI = preload("../blackline_study/lifeline.gd")
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)
const X := Vector3(1, 0, 0)
const FD := -34.0        # belly deck
const GF := -20.0        # garage floor
const CE := -20.7        # its underside
const GND := -48.0       # ground when landed
const HX := 72.0         # great ramp: hinge, two folds, half width
const L1 := 50.0
const L2 := 16.0
const RW := 15.0
const D0 := -28.0        # drop doors
const D1 := 52.0
const DW := 22.4
const AFT := -108.0      # Blackline hangar
const FWD := 122.0
const RX0 := -16.0       # drive ramp from the garage, starboard
const RX1 := 50.0
const RED := Color(1.0, 0.16, 0.10, 0.985)
const IN := PI * 0.5
static var T: Dictionary
static var MARK: Array = []
static var nv := 0
static var TAN := true      # pale cut edges on the floors

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: H.b(pt, x0, x1, v0, v1, z0, z1, rp, c)
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void: H.strip(pt, a, c, w, n, col)
static func ang() -> float: return 0.2040      # 11.7 degrees: the toes meet the ground
static func zr(x: float) -> float: return maxf(GND, FD - (x - HX) * tan(ang()) - (0.53 if x > HX + L1 * 0.979 else 0.0)) if x > HX else FD      # top of the great ramp
static func zg(x: float) -> float: return lerpf(GF, FD, clampf((x - RX0) / (RX1 - RX0), 0.0, 1.0))      # top of the garage ramp
static func who(S, x: float, v: float, z: float, yaw: float, col: String, pose := "stand") -> void:
	nv += 1
	mark("crew %d" % nv, S)
	H.crew(S, q(x, v, z), yaw, col, pose)
	mark("things", S)
static func bot(S, x: float, v: float, z: float, yaw: float, step := 0.0, slope := 0.0) -> void:
	nv += 1
	mark("robot %d" % nv, S)
	H.bot(S, q(x, v, z), yaw, step, slope)
	mark("things", S)
static func veh(S, k: String, x: float, v: float, z: float, yaw := 0.0, pitch := 0.0, a := {}) -> void:
	nv += 1
	mark("%s %d" % [k, nv], S)
	match k:
		"mastodon": MD.mastodon(S, M.sub(T, q(x, v, z), yaw, pitch), {"hk": 2, "lamp": 1.0}.merged(a, true))
		"nightline", "lifeline":
			var X0 := Transform3D(Basis(UP, yaw) * Basis(N, -pitch), q(x, v, z))
			var n0: int = S.size()
			if k == "nightline": NI.nightline(S, T, a)
			else: LI.lifeline(S, T, a)
			K.move(S, n0, X0)
		"juggernaut": G.J.juggernaut(S, M.sub(T, q(x, v, z), yaw), a)
		_: (G.VEH[k] as GDScript).call(k, S, M.sub(T, q(x, v, z), yaw, pitch), a)
	mark("things", S)
static var TPL := {}
static func park(S, k: String, x: float, v: float, z: float, yaw: float, bare := false) -> void:      # copy of a parked vehicle
	if not TPL.has(k):
		var P: Array = []
		match k:
			"mastodon": MD.mastodon(P, T, {"hk": 0, "lamp": 0.25})
			"nightline": NI.nightline(P, T, {"lamp": 0.25})
			"lifeline": LI.lifeline(P, T, {})
		TPL[k] = P
	nv += 1
	mark("%s %d" % [k, nv], S)
	var n0: int = S.size()
	for p in TPL[k]:
		var c: Dictionary = p.duplicate(true)
		if bare: c.dec = []
		S.append(c)
	K.move(S, n0, Transform3D(Basis(UP, yaw), q(x, v, z)))
	mark("things", S)
static func plank(pt, x0: float, x1: float, p: Vector2, e: Vector2, th: float, top: Array, low: Array) -> void:      # flat panel whose top runs from p to e in the (v, z) plane
	var d := (e - p).normalized()
	var n := Vector2(-d.y, d.x)
	if n.y < 0.0 or (absf(n.y) < 0.001 and n.x < 0.0): n = -n
	var k := [p, e, e - n * th, p - n * th]
	var c := (k[0] + k[2]) * 0.5 as Vector2
	var ref := q((x0 + x1) * 0.5, c.x, c.y)
	for i in 4: K.fc(pt, T, [q(x0, k[i].x, k[i].y), q(x1, k[i].x, k[i].y), q(x1, k[(i + 1) % 4].x, k[(i + 1) % 4].y), q(x0, k[(i + 1) % 4].x, k[(i + 1) % 4].y)], ref, [top, H.WD, low, H.WD][i])
	for x: float in [x0, x1]: K.fc(pt, T, k.map(func(w): return q(x, w.x, w.y)), ref, H.WD)

# ------------------------------------------------------------ the great ramp
static func leaf(S, a: float, e: float) -> void:      # a = how far it hangs down, e = metres the end piece has slid out (0..16)
	mark("great ramp", S)
	var n0: int = S.size()
	var pt := M.part(S)
	b(pt, 0.0, L1 - 1.0, -RW, RW, -0.45, -0.012, H.DKP, 0.0)
	BA.tiles(pt, 0.4, L1 - 1.0, -14.2, 14.2, 0.0, 2.5, H.DKP, H.DKQ, 3)
	b(pt, 0.4, L1 - 0.4, -14.6, 14.6, -1.7, -1.14, H.WD, 0.0)
	for s: float in [-1.0, 1.0]: b(pt, 0.4, L1 - 0.2, minf(s * 14.3, s * RW), maxf(s * 14.3, s * RW), -1.7, -0.45, H.WD, 0.0)
	var lip := q(L1 - 0.6, 0, -0.3)      # sloped lip from the deck down onto the end piece
	K.fc(pt, T, [q(L1 - 1.0, -14.3, 0), q(L1 + 0.6, -14.3, -0.47), q(L1 + 0.6, 14.3, -0.47), q(L1 - 1.0, 14.3, 0)], lip, I.STL)
	K.fc(pt, T, [q(L1 - 1.0, -14.3, -0.47), q(L1 + 0.6, -14.3, -0.47), q(L1 + 0.6, 14.3, -0.47), q(L1 - 1.0, 14.3, -0.47)], lip, H.WD)
	for v: float in [-14.3, 14.3]: K.fc(pt, T, [q(L1 - 1.0, v, 0), q(L1 + 0.6, v, -0.47), q(L1 - 1.0, v, -0.47)], lip, I.STL)
	b(pt, 0.2, L1 - 0.2, -16.5, 16.5, -2.2, -1.7, F.N1, 0.0)
	F.skin(pt, T, [q(0.2, -16.5, -2.3), q(L1 - 0.2, -16.5, -2.3), q(L1 - 0.2, 16.5, -2.3), q(0.2, 16.5, -2.3)], q(25, 0, 5), 13.0, 5.0, {"den": 0.5, "sink": 0.0, "pal": [F.N0, F.N0, F.N1, F.N2]})
	for k in 38: strip(pt, q(1.0 + k * 1.25, -14.0, 0.003), q(1.0 + k * 1.25, 14.0, 0.003), 0.13, UP, Color8(150, 156, 164))      # grip bars
	for v: float in [-4.8, 4.8]: for k in 8: strip(pt, q(1.5 + k * 6.2, v, 0.012), q(5.0 + k * 6.2, v, 0.012), 0.28, UP, G.WHITE)
	for s: float in [-1.0, 1.0]:
		b(pt, 0.4, L1 - 0.4, minf(s * 14.35, s * RW), maxf(s * 14.35, s * RW), 0.0, 0.6, I.YEL, 0.05)
		H.hazard(pt, q(0.5, s * 14.67, 0.6), q(L1 - 0.5, s * 14.67, 0.6), 0.6, UP)
		for k in 16: strip(pt, q(1.6 + k * 3.0, s * 14.34, 0.3), q(3.2 + k * 3.0, s * 14.34, 0.3), 0.16, N * s, H.WARM)
		H.hazard(pt, q(0.5, s * 15.01, -0.28), q(L1 - 0.5, s * 15.01, -0.28), 0.5, -N * s)
		for x: float in [26.0, 42.0]:      # lugs the rams pull on
			b(pt, x - 0.9, x + 0.9, minf(s * 14.6, s * 16.3), maxf(s * 14.6, s * 16.3), -1.7, -0.9, I.STL, 0.05)
			rod(pt, q(x, s * 15.3, -0.75), q(x, s * 16.3, -0.75), 0.55, F.BK, 14)
	rod(pt, q(0.0, -RW, -0.75), q(0.0, RW, -0.75), 0.62, I.STL, 16)
	var n1: int = S.size()
	pt = M.part(S)
	for k in 5:      # end piece in five planks, so it sits flat on rough ground; it slides out from under the deck like a drawer
		var v0 := -14.2 + k * 5.7
		var v1 := v0 + 5.6
		var w := L2 - 1.6
		var ref := q(6.0, (v0 + v1) * 0.5, -0.05)
		b(pt, 0.0, w, v0, v1, -0.55, 0.0, H.DKP, 0.0)
		K.fc(pt, T, [q(w, v0, 0), q(L2, v0, 0), q(L2, v1, 0), q(w, v1, 0)], ref, H.DKP)
		K.fc(pt, T, [q(w, v0, -0.55), q(L2, v0, -0.10), q(L2, v1, -0.10), q(w, v1, -0.55)], ref, H.WD)
		for v: float in [v0, v1]: K.fc(pt, T, [q(w, v, 0), q(L2, v, 0), q(L2, v, -0.10), q(w, v, -0.55)], ref, H.WL)
		K.fc(pt, T, [q(L2, v0, 0), q(L2, v1, 0), q(L2, v1, -0.10), q(L2, v0, -0.10)], ref, I.STL)
		for g in 12: if 1.2 + g * 1.22 > L2 - e + 0.7: strip(pt, q(1.2 + g * 1.22, v0 + 0.3, 0.003), q(1.2 + g * 1.22, v1 - 0.3, 0.003), 0.13, UP, Color8(150, 156, 164))
		if e > 1.0: H.hazard(pt, q(L2 - 0.4, v0 + 0.1, 0.005), q(L2 - 0.4, v1 - 0.1, 0.005), 0.6, UP)
	K.move(S, n1, Transform3D(Basis.IDENTITY, Vector3(L1 - L2 + e, 0, -0.52)))
	K.move(S, n0, Transform3D(Basis(N, a), Vector3(HX, 0, FD)))
	mark("things", S)
static func rams(S, a: float) -> void:      # two telescoping rams a side carry the ramp
	mark("rams", S)
	var pt := M.part(S)
	for s: float in [-1.0, 1.0]:
		for x: float in [26.0, 42.0]:
			var p := q(HX + x + 1.0, s * 15.9, -24.6)
			var o := Vector3(HX, 0, FD) + Basis(N, a) * Vector3(x, 0, -0.75) + q(0, s * 15.9, 0)
			var L := p.distance_to(o)
			var d := (o - p) / L
			rod(pt, p, p + d * 7.4, 0.62, H.WL, 18)
			rod(pt, p + d * 7.1, p + d * 7.5, 0.74, I.YEL, 18)
			if L > 8.6:
				rod(pt, p + d * 7.4, p + d * minf(L, 12.6), 0.48, I.STL, 16)
				rod(pt, p + d * (minf(L, 12.6) - 0.4), p + d * minf(L, 12.6), 0.56, F.N1, 16)
			rod(pt, p + d * minf(L - 0.1, 7.4), o, 0.33, H.SHUT, 14)
			rod(pt, p - N * 0.7, p + N * 0.7, 0.8, F.BK, 16)
	mark("things", S)

# ------------------------------------------------------------ landing legs: shock strut, two braces, round pad
static func leg(S, x: float, s: float) -> void:
	mark("leg %d %d" % [x, s], S)
	var pt := M.part(S)
	var n := Vector3(0, -s * 0.682, -0.731)      # out of the lower side of the hull
	var u := Vector3(0, -s * 0.731, 0.682)
	var c := q(x, s * 49.5, -22.4) + n * 0.35
	var hu := u * 11.5
	K.fc(pt, T, [c - X * 9.0 - hu, c + X * 9.0 - hu, c + X * 9.0 + hu, c - X * 9.0 + hu], c - n * 9.0, F.BK)
	for e: float in [-1.0, 1.0]:      # the two bay doors, swung out
		F.slab(pt, T, [c + X * e * 9.0 - hu, c + X * e * 9.0 + hu, c + X * e * 11.0 + hu * 0.96 + n * 8.6, c + X * e * 11.0 - hu * 0.96 + n * 8.6], X * e * 0.7, F.N1)
		F.bar(pt, T, c + X * e * 9.1 - hu + n * 0.2, c + X * e * 9.1 + hu + n * 0.2, 0.9, n, F.HAZ)
		F.bar(pt, T, c + X * e * 8.6 + hu * 0.97 * e + n * 0.05, c - X * e * 8.6 + hu * 0.97 * e + n * 0.05, 0.5, n, H.WARM)
	var top := q(x, s * 47.5, -23.0)
	var foot := q(x, s * 57.5, GND + 1.9)
	var d := (foot - top).normalized()
	var L := top.distance_to(foot)
	rod(pt, top - X * 3.4, top + X * 3.4, 2.1, F.BK, 20)
	rod(pt, top, top + d * L * 0.60, 1.95, F.N2, 24)
	for t: float in [0.16, 0.34, 0.585]: rod(pt, top + d * (L * t - 0.5), top + d * (L * t + 0.5), 2.25, F.BK if t < 0.5 else I.YEL, 24)
	rod(pt, top + d * L * 0.60, foot, 1.3, H.SHUT, 22)
	var kn := top + d * L * 0.55
	for e: float in [-1.0, 1.0]:
		var p := q(x + e * 8.0, s * 43.6, -28.6)
		rod(pt, p, p.lerp(kn, 0.62), 0.85, F.N1, 16)
		rod(pt, p.lerp(kn, 0.62), kn, 0.56, H.SHUT, 14)
		rod(pt, p - X * 0.9, p + X * 0.9, 1.2, F.BK, 16)
		B.cable(pt, T, [top + d * 4.0 + X * e * 2.1, top + d * L * 0.4 + X * e * 3.4, top + d * L * 0.66 + X * e * 1.7], 0.22, H.RUB, 7)
	rod(pt, foot - UP * 0.9, foot + UP * 0.9, 1.9, F.BK, 20)
	K.ring(pt, T, Vector3(foot.x, foot.y, GND), UP, 6.6, -0.6, 6.6, 0.55, F.N1, false, 28)
	K.ring(pt, T, Vector3(foot.x, foot.y, GND), UP, 6.6, 0.55, 2.0, 1.7, F.N2, false, 28)
	for i in 8:
		var w := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0)
		rod(pt, foot + w * 1.7 - UP * 0.2, Vector3(foot.x, foot.y, GND + 0.7) + w * 5.9, 0.32, F.BK, 8)
	mark("things", S)

# ------------------------------------------------------------ take a rectangle out of everything low on the hull
static func hole(S, n1: int, x0: float, x1: float, w: float, zt: float) -> void:
	for i in n1:
		for key: String in ["f", "dec"]:
			var keep: Array = []
			for f in S[i][key]:
				if not f.has("w"):
					var a: Vector3 = f.a
					if a.x > x0 and a.x < x1 and absf(a.y) < w and a.z < zt: continue
					keep.append(f)
					continue
				var lo := Vector3.INF
				var hi := -Vector3.INF
				for p: Vector3 in f.w:
					lo = lo.min(p)
					hi = hi.max(p)
				if hi.z > zt or hi.x <= x0 or lo.x >= x1 or hi.y <= -w or lo.y >= w:
					keep.append(f)
					continue
				var rest: PackedVector3Array = f.w
				for h: Array in [[-X, -x0], [X, x1], [-N, w], [N, w]]:      # each plane cuts off one piece that stays
					var o := side(rest, h[0], h[1], true)
					if o.size() > 2:
						var g: Dictionary = f.duplicate()
						g.w = o
						keep.append(g)
					rest = side(rest, h[0], h[1], false)
					if rest.size() < 3: break
			S[i][key] = keep
static func side(w: PackedVector3Array, n: Vector3, d: float, out: bool) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in w.size():
		var p := w[i]
		var e := w[(i + 1) % w.size()]
		var a := n.dot(p) - d
		var c := n.dot(e) - d
		if (a >= 0.0) == out or absf(a) < 1e-5: o.append(p)
		if (a > 1e-5 and c < -1e-5) or (a < -1e-5 and c > 1e-5): o.append(p.lerp(e, a / (a - c)))
	return o

# ------------------------------------------------------------ rooms
static func deck(S, x0: float, x1: float, v0: float, v1: float, w := 2.5) -> void:
	var pt := M.part(S)
	if TAN: BA.slab(pt, x0, x1, v0, v1, FD - 2.2, FD - 0.012, H.WD)
	else: b(pt, x0, x1, v0, v1, FD - 1.9, FD - 0.012, H.WD, 0.0)
	BA.tiles(pt, x0, x1, v0, v1, FD, w, H.DKP, H.DKQ, 3)
	var k := 4.8
	for i in int((x1 - x0) / k):
		for j in int((v1 - v0) / k):
			var c := q(x0 + k * (i + 0.5), v0 + k * (j + 0.5), FD)
			strip(pt, c - X * 0.13, c + X * 0.13, 0.07, UP, Color8(16, 17, 19))
			strip(pt, c - N * 0.13, c + N * 0.13, 0.07, UP, Color8(16, 17, 19))
static func wallx(S, x0: float, x1: float, v: float, z1: float, th := 0.9) -> void:      # wall along the ship; pale top where it is cut
	var pt := M.part(S)
	b(pt, x0, x1, v - th * 0.5, v + th * 0.5, FD, z1 - 0.03, H.WL, 0.0)
	b(pt, x0, x1, v - th * 0.5, v + th * 0.5, z1 - 0.03, z1, I.SEC, 0.0)
	for o: float in [-1.0, 1.0]: H.plates(pt, x0 + 0.1, x1 - 0.1, FD + 0.1, z1 - 0.15, v + o * th * 0.5, o, 3.4, 2.6)
static func wallv(S, x: float, v0: float, v1: float, z1: float, th := 0.9) -> void:      # wall across the ship
	var pt := M.part(S)
	b(pt, x - th * 0.5, x + th * 0.5, v0, v1, FD, z1 - 0.03, H.WL, 0.0)
	b(pt, x - th * 0.5, x + th * 0.5, v0, v1, z1 - 0.03, z1, I.SEC, 0.0)
	var m := maxi(1, int(round((v1 - v0) / 3.4)))
	var h := maxi(1, int(round((z1 - FD) / 2.6)))
	for i in m:
		for j in h:
			for o: float in [-1.0, 1.0]: H.panel(pt, q(x + o * th * 0.5, v0 + (v1 - v0) * i / m, FD + 0.05 + (z1 - FD - 0.2) * j / h), Vector3(0, -(v1 - v0) / m, 0), (z1 - FD - 0.2) / h, X * o, i + j * 3)
static func gate(S, x: float, hw: float, z1: float, open: float, o := 1.0) -> void:      # two armoured leaves that slide into the wall
	var pt := M.part(S)
	for s: float in [-1.0, 1.0]:
		H.hazard(pt, q(x + o * 0.47, s * (hw + 0.3), FD), q(x + o * 0.47, s * (hw + 0.3), z1), 0.6, X * o)
		if open < 0.98: b(pt, x - 0.25, x + 0.25, minf(s * hw * open, s * hw), maxf(s * hw * open, s * hw), FD, z1 - 0.03, F.N1, 0.03)
	H.hazard(pt, q(x, -hw, FD + 0.008), q(x, hw, FD + 0.008), 0.5, UP)
static func doors(S, sec: int, u: float) -> void:      # one of three pairs of folding belly doors. u = 0 shut (it is the floor) .. 1 hanging straight down
	mark("belly door %d" % sec, S)
	var w := (D1 - D0) / 3.0
	var x0 := D0 + sec * w + 0.06
	var x1 := x0 + w - 0.12
	var a := u * deg_to_rad(84.0)
	var l := DW * 0.5 - 0.02
	for s: float in [-1.0, 1.0]:
		var n0: int = S.size()
		var pt := M.part(S)
		var p := Vector2(DW, FD - 0.01)
		var m := p + Vector2(-cos(a), -sin(a)) * l
		var e := m + Vector2(-cos(a), sin(a)) * l
		plank(pt, x0, x1, p, m, 1.0, H.DKP, F.N1)
		plank(pt, x0, x1, m, e, 1.0, H.DKP, F.N1)
		if u < 0.02:
			var v := [e.x + 0.35, m.x, p.x - 0.35]
			for i in 3: H.hazard(pt, q(x0 + 0.2, v[i], FD), q(x1 - 0.2, v[i], FD), 0.34 if i != 1 else 0.2, UP)
			H.hazard(pt, q(x0 + 0.3, v[0], FD + 0.003), q(x0 + 0.3, v[2], FD + 0.003), 0.34, UP)
		else:
			var d := (m - p).normalized()
			for i in 5:      # ribs on the inside of the panels
				var x := lerpf(x0 + 1.0, x1 - 1.0, i / 4.0)
				strip(pt, q(x, e.x, e.y), q(x, m.x, m.y), 0.5, Vector3(0, (e - m).normalized().y, (e - m).normalized().x * -1.0).normalized() * (1.0), Color8(120, 126, 134))
			for i in 3:      # push rods at the hinge edge
				var x := lerpf(x0 + 2.0, x1 - 2.0, i / 2.0)
				rod(pt, q(x, DW + 0.6, FD - 1.4), q(x, (p + d * 4.0).x + 0.6, (p + d * 4.0).y), 0.2, H.SHUT, 10)
		rod(pt, q(x0, m.x, m.y - 0.3), q(x1, m.x, m.y - 0.3), 0.32, I.STL, 12)
		rod(pt, q(x0, p.x, p.y - 0.3), q(x1, p.x, p.y - 0.3), 0.32, I.STL, 12)
		if s < 0.0:
			K.move(S, n0, Transform3D(Basis(UP, PI), Vector3(x0 + x1, 0, 0)))
	mark("things", S)
static func anvil(S, x: float, v: float, z: float, a: Dictionary, load_ := "") -> void:      # z = its ground line; load_ = full-size vehicle in the clamps
	nv += 1
	mark("anvil %d" % nv, S)
	A.anvil(S, M.sub(T, q(x, v, z)), a)
	mark("things", S)
	if load_ != "": veh(S, load_, x - 1.2, v, z + float(a.get("tz", 3.2)), 0.0, 0.0, {"turret": PI} if load_ == "hunter_tank" else {})
static func cradle(S, x: float, v: float, top: float) -> void:      # overhead arms that hold an Anvil round its body
	mark("cradle %d %d" % [x, v], S)
	grab(S, x, v, top - 8.8, 0.0, 0.0)
	mark("things", S)
static func grab(S, x: float, v: float, z: float, hook: float, push: float) -> void:      # z = ground line of the Anvil it holds. Four hooks reach round the body and under it; hook 1 = swung clear; push = metres the pistons have shoved it down
	var pt := M.part(S)
	var bar := z + 7.78
	b(pt, x - 6.2, x + 3.0, v - 2.6, v + 2.6, CE - 1.5, CE - 0.8, I.YEL, 0.08)
	for e: float in [-3.4, 0.2]:
		for s: float in [-1.0, 1.0]:
			var o := v + s * 1.45
			rod(pt, q(x + e, o, CE - 1.5), q(x + e, o, lerpf(CE - 1.5, bar, 0.40)), 0.36, I.STL, 14)
			rod(pt, q(x + e, o, lerpf(CE - 1.5, bar, 0.38)), q(x + e, o, lerpf(CE - 1.5, bar, 0.72)), 0.29, H.SHUT, 14)
			rod(pt, q(x + e, o, lerpf(CE - 1.5, bar, 0.70)), q(x + e, o, bar + 0.4), 0.22, I.STL, 12)
			var p := Vector2(s * 1.72, 7.92)      # hinge of the hook
			var turn := func(c: Vector2) -> Vector3:
				var d := (c - p).rotated(s * 0.62 * hook)
				return q(x + e, v + p.x + d.x, z + p.y + d.y)
			rod(pt, q(x + e - 0.42, v + p.x, z + p.y), q(x + e + 0.42, v + p.x, z + p.y), 0.24, I.STL, 14)
			for g: float in [-0.24, 0.24]:
				var k := Vector3(g, 0, 0)
				rod(pt, turn.call(p) + k, turn.call(Vector2(s * 1.74, 5.42)) + k, 0.15, I.YEL, 10)
				rod(pt, turn.call(Vector2(s * 1.74, 5.42)) + k, turn.call(Vector2(s * 1.16, 5.24)) + k, 0.15, I.YEL, 10)
			rod(pt, turn.call(Vector2(s * 1.74, 5.42)) - Vector3(0.4, 0, 0), turn.call(Vector2(s * 1.74, 5.42)) + Vector3(0.4, 0, 0), 0.19, F.BK, 12)
			rod(pt, q(x + e, v + s * 0.95, bar + 0.38), turn.call(Vector2(s * 1.74, 7.35)), 0.09, H.SHUT, 8)      # ram that swings it
			rod(pt, q(x + e, v + s * 0.85, bar + 0.1), q(x + e, v + s * 0.85, z + 7.42 - push), 0.15, H.SHUT, 12)
			rod(pt, q(x + e, v + s * 0.85, z + 7.44 - push), q(x + e, v + s * 0.85, z + 7.29 - push), 0.30, F.BK, 14)
		b(pt, x + e - 0.35, x + e + 0.35, v - 1.75, v + 1.75, bar, bar + 0.45, F.BK, 0.05)
static func lidless(S, z1: float) -> void:      # walls round the launch bay
	for s: float in [-1.0, 1.0]:
		wallx(S, D0, D1, s * 23.8, z1)
		wallv(S, D1, minf(s * 8.0, s * 24.2), maxf(s * 8.0, s * 24.2), z1)
		wallv(S, D0, minf(s * 8.0, s * 24.2), maxf(s * 8.0, s * 24.2), z1)
static func down(S, v0: float, v1: float) -> void:      # drive ramp from the garage floor
	mark("garage ramp", S)
	var pt := M.part(S)
	var n := Vector3(GF - FD, 0, RX1 - RX0).normalized()
	for v: float in [v0, v1]: K.fc(pt, T, [q(RX0, v, FD), q(RX1, v, FD), q(RX0, v, GF)], q(10, (v0 + v1) * 0.5, FD + 1), H.WL)
	K.fc(pt, T, [q(RX0, v0, GF), q(RX0, v1, GF), q(RX1, v1, FD), q(RX1, v0, FD)], q(10, (v0 + v1) * 0.5, FD - 9), H.DKP)
	K.fc(pt, T, [q(RX0, v0, GF), q(RX0, v1, GF), q(RX0, v1, FD), q(RX0, v0, FD)], q(10, (v0 + v1) * 0.5, FD + 1), H.WL)
	for k in 62:
		var x := lerpf(RX0 + 0.5, RX1 - 0.5, k / 61.0)
		strip(pt, q(x, v0 + 0.5, zg(x)), q(x, v1 - 0.5, zg(x)), 0.13, n, Color8(150, 156, 164))
	for v: float in [v0 + 0.15, v1 - 0.15]:
		H.hazard(pt, q(RX0, v, GF), q(RX1, v, FD), 0.3, n)
		for k in 34: rod(pt, q(lerpf(RX0, RX1, k / 33.0), v, lerpf(GF, FD, k / 33.0)), q(lerpf(RX0, RX1, k / 33.0), v, lerpf(GF, FD, k / 33.0) + 1.1), 0.04, I.YEL, 6)
		for d: float in [0.55, 1.1]: rod(pt, q(RX0, v, GF + d), q(RX1, v, FD + d), 0.04, I.YEL, 6)
	mark("things", S)

# ------------------------------------------------------------ Blackline hangar
const LIFE := [2, 5, 9]
static func slot(k: int) -> float: return -41.5 - k * 5.0
static func rack(S, s: float, n := 13, out := -1, bare := 99) -> void:      # two-high automatic parking along the hull; out = slot whose upper vehicle is on the stacker
	var n0: int = S.size()
	var pt := M.part(S)
	var red := Color8(210, 44, 34)
	for k in n + 1:
		var x := -39.0 - k * 5.0
		for v: float in [25.4, 33.7]: b(pt, x - 0.17, x + 0.17, v - 0.17, v + 0.17, FD, -23.2, F.N2, 0.02)
		for z: float in [FD + 3.9, -23.3]: b(pt, x - 0.12, x + 0.12, 25.4, 33.7, z - 0.15, z + 0.15, F.N2, 0.0)
		rod(pt, q(x, 25.5, FD + 4.0), q(x, 33.6, -28.6), 0.06, F.N1, 6)
	for z: float in [-28.45, -23.3]:
		for v: float in [25.4, 33.7]: b(pt, -39.0 - n * 5.0, -39.0, v - 0.14, v + 0.14, z - 0.18, z + 0.18, F.N2, 0.0)
	for k in n:
		var x := slot(k)
		for lv in 2:
			var z: float = [FD + 0.28, -28.2][lv]
			for e: float in [-1.0, 1.0]: b(pt, x + e * 1.35 - 0.55, x + e * 1.35 + 0.55, 25.0, 34.0, z - 0.24, z - 0.01, F.N1, 0.0)
			strip(pt, q(x - 1.9, 24.98, z - 0.12), q(x + 1.9, 24.98, z - 0.12), 0.12, N, RED)
		H.num(pt, "%d" % (k % 10), q(x - 0.3, 25.2, -28.75), X, 0.5, N, Color8(214, 218, 222))
	if s < 0.0: K.move(S, n0, Transform3D(Basis(UP, PI), Vector3(-39.0 * 2.0 - n * 5.0, 0, 0)))
	for k in n:
		for lv in 2:
			if lv == 1 and k == out: continue
			park(S, "lifeline" if k in LIFE else "nightline", slot(k), s * 29.9, [FD + 0.28, -28.2][lv], IN * s, k > bare)
static func stacker(S, s: float, k: int, z: float) -> void:      # mast on rails: fetches one vehicle from the rack and sets it down
	mark("stacker", S)
	var pt := M.part(S)
	var x := slot(k)
	for v: float in [15.6, 24.4]:
		for e: float in [-2.6, 2.6]:
			b(pt, x + e - 0.22, x + e + 0.22, s * v - 0.22, s * v + 0.22, FD + 0.5, -21.6, I.YEL, 0.03)
			for i in 9: strip(pt, q(x + e - 0.1, s * v - 0.23, FD + 1.5 + i * 1.2), q(x + e + 0.1, s * v - 0.23, FD + 1.9 + i * 1.2), 0.1, N, Color8(24, 24, 27))
		b(pt, x - 3.3, x + 3.3, s * v - 0.3, s * v + 0.3, FD + 0.1, FD + 0.55, I.YEL, 0.04)
		b(pt, x - 3.0, x + 3.0, s * v - 0.25, s * v + 0.25, -21.9, -21.5, I.YEL, 0.03)
	for e: float in [-1.35, 1.35]: b(pt, x + e - 0.6, x + e + 0.6, minf(s * 15.2, s * 24.7), maxf(s * 15.2, s * 24.7), z - 0.24, z - 0.01, F.N1, 0.0)
	for v: float in [15.9, 24.1]: b(pt, x - 2.4, x + 2.4, s * v - 0.2, s * v + 0.2, z - 0.6, z - 0.24, I.STL, 0.02)
	mark("things", S)
	park(S, "nightline", x, s * 20.2, z, IN * s)
static func rails(S) -> void:
	var pt := M.part(S)
	for s: float in [-1.0, 1.0]:
		for v: float in [15.6, 24.4]: b(pt, AFT + 1.0, -32.0, s * v - 0.12, s * v + 0.12, FD, FD + 0.10, H.SHUT, 0.0)
		strip(pt, q(AFT + 1.0, s * 6.6, FD + 0.004), q(-31.0, s * 6.6, FD + 0.004), 0.22, UP, Color8(190, 44, 34))
		strip(pt, q(AFT + 1.0, s * 14.6, FD + 0.004), q(-39.0, s * 14.6, FD + 0.004), 0.12, UP, Color8(190, 44, 34))
		for k in 5: strip(pt, q(-39.0 - k * 12.6, s * 6.6, FD + 0.004), q(-39.0 - k * 12.6, s * 14.6, FD + 0.004), 0.12, UP, Color8(190, 44, 34))
	for x: float in [-40.0, -72.0, -92.0]: G.arrow(pt, q(x, 0.0, FD), X)
	B.disc(pt, T, Vector3(-55, 0, FD + 0.02), UP, 6.4, Color8(150, 156, 164), 40)      # floor hatch to the docking ring
	B.disc(pt, T, Vector3(-55, 0, FD + 0.03), UP, 6.15, Color8(52, 57, 65), 40)
	for i in 6:
		var w := Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0)
		strip(pt, Vector3(-55, 0, FD + 0.04) + w.rotated(UP, 0.9) * 1.6, Vector3(-55, 0, FD + 0.04) + w * 6.1, 0.09, UP, Color8(22, 24, 28))
		strip(pt, Vector3(-55, 0, FD + 0.04) + w.rotated(UP, 0.9) * 1.6, Vector3(-55, 0, FD + 0.04) + w.rotated(UP, 0.9 + TAU / 6.0) * 1.6, 0.09, UP, Color8(22, 24, 28))
	for i in 12:
		var w := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0)
		strip(pt, Vector3(-55, 0, FD + 0.05) + w * 4.9, Vector3(-55, 0, FD + 0.05) + w * 5.8, 0.6, UP, F.HAZ)
static func black(S, bare := 99) -> void:
	rails(S)
	for s: float in [-1.0, 1.0]:
		rack(S, s, 13, 3 if s > 0.0 else -1, bare)
		for k in 5:
			if s < 0.0 and k == 0: continue
			park(S, "mastodon", -45.0 - k * 12.6, s * 10.6, FD, 0.0, k * 2 > bare)
	stacker(S, 1.0, 3, -30.6)
	veh(S, "mastodon", -45.0, -10.6, FD, 0.0, 0.0, {"ramp": 1.0, "lamp": 0.5})      # loading its squad
	for k in 6: bot(S, -56.4 - int(k / 2.0) * 1.7, -10.05 - (k % 2) * 1.1, FD, 0.0, 1.0 if (k + int(k / 2.0)) % 2 else -1.0)
	for k in 6: bot(S, -88.0 - int(k / 2.0) * 1.7, 2.6 - (k % 2) * 1.2, FD, 0.0, 1.0 if (k + int(k / 2.0)) % 2 else -1.0)
	for k in 6: bot(S, -104.6 - (k % 2) * 1.3, -2.4 + int(k / 2.0) * 1.5, FD, 0.0)
static func aftwall(S, z1: float) -> void:
	wallv(S, AFT - 0.45, -34.0, -5.0, z1)
	wallv(S, AFT - 0.45, 5.0, 34.0, z1)
	var pt := M.part(S)      # squad lift from the robot vault
	b(pt, AFT - 6.0, AFT - 5.6, -5.0, 5.0, FD, z1, H.WD, 0.0)
	b(pt, AFT - 6.0, AFT, -5.0, 5.0, FD - 0.6, FD - 0.01, H.DKQ, 0.0)
	for s: float in [-1.0, 1.0]:
		b(pt, AFT - 6.0, AFT - 0.9, minf(s * 5.0, s * 5.4), maxf(s * 5.0, s * 5.4), FD, z1, H.WL, 0.0)
		strip(pt, q(AFT + 0.02, s * 4.8, FD + 0.1), q(AFT + 0.02, s * 4.8, minf(z1, FD + 5.0)), 0.3, X, RED)
	strip(pt, q(AFT - 5.55, -3.5, FD + 3.6), q(AFT - 5.55, 3.5, FD + 3.6), 0.4, X, H.WARM)

# ------------------------------------------------------------ hall in front: assembly floor and the space round the ramp
static func front(S, z1: float, open := true) -> void:
	deck(S, D1, HX, -34.0, 34.0)
	for s: float in [-1.0, 1.0]: deck(S, HX, FWD, minf(s * 17.0, s * 34.0), maxf(s * 17.0, s * 34.0))
	deck(S, FWD, FWD + 1.4, -34.0, 34.0)
	var pt := M.part(S)
	for s: float in [-1.0, 1.0]:
		H.hazard(pt, q(HX, s * 17.5, FD + 0.006), q(FWD, s * 17.5, FD + 0.006), 0.6, UP)
		for w: Array in [[HX + 0.2, HX + 20.0], [HX + 48.0, FWD - 0.2]]: H.rail(pt, q(w[0], s * 18.1, FD), q(w[1], s * 18.1, FD))
		for x: float in [HX + 26.0, HX + 42.0]: b(pt, x - 0.2, x + 2.2, minf(s * 16.8, s * 19.4), maxf(s * 16.8, s * 19.4), FD, -23.6, H.WL, 0.05)      # posts the rams hang from
		for x: float in [HX + 26.0, HX + 42.0]: H.hazard(pt, q(x - 0.2, s * 16.79, FD + 0.6), q(x + 2.2, s * 16.79, FD + 0.6), 0.8, N * s * 1.0)
	H.hazard(pt, q(HX - 0.6, -15.0, FD + 0.006), q(HX - 0.6, 15.0, FD + 0.006), 0.8, UP)
	for v: float in [-10.0, 0.0, 10.0]: G.arrow(pt, q(64.0, v, FD), X)
	for v: float in [-29.2, 29.2]: G.arrow(pt, q(55.5, v, FD), X)
	wallv(S, FWD + 0.9, -34.0, 34.0, z1)

static func ground(S, r: float, sz: float, seed := 3, shade := false) -> void:      # dry flat ground
	mark("ground", S)
	var g := FastNoiseLite.new()
	g.seed = seed
	g.frequency = 0.006
	g.fractal_octaves = 5
	var ramps: Array = []
	for i in 48:
		var c := Color8(112, 99, 79).lerp(Color8(134, 119, 95), i / 47.0)
		ramps.append([c.darkened(0.55), c.darkened(0.3), c.darkened(0.12), c, c.lightened(0.05), c.lightened(0.12)])
	for i in 48: ramps.append(ramps[i].map(func(c): return (c as Color).lerp(Color8(52, 52, 56), 0.52)))
	var pt := M.part(S)
	var m := int(r / sz)
	for i in range(-m, m):
		for j in range(-m, m):
			var x := i * sz + 60.0
			var y := j * sz
			var k := clampi(int((g.get_noise_2d(x, y) * 1.5 * 0.7 + 0.5) * 48.0), 0, 47)
			if r > 400.0 and shade and (absf(y) > 300.0 or absf(x) > 420.0) and (i % 4 or j % 4): continue
			var z := sz * (4.0 if shade and (absf(y) > 300.0 or absf(x) > 420.0) else 1.0)
			if shade and x > -190.0 and x < 128.0 and absf(y + sz * 0.5) < 60.0: k += 48
			K.fc(pt, T, [Vector3(x, y, GND), Vector3(x + z, y, GND), Vector3(x + z, y + z, GND), Vector3(x, y + z, GND)], Vector3(x, y, GND - 9), ramps[k], {"edge": false})
	F.rng.seed = 11
	for i in 260:      # stones
		var a := F.rr(0, TAU)
		var d := F.rr(40.0, minf(r, 420.0))
		var c := Vector3(100.0 + d * cos(a), d * sin(a), GND)
		if absf(c.y) < 20.0 and c.x > 60.0: continue
		var h := F.rr(0.3, 1.3)
		F.blk(pt, T, c, Vector3(h * 1.4, h * 0.4, 0), Vector3(-h * 0.3, h, 0), UP * h * 0.8, ramps[4 + i % 20], 0.6)
	for v: float in [-10.0, 0.0, 10.0]:      # tracks from the foot of the ramp
		for e: float in [-1.45, 1.45]: strip(pt, q(137.5, v + e, GND + 0.02), q(360.0, v * 2.4 + e, GND + 0.02), 0.62, UP, Color8(84, 73, 58))
	mark("things", S)
static func rolling(S) -> void:      # column going down the great ramp and away
	var a := ang()
	veh(S, "mbt", 84.0, -9.8, zr(84.0), 0.0, -a)
	veh(S, "mbt", 107.0, -9.8, zr(107.0), 0.0, -a)
	veh(S, "mastodon", 97.0, 0.0, zr(97.0), 0.0, -a, {"lamp": 1.0})
	veh(S, "nightline", 82.0, 9.8, zr(82.0), 0.0, -a, {"lamp": 1.0})
	veh(S, "nightline", 101.0, 9.8, zr(101.0), 0.0, -a, {"lamp": 1.0})
	veh(S, "lifeline", 114.0, 9.8, zr(114.0), 0.0, -a)

static func start(T0: Dictionary) -> void:
	T = T0
	for m in [H, G.V, BA, G]: m.T = T0
	B.lit = 1.0
	nv = 0
	G.nv = 500
	TPL = {}
	MARK = [["shell", 0]]
	F.rng.seed = 7
	G.R.B.rng.seed = 7
	I.CUT = []
static func shipshell(S, st: Dictionary) -> void:      # the outside of the ship with the ramp's doorway cut out of it
	F.build(S, T, {"door": 0.0, "thrust": 0.0, "ramp": 1.0, "legs": 1.0, "tower": st.get("tower", "")})
	hole(S, S.size(), HX - 0.4, FWD + 0.4, 17.0, -33.0)
	G.done(S)

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	start(T0)
	var a := ang()
	TAN = not String(st.scene) in ["bramp", "landed"]
	match String(st.scene):
		"bdeck":
			var z1 := -29.0
			deck(S, AFT, D0, -34.0, 34.0)
			for s: float in [-1.0, 1.0]: deck(S, D0, D1, minf(s * DW, s * 34.0), maxf(s * DW, s * 34.0))
			front(S, z1)
			for i in 3: doors(S, i, 0.0)
			lidless(S, z1)
			for x: float in [D0, D1]: gate(S, x, 8.0, z1, 0.94, 1.0 if x > 0.0 else -1.0)
			aftwall(S, z1)
			down(S, -33.6, -25.2)
			black(S)
			leaf(S, a, L2)
			rams(S, a)
			var pt := M.part(S)      # piece of the garage floor above
			BA.slab(pt, -46.0, RX0, -46.0, -24.6, GF - 0.7, GF - 0.012, H.WD)
			BA.tiles(pt, -46.0, RX0, -46.0, -24.6, GF, 2.5, H.DKP, H.DKQ, 3)
			H.rail(pt, q(-45.8, -24.8, GF), q(RX0, -24.8, GF))
			veh(S, "mbt", -26.0, -29.4, GF)
			veh(S, "mbt", -40.0, -29.4, GF)
			for w: Array in [[-6.0, "hunter_tank"], [12.0, "mbt"], [30.0, "mbt"]]: veh(S, w[1], w[0], -29.4, zg(w[0]), 0.0, -atan2(GF - FD, RX1 - RX0))
			veh(S, "mbt", 60.0, -22.0, FD, 0.5)
			veh(S, "nightline", 58.5, 24.4, FD, -0.5)
			for x: float in [6.0, 24.0]: veh(S, "nightline", x, 29.2, FD)
			veh(S, "mastodon", -14.0, 29.2, FD)
			for x: float in [38.6, 12.0, -14.7]:
				for s: float in [-1.0, 1.0]: anvil(S, x, s * 11.4, FD, {"cargo": "tank", "hide_cargo": 1.0, "legs": 1.0, "zs": 5.95, "tz": 0.0}, "hunter_tank" if x > 30.0 else "ifv" if x < 0.0 else "")
			plate(S)
			rolling(S)
			for w: Array in [[62.0, 5.0, PI, "yellow", "wave"], [54.0, -20.4, 0.6, "yellow", "point"], [26.0, 2.0, 0.4, "yellow", "wave"], [31.0, 5.2, 1.2, "red", "work"], [48.0, 3.0, 2.0, "green", "stand"], [76.0, 22.0, -1.0, "field", "stand"]]: who(S, w[0], w[1], FD, w[2], w[3], w[4])
			crates(S)
		"bramp":
			shipshell(S, st)
			for p in S: for f in p.f: f["nocast"] = true
			front(S, CE)
			ceiling(S, D1, FWD, -34.0, 34.0)
			wallv(S, D1, -34.0, 34.0, CE)
			for s: float in [-1.0, 1.0]: wallx(S, D1, FWD, s * 34.4, CE)
			leaf(S, a, L2)
			rams(S, a)
			for s: float in [-1.0, 1.0]: for x: float in [103.0, 35.0]: leg(S, x, s)
			ground(S, 1500.0, 7.5, 3, true)
			rolling(S)
			veh(S, "mbt", 60.0, -6.0, FD)
			veh(S, "mastodon", 61.0, 6.0, FD)
			veh(S, "mbt", 146.0, -12.0, GND, 0.06)
			veh(S, "mastodon", 153.0, 11.0, GND, -0.10)
			for k in 6: bot(S, 146.0 - int(k / 2.0) * 2.2, -1.0 + (k % 2) * 2.0, GND, 0.0, 1.0 if (k + int(k / 2.0)) % 2 else -1.0)
			who(S, 139.5, 5.0, GND, PI, "yellow", "wave")
			who(S, 141.0, -5.6, GND, PI + 0.4, "yellow", "point")
		"landed":
			shipshell(S, st)
			front(S, CE)
			ceiling(S, D1, FWD, -34.0, 34.0)
			leaf(S, a, L2)
			rams(S, a)
			for s: float in [-1.0, 1.0]: for x: float in [103.0, 35.0, -33.0, -101.0]: leg(S, x, s)
			ground(S, 3000.0, 30.0)
			rolling(S)
			for w: Array in [[150.0, -12.0], [172.0, -14.0], [196.0, -17.0], [222.0, -20.0]]: veh(S, "mbt", w[0], w[1], GND)
			for w: Array in [[158.0, 0.0], [186.0, 0.0]]: veh(S, "mastodon", w[0], w[1], GND)
			for w: Array in [[150.0, 12.0], [165.0, 13.5], [180.0, 15.5]]: veh(S, "nightline", w[0], w[1], GND)
		"bdrop":
			F.build(S, T, {"door": 0.0, "thrust": 0.3, "tower": st.get("tower", "")})
			hole(S, S.size(), D0 - 0.2, D1 + 0.2, DW + 0.2, -33.0)
			drop(S)
		"bhangar":
			deck(S, AFT, D0, -34.0, 34.0)
			ceiling(S, AFT, D0, -34.0, 34.0)
			for s: float in [-1.0, 1.0]: wallx(S, AFT, D0, s * 34.5, CE)
			aftwall(S, CE)
			black(S, 6)
			who(S, -47.0, 4.4, FD, -1.2, "green", "stand")
			who(S, -46.0, 3.2, FD, 1.9, "field", "stand")
		"bsteps":
			for i in 3: step(S, i)
		"bchk_ramp":
			front(S, -29.0)
			leaf(S, a, L2)
			rams(S, a)
			rolling(S)
		"bchk_black":      # one end of the hangar: racks, stacker, big vehicles, hatch
			mark("floor", S)
			deck(S, -64.0, D0, 0.0, 34.0)
			mark("things", S)
			rack(S, 1.0, 4, 3)
			for k in 2: park(S, "mastodon", -45.0 - k * 12.6, 10.6, FD, 0.0)
			stacker(S, 1.0, 3, -30.6)
		"bchk_drop":
			for i in 3: doors(S, i, [0.45, 1.0, 1.0][i])
			crafts(S)
			mark("walls", S)
			lidless(S, CE)
		"bchk_deck":      # launch deck on the ground, and both ways past it
			for x: float in [38.6, 12.0]:
				for s: float in [-1.0, 1.0]: anvil(S, x, s * 11.4, FD, {"cargo": "tank", "hide_cargo": 1.0, "legs": 1.0, "zs": 5.95, "tz": 0.0}, "hunter_tank" if x > 30.0 else "ifv")
			plate(S)
			mark("walls", S)
			lidless(S, -29.0)
			for x: float in [D0, D1]: gate(S, x, 8.0, -29.0, 0.94, 1.0 if x > 0.0 else -1.0)
			down(S, -33.6, -25.2)
			for w: Array in [[-6.0, "hunter_tank"], [12.0, "mbt"], [30.0, "mbt"]]: veh(S, w[1], w[0], -29.4, zg(w[0]), 0.0, -atan2(GF - FD, RX1 - RX0))
			veh(S, "mbt", 60.0, -22.0, FD, 0.5)
			veh(S, "nightline", 58.5, 24.4, FD, -0.5)
			veh(S, "nightline", 24.0, 29.2, FD)
			for w: Array in [[62.0, 5.0, PI, "yellow", "wave"], [54.0, -20.4, 0.6, "yellow", "point"], [26.0, 2.0, 0.4, "yellow", "wave"], [31.0, 5.2, 1.2, "red", "work"], [48.0, 3.0, 2.0, "green", "stand"]]: who(S, w[0], w[1], FD, w[2], w[3], w[4])
	if not String(st.scene) in ["bramp", "landed"]: G.done(S)

static func plate(S) -> void:      # the garage's belly lift, down: a floor plate on four chains
	mark("belly plate", S)
	var pt := M.part(S)
	b(pt, 3.0, 17.0, -4.5, 4.5, FD, FD + 0.35, I.STL, 0.03)
	for s: float in [-1.0, 1.0]: H.hazard(pt, q(3.0, s * 4.2, FD + 0.35), q(17.0, s * 4.2, FD + 0.35), 0.5, UP)
	for x: float in [3.3, 16.7]:
		H.hazard(pt, q(x, -4.0, FD + 0.354), q(x, 4.0, FD + 0.354), 0.5, UP)
		for s: float in [-1.0, 1.0]: rod(pt, q(x, s * 4.2, FD + 0.3), q(x, s * 4.2, CE), 0.09, H.SHUT, 6)
	mark("things", S)
	veh(S, "tactical_apc", 10.0, 0.0, FD + 0.35)
static func crates(S) -> void:      # stores beside the ramp
	var pt := M.part(S)
	F.rng.seed = 5
	for k in 9:
		for s: float in [-1.0, 1.0]:
			var x := 76.0 + k * 5.0
			for j in 1 + k % 2:
				b(pt, x, x + 3.6, minf(s * 28.6, s * 31.8), maxf(s * 28.6, s * 31.8), FD + 0.15 + j * 2.2, FD + 2.25 + j * 2.2, H.ORD if (k + j) % 3 else F.N1, 0.05)
				for e in 5: strip(pt, q(x + 0.5 + e * 0.65, s * 28.59, FD + 0.4 + j * 2.2), q(x + 0.5 + e * 0.65, s * 28.59, FD + 2.0 + j * 2.2), 0.12, N * s, Color8(60, 72, 56))
static func ceiling(S, x0: float, x1: float, v0: float, v1: float) -> void:
	var pt := M.part(S)
	b(pt, x0, x1, v0, v1, CE, CE + 0.7, H.WD, 0.0)
	var k := x0 + 2.0
	while k < x1 - 1.0:
		b(pt, k, k + 0.6, v0, v1, CE - 0.75, CE, H.WL, 0.02)
		k += 6.0
	for v: float in [-27.0, -18.0, -9.0, 0.0, 9.0, 18.0, 27.0]:
		k = x0 + 3.4
		while k < x1 - 4.5:
			b(pt, k, k + 3.8, v - 0.35, v + 0.35, CE - 0.95, CE - 0.72, H.SHUT, 0.03)
			strip(pt, q(k + 0.1, v, CE - 0.95), q(k + 3.7, v, CE - 0.95), 0.5, -UP, H.WARM)
			k += 6.0
	for i in 3: rod(pt, q(x0, 4.0 + i * 0.5, CE - 1.1), q(x1, 4.0 + i * 0.5, CE - 1.1), [0.2, 0.12, 0.16][i], [I.STL, H.COP, BA.RED][i], 10)
	for f in pt.f: f["nocast"] = true

static func crafts(S) -> void:
	for s: float in [-1.0, 1.0]:
		anvil(S, -14.7, s * 11.4, -33.4, {"cargo": "tank", "hide_cargo": 1.0, "plume": 0.0, "tz": 2.25}, "ifv")
		cradle(S, -14.7, s * 11.4, -24.6)
	for s: float in [-1.0, 1.0]:
		anvil(S, 12.0, s * 11.4, -36.4, {"cargo": "tank", "hide_cargo": 1.0, "plume": 0.0, "tz": 2.45}, "hunter_tank")
		cradle(S, 12.0, s * 11.4, -27.6)
	anvil(S, 36.0, -11.4, -52.0, {"cargo": "tank", "hide_cargo": 1.0, "plume": 1.0, "tz": 2.45}, "hunter_tank")
	anvil(S, 46.0, 9.0, -68.0, {"cargo": "tank", "hide_cargo": 1.0, "plume": 1.0, "tz": 2.45}, "hunter_tank")
static func drop(S, bare := false) -> void:      # bare = only what never moves, for film_drop.gd
	for s: float in [-1.0, 1.0]: wallx(S, D0, D1, s * 23.8, CE)
	for x: float in [D0, D1]:
		wallv(S, x, -24.2, -8.0, CE)
		wallv(S, x, 8.0, 24.2, CE)
		gate(S, x, 8.0, CE, 0.0, 1.0 if x < 0.0 else -1.0)
	var pt := M.part(S)
	b(pt, D0, D1, -24.2, 24.2, CE, GF, H.WL, 0.0)
	for s: float in [-1.0, 1.0]:      # lip of the opening
		b(pt, D0, D1, minf(s * DW, s * 23.4), maxf(s * DW, s * 23.4), FD - 2.6, FD, H.WD, 0.0)
		H.hazard(pt, q(D0, s * (DW + 0.8), FD - 5.4), q(D1, s * (DW + 0.8), FD - 5.4), 0.8, -UP)
	pt = M.part(S)
	for s: float in [-1.0, 1.0]:      # rails the overhead arms run on
		for o: float in [-2.2, 2.2]: b(pt, D0 + 0.5, D1 - 0.5, s * 11.4 + o - 0.25, s * 11.4 + o + 0.25, CE - 0.8, CE, I.STL, 0.02)
	for v: float in [-19.0, -4.0, 4.0, 19.0]:
		for k in 13:
			b(pt, D0 + 1.4 + k * 6.0, D0 + 5.2 + k * 6.0, v - 0.35, v + 0.35, CE - 0.25, CE, H.SHUT, 0.02)
			strip(pt, q(D0 + 1.5 + k * 6.0, v, CE - 0.25), q(D0 + 5.1 + k * 6.0, v, CE - 0.25), 0.5, -UP, H.WARM)
	for k in 13: strip(pt, q(D0 + 1.5 + k * 6.0, -23.3, -27.0), q(D0 + 5.0 + k * 6.0, -23.3, -27.0), 0.3, N, H.WARM if k % 3 else RED)
	if bare: return
	for i in 3: doors(S, i, [0.45, 1.0, 1.0][i])
	crafts(S)

static func step(S, i: int) -> void:      # one stage of the ramp, seen from the port side with that side cut off
	var n0: int = S.size()
	var a: float = [0.0, ang() * 0.62, ang()][i]
	var pt := M.part(S)
	BA.slab(pt, 60.0, HX, -30.0, 18.0, FD - 2.2, FD, H.WD)
	BA.slab(pt, HX, FWD + 6.0, -30.0, -17.0, FD - 2.2, FD, H.WD)
	BA.slab(pt, FWD + 0.4, FWD + 6.0, -17.0, 18.0, FD - 2.2, FD, H.WD)
	BA.tiles(pt, 60.0, HX, -30.0, 18.0, FD + 0.01, 2.5, H.DKP, H.DKQ, 3)
	BA.tiles(pt, HX, FWD, -30.0, -17.0, FD + 0.01, 2.5, H.DKP, H.DKQ, 3)
	b(pt, 60.0, FWD + 1.4, -30.9, -30.0, FD, CE, H.WL, 0.0)
	H.plates(pt, 60.0, FWD, FD + 0.1, CE - 0.1, -30.0, 1.0, 3.6, 3.0)
	b(pt, FWD + 0.4, FWD + 1.4, -30.0, -16.0, FD, CE, H.WL, 0.0)
	b(pt, FWD + 0.4, FWD + 1.4, -16.0, -15.98, FD, CE, I.SEC, 0.0)
	leaf(S, a, [0.0, 6.0, L2][i])
	rams(S, a)
	for x: float in [HX + 26.0, HX + 42.0]: b(M.part(S), x - 0.2, x + 2.2, -19.4, -16.8, FD, -23.6, H.WL, 0.05)
	if i == 2: rolling(S)
	else:
		for w: Array in [[66.0, -20.0]]: veh(S, "mbt", w[0], w[1], FD)
	if i:
		pt = M.part(S)
		BA.slab(pt, 60.0, 156.0, -30.0, 22.0, GND - 1.2, GND, F.TK if false else I.GAR)
	K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(0, 0, -44.0 * i + (0.0 if i == 0 else 8.0))))
