extends RefCounted
## Inside of the war frigate, opened up. Scenes: "long" (stepped cut along the starboard side) and "cross" (cut across the ship at the third pair of hangars).
## Every solid is a closed convex block; the cut leaves a pale face wherever it goes through structure.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")
const AR = preload("res://tools/art/g12_rb_armor_models.gd")
const F = preload("frigate_model.gd")
const K = preload("../blackline_study/veh_kit.gd")
const B = preload("../blackline_study/blackline_model.gd")
const J = preload("craft/g13_juggernaut_model.gd")
const A = preload("craft/g13_anvil_dropship_model.gd")
const MA = preload("../desert_vehicle_study/crawler_model.gd")
static var SEC := B.ramp([[92, 78, 56], [128, 109, 79], [166, 143, 107], [200, 175, 134], [226, 203, 162], [246, 230, 196]])      # cut faces
static var WALL := B.ramp([[40, 46, 54], [74, 83, 94], [112, 123, 136], [146, 158, 171], [174, 186, 198], [212, 222, 231]])
static var FLR := B.ramp([[30, 34, 40], [54, 60, 69], [82, 90, 101], [110, 119, 131], [136, 146, 158], [176, 186, 197]])
static var DK := B.ramp([[14, 15, 19], [28, 30, 36], [44, 47, 55], [62, 67, 76], [82, 88, 99], [120, 127, 139]])
static var GAR := B.ramp([[34, 35, 34], [62, 64, 62], [94, 97, 93], [126, 129, 123], [152, 155, 148], [190, 193, 186]])
static var STL := B.ramp([[44, 47, 52], [80, 85, 92], [118, 124, 132], [154, 160, 168], [184, 190, 197], [224, 228, 232]])
static var YEL := B.ramp([[70, 50, 12], [120, 88, 22], [170, 126, 34], [206, 156, 46], [226, 180, 70], [246, 212, 120]])
static var BED := B.ramp([[36, 44, 34], [62, 74, 56], [90, 106, 80], [118, 136, 104], [140, 158, 124], [176, 192, 160]])
static var SKN := B.ramp([[38, 44, 40], [66, 76, 66], [94, 106, 92], [120, 132, 116], [142, 154, 138], [176, 186, 170]])
static var RM := B.ramp([[74, 66, 54], [116, 105, 88], [158, 145, 122], [190, 176, 150], [212, 199, 173], [236, 226, 204]])      # barracks walls
static var CUT: Array = []
static var HOLES: Array = []
static var BELLY: Array = [[-10.0, 70.0, -22.4, 22.4, -40.0, -30.0]]
static var STRIP: Array = [[-152.0, 120.0, -24.0, 24.0, 15.9, 60.0]]
const LY0 := 46.6      # lift platforms: LY0..LY1 out from the centre line, 10.6 x 9.2 m each
const LY1 := 55.8
const GAL := -12.5     # garage gallery, where the lifts start
const GFL := -20.0     # garage main floor
const VLT := -4.4      # vault floor
const BD := [8.2, 4.0, -0.2, -4.4]      # barracks floors
const E := 0.985

# ------------------------------------------------------------ closed blocks, cut by boxes
static func split(P: Array, n: Vector3, d: float, cap: Array) -> Array:      # P = [[points, ramp], ..]; returns [n.p <= d, rest]
	var lo := INF
	var hi := -INF
	for f in P:
		for q: Vector3 in f[0]:
			var e := n.dot(q) - d
			lo = minf(lo, e)
			hi = maxf(hi, e)
	if hi <= 0.0005: return [P, []]
	if lo >= -0.0005: return [[], P]
	var a: Array = []
	var b: Array = []
	var ring: Array = []
	for f in P:
		var r := cutp(f[0], n, d)
		if r[0].size() > 2: a.append([r[0], f[1]])
		if r[1].size() > 2: b.append([r[1], f[1]])
		for q: Vector3 in r[0]:
			if absf(n.dot(q) - d) < 0.0015: ring.append(q)
	var u: Array = []
	for q: Vector3 in ring:
		var dup := false
		for w: Vector3 in u:
			if w.distance_to(q) < 0.004: dup = true
		if not dup: u.append(q)
	if u.size() > 2:
		var c := Vector3.ZERO
		for q: Vector3 in u: c += q / u.size()
		var e1: Vector3 = (u[0] - c).normalized()
		var e2 := n.cross(e1)
		u.sort_custom(func(x, y): return atan2((x - c).dot(e2), (x - c).dot(e1)) < atan2((y - c).dot(e2), (y - c).dot(e1)))
		a.append([u, cap])
		b.append([u, cap])
	return [a, b]

static func cutp(p: Array, n: Vector3, d: float) -> Array:
	var a: Array = []
	var b: Array = []
	for i in p.size():
		var q: Vector3 = p[i]
		var r: Vector3 = p[(i + 1) % p.size()]
		var e := n.dot(q) - d
		var g := n.dot(r) - d
		if e <= 0.0005: a.append(q)
		if e >= -0.0005: b.append(q)
		if (e < -0.0005 and g > 0.0005) or (e > 0.0005 and g < -0.0005):
			var x := q.lerp(r, e / (e - g))
			a.append(x)
			b.append(x)
	return [a, b]

const PL := [[Vector3(0, -1, 0), 2, -1.0], [Vector3(0, 1, 0), 3, 1.0], [Vector3(-1, 0, 0), 0, -1.0], [Vector3(1, 0, 0), 1, 1.0], [Vector3(0, 0, -1), 4, -1.0], [Vector3(0, 0, 1), 5, 1.0]]
static func apart(lo: Vector3, hi: Vector3, b: Array) -> bool:
	return hi.x <= b[0] + 0.001 or lo.x >= b[1] - 0.001 or hi.y <= b[2] + 0.001 or lo.y >= b[3] - 0.001 or hi.z <= b[4] + 0.001 or lo.z >= b[5] - 0.001

static func bounds(P: Array) -> Array:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for f in P:
		for q: Vector3 in f[0]:
			lo = lo.min(q)
			hi = hi.max(q)
	return [lo, hi]

static func minus(P: Array, boxes: Array, cap: Array) -> Array:
	var L: Array = [P]
	for b: Array in boxes:
		var N: Array = []
		for s: Array in L:
			var bb := bounds(s)
			if apart(bb[0], bb[1], b):
				N.append(s)
				continue
			var rest: Array = s
			for p: Array in PL:
				var r := split(rest, p[0], b[p[1]] * p[2], cap)
				if r[1].size() > 0: N.append(r[1])
				rest = r[0]
				if rest.is_empty(): break
		L = N
	return L

static func solid(S, T, P: Array, rp: Array, holes = false) -> void:
	var L: Array = minus(P, holes, rp) if holes is Array else minus(P, HOLES, rp) if holes else [P]
	for q: Array in L:
		for s: Array in minus(q, CUT, SEC):
			var bb := bounds(s)
			if (bb[1] - bb[0]).length() < 0.02: continue
			var c: Vector3 = Vector3.ZERO
			var k := 0
			for f in s:
				for v: Vector3 in f[0]:
					c += v
					k += 1
			c /= k
			var pt := M.part(S)
			for f in s: M.face(pt, T, f[0], c, f[1])

static func hexa(a: Array, b: Array, rp: Array) -> Array:      # two matching quads -> closed block
	var P: Array = [[a, rp], [b, rp]]
	for i in 4: P.append([[a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]], rp])
	return P

static func box(S, T, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, rp: Array, holes = false) -> void:
	if y0 > y1:
		var t := y0
		y0 = y1
		y1 = t
	solid(S, T, hexa([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0)], [Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1)], rp), rp, holes)

static func gone(p: Vector3) -> bool: return F.gone({"cut": CUT}, p)

static func lite(S, T, a: Vector3, b: Vector3, w: float, n: Vector3, col: Color) -> void:
	if gone((a + b) * 0.5) or gone(a) or gone(b): return
	F.bar(M.part(S), T, a, b, w, n, col)

## Furniture and people: small plain boxes, left out whole when the cut takes their middle.
static func bit(pt, T, c: Vector3, hx: float, hy: float, h: float, rp: Array) -> void:      # stands on c
	if gone(c + Vector3(0, 0, h * 0.5)): return
	F.blk(pt, T, c, Vector3(hx, 0, 0), Vector3(0, hy, 0), Vector3(0, 0, h), rp, 0.97)

static func man(pt, T, c: Vector3, yaw := 0.0, sit := false) -> void:
	if gone(c): return
	var u := Vector3(cos(yaw), sin(yaw), 0)
	var v := Vector3(-u.y, u.x, 0)
	var z := -0.42 if sit else 0.0
	F.blk(pt, T, c, u * 0.13, v * 0.22, Vector3(0, 0, 0.86 + z), F.BK, 0.95)
	F.blk(pt, T, c + Vector3(0, 0, 0.86 + z), u * 0.16, v * 0.29, Vector3(0, 0, 0.60), SKN, 0.9)
	F.blk(pt, T, c + Vector3(0, 0, 1.50 + z), u * 0.13, v * 0.12, Vector3(0, 0, 0.27), YEL, 0.8)

static func bot(pt, T, c: Vector3, yaw: float) -> void:      # Blackline robot, small-scale stand-in, 2.1 m
	if gone(c): return
	var u := Vector3(cos(yaw), sin(yaw), 0)
	var v := Vector3(-u.y, u.x, 0)
	for s: float in [-1.0, 1.0]: F.blk(pt, T, c + v * 0.17 * s, u * 0.13, v * 0.11, Vector3(0, 0, 1.02), DK, 0.9)
	F.blk(pt, T, c + Vector3(0, 0, 1.02), u * 0.18, v * 0.36, Vector3(0, 0, 0.68), F.BK, 1.12)
	F.blk(pt, T, c + Vector3(0, 0, 1.72), u * 0.15, v * 0.13, Vector3(0, 0, 0.36), DK, 0.85)
	F.blk(pt, T, c + Vector3(0, 0, 1.12) + u * 0.27, u * 0.06, v * 0.48, Vector3(0, 0, 0.16), F.GP, 1.0)
	M.dpoly(pt, T, [c + u * 0.19 - v * 0.15 + Vector3(0, 0, 1.84), c + u * 0.19 + v * 0.15 + Vector3(0, 0, 1.84), c + u * 0.19 + v * 0.15 + Vector3(0, 0, 1.97), c + u * 0.19 - v * 0.15 + Vector3(0, 0, 1.97)], F.REDL, u)

static func veh(S, T, kind: String, c: Vector3, yaw: float) -> void:
	if gone(c + Vector3(0, 0, 1.0)): return
	var U: Dictionary = M.sub(T, c, yaw)
	match kind:
		"tank": AR.hunter_tank(S, U, {})
		"laser": AR.laser_tank(S, U, {})
		"mlrs": AR.mlrs(S, U, {})
		"ifv": AR.refit_ifv(S, U, {})
		"apc": V.apc(S, U, {})
		"mech": V.heavy_mech(S, U, {})
		"light": V.light_mech(S, U, {})
		"jug": J.juggernaut(S, U, {})
		"mastodon": MA.crawler(S, U, {})

# ------------------------------------------------------------ the ship opened up
static func build(S: Array, T: Dictionary, st: Dictionary) -> void:
	var kind: String = st.scene
	var ex := {"door": 1.0, "thrust": 0.25, "fine": st.get("fine", 0.0), "belly": 1.0, "tower": st.get("tower", "")}
	if kind == "cross":
		CUT = [[45.97, 400.0, -99.0, 99.0, -99.0, 140.0]]
		ex.merge({"slides": [0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0], "wave": [0, 0, 0, 26, 9, 0, 0], "heavy": 0.0, "anvils": [[2, 1.0]]})
	else:
		CUT = [[51.9, 120.0, 57.2, 99.0, -14.0, 99.0], [51.9, 120.0, 47.0, 99.0, -20.3, -14.0], [17.9, 51.9, 44.6, 99.0, -99.0, 99.0], [-190.1, 17.9, 0.0, 99.0, -99.0, 140.0]]
		ex.merge({"slides": [0.0, 0.0, 0.0, 0.0, 0.5, 1.0, 1.0], "wave": [0, 0, 0, 0, 0, 0, 24], "heavy": 0.0, "anvils": [[2, 1.0]]})
	ex["cut"] = CUT
	var n0: int = S.size()
	F.build(S, T, ex)
	_open(S, n0)
	for k in range(n0, S.size()):      # the hangars have their own light too
		for f in S[k].f:
			if f.c.x > -152.0 and f.c.x < 120.0 and absf(f.c.y) < 45.6 and f.c.z > 15.5 and f.c.z < 32.2: f.glass = true
	HOLES = [[-150.0, -120.0, -17.2, 17.2, -20.0, 15.95]]
	for i in 7:
		var c := F.bx(i)
		for s: float in [-1.0, 1.0]:
			var y := [minf(s * 46.35, s * 61.0), maxf(s * 46.35, s * 61.0)]
			HOLES.append([c - 11.2, c + 11.2, y[0], y[1], GAL, 24.9])
			var w := [minf(s * 45.0, s * 47.0), maxf(s * 45.0, s * 47.0)]
			HOLES.append([c - F.LX1, c - F.LX0, w[0], w[1], F.LZ0, F.LZ1])
			HOLES.append([c + F.LX0, c + F.LX1, w[0], w[1], F.LZ0, F.LZ1])
	var n1: int = S.size()
	_structure(S, T)
	for i in 7:
		for s: float in [-1.0, 1.0]: _lift(S, T, i, s, kind)
	_vault(S, T)
	_barracks(S, T)
	_garage(S, T)
	_bellydeck(S, T)
	_heavy(S, T)
	_engine(S, T)
	_command(S, T)
	for k in range(n1, S.size()):      # rooms are lit by their own lamps
		for f in S[k].f: f.glass = true

## Take the cut out of the finished outside: big skins are trimmed, small fittings go or stay whole.
static func _open(S: Array, from: int) -> void:
	var bs: Array = CUT + [[-10.0, 70.0, -22.4, 22.4, -38.2, -32.0]]
	for k in range(from, S.size()):
		var p: Dictionary = S[k]
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for f in p.f:
			for q: Vector3 in f.w:
				lo = lo.min(q)
				hi = hi.max(q)
		if p.f.is_empty():
			p.dec = trim(p.dec)
			continue
		var mid := (lo + hi) * 0.5
		if CUT.size() > 1 and mid.x < -186.0 and mid.x > -207.0 and mid.y > 2.0:      # fuel tanks on the open side
			p.f = []
			p.dec = []
			continue
		if CUT.size() > 1 and lo.z < -36.9 and mid.y > -12.0 and mid.x < -12.0 and mid.x > -150.0:      # belly gun and docking ring sit on the part taken off
			p.f = []
			p.dec = []
			continue
		if (hi - lo).length() < 17.0:
			if gone(mid):
				p.f = []
				p.dec = []
			else: p.dec = trim(p.dec)
			continue
		var hit := false
		for b: Array in bs:
			if not apart(lo, hi, b): hit = true
		if not hit:
			p.dec = trim(p.dec)
			continue
		var nf: Array = []
		for f in p.f:
			if CUT.size() > 1 and f.c.x < -186.5 and f.c.x > -206.0 and f.c.y > 2.0 and Vector2(f.c.y, f.c.z).length() > 16.0: continue
			for w: Array in flat(Array(f.w), bs):
				if w.size() == f.w.size() and w == Array(f.w):
					nf.append(f)
					continue
				var g: Dictionary = f.duplicate()
				g.w = PackedVector3Array(w)
				var c := Vector3.ZERO
				for q: Vector3 in w: c += q / w.size()
				g.c = c
				nf.append(g)
		p.f = nf
		p.dec = trim(p.dec)

static func trim(dec: Array) -> Array:
		var nd: Array = []
		for d in dec:
			var c: Vector3 = Vector3.ZERO
			if d.has("w"):
				for q: Vector3 in d.w: c += q / d.w.size()
			elif d.has("b"): c = (d.a + d.b) * 0.5
			else: c = d.a
			if not gone(c): nd.append(d)
		return nd

static func flat(p: Array, boxes: Array) -> Array:
	var L: Array = [p]
	for b: Array in boxes:
		var N: Array = []
		for s: Array in L:
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for q: Vector3 in s:
				lo = lo.min(q)
				hi = hi.max(q)
			if apart(lo, hi, b):
				N.append(s)
				continue
			var rest: Array = s
			for h: Array in PL:
				var r := cutp(rest, h[0], b[h[1]] * h[2])
				if r[1].size() > 2 and area(r[1]) > 0.001: N.append(r[1])
				rest = r[0]
				if rest.size() < 3: break
		L = N
	return L

static func area(p: Array) -> float:
	var a := Vector3.ZERO
	for i in range(1, p.size() - 1): a += (p[i] - p[0]).cross(p[i + 1] - p[0])
	return a.length() * 0.5

static func inner(q: Array, t: float) -> Array: return [q[0] - t, q[1] - t, q[2] - t, q[3], q[4], q[5] + t, q[6] - t]

static func _structure(S, T) -> void:
	for i in range(2, F.HULL.size() - 1):      # hull plating, 2 m thick
		var a0 := F.oct(F.HULL[i][0], inner(F.HULL[i][1], 0.3))
		var b0 := F.oct(F.HULL[i + 1][0], inner(F.HULL[i + 1][1], 0.3))
		var a1 := F.oct(F.HULL[i][0], inner(F.HULL[i][1], 1.75))
		var b1 := F.oct(F.HULL[i + 1][0], inner(F.HULL[i + 1][1], 1.75))
		var open: bool = F.HULL[i][0] <= 120.0 and F.HULL[i][0] > -152.0
		for j in 8:
			var k := (j + 1) % 8
			if j == 7 and open: continue
			solid(S, T, hexa([a0[j], b0[j], b0[k], a0[k]], [a1[j], b1[j], b1[k], a1[k]], STL), STL, BELLY)
	var X0 := -118.2
	var X1 := 119.0
	box(S, T, X0, X1, -57.4, 57.4, 14.4, 15.88, DK, true)      # hangar and strip deck
	box(S, T, -152.0, X0, -57.4, -18.0, 14.4, 15.88, DK)
	box(S, T, -152.0, X0, 18.0, 57.4, 14.4, 15.88, DK)
	box(S, T, X0, X1, -60.6, 60.6, -5.0, VLT, FLR, true)
	for s: float in [-1.0, 1.0]:
		box(S, T, X0, X1, s * 24.3, s * 52.4, 32.15, 33.6, WALL)      # hangar roof
		box(S, T, X0, X1, s * 45.62, s * 46.3, 15.9, 32.1, DK, true)      # hangar back wall
		box(S, T, X0, X1, s * 22.2, s * 23.0, VLT, 14.4, DK)      # vault wall
		for k in 3: box(S, T, X0, X1, s * 23.0, s * 60.4, BD[k] - 0.45, BD[k], FLR, true)
		box(S, T, X0, X1, s * 36.0, s * 57.6, GAL - 0.8, GAL, GAR)      # garage gallery
		box(S, T, X0, X1, s * 35.7, s * 36.0, GAL - 0.8, GAL + 1.0, YEL)      # its rail
		for i in 8:
			var x := 120.0 - F.PIT * i
			if i > 0 and i < 8: box(S, T, x - 0.85, x + 0.85, s * 24.4, s * 53.0, 15.9, 32.1, DK)      # frame between hangars
			box(S, T, x - 1.6, x - 0.4, s * 34.4, s * 35.6, GFL, -5.0, STL)      # garage columns
		for i in 8:      # parked door leaves
			var c := F.bx(i)
			var m := 3.2 if i % 2 == 0 else -3.2
			box(S, T, c - 16.6, c + 16.6, s * 24.95, s * (24.8 + 25.6 - s * m - 0.4), 36.65, 38.3, STL)
	box(S, T, -152.0, X1, -48.0, 48.0, GFL - 0.7, GFL, GAR)      # garage floor
	for x: Array in [[119.0, 119.8], [-152.9, -152.1]]:      # end bulkheads, shaped to the hull
		var a := F.oct(x[0], inner(F.sec(x[0]), 1.8))
		var b := F.oct(x[1], inner(F.sec(x[1]), 1.8))
		var P: Array = [[a, WALL], [b, WALL]]
		for j in 8: P.append([[a[j], a[(j + 1) % 8], b[(j + 1) % 8], b[j]], WALL])
		solid(S, T, P, WALL, STRIP if x[0] > 0.0 else false)

## The double vehicle lift behind every hangar: two 10.6 x 9.2 m platforms, garage gallery to hangar, each on its own rails.
static func _lift(S, T, i: int, s: float, kind: String) -> void:
	var c := F.bx(i)
	for x: float in [-11.5, 11.2]: box(S, T, c + x, c + x + 0.3, s * 46.35, s * 56.2, GAL, 24.9, WALL)      # shaft ends
	box(S, T, c - 11.5, c + 11.5, s * 46.3, s * 56.0, 24.9, 25.6, STL)      # head beam
	box(S, T, c - 11.2, c + 11.2, s * 46.35, s * 46.6, -5.0, 15.9, WALL)
	var pt := M.part(S)
	var plan: Array = [[18.1, "tank"], [GAL + 1.0, "jug"]]
	match i:
		1: plan = [[2.5, "tanks"], [18.1, "apc"]]
		2: plan = [[18.1, ""], [6.0, "tanks"]] if kind == "cross" else [[18.1, ""], [GAL + 1.0, "laser"]]
		3: plan = [[GAL + 1.0, "ifv"], [18.1, "tank"]]
		4: plan = [[18.1, "light"], [18.1, "tank"]]
		5: plan = [[GAL + 1.0, ""], [18.1, "tanks"]]
		6: plan = [[18.1, ""], [GAL + 1.0, "mlrs"]]
	if s < 0.0 and i == 2: plan = [[-1.0, "jug"], [18.1, "tanks"]]
	for k in 2:
		var x := c + (-5.7 if k == 0 else 5.7)
		var z: float = plan[k][0]
		var ym := s * (LY0 + LY1) * 0.5
		for e: float in [-1.0, 1.0]:      # rails, one pair each side, and the lifting cables
			for y: float in [LY0 + 1.6, LY1 - 1.6]:
				box(S, T, x + e * 5.42 - 0.12, x + e * 5.42 + 0.12, s * y - 0.22, s * y + 0.22, GAL, 24.9, STL)
				if not gone(Vector3(x, s * y, z)): B.rod(pt, T, Vector3(x + e * 5.1, s * y, z), Vector3(x + e * 5.1, s * y, 24.9), 0.07, F.GP, 4)
		box(S, T, x - 5.25, x + 5.25, s * LY0, s * LY1, z - 0.9, z, STL)
		box(S, T, x - 5.25, x + 5.25, s * LY0, s * (LY0 + 0.35), z, z + 0.05, YEL)
		box(S, T, x - 5.25, x + 5.25, s * (LY1 - 0.35), s * LY1, z, z + 0.05, YEL)
		if s > 0.0: lite(S, T, Vector3(x - 5.0, LY1, z - 0.45), Vector3(x + 5.0, LY1, z - 0.45), 0.35, Vector3(0, 1, 0), F.HAZ)
		if kind == "cross": lite(S, T, Vector3(x + 5.25, s * (LY0 + 0.3), z - 0.45), Vector3(x + 5.25, s * (LY1 - 0.3), z - 0.45), 0.35, Vector3(1, 0, 0), F.HAZ)
		match plan[k][1]:
			"tanks":
				for e: float in [-1.0, 1.0]: veh(S, T, "tank", Vector3(x + e * 2.0, ym, z), -s * PI * 0.5)
			"jug":
				if not gone(Vector3(x, ym, z + 1.0)): J.juggernaut(S, M.sub(T, Vector3(x, ym + s * 0.75, z), -s * PI * 0.5), {"crouch": 1.0, "no_prop": 1.0})
			"tank", "laser", "ifv", "light", "mlrs", "apc": veh(S, T, plan[k][1], Vector3(x, ym, z), -s * PI * 0.5)
		var g := GAL + 0.05
		if z > GAL + 2.0:      # pit marking where the platform lands
			lite(S, T, Vector3(x - 4.8, s * (LY0 + 0.6), g), Vector3(x + 4.8, s * (LY0 + 0.6), g), 0.4, Vector3(0, 0, 1), F.HAZ)
			lite(S, T, Vector3(x - 4.8, s * (LY1 - 0.6), g), Vector3(x + 4.8, s * (LY1 - 0.6), g), 0.4, Vector3(0, 0, 1), F.HAZ)
	for z in 5:
		for x: float in [-11.18, 11.18]: lite(S, T, Vector3(c + x, s * 51.4, -10.0 + z * 7.0), Vector3(c + x, s * 51.4, -7.6 + z * 7.0), 0.4, Vector3(-signf(x), 0, 0), F.BLUE)
	if i == 2 and s > 0.0:      # a tank driving off the lift and in under the waiting Anvil
		veh(S, T, "tank", Vector3(c + 2.6, 42.6, 18.15), -PI * 0.5 - 0.33)

static func _vault(S, T) -> void:      # Blackline vault: four tiers a side, two squads of six to a bay on every tier = 672 robots, two full launches
	for s: float in [-1.0, 1.0]:
		for t in 4:
			var z: float = VLT + 4.6 * t
			if t > 0:
				box(S, T, -118.0, 119.0, s * 18.2, s * 22.2, z - 0.35, z, DK)
				box(S, T, -118.0, 119.0, s * 18.15, s * 18.3, z + 1.0, z + 1.1, STL)
			for i in 7:
				var c := F.bx(i)
				var pt := M.part(S)
				if gone(Vector3(c, s * 20.5, z + 1.0)): continue
				for k in 12:
					var x := c + 14.6 - k * 2.45 - (2.2 if k > 5 else 0.0)
					if gone(Vector3(x, s * 21.0, z)): continue
					F.blk(pt, T, Vector3(x, s * 21.9, z), Vector3(0.75, 0, 0), Vector3(0, 0.25, 0), Vector3(0, 0, 3.2), F.GP, 1.0)
					bot(pt, T, Vector3(x, s * 21.0, z), -s * PI * 0.5)
				lite(S, T, Vector3(c + 15.8, s * 22.1, z + 3.75), Vector3(c - 15.8, s * 22.1, z + 3.75), 0.3, Vector3(0, -s, 0), F.REDL)
		for i in 8:
			for x: float in [120.0 - F.PIT * i - 1.2]: box(S, T, x - 0.35, x + 0.35, s * 18.2, s * 18.9, VLT, 14.4, STL)
	for x: float in [98.0, 30.0, -30.0, -64.0, -98.0]:      # squads formed up on the vault floor
		for a in 6:
			for b in 4:
				if (a * 5 + b * 3 + int(x)) % 17 == 0: continue
				bot(M.part(S), T, Vector3(x + a * 1.9, -4.0 - b * 2.0, VLT), 0.0)
	for x: float in [104.0, 24.0, -46.0, -80.0]:
		for y: float in [-7.0, 7.0]: lite(S, T, Vector3(x + 8, y, 14.35), Vector3(x - 8, y, 14.35), 0.8, Vector3(0, 0, -1), F.REDL)

static func room(S, T, kind: int, x0: float, x1: float, yb: float, yf: float, z: float, h: float) -> void:      # yb back, yf front (open) side
	if gone(Vector3((x0 + x1) * 0.5, lerpf(yb, yf, 0.3), z + 1.0)): return
	var d := signf(yf - yb)
	var pt := M.part(S)
	var w := absf(yf - yb)
	var L := x1 - x0
	lite(S, T, Vector3(x0 + 0.8, yb + d * 0.05, z + h - 0.75), Vector3(x1 - 0.8, yb + d * 0.05, z + h - 0.75), 0.42, Vector3(0, d, 0), F.WARM if kind != 3 else F.BLUE)
	match kind:
		0:      # bunk room: three-high bunks and lockers
			var n := int(L / 2.5)
			for k in n:
				var x := x0 + 1.3 + k * 2.5
				if k == 0:
					for q in 3: bit(pt, T, Vector3(x - 0.6 + q * 0.62, yb + d * 0.4, z), 0.28, 0.32, 2.1, STL)
					continue
				for b in 3:
					bit(pt, T, Vector3(x, yb + d * 0.65, z + 0.35 + b * 1.02), 1.0, 0.48, 0.12, F.BK)
					bit(pt, T, Vector3(x, yb + d * 0.65, z + 0.47 + b * 1.02), 0.95, 0.44, 0.16, BED)
				for e: float in [-1.02, 1.02]: bit(pt, T, Vector3(x + e, yb + d * 0.65, z), 0.05, 0.5, 2.9, STL)
				if w > 5.0 and k % 2 == 0: man(pt, T, Vector3(x + 0.4, yb + d * (2.4 + k % 3), z), d * 1.2)
		1:      # mess hall: tables, benches, soldiers eating
			for k in int(L / 3.2):
				var x := x0 + 1.9 + k * 3.2
				for r in maxi(1, int(w / 3.6)):
					var y := yb + d * (1.9 + r * 3.2)
					bit(pt, T, Vector3(x, y, z + 0.7), 1.15, 0.42, 0.08, STL)
					bit(pt, T, Vector3(x, y, z), 0.12, 0.3, 0.7, F.BK)
					for e: float in [-1.0, 1.0]:
						bit(pt, T, Vector3(x, y + e * 0.85, z), 1.1, 0.17, 0.44, F.BK)
						for m in 3:
							if (k + r + m) % 4 != 0: man(pt, T, Vector3(x - 0.75 + m * 0.75, y + e * 0.85, z), -e * PI * 0.5, true)
		2:      # armoury: weapon racks and benches
			for k in int(L / 1.1):
				var x := x0 + 0.8 + k * 1.1
				bit(pt, T, Vector3(x, yb + d * 0.3, z + 0.3), 0.45, 0.22, 1.9, DK)
				for q in 3: bit(pt, T, Vector3(x - 0.28 + q * 0.28, yb + d * 0.56, z + 0.5), 0.05, 0.05, 1.25, STL)
			bit(pt, T, Vector3((x0 + x1) * 0.5, yb + d * 3.0, z), L * 0.3, 0.5, 0.95, STL)
			for q in 3: man(pt, T, Vector3(lerpf(x0, x1, 0.25 + q * 0.25), yb + d * 4.1, z), -d * PI * 0.5)
		3:      # hospital: beds and a surgery light
			for k in int(L / 2.4):
				var x := x0 + 1.4 + k * 2.4
				bit(pt, T, Vector3(x, yb + d * 1.4, z + 0.45), 0.48, 1.0, 0.25, WALL)
				bit(pt, T, Vector3(x, yb + d * 0.7, z + 0.7), 0.4, 0.22, 0.12, STL)
				bit(pt, T, Vector3(x + 0.85, yb + d * 0.6, z), 0.2, 0.2, 1.5, STL)
			man(pt, T, Vector3((x0 + x1) * 0.5, yb + d * 3.4, z), -d * PI * 0.5)
		4:      # briefing room: rows of seats and a wall map
			M.dpoly(pt, T, [Vector3(x0 + 1.2, yb + d * 0.06, z + 0.9), Vector3(x1 - 1.2, yb + d * 0.06, z + 0.9), Vector3(x1 - 1.2, yb + d * 0.06, z + 2.6), Vector3(x0 + 1.2, yb + d * 0.06, z + 2.6)], Color(0.22, 0.52, 0.78, E), Vector3(0, d, 0))
			for r in maxi(1, int((w - 2.0) / 1.5)):
				for k in int(L / 0.95):
					if (k * 3 + r) % 5 != 0: man(pt, T, Vector3(x0 + 0.8 + k * 0.95, yb + d * (2.6 + r * 1.5), z), -d * PI * 0.5, true)

static func _barracks(S, T) -> void:      # four decks down both sides
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var z: float = BD[k]
			var h: float = (14.4 if k == 0 else BD[k - 1] - 0.45) - z
			for y: float in [36.0]: box(S, T, -118.0, 119.0, s * (y - 0.15), s * (y + 0.15), z, z + h, RM)      # corridor wall
			for i in 7:
				var c := F.bx(i)
				for q in 4:      # inner rooms, wall to wall, on both sides of the corridor wall
					var x0 := c - 16.8 + q * 8.4
					if not (CUT.size() == 1 and i == 2 and q == 3): box(S, T, x0 - 0.1, x0 + 0.1, s * 23.0, s * 45.9, z, z + h, RM)
					var kd: int = [[1, 1, 1, 4], [0, 0, 2, 0], [0, 0, 0, 3], [0, 0, 0, 2]][k][q]
					room(S, T, kd, x0 + 0.1, x0 + 8.3, s * 36.15, s * 45.6, z, h)
					if CUT.size() == 1 and i == 2: room(S, T, [1, 0, 0, 2][k], x0 + 0.1, x0 + 8.3, s * 35.85, s * 23.2, z, h)
				for e: float in [-1.0, 1.0]:      # window rooms between the lift shafts
					var xa := c + (11.5 if e > 0.0 else -16.9)
					var xb := minf(c + (16.9 if e > 0.0 else -11.5), 118.9)
					box(S, T, xa, xb, s * 50.0, s * 50.2, z, z + h, RM)
					room(S, T, [1, 0, 0, 0][k], xa + 0.1, xb - 0.1, s * 50.2, s * 57.0, z, h)
				if i > 0: box(S, T, c + 16.9, c + 17.1, s * 46.3, s * 59.8, z, z + h, RM)

static func _garage(S, T) -> void:
	for x: float in [-60.0]:      # ramp up to the gallery
		solid(S, T, [[[Vector3(x, -35.6, GFL), Vector3(x - 34, -35.6, GFL), Vector3(x - 34, -35.6, GAL)], GAR], [[Vector3(x, -28.6, GFL), Vector3(x - 34, -28.6, GFL), Vector3(x - 34, -28.6, GAL)], GAR],
			[[Vector3(x, -35.6, GFL), Vector3(x, -28.6, GFL), Vector3(x - 34, -28.6, GAL), Vector3(x - 34, -35.6, GAL)], FLR], [[Vector3(x, -35.6, GFL), Vector3(x, -28.6, GFL), Vector3(x - 34, -28.6, GFL), Vector3(x - 34, -35.6, GFL)], GAR],
			[[Vector3(x - 34, -35.6, GFL), Vector3(x - 34, -28.6, GFL), Vector3(x - 34, -28.6, GAL), Vector3(x - 34, -35.6, GAL)], GAR]], GAR)
	var row: Array = ["tank", "tank", "tank", "laser", "laser", "mlrs", "mlrs", "ifv", "ifv", "tank", "tank", "tank"]
	for s: float in [-1.0, 1.0]:
		for k in 38:
			var x := 112.0 - k * 5.2 - 6.0 * int(k / 12.0)
			lite(S, T, Vector3(x + 2.6, s * 7.0, GFL + 0.05), Vector3(x + 2.6, s * 14.5, GFL + 0.05), 0.22, Vector3(0, 0, 1), F.HAZ)
			veh(S, T, row[k % 12], Vector3(x, s * 11.0, GFL), s * PI * 0.5)
		for k in 18:      # walkers behind the tanks
			if s < 0.0 and k > 14: continue
			veh(S, T, ["jug", "light", "mech", "light"][k % 4], Vector3(110.0 - k * 11.6, s * 24.0, GFL), s * PI * 0.5)
		for k in 9:      # under the gallery
			veh(S, T, ["ifv", "tank", "tank", "laser"][k % 4], Vector3(114.0 - k * 7.4, s * 42.4, GFL), s * PI * 0.5)
		for i in 7:      # waiting for the lifts
			for e: float in [-8.0, -3.0, 3.4, 8.2]: veh(S, T, "tank" if (i + int(e)) % 3 else "ifv", Vector3(F.bx(i) + e, s * 41.0, GAL), s * PI * 0.5)
	for x: float in [8.0, -36.0, -80.0]: veh(S, T, "mastodon", Vector3(x, -4.4, GFL), 0.0)
	veh(S, T, "apc", Vector3(-78.0, -31.8, -16.0 + 0.6), PI)
	for i in 7:
		var c := F.bx(i)
		for y: float in [-28.0, -10.0, 10.0, 28.0]: lite(S, T, Vector3(c + 11, y, -5.05), Vector3(c - 11, y, -5.05), 0.9, Vector3(0, 0, -1), F.WARM)
		for s: float in [-1.0, 1.0]: lite(S, T, Vector3(c + 14, s * 49.3, GFL + 4.6), Vector3(c - 14, s * 49.3, GFL + 4.6), 0.5, Vector3(0, -s, 0), F.WARM)
		for k in 3: man(M.part(S), T, Vector3(c + 9.0 - k * 7.0, -5.0 + k, GFL), k * 1.4)

static func _anv(S, T, c: Vector3, cargo: String, plume: bool) -> void:
	if gone(c + Vector3(0, -0.1, 0)): return
	var f0: int = S.size()
	A.anvil(S, T, {"cargo": cargo, "plume": 1.0} if plume else {"cargo": cargo, "legs": 1.0, "zs": 5.95, "tz": 0.0})
	K.move(S, f0, Transform3D(Basis.IDENTITY, c))

static func _bellydeck(S, T) -> void:      # launch deck in the belly: craft hang ready, the doors open straight down
	_anv(S, T, Vector3(4.0, -0.2, -49.0), "tank", true)
	_anv(S, T, Vector3(34.0, -10.5, -34.5), "", true)
	for x: float in [-34.0, -62.0, -90.0]: _anv(S, T, Vector3(x, -11.0, -33.7), "tank" if x > -70.0 else "mech", false)
	for x: float in [98.0]: _anv(S, T, Vector3(x, 10.0, -33.7), "", false)
	for s: float in [-1.0, 1.0]:
		box(S, T, -118.0, 119.0, s * 7.0, s * 7.8, -21.6, GFL - 0.7, STL)      # overhead crane rails
		for i in 7: lite(S, T, Vector3(F.bx(i) + 12, s * 16.0, GFL - 0.75), Vector3(F.bx(i) - 12, s * 16.0, GFL - 0.75), 0.9, Vector3(0, 0, -1), F.WARM)
	for k in 8: lite(S, T, Vector3(-20.0 - k * 12.0, -21.0, -33.72), Vector3(-27.0 - k * 12.0, -21.0, -33.72), 0.6, Vector3(0, 0, 1), F.HAZ)
	for k in 6: man(M.part(S), T, Vector3(-18.0 - k * 17.0, -4.0 - k % 3, -33.78), k * 1.1)

static func _heavy(S, T) -> void:      # the big lift under the heavy pad
	box(S, T, -151.5, -150.6, -18.0, 18.0, GFL, 14.4, WALL)
	box(S, T, -119.4, -118.4, -18.0, 18.0, -5.0, 14.4, WALL)
	for s: float in [-1.0, 1.0]: box(S, T, -150.6, -119.4, s * 17.2, s * 18.0, -5.0 if s < 0.0 else GFL, 14.4, WALL)
	for x: float in [-146.0, -124.0]:
		for y: float in [-13.0, 13.0]:
			if gone(Vector3(x, y, 0)): continue
			var pt := M.part(S)
			for q: Array in [[GFL, -8.0, 1.5], [-8.0, 4.0, 1.15], [4.0, 16.3, 0.8]]: K.ring(pt, T, Vector3(x, y, 0), Vector3(0, 0, 1), q[2], q[0], q[2], q[1], STL, false, 14)
	for z in 4: lite(S, T, Vector3(-122.0, -17.15, -14.0 + z * 8.0), Vector3(-148.0, -17.15, -14.0 + z * 8.0), 0.6, Vector3(0, 1, 0), F.WARM)
	veh(S, T, "mech", Vector3(-134.5, -7.0, GFL), 0.0)

static func _engine(S, T) -> void:      # reactor hall ahead of the drives
	box(S, T, -189.6, -153.0, -49.0, 49.0, -20.7, -20.0, FLR)
	box(S, T, -189.6, -153.0, -50.0, 50.0, 25.0, 25.7, FLR)
	box(S, T, -190.0, -189.4, -46.0, 46.0, -24.0, 25.0, WALL)
	for y: float in [-13.0, 13.0]:
		if gone(Vector3(-170, y, 0)): continue
		var pt := M.part(S)
		var o := Vector3(-170, y, 0)
		var Z := Vector3(0, 0, 1)
		for q: Array in [[9.0, -20.0, 9.0, -17.0, F.BK], [7.0, -17.0, 8.6, -13.0, STL], [8.6, -13.0, 8.6, 14.0, F.N1], [8.6, 14.0, 5.0, 19.0, STL], [5.0, 19.0, 5.0, 25.0, F.BK]]: K.ring(pt, T, o, Z, q[0], q[1], q[2], q[3], q[4], false, 24)
		for z: float in [-9.0, -2.0, 5.0, 12.0]:
			K.ring(pt, T, o, Z, 9.3, z - 1.0, 9.3, z + 1.0, F.BK, false, 24)
			for k in 24:
				var a := TAU * (k + 0.5) / 24.0
				var n := Vector3(cos(a), sin(a), 0)
				F.bar(pt, T, o + n * 8.9 + Vector3(0, 0, z + 1.9), o + n * 8.9 + Vector3(0, 0, z + 4.4), 1.2, n, F.BLUE)
	for k in 4: man(M.part(S), T, Vector3(-158.0 - k * 1.4, -4.0 - k * 1.2, -20.0), 2.6)

static func shell(S, T, lo: Array, hi: Array, t: float, skip: Array = []) -> void:      # wall of one level of a column or bridge
	var a := F.lev(lo)
	var b := F.lev(hi)
	var q := lo.duplicate()
	var r := hi.duplicate()
	for v: Array in [q, r]:
		v[1] -= t
		v[2] += t
		for k in [3, 4, 5]: v[k] -= t
	var c := F.lev(q)
	var d := F.lev(r)
	for j in 6:
		if j in skip: continue
		var k := (j + 1) % 6
		solid(S, T, hexa([a[j].lerp(c[j], 0.25), a[k].lerp(c[k], 0.25), b[k].lerp(d[k], 0.25), b[j].lerp(d[j], 0.25)], [c[j], c[k], d[k], d[j]], WALL), WALL)

static func desk(S, T, x: float, y0: float, y1: float, z: float) -> void:      # row of consoles facing the bow
	var pt := M.part(S)
	var n := int((y1 - y0) / 1.7)
	for k in n:
		var y := y0 + 0.85 + k * 1.7
		bit(pt, T, Vector3(x, y, z), 0.4, 0.75, 0.95, DK)
		if not gone(Vector3(x, y, z)): M.dpoly(pt, T, [Vector3(x - 0.42, y - 0.6, z + 0.95), Vector3(x - 0.42, y + 0.6, z + 0.95), Vector3(x + 0.1, y + 0.6, z + 1.5), Vector3(x + 0.1, y - 0.6, z + 1.5)], F.BLUE, Vector3(-0.7, 0, 0.7))
		man(pt, T, Vector3(x - 1.2, y, z), 0.0, true)

static func _command(S, T) -> void:
	var secs: Array = [[-153.9, 21.0, 24.0, 41.0], [-158.0, 20.0, 24.5, 45.0], [-172.0, 18.0, 23.0, 45.0], [-187.0, 12.0, 19.0, 34.0]]      # launch control, at the foot of the Gate
	for i in 3:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		solid(S, T, hexa([Vector3(a[0], -a[1], a[3] - 0.2), Vector3(b[0], -b[1], b[3] - 0.2), Vector3(b[0], b[1], b[3] - 0.2), Vector3(a[0], a[1], a[3] - 0.2)], [Vector3(a[0], -a[1], a[3] - 1.0), Vector3(b[0], -b[1], b[3] - 1.0), Vector3(b[0], b[1], b[3] - 1.0), Vector3(a[0], a[1], a[3] - 1.0)], WALL), WALL)
		solid(S, T, hexa([Vector3(a[0], -a[2] + 0.3, 27), Vector3(b[0], -b[2] + 0.3, 27), Vector3(b[0], -b[1] + 0.3, b[3]), Vector3(a[0], -a[1] + 0.3, a[3])], [Vector3(a[0], -a[2] + 1.1, 27), Vector3(b[0], -b[2] + 1.1, 27), Vector3(b[0], -b[1] + 1.1, b[3]), Vector3(a[0], -a[1] + 1.1, a[3])], WALL), WALL)
	box(S, T, -154.5, -153.7, -20.5, 20.5, 26.0, 38.4, WALL)
	box(S, T, -186.0, -154.0, -21.5, 21.5, 35.6, 36.2, FLR)
	box(S, T, -178.0, -177.6, -17.0, 17.0, 36.2, 41.0, WALL)
	desk(S, T, -156.4, -17.0, -0.4, 36.2)
	desk(S, T, -161.5, -15.0, -0.4, 36.2)
	lite(S, T, Vector3(-158, -10, 43.9), Vector3(-171, -10, 43.9), 0.7, Vector3(0, 0, -1), F.WARM)
	M.dpoly(M.part(S), T, [Vector3(-177.5, -14, 37.6), Vector3(-177.5, -3, 37.6), Vector3(-177.5, -3, 40.2), Vector3(-177.5, -14, 40.2)], Color(0.22, 0.52, 0.78, E), Vector3(1, 0, 0))
	var hd: Array = [[70.0, -163.0, -188.0, 16.0, 17.0, 15.0, 0.0], [75.0, -157.0, -191.0, 13.0, 20.0, 17.0, 0.0], [82.0, -156.0, -191.0, 12.5, 20.0, 17.0, 0.0], [87.0, -164.0, -188.0, 10.0, 15.0, 13.0, 0.0]]      # the bridge
	for i in 3: shell(S, T, hd[i], hd[i + 1], 1.1)
	box(S, T, -187.6, -164.0, -14.6, 14.6, 70.3, 71.0, STL)
	box(S, T, -190.0, -158.4, -16.4, 16.4, 74.4, 75.2, FLR)
	box(S, T, -187.4, -164.8, -12.4, 12.4, 85.9, 86.7, STL)
	box(S, T, -178.0, -168.0, -5.0, 5.0, 75.2, 76.0, DK)      # captain's platform
	desk(S, T, -160.4, -11.0, -0.4, 75.2)
	desk(S, T, -165.0, -12.0, -0.4, 75.2)
	var pt := M.part(S)
	bit(pt, T, Vector3(-172, -1.2, 76.0), 0.5, 0.5, 0.6, F.BK)
	man(pt, T, Vector3(-170.6, -1.2, 76.0), 0.0)
	man(pt, T, Vector3(-173.0, -3.4, 76.0), 0.3)
	M.dpoly(pt, T, [Vector3(-188.9, -11, 76.8), Vector3(-188.9, -1.5, 76.8), Vector3(-188.9, -1.5, 80.6), Vector3(-188.9, -11, 80.6)], Color(0.22, 0.52, 0.78, E), Vector3(1, 0, 0))
	lite(S, T, Vector3(-162, -7, 85.0), Vector3(-184, -7, 85.0), 0.7, Vector3(0, 0, -1), F.WARM)
