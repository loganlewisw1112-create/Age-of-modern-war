extends RefCounted
## The vehicle garage of the war frigate, in full detail. Same metres and heights as the ship; x = 0 is the middle of one 34 m bay, v = metres out from the centre line (port, y = -v).
## Main floor at z -20, gallery at -12.5 where the hangar lifts start, workshops under the gallery. Vehicles are the approved full-size models (art_upgrade_preview/source/upg).
## Scenes: "garage" (one bay, cut open), "ghall" (down the length), "workshop", "gload" (bottom of a hangar lift), "walkers" (walker bay and Mastodon), "gheavy" (the big lift).
const BA = preload("barracks.gd")
const V = BA.V
const H = BA.H
const M = H.M
const F = H.F
const I = H.I
const K = H.K
const B = H.B
const R = H.R
const VI = H.VI
const J = I.J
const MD = preload("../blackline_study/mastodon.gd")
const U1 = preload("../art_upgrade_preview/source/upg/upg_models.gd")
const U4 = preload("../art_upgrade_preview/source/upg/upg_models4.gd")
const U5 = preload("../art_upgrade_preview/source/upg/upg_models5.gd")
const U7 = preload("../art_upgrade_preview/source/upg/upg_models7.gd")
const U9 = preload("../art_upgrade_preview/source/upg/upg_models9.gd")
const U11 = preload("../art_upgrade_preview/source/upg/upg_models11.gd")
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)
const X := Vector3(1, 0, 0)
const FZ := -20.0
const GA := -12.5
const TOP := -5.0
const XA := -18.8
const XB := 17.0
const IN := PI * 0.5      # facing the middle of the ship
const WHITE := Color8(196, 200, 204)
const AMB := Color8(208, 160, 50)
const VEH := {"mbt": U1, "ifv": U4, "sp_howitzer": U5, "spaag": U5, "logistics_truck": U7, "hunter_tank": U9, "laser_tank": U9, "tactical_apc": U9, "light_mech": U11}
const LEN := {"mbt": [3.95, 1.75], "ifv": [3.3, 1.5], "sp_howitzer": [3.7, 1.5], "spaag": [3.3, 1.5], "logistics_truck": [4.6, 1.4], "hunter_tank": [3.2, 1.5], "laser_tank": [3.2, 1.5], "tactical_apc": [3.6, 1.55]}
static var T: Dictionary
static var MARK: Array = []

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: H.b(pt, x0, x1, v0, v1, z0, z1, rp, c)
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void: H.strip(pt, a, c, w, n, col)
static func hang(pt, a: Vector3, c: Vector3, sag: float, r: float, rp: Array) -> void:      # hose or cable with some slack
	var p := a
	for i in 8:
		var t := (i + 1) / 8.0
		var w := a.lerp(c, t) - UP * sag * 4.0 * t * (1.0 - t)
		rod(pt, p, w, r, rp, 6)
		p = w

# ------------------------------------------------------------ vehicles
static var nv := 0
static func veh(S, k: String, x: float, v: float, z: float, yaw := IN, a := {}, tie := false) -> void:
	nv += 1
	mark("%s %d" % [k, nv], S)
	(VEH[k] as GDScript).call(k, S, M.sub(T, q(x, v, z), yaw), a)
	mark("things", S)
	if tie: chains(S, x, v, z, yaw, LEN[k][0], LEN[k][1])
static func chains(S, x: float, v: float, z: float, yaw: float, l: float, w: float) -> void:      # crossed chains to the deck sockets, one at each corner
	var pt := M.part(S)
	var u := Vector3(cos(yaw), sin(yaw), 0)
	var s := Vector3(-u.y, u.x, 0)
	for e: float in [-1.0, 1.0]:
		for g: float in [-1.0, 1.0]:
			var a := q(x, v, z + 0.62) + u * e * (l + 0.12) + s * g * w * 0.62
			var c := q(x, v, z + 0.03) + u * e * (l + 0.75) + s * g * (w + 0.55)
			rod(pt, a, c, 0.028, H.SHUT, 5)
			rod(pt, a.lerp(c, 0.42), a.lerp(c, 0.68), 0.055, I.YEL, 6)      # tensioner
			rod(pt, c - UP * 0.03, c + UP * 0.03, 0.12, F.BK, 10)
static func jug(S, x: float, v: float, z: float, yaw: float, a := {}) -> void:
	nv += 1
	mark("juggernaut %d" % nv, S)
	J.juggernaut(S, M.sub(T, q(x, v, z), yaw), a)
	mark("things", S)
static func who(S, x: float, v: float, z: float, yaw: float, col: String, pose := "stand") -> void:
	nv += 1
	mark("crew %d" % nv, S)
	H.crew(S, q(x, v, z), yaw, col, pose)
	mark("things", S)

# ------------------------------------------------------------ the hall
static func floor_(S, x0: float, x1: float, v0: float, v1 := 48.0) -> void:
	var pt := M.part(S)
	BA.slab(pt, x0, x1, v0, v1, FZ - 0.7, FZ - 0.012, H.WD)
	BA.tiles(pt, x0, x1, v0, v1, FZ, 2.4, H.DKP, H.DKQ, 3)
	sockets(pt, x0, x1, v0, v1, FZ)
static func sockets(pt, x0: float, x1: float, v0: float, v1: float, z: float) -> void:      # tie-down sockets let into the deck
	for i in int((x1 - x0) / 2.4):
		for j in int((v1 - v0) / 2.4):
			var c := q(x0 + 1.2 + i * 2.4, v0 + 1.2 + j * 2.4, z)
			strip(pt, c - X * 0.13, c + X * 0.13, 0.07, UP, Color8(16, 17, 19))
			strip(pt, c - N * 0.13, c + N * 0.13, 0.07, UP, Color8(16, 17, 19))
static func lane(pt, x0: float, x1: float, v: float, z: float, w := 0.14, col := WHITE) -> void: strip(pt, q(x0, v, z + 0.004), q(x1, v, z + 0.004), w, UP, col)
static func arrow(pt, c: Vector3, u: Vector3, col := WHITE) -> void:
	strip(pt, c - u * 1.4, c + u * 0.5, 0.28, UP, col)
	var s := u.cross(UP) * 0.55
	M.dpoly(pt, T, [c + u * 0.4 - s + UP * 0.014, c + u * 1.5 + UP * 0.014, c + u * 0.4 + s + UP * 0.014], col, UP)
static func paint(S, x0: float, x1: float) -> void:
	var pt := M.part(S)
	lane(pt, x0, x1, 5.2, FZ)
	lane(pt, x0, x1, 18.6, FZ)
	lane(pt, x0, x1, 24.2, FZ)
	lane(pt, x0, x1, 35.0, FZ, 0.3, AMB)
	for x: float in [-9.0, 9.0]:
		arrow(pt, q(x, 21.4, FZ), X)
	for x: float in [-15.6, -10.4, -5.2, 0.0, 5.2, 10.4, 15.6]: strip(pt, q(x, 5.3, FZ + 0.004), q(x, 18.5, FZ + 0.004), 0.12, UP, WHITE)
static func column(S, x: float, no: String, z1 := TOP) -> void:
	var pt := M.part(S)
	b(pt, x - 0.6, x + 0.6, 34.4, 35.6, FZ, z1, H.WL, 0.06)
	for e: float in [-1.0, 1.0]:
		b(pt, x + e * 0.62 - 0.10, x + e * 0.62 + 0.10, 34.25, 35.75, FZ, z1, H.WD, 0.02)
		b(pt, x + e * 0.62 - 0.22, x + e * 0.62 + 0.22, 34.1, 35.9, FZ, FZ + 0.25, I.DK, 0.03)
	b(pt, x - 0.66, x + 0.66, 34.18, 34.4, FZ + 0.25, FZ + 1.6, I.YEL, 0.03)
	for k in 4: strip(pt, q(x - 0.62, 34.175, FZ + 0.45 + k * 0.32), q(x + 0.62, 34.175, FZ + 0.62 + k * 0.32), 0.12, N, Color8(24, 24, 27))
	H.num(pt, no, q(x - 0.42, 34.39, FZ + 3.6), X, 1.1, N, Color8(214, 218, 222))
	strip(pt, q(x, 34.39, FZ + 5.2), q(x, 34.39, FZ + 6.6), 0.12, N, H.WARM)
static func gallery(S, x0: float, x1: float, gap := []) -> void:      # gap = where the ramp joins it
	var pt := M.part(S)
	BA.slab(pt, x0, x1, 36.0, 46.3, GA - 0.8, GA - 0.012, I.GAR)
	for w: Array in [[x0, -11.5], [11.5, x1]]: BA.slab(pt, w[0], w[1], 46.3, 56.2, GA - 0.8, GA - 0.012, I.GAR)
	b(pt, -11.5, 11.5, 46.3, 56.2, GA - 1.75, GA - 1.45, H.WD, 0.0)      # pit under the lift, so the platform stops level with the deck
	b(pt, -11.5, 11.5, 46.3, 46.36, GA - 1.45, GA - 0.8, H.WD, 0.0)
	BA.tiles(pt, x0, x1, 36.0, 46.3, GA, 2.3, H.DKP, H.DKQ, 3)
	for w: Array in [[x0, -11.5], [11.5, x1]]: BA.tiles(pt, w[0], w[1], 46.3, 56.2, GA, 2.3, H.DKQ, H.DKP, 3)
	sockets(pt, x0, x1, 36.6, 46.0, GA)
	H.hazard(pt, q(x1, 35.985, GA - 0.4), q(x0, 35.985, GA - 0.4), 0.42, N)
	for w: Array in ([[x0, x1]] if gap.is_empty() else [[x0, gap[0]], [gap[1], x1]]):
		b(pt, w[0], w[1], 36.02, 36.2, GA, GA + 0.32, I.YEL, 0.03)      # kerb a tank cannot climb by accident
		H.rail(pt, q(w[0] + 0.1, 36.1, GA + 0.3), q(w[1] - 0.1, 36.1, GA + 0.3), 0.85)
	H.hazard(pt, q(-11.3, 45.55, GA + 0.004), q(11.3, 45.55, GA + 0.004), 0.36, UP)
	lane(pt, x0, x1, 45.0, GA, 0.12)
	# outer wall and the lift shaft around it
	b(pt, x0, x1, 56.2, 56.6, GA - 0.8, TOP, H.WL, 0.0)
	H.plates(pt, x0 + 0.1, -11.6, GA + 0.1, TOP - 0.1, 56.2, -1.0, 2.4, 2.4)
	H.plates(pt, 11.6, x1 - 0.1, GA + 0.1, TOP - 0.1, 56.2, -1.0, 2.6, 2.4)
	H.plates(pt, -11.1, 11.1, GA + 0.1, TOP - 0.1, 56.2, -1.0, 3.7, 3.7)
	for e: float in [-1.0, 1.0]:
		b(pt, minf(e * 11.2, e * 11.5), maxf(e * 11.2, e * 11.5), 46.3, 56.2, GA - 1.45, TOP, H.WL, 0.0)
		b(pt, e * 11.35 - 0.3, e * 11.35 + 0.3, 45.9, 46.32, GA, TOP, H.WD, 0.04)
		H.hazard(pt, q(e * 11.35, 45.89, GA + 0.1), q(e * 11.35, 45.89, GA + 2.6), 0.5, N)
		strip(pt, q(e * 11.18, 51.2, GA + 1.6), q(e * 11.18, 51.2, GA + 5.4), 0.22, Vector3(-e, 0, 0), H.WARM)
	strip(pt, q(-8.6, 56.12, TOP - 0.7), q(-2.6, 56.12, TOP - 0.7), 0.24, N, H.WARM)
	strip(pt, q(2.6, 56.12, TOP - 0.7), q(8.6, 56.12, TOP - 0.7), 0.24, N, H.WARM)
	b(pt, x0, x1, 56.0, 56.6, TOP - 0.02, TOP, I.SEC, 0.0)
static func hoist(S, up := []) -> void:      # the double lift at its bottom stop
	mark("lift", S)
	var pt := M.part(S)
	for k in 2:
		var x := -5.7 if k == 0 else 5.7
		for e: float in [-1.0, 1.0]:
			for v: float in [I.LY0 + 1.6, I.LY1 - 1.6]:
				var rx := x + e * 5.42
				b(pt, rx - 0.05, rx + 0.05, v - 0.16, v + 0.16, GA - 1.4, TOP, I.STL)
				b(pt, rx - e * 0.13 - 0.05, rx - e * 0.13 + 0.05, v - 0.05, v + 0.05, GA - 1.4, TOP, H.SHUT)
			for v: float in [I.LY0 + 1.05, I.LY1 - 1.05]:
				for d: float in [-0.07, 0.07]: rod(pt, q(x + e * 4.95, v + d, GA + 0.35), q(x + e * 4.95, v + d, TOP), 0.022, H.RUB, 5)
		H.platform(S, x, GA)
		var open: bool = up.is_empty() or up[k]
		for e: float in [-1.0, 1.0]:      # safety arms
			if e * x < 0.0: continue
			b(pt, x + e * 5.05 - 0.16, x + e * 5.05 + 0.16, 45.72, 45.88, GA, GA + 1.25, I.YEL, 0.05)
			var o := q(x + e * 5.05, 45.7, GA + 1.05)
			rod(pt, o, o + (UP * 4.6 if open else Vector3(-e * 9.4, 0, 0)), 0.07, I.YEL, 8)
			for j in 4: rod(pt, o + (UP if open else Vector3(-e * 2.0, 0, 0)) * (0.7 + j), o + (UP if open else Vector3(-e * 2.0, 0, 0)) * (1.05 + j), 0.078, BA.RED, 8)
			B.disc(pt, T, q(x + e * 5.05, 45.7, GA + 1.05), N, 0.10, V.GO if open else F.REDL, 12)
	b(pt, -0.09, 0.09, 46.5, 47.0, GA - 1.4, TOP, H.WL)
	b(pt, -0.09, 0.09, 55.2, 55.7, GA - 1.4, TOP, H.WL)
	rod(pt, q(0, 46.8, GA - 1.2), q(0, 55.4, GA + 3.4), 0.06, H.WL, 6)
	rod(pt, q(0, 55.4, GA + 3.4), q(0, 46.8, TOP), 0.06, H.WL, 6)
	mark("things", S)
static func under(S, x0: float, x1: float) -> void:      # outer wall under the gallery
	var pt := M.part(S)
	b(pt, x0, x1, 48.0, 48.5, FZ - 0.7, GA - 0.8, H.WL, 0.0)
	H.plates(pt, x0 + 0.1, x1 - 0.1, FZ + 0.1, GA - 0.9, 48.0, -1.0, 2.8, 2.2)

# ------------------------------------------------------------ ammunition and fuel
static func shells(pt, x: float, v: float, z: float, nx: int, ny: int, h := 0.95) -> void:      # pallet of tank rounds, standing
	b(pt, x - 0.08, x + nx * 0.2 + 0.08, v - 0.08, v + ny * 0.2 + 0.08, z, z + 0.14, I.DK)
	for i in nx:
		for j in ny:
			var c := q(x + 0.1 + i * 0.2, v + 0.1 + j * 0.2, z + 0.14)
			rod(pt, c, c + UP * h * 0.62, 0.082, H.COP, 8)
			rod(pt, c + UP * h * 0.62, c + UP * h * 0.8, 0.06, H.ORD, 8)
			rod(pt, c + UP * h * 0.8, c + UP * h, 0.028, H.ORD, 6)
	for d: float in [0.3, 0.55]: b(pt, x - 0.06, x + nx * 0.2 + 0.06, v - 0.06, v - 0.02, z + d * h, z + d * h + 0.05, I.YEL)
static func ammo(S, x0: float) -> void:      # rounds come up from the magazine in an armoured hoist and wait in racks; 5 m wide
	mark("ammunition point", S)
	var pt := M.part(S)
	b(pt, x0 + 0.3, x0 + 2.5, 53.6, 55.9, GA, GA + 3.0, H.WD, 0.06)      # hoist
	H.hazard(pt, q(x0 + 0.4, 53.59, GA + 2.75), q(x0 + 2.4, 53.59, GA + 2.75), 0.24, N)
	b(pt, x0 + 0.6, x0 + 2.2, 53.5, 53.6, GA + 0.5, GA + 2.4, F.BK)
	for k in 5: rod(pt, q(x0 + 0.8 + k * 0.3, 53.44, GA + 0.6), q(x0 + 0.8 + k * 0.3, 53.44, GA + 1.5), 0.085, H.COP, 8)
	for r in 2:
		for l in 3:
			var z := GA + 0.35 + l * 1.05
			b(pt, x0 + 3.2, x0 + 6.4, 53.9 + r * 1.05, 54.8 + r * 1.05, z - 0.08, z, I.STL)
			for k in 7: rod(pt, q(x0 + 3.45 + k * 0.44, 53.95 + r * 1.05, z + 0.17), q(x0 + 3.45 + k * 0.44, 54.7 + r * 1.05, z + 0.17), 0.15, H.ORD if (k + l) % 3 else H.COP, 8)
	for x: float in [3.2, 6.4]: b(pt, x0 + x - 0.06, x0 + x + 0.06, 53.85, 55.9, GA, GA + 3.4, I.YEL)
	shells(pt, x0 + 0.9, 49.4, GA + 0.42, 6, 4)      # loaded carts
	b(pt, x0 + 0.7, x0 + 2.4, 49.2, 50.4, GA + 0.2, GA + 0.42, I.YEL, 0.04)
	for e: float in [0.95, 2.15]:
		for d: float in [49.3, 50.3]: rod(pt, q(x0 + e - 0.08, d, GA + 0.16), q(x0 + e + 0.08, d, GA + 0.16), 0.16, H.RUB, 10)
	rod(pt, q(x0 + 2.4, 49.8, GA + 0.35), q(x0 + 3.3, 49.8, GA + 1.0), 0.03, I.STL, 6)
	mark("things", S)
static func fuel(S, x0: float) -> void:      # hose reels, pump and valves on the wall; 4 m wide
	mark("fuel point", S)
	var pt := M.part(S)
	for k in 2:
		var c := q(x0 + 1.0 + k * 1.9, 55.0, GA + 2.1)
		for d: float in [-0.35, 0.35]: K.ring(pt, T, c, N, 0.2, d - 0.03, 0.78, d + 0.03, I.YEL, false, 22)
		for j in 5: rod(pt, c + N * (-0.28 + j * 0.13), c + N * (-0.18 + j * 0.13), 0.62, H.RUB, 20)
		b(pt, c.x - 0.12, c.x + 0.12, 54.6, 55.9, GA, GA + 2.2, H.WD)
		B.disc(pt, T, c + N * 0.42, N, 0.2, Color8(150, 46, 38) if k else Color8(208, 160, 50), 14)
		hang(pt, c + N * 0.2 + X * 0.6, q(c.x + 0.5, 53.7, GA + 0.9), 0.5, 0.05, H.RUB)
		b(pt, c.x + 0.36, c.x + 0.64, 53.5, 53.8, GA, GA + 1.0, H.WD, 0.04)
		rod(pt, q(c.x + 0.5, 53.6, GA + 1.0), q(c.x + 0.5, 53.25, GA + 1.12), 0.045, BA.RED, 8)
	for k in 3:
		rod(pt, q(x0 + 0.4 + k * 0.22, 55.95, GA + 3.0), q(x0 + 0.4 + k * 0.22, 55.95, TOP), 0.07, [H.COP, BA.RED, I.STL][k], 8)
		rod(pt, q(x0 + 0.4 + k * 0.22, 55.95, GA + 3.0 + k * 0.2), q(x0 + 3.6, 55.95, GA + 3.0 + k * 0.2), 0.07, [H.COP, BA.RED, I.STL][k], 8)
	mark("things", S)

# ------------------------------------------------------------ overhead crane
static func crane(S, x: float, v: float, drop: float, x0: float, x1: float, load_ := true) -> void:
	mark("crane", S)
	var pt := M.part(S)
	for r: float in [3.2, 33.0]:
		b(pt, x0, x1, r - 0.24, r + 0.24, -6.62, -6.5, I.STL, 0.0)
		b(pt, x0, x1, r - 0.06, r + 0.06, -6.5, -5.75, I.STL, 0.0)
		b(pt, x0, x1, r - 0.24, r + 0.24, -5.75, -5.62, I.STL, 0.0)
		var k := x0 + 1.6
		while k < x1:
			b(pt, k - 0.1, k + 0.1, r - 0.2, r + 0.2, -5.62, TOP, H.WD)
			k += 5.6
		b(pt, x - 1.5, x + 1.5, r - 0.32, r + 0.32, -7.3, -6.68, I.YEL, 0.05)
		for e: float in [-1.1, 1.1]: for s: float in [-0.3, 0.3]: rod(pt, q(x + e, r + s - 0.05, -6.55), q(x + e, r + s + 0.05, -6.55), 0.17, F.BK, 10)
	for e: float in [-0.95, 0.95]:
		b(pt, x + e - 0.24, x + e + 0.24, 3.0, 33.2, -8.1, -7.1, I.YEL, 0.03)
		for k in 10: b(pt, x + e - 0.27, x + e + 0.27, 4.4 + k * 3.0, 4.5 + k * 3.0, -8.1, -7.1, I.YEL, 0.0)
	H.hazard(pt, q(x + 1.2, 15.0, -7.6), q(x + 1.2, 21.0, -7.6), 0.6, X)
	b(pt, x - 1.4, x + 1.4, v - 0.8, v + 0.8, -7.08, -6.9, F.N2)
	rod(pt, q(x - 0.75, v, -6.45), q(x + 0.75, v, -6.45), 0.36, I.STL, 16)
	b(pt, x + 0.78, x + 1.3, v - 0.35, v + 0.35, -6.9, -6.1, H.WD, 0.06)
	for e: float in [-0.25, -0.1, 0.1, 0.25]: rod(pt, q(x + e, v, -6.9), q(x + e, v, drop + 0.7), 0.022, H.RUB, 5)
	b(pt, x - 0.4, x + 0.4, v - 0.2, v + 0.2, drop + 0.2, drop + 0.75, I.YEL, 0.06)
	rod(pt, q(x, v, drop + 0.2), q(x, v, drop - 0.05), 0.09, F.BK, 8)
	if load_:      # a container of track links and road wheels
		mark("crane load", S)
		var z := drop - 1.6
		for e: float in [-1.0, 1.0]: for g: float in [-1.0, 1.0]: rod(pt, q(x, v, drop), q(x + e * 1.5, v + g * 1.05, z), 0.03, H.SHUT, 5)
		pt = M.part(S)
		b(pt, x - 1.65, x + 1.65, v - 1.15, v + 1.15, z - 2.2, z, H.ORD, 0.04)
		for k in 9: b(pt, x - 1.5 + k * 0.36, x - 1.36 + k * 0.36, v - 1.2, v + 1.2, z - 2.05, z - 0.15, H.ORD, 0.02)
		b(pt, x - 1.7, x + 1.7, v - 1.22, v + 1.22, z - 0.12, z + 0.03, I.DK)
		b(pt, x - 1.7, x + 1.7, v - 1.22, v + 1.22, z - 2.24, z - 2.08, I.DK)
	mark("things", S)

# ------------------------------------------------------------ workshop, under the gallery
static func pack(S, c: Vector3) -> void:      # tank engine and gearbox in one piece. c = middle of its underside
	var pt := M.part(S)
	var bx := func(x0, x1, y0, y1, z0, z1, rp, r := 0.03): B.bx(pt, T, c.x + x0, c.x + x1, c.y + y0, c.y + y1, c.z + z0, c.z + z1, rp, r)
	bx.call(-0.75, 0.75, -0.95, 0.95, 0.0, 0.10, I.DK)
	bx.call(0.05, 0.72, -0.85, 0.85, 0.10, 0.62, I.STL, 0.08)
	for s: float in [-1.0, 1.0]:
		bx.call(0.10 if s < 0 else 0.42, 0.36 if s < 0 else 0.68, -0.8, 0.8, 0.62, 0.92, F.N1, 0.05)      # cylinder heads
		for k in 6:
			var y := -0.68 + k * 0.27
			rod(pt, c + Vector3(0.39 + s * 0.30, y, 0.78), c + Vector3(0.39 + s * 0.42, y, 0.62), 0.05, H.COP, 7)
			bx.call(0.39 + s * 0.18 - 0.05, 0.39 + s * 0.18 + 0.05, y - 0.05, y + 0.05, 0.92, 0.99, BA.RED, 0.01)
	rod(pt, c + Vector3(0.39, -0.85, 0.72), c + Vector3(0.39, 0.85, 0.72), 0.09, H.SHUT, 10)
	bx.call(-0.72, -0.02, -0.62, 0.62, 0.10, 0.74, H.SHUT, 0.10)      # gearbox
	for k in 5: bx.call(-0.74, -0.70, -0.5 + k * 0.23, -0.44 + k * 0.23, 0.15, 0.7, I.STL, 0.01)
	for s: float in [-1.0, 1.0]:
		rod(pt, c + Vector3(-0.38, s * 0.62, 0.40), c + Vector3(-0.38, s * 0.95, 0.40), 0.22, I.STL, 16)
		for k in 8: rod(pt, c + Vector3(-0.38 + cos(k * PI / 4) * 0.16, s * 0.95, 0.40 + sin(k * PI / 4) * 0.16), c + Vector3(-0.38 + cos(k * PI / 4) * 0.16, s * 0.98, 0.40 + sin(k * PI / 4) * 0.16), 0.022, F.BK, 6)
		var f := c + Vector3(-0.38, s * 0.33, 0.76)      # cooling fans
		K.ring(pt, T, f, UP, 0.29, 0.0, 0.29, 0.10, F.N2, false, 20)
		B.disc(pt, T, f + UP * 0.06, UP, 0.27, Color8(18, 19, 22), 18)
		for k in 7: strip(pt, f + UP * 0.07, f + UP * 0.07 + Vector3(cos(k * TAU / 7), sin(k * TAU / 7), 0) * 0.26, 0.07, UP, Color8(120, 126, 134))
	for s: float in [-1.0, 1.0]: hang(pt, c + Vector3(-0.1, s * 0.5, 0.7), c + Vector3(0.3, s * 0.88, 0.5), 0.05, 0.035, H.RUB if s < 0 else BA.RED)
static func beam(S, x: float, v: float, hook: float) -> void:      # light bridge crane on rails under the gallery
	var pt := M.part(S)
	b(pt, x - 0.2, x + 0.2, 36.6, 46.9, -14.35, -13.95, I.YEL, 0.03)
	for r: float in [36.95, 46.5]:
		b(pt, x - 0.55, x + 0.55, r - 0.2, r + 0.2, -13.95, -13.75, F.N2)
	b(pt, x - 0.4, x + 0.4, v - 0.35, v + 0.35, -14.75, -14.37, H.WD, 0.05)
	rod(pt, q(x - 0.5, v, -14.56), q(x + 0.62, v, -14.56), 0.17, I.STL, 12)
	for d: float in [-0.05, 0.05]: rod(pt, q(x, v + d, -14.75), q(x, v + d, hook + 0.35), 0.018, H.RUB, 5)
	b(pt, x - 0.13, x + 0.13, v - 0.13, v + 0.13, hook + 0.05, hook + 0.38, I.YEL, 0.04)
	rod(pt, q(x, v, hook + 0.05), q(x, v, hook - 0.06), 0.05, F.BK, 8)
static func rails(S, x0: float, x1: float) -> void:
	var pt := M.part(S)
	for r: float in ([46.5] if x0 > -16.0 else [36.95, 46.5]): b(pt, x0, x1, r - 0.12, r + 0.12, -13.75, -13.3, I.STL, 0.02)
static func bench(S, x: float, v: float, w: float) -> void:      # bench against the wall with a tool board above
	var pt := M.part(S)
	b(pt, x, x + w, v - 0.8, v, FZ + 0.86, FZ + 0.94, BA.CREAM)
	for e: float in [0.0, w - 0.7]:
		b(pt, x + e, x + e + 0.7, v - 0.74, v, FZ, FZ + 0.86, BA.RED, 0.02)
		for k in 4: strip(pt, q(x + e + 0.08, v - 0.745, FZ + 0.18 + k * 0.2), q(x + e + 0.62, v - 0.745, FZ + 0.18 + k * 0.2), 0.03, N, Color8(20, 20, 22))
	b(pt, x, x + w, v - 0.06, v, FZ + 1.15, FZ + 2.35, H.WD)
	for k in int(w / 0.22): strip(pt, q(x + 0.15 + k * 0.22, v - 0.065, FZ + 1.35 + 0.1 * (k % 3)), q(x + 0.15 + k * 0.22 + 0.04 * (k % 2), v - 0.065, FZ + 2.15 - 0.12 * (k % 4)), 0.05 + 0.03 * (k % 3), N, [Color8(176, 180, 186), Color8(150, 46, 38), Color8(196, 150, 44)][k % 3])
	b(pt, x + w * 0.45, x + w * 0.45 + 0.25, v - 0.72, v - 0.4, FZ + 0.94, FZ + 1.16, F.N1, 0.04)      # vice
	b(pt, x + 0.2, x + 0.6, v - 0.6, v - 0.2, FZ + 0.94, FZ + 1.14, H.ORD)
	strip(pt, q(x + 0.2, v - 0.3, FZ + 2.6), q(x + w - 0.2, v - 0.3, FZ + 2.6), 0.14, -UP, BA.LAMP)
	b(pt, x + 0.1, x + w - 0.1, v - 0.38, v - 0.22, FZ + 2.61, FZ + 2.7, H.SHUT)
static func wheels(S, x: float, v: float, nx: int, nz: int) -> void:      # spare road wheels on pegs
	var pt := M.part(S)
	b(pt, x - 0.1, x + nx * 0.74 + 0.1, v - 0.08, v, FZ + 0.2, FZ + 0.5 + nz * 0.74, H.WD)
	for i in nx:
		for j in nz:
			var c := q(x + 0.37 + i * 0.74, v - 0.10, FZ + 0.75 + j * 0.74)
			rod(pt, c, c + N * 0.24, 0.33, H.RUB, 18)
			rod(pt, c + N * 0.24, c + N * 0.27, 0.24, I.STL, 16)
			rod(pt, c + N * 0.27, c + N * 0.32, 0.09, F.BK, 10)
static func trackroll(pt, x: float, v: float, z := FZ) -> void:      # spare track, rolled up
	for k in 3: K.ring(pt, T, q(x, v, z + 0.52), N, 0.22 + k * 0.11, -0.3, 0.22 + k * 0.11, 0.3, F.N1, false, 18)
	for s: float in [-1.0, 1.0]:
		for k in 3: K.ring(pt, T, q(x, v, z + 0.52), N * s, 0.16 + k * 0.11, 0.3, 0.24 + k * 0.11, 0.3, I.STL, false, 18)
	for k in 18: b(pt, x + cos(k * TAU / 18) * 0.47 - 0.05, x + cos(k * TAU / 18) * 0.47 + 0.05, v - 0.3, v + 0.3, z + 0.52 + sin(k * TAU / 18) * 0.47 - 0.05, z + 0.52 + sin(k * TAU / 18) * 0.47 + 0.05, F.BK, 0.01)
static func shelf(S, x: float, v: float, w: float, seed: int) -> void:
	var pt := M.part(S)
	for e: float in [0.0, w]: for d: float in [-0.85, -0.05]: b(pt, x + e - 0.05, x + e + 0.05, v + d - 0.05, v + d + 0.05, FZ, FZ + 4.4, I.YEL if d < -0.5 else I.STL)
	for l in 4:
		var z := FZ + 0.25 + l * 1.15
		b(pt, x, x + w, v - 0.88, v, z - 0.07, z, I.STL)
		var p := x + 0.12
		var k := seed + l
		while p < x + w - 0.7:
			var d: float = [0.6, 0.9, 0.5, 0.75][k % 4]
			b(pt, p, p + d, v - 0.8, v - 0.1, z, z + [0.45, 0.7, 0.85, 0.55][(k * 3) % 4], [H.ORD, H.WD, BA.BLKT, I.YEL, H.ORD][k % 5], 0.03)
			strip(pt, q(p + 0.1, v - 0.805, z + 0.22), q(p + 0.36, v - 0.805, z + 0.22), 0.12, N, Color8(206, 206, 194))
			p += d + 0.1
			k += 1
static func cart(S, x: float, v: float, col: Array) -> void:
	var pt := M.part(S)
	b(pt, x - 0.45, x + 0.45, v - 0.28, v + 0.28, FZ + 0.16, FZ + 0.95, col, 0.03)
	for k in 4: strip(pt, q(x - 0.38, v - 0.285, FZ + 0.28 + k * 0.19), q(x + 0.38, v - 0.285, FZ + 0.28 + k * 0.19), 0.025, N, Color8(26, 26, 28))
	for e: float in [-0.34, 0.34]: rod(pt, q(x + e, v - 0.3, FZ + 0.09), q(x + e, v + 0.3, FZ + 0.09), 0.09, H.RUB, 8)
	b(pt, x - 0.3, x + 0.05, v - 0.15, v + 0.1, FZ + 0.95, FZ + 1.08, I.STL)
static func steps(S, x: float, v: float, h: float, dir := 1.0) -> void:      # rolling steps up to a tank deck; v = the side against the tank
	var pt := M.part(S)
	b(pt, x - 0.6, x + 0.6, v - 0.9, v, FZ + h - 0.06, FZ + h, I.STL)
	var n := int(h / 0.26)
	for k in n: b(pt, x - 0.5, x + 0.5, v - 0.9 - (n - k) * 0.26, v - 0.9 - (n - k) * 0.26 + 0.24, FZ + k * 0.26 + 0.1, FZ + k * 0.26 + 0.14, I.STL)
	for e: float in [-0.56, 0.56]:
		rod(pt, q(x + e, v - 0.9 - n * 0.26, FZ + 0.12), q(x + e, v - 0.9, FZ + h - 0.05), 0.045, I.YEL, 6)
		rod(pt, q(x + e, v - 0.9 - n * 0.26, FZ + 1.1), q(x + e, v - 0.9, FZ + h + 0.95), 0.03, I.YEL, 6)
		rod(pt, q(x + e, v - 0.9, FZ + 0.08), q(x + e, v - 0.9, FZ + h + 0.95), 0.035, I.YEL, 6)
		rod(pt, q(x + e, v - 0.05, FZ + 0.08), q(x + e, v - 0.05, FZ + h), 0.035, I.YEL, 6)
		rod(pt, q(x + e, v - 0.9 - n * 0.26, FZ + 0.1), q(x + e, v - 0.9 - n * 0.26, FZ + 1.1), 0.03, I.YEL, 6)
		for d: float in [-0.9, -0.05]: rod(pt, q(x + e - 0.04, v + d, FZ + 0.08), q(x + e + 0.04, v + d, FZ + 0.08), 0.08, H.RUB, 8)
const MX := -8.2
const MV := 41.4
const HX := 9.0
static func workshop(S, x0: float, x1: float) -> void:
	mark("things", S)
	rails(S, x0, x1)
	var pt := M.part(S)
	for w: Array in [[-14.2, -2.6, 38.6, 44.2], [3.4, 15.0, 38.6, 44.2]]:      # painted stands
		for v: float in [w[2], w[3]]: H.hazard(pt, q(w[0], v, FZ + 0.004), q(w[1], v, FZ + 0.004), 0.18, UP)
		for x: float in [w[0], w[1]]: H.hazard(pt, q(x, w[2], FZ + 0.004), q(x, w[3], FZ + 0.004), 0.18, UP)
	# main battle tank with its turret lifted off
	var tt := M.sub(T, q(MX, MV, FZ), 0.0)
	mark("tank hull", S)
	U1._mbt_run(S, tt, {})
	U1._mbt_hull(S, tt, {})
	mark("things", S)
	pt = M.part(S)
	var c := q(MX + U1.TC, MV, FZ + U1.GZ)
	K.ring(pt, T, c, UP, 1.02, 0.08, 1.36, 0.08, I.STL, false, 36)
	K.ring(pt, T, c, UP, 1.36, 0.0, 1.36, 0.08, I.STL, false, 36)
	B.disc(pt, T, c + UP * 0.085, UP, 1.02, Color8(12, 13, 15), 32)
	for k in 36: strip(pt, c + UP * 0.09 + Vector3(cos(k * TAU / 36), sin(k * TAU / 36), 0) * 0.98, c + UP * 0.09 + Vector3(cos(k * TAU / 36), sin(k * TAU / 36), 0) * 1.06, 0.07, UP, Color8(190, 194, 200))      # ring gear
	var up := 1.5
	mark("tank turret", S)
	U1._mbt_turret(S, M.sub(T, q(MX + U1.TC, MV, FZ + up), 0.0), {})
	pt = M.part(S)
	var u := q(MX + U1.TC, MV, FZ + up)
	K.ring(pt, T, u, UP, 1.0, 1.10, 1.0, 1.20, I.STL, false, 30)
	for k in 6: rod(pt, u + Vector3(cos(k * TAU / 6) * 0.86, sin(k * TAU / 6) * 0.86, 1.18), u + Vector3(cos(k * TAU / 6) * 0.80, sin(k * TAU / 6) * 0.80, 0.30), 0.03, I.STL, 6)
	K.ring(pt, T, u, UP, 0.86, 0.26, 0.86, 0.32, I.DK, false, 24)
	B.disc(pt, T, u + UP * 0.255, -UP, 0.86, Color8(40, 43, 49), 24)
	b(pt, u.x - 0.3, u.x + 0.3, MV - 0.25, MV + 0.25, u.z + 0.32, u.z + 0.75, F.BK, 0.05)
	mark("workshop crane 1", S)
	beam(S, u.x - 0.25, MV, FZ + up + 3.3)
	pt = M.part(S)
	for e: Array in [[0.9, 1.2], [0.9, -1.2], [-2.2, 1.2], [-2.2, -1.2]]: rod(pt, q(u.x - 0.25, MV, FZ + up + 3.26), u + Vector3(e[0], e[1], 1.96), 0.022, H.SHUT, 5)
	# hunter tank with its engine coming out
	veh(S, "hunter_tank", HX, MV, FZ, 0.0, {"turret": 1.1})      # turret swung out of the way of the engine deck
	pt = M.part(S)
	var hz := FZ + 1.33
	for s: float in [-1.0, 1.0]:
		b(pt, HX - 3.32, HX - 1.72, MV + s * 1.10 - 0.05, MV + s * 1.10 + 0.05, hz - 0.1, hz + 0.24, F.N2)
	for x: float in [-3.32, -1.80]: b(pt, HX + x, HX + x + 0.08, MV - 1.10, MV + 1.10, hz - 0.1, hz + 0.24, F.N2)
	M.dpoly(pt, T, [q(HX - 3.24, MV - 1.05, hz + 0.215), q(HX - 1.8, MV - 1.05, hz + 0.215), q(HX - 1.8, MV + 1.05, hz + 0.215), q(HX - 3.24, MV + 1.05, hz + 0.215)], Color8(10, 11, 13), UP)
	K.fc(pt, T, [q(HX - 3.24, MV - 1.05, hz + 0.21), q(HX - 1.8, MV - 1.05, hz + 0.21), q(HX - 1.8, MV + 1.05, hz + 0.21), q(HX - 3.24, MV + 1.05, hz + 0.21)], q(HX - 2.5, MV, hz - 1.0), F.BK)
	mark("engine", S)
	var e0 := q(HX - 2.52, MV, FZ + 2.7)
	pack(S, e0)
	mark("workshop crane 2", S)
	beam(S, e0.x, MV, FZ + 4.75)
	pt = M.part(S)
	for e: float in [-1.0, 1.0]: for g: float in [-1.0, 1.0]: rod(pt, q(e0.x, MV, FZ + 4.7), e0 + Vector3(e * 0.62, g * 0.8, 0.10 if e < 0 else 0.62), 0.02, H.SHUT, 5)
	mark("things", S)
	for k in 2:      # deck plates taken off, leaning on a trestle
		K.pl(M.part(S), T, [q(3.9 + k * 0.1, 38.9 + k * 0.12, FZ + 0.05), q(5.4 + k * 0.1, 38.9 + k * 0.12, FZ + 0.05), q(5.4 + k * 0.1, 39.35 + k * 0.12, FZ + 1.0), q(3.9 + k * 0.1, 39.35 + k * 0.12, FZ + 1.0)], Vector3(0, 0.9, 0.42), 0.05, 0.02, H.ORD)
	# spare engine on its stand
	mark("spare engine", S)
	pack(S, q(0.5, 41.2, FZ + 0.55))
	pt = M.part(S)
	for e: float in [-0.7, 0.7]: for g: float in [-0.8, 0.8]: rod(pt, q(0.5 + e, 41.2 + g, FZ), q(0.5 + e, 41.2 + g, FZ + 0.55), 0.06, I.YEL, 8)
	for g: float in [-0.8, 0.8]: b(pt, -0.4, 1.4, 41.2 + g - 0.06, 41.2 + g + 0.06, FZ + 0.42, FZ + 0.55, I.YEL)
	mark("things", S)
	# along the wall
	wheels(S, -13.8, 47.9, 5, 4)
	bench(S, -9.4, 47.9, 4.2)
	shelf(S, -4.4, 47.9, 3.6, 1)
	shelf(S, 0.2, 47.9, 3.6, 3)
	bench(S, 5.0, 47.9, 4.2)
	pt = M.part(S)
	for k in 4:      # spare gun barrels on wall brackets
		rod(pt, q(-9.4, 47.55, FZ + 3.2 + k * 0.45), q(-4.7, 47.55, FZ + 3.2 + k * 0.45), 0.12, F.N1, 10)
		rod(pt, q(-7.6, 47.55, FZ + 3.2 + k * 0.45), q(-6.8, 47.55, FZ + 3.2 + k * 0.45), 0.17, H.ORD, 10)
	for x: float in [-9.0, -5.2]: b(pt, x - 0.06, x + 0.06, 47.35, 47.9, FZ + 2.95, FZ + 5.0, I.YEL)
	for k in 3: trackroll(pt, 10.6 + k * 1.25, 47.1)
	for k in 2: trackroll(pt, 11.2 + k * 1.25, 47.1, FZ + 0.98)
	BA.pipes(pt, x0, x1, 47.4, GA - 1.6)
	if x0 < -16.0: BA.lamps(pt, x0 + 0.6, x1 - 0.4, 38.4, -13.42)      # left out of the close-up, like the front crane rail
	BA.lamps(pt, x0 + 0.6, x1 - 0.4, 44.6, -13.42)
	cart(S, -1.4, 43.6, BA.RED)
	cart(S, 2.6, 43.4, BA.RED)
	steps(S, MX + 0.4, MV - 2.08, 1.15)
	pt = M.part(S)
	b(pt, -13.9, -13.1, 40.6, 42.2, FZ, FZ + 1.1, H.WD, 0.06)      # compressor with its hose
	rod(pt, q(-13.5, 40.7, FZ + 1.45), q(-13.5, 42.1, FZ + 1.45), 0.34, BA.RED, 14)
	hang(pt, q(-13.1, 40.9, FZ + 0.7), q(MX - 3.2, 39.2, FZ + 0.12), 0.15, 0.03, H.RUB)
	# people
	who(S, MX + 0.4, MV - 2.5, FZ + 1.15, -IN, "white", "point")
	who(S, MX - 2.6, 38.7, FZ, -IN, "field", "kneel")
	who(S, MX + 3.9, 38.9, FZ, -IN * 1.5, "field", "wave")
	who(S, HX - 4.4, 41.9, FZ, 0.0, "purple", "work")
	who(S, HX - 2.4, 38.75, FZ, -IN, "yellow", "point")
	who(S, 1.9, 40.9, FZ, PI, "purple", "work")
	who(S, 7.2, 46.6, FZ, -IN, "field", "work")
	who(S, -7.6, 46.6, FZ, -IN, "field", "work")
	who(S, 12.6, 38.8, FZ, -IN, "field", "kneel")
	pt = M.part(S)
	var w0 := q(12.6, 39.3, FZ + 0.42)      # welding spark
	B.disc(pt, T, w0, N, 0.10, Color(0.85, 0.95, 1.0, 0.985), 10)
	for k in 9: strip(pt, w0, w0 + Vector3(cos(k * 0.75 + 0.3), 0.3, sin(k * 0.75 + 0.3)) * (0.22 + 0.05 * (k % 3)), 0.012, N, Color(1.0, 0.8, 0.5, 0.985))

# ------------------------------------------------------------ walker bay
static func gantry(S, x: float, v: float, w: float, hs: Array, reach: Array) -> void:      # tower behind a walker; its bridges slide out to the machine (toward the middle of the ship)
	mark("gantry", S)
	var pt := M.part(S)
	var top: float = FZ + hs[-1] + 1.1
	for e: float in [-1.0, 1.0]:
		for d: float in [0.0, 1.8]:
			b(pt, x + e * w * 0.5 - 0.10, x + e * w * 0.5 + 0.10, v + d - 0.10, v + d + 0.10, FZ, top, I.YEL, 0.02)
			b(pt, x + e * w * 0.5 - 0.2, x + e * w * 0.5 + 0.2, v + d - 0.2, v + d + 0.2, FZ, FZ + 0.08, I.DK)
		rod(pt, q(x + e * w * 0.5, v, FZ + 0.2), q(x + e * w * 0.5, v + 1.8, FZ + hs[0] - 0.2), 0.045, I.YEL, 6)
	for k in hs.size():
		var z: float = FZ + hs[k]
		var r: float = reach[k]
		b(pt, x - w * 0.5, x + w * 0.5, v - 0.1, v + 1.9, z - 0.12, z, H.WD, 0.0)
		H.hazard(pt, q(x - w * 0.5, v - 0.105, z - 0.06), q(x + w * 0.5, v - 0.105, z - 0.06), 0.12, N)
		b(pt, x - 0.62, x + 0.62, v - r, v, z - 0.11, z - 0.01, I.STL, 0.0)      # sliding bridge
		for e: float in [-0.58, 0.58]: H.rail(pt, q(x + e, v - r + 0.05, z), q(x + e, v - 0.05, z), 1.0)
		for e: float in [-1.0, 1.0]:
			H.rail(pt, q(x + e * 0.62, v - 0.05, z), q(x + e * w * 0.5, v - 0.05, z), 1.0)
			H.rail(pt, q(x + e * w * 0.5, v, z), q(x + e * w * 0.5, v + 1.8, z), 1.0)
	H.ladder(pt, q(x + w * 0.5 + 0.42, v + 1.4, FZ), hs[-1] + 1.0, X)
	b(pt, x - w * 0.5 + 0.15, x - w * 0.5 + 1.0, v + 1.0, v + 1.7, FZ, FZ + 1.7, H.WD, 0.04)      # charger
	for k in 3: strip(pt, q(x - w * 0.5 + 0.25, v + 0.99, FZ + 1.5 - k * 0.12), q(x - w * 0.5 + 0.7, v + 0.99, FZ + 1.5 - k * 0.12), 0.05, N, V.GO if k else V.AMB)
	mark("things", S)
static func walkers(S) -> void:
	for x: float in [-13.6, 0.0]:
		jug(S, x, 27.4, FZ, IN, {"pods": 1.0} if x < -1.0 else {})
		gantry(S, x, 32.2, 3.4, [3.0, 5.2], [1.4, 1.4])
		var pt := M.part(S)
		for e: float in [-1.0, 1.0]: hang(pt, q(x + e * 1.2, 32.2, FZ + 5.9), q(x + e * 0.9, 29.6, FZ + 4.3), 0.25, 0.05, H.RUB if e < 0 else BA.RED)
		who(S, x, 31.3, FZ + 3.0, IN, "red", "work")
	for x: float in [9.6, 15.4]:
		veh(S, "light_mech", x, 28.6, FZ)
		gantry(S, x, 31.4, 2.6, [2.4, 4.7], [1.3, 1.2])
		who(S, x, 30.8, FZ + 2.4, IN, "red" if x < 10.0 else "purple", "work")
	var pt := M.part(S)
	for x: float in [-13.6, 0.0]:
		for e: float in [-5.6, 5.6]: H.hazard(pt, q(x + e, 21.6, FZ + 0.004), q(x + e, 34.0, FZ + 0.004), 0.2, UP)
	for x: float in [7.2, 12.5, 17.8]: H.hazard(pt, q(x, 24.4, FZ + 0.004), q(x, 34.0, FZ + 0.004), 0.2, UP)
	mark("missile cart", S)
	for k in 2:
		var x := -9.0 + k * 1.8
		b(pt, x - 0.7, x + 0.7, 19.6, 21.0, FZ + 0.2, FZ + 0.4, I.YEL, 0.04)
		for j in 6: rod(pt, q(x - 0.5 + (j % 3) * 0.45, 19.5, FZ + 0.58 + int(j / 3.0) * 0.34), q(x - 0.5 + (j % 3) * 0.45, 21.1, FZ + 0.58 + int(j / 3.0) * 0.34), 0.14, H.ORD if j % 2 else BA.TEEW, 10)
		for e: float in [-0.5, 0.5]: for d: float in [19.8, 20.8]: rod(pt, q(x + e - 0.08, d, FZ + 0.16), q(x + e + 0.08, d, FZ + 0.16), 0.16, H.RUB, 10)
	mark("things", S)
	who(S, -9.9, 19.2, FZ, 0.3, "red", "point")
static func mastodon(S, x: float, v: float) -> void:      # rear ramp down, a Blackline squad walking in
	mark("mastodon", S)
	MD.mastodon(S, M.sub(T, q(x, v, FZ), 0.0), {"hk": 3, "ramp": 1.0, "door": 0.0, "lamp": 0.4})
	for k in 6:
		mark("robot %d" % k, S)
		H.bot(S, q(x - 11.0 - int(k / 2.0) * 1.7, v - 0.55 + (k % 2) * 1.1, FZ), 0.0, 1.0 if (k + int(k / 2.0)) % 2 else -1.0)
	mark("things", S)

# ------------------------------------------------------------ one bay, port half
static func bay(S, no: String, cut := true, far := false) -> void:
	paint(S, XA if cut else -17.0, XB)
	for k in 6: veh(S, "mbt", -13.0 + k * 5.2, 13.6, FZ, IN, {}, not far)
	for k in 3: veh(S, ["ifv", "tactical_apc", "ifv"][k], 5.6 + k * 4.5 - (0.2 if k == 2 else 0.0), 28.6, FZ, IN, {}, not far)
	column(S, 16.0, no)

static func done(S) -> void:
	for p in S:
		for f in p.f: f.glass = true

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	T = T0
	H.T = T0
	V.T = T0
	BA.T = T0
	B.lit = 1.0
	nv = 0
	MARK = [["shell", 0]]
	F.rng.seed = 7
	R.B.rng.seed = 7
	I.CUT = []
	match String(st.scene):
		"garage":
			floor_(S, XA, XB, 0.0)
			under(S, XA, XB)
			gallery(S, XA, XB)
			mark("things", S)
			bay(S, "3")
			column(S, -18.0, "4")
			workshop(S, XA, XB)
			hoist(S, [true, true])
			gload(S)
			ammo(S, -18.7)
			fuel(S, 12.3)
			veh(S, "hunter_tank", -6.4, 29.6, FZ, -0.2)
			who(S, 1.0, 27.4, FZ, PI, "yellow", "wave")
			who(S, 2.6, 21.0, FZ, 0.4, "field", "stand")
			who(S, 3.4, 21.6, FZ, PI + 0.4, "green", "stand")
			who(S, -12.0, 3.2, FZ, 0.0, "yellow", "stand")
		"workshop":
			floor_(S, -15.4, 15.6, 35.2)
			under(S, -15.4, 15.6)
			workshop(S, -15.4, 15.6)
		"gload":
			gallery(S, XA, XB)
			for i in S[0].f.size(): S[0].f[i]["nocast"] = true
			hoist(S, [true, true])
			gload(S)
			ammo(S, -18.7)
			fuel(S, 12.3)
		"walkers":
			floor_(S, -20.0, 18.8, 4.0, 35.0)
			var pt := M.part(S)
			lane(pt, -20.0, 18.8, 18.4, FZ)
			for x: float in [-14.0, 6.0]: arrow(pt, q(x, 5.2, FZ), X)
			column(S, 16.0, "5", FZ + 7.0)
			column(S, -18.0, "6", FZ + 7.0)
			walkers(S)
			mastodon(S, 9.6, 11.6)
		"gbay":      # check only: the parking rows
			floor_(S, XA, XB, 0.0)
			mark("things", S)
			bay(S, "3")
			column(S, -18.0, "4")
			veh(S, "hunter_tank", -6.4, 29.6, FZ, -0.2)
		"gramp":      # check only: the ramp and what stands round it
			mark("gallery", S)
			gallery(S, -17.0, 17.0, [-5.0, 4.0])
			mark("things", S)
			for x: float in [-18.0, 16.0]: column(S, x, "4")
			ramp(S, 38.0)
			for k in 6: veh(S, "mbt", -13.0 + k * 5.2, 13.6, FZ, IN, {}, true)
			veh(S, "ifv", 13.9, 41.4, GA)
		"gdown":      # check only: the way down to the belly deck
			mark("floor", S)
			floor_(S, -17.0, 17.0, 0.0, 25.2)
			floor_(S, -17.0, 17.0, 33.6)
			floor_(S, 15.0, 17.0, 25.2, 33.6)
			mark("way down", S)
			pit(S)
			mark("under", S)
			under(S, -17.0, 17.0)
			mark("gallery", S)
			gallery(S, -17.0, 17.0, [])
			mark("trucks", S)
			for k in 6: veh(S, "logistics_truck", -13.0 + k * 5.2, 12.0, FZ, IN, {}, true)
			mark("workshop", S)
			veh(S, "hunter_tank", -6.0, 42.0, FZ, 0.0)
			veh(S, "mbt", 7.0, 42.0, FZ, 0.0)
		"ghall": hall(S)
		"gheavy": heavy(S)
	done(S)

static func gload(S) -> void:      # tanks back on, so upstairs they drive straight off under the dropship
	veh(S, "hunter_tank", -7.7, 52.1, GA, IN, {"turret": -0.36})
	veh(S, "hunter_tank", -3.7, 52.1, GA, IN, {"turret": -0.36})
	veh(S, "laser_tank", 5.7, 47.6, GA, IN)
	who(S, 8.6, 43.2, GA, -2.3, "yellow", "wave")
	who(S, -9.8, 47.6, GA, 0.5, "white", "point")
	veh(S, "ifv", 13.9, 41.2, GA, IN, {}, true)
	veh(S, "tactical_apc", -15.6, 41.2, GA, IN, {}, true)
	who(S, -15.9, 48.6, GA, -IN, "red", "work")
	who(S, 14.4, 52.6, GA, -IN, "purple", "work")
	who(S, 0.6, 40.4, GA, 2.0, "yellow", "stand")

static func ram(pt, c: Vector3, z1: float) -> void:      # telescoping lift ram in three stages
	var h := (z1 - FZ) / 3.0
	for k in 3:
		var r: float = [1.25, 0.98, 0.72][k]
		rod(pt, c + UP * h * k, c + UP * h * (k + 1), r, [H.WD, I.STL, H.SHUT][k], 24)
		rod(pt, c + UP * (h * (k + 1) - 0.35), c + UP * h * (k + 1), r + 0.12, I.YEL if k == 0 else F.N1, 24)
	rod(pt, c, c + UP * 0.35, 1.8, F.BK, 24)
static func heavy(S) -> void:      # x = 0 is the middle of the pit, 33 x 36 m, garage floor to launch strip
	var pt := M.part(S)
	var z := -6.5
	BA.slab(pt, -16.5, 31.6, -18.0, 18.0, FZ - 0.7, FZ - 0.012, H.WD)
	BA.tiles(pt, -15.6, 31.6, -18.0, 17.2, FZ, 2.4, H.DKP, H.DKQ, 3)
	b(pt, -16.5, -15.6, -18.0, 18.0, FZ, 14.4, H.WL, 0.0)
	b(pt, -15.6, 16.5, 17.2, 18.0, FZ, 14.4, H.WL, 0.0)
	b(pt, -16.5, -15.6, -18.02, -18.0, FZ, 14.4, I.SEC, 0.0)
	b(pt, 16.5, 16.52, 17.2, 18.0, FZ, 14.4, I.SEC, 0.0)
	BA.slab(pt, -21.0, -15.6, -18.0, 22.0, 14.4, 15.96, H.WD)
	BA.slab(pt, -15.6, 16.5, 17.2, 22.0, 14.4, 15.96, H.WD)
	BA.tiles(pt, -21.0, -15.6, -18.0, 22.0, 15.97, 2.7, H.DKQ, H.DKP, 3)
	BA.tiles(pt, -15.6, 16.5, 17.2, 22.0, 15.97, 2.4, H.DKQ, H.DKP, 3)
	H.hazard(pt, q(-15.9, -17.8, 15.98), q(-15.9, 17.5, 15.98), 0.6, UP)
	H.hazard(pt, q(-15.6, 17.5, 15.98), q(16.4, 17.5, 15.98), 0.6, UP)
	for j in 9:
		for i in 7: H.panel(pt, q(-15.6, 17.1 - i * 5.0, FZ + 0.1 + j * 3.8), Vector3(0, 5.0, 0), 3.8, X, i + j * 3)
		for i in 6: H.panel(pt, q(-15.4 + i * 5.3, 17.2, FZ + 0.1 + j * 3.8), Vector3(5.3, 0, 0), 3.8, N, i * 2 + j * 3)
	for v: float in [-10.6, 10.6]:      # guide rails on the walls
		b(pt, -15.55, -15.1, v - 0.4, v + 0.4, FZ, 14.4, I.STL)
		b(pt, -15.1, -14.95, v - 0.16, v + 0.16, FZ, 14.4, H.SHUT)
	for x: float in [-9.4, 9.4]:
		b(pt, x - 0.4, x + 0.4, 16.7, 17.15, FZ, 14.4, I.STL)
		b(pt, x - 0.16, x + 0.16, 16.55, 16.7, FZ, 14.4, H.SHUT)
	for k in 4:
		strip(pt, q(-15.5, -6.0, FZ + 4.0 + k * 8.6), q(-15.5, 6.0, FZ + 4.0 + k * 8.6), 0.35, X, H.WARM)
		strip(pt, q(-6.0, 17.1, FZ + 4.0 + k * 8.6), q(6.0, 17.1, FZ + 4.0 + k * 8.6), 0.35, N, H.WARM)
	for d: Array in [[-5.0, "1"], [-12.5, "2"]]:      # deck marks: garage gallery and garage ceiling
		strip(pt, q(-15.5, -17.0, d[0]), q(-15.5, 17.0, d[0]), 0.16, X, AMB)
		strip(pt, q(-15.4, 17.1, d[0]), q(16.4, 17.1, d[0]), 0.16, N, AMB)
	H.ladder(pt, q(14.6, 16.95, FZ), 34.0, X)
	mark("rams", S)
	pt = M.part(S)
	for x: float in [-11.0, 11.0]: for v: float in [-12.5, 12.5]: ram(pt, q(x, v, FZ), z - 1.5)
	mark("platform", S)
	pt = M.part(S)
	b(pt, -14.6, 15.4, -16.6, 16.3, z - 0.3, z - 0.012, H.DKP, 0.03)
	BA.tiles(pt, -14.6, 15.4, -16.6, 16.3, z, 2.5, H.DKP, H.DKQ, 3)
	sockets(pt, -14.6, 15.4, -16.6, 16.3, z)
	for v: float in [-16.5, -8.3, 0.0, 8.3, 16.0]:
		b(pt, -14.5, 15.3, v - 0.12, v + 0.12, z - 1.5, z - 1.3, I.YEL)
		for i in 12:
			rod(pt, q(-14.4 + i * 2.47, v, z - 1.4), q(-13.16 + i * 2.47, v, z - 0.3), 0.07, I.YEL, 6)
			rod(pt, q(-13.16 + i * 2.47, v, z - 0.3), q(-11.93 + i * 2.47, v, z - 1.4), 0.07, I.YEL, 6)
	for x: float in [-14.5, -7.0, 0.4, 7.8, 15.2]:
		b(pt, x - 0.12, x + 0.12, -16.5, 16.2, z - 1.5, z - 1.3, I.YEL)
		for i in 13:
			rod(pt, q(x, -16.4 + i * 2.5, z - 1.4), q(x, -15.15 + i * 2.5, z - 0.3), 0.07, I.YEL, 6)
			rod(pt, q(x, -15.15 + i * 2.5, z - 0.3), q(x, -13.9 + i * 2.5, z - 1.4), 0.07, I.YEL, 6)
	H.hazard(pt, q(15.41, -16.6, z - 0.15), q(15.41, 16.3, z - 0.15), 0.28, X)
	H.hazard(pt, q(15.4, -16.61, z - 0.15), q(-14.6, -16.61, z - 0.15), 0.28, N)
	for v: float in [-10.6, 10.6]: b(pt, -14.95, -14.3, v - 0.5, v + 0.5, z - 0.9, z + 0.7, F.BK, 0.05)
	for x: float in [-9.4, 9.4]: b(pt, x - 0.5, x + 0.5, 15.9, 16.55, z - 0.9, z + 0.7, F.BK, 0.05)
	mark("things", S)
	for v: float in [13.0, 7.6, 2.2]: for x: float in [-10.0, 3.4]: veh(S, "mbt", x, v, z, 0.0, {}, true)
	jug(S, -7.6, -8.4, z, 0.0)
	for v: float in [-12.6, -6.4]: veh(S, "light_mech", 8.4, v, z, 0.0)
	who(S, 13.4, -1.2, z, 2.6, "yellow", "stand")
	who(S, 13.4, -9.6, z, 2.8, "yellow", "point")
	pt = M.part(S)
	H.hazard(pt, q(17.4, -18.0, FZ + 0.004), q(17.4, 17.2, FZ + 0.004), 0.6, UP)      # gate line: nobody past it while the lift is up
	H.rail(pt, q(18.2, -17.6, FZ), q(18.2, 16.8, FZ))
	veh(S, "mbt", 26.4, 6.0, FZ, PI, {}, true)
	who(S, 20.4, -1.0, FZ, PI, "yellow", "stand")
	who(S, 21.4, -2.2, FZ, PI, "field", "stand")

# ------------------------------------------------------------ down the length of the hall
static var TPL: Array = []
static func stamp(S, k: int, X0: Transform3D, bare := false) -> void:
	var n0: int = S.size()
	for p in TPL[k]:
		var c: Dictionary = p.duplicate(true)
		if bare: c.dec = []
		S.append(c)
	K.move(S, n0, X0)
static func pit(S) -> void:      # where the drive ramp to the belly deck leaves the garage; 14 m down over 66 m
	var pt := M.part(S)
	var z1 := FZ - 32.0 * 14.0 / 66.0
	K.fc(pt, T, [q(15.0, 25.2, FZ), q(15.0, 33.6, FZ), q(-17.0, 33.6, z1), q(-17.0, 25.2, z1)], q(0, 29, -40), H.DKP)
	var n := Vector3(-14.0, 0, 66.0).normalized()
	for k in 25: strip(pt, q(14.2 - k * 1.28, 25.7, lerpf(FZ, z1, (0.8 + k * 1.28) / 32.0)), q(14.2 - k * 1.28, 33.1, lerpf(FZ, z1, (0.8 + k * 1.28) / 32.0)), 0.13, n, Color8(150, 156, 164))
	for s: Array in [[25.2, 1.0], [33.6, -1.0]]:
		K.fc(pt, T, [q(15.0, s[0], FZ), q(-17.0, s[0], FZ), q(-17.0, s[0], z1)], q(0, s[0] - s[1], FZ), H.WL)
		H.hazard(pt, q(-17.0, s[0] - s[1] * 0.3, FZ + 0.006), q(15.0, s[0] - s[1] * 0.3, FZ + 0.006), 0.5, UP)
		H.rail(pt, q(-17.0, s[0] - s[1] * 0.12, FZ), q(15.0, s[0] - s[1] * 0.12, FZ))
	(VEH["mbt"] as GDScript).call("mbt", S, M.sub(T, q(2.0, 29.4, lerpf(FZ, z1, 13.0 / 32.0)), PI, -atan2(14.0, 66.0)), {})
static func half(kind: String) -> Array:      # one bay, one side
	var S: Array = []
	if kind == "down":
		floor_(S, -17.0, 17.0, 0.0, 25.2)
		floor_(S, -17.0, 17.0, 33.6)
		floor_(S, 15.0, 17.0, 25.2, 33.6)
		pit(S)
	else: floor_(S, -17.0, 17.0, 0.0)
	paint(S, -17.0, 17.0)
	under(S, -17.0, 17.0)
	gallery(S, -17.0, 17.0, [-5.0, 4.0] if kind == "top" else [])
	hoist(S, [true, false])
	for x: float in [-7.7, -3.7]: veh(S, "hunter_tank", x, 52.1, GA, IN, {"turret": -0.36})
	for k in 2: veh(S, "ifv" if k else "hunter_tank", 13.9 if k else -15.0, 41.4, GA, IN)
	match kind:
		"tanks":
			for k in 6: veh(S, "mbt", -13.0 + k * 5.2, 13.6, FZ, IN, {}, true)
			for k in 3: veh(S, ["ifv", "tactical_apc", "ifv"][k], 3.0 + k * 4.6, 28.6, FZ, IN, {}, true)
		"guns":
			for k in 6: veh(S, "sp_howitzer" if k < 4 else "spaag", -13.0 + k * 5.2, 12.6, FZ, IN, {}, true)
			for k in 3: veh(S, "laser_tank", 3.0 + k * 4.6, 28.6, FZ, IN, {}, true)
		"ramp", "top":
			for k in 6: veh(S, "mbt", -13.0 + k * 5.2, 13.6, FZ, IN, {}, true)
		"trucks", "down":
			for k in 6: veh(S, "logistics_truck", -13.0 + k * 5.2, 12.0, FZ, IN, {}, true)
			if kind == "trucks": for k in 3: veh(S, "tactical_apc", 3.0 + k * 4.6, 28.6, FZ, IN, {}, true)
	var pt := M.part(S)
	wheels(S, -13.8, 47.9, 5, 4)
	shelf(S, -4.4, 47.9, 3.6, 1)
	shelf(S, 0.2, 47.9, 3.6, 3)
	BA.lamps(pt, -16.8, 16.8, 38.4, -13.42)
	veh(S, "hunter_tank", -6.0, 42.0, FZ, 0.0)
	veh(S, "mbt", 7.0, 42.0, FZ, 0.0)
	pt = M.part(S)      # ceiling
	b(pt, -17.0, 17.0, 0.0, 56.2, TOP, TOP + 0.5, H.WD, 0.0)
	for k in 6: b(pt, -17.0 + k * 5.67, -16.6 + k * 5.67, 0.0, 46.0, TOP - 0.55, TOP, H.WL, 0.02)
	for r: float in [3.2, 33.0]:
		b(pt, -17.0, 17.0, r - 0.24, r + 0.24, -6.62, -6.5, I.STL, 0.0)
		b(pt, -17.0, 17.0, r - 0.06, r + 0.06, -6.5, -5.55, I.STL, 0.0)
	for v: float in [9.0, 18.0, 27.0, 40.0]:
		for k in 6:
			b(pt, -16.2 + k * 5.67, -12.4 + k * 5.67, v - 0.35, v + 0.35, -5.75, -5.55, H.SHUT, 0.03)
			strip(pt, q(-16.1 + k * 5.67, v, -5.75), q(-12.5 + k * 5.67, v, -5.75), 0.5, -UP, H.WARM)
	for k in 4: rod(pt, q(-17.0, 0.6 + k * 0.5, -5.9), q(17.0, 0.6 + k * 0.5, -5.9), [0.2, 0.12, 0.16, 0.1][k], [I.STL, H.COP, H.WL, BA.RED][k], 10)
	for f in pt.f: f["nocast"] = true
	for p in S: for f in p.f: if f.w[0].z > -5.7: f["nocast"] = true
	return S
const RUN := 34.0
static func ramp(S, x: float) -> void:      # floor to gallery, x = its foot, climbing aft
	mark("ramp", S)
	var pt := M.part(S)
	var a := 27.6
	var c := 34.0
	var e := x - RUN
	var h := GA
	for s: Array in [[a, N], [c, -N]]: K.fc(pt, T, [q(x, s[0], FZ), q(e, s[0], FZ), q(e, s[0], h)], q((x + e) * 0.5, (a + c) * 0.5, FZ + 1.0), H.WL)
	K.fc(pt, T, [q(x, a, FZ), q(x, c, FZ), q(e, c, h), q(e, a, h)], q((x + e) * 0.5, (a + c) * 0.5, FZ - 3.0), H.DKP)
	b(pt, e - 9.0, e, a, 36.02, h - 0.8, h, I.GAR, 0.0)
	for d: float in [-8.6, -0.6]: b(pt, e + d - 0.4, e + d + 0.4, a + 0.1, a + 0.9, FZ, h - 0.8, H.WL, 0.04)
	var n := Vector3(h - FZ, 0, RUN).normalized()
	for k in 40:
		var t := (k + 0.5) / 40.0
		strip(pt, q(lerpf(x, e, t), a + 0.5, lerpf(FZ, h, t)), q(lerpf(x, e, t), c - 0.5, lerpf(FZ, h, t)), 0.12, n, Color8(150, 156, 164))      # grip bars
	for s: float in [a + 0.12, c - 0.12]:
		H.hazard(pt, q(x, s, FZ), q(e, s, h), 0.24, n)
		for k in 18: rod(pt, q(lerpf(x, e, k / 17.0), s, lerpf(FZ, h, k / 17.0)), q(lerpf(x, e, k / 17.0), s, lerpf(FZ, h, k / 17.0) + 1.1), 0.035, I.YEL, 6)
		for d: float in [0.55, 1.1]: rod(pt, q(x, s, FZ + d), q(e, s, h + d), 0.035, I.YEL, 6)
	H.rail(pt, q(e, a + 0.1, h), q(e - 9.0, a + 0.1, h))
	H.rail(pt, q(e - 8.95, a + 0.1, h), q(e - 8.95, 35.9, h))
	mark("apc on the ramp", S)
	(VEH["tactical_apc"] as GDScript).call("tactical_apc", S, M.sub(T, q(x - RUN * 0.45, (a + c) * 0.5, lerpf(FZ, h, 0.45)), PI, atan2(h - FZ, RUN)), {})
	mark("things", S)
static func hall(S) -> void:
	TPL = []
	for k: String in ["tanks", "guns", "ramp", "trucks", "top", "down"]: TPL.append(half(k))
	MARK = [["shell", 0]]
	var turn := Basis(UP, PI)
	for i in 5:
		var x := -34.0 * i
		stamp(S, [0, 2, 4, 1, 0][i], Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), i > 2)
		stamp(S, [1, 0, 5, 0, 1][i], Transform3D(turn, Vector3(x - 2.0, 0, 0)), i > 2)
		column(S, x + 16.0, str(i + 2))
		var n0: int = S.size()
		column(S, 16.0, str(i + 2))
		K.move(S, n0, Transform3D(turn, Vector3(x - 2.0, 0, 0)))
	var pt := M.part(S)
	b(pt, -154.0, -153.0, -57.0, -15.0, FZ - 0.7, TOP, H.WL, 0.0)
	b(pt, -154.0, -153.0, 15.0, 57.0, FZ - 0.7, TOP, H.WL, 0.0)
	b(pt, -154.0, -153.0, -15.0, 15.0, -7.0, TOP, H.WL, 0.0)
	b(pt, -171.0, -170.0, -18.0, 18.0, FZ, TOP, H.WD, 0.0)      # inside the heavy lift
	b(pt, -170.0, -154.0, -18.0, 18.0, FZ - 0.5, FZ, H.DKP, 0.0)
	for v: float in [-10.0, 0.0, 10.0]: strip(pt, q(-169.9, v - 3.0, -9.5), q(-169.9, v + 3.0, -9.5), 0.8, X, H.WARM)
	for s: float in [-15.0, 15.0]: H.hazard(pt, q(-152.95, s, FZ), q(-152.95, s, -7.0), 0.9, X)
	H.hazard(pt, q(-152.95, -15.0, -6.6), q(-152.95, 15.0, -6.6), 0.8, X)
	for x: float in [-30.0, -86.0, -120.0]: for v: float in [-2.6, 2.6]: arrow(pt, q(x, v, FZ), X if v < 0 else -X)
	ramp(S, -30.0)
	crane(S, -44.0, 14.0, -10.2, -44.5, -43.5)
	var n0: int = S.size()
	crane(S, 0.0, 12.0, -9.4, -0.5, 0.5)
	K.move(S, n0, Transform3D(turn, Vector3(-82.0, 0, 0)))
	# belly lift: a floor plate that drops to the launch deck under the garage
	pt = M.part(S)
	for s: float in [-4.6, 4.6]: H.hazard(pt, q(-66.0, s, FZ + 0.006), q(-52.0, s, FZ + 0.006), 0.5, UP)
	for x: float in [-66.0, -52.0]: H.hazard(pt, q(x, -4.6, FZ + 0.006), q(x, 4.6, FZ + 0.006), 0.5, UP)
	veh(S, "mbt", -60.5, 0.0, FZ, 0.0, {}, true)
	mark("mastodon", S)
	MD.mastodon(S, M.sub(T, q(-23.0, 0.4, FZ), 0.0), {"hk": 2, "lamp": 1.0})
	mark("things", S)
	who(S, -10.6, -2.2, FZ, PI, "yellow", "wave")
	who(S, -13.0, 21.5, FZ, PI, "field", "stand")
	who(S, -14.2, 20.6, FZ, 0.4, "green", "stand")
	who(S, -49.0, 2.4, FZ, PI, "yellow", "point")
	who(S, -22.0, -20.6, FZ, 0.2, "red", "stand")
	jug(S, -101.0, 0.0, FZ, 0.0, {"gait": 0.3})
