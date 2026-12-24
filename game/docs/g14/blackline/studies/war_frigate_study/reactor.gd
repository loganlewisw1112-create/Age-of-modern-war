extends "bridge.gd"
## The reactor hall at the stern. Ship metres as in control.gd: x fore and aft (bow +), v out to port (y = -v), z up.
## Middle: two fusion reactors, crane, control gallery, feed wall for the seven drives. Either side: a machine room on three floors. Below: hot cell for used reactor parts.
## Scenes: "reactor" (cut open, seen from the bow), "rcore" (one reactor opened), "rpower" (port machine room), "rgallery" (from the control gallery), "rfeed" (feed wall), "rhot" (hot cell), "rlift" (centre column on the crane); "rchk_*" for the collision check.
const XA := -189.4      # aft wall
const XF := -154.6      # shield wall toward the bow
const VW2 := 27.0      # side walls of the hall
const Z0 := -20.0      # hall floor
const G1 := -12.0      # galleries
const G2 := -4.0
const CZ := 4.5      # control gallery
const ZT := 24.9      # ceiling
const RX := -171.0      # middle of both reactors
const RV := 13.2
const RC := -8.2      # half height of the reactor
const R0 := 9.0      # outside of its shield
const M1 := -5.0      # machine room: turbine floor
const M2 := 10.0      # and switch floor
const HZ := -28.4      # hot cell floor
const PNK := Color(1.0, 0.55, 0.86, 0.985)
const CO := Color(0.36, 0.72, 1.0, 0.985)
static var RED2 := B.ramp([[70, 20, 14], [116, 34, 24], [158, 50, 36], [188, 68, 50], [208, 92, 70], [232, 140, 116]])
static var BLU2 := B.ramp([[20, 36, 66], [32, 58, 104], [46, 82, 142], [64, 106, 172], [90, 132, 194], [142, 176, 220]])
static var FRO := B.ramp([[92, 104, 118], [132, 146, 160], [170, 184, 196], [198, 210, 220], [218, 228, 236], [242, 247, 250]])
static var TUN := B.ramp([[30, 27, 32], [48, 43, 50], [68, 61, 70], [90, 82, 92], [114, 104, 114], [160, 146, 154]])
static var BLA := B.ramp([[34, 52, 44], [54, 82, 68], [78, 114, 94], [102, 142, 118], [128, 166, 140], [170, 200, 176]])
static var GEN := B.ramp([[24, 44, 58], [38, 68, 90], [54, 94, 122], [74, 118, 148], [100, 142, 170], [146, 182, 204]])

static func r3(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func e2(a: float) -> Vector3: return Vector3(cos(a), sin(a), 0)
static func bb(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: b(pt, minf(x0, x1), maxf(x0, x1), minf(v0, v1), maxf(v0, v1), z0, z1, rp, c)
static func hv(x: float, z: float, t := 2.0) -> float:      # half width of the hull inside at x and height z
	var s: Array = F.sec(x)
	if z > s[3]: return lerpf(s[1], s[0], (z - s[3]) / (s[2] - s[3])) - t
	if z < s[4]: return lerpf(s[1], s[6], (s[4] - z) / (s[4] - s[5])) - t
	return s[1] - t

# ------------------------------------------------------------ round things. P = [[radius, height], ..] from the bottom up, c = middle
static func rev(pt, c: Vector3, P: Array, a0: float, a1: float, n: int, rp: Array, out := 1.0) -> void:
	for i in P.size() - 1:
		var d := Vector2(P[i + 1][0] - P[i][0], P[i + 1][1] - P[i][1])
		var m := Vector2(d.y, -d.x).normalized() * out
		for k in n:
			var a := lerpf(a0, a1, float(k) / n)
			var e := lerpf(a0, a1, float(k + 1) / n)
			var p: Array = [c + e2(a) * P[i][0] + UP * P[i][1], c + e2(e) * P[i][0] + UP * P[i][1], c + e2(e) * P[i + 1][0] + UP * P[i + 1][1], c + e2(a) * P[i + 1][0] + UP * P[i + 1][1]]
			if P[i][0] < 0.001: p.remove_at(1)
			elif P[i + 1][0] < 0.001: p.remove_at(3)
			H.face(pt, p, e2((a + e) * 0.5) * m.x + UP * m.y, rp)
static func sect(pt, c: Vector3, A_: Array, B_: Array, a: float, n: Vector3, rp: Array) -> void:      # cut face of a wall between two outlines
	for i in A_.size() - 1:
		var p: Array = [A_[i], A_[i + 1], B_[i + 1], B_[i]].map(func(w): return c + e2(a) * w[0] + UP * w[1] + n * 0.004)
		H.face(pt, p, n, rp)
static func skin2(pt, c: Vector3, A_: Array, B_: Array, W0: Array, n: int, ra: Array, rb: Array, rc: Array) -> void:      # wall from outline A (outside) to B (inside); W0 = [from, to] angle, cut ends shown when it does not go all round
	rev(pt, c, A_, W0[0], W0[1], n, ra)
	rev(pt, c, B_, W0[0], W0[1], n, rb, -1.0)
	if W0[1] - W0[0] > TAU - 0.01: return
	sect(pt, c, A_, B_, W0[0], Vector3(sin(W0[0]), -cos(W0[0]), 0), rc)
	sect(pt, c, A_, B_, W0[1], Vector3(-sin(W0[1]), cos(W0[1]), 0), rc)
static func dee(r0: float, r1: float, h: float, n := 12) -> Array:      # D shape: straight on the inside, round on the outside
	var P: Array = [[r0, -h]]
	for i in n + 1:
		var t := -PI * 0.5 + PI * i / n
		P.append([r0 + (r1 - r0) * (0.30 + 0.70 * cos(t)), h * sin(t)])
	P.append([r0, h])
	return P
static func dc(r0: float, r1: float, h: float, n := 12) -> Array: return dee(r0, r1, h, n) + [[r0, -h]]      # the same, closed
static func pipe(pt, P: Array, r: float, rp: Array, n := 12, bend := 1.8) -> void:      # tube with rounded corners
	var Q: Array = [P[0]]
	for i in range(1, P.size() - 1):
		var a: Vector3 = P[i - 1] - P[i]
		var c: Vector3 = P[i + 1] - P[i]
		var l := minf(r * bend, minf(a.length(), c.length()) * 0.48)
		var p0: Vector3 = P[i] + a.normalized() * l
		var p1: Vector3 = P[i] + c.normalized() * l
		for k in 5:
			var t := k / 4.0
			Q.append(p0.lerp(P[i], t).lerp(P[i].lerp(p1, t), t))
	Q.append(P[-1])
	for i in Q.size() - 1: if Q[i].distance_to(Q[i + 1]) > 0.002: rod(pt, Q[i], Q[i + 1], r, rp, n)
static func flange(pt, c: Vector3, ax: Vector3, r: float, w := 0.16, rp: Array = []) -> void: rod(pt, c - ax.normalized() * w, c + ax.normalized() * w, r, rp if rp.size() else H.SHUT, 16)
static func band(pt, a: Vector3, c: Vector3, r: float, rp: Array, w := 0.5) -> void:      # painted ring in the middle of a straight pipe: red = hot, blue = cold
	var m := (a + c) * 0.5
	var d := (c - a).normalized()
	rod(pt, m - d * w * 0.5, m + d * w * 0.5, r + 0.012, rp, 12)
static func grate(pt, x0: float, x1: float, v0: float, v1: float, z: float) -> void:      # steel grating
	bb(pt, x0, x1, v0, v1, z - 0.16, z, H.DKQ, 0.0)
	var k := minf(x0, x1) + 0.4
	while k < maxf(x0, x1):
		strip(pt, q(k, v0, z), q(k, v1, z), 0.05, UP, Color8(118, 128, 140))
		k += 0.4
static func wheel(pt, c: Vector3, ax: Vector3, r: float, rp: Array) -> void:      # hand wheel of a valve
	var u := ax.cross(UP if absf(ax.z) < 0.9 else X).normalized()
	var w := ax.cross(u)
	for k in 14: rod(pt, c + (u * cos(TAU * k / 14.0) + w * sin(TAU * k / 14.0)) * r, c + (u * cos(TAU * (k + 1) / 14.0) + w * sin(TAU * (k + 1) / 14.0)) * r, r * 0.09, rp, 5)
	for k in 2: rod(pt, c - (u if k else w) * r, c + (u if k else w) * r, r * 0.07, rp, 5)

# ------------------------------------------------------------ one reactor. o: "open" = direction of the wedge cut out (-1000 = none), "hw" = half its width, "lid", "col" = centre column in place, "run"
const LV := [[2.1, 7.35], [-2.1, 7.35], [4.7, 6.75], [-4.7, 6.75], [7.05, 5.1], [-7.05, 5.1]]      # ring coils: height, radius
static func reactor(S, v: float, no: String, o := {}) -> void:
	var c := q(RX, v, RC)
	var cut_: bool = o.has("open")
	var hw: float = o.get("hw", 0.62)
	var W0: Array = [o.get("open", 0.0) + hw, o.get("open", 0.0) + TAU - hw] if cut_ else [0.0, TAU]
	var lid: bool = o.get("lid", true)
	mark("reactor %s" % no, S)
	var pt := M.part(S)
	# foot: heavy ring on twelve feet, so the machine can grow and shrink with heat
	rev(pt, c, [[7.6, -9.3], [8.5, -9.3]], 0, TAU, 36, H.DKP, 1.0)
	rev(pt, c, [[8.3, -10.6], [8.3, -9.3], [0.0, -9.3]], 0, TAU, 36, H.WD)
	rev(pt, c, [[5.5, -11.8], [5.5, -10.6], [8.3, -10.6]], 0, TAU, 36, H.WD)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var e := e2(a)
		F.blk(pt, T, c + e * 7.6 + UP * -11.2, e * 0.75, e.cross(UP) * 0.42, UP * 0.6, H.DKP, 0.9)
		rod(pt, c + e * 7.6 + UP * -11.79, c + e * 7.6 + UP * -11.62, 0.7, H.RUB, 10)
	# outer shield in 24 straight panels, five rows, with the casing inside it
	var n := 24
	if not cut_ and lid:
		rev(pt, c, [[R0 - 0.08, -9.3], [R0 - 0.08, 8.8], [8.3, 9.3]], 0, TAU, n, H.WD)
	else:
		skin2(pt, c, [[R0 - 0.08, -9.3], [R0 - 0.08, 8.8], [8.45, 9.3]], [[8.42, -9.3], [8.42, 8.8], [8.42, 9.3]], W0, n, H.WD, H.DKP, H.WL)
		skin2(pt, c, [[8.40, -9.3], [8.40, 8.8], [8.40, 9.3]], [[8.12, -9.0], [8.12, 8.8], [8.12, 9.3]], W0, n, H.SHUT, H.DKP, H.SHUT)
	var L := 2.0 * R0 * sin(PI / n) if not cut_ else 2.0 * R0 * sin((W0[1] - W0[0]) / n * 0.5)
	for k in n:
		var a := lerpf(W0[0], W0[1], (k + 0.5) / n)
		var e := e2(a)
		var u := Vector3(-e.y, e.x, 0)
		for j in 5:
			var z := -9.2 + j * 3.6
			H.panel(pt, c + e * (R0 * cos(PI / n) - 0.03) - u * L * 0.5 + UP * z, u * L, 3.6, e, k * 3 + j * 5)
		if k % 6 == 1: text(pt, no, c + e * (R0 + 0.06) + UP * 5.6, u, UP, 2.2, Color8(226, 232, 238), 0.17)
	for z: float in [-5.75, 5.25 - 1.45]:      # lit rings: blue while the reactor runs
		for k in n:
			var a := lerpf(W0[0], W0[1], (k + 0.1) / n)
			var e := lerpf(W0[0], W0[1], (k + 0.9) / n)
			var m := e2((a + e) * 0.5)
			strip(pt, c + e2(a) * (R0 + 0.07) + UP * z, c + e2(e) * (R0 + 0.07) + UP * z, 0.26, m, CO if o.get("run", true) else Color8(150, 112, 40))
	if lid:      # lid: thick dome with twelve ribs, a ring of bolts and a cap over the centre column
		var A_ := [[8.7, 9.3], [8.7, 9.9], [7.6, 10.8], [4.6, 11.4], [1.9, 11.5]]
		var B_ := [[8.7, 9.3], [8.0, 9.32], [7.2, 10.1], [4.5, 10.7], [1.9, 10.8]]
		skin2(pt, c, A_, B_, W0, 36, H.WL, H.DKP, H.SHUT)
		for k in 48:
			var a := lerpf(W0[0], W0[1], (k + 0.5) / 48.0)
			strip(pt, c + e2(a - 0.055) * 8.73 + UP * 9.6, c + e2(a + 0.055) * 8.73 + UP * 9.6, 0.24, e2(a), CO if o.get("run", true) else Color8(150, 112, 40))
			rod(pt, c + e2(a) * 8.35 + UP * 10.0, c + e2(a) * 8.35 + UP * 10.42, 0.16, I.STL, 6)
		for k in 12:
			var a := lerpf(W0[0], W0[1], (k + 0.5) / 12.0)
			var e := e2(a)
			var P: Array = [c + e * 7.7 + UP * 10.7, c + e * 4.6 + UP * 11.38, c + e * 2.3 + UP * 11.45]
			for i in 2: F.blk(pt, T, (P[i] + P[i + 1]) * 0.5 + UP * 0.14, (P[i + 1] - P[i]) * 0.5, Vector3(-e.y, e.x, 0) * 0.16, UP * 0.22, H.DKP, 1.0)
		if o.get("col", true):
			rev(pt, c, [[1.95, 11.3], [1.95, 12.0], [1.5, 12.35], [0.0, 12.35]], 0, TAU, 24, H.SHUT)
			for k in 12: rod(pt, c + e2(TAU * k / 12.0) * 1.72 + UP * 11.95, c + e2(TAU * k / 12.0) * 1.72 + UP * 12.2, 0.09, I.STL, 6)
			for s: float in [-0.9, 0.9]: rod(pt, c + Vector3(s, -0.25, 12.6), c + Vector3(s, 0.25, 12.6), 0.10, I.YEL, 8)
			for s: float in [-0.9, 0.9]: bb(pt, c.x + s - 0.12, c.x + s + 0.12, v - 0.12, v + 0.12, RC + 12.3, RC + 12.75, I.YEL, 0.03)
		else:      # cap off: the bare hole the column came out of
			rev(pt, c, [[1.9, 4.0], [1.9, 11.5]], 0, TAU, 24, H.DKQ, -1.0)
			B.disc(pt, T, c + UP * 4.0, UP, 1.9, Color8(8, 9, 11), 24)
	if not cut_ and lid: return
	inner(S, c, W0, o)
static func inner(S, c: Vector3, W0: Array, o: Dictionary) -> void:
	var full: bool = W0[1] - W0[0] > TAU - 0.01
	if String(MARK[0][0]) == "foot": mark("ring coils", S)
	for l: Array in LV:
		var pt := M.part(S)
		var r: float = l[1]
		var z: float = l[0]
		var w := 0.42
		var A_ := [[r - w, z - w], [r + w, z - w], [r + w, z + w], [r - w, z + w], [r - w, z - w]]
		rev(pt, c, A_, W0[0], W0[1], 40, BLU2)
		if not full:
			for a: float in W0:
				var n := Vector3(sin(a), -cos(a), 0) * (1.0 if a == W0[0] else -1.0)
				sect(pt, c, [[r - w, z - w], [r - w, z + w]], [[r + w, z - w], [r + w, z + w]], a, n, BLU2)
				for i in 3: for j in 3: sect(pt, c, [[r - 0.32 + i * 0.22, z - 0.32 + j * 0.22], [r - 0.32 + i * 0.22, z - 0.12 + j * 0.22]], [[r - 0.12 + i * 0.22, z - 0.32 + j * 0.22], [r - 0.12 + i * 0.22, z - 0.12 + j * 0.22]], a, n, H.COP)
	if String(MARK[0][0]) == "foot": mark("D coils", S)
	var D0 := dee(1.40, 6.75, 7.35, 14)
	var D1 := dee(1.40, 6.15, 6.72, 14)
	for k in 12:
		var a: float = TAU * (k + 0.5) / 12.0 + W0[0]
		if not full and a > W0[1] - 0.02: continue
		dcoil(M.part(S), c, a, D0, D1)
	if String(MARK[0][0]) == "foot": mark("supports and pipes", S)
	var ps := M.part(S)
	for k in 12:
		var a: float = TAU * (k + 0.5) / 12.0 + W0[0]
		if not full and a > W0[1] - 0.02: continue
		var e := e2(a)
		F.blk(ps, T, c + e * 4.2 + UP * -8.15, e * 0.30, e.cross(UP) * 0.22, UP * 1.16, H.WD, 0.8)
		rod(ps, c + e * 7.98 + UP * -9.0, c + e * 7.98 + UP * 8.6, 0.10, FRO, 8)
		if full or a + 0.16 < W0[1]: rod(ps, c + e2(a + 0.13) * 7.98 + UP * -9.0, c + e2(a + 0.13) * 7.98 + UP * 8.6, 0.10, FRO, 8)
	rev(ps, c, [[2.6, -9.29], [2.6, -8.6], [1.9, -8.02], [0.0, -8.02]], 0, TAU, 28, H.WD)
	if String(MARK[0][0]) == "foot": mark("vessel", S)
	var V0 := dc(1.55, 5.95, 6.45, 14)
	var V1 := dc(1.62, 5.70, 6.20, 14)
	var V2 := dc(1.95, 5.10, 5.60, 14)
	var pv := M.part(S)
	skin2(pv, c, V0, V1, W0, 40, H.SHUT, H.DKP, H.SHUT)
	skin2(pv, c, V1, V2, W0, 40, BLA, TUN, BLA)
	for k in 41:      # seams between the wall blocks
		var a := lerpf(W0[0], W0[1], k / 40.0)
		for i in range(1, V2.size() - 2):
			var p0: Vector3 = c + e2(a) * (V2[i][0] - 0.02) + UP * V2[i][1]
			var p1: Vector3 = c + e2(a) * (V2[i + 1][0] - 0.02) + UP * V2[i + 1][1]
			strip(pv, p0, p1, 0.05, -e2(a), Color8(24, 20, 24))
	for i in range(2, V2.size() - 2): for k in 40:
		var a := lerpf(W0[0], W0[1], k / 40.0)
		var e := lerpf(W0[0], W0[1], (k + 1) / 40.0)
		strip(pv, c + e2(a) * (V2[i][0] - 0.03) + UP * V2[i][1], c + e2(e) * (V2[i][0] - 0.03) + UP * V2[i][1], 0.05, -e2((a + e) * 0.5), Color8(24, 20, 24))
	if String(MARK[0][0]) == "foot": mark("centre column", S)
	if o.get("col", true): column_(S, c)
	if o.get("run", true): plasma(S, c)
static func dcoil(pt, c: Vector3, a: float, A_: Array, B_: Array, w := 0.30) -> void:      # one D coil, standing at angle a
	var e := e2(a)
	var u := Vector3(-e.y, e.x, 0)
	for i in A_.size() - 1:
		var P := [A_[i], A_[i + 1], B_[i + 1], B_[i]].map(func(p): return c + e * p[0] + UP * p[1])
		for s: float in [-1.0, 1.0]: H.face(pt, P.map(func(p): return p + u * w * s), u * s, H.COP)
		var d := Vector2(A_[i + 1][0] - A_[i][0], A_[i + 1][1] - A_[i][1])
		if d.length() < 0.01: continue
		var m := Vector2(d.y, -d.x).normalized()
		var n := e * m.x + UP * m.y
		H.face(pt, [P[0] + u * w, P[1] + u * w, P[1] - u * w, P[0] - u * w], n, H.SHUT)
		H.face(pt, [P[3] + u * w, P[2] + u * w, P[2] - u * w, P[3] - u * w], -n, H.COP)
static func column_(S, c: Vector3) -> void:      # centre column: copper legs of all the D coils in one core, with its own magnet and tiles
	var pt := M.part(S)
	rev(pt, c, [[0.0, -8.0], [1.38, -8.0], [1.38, 8.0], [0.0, 8.0]], 0, TAU, 24, H.COP)
	rev(pt, c, [[1.42, -5.4], [1.42, 5.4]], 0, TAU, 24, TUN)
	for z in 13: rev(pt, c, [[1.44, -5.35 + z * 0.89 - 0.05], [1.44, -5.35 + z * 0.89 + 0.03]], 0, TAU, 24, H.DKQ)
	for k in 24: strip(pt, c + e2(TAU * k / 24.0) * 1.435 + UP * -5.4, c + e2(TAU * k / 24.0) * 1.435 + UP * 5.4, 0.04, e2(TAU * k / 24.0), Color8(24, 20, 24))
	for z: float in [-7.7, -6.6, 6.6, 7.7]: rev(pt, c, [[1.38, z - 0.25], [1.48, z - 0.25], [1.48, z + 0.25], [1.38, z + 0.25]], 0, TAU, 24, H.SHUT)
	for k in 12: rod(pt, c + e2(TAU * k / 12.0) * 1.1 + UP * 8.0, c + e2(TAU * k / 12.0) * 1.1 + UP * 8.6, 0.12, BLU2, 8)
static func plasma(S, c: Vector3) -> void:      # hot gas ring, held clear of every wall; drawn as clear shells of light
	var pt := M.part(S, 5)
	for l: Array in [[2.05, 4.75, 4.9, Color(0.56, 0.26, 0.92, 0.055)], [2.25, 4.45, 4.3, Color(0.86, 0.30, 0.86, 0.060)], [2.55, 4.05, 3.5, Color(1.0, 0.42, 0.80, 0.065)], [2.9, 3.6, 2.4, Color(1.0, 0.66, 0.86, 0.085)]]:
		var P := dc(l[0], l[1], l[2], 12)
		for i in P.size() - 1:
			for k in 32:
				var a := TAU * k / 32.0
				var e := TAU * (k + 1) / 32.0
				M.dpoly(pt, T, [c + e2(a) * P[i][0] + UP * P[i][1], c + e2(e) * P[i][0] + UP * P[i][1], c + e2(e) * P[i + 1][0] + UP * P[i + 1][1], c + e2(a) * P[i + 1][0] + UP * P[i + 1][1]], l[3])
static func platform2(S, v: float, z: float, W0 := [0.0, TAU]) -> void:      # walkway round a reactor
	mark("ring walk %.0f %.0f" % [v, z], S)
	var pt := M.part(S)
	var c := q(RX, v, z)
	rev(pt, c, [[R0 + 0.12, -0.16], [10.5, -0.16], [10.5, 0.0], [R0 + 0.12, 0.0]], W0[0], W0[1], 36, H.DKQ)
	for k in 108: strip(pt, c + e2(lerpf(W0[0], W0[1], (k + 0.5) / 108.0)) * (R0 + 0.15), c + e2(lerpf(W0[0], W0[1], (k + 0.5) / 108.0)) * 10.45, 0.05, UP, Color8(118, 128, 140))
	for k in 12:
		var a := lerpf(W0[0], W0[1], (k + 0.5) / 12.0)
		rod(pt, c + e2(a) * (R0 + 0.1) + UP * -1.3, c + e2(a) * 10.3 + UP * -0.16, 0.09, H.WD, 6)
	var nn := 40
	for k in nn:
		var a := lerpf(W0[0], W0[1], float(k) / nn)
		var e := lerpf(W0[0], W0[1], float(k + 1) / nn)
		var p := c + e2((a + e) * 0.5) * 10.4
		var gap: bool = absf(p.x - RX) < 0.95 and absf(-p.y) > absf(v) or (absf(-p.y - v) < 0.95 and p.x < RX and z == G2)      # openings toward the bridges
		if gap: continue
		for h: float in [0.55, 1.1]: rod(pt, c + e2(a) * 10.4 + UP * h, c + e2(e) * 10.4 + UP * h, 0.03, I.YEL, 6)
		rod(pt, c + e2(a) * 10.4, c + e2(a) * 10.4 + UP * 1.1, 0.03, I.YEL, 6)

# ------------------------------------------------------------ what stands round a reactor. s = +1 port, -1 starboard
static func heater(S, s: float, dx := 1.0) -> void:      # beam heater: a long box that shoots fast gas into the reactor to start it and keep it hot
	mark("beam heater %.0f" % s, S)
	var n0: int = S.size()
	var pt := M.part(S)      # built along +x from the reactor's middle, then turned
	rod(pt, r3(R0 + 0.05, 0, 0), r3(R0 + 1.1, 0, 0), 1.05, H.SHUT, 20)
	flange(pt, r3(R0 + 0.95, 0, 0), X, 1.35, 0.16)
	for k in 14: rod(pt, r3(R0 + 0.72, cos(TAU * k / 14.0) * 1.2, sin(TAU * k / 14.0) * 1.2), r3(R0 + 1.2, cos(TAU * k / 14.0) * 1.2, sin(TAU * k / 14.0) * 1.2), 0.07, I.STL, 6)
	B.bx(pt, T, R0 + 1.1, R0 + 5.2, -1.25, 1.25, -1.35, 1.35, H.WL, 0.25)
	B.bx(pt, T, R0 + 5.2, R0 + 7.4, -1.0, 1.0, -1.05, 1.05, GEN, 0.2)
	for k in 4: B.bx(pt, T, R0 + 1.7 + k * 0.95, R0 + 1.85 + k * 0.95, -1.33, 1.33, -1.43, 1.43, H.WD, 0.25)
	for y: float in [-0.5, 0.5]: for z: float in [-0.5, 0.5]:
		rod(pt, r3(R0 + 7.4, y, z), r3(R0 + 7.85, y, z), 0.30, H.COP, 14)
		rod(pt, r3(R0 + 7.85, y, z), r3(R0 + 7.95, y, z), 0.36, FRO, 14)
	for y: float in [-1.26, 1.26]: strip(pt, r3(R0 + 1.6, y, 0.9), r3(R0 + 4.9, y, 0.9), 0.14, Vector3(0, signf(y), 0), F.HAZ)
	for e: float in [R0 + 2.2, R0 + 4.6]: for y: float in [-0.9, 0.9]:
		B.bx(pt, T, e - 0.16, e + 0.16, y - 0.16, y + 0.16, Z0 - RC, -1.3, H.WD, 0.02)
		B.bx(pt, T, e - 0.36, e + 0.36, y - 0.36, y + 0.36, Z0 - RC, Z0 - RC + 0.08, I.STL, 0.02)
	for y: float in [-0.9, 0.9]: rod(pt, r3(R0 + 2.2, y, Z0 - RC + 0.5), r3(R0 + 4.6, y, -1.7), 0.08, H.WD, 6)
	K.move(S, n0, Transform3D(Basis(UP, -s * 0.80), q(RX, s * RV, RC)))
static func cask(S, s: float, v := 0.0, z := Z0) -> void:      # sealed box on a rail cart: carries used wall blocks from the reactor to the hot cell, no person near
	mark("cask %.0f" % s, S)
	var cv: float = v if v != 0.0 else s * RV
	var n0: int = S.size()
	var cx := -158.9
	var pt := M.part(S)
	bb(pt, cx - 2.3, cx + 2.6, cv - 1.55, cv + 1.55, Z0 + 0.42, Z0 + 0.95, I.YEL, 0.05)
	for e: float in [-1.7, 1.9]: for w: float in [-1.0, 1.0]: rod(pt, q(cx + e - 0.09, cv + w, Z0 + 0.36), q(cx + e + 0.09, cv + w, Z0 + 0.36), 0.32, I.STL, 14)
	for e: float in [-1.6, 1.8]: for w: float in [-1.2, 1.2]: rod(pt, q(cx + e, cv + w, Z0 + 0.9), q(cx + e, cv + w, -16.45), 0.13, I.STL, 8)
	bb(pt, cx - 2.2, cx + 2.5, cv - 1.5, cv + 1.5, -16.5, -13.1, H.WL, 0.22)
	for k in 4: bb(pt, cx - 1.8 + k * 1.2, cx - 1.6 + k * 1.2, cv - 1.58, cv + 1.58, -16.58, -13.02, H.WD, 0.22)
	bb(pt, cx - 2.42, cx - 2.2, cv - 1.35, cv + 1.35, -16.3, -13.3, H.SHUT, 0.1)
	for w: float in [-1.0, 1.0]: strip(pt, q(cx - 1.4, cv + w * 1.5, -14.8), q(cx + 2.0, cv + w * 1.5, -14.8), 0.3, Vector3(0, -w, 0), F.HAZ)
	for e: float in [-0.45, 0.45]: B.disc(pt, T, q(cx + 2.52, cv + e, -14.6), X, 0.28, F.HAZ if e < 0 else Color8(24, 24, 27), 16)
	rod(pt, q(cx + 2.4, cv + 1.1, -13.0), q(cx + 2.4, cv + 1.1, -12.7), 0.12, [CO, CO, CO, CO, CO, CO], 8)
	K.move(S, n0, Transform3D(Basis.IDENTITY, UP * (z - Z0)))
static func port_(S, s: float, docked := true) -> void:      # low doorway on the bow side of the reactor
	mark("low door %.0f" % s, S)
	var pt := M.part(S)
	var x0 := RX + R0 - 0.12
	bb(pt, x0, x0 + 0.62, s * RV - 1.55, s * RV + 1.55, -16.45, -13.15, H.SHUT, 0.15)
	if not docked:
		bb(pt, x0 + 0.62, x0 + 0.74, s * RV - 1.25, s * RV + 1.25, -16.15, -13.45, H.WD, 0.1)
		H.hazard(pt, q(x0 + 0.75, s * RV - 1.1, -14.8), q(x0 + 0.75, s * RV + 1.1, -14.8), 0.35, X)
static func coldbox(S, s: float) -> void:      # liquid helium plant for the magnets, in the aft corner
	mark("cold plant %.0f" % s, S)
	var pt := M.part(S)
	for k: Array in [[-186.6, 23.0, 1.7], [-186.6, 19.0, 1.7]]:
		var v: float = s * k[1]
		disc(pt, k[0], v, Z0, Z0 + 0.4, 1.4, H.WD, 20)
		rev(pt, q(k[0], v, Z0), [[0.9, 0.4], [k[2], 1.0], [k[2], 6.0], [0.9, 6.6], [0.0, 6.7]], 0, TAU, 28, FRO)
		for z: float in [1.9, 5.0]: rev(pt, q(k[0], v, Z0), [[k[2] + 0.02, z], [k[2] + 0.02, z + 0.35]], 0, TAU, 28, BLU2)
		pipe(pt, [q(k[0], v, Z0 + 6.6), q(k[0], v, G1 + 2.6), q(-181.0, v, G1 + 2.6)] if k[1] < 20.0 else [q(k[0], v, Z0 + 6.6), q(k[0], v, G1 + 1.9), q(k[0], s * 20.6, G1 + 1.9)], 0.24, FRO)
	pipe(pt, [q(-181.0, s * 19.0, G1 + 2.6), q(-179.0, s * 18.2, G1 + 2.6), q(RX - 6.6, s * (RV + 5.0), G1 + 2.6)], 0.24, FRO)
	bb(pt, -184.4, -182.0, s * 20.6, s * 23.4, Z0, Z0 + 2.3, GEN, 0.06)
	for k in 5: strip(pt, q(-181.99, s * 21.0, Z0 + 0.5 + k * 0.25), q(-181.99, s * 23.0, Z0 + 0.5 + k * 0.25), 0.09, X, Color8(20, 26, 32))
static func hotpipes(S, s: float) -> void:      # helium: hot out at the top to the turbines, cold back at the bottom
	mark("helium pipes %.0f" % s, S)
	var pt := M.part(S)
	for e: float in [-3.6, 3.6]:
		var y := sqrt(R0 * R0 - e * e) - 0.3
		pipe(pt, [q(RX + e, s * (RV + y), -1.6), q(RX + e, s * (RV + y + 2.0), -1.6), q(RX + e, s * (RV + y + 2.0), 0.8), q(RX + e, s * (VW2 + 0.9), 0.8)], 0.62, H.SHUT, 16, 1.4)
		band(pt, q(RX + e, s * (VW2 - 1.6), 0.8), q(RX + e, s * (VW2 - 0.6), 0.8), 0.62, RED2)
		flange(pt, q(RX + e, s * (RV + y + 0.5), -1.6), N, 0.85)
		flange(pt, q(RX + e, s * (VW2 - 0.05), 0.8), N, 0.9)
		pipe(pt, [q(RX + e, s * (RV + y), -15.4), q(RX + e, s * (VW2 + 0.9), -15.4)], 0.62, H.SHUT, 16)
		band(pt, q(RX + e, s * (RV + y + 1.4), -15.4), q(RX + e, s * (VW2 - 0.8), -15.4), 0.62, BLU2)
		flange(pt, q(RX + e, s * (RV + y + 0.5), -15.4), N, 0.85)
		flange(pt, q(RX + e, s * (VW2 - 0.05), -15.4), N, 0.9)

# ------------------------------------------------------------ the hall
static func hallfloor(S, v0 := -VW2, v1 := VW2) -> void:
	mark("hall floor", S)
	var pt := M.part(S)
	bb(pt, XA, XF, v0, v1, Z0 - 0.7, Z0 - 0.02, H.WD, 0.0)
	var i := 0
	var x := XA
	while x < XF - 0.1:
		var v := v0
		var j := 0
		while v < v1 - 0.1:
			bb(pt, x + 0.02, minf(x + 2.9, XF) - 0.02, v + 0.02, minf(v + 3.0, v1) - 0.02, Z0 - 0.02, Z0, H.WL if (i + j) % 2 else H.DKP, 0.0)
			v += 3.0
			j += 1
		x += 2.9
		i += 1
	for e: float in [-160.6, -157.0]: bb(pt, e - 0.07, e + 0.07, maxf(v0, -17.0), minf(v1, 17.0), Z0, Z0 + 0.05, I.STL, 0.0)      # rails of the cask cart
	for s: float in [-1.0, 1.0]:
		if s * RV < v0 or s * RV > v1: continue
		lit(pt, RX, s * RV, Z0 + 0.012, 9.9, 0.22, F.HAZ)
	H.hazard(pt, q(-155.4, maxf(v0, -4.4), Z0 + 0.01), q(-155.4, minf(v1, 4.4), Z0 + 0.01), 0.5, UP)
	if v0 < -1.0: for k in 6: poly(pt, [q(-163.6 - k * 3.9, -0.5, Z0), q(-162.3 - k * 3.9, 0.0, Z0), q(-163.6 - k * 3.9, 0.5, Z0)], UP, Color8(196, 204, 212))
static func hatch(S, open := false) -> void:      # lid over the hot cell; the rails run across it
	mark("floor hatch", S)
	var pt := M.part(S)
	bb(pt, -161.6, -156.0, -2.6, 2.6, Z0, Z0 + 0.03, H.DKQ, 0.0)
	for w: Array in [[-161.6, -2.6, -156.0, -2.6], [-156.0, -2.6, -156.0, 2.6], [-156.0, 2.6, -161.6, 2.6], [-161.6, 2.6, -161.6, -2.6]]: H.hazard(pt, q(w[0], w[1], Z0 + 0.04), q(w[2], w[3], Z0 + 0.04), 0.35, UP)
	strip(pt, q(-161.4, 0, Z0 + 0.04), q(-156.2, 0, Z0 + 0.04), 0.08, UP, Color8(12, 13, 15))
static func sidewall2(S, s: float, xa := XA, xb := XF, z0 := Z0, z1 := ZT) -> void:
	mark("side wall %.0f" % s, S)
	var pt := M.part(S)
	bb(pt, xa, xb, s * VW2, s * (VW2 + 0.8), z0, z1, H.WD, 0.0)
	var n := int(round((xb - xa) / 2.9))
	var w := (xb - xa) / n
	for i in n:
		for j in 15:
			var z := Z0 + 0.1 + j * 2.98
			if z < z0 - 0.2 or z + 2.98 > z1 + 0.2: continue
			H.panel(pt, q(xa + (i if s > 0 else i + 1) * w, s * VW2, z), Vector3(w * (1.0 if s > 0 else -1.0), 0, 0), 2.98, Vector3(0, s, 0), i * 2 + j * 5)
	for z: float in [G1 + 3.4, G2 + 3.4, 11.0, 18.0]: strip(pt, q(xa + 0.6, s * (VW2 - 0.08), z), q(xb - 0.6, s * (VW2 - 0.08), z), 0.22, Vector3(0, s, 0), H.WARM)
	H.face(pt, [q(xb + 0.01, s * VW2, z0), q(xb + 0.01, s * (VW2 + 0.8), z0), q(xb + 0.01, s * (VW2 + 0.8), z1), q(xb + 0.01, s * VW2, z1)], X, I.SEC)
	H.face(pt, [q(xa, s * VW2, z1 + 0.01), q(xb, s * VW2, z1 + 0.01), q(xb, s * (VW2 + 0.8), z1 + 0.01), q(xa, s * (VW2 + 0.8), z1 + 0.01)], UP, I.SEC)
static func galleries(S, s: float) -> void:
	mark("galleries %.0f" % s, S)
	var pt := M.part(S)
	var e := s * 25.2
	var w := s * (VW2 - 0.06)
	# floor to the lower gallery, on to the upper one, on to the control gallery
	flight(pt, -188.6, Z0, -178.0, G1, minf(e, w) + 0.04, maxf(e, w) - 0.04)
	grate(pt, -178.0, -172.0, s * 23.9, w, G1)
	grate(pt, -172.0, -164.0, e, w, G1)
	grate(pt, RX - 0.9, RX + 0.9, s * (RV + 10.4), s * 25.2, G1)
	flight(pt, -175.0, G1, -185.6, G2, minf(e, w) + 0.04, maxf(e, w) - 0.04)
	grate(pt, -187.4, -185.6, e, w, G2)
	grate(pt, -174.0, -170.0, e, w, G2)
	grate(pt, RX - 0.9, RX + 0.9, s * (RV + 10.4), s * 25.2, G2)
	flight(pt, -170.0, G2, -159.0, CZ, minf(e, w) + 0.04, maxf(e, w) - 0.04)
	grate(pt, -187.4, RX - 10.4, s * RV - 0.9, s * RV + 0.9, G2)
	for v: float in [s * RV - 0.86, s * RV + 0.86]: H.rail(pt, q(-187.4, v, G2), q(RX - 10.4, v, G2))
	H.rail(pt, q(-178.0, s * 23.94, G1), q(-172.0, s * 23.94, G1))
	H.rail(pt, q(-170.0, e, G1), q(-164.0, e, G1))
	H.rail(pt, q(-164.0, e, G1), q(-164.0, w, G1))
	H.rail(pt, q(-174.0, e, G2), q(-172.0, e, G2))
	H.rail(pt, q(-174.0, e, G2), q(-174.0, w, G2))
	for x: float in [-178.0, -172.0, -164.0]: rod(pt, q(x + 0.2, w, G1 - 1.6), q(x + 0.2, e, G1 - 0.16), 0.08, H.WD, 6)
static func aftgallery(S, v0 := -VW2, v1 := VW2) -> void:      # walkway in front of the feed wall
	mark("aft gallery", S)
	var pt := M.part(S)
	grate(pt, XA, -187.4, v0 + 0.06, v1 - 0.06, G2)
	var gaps := [-25.2, -14.1, -12.3, 12.3, 14.1, 25.2]
	for k in [[-VW2, -25.2], [-25.2, -14.1], [-12.3, 12.3], [14.1, 25.2], [25.2, VW2]]:
		if (k[0] < -25.0 and k[1] < -25.0) or (k[0] > 25.0): continue
		var a := maxf(k[0], v0)
		var e := minf(k[1], v1)
		if e > a: H.rail(pt, q(-187.44, a, G2), q(-187.44, e, G2))
	var v := -24.0
	while v < 25.0:
		if v > v0 and v < v1: rod(pt, q(XA, v, G2 - 1.8), q(-187.6, v, G2 - 0.16), 0.10, H.WD, 6)
		v += 4.0

# ------------------------------------------------------------ aft wall: one feed for each of the seven drives, set out as the drives are on the stern
static func spot(k: int) -> Vector2: return Vector2(-F.ENG[k][0] * 0.32, 4.4 + F.ENG[k][1] * 0.36)      # v, z of a feed
static func feedwall(S, v0 := -VW2, v1 := VW2, z0 := Z0) -> void:
	mark("aft wall", S)
	var pt := M.part(S)
	bb(pt, XA - 0.8, XA, v0, v1, z0, ZT, H.WD, 0.0)
	var n := int(round((v1 - v0) / 3.0))
	for i in n:
		for j in 15:
			var v := v0 + (i + 0.5) * (v1 - v0) / n
			var z := Z0 + 0.1 + (j + 0.5) * 2.98
			if absf(v) < 13.0 and z < 14.5 and z > G2: continue
			H.panel(pt, q(XA, v0 + i * (v1 - v0) / n, z - 1.49), Vector3(0, -(v1 - v0) / n, 0), 2.98, X, i * 3 + j * 4)
	bb(pt, XA, XA + 0.12, maxf(v0, -12.4), minf(v1, 12.4), G2, 13.8, H.DKP, 0.05)
	for z: float in [G2 + 0.35, 13.5]: strip(pt, q(XA + 0.13, maxf(v0, -12.0), z), q(XA + 0.13, minf(v1, 12.0), z), 0.2, X, H.WARM)
	mark("drive feeds", S)
	for k in 7:
		var c := spot(k)
		if c.x < v0 or c.x > v1: continue
		var big := k < 3
		var r := 2.0 if big else 1.15
		pt = M.part(S)
		var o := q(XA + 0.12, c.x, c.y)
		rod(pt, o, o + X * 0.55, r, H.WD, 28)      # armoured collar in the wall
		rod(pt, o + X * 0.5, o + X * 0.8, r * 0.80, H.SHUT, 28)
		for i in 16: rod(pt, o + X * 0.5 + r3(0, cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * r * 0.90, o + X * 0.68 + r3(0, cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * r * 0.90, 0.07, I.STL, 6)
		for e: float in [-0.30, 0.30]:      # two copper bars bring the current
			bb(pt, XA + 0.5, XA + 1.35, c.x + e * r - 0.07 * r, c.x + e * r + 0.07 * r, c.y - 0.42 * r, c.y + 0.42 * r, H.COP, 0.01)
			for z: float in [-0.25, 0.0, 0.25]: rod(pt, q(XA + 0.95, c.x + e * r - 0.12 * r, c.y + z * r), q(XA + 0.95, c.x + e * r + 0.12 * r, c.y + z * r), 0.05, I.STL, 6)
		rod(pt, o + X * 0.7, o + X * 1.0, r * 0.13, FRO, 12)      # hydrogen goes in through the middle
		text(pt, str(k + 1), q(XA + 0.15, c.x + r * 0.80 + 0.25, c.y - r * 0.92 - 0.1), -N, UP, 0.85 if big else 0.62, WHT)
		strip(pt, q(XA + 0.15, c.x - r * 0.5, c.y - r - 0.28), q(XA + 0.15, c.x + r * 0.5, c.y - r - 0.28), 0.16, X, CO)
	mark("drive lines", S)
	pt = M.part(S)
	for s: float in [-1.0, 1.0]:      # two copper buses under the ceiling, down to the feeds; hydrogen main across the wall
		if s * 13.0 < v0 or s * 13.0 > v1: continue
		for i in 2:
			var x := XA + 1.5 + i * 0.75
			var zb := 15.4 + i * 0.9
			bb(pt, x - 0.10, x + 0.10, s * 0.3, s * (VW2 + 0.4), zb - 0.28, zb + 0.28, H.COP, 0.01)
			for w in 8:
				rod(pt, q(XA, s * (2.0 + w * 3.3), zb + 0.42), q(x + 0.12, s * (2.0 + w * 3.3), zb + 0.42), 0.09, H.WD, 6)
				rod(pt, q(x, s * (2.0 + w * 3.3), zb + 0.28), q(x, s * (2.0 + w * 3.3), zb + 0.42), 0.13, FRO, 8)
	for k in 7:
		var c := spot(k)
		if c.x < v0 or c.x > v1: continue
		var r := 2.0 if k < 3 else 1.15
		for i in 2:
			var x := XA + 1.5 + i * 0.75
			var e := -0.30 if i == 0 else 0.30
			var v := c.x + e * r
			if k in [5, 6]: v = c.x + signf(c.x) * (1.55 + i * 0.35)
			if k in [5, 6]: bb(pt, x - 0.08, x + 0.08, c.x + e * r, v, c.y - 0.12, c.y + 0.12, H.COP, 0.01)
			bb(pt, x - 0.10, x + 0.10, v - 0.09, v + 0.09, c.y - 0.12, 15.4 + i * 0.9 - 0.28, H.COP, 0.01)
			bb(pt, XA + 1.3, x + 0.08, c.x + e * r - 0.08, c.x + e * r + 0.08, c.y - 0.14, c.y + 0.14, H.COP, 0.01)
static func hydrogen(S, v0 := -VW2, v1 := VW2) -> void:      # pumps under the gallery send liquid hydrogen from the tanks astern to every drive
	mark("hydrogen", S)
	var pt := M.part(S)
	var ma := maxf(v0, -12.4)
	var me := minf(v1, 12.4)
	rod(pt, q(XA + 0.75, ma, -5.6), q(XA + 0.75, me, -5.6), 0.34, FRO, 14)
	rod(pt, q(XA + 0.75, ma, -18.2), q(XA + 0.75, me, -18.2), 0.34, FRO, 14)
	for k in 7:
		var v := -10.5 + k * 3.5
		if v < v0 + 0.5 or v > v1: continue
		bb(pt, XA + 0.35, XA + 2.0, v - 0.75, v + 0.75, Z0, Z0 + 0.55, H.WD, 0.04)
		rod(pt, q(XA + 0.75, v, Z0 + 0.5), q(XA + 0.75, v, -15.2), 0.55, H.SHUT, 18)
		rod(pt, q(XA + 0.75, v, -15.2), q(XA + 0.75, v, -13.4), 0.46, GEN, 18)
		for i in 10: rod(pt, q(XA + 0.75 + cos(TAU * i / 10.0) * 0.48, v + sin(TAU * i / 10.0) * 0.48, -15.1), q(XA + 0.75 + cos(TAU * i / 10.0) * 0.48, v + sin(TAU * i / 10.0) * 0.48, -13.5), 0.03, GEN, 4)
		pipe(pt, [q(XA + 1.25, v, -16.0), q(XA + 1.6, v, -16.0), q(XA + 1.6, v, -5.6), q(XA + 0.9, v, -5.6)], 0.17, FRO)
		band(pt, q(XA + 1.6, v, -10.5), q(XA + 1.6, v, -9.0), 0.17, BLU2, 0.6)
		bb(pt, XA + 1.38, XA + 1.82, v - 0.24, v + 0.24, -12.2, -11.5, RED2, 0.05)
		wheel(pt, q(XA + 2.0, v, -11.85), X, 0.36, RED2)
		rod(pt, q(XA + 1.8, v, -11.85), q(XA + 2.0, v, -11.85), 0.04, I.STL, 6)
		text(pt, str(k + 1), q(XA + 2.01, v, Z0 + 0.28), -N, UP, 0.34, WHT)
	for k in 7:      # and up from the main through the gallery to each feed
		var c := spot(k)
		if c.x < v0 or c.x > v1: continue
		var side: float = 0.0
		if k in [3, 4]: side = signf(c.x) * 1.7
		var vv := c.x + side
		var p: Array = [q(XA + 0.75, vv, -5.4), q(XA + 1.12, vv, G2 + 0.4), q(XA + 1.12, vv, c.y )]
		if side != 0.0: p.append(q(XA + 1.12, c.x, c.y))
		pipe(pt, p, 0.13, FRO, 10)
		rod(pt, q(XA + 0.9, c.x, c.y), q(XA + 1.12, c.x, c.y), 0.15, FRO, 10)
		if k in [0, 1, 2]: wheel(pt, q(XA + 1.42, vv, G2 + 1.25), X, 0.26, RED2)
		if k in [0, 1, 2]: rod(pt, q(XA + 1.12, vv, G2 + 1.25), q(XA + 1.42, vv, G2 + 1.25), 0.05, I.STL, 6)

# ------------------------------------------------------------ crane over both reactors: it can draw a whole centre column out of its reactor
static func crane2(S, v: float, hook: float, load_ := false, vr := -VW2) -> void:
	mark("crane", S)
	var pt := M.part(S)
	for x: float in [XA + 1.0, XF - 1.0]:
		var o := -1.0 if x < -170.0 else 1.0
		if o < 0.0: x = XA + 1.0
		var va: float = vr if o > 0.0 else -VW2      # near rail can start further out, for a clear view
		bb(pt, x - 0.45, x + 0.45, va, VW2, 19.0, 19.9, H.WD, 0.02)
		bb(pt, x - 0.08, x + 0.08, va, VW2, 19.9, 20.1, I.STL, 0.0)
		for w in 9: if -24.4 + w * 6.1 > va: bb(pt, x + o * 0.45, x + o * 1.0, -24.4 + w * 6.1, -23.8 + w * 6.1, 17.6, 19.9, H.WD, 0.04)
		bb(pt, x - 0.5, x + 0.5, v - 3.4, v + 3.4, 20.45, 21.5, I.YEL, 0.08)
		for e: float in [-2.8, -1.8, 1.8, 2.8]: rod(pt, q(x - 0.12, v + e, 20.45), q(x + 0.12, v + e, 20.45), 0.36, I.STL, 14)
	for e: float in [-1.9, 1.9]:
		bb(pt, XA + 1.0, XF - 1.0, v + e - 0.45, v + e + 0.45, 21.3, 23.2, I.YEL, 0.05)
		for k in 15: bb(pt, XA + 2.4 + k * 2.2, XA + 2.5 + k * 2.2, v + e - 0.49, v + e + 0.49, 21.3, 23.2, I.YEL, 0.0)
		for s: float in [-1.0, 1.0]: H.hazard(pt, q(-175.0, v + e + s * 0.46, 22.2), q(-167.0, v + e + s * 0.46, 22.2), 0.7, N * -s)
		bb(pt, XA + 1.2, XF - 1.2, v + e - 0.1, v + e + 0.1, 23.2, 23.32, I.STL, 0.0)
	bb(pt, RX - 2.2, RX + 2.2, v - 2.3, v + 2.3, 23.35, 23.65, F.N2, 0.03)
	for e: float in [-1.7, 1.7]: for w: float in [-1.9, 1.9]: rod(pt, q(RX + e - 0.1, v + w, 23.45), q(RX + e + 0.1, v + w, 23.45), 0.16, I.STL, 10)
	rod(pt, q(RX, v - 1.3, 24.05), q(RX, v + 1.3, 24.05), 0.44, I.STL, 18)
	bb(pt, RX - 0.5, RX + 0.5, v + 1.35, v + 2.1, 23.6, 24.4, GEN, 0.05)
	for e: float in [-0.5, -0.3, 0.3, 0.5]: rod(pt, q(RX + 0.0, v + e, 24.0), q(RX, v + e, hook + 1.4), 0.045, H.RUB, 6)
	bb(pt, RX - 0.35, RX + 0.35, v - 0.8, v + 0.8, hook + 0.5, hook + 1.6, I.YEL, 0.10)
	for s: float in [-1.0, 1.0]: poly(pt, [q(RX + s * 0.36, v - 0.5, hook + 0.8), q(RX + s * 0.36, v - 0.1, hook + 0.8), q(RX + s * 0.36, v + 0.3, hook + 1.3), q(RX + s * 0.36, v - 0.1, hook + 1.3)], X * s, Color8(24, 24, 27))
	rod(pt, q(RX, v, hook + 0.5), q(RX, v, hook + 0.1), 0.12, F.BK, 8)
	for k in 7: rod(pt, q(RX, v + 0.32 * cos(-0.6 - k * 0.6), hook - 0.12 + 0.32 * sin(-0.6 - k * 0.6)), q(RX, v + 0.32 * cos(-1.2 - k * 0.6), hook - 0.12 + 0.32 * sin(-1.2 - k * 0.6)), 0.09, F.BK, 6)
	if load_:      # centre column in its lifting frame
		mark("column on the hook", S)
		pt = M.part(S)
		bb(pt, RX - 1.5, RX + 1.5, v - 0.22, v + 0.22, hook - 0.95, hook - 0.45, I.YEL, 0.05)
		for e: float in [-1.0, 1.0]: rod(pt, q(RX + e * 1.3, v, hook - 0.9), q(RX + e * 1.3, v, hook - 1.6), 0.07, I.STL, 6)
		column_(S, q(RX, v, hook - 9.4))
		pt = M.part(S)
		rev(pt, q(RX, v, hook - 9.4), [[1.49, 7.95], [1.49, 8.2], [1.3, 8.4], [0.0, 8.4]], 0, TAU, 24, I.YEL)

# ------------------------------------------------------------ control gallery on the bow wall, looking aft over both reactors
static func gallery2(S, o := {}) -> void:
	mark("control gallery", S)
	var pt := M.part(S)
	var xg := -160.4
	bb(pt, xg, XF, -12.0, 12.0, CZ - 0.5, CZ - 0.02, H.WD, 0.0)
	BA.tiles(pt, xg + 0.2, XF, -12.0, 12.0, CZ, 1.2, CAR, CAS)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var v := s * (2.4 + k * 3.0)
			F.blk(pt, T, q((xg + XF) * 0.5, v, CZ - 1.35), Vector3(0, 0.12, 0), Vector3((XF - xg) * 0.5, 0, -0.85), UP * 0.16, H.WD, 1.0)
		grate(pt, XF - 1.8, XF, s * 12.0, s * (VW2 - 0.06), CZ)
		grate(pt, -159.0, XF - 1.8, s * 25.2, s * (VW2 - 0.06), CZ)
		H.rail(pt, q(XF - 1.76, s * 12.0, CZ), q(XF - 1.76, s * 25.2, CZ))
		H.rail(pt, q(XF - 1.76, s * 25.24, CZ), q(-159.0, s * 25.24, CZ))
		if o.get("sides", true):      # end wall with its door
			bb(pt, xg + 0.1, XF - 1.6, s * 11.8, s * 12.0, CZ, 8.9, H.WL, 0.0)
			bb(pt, XF - 1.6, XF - 0.2, s * 11.8, s * 12.0, CZ + 2.3, 8.9, H.WL, 0.0)
			bb(pt, XF - 0.2, XF, s * 11.8, s * 12.0, CZ, 8.9, H.WL, 0.0)
	mark("gallery glass", S)
	pt = M.part(S)
	bb(pt, xg, xg + 0.25, -12.0, 12.0, CZ, CZ + 0.75, H.WL, 0.03)
	bb(pt, xg - 0.9, xg - 0.6, -12.0, 12.0, 8.6, 8.95, H.WL, 0.03)
	for k in 9:
		var v := -12.0 + k * 3.0
		post(pt, q(xg + 0.12, v, CZ + 0.7), q(xg - 0.75, v, 8.7), 0.07, 0.07)
		if k < 8: glass(pt, [q(xg + 0.10, v + 3.0, CZ + 0.75), q(xg + 0.10, v, CZ + 0.75), q(xg - 0.75, v, 8.65), q(xg - 0.75, v + 3.0, 8.65)], r3(0.98, 0, 0.2).normalized())
	if o.get("roof", true):
		bb(pt, xg - 0.9, XF, -12.0, 12.0, 8.9, 9.3, H.WD, 0.0)
		for x: float in [-159.4, -156.6]: strip(pt, q(x, -11.0, 8.89), q(x, 11.0, 8.89), 0.16, -UP, Color(0.86, 0.93, 1.0, 0.985))
	mark("gallery desks", S)
	var col := [70, 96, 118]
	var kinds := [["graph", "list"], ["radar", "graph"], ["graph", "graph"], ["list", "graph"], ["graph", "radar"], ["list", "list"]]
	for k in 6:
		var v := 9.6 - k * 3.84
		seat(S, -158.6, v, CZ, PI, kinds[k], 5 + k, ["type", "look", "type", "lever", "mic", "type"][k], col, 2.7)
	per(S, -156.4, 0.2, CZ, PI, "stand", [150, 118, 44], true)
	per(S, -156.2, -5.6, CZ, PI * 0.86, "stand", col)
	mark("gallery back wall", S)
	pt = M.part(S)
	if o.get("back", true):
		bb(pt, XF - 0.12, XF, -11.8, 11.8, CZ, 8.9, H.WD, 0.0)
		for k in 6: bigscreen(pt, q(XF - 0.25, -9.0 + k * 3.6, 7.2), N, UP, 3.0, 1.6, ["graph", "list", "radar", "graph", "list", "graph"][k], 30 + k)

# ------------------------------------------------------------ bow wall: 2 m of shield against the rays, and the big door the heavy lift feeds
static func bowwall(S, o := {}) -> void:
	mark("bow wall", S)
	var pt := M.part(S)
	var v0: float = o.get("v0", -VW2 - 0.8)
	var v1: float = o.get("v1", VW2 + 0.8)
	for w: Array in [[v0, -4.0, Z0, ZT], [4.0, v1, Z0, ZT], [-4.0, 4.0, -12.0, ZT]]:
		if w[1] <= w[0]: continue
		bb(pt, XF, XF + 0.35, w[0], w[1], w[2], w[3], H.WD, 0.0)
		bb(pt, XF + 0.35, XF + 1.35, w[0], w[1], w[2], w[3], FRO, 0.0)
		bb(pt, XF + 1.35, XF + 1.7, w[0], w[1], w[2], w[3], H.WD, 0.0)
	var n := 18
	for i in n: for j in 15:
		var a := -VW2 + i * 3.0
		var z := Z0 + 0.1 + j * 2.98
		if a + 3.0 > v1 or a < v0 or (absf(a + 1.5) < 5.0 and z < -11.0) or (absf(a + 1.5) < 13.0 and z > 1.0 and z < 9.5): continue
		H.panel(pt, q(XF, a + 3.0, z), Vector3(0, 3.0, 0), 2.98, -X, i * 3 + j * 5)
	mark("shield door", S)
	pt = M.part(S)
	var u: float = o.get("door", 0.0)
	for s: float in [-1.0, 1.0]:
		var a := s * (0.02 + u * 4.2)
		var e := s * (4.35 + u * 4.2)
		bb(pt, XF - 0.72, XF - 0.06, a, e, Z0 + 0.12, -11.7, H.WL, 0.06)
		for z in 4: bb(pt, XF - 0.86, XF - 0.72, a + s * 0.3, e - s * 0.3, Z0 + 0.7 + z * 2.0, Z0 + 1.9 + z * 2.0, H.SHUT, 0.05)
		H.hazard(pt, q(XF - 0.73, a + s * 0.12, Z0 + 0.4), q(XF - 0.73, a + s * 0.12, -12.0), 0.2, -X)
	bb(pt, XF - 0.80, XF, -9.0, 9.0, -11.7, -11.2, H.WD, 0.03)
	bb(pt, XF - 0.80, XF - 0.05, -9.0, 9.0, Z0, Z0 + 0.10, I.STL, 0.0)
	for s: float in [-1.0, 1.0]: rod(pt, q(XF - 0.5, s * 5.2, -10.9), q(XF - 0.5, s * 7.4, -10.9), 0.28, GEN, 14)
static func roof2(S, v0 := -VW2, v1 := VW2) -> void:
	mark("ceiling", S)
	var pt := M.part(S)
	bb(pt, XA, XF, v0, v1, ZT, ZT + 0.8, H.WD, 0.0)
	for k in 5:
		var v := -21.0 + k * 10.5
		if v > v0 and v < v1: strip(pt, q(XA + 3.0, v, ZT - 0.01), q(XF - 3.0, v, ZT - 0.01), 0.5, -UP, H.WARM)
	for k in 7: bb(pt, XA + 2.0 + k * 5.0, XA + 2.5 + k * 5.0, v0, v1, ZT - 0.45, ZT, H.WL, 0.0)

# ------------------------------------------------------------ machine room beside the hall
const MA0 := -180.0
static func floor3(S, s: float, z: float, holes := []) -> void:      # floor that runs out to the hull
	var pt := M.part(S)
	var P: Array = []
	for x: float in [MA0, -172.0, XF]: P.append(q(x, s * hv(x, z), z))
	P.append(q(XF, s * (VW2 + 0.8), z))
	P.append(q(MA0, s * (VW2 + 0.8), z))
	M.prism(pt, T, P, UP * -0.6, H.WD, {})
	H.face(pt, [q(XF + 0.01, s * (VW2 + 0.8), z - 0.6), q(XF + 0.01, s * hv(XF, z), z - 0.6), q(XF + 0.01, s * hv(XF, z), z), q(XF + 0.01, s * (VW2 + 0.8), z)], X, I.SEC)
	var x := MA0
	var i := 0
	while x < XF - 0.1:
		var v := VW2 + 0.8
		var j := 0
		var m := minf(hv(x, z), hv(minf(x + 2.54, XF), z))
		while v < m - 0.4:
			bb(pt, x + 0.02, x + 2.52, s * (v + 0.02), s * (minf(v + 2.6, m) - 0.02), z, z + 0.02, H.WL if (i + j) % 2 else H.DKP, 0.0)
			v += 2.6
			j += 1
		x += 2.54
		i += 1
static func hullwall(S, s: float, z0: float, z1: float) -> void:      # inside of the hull with its ribs
	var pt := M.part(S)
	var zs: Array = [z0]
	for k: float in [-14.0, -8.0, 0.0, 9.5, 17.0]: if k > z0 + 0.5 and k < z1 - 0.5: zs.append(k)
	zs.append(z1)
	for i in zs.size() - 1:
		for k in 10:
			var x0 := lerpf(MA0, XF, k / 10.0)
			var x1 := lerpf(MA0, XF, (k + 1) / 10.0)
			var P: Array = [q(x0 + 0.05, s * hv(x0, zs[i]), zs[i]), q(x1 - 0.05, s * hv(x1, zs[i]), zs[i]), q(x1 - 0.05, s * hv(x1, zs[i + 1]), zs[i + 1]), q(x0 + 0.05, s * hv(x0, zs[i + 1]), zs[i + 1])]
			H.face(pt, P, Vector3(0, s, 0.0), H.WL if (k + i) % 3 else H.WD)
			var c: Vector3 = (P[0] + P[1] + P[2] + P[3]) * 0.25 + N * s * 0.05
			if (k + i) % 4 == 1: for j in 4: strip(pt, c - X * 0.8 + UP * (j * 0.22 - 0.3), c + X * 0.8 + UP * (j * 0.22 - 0.3), 0.1, N * s, Color8(30, 34, 40))
			rod(pt, P[0] + N * s * 0.1, P[3] + N * s * 0.1, 0.24, H.WD, 6)
static func turbine(S, s: float, v: float, open := false) -> void:      # hot helium turns the turbine, the turbine turns the generator. 15 m along the ship
	mark("turbine %.0f" % v, S)
	var pt := M.part(S)
	var z := M1 + 2.1
	var o := q(0, s * v, z)
	bb(pt, -177.6, -159.6, s * (v - 1.7), s * (v + 1.7), M1 + 0.02, M1 + 0.75, H.DKP, 0.06)
	for x: float in [-176.4, -172.2, -168.0, -164.8, -160.6]: bb(pt, x - 0.35, x + 0.35, s * (v - 0.9), s * (v + 0.9), M1 + 0.7, z - 0.1, H.WD, 0.05)
	rod(pt, o + X * -177.0, o + X * -160.2, 0.26, I.STL, 14)
	# casing: compressor (aft), turbine (bow side)
	var P := [[-176.0, 0.75], [-175.2, 1.15], [-172.6, 0.85], [-172.4, 1.0], [-171.0, 1.0], [-168.4, 1.55], [-167.9, 1.2]]
	for i in P.size() - 1:
		for k in 24:
			var a := TAU * k / 24.0
			var e := TAU * (k + 1) / 24.0
			if open and sin((a + e) * 0.5) > 0.0 and i > 2: continue      # upper half lifted off
			var f := func(t: float, r: float, x: float) -> Vector3: return o + X * x + Vector3(0, cos(t), sin(t)) * r
			H.face(pt, [f.call(a, P[i][1], P[i][0]), f.call(e, P[i][1], P[i][0]), f.call(e, P[i + 1][1], P[i + 1][0]), f.call(a, P[i + 1][1], P[i + 1][0])], Vector3(0, cos((a + e) * 0.5), sin((a + e) * 0.5)), H.SHUT)
			if open and i > 2: H.face(pt, [f.call(a, P[i][1] - 0.1, P[i][0]), f.call(e, P[i][1] - 0.1, P[i][0]), f.call(e, P[i + 1][1] - 0.1, P[i + 1][0]), f.call(a, P[i + 1][1] - 0.1, P[i + 1][0])], -Vector3(0, cos((a + e) * 0.5), sin((a + e) * 0.5)), H.DKP)
	for x: float in [-175.2, -172.5, -168.4]:
		if not open or x < -172.4: rod(pt, o + X * (x - 0.09), o + X * (x + 0.09), 1.25 if x < -170.0 else 1.68, H.WL, 24)
	if open:
		for i in 9:      # rows of blades on the shaft
			var x := -172.0 + i * 0.44
			var r := lerpf(0.78, 1.34, i / 8.0)
			rod(pt, o + X * (x - 0.10), o + X * (x + 0.10), 0.45, I.STL, 18)
			for k in 26:
				var d := Vector3(0, cos(TAU * k / 26.0), sin(TAU * k / 26.0))
				F.blk(pt, T, o + X * x + d * (r + 0.45) * 0.5, d * (r - 0.45) * 0.5, (X * 0.8 + d.cross(X) * 0.5).normalized() * 0.12, (X * 0.5 - d.cross(X) * 0.8).normalized() * 0.018, FRO, 1.0)
		bb(pt, -172.4, -167.9, s * (v - 1.75), s * (v - 1.02), z - 0.08, z, H.SHUT, 0.0)
		bb(pt, -172.4, -167.9, s * (v + 1.02), s * (v + 1.75), z - 0.08, z, H.SHUT, 0.0)
	# generator
	rod(pt, o + X * -166.6, o + X * -161.6, 1.5, GEN, 28)
	for k in 9: rod(pt, o + X * (-166.2 + k * 0.54 - 0.05), o + X * (-166.2 + k * 0.54 + 0.05), 1.56, GEN, 28)
	for x: float in [-166.7, -161.5]: rod(pt, o + X * (x - 0.12), o + X * (x + 0.12), 1.62, H.SHUT, 28)
	bb(pt, -165.6, -162.6, s * (v - 0.6), s * (v + 0.6), z + 1.45, z + 2.0, H.WL, 0.06)
	for k in 3: rod(pt, q(-165.0 + k * 0.95, s * v, z + 1.9), q(-165.0 + k * 0.95, s * v, M2 - 0.6), 0.13, H.COP, 10)
	for k in 3: rod(pt, q(-165.0 + k * 0.95, s * v, z + 2.0), q(-165.0 + k * 0.95, s * v, z + 2.35), 0.22, FRO, 10)
	strip(pt, q(-165.6, s * (v - 1.57), z + 0.2), q(-162.6, s * (v - 1.57), z + 0.2), 0.2, N * s, CO)
static func machine(S, s: float, o := {}) -> void:
	mark("machine floors", S)
	floor3(S, s, Z0)
	floor3(S, s, M1)
	floor3(S, s, M2)
	mark("machine hull wall", S)
	hullwall(S, s, Z0, M1 - 0.6)
	hullwall(S, s, M1, M2 - 0.6)
	hullwall(S, s, M2, ZT)
	mark("machine aft wall", S)
	var pt := M.part(S)
	for l: Array in [[Z0, M1 - 0.6], [M1, M2 - 0.6], [M2, ZT]]:
		var zs: Array = [l[0]]
		for k: float in [-8.0, 9.4]: if k > l[0] and k < l[1]: zs.append(k)
		zs.append(l[1])
		for i in zs.size() - 1: H.face(pt, [q(MA0, s * (VW2 + 0.8), zs[i]), q(MA0, s * hv(MA0, zs[i]), zs[i]), q(MA0, s * hv(MA0, zs[i + 1]), zs[i + 1]), q(MA0, s * (VW2 + 0.8), zs[i + 1])], X, H.WL)
		for i in 9: for j in int((l[1] - l[0]) / 2.9):
			var a: float = 27.9 + i * 2.7
			var z: float = l[0] + 0.05 + j * 2.9
			if a + 2.7 > minf(hv(MA0, z), hv(MA0, z + 2.9)): continue
			H.panel(pt, q(MA0, s * a if s < 0.0 else a + 2.7, z), Vector3(0, 2.7, 0), 2.9, X, i * 3 + j * 5)
		strip(pt, q(MA0 + 0.15, s * 28.4, l[1] - 1.0), q(MA0 + 0.15, s * 36.0, l[1] - 1.0), 0.22, X, H.WARM)
	# lamps under each ceiling
	for l: Array in [[M1 - 0.62, 31.0, 38.0], [M2 - 0.62, 30.4, 46.0], [ZT, 31.0, 41.0]]:
		for k in 2: strip(pt, q(-177.0, s * l[1 + k], l[0]), q(-157.0, s * l[1 + k], l[0]), 0.35, -UP, H.WARM)
	pumps(S, s)
	turbine(S, s, 33.6, o.get("open", false))
	turbine(S, s, 40.4)
	# hot helium in, cooler helium out through the tall exchangers, on to the floor below
	mark("turbine pipes", S)
	pt = M.part(S)
	for e: Array in [[RX - 3.6, 33.6], [RX + 3.6, 40.4]]:
		pipe(pt, [q(e[0], s * (VW2 + 0.8), 0.8), q(e[0], s * e[1], 0.8) if e[1] < 35.0 else q(e[0], s * 37.0, 0.8), q(-169.4, s * (e[1] if e[1] < 35.0 else 37.0), 0.8) if e[1] < 35.0 else q(-169.4, s * 37.0, 0.8), q(-169.4, s * e[1], 0.8), q(-169.4, s * e[1], M1 + 3.3)] if e[1] > 35.0 else [q(e[0], s * (VW2 + 0.8), 0.8), q(e[0], s * 30.6, 0.8), q(-173.9, s * 30.6, 0.8), q(-173.9, s * e[1], 0.8), q(-173.9, s * e[1], M1 + 3.1)], 0.55, H.SHUT, 14, 1.4)
	band(pt, q(RX + 3.6, s * 29.6, 0.8), q(RX + 3.6, s * 31.0, 0.8), 0.55, RED2)
	mark("exchangers", S)
	pt = M.part(S)
	for k in 4:      # upright plate exchangers along the hull: the last heat goes into the radiator loop
		var x := -176.6 + k * 5.4
		var v := 46.6
		bb(pt, x - 1.5, x + 1.5, s * (v - 1.1), s * (v + 1.1), M1 + 0.3, M1 + 7.4, H.WL, 0.12)
		bb(pt, x - 1.7, x + 1.7, s * (v - 1.3), s * (v + 1.3), M1 + 0.02, M1 + 0.35, H.WD, 0.03)
		for j in 13: strip(pt, q(x - 1.3, s * (v - 1.11), M1 + 0.9 + j * 0.48), q(x + 1.3, s * (v - 1.11), M1 + 0.9 + j * 0.48), 0.10, N * s, Color8(58, 66, 76))
		for j in 13: strip(pt, q(x + 1.51, s * (v - 0.9), M1 + 0.9 + j * 0.48), q(x + 1.51, s * (v + 0.9), M1 + 0.9 + j * 0.48), 0.10, X, Color8(58, 66, 76))
		pipe(pt, [q(x, s * v, M1 + 7.3), q(x, s * v, M1 + 8.6), q(x, s * (v + 2.4), M1 + 8.6), q(x, s * (v + 2.4), M1 + 0.1)], 0.36, H.SHUT, 12)
		band(pt, q(x, s * (v + 2.4), M1 + 5.0), q(x, s * (v + 2.4), M1 + 3.0), 0.36, RED2, 0.7)
	switches(S, s)
	mark("machine crew", S)
	var col := [70, 96, 118]
	var yel := [150, 118, 44]
	per(S, -169.6, s * 30.6, M1, -s * PI * 0.5, "work", yel, true)
	per(S, -171.6, s * 30.4, M1, -s * PI * 0.5, "point", col, true)
	per(S, -160.6, s * 37.0, M1, PI, "walk", col, true)
	per(S, -165.0, s * 37.1, M1, -s * PI * 0.5, "work", col, true)
static func pumps(S, s: float) -> void:      # lower floor: helium pumps, and the pumps that push the heat out to the radiator fins
	mark("pumps", S)
	var pt := M.part(S)
	for k in 2:
		var x := RX - 3.6 + k * 7.2
		pipe(pt, [q(x, s * (VW2 + 0.8), -15.4), q(x, s * 30.4, -15.4)], 0.62, H.SHUT, 16)
		# pump: round housing, upright motor
		rod(pt, q(x, s * 31.8, Z0), q(x, s * 31.8, Z0 + 0.7), 1.7, H.WD, 24)
		rev(pt, q(x, s * 31.8, Z0), [[1.2, 0.7], [1.2, 3.2], [1.75, 3.7], [1.75, 5.3], [1.1, 5.9]], 0, TAU, 26, H.SHUT)
		rev(pt, q(x, s * 31.8, Z0), [[1.0, 5.9], [1.0, 9.6], [0.7, 10.0], [0.0, 10.0]], 0, TAU, 26, GEN)
		for i in 18: rod(pt, q(x + cos(TAU * i / 18.0) * 1.03, s * 31.8 + sin(TAU * i / 18.0) * 1.03, Z0 + 6.2), q(x + cos(TAU * i / 18.0) * 1.03, s * 31.8 + sin(TAU * i / 18.0) * 1.03, Z0 + 9.4), 0.04, GEN, 4)
		pipe(pt, [q(x, s * 33.4, -15.4), q(x, s * 35.6, -15.4), q(x, s * 35.6, -7.4), q(x, s * 35.6, M1 - 0.6)], 0.5, H.SHUT, 14)
		band(pt, q(x, s * 35.6, -13.0), q(x, s * 35.6, -10.0), 0.5, BLU2, 0.7)
	for k in 2:      # radiator loop: out hot through the hull wall, back cold
		var x := -161.2 - k * 5.2
		var h := hv(x, -14.4)
		var y := 38.6
		rod(pt, q(x - 1.2, s * y, Z0 + 1.6), q(x + 1.4, s * y, Z0 + 1.6), 0.95, GEN, 22)
		bb(pt, x - 1.6, x + 1.6, s * (y - 1.0), s * (y + 1.0), Z0 + 0.02, Z0 + 0.7, H.WD, 0.04)
		rod(pt, q(x + 1.4, s * y, Z0 + 1.6), q(x + 1.6, s * y, Z0 + 1.6), 1.05, H.SHUT, 22)
		pipe(pt, [q(x, s * y, Z0 + 2.4), q(x, s * y, -14.4), q(x, s * (h + 0.6), -14.4)], 0.6, H.SHUT, 16)
		flange(pt, q(x, s * (h - 0.1), -14.4), N, 0.95, 0.2)
		band(pt, q(x, s * (y + 2.0), -14.4), q(x, s * (h - 1.4), -14.4), 0.6, [RED2, BLU2][k], 0.8)
		wheel(pt, q(x, s * (y + 1.4), -13.35), UP, 0.42, RED2)
		rod(pt, q(x, s * (y + 1.4), -13.9), q(x, s * (y + 1.4), -13.35), 0.06, I.STL, 6)
	mark("helium bottles", S)
	pt = M.part(S)
	for i in 3: for j in 3:
		var a := q(-179.7, s * (30.2 + i * 1.75), Z0 + 1.05 + j * 1.75)
		rod(pt, a, a + X * 2.2, 0.78, FRO, 18)
		rod(pt, a + X * 2.2, a + X * 2.55, 0.5, FRO, 18)
		rod(pt, a + X * 2.5, a + X * 2.7, 0.12, RED2, 8)
	for x: float in [-179.4, -177.8]: for i in 4: bb(pt, x - 0.08, x + 0.08, s * (29.25 + i * 1.75), s * (29.40 + i * 1.75), Z0, Z0 + 5.6, I.YEL, 0.01)
	mark("pump crew", S)
	per(S, -157.8, s * 35.8, Z0, PI, "work", [70, 96, 118], true)
static func switches(S, s: float) -> void:      # upper floor: power stores and switch gear
	mark("power stores", S)
	var pt := M.part(S)
	for r in 3:      # rows of capacitor racks: they fill slowly and empty at once
		var v := 31.2 + r * 4.6
		for k in 7:
			var x := -178.4 + k * 3.0
			bb(pt, x, x + 2.7, s * (v - 0.8), s * (v + 0.8), M2 + 0.02, M2 + 0.35, H.WD, 0.02)
			for e: float in [0.05, 2.65]: for w: float in [-0.75, 0.75]: bb(pt, x + e - 0.05, x + e + 0.05, s * (v + w) - 0.05, s * (v + w) + 0.05, M2 + 0.3, M2 + 8.7, H.SHUT, 0.0)
			for j in 5:
				var z := M2 + 0.35 + j * 1.68
				bb(pt, x, x + 2.7, s * (v - 0.8), s * (v + 0.8), z - 0.08, z, H.WD, 0.0)
				for i in 3:
					bb(pt, x + 0.14 + i * 0.84, x + 0.86 + i * 0.84, s * (v - 0.68), s * (v + 0.68), z, z + 1.12, GEN, 0.05)
					for w: float in [-0.35, 0.35]: rod(pt, q(x + 0.50 + i * 0.84, s * (v + w), z + 1.1), q(x + 0.50 + i * 0.84, s * (v + w), z + 1.34), 0.09, FRO, 8)
				strip(pt, q(x + 0.2, s * (v - 0.81), z - 0.04), q(x + 2.5, s * (v - 0.81), z - 0.04), 0.05, N * s, GRN if (k * 3 + j + r) % 6 else AMB)
		for w: float in [-0.35, 0.35]: bb(pt, MA0, -157.7, s * (v + w - 0.06), s * (v + w + 0.06), M2 + 8.8, M2 + 9.05, H.COP, 0.0)
	mark("transformers", S)
	pt = M.part(S)
	for k in 4:      # they set the voltage for guns, shields, doors and lifts
		var x := -176.0 + k * 5.4
		var v := 45.4
		bb(pt, x - 1.9, x + 1.9, s * (v - 1.5), s * (v + 1.5), M2 + 0.02, M2 + 0.4, H.WD, 0.04)
		bb(pt, x - 1.5, x + 1.5, s * (v - 1.0), s * (v + 1.0), M2 + 0.4, M2 + 3.6, GEN, 0.12)
		for i in 9:
			bb(pt, x - 1.36 + i * 0.32, x - 1.26 + i * 0.32, s * (v - 1.5), s * (v - 1.0), M2 + 0.8, M2 + 3.3, GEN, 0.0)
			bb(pt, x - 1.36 + i * 0.32, x - 1.26 + i * 0.32, s * (v + 1.0), s * (v + 1.5), M2 + 0.8, M2 + 3.3, GEN, 0.0)
		for i in 3:
			for j in 4: rod(pt, q(x - 0.9 + i * 0.9, s * v, M2 + 3.6 + j * 0.24), q(x - 0.9 + i * 0.9, s * v, M2 + 3.74 + j * 0.24), 0.21 - j * 0.02, FRO, 12)
			rod(pt, q(x - 0.9 + i * 0.9, s * v, M2 + 3.6), q(x - 0.9 + i * 0.9, s * v, M2 + 5.2), 0.09, H.COP, 8)
	for i in 3: rod(pt, q(-177.2, s * (45.0 + i * 0.4), M2 + 5.2), q(-157.6, s * (45.0 + i * 0.4), M2 + 5.2), 0.08, H.COP, 8)
	per(S, -157.2, s * 33.4, M2, PI, "stand", [70, 96, 118], true)

# ------------------------------------------------------------ hot cell under the hall floor: nobody goes in, arms do the work
static func hotcell(S, o := {}) -> void:
	mark("hot cell walls", S)
	var pt := M.part(S)
	var x0 := -176.0
	bb(pt, x0, XF, -14.0, 20.0, HZ - 0.6, HZ - 0.02, H.WD, 0.0)
	BA.tiles(pt, x0 + 0.1, XF, -14.0, 13.2, HZ, 1.6, H.WL, H.SHUT, 2)
	BA.tiles(pt, x0 + 0.1, XF, 14.8, 20.0, HZ, 1.3, CAR, CAS)
	bb(pt, x0 - 0.8, x0, -14.0, 20.0, HZ - 0.6, Z0 - 0.7, H.WD, 0.0)
	for i in 5: for j in 3: H.panel(pt, q(x0, 13.2 - (i + 1) * 5.4 + 5.4, HZ + 0.05 + j * 2.5), Vector3(0, 5.4, 0), 2.5, X, i + j * 3)
	# thick wall with two windows between the cell and the people
	for w: Array in [[x0, -172.4, HZ, Z0 - 0.7], [-167.6, -164.4, HZ, Z0 - 0.7], [-159.6, XF, HZ, Z0 - 0.7], [-172.4, -167.6, HZ, HZ + 1.1], [-172.4, -167.6, HZ + 3.0, Z0 - 0.7], [-164.4, -159.6, HZ, HZ + 1.1], [-164.4, -159.6, HZ + 3.0, Z0 - 0.7]]: bb(pt, w[0], w[1], 13.4, 14.8, w[2], w[3], H.WL, 0.0)
	for w: float in [-172.4, -164.4]:
		var P := [q(w, 13.5, HZ + 1.1), q(w + 4.8, 13.5, HZ + 1.1), q(w + 4.8, 13.5, HZ + 3.0), q(w, 13.5, HZ + 3.0)]
		poly(pt, P, N, Color(1.0, 0.76, 0.24, 0.10))
		bb(pt, w - 0.1, w + 4.9, 13.3, 13.42, HZ + 0.98, HZ + 1.12, H.SHUT, 0.02)
		bb(pt, w - 0.1, w + 4.9, 13.3, 13.42, HZ + 2.98, HZ + 3.12, H.SHUT, 0.02)
	if o.get("face", true): H.face(pt, [q(XF + 0.01, 13.4, HZ), q(XF + 0.01, 14.8, HZ), q(XF + 0.01, 14.8, Z0 - 0.7), q(XF + 0.01, 13.4, Z0 - 0.7)], X, I.SEC)
	mark("hot cell lift", S)
	pt = M.part(S)
	var zl: float = o.get("lift", HZ + 0.9)
	bb(pt, -161.5, -156.1, -2.5, 2.5, zl - 0.45, zl, I.YEL, 0.04)
	for e: float in [-160.9, -156.7]: for v: float in [-1.9, 1.9]: rod(pt, q(e, v, HZ), q(e, v, zl - 0.4), 0.2, I.STL, 12)
	for e: float in [-161.75, -155.85]: for v: float in [-2.2, 2.2]: bb(pt, e - 0.12, e + 0.12, v - 0.12, v + 0.12, HZ, Z0 - 0.7, I.YEL, 0.02)
	for v: float in [-1.0, 1.0]: bb(pt, -161.4, -156.2, v - 0.06, v + 0.06, zl, zl + 0.05, I.STL, 0.0)
	mark("work table", S)
	pt = M.part(S)
	bb(pt, -172.6, -167.0, 5.6, 9.0, HZ + 0.7, HZ + 0.95, H.SHUT, 0.04)
	for e: float in [-172.0, -167.6]: for v: float in [6.0, 8.6]: rod(pt, q(e, v, HZ), q(e, v, HZ + 0.7), 0.16, I.STL, 10)
	wallblock(pt, q(-169.8, 7.3, HZ + 0.97))
	mark("arms", S)
	pt = M.part(S)
	for v: float in [4.2, 10.6]: bb(pt, x0 + 0.2, XF - 0.2, v - 0.18, v + 0.18, Z0 - 1.35, Z0 - 0.95, I.YEL, 0.02)
	for k: Array in [[-172.0, q(-170.9, 6.7, HZ + 2.0)], [-167.4, q(-168.7, 7.7, HZ + 2.0)]]:
		var x: float = k[0]
		bb(pt, x - 0.5, x + 0.5, 3.9, 10.9, Z0 - 1.9, Z0 - 1.4, I.YEL, 0.04)
		var sh := q(x, 7.2, Z0 - 2.7)
		rod(pt, q(x, 7.2, Z0 - 1.9), sh, 0.36, H.SHUT, 18)
		B.disc(pt, T, sh, -X, 0.3, Color8(40, 44, 50), 12)
		var tip: Vector3 = k[1]
		var el := (sh + tip) * 0.5 + X * signf(x + 169.8) * 1.5 + UP * 0.5
		rod(pt, sh, el, 0.26, H.WL, 14)
		rod(pt, el, tip + UP * 0.45, 0.20, H.WL, 14)
		for p: Vector3 in [sh, el, tip + UP * 0.45]: rod(pt, p - N * 0.34, p + N * 0.34, 0.33, I.YEL if p == el else H.WD, 16)
		rod(pt, tip + UP * 0.45, tip + UP * 0.12, 0.13, I.STL, 12)
		for e: float in [-0.14, 0.14]: rod(pt, tip + UP * 0.15 + X * e, tip - UP * 0.28 + X * e * 0.5, 0.045, I.STL, 6)
	mark("used parts", S)
	pt = M.part(S)
	for i in 5: for j in 2:      # wells in the floor for used blocks, one open
		var c := q(-170.8 + i * 2.6, -11.6 + j * 3.0, HZ)
		rod(pt, c, c + UP * 0.12, 1.0, H.WD, 24)
		if i == 2 and j == 0:
			B.disc(pt, T, c + UP * 0.125, UP, 0.84, Color8(12, 14, 17), 24)
			B.disc(pt, T, c + UP * 0.13, UP, 0.5, Color(0.35, 0.62, 1.0, 0.985), 20)
		else:
			rod(pt, c + UP * 0.12, c + UP * 0.30, 0.86, I.YEL if (i + j) % 4 == 0 else H.SHUT, 24)
			for e: float in [-0.3, 0.3]: rod(pt, c + Vector3(e, 0, 0.3), c + Vector3(e, 0, 0.45), 0.05, I.STL, 6)
	mark("spare blocks", S)
	pt = M.part(S)
	for i in 4: for j in 2:      # new wall blocks waiting in a rack on the aft wall
		var c := q(-174.4, -11.6 + i * 3.6, HZ + 0.6 + j * 3.0)
		bb(pt, c.x - 1.2, c.x + 1.2, -c.y - 1.7, -c.y + 1.7, c.z - 0.2, c.z - 0.05, H.WD, 0.02)
		wallblock(pt, c, true)
	for i in 5: for x: float in [-175.6, -173.2]: bb(pt, x - 0.1, x + 0.1, -13.5 + i * 3.6, -13.3 + i * 3.6, HZ, HZ + 6.0, I.YEL, 0.01)
	mark("cell desks", S)
	for w: float in [-170.0, -162.0]:
		console(S, w, 16.6, HZ, PI * 0.5, "", ["cam", "graph"], int(-w), GRN, 2.6, true)
		chair(S, w, 16.6, HZ, PI * 0.5)
		op(S, w, 16.6, HZ, PI * 0.5, "lever", shirt([70, 96, 118]))
	per(S, -166.0, 17.6, HZ, PI * 0.5, "stand", [150, 118, 44], true)
static func wallblock(pt, c: Vector3, turn := false) -> void:      # one block of the reactor's inner wall: dark tiles in front, steel and pipes behind
	var bx := func(a0: float, a1: float, w0: float, w1: float, z0: float, z1: float, rp: Array, ch: float) -> void:
		if turn: bb(pt, c.x + w0, c.x + w1, -c.y + a0, -c.y + a1, c.z + z0, c.z + z1, rp, ch)
		else: bb(pt, c.x + a0, c.x + a1, -c.y + w0, -c.y + w1, c.z + z0, c.z + z1, rp, ch)
	bx.call(-1.4, 1.4, -0.85, 0.85, 0.0, 0.30, BLA, 0.04)
	bx.call(-1.35, 1.35, -0.80, 0.80, 0.30, 0.42, H.COP, 0.01)
	for i in 7: for j in 4: bx.call(-1.34 + i * 0.384, -0.98 + i * 0.384, -0.79 + j * 0.40, -0.42 + j * 0.40, 0.42, 0.56, TUN, 0.02)

# ------------------------------------------------------------ people in the hall
static func hallcrew(S, side := 0.0) -> void:
	mark("hall crew", S)
	var col := [70, 96, 118]
	var yel := [150, 118, 44]
	for k: Array in [[-164.8, 0.6, Z0, 0.4, "point", yel], [-164.0, -1.0, Z0, 2.4, "stand", col], [-181.5, 1.6, Z0, PI, "walk", col], [-181.0, -2.4, Z0, 2.9, "stand", col], [-187.95, 2.6, G2, PI, "point", yel], [-188.0, -7.0, G2, PI, "work", col], [-188.2, 1.6, G2, PI, "point", col],
			[-173.2, 25.0, G1, 0.2, "stand", col], [-173.2, -25.0, G1, -0.2, "walk", col], [-172.6, 26.2, G2, 0.4, "stand", col], [-161.4, 13.2, G2, PI, "work", col], [-187.0, -3.2, Z0, PI, "work", col], [-186.9, 7.0, Z0, PI, "work", col]]:
		if side == 0.0 or k[1] * side > 0.0: per(S, k[0], k[1], k[2], k[3], k[4], k[5], true)

static func hall2(S, o := {}) -> void:
	var W0: Array = [0.0, TAU]
	hallfloor(S)
	hatch(S)
	feedwall(S)
	hydrogen(S)
	aftgallery(S)
	for s: float in [1.0, -1.0]:
		if s in o.get("walls", [1.0, -1.0]):
			sidewall2(S, s)
			galleries(S, s)
		var r: Dictionary = o.get("r%d" % int(s), {})
		if not r.has("open"):
			heater(S, s)
			port_(S, s, s > 0.0)
		coldbox(S, s)
		hotpipes(S, s)
		reactor(S, s * RV, "1" if s > 0.0 else "2", r)
		var w: Array = [r.open + r.get("hw", 0.62), r.open + TAU - r.get("hw", 0.62)] if r.has("open") else W0
		platform2(S, s * RV, G1, w)
		platform2(S, s * RV, G2, w)
	cask(S, 1.0)
	hallcrew(S)
static func capoff(S, x: float, v: float) -> void:      # the cap of the reactor, set down on the floor
	mark("cap", S)
	var pt := M.part(S)
	var c := q(x, v, Z0)
	rev(pt, c, [[1.95, 0.02], [1.95, 0.75], [1.5, 1.1], [0.0, 1.1]], 0, TAU, 24, H.SHUT)
	for k in 12: rod(pt, c + e2(TAU * k / 12.0) * 1.72 + UP * 0.7, c + e2(TAU * k / 12.0) * 1.72 + UP * 0.95, 0.09, I.STL, 6)
	for e: float in [-0.9, 0.9]: bb(pt, x + e - 0.12, x + e + 0.12, v - 0.12, v + 0.12, Z0 + 1.05, Z0 + 1.5, I.YEL, 0.03)
static func lamp_(S) -> void:      # walls, floors and ceilings let the light through; machines keep their shadows
	for i in MARK.size():
		var k: String = MARK[i][0]
		if not ["wall", "floor", "ceiling", "crane", "lines", "hatch", "arms", "power stores", "transformers", "exchangers", "turbine"].any(func(w): return k.contains(w)): continue
		for j in range(MARK[i][1], MARK[i + 1][1] if i + 1 < MARK.size() else S.size()): if j < S.size(): for f in S[j].f: f["nocast"] = true
static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	start(T0)
	CUT = 99.0
	EDGE = false
	match String(st.scene):
		"reactor":      # bow wall, control gallery, ceiling and crane's near rail taken away; both machine rooms open at the front
			var az := deg_to_rad(18.0)
			hall2(S, {"r-1": {"open": az, "hw": 0.80}})
			crane2(S, 3.0, 12.0)
			machine(S, 1.0)
			machine(S, -1.0)
			hotcell(S)
			cask(S, 1.0, -0.001, HZ + 0.9)
			lamp_(S)
		"rcore":
			hallfloor(S, -VW2, 2.0)
			mark("things", S)
			reactor(S, -RV, "2", {"open": deg_to_rad(30.0), "hw": 0.86})
			for z: float in [G1, G2]: platform2(S, -RV, z, [deg_to_rad(30.0) + 0.86, deg_to_rad(30.0) + TAU - 0.86])
		"rpower":
			machine(S, 1.0, {"open": true})
			lamp_(S)
		"rgallery":
			hall2(S)
			crane2(S, 0.0, 14.0)
			gallery2(S, {"roof": false, "back": false})
			roof2(S)
			trim(S, 0, [[UP, 18.5]])
			for p in S: for f in p.f: f["nocast"] = true
		"rfeed":
			hallfloor(S)
			feedwall(S)
			hydrogen(S)
			aftgallery(S)
			hallcrew(S)
			trim(S, 0, [[X, -183.0], [N, 16.5], [-N, 16.5]])
			lamp_(S)
		"rchk_a":      # port half of the hall
			hallfloor(S, 0.0, VW2)
			feedwall(S)
			hydrogen(S)
			aftgallery(S)
			galleries(S, 1.0)
			crane2(S, 3.0, 12.0)
			hallcrew(S)
			bowwall(S)
			gallery2(S)
		"rchk_b":
			sidewall2(S, 1.0)
			galleries(S, 1.0)
			heater(S, 1.0)
			port_(S, 1.0)
			coldbox(S, 1.0)
			hotpipes(S, 1.0)
			reactor(S, RV, "1", {})
			for z: float in [G1, G2]: platform2(S, RV, z)
			cask(S, 1.0)
			hydrogen(S)
			aftgallery(S)
			hallcrew(S, 1.0)
		"rchk_c": machine(S, 1.0)
		"rchk_d":
			hotcell(S)
			cask(S, 1.0, -0.001, HZ + 0.9)
			hatch(S)
		"rchk_f":
			feedwall(S)
			hydrogen(S)
			aftgallery(S)
			for v: float in [1.0, -1.0]: galleries(S, v)
			hallcrew(S)
		"rchk_e":      # parts inside one reactor
			MARK = [["foot", 0]]
			var cc := q(RX, RV, RC)
			rev(M.part(S), cc, [[8.12, 8.8], [8.12, -9.3], [0.0, -9.3]], 0, TAU, 48, H.WD, -1.0)
			inner(S, q(RX, RV, RC), [0.0, TAU], {"run": false})
		"rhot":
			hotcell(S)
			cask(S, 1.0, -0.001, HZ + 0.9)
			lamp_(S)
		"rlift":
			hallfloor(S)
			feedwall(S)
			hydrogen(S)
			aftgallery(S)
			sidewall2(S, 1.0)
			galleries(S, 1.0)
			heater(S, 1.0)
			port_(S, 1.0)
			coldbox(S, 1.0)
			hotpipes(S, 1.0)
			reactor(S, RV, "1", {"col": false, "run": false})
			for z: float in [G1, G2]: platform2(S, RV, z)
			cask(S, 1.0)
			crane2(S, RV, 21.3, true, 6.0)
			capoff(S, -178.6, 3.2)
			hallcrew(S, 1.0)
			trim(S, 0, [[N, 1.5]])
			lamp_(S)
