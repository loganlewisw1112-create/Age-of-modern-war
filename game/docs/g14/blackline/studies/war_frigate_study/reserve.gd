extends RefCounted
## The reserve store: 4,032 backup Blacklines in the bow, right ahead of the vault (ship x 120 to 155). They sleep in cassettes of six; a crane in every aisle fetches one,
## a cart takes it through the armoured door into the vault, where it opens and the squad walks out. x = 0 at the vault's bow bulkhead, + toward the bow. v = metres to port (y = -v).
## 7 aisles x 2 sides x 8 cassettes x 6 levels x 6 robots = 4,032. Scenes: "reserve" (cut along the middle aisle), "aisle" (looking down an aisle).
const V = preload("vault.gd")
const H = V.H
const M = H.M
const F = H.F
const I = H.I
const K = H.K
const B = H.B
const R = H.R
const VI = H.VI
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)
const X := Vector3(1, 0, 0)
const Z0 := -4.4
const TOP := 14.4
const P := 6.8      # aisle to aisle
const HA := 1.5      # half an aisle
const CD := 1.9      # cassette depth
const CW := 3.1      # cassette pitch along the aisle
const CH := 2.72      # level height
const RX := 9.6      # where the racks start
static var T: Dictionary
static var MARK: Array = []
static var TPL: Array = []
static var ONLY: Array = []      # collision check: only these columns

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: H.b(pt, x0, x1, v0, v1, z0, z1, rp, c)
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void: H.strip(pt, a, c, w, n, col)
static func face(pt, p: Array, n: Vector3, rp: Array) -> void: H.face(pt, p, n, rp)
static func lev(l: int) -> float: return Z0 + 0.35 + CH * l

## One cassette, its open front toward -v (N), middle of the front edge of its floor at the origin. full = real robots, else stand-ins.
static func cassette(S, full: bool, lit: float, lamp: Color, crowd := 6, both := false) -> void:
	var pt := M.part(S)
	b(pt, -1.45, 1.45, 0.0, CD, 0.0, 0.10, H.WD)
	H.hazard(pt, q(-1.4, 0.0, 0.05), q(1.4, 0.0, 0.05), 0.09, N)
	for x: float in [-1.41, 1.41]:
		for v: float in [0.05, CD - 0.05]: b(pt, x - 0.05, x + 0.05, v - 0.05, v + 0.05, 0.1, 2.42, H.SHUT, 0.01)
	b(pt, -1.45, 1.45, CD - 0.06, CD, 0.1, 2.42, H.WL, 0.0)
	b(pt, -1.45, 1.45, 0.0, CD, 2.38, 2.46, H.SHUT, 0.01)
	strip(pt, q(-1.2, 0.0, 2.42), q(-0.2, 0.0, 2.42), 0.06, N, V.COOL)
	strip(pt, q(0.95, 0.0, 2.42), q(1.35, 0.0, 2.42), 0.07, N, lamp)
	for x: float in [-1.41, 1.41]:
		for z: float in [0.05, 2.42]: b(pt, x - 0.07, x + 0.07, -0.02, 0.12, z - 0.05, z + 0.05, I.YEL, 0.01)      # corner castings the crane locks on to
	for k in 3:
		for r in 2:
			if r * 3 + k >= crowd: continue
			var c := q(-0.93 + k * 0.93, 0.50 + r * 0.86, 0.10)
			if full and (r == 0 or both):
				var o: Dictionary = K.rack_pose()
				o["lit"] = lit
				o["root"] = VI.place(PI * 0.5, c)
				R.build(S, T, o)
				B.lit = 1.0
			else: I.bot(M.part(S), T, c, PI * 0.5)
	pt = M.part(S)
	for e: float in [0.0]: rod(pt, q(-1.36, 0.10, 1.28), q(1.36, 0.10, 1.28), 0.035, I.YEL, 8)      # bar across the chests

static func stamp(S, k: int, X0: Transform3D) -> void:      # copy a ready-made cassette into place
	var n0: int = S.size()
	for p in TPL[k]: S.append(p.duplicate(true))
	K.move(S, n0, X0)
static func templates() -> void:
	TPL = []
	for e: Array in [[true, 0.25, V.GO], [true, 0.25, V.AMB], [false, 0.25, V.GO], [false, 0.25, V.AMB], [true, 1.0, V.COOL, true], [true, 0.25, V.GO, true]]:
		var S: Array = []
		cassette(S, e[0], e[1], e[2], 0 if OS.has_environment("HG") else 6, e.size() > 3)      # collision check: closed boxes only, the robots inside are checked once in scene "one"
		TPL.append(S)

static func at(i: int, side: float, c: int, l: int) -> Transform3D:      # aisle i (-3..3), side +1 = outboard rack (faces inboard), -1 the other
	var v := i * P + side * HA
	return Transform3D(Basis(UP, 0.0 if side > 0.0 else PI), q(RX + CW * (c + 0.5), v, lev(l)))

static func rack(S, i: int, side: float, real: int, holes: Array = [], from := 0) -> void:      # real: 2 = real robots, 1 = stand-ins, 0 = bare frames and roofs
	var pt := M.part(S)
	var v0 := i * P + side * HA
	var v1 := v0 + side * CD
	for c in 9:
		var x := RX + CW * c
		for v: float in [v0 + side * 0.02, v1 - side * 0.02]:
			b(pt, x - 0.07, x + 0.07, v - 0.07, v + 0.07, Z0, lev(6) + 0.1, H.SHUT, 0.01)
		if real:
			for k in 40: strip(pt, q(x, v0 + side * -0.05, Z0 + 0.25 + k * 0.405), q(x, v0 - side * 0.05, Z0 + 0.42 + k * 0.405), 0.05, N * side, Color8(52, 56, 62))
	for l in 7:
		for v: float in [v0 + side * 0.04, v1 - side * 0.04]: b(pt, RX - 0.07, RX + CW * 8 + 0.07, v - 0.04, v + 0.04, lev(l) - 0.17, lev(l) - 0.03, I.YEL if v < v0 + 0.3 and v > v0 - 0.3 else H.SHUT, 0.0)
	for c in [0, 8]:
		for l in 6: rod(pt, q(RX + CW * c, v0, lev(l)), q(RX + CW * c, v1, lev(l) + CH - 0.2), 0.03, H.SHUT, 6)
	for c in 8:
		for l in 6:
			if c < from and l < 5: continue
			if ONLY.size() and not c in ONLY: continue
			if [c, l] in holes: continue
			var a := (c * 5 + l * 3 + i * 7) % 6 == 0
			stamp(S, 5 if real == 3 and c < 2 else (1 if a else 0) if real >= 2 else (3 if a else 2), at(i, side, c, l))

static func crane(S, i: int, x: float, z: float, out: float, load_: int) -> void:      # single mast crane: floor rail, roof rail, carriage with a pair of forks. out = how far the cassette is still in its rack
	var pt := M.part(S)
	var v := i * P
	b(pt, x - 2.6, x + 2.6, v - 0.24, v + 0.24, Z0 + 0.14, Z0 + 0.50, I.YEL, 0.05)
	H.hazard(pt, q(x - 2.5, v - 0.24, Z0 + 0.32), q(x + 2.5, v - 0.24, Z0 + 0.32), 0.18, N)
	for e: float in [-2.2, 2.2]: rod(pt, q(x + e, v - 0.10, Z0 + 0.26), q(x + e, v + 0.10, Z0 + 0.26), 0.20, I.STL, 16)
	for e: float in [-1.95, 1.95]:
		b(pt, x + e - 0.20, x + e + 0.20, v - 0.24, v + 0.24, Z0 + 0.5, TOP - 1.15, I.YEL, 0.04)
		for k in 14: strip(pt, q(x + e, v - 0.24, Z0 + 1.2 + k * 1.15), q(x + e, v - 0.24, Z0 + 1.8 + k * 1.15), 0.16, N, Color8(60, 44, 12))
		for k in 14: strip(pt, q(x + e - signf(e) * 0.0 - 0.20, v, Z0 + 1.2 + k * 1.15), q(x + e - 0.20, v, Z0 + 1.8 + k * 1.15), 0.16, -X, Color8(60, 44, 12))
		b(pt, x + e - 0.30, x + e + 0.30, v - 0.45, v + 0.45, z - 0.35, z + 0.9, F.BK, 0.03)      # shoes on the mast
		rod(pt, q(x + e, v - 0.30, z + 0.9), q(x + e, v - 0.30, TOP - 1.2), 0.018, H.RUB, 5)
	b(pt, x - 2.3, x + 2.3, v - 0.22, v + 0.22, TOP - 1.15, TOP - 0.85, I.YEL, 0.04)
	for e: float in [-1.6, 1.6]: rod(pt, q(x + e, v, TOP - 0.85), q(x + e, v, TOP - 0.66), 0.14, I.STL, 12)
	b(pt, x + 1.35, x + 2.35, v - 0.42, v + 0.42, Z0 + 0.5, Z0 + 1.7, H.WD, 0.06)      # hoist motor and its box
	rod(pt, q(x + 1.95, v - 0.55, Z0 + 1.95), q(x + 1.95, v + 0.55, Z0 + 1.95), 0.26, I.STL, 16)
	strip(pt, q(x + 1.5, v - 0.42, Z0 + 1.3), q(x + 2.2, v - 0.42, Z0 + 1.3), 0.16, N, F.BLUE)
	b(pt, x - 1.75, x + 1.75, v - 1.02, v + 0.98, z - 0.24, z - 0.12, H.DKP, 0.02)      # carriage
	H.hazard(pt, q(x - 1.7, v - 1.02, z - 0.18), q(x + 1.7, v - 1.02, z - 0.18), 0.11, N)
	for e: float in [-0.8, 0.8]: b(pt, x + e - 0.14, x + e + 0.14, v - 0.9, v + HA + out * 1.8 - 0.1, z - 0.12, z - 0.02, I.STL, 0.02)      # forks
	if load_ >= 0: stamp(S, load_, Transform3D(Basis.IDENTITY, q(x, v - CD * 0.5 + out * (HA + CD * 0.5), z)))
static func rails(pt, i: int, x0 := 4.6) -> void:
	var v := i * P
	b(pt, x0, RX + CW * 8 + 0.6, v - 0.06, v + 0.06, Z0, Z0 + 0.14, I.STL, 0.0)
	b(pt, x0, RX + CW * 8 + 0.6, v - 0.14, v + 0.14, Z0, Z0 + 0.03, I.STL, 0.0)
	b(pt, x0, RX + CW * 8 + 0.6, v - 0.07, v + 0.07, TOP - 0.62, TOP - 0.45, I.STL, 0.0)

static func floor_(S, x0: float, x1: float, v0: float, v1: float) -> void:
	var pt := M.part(S)
	b(pt, x0, x1, v0, v1, Z0 - 0.6, Z0 - 0.03, H.WD, 0.0)
	face(pt, [q(x0, v0 - 0.01, Z0 - 0.6), q(x1, v0 - 0.01, Z0 - 0.6), q(x1, v0 - 0.01, Z0 - 0.02), q(x0, v0 - 0.01, Z0 - 0.02)], N, I.SEC)
	face(pt, [q(x1 + 0.01, v0, Z0 - 0.6), q(x1 + 0.01, v1, Z0 - 0.6), q(x1 + 0.01, v1, Z0 - 0.02), q(x1 + 0.01, v0, Z0 - 0.02)], X, I.SEC)
	var n := int(round((x1 - x0) / 2.8))
	var m := int(round((v1 - v0) / 2.8))
	for i in n:
		for j in m:
			var e := (x1 - x0) / n
			var g := (v1 - v0) / m
			face(pt, [q(x0 + i * e + 0.03, v0 + j * g + 0.03, Z0), q(x0 + (i + 1) * e - 0.03, v0 + j * g + 0.03, Z0), q(x0 + (i + 1) * e - 0.03, v0 + (j + 1) * g - 0.03, Z0), q(x0 + i * e + 0.03, v0 + (j + 1) * g - 0.03, Z0)], UP, H.DKP if (i * 3 + j) % 4 else H.DKQ)

static func cart(S, x: float, v: float, k: int, turn: float, up := true) -> void:      # flat self-driving cart, long side along x before the turn. Four pads hold the cassette up so the crane's forks fit under it
	var n0: int = S.size()
	var pt := M.part(S)
	b(pt, -1.6, 1.6, -1.0, 1.0, Z0 + 0.14, Z0 + 0.42, I.YEL, 0.05)
	for e: float in [-1.0, 1.0]:
		H.hazard(pt, q(-1.5, e, Z0 + 0.28), q(1.5, e, Z0 + 0.28), 0.18, N * -e)
		H.hazard(pt, q(e * 1.6, -0.95, Z0 + 0.28), q(e * 1.6, 0.95, Z0 + 0.28), 0.18, X * e)
	for e: Array in [[-1.2, -0.7], [1.2, -0.7], [-1.2, 0.7], [1.2, 0.7]]:
		rod(pt, q(e[0], e[1] - 0.10, Z0 + 0.18), q(e[0], e[1] + 0.10, Z0 + 0.18), 0.17, H.RUB, 14)
		b(pt, e[0] - 0.14, e[0] + 0.14, e[1] - 0.2, e[1] + 0.2, Z0 + 0.42, Z0 + (0.79 if up else 0.45), I.STL, 0.02)
	if k >= 0: stamp(S, k, Transform3D(Basis.IDENTITY, q(0, -CD * 0.5, Z0 + (0.80 if up else 0.46))))
	K.move(S, n0, Transform3D(Basis(UP, turn), q(x, v, 0)))

static func handover(S, v0: float) -> void:      # cross aisle between the vault door and the racks
	var pt := M.part(S)
	strip(pt, q(2.75, v0, Z0 + 0.006), q(2.75, 23.8, Z0 + 0.006), 0.14, UP, V.COOL)      # guide line the carts follow, through the door into the vault
	strip(pt, q(-9.4, 0.6, Z0 + 0.006), q(2.75, 0.6, Z0 + 0.006), 0.14, UP, V.COOL)
	for i in 4:      # hand-over spot at the end of every aisle
		var v := i * P + HA
		for e: float in [5.7, 9.1]: strip(pt, q(e, v, Z0 + 0.004), q(e, v + CD, Z0 + 0.004), 0.12, UP, F.HAZ)
		for e: float in [0.0, CD]: strip(pt, q(5.7, v + e, Z0 + 0.004), q(9.1, v + e, Z0 + 0.004), 0.12, UP, F.HAZ)
		strip(pt, q(2.75, v + CD * 0.5, Z0 + 0.006), q(8.9, v + CD * 0.5, Z0 + 0.006), 0.14, UP, V.COOL)
	for x: float in [1.4, 4.1]: strip(pt, q(x, v0, Z0 + 0.004), q(x, 23.8, Z0 + 0.004), 0.12, UP, F.HAZ)

static func bulkhead(S, v0: float) -> void:      # the wall to the vault with its armoured door, slid open
	var pt := M.part(S)
	b(pt, -1.0, 0.0, 4.2, 23.8, Z0, TOP, H.WL, 0.0)
	b(pt, -1.0, 0.0, v0, 4.2, Z0 + 5.2, TOP, H.WL, 0.0)
	face(pt, [q(-1.0, v0 - 0.01, Z0 + 5.2), q(0.0, v0 - 0.01, Z0 + 5.2), q(0.0, v0 - 0.01, TOP), q(-1.0, v0 - 0.01, TOP)], N, I.SEC)
	for j in 6: for i in 6: H.panel(pt, q(0.0, 23.7 - i * 3.2, Z0 + 0.1 + j * 3.1), Vector3(0, 3.15, 0), 3.05, X, i + j * 5)
	b(pt, -0.15, 0.18, 3.95, 4.3, Z0, Z0 + 5.4, I.YEL, 0.04)
	b(pt, -0.15, 0.18, v0, 4.3, Z0 + 5.1, Z0 + 5.45, I.YEL, 0.04)
	strip(pt, q(0.19, v0 + 0.2, Z0 + 5.28), q(0.19, 3.9, Z0 + 5.28), 0.14, X, V.GO)
	b(pt, 0.02, 0.32, 4.4, 8.4, Z0 + 0.05, Z0 + 5.3, H.WD, 0.06)      # the door leaf, parked beside the opening
	H.hazard(pt, q(0.33, 4.6, Z0 + 0.5), q(0.33, 8.2, Z0 + 0.5), 0.4, X)
	H.hazard(pt, q(0.33, 4.6, Z0 + 4.9), q(0.33, 8.2, Z0 + 4.9), 0.4, X)

static func hull(S, v0: float) -> void:
	var pt := M.part(S)
	var xe := RX + CW * 8 + 1.4
	b(pt, xe, xe + 0.8, v0, 23.8, Z0 - 0.6, TOP, H.WD, 0.0)
	b(pt, -9.0, xe + 0.8, 23.8, 24.4, Z0 - 0.6, TOP, H.WD, 0.0)
	b(pt, 0.0, xe, v0, 23.8, TOP, TOP + 0.45, H.WD, 0.0)

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	T = T0
	H.T = T0
	V.T = T0
	B.lit = 1.0
	MARK = [["floor", 0]]
	F.rng.seed = 7
	R.B.rng.seed = 7
	I.CUT = []
	templates()
	var xe := RX + CW * 8 + 1.4
	match String(st.scene):
		"near":      # for the collision check: both working cranes, the racks beside them, the carts and the people
			ONLY = [3, 4, 5]
			mark("rack 0", S)
			rack(S, 0, 1.0, 1, [[4, 3]])
			ONLY = [0, 1]
			mark("rack 1 in", S)
			rack(S, 1, -1.0, 1)
			mark("rack 1 out", S)
			rack(S, 1, 1.0, 1)
			mark("crane 0", S)
			crane(S, 0, RX + CW * 4.5, lev(3) + 0.02, 0.30, 0)
			mark("crane 1", S)
			crane(S, 1, 7.4, Z0 + 0.80, 1.0, 0)
			mark("cart 1", S)
			cart(S, 7.4, P + HA + CD * 0.5, -1, 0.0)
			mark("cart 2", S)
			cart(S, 2.75, 4.6, 0, PI * 0.5, false)
			mark("cart 3", S)
			cart(S, -4.4, 0.6, 0, PI * 0.5, false)
			mark("woken", S)
			for k in 3: V.bot(S, q(-7.2, -0.33 + k * 0.93, Z0), PI, 1.0 if k % 2 else -1.0)
			mark("crew 1", S)
			H.crew(S, q(-2.5, -1.4, Z0), 2.4, "yellow", "point")
			mark("crew 2", S)
			H.crew(S, q(4.9, 5.4, Z0), -1.2, "white", "work")
			mark("crew 3", S)
			H.crew(S, q(5.0, 10.9, Z0), 0.6, "yellow", "stand")
			mark("bulkhead", S)
			bulkhead(S, -2.2)
		"one":      # for the collision check: one cassette and its six robots
			cassette(S, true, 1.0, V.GO, 0)
			mark("robots", S)
			for k in 6:
				var o: Dictionary = K.rack_pose()
				o["root"] = VI.place(PI * 0.5, q(-0.93 + (k % 3) * 0.93, 0.50 + (k / 3) * 0.86, 0.10))
				mark("robot %d" % k, S)
				R.build(S, T, o)
		"reserve":
			var v0 := -2.2
			floor_(S, -9.4, xe, v0, 23.8)
			handover(S, v0)
			var pt := M.part(S)
			for i in 4: rails(pt, i)
			b(pt, -0.5, xe, 23.8, 24.4, Z0 - 0.6, TOP, H.WD, 0.0)
			b(pt, -9.4, -0.5, 22.2, 24.4, Z0 - 0.6, TOP, H.WD, 0.0)
			face(pt, [q(-0.5, 23.8, TOP + 0.01), q(xe, 23.8, TOP + 0.01), q(xe, 24.4, TOP + 0.01), q(-0.5, 24.4, TOP + 0.01)], UP, I.SEC)
			face(pt, [q(-9.4, 22.2, TOP + 0.01), q(-0.5, 22.2, TOP + 0.01), q(-0.5, 24.4, TOP + 0.01), q(-9.4, 24.4, TOP + 0.01)], UP, I.SEC)
			mark("bulkhead", S)
			bulkhead(S, v0)
			face(M.part(S), [q(-1.0, v0, TOP + 0.01), q(0.0, v0, TOP + 0.01), q(0.0, 23.8, TOP + 0.01), q(-1.0, 23.8, TOP + 0.01)], UP, I.SEC)
			mark("racks", S)
			rack(S, 0, 1.0, 2, [[4, 3]])
			for i in range(1, 4):
				rack(S, i, -1.0, 1, [], 7)
				rack(S, i, 1.0, 1, [[2, 4]] if i == 1 else [], 0 if i == 1 else 6)
			mark("cranes", S)
			crane(S, 0, RX + CW * 4.5, lev(3) + 0.02, 0.30, 0)
			crane(S, 1, 7.4, Z0 + 0.80, 1.0, 0)
			crane(S, 2, RX + 6.0, lev(5), 0.0, -1)
			crane(S, 3, RX + 2.0, lev(4), 0.0, 2)
			mark("carts", S)
			cart(S, 7.4, P + HA + CD * 0.5, -1, 0.0)
			cart(S, 2.75, 4.6, 0, PI * 0.5, false)
			cart(S, -4.4, 0.6, -1, PI * 0.5, false)
			mark("open cassette", S)
			var n0: int = S.size()
			cassette(S, true, 1.0, V.COOL, 3)
			K.move(S, n0, Transform3D(Basis(UP, PI * 0.5), q(-4.4 - CD * 0.5, 0.6, Z0 + 0.46)))
			mark("woken", S)
			for k in 3: V.bot(S, q(-7.2, -0.33 + k * 0.93, Z0), PI, 1.0 if k % 2 else -1.0)
			mark("crew", S)
			H.crew(S, q(-2.5, -1.4, Z0), 2.4, "yellow", "point")
			H.crew(S, q(4.9, 5.4, Z0), -1.2, "white", "work")
			H.crew(S, q(5.0, 10.9, Z0), 0.6, "yellow", "stand")
		"aisle":
			floor_(S, -4.0, xe, -5.0, 5.0)
			var pt := M.part(S)
			rails(pt, 0)
			for e: float in [-1.05, 1.05]: strip(pt, q(4.6, e, Z0 + 0.004), q(xe - 0.4, e, Z0 + 0.004), 0.12, UP, F.HAZ)
			b(pt, xe, xe + 0.8, -5.0, 5.0, Z0 - 0.6, TOP, H.WL, 0.0)
			for j in 6: H.panel(pt, q(xe, -1.7, Z0 + 0.2 + j * 3.0), Vector3(0, -3.4, 0), 2.95, -X, j)
			strip(pt, q(xe - 0.06, 0.0, Z0 + 1.0), q(xe - 0.06, 0.0, TOP - 1.0), 0.3, -X, F.REDL)
			for s: float in [1.0, -1.0]: rack(S, 0, s, 3, [[1, 2]] if s > 0.0 else [])
			crane(S, 0, RX + CW * 1.5, lev(2) + 0.02, 0.42, 4)
			H.crew(S, q(RX + 0.4, -0.85, Z0), PI, "yellow", "stand")
			H.crew(S, q(RX + 1.2, 0.85, Z0), -2.6, "white", "point")
			var c0: int = S.size()
			pt = M.part(S)
			b(pt, -4.0, xe, -5.0, 5.0, TOP, TOP + 0.4, H.WL, 0.0)
			for k in 8: b(pt, 3.0 + k * 3.7, 5.6 + k * 3.7, -0.9, -0.5, TOP - 0.2, TOP, H.SHUT, 0.0)
			for k in 8: strip(pt, q(3.1 + k * 3.7, -0.7, TOP - 0.2), q(5.5 + k * 3.7, -0.7, TOP - 0.2), 0.3, -UP, V.COOL)
			for i in range(c0, S.size()):
				for f in S[i].f: f["nocast"] = true
	for p in S:
		for f in p.f: f.glass = true
