extends RefCounted
## War frigate "Frontline" (working name), Human A SPACE ship. Metres; x forward, y RIGHT, z up, origin at the middle of the hull. 480 m long, 130 m wide.
## A spacecraft, not a sea ship: no keel, waterline or tower; the underside is armoured and armed like the top.
## build(S, T, {door, slide, lift, plume, ships, belly}): door 0..1 (ripples stern to bow), slide 0..1 hangar floors out,
##   launch = seconds-like 0..1 of the lift-off wave, ships false = no craft, fine = detail of the dropships
const M = preload("res://tools/art/g7_cn_mesh.gd")
const K = preload("../blackline_study/veh_kit.gd")
const B = preload("../blackline_study/blackline_model.gd")
const D = preload("../blackline_study/dropship2.gd")
const R = preload("../blackline_study/rig.gd")
const E := 0.985      # alpha that marks a lamp: the renderer leaves it out of the shadows and lets it glow
const TOP := 36.0
const DECK := 16.0    # floor of the launch strip
const X0 := 120.0     # bow end of the strip
const PIT := 34.0     # one launch spot
const HW := 24.0      # half width of the strip
const LX0 := 0.4      # lift doorways: from LX0 to LX1 either side of the hangar's middle, LZ0 to LZ1 high
const LX1 := 11.0
const LZ0 := 18.0
const LZ1 := 24.6
static var rng := RandomNumberGenerator.new()
static var N0 := B.ramp([[20, 23, 28], [44, 49, 57], [74, 81, 92], [108, 117, 130], [142, 152, 165], [196, 204, 214]])   # navy grey armour
static var N1 := B.ramp([[18, 21, 26], [40, 45, 53], [67, 74, 85], [99, 108, 121], [131, 141, 154], [184, 193, 204]])
static var N2 := B.ramp([[23, 26, 31], [49, 54, 62], [82, 89, 100], [118, 127, 140], [153, 162, 175], [206, 213, 222]])
static var SHL := B.ramp([[62, 65, 69], [92, 96, 101], [122, 127, 133], [146, 151, 157], [166, 171, 177], [200, 204, 209]])      # pale lining
static var BK := B.ramp([[11, 12, 15], [23, 25, 30], [38, 41, 48], [57, 61, 70], [80, 86, 96], [126, 133, 145]])          # black plate
static var GP := B.ramp([[6, 7, 9], [12, 13, 16], [20, 22, 26], [30, 33, 38], [42, 46, 52], [66, 71, 79]])                 # gaps, machinery
static var MT := B.ramp([[30, 32, 36], [58, 61, 67], [92, 96, 103], [130, 134, 141], [168, 172, 179], [220, 223, 228]])     # bare metal
static var RD := B.ramp([[24, 20, 20], [48, 40, 38], [76, 64, 60], [104, 90, 84], [132, 116, 108], [176, 160, 150]])        # radiator
static var TK := B.ramp([[40, 38, 34], [78, 74, 66], [118, 112, 101], [156, 149, 136], [190, 183, 169], [228, 222, 210]])   # tanks
const BLUE := Color(0.62, 0.86, 1.0, E)
const WARM := Color(1.0, 0.84, 0.56, E)
const REDL := Color(1.0, 0.17, 0.11, E)
const HAZ := Color(0.80, 0.60, 0.16, 1.0)
const WHT := Color(0.86, 0.88, 0.90, 1.0)

static func rr(a: float, b: float) -> float: return rng.randf_range(a, b)

# ------------------------------------------------------------ skin
## Bilinear patch p00 (u0 v0) p10 p11 p01 cut into irregular armour plates over a dark base. n = outward side.
static func skin(pt, T, q: Array, ref: Vector3, big := 17.0, small := 6.0, o := {}) -> void:
	var n: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	if n.length() < 0.5: return
	if n.dot(c - ref) < 0.0: n = -n
	K.fc(pt, T, q.map(func(w): return w - n * float(o.get("sink", 0.9))), ref, o.get("base", GP), {"edge": false})
	var lu: float = ((q[1] - q[0]).length() + (q[2] - q[3]).length()) * 0.5
	var lv: float = ((q[3] - q[0]).length() + (q[2] - q[1]).length()) * 0.5
	_split(pt, T, q, n, 0.0, 1.0, 0.0, 1.0, lu, lv, big, small, o)

static func bl(q: Array, u: float, v: float) -> Vector3:
	return (q[0] as Vector3).lerp(q[1], u).lerp((q[3] as Vector3).lerp(q[2], u), v)

static func _split(pt, T, q: Array, n: Vector3, u0: float, u1: float, v0: float, v1: float, lu: float, lv: float, big: float, small: float, o: Dictionary) -> void:
	var a := (u1 - u0) * lu
	var b := (v1 - v0) * lv
	var lim := big * rr(0.55, 1.0)
	if maxf(a, b) > lim and maxf(a, b) > small * 2.0:
		var f := rr(0.36, 0.64)
		if a * rr(0.75, 1.2) > b:
			var m := lerpf(u0, u1, f)
			_split(pt, T, q, n, u0, m, v0, v1, lu, lv, big, small, o)
			_split(pt, T, q, n, m, u1, v0, v1, lu, lv, big, small, o)
		else:
			var m := lerpf(v0, v1, f)
			_split(pt, T, q, n, u0, u1, v0, m, lu, lv, big, small, o)
			_split(pt, T, q, n, u0, u1, m, v1, lu, lv, big, small, o)
		return
	var g := 0.22
	var gu := minf(g / maxf(lu, 1.0), (u1 - u0) * 0.2)
	var gv := minf(g / maxf(lv, 1.0), (v1 - v0) * 0.2)
	var p: Array = [bl(q, u0 + gu, v0 + gv), bl(q, u1 - gu, v0 + gv), bl(q, u1 - gu, v1 - gv), bl(q, u0 + gu, v1 - gv)]
	var h := rr(0.25, 0.7)
	p = p.map(func(w): return w + n * h)
	var c: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25
	var pal: Array = o.get("pal", [N0, N0, N0, N1, N1, N2])
	K.fc(pt, T, p, c - n, pal[rng.randi() % pal.size()])
	var U: Vector3 = (p[1] - p[0])
	var V: Vector3 = (p[3] - p[0])
	if U.length() < 2.5 or V.length() < 2.5: return
	var uu := U.normalized()
	var vv := V.normalized()
	var x := rng.randf()
	var den: float = o.get("den", 1.0)
	if x < 0.10 * den and minf(U.length(), V.length()) > 4.0:      # louvred vent
		var hu := uu * minf(U.length() * 0.32, 4.5)
		var hv := vv * minf(V.length() * 0.30, 3.0)
		M.dpoly(pt, T, [c - hu - hv + n * 0.05, c + hu - hv + n * 0.05, c + hu + hv + n * 0.05, c - hu + hv + n * 0.05], Color8(14, 16, 19), n)
		for i in 4:
			var w := hv * (-0.75 + 0.5 * i)
			M.dpoly(pt, T, [c + w - hu * 0.94 + n * 0.1, c + w + hu * 0.94 + n * 0.1, c + w + hu * 0.94 + hv * 0.2 + n * 0.1, c + w - hu * 0.94 + hv * 0.2 + n * 0.1], Color8(70, 77, 88), n)
	elif x < 0.24 * den:      # equipment boxes
		for i in rng.randi_range(1, 3):
			var o2 := c + U * rr(-0.28, 0.28) + V * rr(-0.28, 0.28)
			blk(pt, T, o2, uu * rr(0.6, minf(2.6, U.length() * 0.2)), vv * rr(0.5, minf(1.8, V.length() * 0.2)), n * rr(0.5, 1.5), [N2, N1, BK, MT][rng.randi() % 4])
	elif x < 0.40 * den:      # second skin
		var k := rr(0.52, 0.8)
		var t: Array = p.map(func(w): return c + (w - c) * k + n * 0.35)
		slab(pt, T, t, n * -0.35, pal[rng.randi() % pal.size()])
	elif x < 0.62 * den:      # panel line, handling marks
		M.dline(pt, T, p[0] + U * 0.5 + n * 0.03, p[3] + U * 0.5 + n * 0.03, Color(0.10, 0.12, 0.15, 0.9), n)
		if rng.randf() < 0.4:
			M.dline(pt, T, p[0] + V * 0.5 + n * 0.03, p[1] + V * 0.5 + n * 0.03, Color(0.10, 0.12, 0.15, 0.9), n)
	if rng.randf() < 0.05 * den:
		lamp(pt, T, p[0] + uu * 0.9 + vv * 0.9, n, 0.42, [WARM, BLUE, BLUE][rng.randi() % 3])

static func slab(pt, T, top: Array, down: Vector3, rp: Array, o := {}) -> void:
	var c := Vector3.ZERO
	for p in top: c += p
	c = c / top.size() + down * 0.5
	K.fc(pt, T, top, c, rp, o)
	for i in top.size():
		var k := (i + 1) % top.size()
		K.fc(pt, T, [top[i], top[k], top[k] + down, top[i] + down], c, rp, o)

static func blk(pt, T, c: Vector3, hu: Vector3, hv: Vector3, up: Vector3, rp: Array, bev := 0.82) -> void:      # small box standing on c, top slightly smaller
	var t: Array = [c - hu * bev - hv * bev + up, c + hu * bev - hv * bev + up, c + hu * bev + hv * bev + up, c - hu * bev + hv * bev + up]
	var b: Array = [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv]
	var m := c + up * 0.4
	K.fc(pt, T, t, m, rp)
	for i in 4: K.fc(pt, T, [b[i], b[(i + 1) % 4], t[(i + 1) % 4], t[i]], m, rp)

static func lamp(pt, T, c: Vector3, n: Vector3, r: float, col: Color) -> void:
	var u := n.cross(Vector3(0.31, 0.2, 0.93)).normalized() * r
	var v := n.cross(u).normalized() * r
	M.dpoly(pt, T, [c - u + n * 0.12, c - v + n * 0.12, c + u + n * 0.12, c + v + n * 0.12], col, n)

static func bar(pt, T, a: Vector3, b: Vector3, w: float, n: Vector3, col: Color) -> void:
	var v := (b - a).cross(n).normalized() * w * 0.5
	M.dpoly(pt, T, [a - v + n * 0.14, b - v + n * 0.14, b + v + n * 0.14, a + v + n * 0.14], col, n)

static func oct(x: float, s: Array) -> Array:      # s = [Wt, Ww, top, z2, z1, bot, Wb]
	return [Vector3(x, s[0], s[2]), Vector3(x, s[1], s[3]), Vector3(x, s[1], s[4]), Vector3(x, s[6], s[5]), Vector3(x, -s[6], s[5]), Vector3(x, -s[1], s[4]), Vector3(x, -s[1], s[3]), Vector3(x, -s[0], s[2])]

const HULL := [
	[186.0, [17.0, 30.0, 18.0, 6.0, -5.0, -17.0, 14.0]],
	[150.0, [32.0, 47.0, 27.0, 8.0, -6.0, -26.0, 24.0]],
	[124.0, [54.3, 64.9, 36.0, 10.0, -8.0, -34.6, 33.0]],
	[120.0, [54.7, 65.3, 36.0, 10.0, -8.0, -35.0, 33.6]],
	[-20.0, [54.6, 65.4, 36.0, 10.0, -8.0, -36.0, 35.0]],
	[-152.0, [54.0, 65.0, 36.0, 10.0, -8.0, -36.0, 35.0]],
	[-172.0, [50.0, 60.0, 35.0, 10.0, -8.0, -34.0, 32.0]],
	[-190.0, [38.0, 47.0, 27.0, 8.0, -7.0, -26.0, 24.0]]]

static func sec(x: float) -> Array:
	for i in HULL.size() - 1:
		if x <= HULL[i][0] and x >= HULL[i + 1][0]:
			var f: float = (HULL[i][0] - x) / (HULL[i][0] - HULL[i + 1][0])
			var o: Array = []
			for j in 7: o.append(lerpf(HULL[i][1][j], HULL[i + 1][1][j], f))
			return o
	return HULL[-1][1]

static func build(S: Array, T: Dictionary, st: Dictionary) -> void:
	rng.seed = 7341
	if String(st.get("tower", "")) == "": st["tower"] = "b"      # the Gate: owner's choice 2026-12-23
	_hull(S, T)
	_prongs(S, T)
	_strip(S, T, st)
	_ribs(S, T)
	_command(S, T, st)
	_stern(S, T, st)
	_fins(S, T, st.get("cut", []).size() > 0)
	_guns(S, T)
	_belly(S, T, st)
	_marks(S, T)
	_tower(S, T, String(st.get("tower", "")), st)
	if st.get("ships", true): _craft(S, T, st)

static func _hull(S, T) -> void:
	for i in HULL.size() - 1:
		var a := oct(HULL[i][0], HULL[i][1])
		var b := oct(HULL[i + 1][0], HULL[i + 1][1])
		var ref := Vector3((HULL[i][0] + HULL[i + 1][0]) * 0.5, 0, 0)
		var open: bool = HULL[i][0] <= 120.0 and HULL[i][0] > -152.0
		for j in 8:
			var k := (j + 1) % 8
			var pt := M.part(S)
			var o := {}
			if j in [1, 5]: o = {"pal": [BK, BK, N1, BK], "base": GP}      # dark armour belt
			if j == 7 and open:
				for s: float in [-1.0, 1.0]:
					var y0 := s * (HW + 0.5)
					skin(pt, T, [Vector3(a[0].x, y0, TOP), Vector3(b[0].x, y0, TOP), Vector3(b[0].x, s * absf(b[0].y), TOP), Vector3(a[0].x, s * absf(a[0].y), TOP)], ref, 22.0, 7.0, {"den": 0.25, "pal": [BK, BK, N1]})
				continue
			skin(pt, T, [a[j], b[j], b[k], a[k]], ref, 27.0, 7.0, o)
	var pt := M.part(S)      # closing faces
	var e := oct(-190.0, HULL[-1][1])
	M.face(pt, T, e, Vector3.ZERO, BK)
	var f := oct(186.0, HULL[0][1])
	M.face(pt, T, f, Vector3.ZERO, GP)
	for s: float in [-1.0, 1.0]:      # window rows in the belt: barracks decks
		for r in 3:
			var x := 112.0
			while x > -148.0:
				var inbay := fposmod(X0 - x, PIT)
				if inbay > 4.5 and inbay < 29.5 and rng.randf() < 0.80:
					var c := sec(x)
					var z: float = 5.5 - r * 4.2
					bar(pt, T, Vector3(x, s * (c[1] + 0.75), z), Vector3(x - 1.5, s * (c[1] + 0.75), z), 0.75, Vector3(0, s, 0), WARM if rng.randf() < 0.85 else BLUE)
				x -= 2.9

## Twin bow: two armoured prongs either side of an open sensor and docking throat.
static func _prongs(S, T) -> void:
	for s: float in [-1.0, 1.0]:
		var sx: Array = [[190.0, 22.0, 12.5, 15.5, -15.0], [214.0, 21.0, 11.0, 12.5, -12.0], [236.0, 19.0, 7.0, 7.5, -7.5], [240.0, 18.6, 4.5, 4.5, -4.5]]
		for i in 3:
			var A := _pr(sx[i], s)
			var C := _pr(sx[i + 1], s)
			var ref := Vector3((sx[i][0] + sx[i + 1][0]) * 0.5, s * (sx[i][1] + sx[i + 1][1]) * 0.5, 0)
			for j in 8:
				skin(M.part(S), T, [A[j], C[j], C[(j + 1) % 8], A[(j + 1) % 8]], ref, 19.0, 5.0, {"pal": [N0, N0, N1, N2] if not j in [1, 5] else [BK, BK, N1]})
		var pt := M.part(S)
		M.face(pt, T, _pr(sx[3], s), Vector3(200, s * 20, 0), BK)
		M.face(pt, T, _pr([188.0, 22.0, 13.5, 16.8, -16.2], s), Vector3(210, s * 20, 0), BK)
		for z: float in [-6.0, 0.0, 6.0]:      # thruster quads on the outside
			K.ring(pt, T, Vector3(222.0, s * 29.2, z * 0.7), Vector3(0, s, 0), 1.3, 0.0, 1.7, 1.6, MT, false, 10)
			lamp(pt, T, Vector3(222.0, s * 29.0, z * 0.7), Vector3(0, s, 0), 0.8, Color(0.10, 0.12, 0.15, 1.0))
		bar(pt, T, Vector3(236, s * 13.0, 0), Vector3(196, s * 10.2, 0), 1.0, Vector3(0, -s, 0), BLUE)
	var p2 := M.part(S)      # throat: ring lights and the round docking door
	for r: Array in [[8.6, 7.2, MT], [6.2, 5.0, BK]]:
		K.ring(p2, T, Vector3(187.0, 0, 0), Vector3(1, 0, 0), r[0], 0.0, r[1], 2.4, r[2], false, 24)
	B.disc(p2, T, Vector3(188.8, 0, 0), Vector3(1, 0, 0), 5.0, Color8(20, 23, 28), 20)
	for i in 12:
		var a := TAU * i / 12.0
		lamp(p2, T, Vector3(189.6, 7.9 * cos(a), 7.9 * sin(a)), Vector3(1, 0, 0), 0.55, BLUE)

static func _pr(q: Array, s: float) -> Array:
	var w: float = q[2]
	return [Vector3(q[0], s * (q[1] + w * 0.45), q[3]), Vector3(q[0], s * (q[1] + w), q[3] * 0.35), Vector3(q[0], s * (q[1] + w), q[4] * 0.35), Vector3(q[0], s * (q[1] + w * 0.45), q[4]),
		Vector3(q[0], s * (q[1] - w * 0.45), q[4]), Vector3(q[0], s * (q[1] - w * 0.9), q[4] * 0.35), Vector3(q[0], s * (q[1] - w * 0.9), q[3] * 0.35), Vector3(q[0], s * (q[1] - w * 0.45), q[3])]

# ------------------------------------------------------------ launch strip
static func bx(i: int) -> float: return X0 - PIT * (i + 0.5)
static func bsl(st: Dictionary, i: int) -> float: return st.slides[i] if st.has("slides") else st.get("slide", 0.0)
static func gone(st: Dictionary, p: Vector3) -> bool:      # is this point in the part a cutaway takes off?
	for b: Array in st.get("cut", []):
		if p.x > b[0] and p.x < b[1] and p.y > b[2] and p.y < b[3] and p.z > b[4] and p.z < b[5]: return true
	return false
static func dopen(st: Dictionary, i: int) -> float:      # ripple: stern first
	var d: float = st.get("door", 0.0)
	return smoothstep(0.0, 1.0, clampf(d * 2.2 - (7 - i) * 0.17, 0.0, 1.0))

static func _strip(S, T, st: Dictionary) -> void:
	var sl: float = st.get("slide", 0.0)
	var up := Vector3(0, 0, 1)
	var fl := M.part(S)
	skin(fl, T, [Vector3(X0, -HW, DECK), Vector3(-152, -HW, DECK), Vector3(-152, HW, DECK), Vector3(X0, HW, DECK)], Vector3(0, 0, 0), 11.0, 4.0, {"pal": [BK, BK, GP], "den": 0.0})
	for x: Array in [[X0, -1.0], [-152.0, 1.0]]:      # end walls
		var aft: bool = x[0] < 0.0      # the aft wall has launch control's tall windows in it
		for w: Array in ([[-HW, HW, DECK, 20.6], [-HW, HW, 35.0, TOP], [-HW, -17.9, 20.6, 35.0], [17.9, HW, 20.6, 35.0]] if aft else [[-HW, HW, DECK, TOP]]):
			skin(M.part(S), T, [Vector3(x[0], w[0], w[2]), Vector3(x[0], w[1], w[2]), Vector3(x[0], w[1], w[3]), Vector3(x[0], w[0], w[3])], Vector3(x[0] - x[1] * 5.0, 0, 26), 9.0, 3.0, {"pal": [BK, N1]})
		var pe := M.part(S)
		if aft: K.fc(pe, T, [Vector3(-152, -17.9, 20.6), Vector3(-152, 17.9, 20.6), Vector3(-152, 17.9, 28.5), Vector3(-152, -17.9, 28.5)], Vector3(-160, 0, 26), BK)      # flat, so the shutters can slide
		if aft and not st.has("ctrl"):      # lit panes and the armoured shutters waiting below them; control.gd draws the real room
			for k in 8:
				var y := -15.4 + k * 4.4
				M.dpoly(pe, T, [Vector3(-151.98, y - 2.05, 28.6), Vector3(-151.98, y + 2.05, 28.6), Vector3(-151.98, y + 2.05, 34.9), Vector3(-151.98, y - 2.05, 34.9)], Color(0.30, 0.46, 0.58, E), Vector3(1, 0, 0))
				blk(pe, T, Vector3(-151.7, y, 21.0), Vector3(0.2, 0, 0), Vector3(0, 2.0, 0), up * 6.9, N1, 1.0)
				bar(pe, T, Vector3(-151.45, y - 1.9, 27.5), Vector3(-151.45, y + 1.9, 27.5), 0.35, Vector3(1, 0, 0), HAZ)
		for z: float in ([18.6] if aft else [21.0, 27.0, 33.0]): bar(pe, T, Vector3(x[0] + x[1] * 0.6, -19, z), Vector3(x[0] + x[1] * 0.6, 19, z), 0.7, Vector3(x[1], 0, 0), WARM)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(0, -s, 0)
		for i in 8:
			var c := bx(i)
			var pt := M.part(S)
			var ya := s * HW
			var yb := s * 45.5
			if i == 7:      # heavy pad: solid walls with loading galleries
				skin(pt, T, [Vector3(c + 17, ya, DECK), Vector3(c - 17, ya, DECK), Vector3(c - 17, ya, TOP), Vector3(c + 17, ya, TOP)], Vector3(c, s * 50, 26), 8.0, 3.0, {"pal": [BK, N1]})
				for z: float in [22.0, 29.0]: bar(pt, T, Vector3(c + 14, ya - s * 0.9, z), Vector3(c - 14, ya - s * 0.9, z), 0.8, side, WARM)
				continue
			var h := 16.1      # half width of the opening: a 30 m dropship plus a metre each end
			var in_ := Vector3(c, s * 35, 24)
			var walls: Array = []      # back wall, open where the double vehicle lift comes up (owner 2026-12-23: every hangar has its own)
			for q: Array in [[LX1, h, DECK, 32.0], [-h, -LX1, DECK, 32.0], [-LX0, LX0, LZ0, LZ1], [-LX1, LX1, DECK, LZ0], [-LX1, LX1, LZ1, 32.0]]:
				walls.append([Vector3(c + q[1], yb, q[2]), Vector3(c + q[0], yb, q[2]), Vector3(c + q[0], yb, q[3]), Vector3(c + q[1], yb, q[3]), Vector3(c, s * 60, 24)])
			var real: bool = [i, s] in st.get("nohang", [])      # a film puts the detailed hangar here
			for w: Array in [] if real else walls + [
					[Vector3(c - h, ya, DECK), Vector3(c - h, yb, DECK), Vector3(c - h, yb, 32), Vector3(c - h, ya, 32), Vector3(c - 40, s * 35, 24)],
					[Vector3(c + h, ya, DECK), Vector3(c + h, yb, DECK), Vector3(c + h, yb, 32), Vector3(c + h, ya, 32), Vector3(c + 40, s * 35, 24)]]:
				skin(pt, T, [w[0], w[1], w[2], w[3]], w[4], 7.0, 2.5, {"pal": [BK, GP], "den": 0.0 if st.has("film") else 1.4})      # flat where the noses slide past
			if real: continue
			skin(pt, T, [Vector3(c + h, ya, DECK + 0.05), Vector3(c - h, ya, DECK + 0.05), Vector3(c - h, yb, DECK + 0.05), Vector3(c + h, yb, DECK + 0.05)], Vector3(c, s * 35, 0), 9.0, 3.0, {"pal": [GP, BK], "den": 0.0, "sink": 0.02})
			K.fc(pt, T, [Vector3(c + h, ya, 32), Vector3(c - h, ya, 32), Vector3(c - h, yb, 32), Vector3(c + h, yb, 32)], Vector3(c, s * 35, 40), BK)
			for z: float in [26.4, 30.0]: bar(pt, T, Vector3(c + 12.5, yb - s * 0.9, z), Vector3(c - 12.5, yb - s * 0.9, z), 0.8, side, REDL if z < 28.0 else WARM)
			var pf := M.part(S)      # frame round the opening, lintel, pillars
			K.fc(pf, T, [Vector3(c + 17, ya, 32), Vector3(c - 17, ya, 32), Vector3(c - 17, ya, TOP), Vector3(c + 17, ya, TOP)], Vector3(c, s * 40, 33), N1)
			bar(pf, T, Vector3(c + h, ya, 32.7), Vector3(c - h, ya, 32.7), 0.8, side, REDL)
			for e: float in [-1.0, 1.0]:
				K.fc(pf, T, [Vector3(c + e * h, ya, DECK), Vector3(c + e * 17.0, ya, DECK), Vector3(c + e * 17.0, ya, 32), Vector3(c + e * h, ya, 32)], Vector3(c, s * 40, 24), N0)
				for z in 4: bar(pf, T, Vector3(c + e * 16.55, ya, 17.6 + z * 3.6), Vector3(c + e * 16.55, ya, 19.4 + z * 3.6), 0.7, side, HAZ)
			if not st.has("film"): _tray(S, T, c, s, bsl(st, i))      # in a film floors and doors are pieces of their own
	var pm := M.part(S, 0.0, 0.0)      # centre line and edge lights of the deck
	for i in 8:
		var c := bx(i)
		if i == 7: continue
		for r: float in [-11.5, 0.0, 11.5]:      # rails the floors run on
			blk(pm, T, Vector3(c + r, 0, DECK + 0.4), Vector3(0.7, 0, 0), Vector3(0, 23.4, 0), Vector3(0, 0, 0.55), MT, 0.9)
	var hp := M.part(S)      # heavy lift
	var hx := bx(7)
	var lz := DECK + 2.4
	slab(hp, T, [Vector3(hx + 15, -17, lz), Vector3(hx - 15, -17, lz), Vector3(hx - 15, 17, lz), Vector3(hx + 15, 17, lz)], up * -2.0, N1)
	skin(hp, T, [Vector3(hx + 14.4, -16.4, lz + 0.1), Vector3(hx - 14.4, -16.4, lz + 0.1), Vector3(hx - 14.4, 16.4, lz + 0.1), Vector3(hx + 14.4, 16.4, lz + 0.1)], Vector3(hx, 0, 0), 12.0, 5.0, {"pal": [N1, BK], "den": 0.0, "sink": 0.0})
	for e: float in [-1.0, 1.0]:
		bar(hp, T, Vector3(hx + 13.5, e * 15.6, lz + 0.9), Vector3(hx - 13.5, e * 15.6, lz + 0.9), 0.9, up, HAZ)
		bar(hp, T, Vector3(hx + e * 13.4, -15.6, lz + 0.9), Vector3(hx + e * 13.4, 15.6, lz + 0.9), 0.9, up, HAZ)
		for q in 5: lamp(hp, T, Vector3(hx + 12 - q * 6.0, e * 17.6, DECK + 1.0), up, 0.7, BLUE)
	if not st.has("film"): _doors(S, T, st)

static func ty(s: float, sl: float) -> float: return s * lerpf(34.8, 12.2, sl)

static func _tray(S, T, c: float, s: float, sl: float) -> void:
	var up := Vector3(0, 0, 1)
	var pt := M.part(S, 0.0, 0.5)
	var y := ty(s, sl)
	var z := DECK + 2.0
	var hx := 14.4
	var hy := 10.4
	slab(pt, T, [Vector3(c + hx, y - hy, z), Vector3(c - hx, y - hy, z), Vector3(c - hx, y + hy, z), Vector3(c + hx, y + hy, z)], up * -0.95, N1)
	for k in 3:      # steel treads
		var x0 := c + hx - 0.5 - k * 9.3
		K.fc(pt, T, [Vector3(x0, y - hy + 0.5, z + 0.12), Vector3(x0 - 9.0, y - hy + 0.5, z + 0.12), Vector3(x0 - 9.0, y + hy - 0.5, z + 0.12), Vector3(x0, y + hy - 0.5, z + 0.12)], Vector3(c, y, 0), [N0, N1, N0][k])
	var L := z + 0.15
	for e: float in [-1.0, 1.0]:
		bar(pt, T, Vector3(c + hx - 0.8, y + e * (hy - 0.8), L), Vector3(c - hx + 0.8, y + e * (hy - 0.8), L), 0.55, up, HAZ)
		bar(pt, T, Vector3(c + e * (hx - 0.8), y - hy + 0.8, L), Vector3(c + e * (hx - 0.8), y + hy - 0.8, L), 0.55, up, HAZ)
		for q: float in [-0.75, -0.25, 0.25, 0.75]: lamp(pt, T, Vector3(c + q * hx, y + e * (hy - 1.9), L), up, 0.5, REDL)
	if sl > 0.02:      # telescoping arms still holding it
		for r: float in [-9.0, 9.0]:
			slab(pt, T, [Vector3(c + r + 0.8, y + s * hy, z - 0.2), Vector3(c + r - 0.8, y + s * hy, z - 0.2), Vector3(c + r - 0.8, s * 45.0, z - 0.2), Vector3(c + r + 0.8, s * 45.0, z - 0.2)], up * -0.7, MT)

## Fourteen + two armoured leaves; the seam steps left and right from bay to bay so the closed doors bite into each other.
static func _doors(S, T, st: Dictionary) -> void:
	var up := Vector3(0, 0, 1)
	for i in 8:
		var c := bx(i)
		var o := dopen(st, i)
		var m := 3.2 if i % 2 == 0 else -3.2
		for s: float in [-1.0, 1.0]:
			var pt := M.part(S)
			var z := TOP + 2.5
			var a := m * 0.999 + s * 0.18
			var mv := s * o * (24.8 - s * a)      # every leaf parks just clear of the strip, whichever way its seam steps
			var b := s * (HW + 1.6)
			var ya := a + mv
			var yb := b + mv * lerpf(1.0, 0.97, 0.0)
			var x1 := c + 16.75
			var x2 := c - 16.75
			slab(pt, T, [Vector3(x1, ya, z), Vector3(x2, ya, z), Vector3(x2, yb, z), Vector3(x1, yb, z)], up * -2.0, N1)
			skin(pt, T, [Vector3(x1, ya, z + 0.02), Vector3(x2, ya, z + 0.02), Vector3(x2, yb, z + 0.02), Vector3(x1, yb, z + 0.02)], Vector3(c, ya, 0), 24.0, 8.0, {"den": 0.30, "sink": 0.0, "pal": [N0, N0, N0, N1, N2]})
			for r: float in [-11.0, 0.0, 11.0]:      # stiffening ribs
				blk(pt, T, Vector3(c + r, (ya + yb) * 0.5, z + 0.3), Vector3(0.9, 0, 0), Vector3(0, absf(yb - ya) * 0.44, 0), up * 1.0, N2, 0.86)
			bar(pt, T, Vector3(x1 - 0.8, ya + s * 0.9, z + 0.75), Vector3(x2 + 0.8, ya + s * 0.9, z + 0.75), 0.6, up, REDL if o > 0.02 else Color8(120, 40, 34))
			for h in 4: bar(pt, T, Vector3(x1 - 3.0 - h * 8.0, yb - s * 1.6, z + 0.75), Vector3(x1 - 5.4 - h * 8.0, yb - s * 1.6, z + 0.75), 0.9, up, HAZ)
	var pr := M.part(S)      # tracks on the shoulders
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var x := X0 - PIT * i
			blk(pr, T, Vector3(x, s * 38.0, TOP + 0.5), Vector3(0.55, 0, 0), Vector3(0, 13.0, 0), Vector3(0, 0, 0.9), MT, 0.9)

static func _ribs(S, T) -> void:      # eight armoured frames a side: one between every pair of hangars
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var x := X0 - PIT * i
			var c := sec(clampf(x, -151.9, 119.9))
			var P: Array = [Vector2(c[0] - 1.6, c[2] + 0.2), Vector2(c[0] + 0.8, c[2] - 1.0), Vector2(c[1], c[3]), Vector2(c[1], c[4]), Vector2(c[6], c[5]), Vector2(24.0, c[5])]
			var pt := M.part(S)
			var w := 3.0
			for j in 5:
				var a := Vector3(x, s * P[j].x, P[j].y)
				var b := Vector3(x, s * P[j + 1].x, P[j + 1].y)
				var d := (b - a).normalized()
				var n := Vector3(1, 0, 0).cross(d).normalized()
				if n.y * s < 0.0 and j > 0 and j < 4: n = -n
				if j == 4 and n.z > 0.0: n = -n
				if j == 0 and n.z < 0.0: n = -n
				var h := 2.6
				var X := Vector3(w, 0, 0)
				slab(pt, T, [a - X + n * h, a + X + n * h, b + X + n * h, b - X + n * h], n * -h, N0 if j != 2 else N2)
				if j == 1:
					bar(pt, T, a.lerp(b, 0.25) + n * h, a.lerp(b, 0.75) + n * h, 0.8, n, WHT)
				if j == 2:
					lamp(pt, T, a.lerp(b, 0.5) + n * h, n, 1.0, REDL if s < 0.0 else Color(0.35, 1.0, 0.55, E))
			_pd(S, T, Vector3(x, s * (c[1] + 2.6), 1.0), Vector3(0, s, 0), Vector3(1, 0, 0.25))

## Low armoured command block, sunk into the hull behind the strip. No tower.
static func _command(S, T, st: Dictionary) -> void:
	var secs: Array = [[-153.5, 21.0, 24.0, 41.0], [-158.0, 20.0, 24.5, 45.0], [-172.0, 18.0, 23.0, 45.0], [-187.0, 12.0, 19.0, 34.0]]
	for i in 3:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		var zf := 27.0
		for s: float in [-1.0, 1.0]:
			skin(M.part(S), T, [Vector3(a[0], s * a[2], zf), Vector3(b[0], s * b[2], zf), Vector3(b[0], s * b[1], b[3]), Vector3(a[0], s * a[1], a[3])], Vector3(a[0], 0, 30), 9.0, 3.0, {})
		for y: Array in ([[-1.0, -18.6 / 21.0, -18.6 / 20.0], [1.0, 18.6 / 21.0, 18.6 / 20.0]] if i == 0 else [[0.0, 0.0, 0.0]]):      # the first panel is launch control's slanted glass
			var c := [Vector3(a[0], -a[1], a[3]), Vector3(b[0], -b[1], b[3]), Vector3(b[0], b[1], b[3]), Vector3(a[0], a[1], a[3])]
			if i == 0: c = [Vector3(a[0], a[1] * y[0], a[3]), Vector3(b[0], b[1] * y[0], b[3]), Vector3(b[0], b[1] * y[2], b[3]), Vector3(a[0], a[1] * y[1], a[3])]
			skin(M.part(S), T, c, Vector3(a[0], 0, 20), 9.0, 3.0, {"den": 0.0 if i == 1 else 1.5})      # nothing in the way of the roof shutters
	var pt := M.part(S)
	K.fc(pt, T, [Vector3(-153.5, -24, 34), Vector3(-153.5, 24, 34), Vector3(-153.5, 21.6, 39.5), Vector3(-153.5, -21.6, 39.5)], Vector3(-170, 0, 36), BK)
	for s: float in [-1.0, 1.0]: K.fc(pt, T, [Vector3(-153.5, s * 18.6, 39.5), Vector3(-153.5, s * 21.6, 39.5), Vector3(-153.5, s * 21, 41), Vector3(-153.5, s * 18.6, 41)], Vector3(-170, 0, 36), BK)
	if not st.has("ctrl"):
		for k in 9:      # the shutters for that glass, lying on the roof
			var y0 := -18.4 + k * 36.8 / 9.0 + 0.1
			K.pl(pt, T, [Vector3(-158.1, y0, 45.14), Vector3(-158.1, y0 + 3.89, 45.14), Vector3(-165.5, y0 + 3.89, 45.14), Vector3(-165.5, y0, 45.14)], Vector3(0, 0, 1), 0.2, 0.05, N1, 0.0, false)
		for k in 9:      # looks out over the spine and down the strip
			var y := -18.4 + (k + 0.5) * 36.8 / 9.0
			var gl := Color(0.40, 0.60, 0.74, E)
			M.dpoly(pt, T, [Vector3(-153.48, y - 1.88, 39.6), Vector3(-153.48, y + 1.88, 39.6), Vector3(-153.48, y + 1.88, 40.9), Vector3(-153.48, y - 1.88, 40.9)], gl, Vector3(1, 0, 0))
			for h: Array in [[-153.7, 41.18, -155.65, 42.9], [-155.9, 43.13, -157.8, 44.8]]: M.dpoly(pt, T, [Vector3(h[0], y - 1.88, h[1]), Vector3(h[0], y + 1.88, h[1]), Vector3(h[2], y + 1.88, h[3]), Vector3(h[2], y - 1.88, h[3])], gl, Vector3(0.66, 0, 0.75))
		K.fc(pt, T, [Vector3(-153.52, -18.6, 39.5), Vector3(-153.52, 18.6, 39.5), Vector3(-153.52, 18.6, 41), Vector3(-153.52, -18.6, 41)], Vector3(-170, 0, 36), BK)
		K.fc(pt, T, [Vector3(-153.52, -18.6, 41), Vector3(-153.52, 18.6, 41), Vector3(-158.02, 18.6, 45), Vector3(-158.02, -18.6, 45)], Vector3(-165, 0, 36), BK)
	for s: float in [-1.0, 1.0]:      # flat sensor arrays
		for q: Array in [[-165.0, 22.0, 35.5]]:
			var n := Vector3(0, s, 0.28).normalized()
			var c := Vector3(q[0], s * (q[1] + 1.2), q[2])
			var u := Vector3(5.4, 0, 0)
			var v := Vector3(1, 0, 0).cross(n).normalized() * 4.4
			M.dpoly(pt, T, [c - u - v * 0.5, c - u * 0.5 - v, c + u * 0.5 - v, c + u - v * 0.5, c + u + v * 0.5, c + u * 0.5 + v, c - u * 0.5 + v, c - u + v * 0.5], Color8(24, 30, 40), n)
			M.dpoly(pt, T, [c - u * 0.8 - v * 0.4, c - u * 0.4 - v * 0.8, c + u * 0.4 - v * 0.8, c + u * 0.8 - v * 0.4, c + u * 0.8 + v * 0.4, c + u * 0.4 + v * 0.8, c - u * 0.4 + v * 0.8, c - u * 0.8 + v * 0.4], Color8(44, 56, 74), n)
	if String(st.get("tower", "")) != "": return
	for q: Array in [[-166.0, -9.0, 8.0], [-169.0, 9.0, 11.0], [-176.0, 0.0, 7.0]]:
		B.rod(pt, T, Vector3(q[0], q[1], 40), Vector3(q[0], q[1], 45 + q[2]), 0.45, MT, 6)
		lamp(pt, T, Vector3(q[0], q[1], 45 + q[2]), Vector3(0, 0, 1), 0.7, REDL)

# ------------------------------------------------------------ bridge column (options a, b, c)
## One level of a column: [z, x front, x back, half width at front, middle, back, y centre]. t = -1 mirrors it under the belly.
static func lev(q: Array, t := 1.0) -> Array:
	var xm: float = lerpf(q[1], q[2], 0.42)
	var y: float = q[6]
	return [Vector3(q[1], y - q[3], q[0] * t), Vector3(q[1], y + q[3], q[0] * t), Vector3(xm, y + q[4], q[0] * t), Vector3(q[2], y + q[5], q[0] * t), Vector3(q[2], y - q[5], q[0] * t), Vector3(xm, y - q[4], q[0] * t)]

static func col(S, T, L: Array, t := 1.0, o := {}) -> void:      # stacked armoured levels, closed top and bottom
	for i in L.size() - 1:
		var a := lev(L[i], t)
		var b := lev(L[i + 1], t)
		var c := Vector3.ZERO
		for v in a + b: c += v / 12.0
		for j in 6: skin(M.part(S), T, [a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]], c, o.get("big", 11.0), 3.5, {"den": o.get("den", 0.8), "pal": o.get("pal", [N0, N0, N1, N2])})
	var e := lev(L[-1], t)
	var f := lev(L[0], t)
	var pt := M.part(S)
	var m: Vector3 = (e[0] + e[3]) * 0.5
	for q: Array in [[e[0], e[1], e[2], e[5]], [e[5], e[2], e[3], e[4]]]: skin(pt, T, q, m - Vector3(0, 0, 5.0 * t), 9.0, 3.0, {"den": 1.3, "sink": 0.0})
	M.face(pt, T, f, (f[0] + f[3]) * 0.5 + Vector3(0, 0, 5.0 * t), BK)

static func band(S, T, a: Array, b: Array, f: float, edges: Array, h: float, colr: Color, t := 1.0, step := 3.2) -> void:      # row of windows round a level, f = height between a and b
	var q: Array = []
	for i in 7: q.append(lerpf(a[i], b[i], f))
	var P := lev(q, t)
	var A := lev(a, t)
	var B2 := lev(b, t)
	var pt := M.part(S)
	var c: Vector3 = (P[0] + P[1] + P[3] + P[4]) * 0.25
	for j: int in edges:
		var u: Vector3 = P[j]
		var v: Vector3 = P[(j + 1) % 6]
		var n: Vector3 = (B2[(j + 1) % 6] - A[j]).cross(B2[j] - A[(j + 1) % 6]).normalized()
		if n.dot((u + v) * 0.5 - c) < 0.0: n = -n
		var d := (v - u).normalized()
		var ln := (v - u).length() - 2.0
		var o := n * 1.0
		bar(pt, T, u + d * 0.5 + o * 0.85, v - d * 0.5 + o * 0.85, h + 1.3, n, Color8(17, 20, 25))      # black surround
		var k := maxi(1, int(ln / step))
		var w := ln / k
		for i in k: bar(pt, T, u + d * (1.0 + w * i + 0.22) + o, u + d * (1.0 + w * (i + 1) - 0.22) + o, h, n, colr)

static func mast(pt, T, c: Vector3, h: float, t := 1.0) -> void:
	B.rod(pt, T, c, c + Vector3(-h * 0.12, 0, h * t), 0.55, MT, 6)
	for f: float in [0.45, 0.72]: B.rod(pt, T, c + Vector3(-h * 0.12 * f, -h * 0.16, h * f * t), c + Vector3(-h * 0.12 * f, h * 0.16, h * f * t), 0.3, MT, 5)
	lamp(pt, T, c + Vector3(-h * 0.12, 0, h * t), Vector3(0, 0, t), 0.8, REDL)

static func array(pt, T, c: Vector3, n: Vector3, w: float, h: float) -> void:      # flat eight-sided sensor face
	var u := n.cross(Vector3(0, 0, 1)).normalized() * w
	var v := u.cross(n).normalized() * h
	for g: Array in [[1.0, Color8(24, 30, 40), 0.0], [0.8, Color8(52, 66, 88), 0.05]]:
		var q: Array = []
		for k: Array in [[-1, -.5], [-.5, -1], [.5, -1], [1, -.5], [1, .5], [.5, 1], [-.5, 1], [-1, .5]]: q.append(c + u * k[0] * g[0] + v * k[1] * g[0] + n * g[2])
		M.dpoly(pt, T, q, g[1], n)

# ------------------------------------------------------------ the bridge between the two legs of the Gate
const BR := [[70.0, -163.0, -188.0, 16.0, 17.0, 15.0, 0.0], [75.0, -157.0, -191.0, 13.0, 20.0, 17.0, 0.0], [82.0, -156.0, -191.0, 12.5, 20.0, 17.0, 0.0], [87.0, -164.0, -188.0, 10.0, 15.0, 13.0, 0.0]]
const WIN := [[1, 5, 3, 0.12, 0.90, 0.39, 0.99], [1, 0, 7, 0.12, 0.90, 0.02, 0.98], [1, 1, 3, 0.12, 0.90, 0.01, 0.61], [2, 0, 7, 0.28, 0.93, 0.02, 0.98]]      # level, side, panes, foot and head of the glass, start and end; the sides stop short of the legs so that the lids can swing
static func wu(w: Array, k: float) -> float: return lerpf(w[5], w[6], k / w[2])
static func bq(i: int, j: int) -> Array:      # one side of one level: foot left, foot right, head right, head left
	var a := lev(BR[i])
	var b := lev(BR[i + 1])
	return [a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]]
static func bn(q: Array) -> Vector3:      # its outward side
	var n: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
	return n if n.dot((q[0] + q[2]) * 0.5 - Vector3(-174, 0, 78)) > 0.0 else -n
static func legs(S, T) -> void:      # the two legs of the Gate
	for s: float in [-1.0, 1.0]:
		var g: Array = [[33.0, -155.2, -187.0, 5.0, 7.5, 5.0, s * 36.0], [56.0, -160.0, -186.0, 3.8, 5.6, 4.0, s * 29.0], [84.0, -167.0, -190.0, 3.2, 4.6, 3.4, s * 21.0], [96.0, -174.0, -192.0, 2.0, 3.2, 2.4, s * 19.0]]
		col(S, T, g)
		for f: float in [0.25, 0.55, 0.85]: band(S, T, g[1], g[2], f, [1] if s > 0.0 else [5], 1.2, WARM)
		var pt := M.part(S)
		array(pt, T, Vector3(-170.0, s * 40.4, 44.0), Vector3(0.05, s, 0.25).normalized(), 5.5, 4.4)
		mast(pt, T, Vector3(-183, s * 19.0, 96), 12.0)
		_pd(S, T, Vector3(-157.5, s * 29.0, 57.0), Vector3(1, 0, 0.4).normalized(), Vector3(1, s * 0.4, 0.3))

static func bridge(S, T, st: Dictionary) -> void:
	var c := Vector3(-174, 0, 78)
	for i in 3:
		for j in 6:
			var q := bq(i, j)
			var w: Array = WIN.filter(func(e): return e[0] == i and e[1] == j)
			if w.is_empty():
				skin(M.part(S), T, q, c, 11.0, 3.5, {"den": 0.0, "pal": [N0, N0, N1, N2]})
				continue
			for e: Array in [[0.0, w[0][5] - 0.01], [w[0][6] + 0.01, 1.0]]: if e[1] - e[0] > 0.05: skin(M.part(S), T, [bl(q, e[0], w[0][3]), bl(q, e[1], w[0][3]), bl(q, e[1], w[0][4]), bl(q, e[0], w[0][4])], c, 11.0, 3.5, {"den": 0.0, "sink": 0.3, "pal": [N0, N0, N1, N2]})
			for e: Array in [[0.0, w[0][3]], [w[0][4], 1.0]]: skin(M.part(S), T, [bl(q, 0, e[0]), bl(q, 1, e[0]), bl(q, 1, e[1]), bl(q, 0, e[1])], c, 11.0, 3.5, {"den": 0.0, "sink": 0.3, "pal": [N0, N0, N1, N2]})
	var pt := M.part(S)
	var e := lev(BR[3])
	var f := lev(BR[0])
	skin(pt, T, [e[0], e[1], e[2], e[5]], c, 9.0, 3.0, {"den": 0.0, "sink": 0.0})
	skin(pt, T, [e[5], e[2], e[3], e[4]], c, 9.0, 3.0, {"den": 1.3, "sink": 0.0})
	M.face(pt, T, f, c, BK)
	if not st.has("brg"):      # simple lit panes; the real room is in bridge.gd
		for w: Array in WIN:
			var q := bq(w[0], w[1])
			var n := bn(q)
			K.fc(pt, T, [bl(q, w[5], w[3]) - n * 0.3, bl(q, w[6], w[3]) - n * 0.3, bl(q, w[6], w[4]) - n * 0.3, bl(q, w[5], w[4]) - n * 0.3], c, BK)
			for k in w[2]:
				var u0: float = wu(w, k) + 0.006
				var u1: float = wu(w, k + 1) - 0.006
				M.dpoly(pt, T, [bl(q, u0, w[3] + 0.02) - n * 0.28, bl(q, u1, w[3] + 0.02) - n * 0.28, bl(q, u1, w[4] - 0.02) - n * 0.28, bl(q, u0, w[4] - 0.02) - n * 0.28], Color(0.40, 0.60, 0.74, E), n)
	rims(S, T)
	if st.get("lids", true): lids(S, T, float(st.get("lid", 0.0)))
static func rims(S, T) -> void:      # fixed armour the lids shut against: a post on each front corner, one at the end of each side window, a rim under and beside the slanted glass
	var pt := M.part(S)
	var a := lev(BR[1])
	var b := lev(BR[2])
	for s: int in [0, 1]:
		var o := Vector3(0.80, 0.62 * (1.0 if s == 1 else -1.0), 0)
		blk(pt, T, a[s].lerp(b[s], 0.06) + o * 0.62, Vector3(0.42, 0.16 * signf(o.y), 0), Vector3(-0.20 * signf(o.y), 0.40, 0), (b[s] - a[s]) * 0.90, N1, 1.0)
	for j: int in [5, 1]:
		var q := bq(1, j)
		var n := bn(q)
		var u := 0.63 if j == 1 else 0.37
		var d: Vector3 = (bl(q, 1, 0) - bl(q, 0, 0)).normalized()
		blk(pt, T, bl(q, u, 0.08) + n * 0.6, d * 0.16, n * 0.55, bl(q, u, 0.93) - bl(q, u, 0.08), N1, 1.0)
	var q := bq(2, 0)
	var n := bn(q)
	var e: Vector3 = (bl(q, 0.5, 1) - bl(q, 0.5, 0)).normalized()
	var c: Vector3 = bl(q, 0.5, 0.215)
	blk(pt, T, c, Vector3(0, (bl(q, 0, 0.215) - c).length() * 0.985, 0), e * 0.14, n * 1.55, N1, 1.0)
	for f: float in [0.008, 0.992]: blk(pt, T, bl(q, f, 0.205) + n * 0.75, Vector3(0, 0.08, 0), n * 0.80, bl(q, f, 0.93) - bl(q, f, 0.205), N1, 1.0)
static func lids(S, T, u: float) -> void:      # one armoured lid for every pane, on a hinge, as on the space station's cupola. u = 0 open .. 1 shut
	for w: Array in WIN:
		var q := bq(w[0], w[1])
		var n := bn(q)
		var up: bool = w[0] == 2      # the upper lids hinge at the roof edge and lie back on the roof; the others hang below the glass
		var vh: float = w[4] + 0.02 if up else w[3] - 0.015
		var vf: float = w[3] - 0.03 if up else w[4] + 0.015
		var ax: Vector3 = (bl(q, 1, vh) - bl(q, 0, vh)).normalized()
		var off: Vector3 = n * (1.45 if up else 0.98 if w[1] == 0 else 1.10)
		for k in w[2]:
			var u0: float = wu(w, k) + 0.002
			var u1: float = wu(w, k + 1) - 0.002
			var h: Vector3 = bl(q, u0, vh) + off
			var n0: int = S.size()
			var pt := M.part(S)
			var P := [h, bl(q, u1, vh) + off, bl(q, u1, vf) + off, bl(q, u0, vf) + off]
			K.pl(pt, T, P, n, 0.24, 0.10, N1, 0.0, false)
			var m: Vector3 = (P[0] + P[1] + P[2] + P[3]) * 0.25
			var g := func(s: float) -> Array: return P.map(func(p): return m + (p - m) * s)
			var o: Array = g.call(0.62)
			K.pl(pt, T, o.map(func(p): return p + n * 0.24), n, 0.08, 0.06, N2, 0.0, false)
			M.face(pt, T, P, m + n, SHL)      # the pale side that faces the glass, with its rubber seal
			var a: Array = g.call(0.90)
			var b: Array = g.call(0.84)
			for j in 4: M.dpoly(pt, T, [a[j] - n * 0.02, a[(j + 1) % 4] - n * 0.02, b[(j + 1) % 4] - n * 0.02, b[j] - n * 0.02], Color8(30, 32, 37), -n)
			for f: float in [0.35, 0.65]: M.dpoly(pt, T, [P[0].lerp(P[3], f - 0.02).lerp(m, 0.2) - n * 0.02, P[1].lerp(P[2], f - 0.02).lerp(m, 0.2) - n * 0.02, P[1].lerp(P[2], f).lerp(m, 0.2) - n * 0.02, P[0].lerp(P[3], f).lerp(m, 0.2) - n * 0.02], Color8(120, 126, 134), -n)
			var full := deg_to_rad(206.0 if up else 177.0)
			var ang := full * (1.0 - u)
			var B0 := Basis(ax, ang)
			if (B0 * (P[3] - P[0])).dot(n) < (Basis(ax, -ang) * (P[3] - P[0])).dot(n) and ang < PI or ang > PI and (Basis(ax, PI * 0.5) * (P[3] - P[0])).dot(n) < 0.0: B0 = Basis(ax, -ang)
			K.move(S, n0, Transform3D(B0, h - B0 * h))
			pt = M.part(S)
			var L: float = (P[1] - P[0]).length()
			for f: float in [0.14, 0.86]: B.rod(pt, T, h + ax * L * (f - 0.09), h + ax * L * (f + 0.09), 0.21, MT, 8)      # hinge motors
			for f: float in [0.14, 0.86]: B.rod(pt, T, h + ax * L * f, h + ax * L * f - off, 0.13, BK, 6)

static func _tower(S, T, kind: String, st := {}) -> void:
	match kind:
		"a":      # SPEARHEAD: one raked column with a kinked shaft, long arrow-shaped bridge
			var sh: Array = [[38.0, -155.0, -190.0, 9.0, 15.0, 9.0, 0.0], [56.0, -161.0, -199.0, 4.0, 9.0, 5.0, 0.0], [82.0, -174.0, -210.0, 2.6, 6.6, 3.4, 0.0]]
			col(S, T, sh)
			var hd: Array = [[80.0, -168.0, -214.0, 1.6, 8.0, 4.0, 0.0], [85.0, -153.5, -224.0, 1.8, 14.0, 6.0, 0.0], [90.5, -154.5, -226.0, 1.7, 13.4, 6.0, 0.0], [97.0, -176.0, -222.0, 1.4, 6.0, 3.4, 0.0]]
			col(S, T, hd, 1.0, {"den": 0.0})
			band(S, T, hd[1], hd[2], 0.5, [5, 0, 1], 2.7, BLUE)
			band(S, T, hd[1], hd[2], 0.5, [2, 4], 1.3, WARM)
			band(S, T, sh[1], sh[2], 0.35, [1, 5], 1.2, WARM)
			band(S, T, sh[1], sh[2], 0.62, [1, 5], 1.2, WARM)
			var pt := M.part(S)
			for s: float in [-1.0, 1.0]:
				B.rod(pt, T, Vector3(-186, s * 15.0, 36), Vector3(-208, s * 6.0, 81), 1.1, MT, 8)      # rear braces
				array(pt, T, Vector3(-172.5, s * 14.1, 46.0), Vector3(0.05, s, 0.33).normalized(), 5.0, 4.2)
				_pd(S, T, Vector3(-212, s * 6.6, 94.0), Vector3(0, s * 0.4, 1).normalized(), Vector3(0.2, s, 0.4))
			mast(pt, T, Vector3(-186, 0, 97), 15.0)
			mast(pt, T, Vector3(-206, 0, 97), 9.0)
		"b":      # GATE: two columns lean in from the hull sides and carry the bridge between them
			if st.get("legs", true): legs(S, T)
			bridge(S, T, st)
		"c":      # MIRROR: one bridge above and a second one below the belly
			for t: float in [1.0, -1.0]:
				var z0 := 40.0 if t > 0.0 else 34.0
				var sh: Array = [[z0, -155.5, -186.0, 10.0, 15.0, 11.0, 0.0], [z0 + 14.0, -160.0, -187.0, 6.0, 10.0, 7.5, 0.0], [z0 + 24.0, -165.0, -189.0, 5.5, 9.0, 7.0, 0.0]]
				col(S, T, sh, t)
				var hd: Array = [[z0 + 23.0, -160.0, -193.0, 8.0, 13.0, 9.0, 0.0], [z0 + 28.0, -154.5, -196.0, 9.0, 19.0, 12.0, 0.0], [z0 + 34.0, -154.5, -196.0, 8.5, 18.5, 12.0, 0.0], [z0 + 40.0, -164.0, -190.0, 5.0, 10.0, 7.0, 0.0]]
				col(S, T, hd, t, {"den": 0.0})
				band(S, T, hd[1], hd[2], 0.5, [5, 0, 1], 2.8, BLUE, t)
				band(S, T, hd[1], hd[2], 0.5, [2, 4], 1.3, WARM, t)
				band(S, T, sh[0], sh[1], 0.7, [1, 5], 1.2, WARM, t)
				var pt := M.part(S)
				mast(pt, T, Vector3(-174, 0, (z0 + 40.0) * t), 13.0, t)
				for s: float in [-1.0, 1.0]: _pd(S, T, Vector3(-187, s * 6.5, (z0 + 39.0) * t), Vector3(0, s * 0.4, t).normalized(), Vector3(0.2, s, 0.4 * t))

# ------------------------------------------------------------ stern
const ENG := [[-28.0, 0.0, 12.5], [0.0, 0.0, 14.0], [28.0, 0.0, 12.5], [-15.0, 19.0, 5.2], [15.0, 19.0, 5.2], [-15.0, -19.0, 5.2], [15.0, -19.0, 5.2]]
static func _stern(S, T, st: Dictionary) -> void:
	var pt := M.part(S)      # fuel section: core, eight tanks, open truss
	K.ring(pt, T, Vector3(-200, 0, 0), Vector3(1, 0, 0), 15.0, -9.0, 15.0, 11.0, GP, false, 16)
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var c := Vector3(-197.5, 34.0 * cos(a), 19.0 * sin(a))
		var p2 := M.part(S)
		var ax := Vector3(1, 0, 0)
		K.ring(p2, T, c, ax, 6.4, -5.0, 6.4, 5.0, TK, false, 16)
		for e: float in [-1.0, 1.0]:
			K.ring(p2, T, c, ax * e, 6.4, 5.0, 4.4, 7.8, TK, false, 16)
			K.ring(p2, T, c, ax * e, 4.4, 7.8, 0.3, 8.8, TK, false, 16)
			K.ring(p2, T, c, ax, 6.65, e * 3.0 - 0.5, 6.65, e * 3.0 + 0.5, BK, false, 16)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		var u := Vector3(-187, 42.0 * cos(a), 24.0 * sin(a))
		var v := Vector3(-207, 45.0 * cos(b), 25.0 * sin(b))
		B.rod(pt, T, u, Vector3(-207, 45.0 * cos(a), 25.0 * sin(a)), 0.8, MT, 6)
		B.rod(pt, T, u, v, 0.55, MT, 6)
	var A := oct(-206.0, [40.0, 53.0, 28.0, 10.0, -10.0, -28.0, 40.0])      # drive block
	var C := oct(-230.0, [36.0, 48.0, 25.0, 9.0, -9.0, -25.0, 36.0])
	for j in 8:
		skin(M.part(S), T, [A[j], C[j], C[(j + 1) % 8], A[(j + 1) % 8]], Vector3(-218, 0, 0), 11.0, 4.0, {"den": 1.5, "pal": [N0, N1, BK] if not j in [1, 5] else [BK]})
	var pb := M.part(S)
	M.face(pb, T, A, Vector3(-218, 0, 0), BK)
	M.face(pb, T, C, Vector3(-218, 0, 0), GP)
	var th: float = st.get("thrust", 0.35)
	for e: Array in ENG:
		var c := Vector3(-230, e[0], e[1])
		var r: float = e[2]
		var p := M.part(S)
		var ax := Vector3(-1, 0, 0)
		K.ring(p, T, c, ax, r * 0.86, 0.0, r * 0.90, r * 0.30, BK, false, 28)
		K.ring(p, T, c, ax, r * 0.90, r * 0.30, r, r * 0.74, N1, false, 28)
		K.ring(p, T, c, ax, r, r * 0.74, r * 0.90, r * 0.74, MT, false, 28)
		K.ring(p, T, c, ax, r * 0.90, r * 0.74, r * 0.62, r * 0.10, BK, true, 28)
		B.disc(p, T, c + ax * r * 0.10, ax, r * 0.62, Color(0.30, 0.55, 0.95, E), 24)
		B.disc(p, T, c + ax * r * 0.13, ax, r * 0.44, Color(0.70, 0.90, 1.0, E), 24)
		for k in 8:
			var a := TAU * k / 8.0
			B.rod(p, T, c + ax * r * 0.05 + Vector3(0, cos(a), sin(a)) * r * 0.93, c + ax * r * 0.62 + Vector3(0, cos(a), sin(a)) * r * 1.02, 0.42, MT, 5)
		if th > 0.0:
			for k in 10:
				var f := k / 10.0
				p.dec.append({"k": "puff", "a": M.wm(T, c + ax * r * (0.7 + f * 3.4 * th)), "r": r * (0.62 - 0.34 * f), "col": Color(0.42, 0.70, 1.0, 0.20 * (1.0 - f)), "n": Vector3.ZERO})
	for s: float in [-1.0, 1.0]:      # missile cells above and below, team plate
		for t: float in [-1.0, 1.0]:
			var p := M.part(S)
			var n := Vector3(-0.12, 0, t).normalized()
			for a in 6:
				for b in 4:
					var x := -210.0 - b * 4.2
					var z: float = lerpf(28.0, 25.0, (x + 206.0) / -24.0) + 0.6
					blk(p, T, Vector3(x, s * (6.0 + a * 4.2), t * z), Vector3(1.75, 0, 0), Vector3(0, 1.75, 0), n * 0.7, N2 if (a + b) % 5 else BK, 0.86)

## Four radiators in an X: heat has to be thrown off as light in space, and they can be shot off.
static func _fins(S, T, half := false) -> void:
	for s: float in ([-1.0] if half else [-1.0, 1.0]):
		for t: float in [-1.0, 1.0]:
			var d := Vector3(0, s * cos(0.62), t * sin(0.62))
			var a := Vector3(-160, s * 54.0, t * 15.0)
			var b := Vector3(-226, s * 47.0, t * 14.0)
			var c := Vector3(-243, s * 47.0, t * 14.0) + d * 50.0
			var e := Vector3(-200, s * 52.0, t * 15.0) + d * 50.0
			var n := Vector3(1, 0, 0).cross(d).normalized()
			if n.z < 0.0: n = -n
			for f: float in [-1.0, 1.0]:
				var pt := M.part(S)
				var o := n * f * 0.8
				var q: Array = [a + o, b + o, c + o * 0.5, e + o * 0.5]
				K.fc(pt, T, q, (a + c) * 0.5, BK)
				for i in 7:
					for j in 4:
						var u0 := (i + 0.07) / 7.0
						var u1 := (i + 0.93) / 7.0
						var v0 := (j + 0.05) / 4.0
						var v1 := (j + 0.95) / 4.0
						var p: Array = [bl(q, u0, v0), bl(q, u1, v0), bl(q, u1, v1), bl(q, u0, v1)].map(func(w): return w + n * f * 0.25)
						K.fc(pt, T, p, (a + c) * 0.5, RD if (i + j) % 5 else BK)
						for h: float in [0.33, 0.67]:
							bar(pt, T, p[0].lerp(p[1], h), p[3].lerp(p[2], h), 0.34, n * f, Color(0.80 - 0.16 * j, 0.27 - 0.07 * j, 0.10, E) if j < 3 else Color8(74, 44, 36))
			var p3 := M.part(S)
			B.rod(p3, T, a, e, 1.5, N2, 8)
			B.rod(p3, T, e, c, 1.0, N1, 8)
			B.rod(p3, T, b, c, 1.1, N1, 8)
			B.rod(p3, T, a + Vector3(4, 0, 0), b, 2.6, N0, 8)
			lamp(p3, T, e + d * 1.2, Vector3(0.6, s, 0.4).normalized(), 1.3, REDL if s < 0.0 else Color(0.35, 1.0, 0.55, E))

# ------------------------------------------------------------ weapons
static func _pd(S, T, c: Vector3, n: Vector3, aim: Vector3) -> void:      # point defence: ball mount, two short barrels
	var pt := M.part(S)
	K.ring(pt, T, c, n, 2.6, 0.0, 2.3, 1.2, MT, false, 12)
	K.ring(pt, T, c, n, 2.0, 1.2, 1.3, 3.0, BK, false, 12)
	K.ring(pt, T, c, n, 1.3, 3.0, 0.1, 3.3, BK, false, 12)
	var v := n.cross(aim).normalized() * 0.55
	var h := c + n * 2.3
	for k: float in [-1.0, 1.0]: B.rod(pt, T, h + v * k, h + v * k + aim.normalized() * 5.6, 0.28, MT, 6)

static func _rail(S, T, c: Vector3, t: float, yaw: float) -> void:      # twin railgun turret; t = +1 on top, -1 underneath
	var Y := Transform3D(Basis(Vector3(0, 0, 1), yaw), c)
	var at := func(x: float, y: float, z: float) -> Vector3: return Y * Vector3(x, y, z * t)
	var pt := M.part(S)
	var up := Vector3(0, 0, t)
	K.ring(pt, T, c, up, 11.0, -5.0, 10.2, 1.4, BK, false, 20)
	K.ring(pt, T, c, up, 10.2, 1.4, 0.2, 1.5, MT, false, 20)
	var mid: Vector3 = at.call(0.0, 0.0, 4.0)
	var lo: Array = [at.call(9.0, -5.0, 1.5), at.call(9.0, 5.0, 1.5), at.call(2.0, 8.6, 1.5), at.call(-10.0, 7.4, 1.5), at.call(-10.0, -7.4, 1.5), at.call(2.0, -8.6, 1.5)]
	var hi: Array = [at.call(5.0, -4.0, 7.0), at.call(5.0, 4.0, 7.0), at.call(0.0, 6.0, 7.8), at.call(-8.4, 5.2, 7.2), at.call(-8.4, -5.2, 7.2), at.call(0.0, -6.0, 7.8)]
	K.fc(pt, T, [hi[0], hi[1], hi[2], hi[5]], mid, N2)
	K.fc(pt, T, [hi[5], hi[2], hi[3], hi[4]], mid, N0)
	for i in 6: K.fc(pt, T, [lo[i], lo[(i + 1) % 6], hi[(i + 1) % 6], hi[i]], mid, N0 if i % 2 else N1)
	blk(pt, T, at.call(-4.0, 2.4, 7.4), Vector3(2.0, 0, 0), Vector3(0, 1.3, 0), up * 1.2, BK)
	for s: float in [-1.0, 1.0]:      # each gun: two rails with a lit gap
		for r: float in [-0.75, 0.75]:
			var a: Vector3 = at.call(5.0, s * 2.7 + r, 4.4)
			var b: Vector3 = at.call(33.0, s * 2.7 + r * 0.8, 5.0)
			B.rod(pt, T, a, b, 0.52, MT, 6)
		B.rod(pt, T, at.call(6.0, s * 2.7, 4.4), at.call(31.0, s * 2.7, 4.95), 0.22, B.ramp([[90, 150, 220], [110, 180, 240], [130, 200, 250], [150, 215, 255], [170, 225, 255], [200, 240, 255]]), 5)
		for k in 5:
			var x := 10.0 + k * 5.0
			var g: Vector3 = at.call(x, s * 2.7, 4.5 + k * 0.1)
			blk(pt, T, g - up * 0.9, Y.basis * Vector3(0.7, 0, 0), Y.basis * Vector3(0, 1.45, 0), up * 1.8, BK, 0.95)

static func _guns(S, T) -> void:
	_rail(S, T, Vector3(152, 0, 27.5), 1.0, 0.0)
	_rail(S, T, Vector3(152, 0, -26.5), -1.0, 0.0)
	_rail(S, T, Vector3(-120, 0, -37.0), -1.0, PI)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_pd(S, T, Vector3(-218, s * 26.0 + s * 8.0, t * 27.5), Vector3(0, 0, t), Vector3(-1, s, t * 0.4))
			_pd(S, T, Vector3(176, s * 23.0, t * 19.5), Vector3(0, s * 0.4, t).normalized(), Vector3(1, s, t * 0.3))
		var pt := M.part(S)      # missile cells on the bow shoulders
		var a := oct(148.0, sec(148.0))
		var b := oct(126.0, sec(126.0))
		var j := 0 if s > 0.0 else 6
		var q: Array = [a[j], b[j], b[(j + 1) % 8], a[(j + 1) % 8]]
		var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
		if n.y * s < 0.0: n = -n
		for u in 5:
			for v in 5:
				var c := bl(q, (u + 0.5) / 5.0, 0.12 + v * 0.17)
				var U: Vector3 = (q[1] - q[0]).normalized() * 1.7
				blk(pt, T, c + n * 0.6, U, n.cross(U).normalized() * 1.7, n * 0.9, N2 if (u * 3 + v) % 7 else BK, 0.86)

static func _belly(S, T, st: Dictionary) -> void:      # underside: vehicle bay doors, docking ring, lights
	var n := Vector3(0, 0, -1)
	var pt := M.part(S)
	var z := -36.0
	K.fc(pt, T, [Vector3(52, -23, z - 0.9), Vector3(-28, -23, z - 0.9), Vector3(-28, 23, z - 0.9), Vector3(52, 23, z - 0.9)], Vector3(0, 0, 0), GP)
	for s: float in [-1.0, 1.0]:      # launch doors: three pairs, each leaf folds in two
		for k in 3:
			for f in 2:
				var x1 := 51.6 - k * 26.6
				var x0 := x1 - 26.2
				var y0 := s * (0.25 + f * 11.2)
				var y1 := s * (11.1 + f * 11.2)
				var p := M.part(S)
				slab(p, T, [Vector3(x1, y0, z - 2.4), Vector3(x0, y0, z - 2.4), Vector3(x0, y1, z - 2.4), Vector3(x1, y1, z - 2.4)], n * -1.5, N1)
				skin(p, T, [Vector3(x1, y0, z - 2.42), Vector3(x0, y0, z - 2.42), Vector3(x0, y1, z - 2.42), Vector3(x1, y1, z - 2.42)], Vector3(12, 0, 0), 14.0, 6.0, {"den": 0.3, "sink": 0.0, "pal": [N0, N0, N1, N2]})
				if f:
					for i in 3: bar(p, T, Vector3(x1 - 3.0 - i * 8.6, y1 - s * 1.2, z - 3.2), Vector3(x1 - 7.0 - i * 8.6, y1 - s * 1.2, z - 3.2), 1.0, n, HAZ)
				else:
					for i in 4: lamp(p, T, Vector3(x1 - 3.0 - i * 6.6, y0 + s * 1.6, z - 3.2), n, 0.6, REDL)
	if not st.has("ramp"):      # the great ramp, shut: one plate 50 x 33 m, hinged at the back
		var p := M.part(S)
		var h := z - 1.6
		slab(p, T, [Vector3(122, -16.6, h), Vector3(72, -16.6, h), Vector3(72, 16.6, h), Vector3(122, 16.6, h)], n * -2.0, N0)
		skin(p, T, [Vector3(122, -16.6, h - 0.02), Vector3(72, -16.6, h - 0.02), Vector3(72, 16.6, h - 0.02), Vector3(122, 16.6, h - 0.02)], Vector3(97, 0, 0), 13.0, 5.0, {"den": 0.5, "sink": 0.0, "pal": [N0, N0, N1, N2]})
		for s: float in [-1.0, 1.0]:
			for k in 6: bar(p, T, Vector3(119 - k * 8.2, s * 15.4, h - 0.7), Vector3(114.6 - k * 8.2, s * 15.4, h - 0.7), 1.1, n, HAZ)
		for k in 5: bar(p, T, Vector3(120.8, -12.0 + k * 6.0 - 1.8, h - 0.7), Vector3(120.8, -12.0 + k * 6.0 + 1.8, h - 0.7), 1.1, n, WHT)
		for k in 5: slab(p, T, [Vector3(74.6, -12.9 + k * 6.0, h - 1.0), Vector3(71.0, -12.9 + k * 6.0, h - 1.0), Vector3(71.0, -11.1 + k * 6.0, h - 1.0), Vector3(74.6, -11.1 + k * 6.0, h - 1.0)], n * -1.2, BK)
	if not st.has("legs"):      # doors of the landing-leg bays, four a side
		for s: float in [-1.0, 1.0]:
			for x: float in [103.0, 35.0, -33.0, -101.0]:
				var m := Vector3(0, s * 0.682, -0.731)
				var u := Vector3(0, s * 0.731, 0.682) * 11.5
				var c := Vector3(x, s * 49.5, -22.4) + m * 1.3
				for e: float in [-1.0, 1.0]:
					var p := M.part(S)
					slab(p, T, [c + Vector3(e * 0.2, 0, 0) - u, c + Vector3(e * 9.0, 0, 0) - u, c + Vector3(e * 9.0, 0, 0) + u, c + Vector3(e * 0.2, 0, 0) + u], m * -1.4, N1)
					for k in 4: bar(p, T, c + Vector3(e * 8.2, 0, 0) + u * (k * 0.5 - 0.88) + m * 0.05, c + Vector3(e * 8.2, 0, 0) + u * (k * 0.5 - 0.62) + m * 0.05, 0.9, m, HAZ)
	K.ring(pt, T, Vector3(-55, 0, z - 0.6), n, 10.0, 0.0, 9.0, 3.4, MT, false, 24)
	K.ring(pt, T, Vector3(-55, 0, z - 0.6), n, 9.0, 3.4, 6.6, 3.4, N1, false, 24)
	B.disc(pt, T, Vector3(-55, 0, z - 3.8), n, 6.6, Color8(26, 30, 36), 20)
	for i in 12: lamp(pt, T, Vector3(-55 + 7.8 * cos(TAU * i / 12.0), 7.8 * sin(TAU * i / 12.0), z - 4.1), n, 0.55, BLUE)

const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "7": "abc", "F": "afge"}
static func _digit(pt, T, ch: String, o: Vector3, u: Vector3, v: Vector3, n: Vector3, w: float, h: float, col: Color) -> void:      # stencil figures
	var L := {"a": [[0, 1], [1, 1]], "b": [[1, 1], [1, .5]], "c": [[1, .5], [1, 0]], "d": [[0, 0], [1, 0]], "e": [[0, .5], [0, 0]], "f": [[0, 1], [0, .5]], "g": [[0, .5], [1, .5]]}
	for k in SEG[ch]:
		var p: Array = L[k][0]
		var q: Array = L[k][1]
		var a: Vector3 = o + u * w * p[0] + v * h * p[1]
		var b: Vector3 = o + u * w * q[0] + v * h * q[1]
		var d := (b - a).normalized()
		bar(pt, T, a - d * 0.65, b + d * 0.65, 1.7, n, col)

static func _marks(S, T) -> void:
	var pt := M.part(S)
	for s: float in [-1.0, 1.0]:      # hull number on the upper flank, second bay
		var c := sec(70.0)
		var a := Vector3(0, s * c[0], c[2])
		var b := Vector3(0, s * c[1], c[3])
		var v := (a - b).normalized()
		var n := Vector3(1, 0, 0).cross(v).normalized()
		if n.y * s < 0.0: n = -n
		var u := Vector3(s, 0, 0)      # reads left to right from outside
		var o := Vector3(69.0 - s * 9.0, 0, 0) + b + v * 7.0 + n * 1.9
		_digit(pt, T, "0", o, u, v, n, 6.5, 13.0, WHT)
		_digit(pt, T, "1", o + u * 6.0, u, v, n, 6.5, 13.0, WHT)
		for q: Array in [[212.0, 200.0, 13.0]]:      # owner colour on the prongs
			var z0 := 13.4
			M.dpoly(pt, T, [Vector3(214, s * 18.0, z0), Vector3(204, s * 17.6, z0 + 1.2), Vector3(204, s * 26.4, z0 + 1.2), Vector3(214, s * 25.0, z0)], Color8(152, 152, 152), Vector3(0.1, 0, 1), true)
	pt = M.part(S)
	for s: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-208, s * 33, 28.7), Vector3(-226, s * 31.4, 26.4), Vector3(-226, s * 35.4, 26.4), Vector3(-208, s * 38.6, 28.7)], Color8(152, 152, 152), Vector3(-0.12, 0, 1), true)

# ------------------------------------------------------------ craft
static func _craft(S, T, st: Dictionary) -> void:
	var sl: float = st.get("slide", 0.0)
	var wave: Array = st.get("wave", [0, 0, 0, 0, 0, 0, 0])      # height of each pair above its floor
	for i in 7:
		if dopen(st, i) < 0.02: continue
		for s: float in [-1.0, 1.0]:
			var h: float = wave[i]
			var air := clampf(h / 9.0, 0.0, 1.0)
			var at := Vector3(bx(i) + 0.6 + h * 0.40, ty(s, bsl(st, i)) + s * h * 0.07, DECK + 2.15 + h)
			if gone(st, at): continue
			if st.has("anvils") and [i, s] in st.anvils:      # an Anvil can use any hangar
				var A2 = load(OS.get_environment("ANVIL"))
				var f0: int = S.size()
				A2.anvil(S, T, {"cargo": "", "legs": 1.0, "zs": 5.95})
				K.move(S, f0, Transform3D(Basis.IDENTITY, at))
				continue
			var X := Transform3D(Basis(Vector3(0, 1, 0), -0.10 * air), at)
			var P := D.PODL
			D.build(S, T, {"gear": 1.0 - air, "plume": clampf(h / 2.0, 0.0, 1.0), "tilt": 0.35 * air, "fine": st.get("fine", 0.0), "X": X})
	var hv: float = st.get("heavy", -1.0)
	if hv >= 0.0 and dopen(st, 7) > 0.5:
		var A = load(OS.get_environment("ANVIL"))
		var from: int = S.size()
		A.anvil(S, T, {"cargo": st.get("cargo", "mech"), "plume": 1.0} if hv > 0.5 else {"cargo": st.get("cargo", "mech"), "legs": 1.0, "zs": 5.95, "tz": 0.0})
		K.move(S, from, Transform3D(Basis.IDENTITY, Vector3(bx(7) + hv * 0.2, 0, DECK + 2.6 + maxf(hv - 3.2, 0.0))))
