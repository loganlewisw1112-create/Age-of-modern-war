extends RefCounted
## Office block for the three-truck raid (box_raid): 32 x 12.6 m, seven floors, front steps and glass double doors, rows of windows, open stairs at the right end, flat roof with a stair hut.
## World metres, x right, y toward the viewer, front wall on y 0, z up. States: shut, blown (doors and some windows gone), open (front and roof of the hut taken off to look in), dark (blown, power off), gone (rubble).
const P = preload("../place_kit.gd")
const M = P.M
const B = P.B
const R = P.R
const Z := Vector3(0, 0, 1)
const X0 := -16.0
const X1 := 16.0
const YB := -12.6
const G := 0.75        # ground floor above the forecourt
const FH := 3.6
const NF := 7
const TOP := G + FH * NF
const YP := -5.6       # wall between the front offices and the back
const WX := [-14.0, -11.2, -8.4, -5.6, -2.8, 0.0, 2.8, 5.6, 8.4, 12.6]
const PX := [-15.75, -12.6, -9.8, -7.0, -4.2, -1.4, 1.4, 4.2, 7.0, 10.3, 15.75]      # pillars between them
const WW := 1.9
const BROKEN := {0: [-8.4, -5.6, 5.6, 8.4], 1: [-11.2, -5.6, 5.6], 2: [-14.0, -8.4, 2.8, 8.4], 3: [-11.2, -8.4, 5.6], 4: [], 5: [], 6: []}
# stairs: front lane goes up to the right, landing, back lane comes back left
const SX0 := 10.2
const SX1 := 14.0
const NS := 10
const HUTX := 9.7
const HUTY := -3.7
static var PAN := B.ramp([[58, 60, 63], [82, 85, 88], [108, 111, 113], [131, 134, 135], [150, 153, 153], [176, 178, 177]])
static var PAN2 := B.ramp([[38, 42, 48], [54, 59, 66], [71, 77, 85], [88, 94, 103], [104, 110, 119], [130, 136, 144]])
static var OAK := B.ramp([[70, 54, 38], [98, 77, 55], [124, 99, 72], [145, 118, 88], [162, 134, 102], [186, 158, 124]])
static func zf(f: int) -> float:
	return G + FH * f
static func bake(S: Array, T: Dictionary, st: String) -> void:
	around(S, T)
	if st == "gone":
		rubble(S, T)
		return
	for f in NF:
		storey(S, T, f, st)
	roof(S, T, st)
	steps(S, T)
	canopy(S, T)

static func win(x: float, f: int, st: String) -> Dictionary:
	var gone: bool = st != "shut" and (BROKEN[f] as Array).has(x)
	var lit := 1.0 if st != "dark" and P.hs(x * 1.7, f + 2.0) > 0.52 else 0.0
	return {"u": x - X0 - WW * 0.5, "w": WW, "z0": 0.45 if f == 0 else 0.90, "z1": 2.70, "k": "hole" if gone else "win", "lit": 0.0, "on": lit, "bars": false, "rp": P.MT, "in": -1.0}
static func storey(S: Array, T: Dictionary, f: int, st: String) -> void:
	var z := zf(f)
	var op := st == "open"
	var o := {"z": z, "rb": PAN, "old": 0.25}
	for i in 4:      # floor in four pieces, so it can come down in pieces; the well of the stairs stays free
		var a := X0 + 8.0 * i
		if i < 3 or f == 0:
			P.slab(S, T, a, a + 8.0, YB, 0.0, z, 0.32, P.CON2, 1.4 if f > 0 else 0.9, 0.25)
		else:
			P.slab(S, T, a, SX0, YB, 0.0, z, 0.32, P.CON2, 0.0, 0.2)
			P.slab(S, T, SX0, X1, YB, -3.45, z, 0.32, P.CON2, 1.4, 0.2)
			P.slab(S, T, SX0, X1, -0.30, 0.0, z, 0.32, P.CON2, 0.0, 0.0)
	var h := FH - 0.32
	var rp: Array = [P.CON, P.ROOM2, P.ROOM, P.ROOM2, P.ROOM, P.ROOM2, P.ROOM][f]
	P.wall(S, T, Vector2(X0, YB), Vector2(X1, YB), h, 0.3, PAN, [], o)
	P.wall(S, T, Vector2(X0, 0), Vector2(X0, YB), h, 0.3, PAN, [], {"z": z, "rb": rp, "old": 0.1})
	var fr: Array = []
	for x: float in WX:
		if absf(x) < 3.0 and f == 0:
			if x == 0.0:
				fr.append({"u": -1.15 - X0, "w": 2.30, "z0": 0.0, "z1": 2.75, "k": "hole"})
		else:
			fr.append(win(x, f, st))
	if op:
		var cut := {"z": z, "cut": 0.28, "old": 0.0}
		P.wall(S, T, Vector2(X0, 0), Vector2(X1, 0), h, 0.3, rp, fr, cut.merged({"rb": PAN}))
		P.wall(S, T, Vector2(X1, YB), Vector2(X1, -5.0), h, 0.3, PAN, [], {"z": z, "rb": rp, "old": 0.2})
		P.wall(S, T, Vector2(X1, -5.0), Vector2(X1, 0), h, 0.3, PAN, [], cut.merged({"rb": rp}))
	else:
		P.wall(S, T, Vector2(X1, YB), Vector2(X1, 0), h, 0.3, PAN, [{"u": 3.0, "w": 1.6, "z0": 0.9, "z1": 2.7, "k": "win", "lit": 0.0, "bars": false, "rp": P.MT, "in": -1.0}], {"z": z, "rb": rp, "old": 0.3})
		P.wall(S, T, Vector2(X0, 0), Vector2(X1, 0), h, 0.3, rp, fr, {"z": z, "rb": PAN, "old": 0.25})
		for q: Dictionary in fr:
			if q.k == "win" and float(q.get("on", 0.0)) > 0.5:
				var u0: float = X0 + float(q.u)
				var u1: float = u0 + float(q.w)
				var a: float = z + float(q.z0)
				var b: float = z + float(q.z1)
				M.face(M.part(S, 0), T, [Vector3(u0, 0.014, a), Vector3(u1, 0.014, a), Vector3(u1, 0.014, b), Vector3(u0, 0.014, b)], Vector3(u0, -1, a), R.flat(AMBER.darkened(0.16 * P.hs(u0, f + 5.0))), {"edge": false})
		if f == 0:
			doors(S, T, st)
		if st != "shut":
			shards(S, T, f)
	face(S, T, f, op)
	# the wall behind the offices, with doors; columns in front of it
	var d: Array = []
	for x: float in [-11.6, -3.0, 5.4]:
		d.append({"u": x - X0, "w": 1.0, "z0": 0.0, "z1": 2.1, "k": "door", "ang": 0.0, "dp": OAK, "rp": P.MT})
	P.wall(S, T, Vector2(X0 + 0.15, YP), Vector2(X1 - 0.15, YP), h, 0.16, rp, d, {"z": z, "rb": rp, "old": 0.0})
	furnish(S, T, f, st)
	flights(S, T, f)
static func face(S: Array, T: Dictionary, f: int, op: bool) -> void:      # what stands proud of the front: floor band, sills, pillars
	var z := zf(f)
	var pt := M.part(S, 0)
	for i in 4:
		B.bx(pt, T, X0 - 0.16 + 8.08 * i, X0 - 0.16 + 8.08 * (i + 1), 0.15, 0.30, z - 0.34, z + 0.06, PAN2, 0.02)
	B.bx(pt, T, X1 + 0.15, X1 + 0.30, YB, 0.28, z - 0.34, z + 0.06, PAN2, 0.02)
	if op:
		return
	for x: float in PX:
		B.bx(M.part(S, 0), T, x - 0.16, x + 0.16, 0.14, 0.24, z + 0.06, z + FH - 0.34, P.CON, 0.02)
	for x: float in WX:
		if absf(x) > 3.0 or f > 0:
			B.bx(M.part(S, 0), T, x - WW * 0.5 - 0.06, x + WW * 0.5 + 0.06, 0.14, 0.27, z + (0.36 if f == 0 else 0.80), z + (0.45 if f == 0 else 0.89), P.CON, 0.01)
static func doors(S: Array, T: Dictionary, st: String) -> void:
	var pt := M.part(S, 0)
	for x: float in [-1.15, 1.09]:
		B.bx(pt, T, x, x + 0.06, -0.10, 0.10, G, G + 2.75, P.MT)
	B.bx(pt, T, -1.15, 1.15, -0.10, 0.10, G + 2.62, G + 2.75, P.MT)
	if st != "shut":
		return
	for s: float in [-1.0, 1.0]:
		leaf(M.part(S, 0), T, s)
const AMBER := Color(0.88, 0.55, 0.26)      # window with the light on: warm, not dazzling
static func leaf(pt: Dictionary, T: Dictionary, s: float, off := false) -> void:      # glass leaf in a steel frame, hinge on the outside
	var a := minf(s * 0.02, s * 1.08)
	var b := maxf(s * 0.02, s * 1.08)
	var g: Array = P.GL if off else R.flat(AMBER)
	B.bx(pt, T, a + 0.07, b - 0.07, -0.015, 0.015, G + 0.14, G + 2.52, g, 0.0, {"edge": false})
	for q: Array in [[a, a + 0.08, 0.02, 2.62], [b - 0.08, b, 0.02, 2.62], [a, b, 0.02, 0.16], [a, b, 2.50, 2.62], [a, b, 1.02, 1.09]]:
		B.bx(pt, T, q[0], q[1], -0.03, 0.03, G + float(q[2]), G + float(q[3]), P.MT, 0.005)
	B.rod(pt, T, Vector3(s * 0.16, 0.08, G + 0.75), Vector3(s * 0.16, 0.08, G + 1.55), 0.018, B.ST, 6)
static func shards(S: Array, T: Dictionary, f: int) -> void:
	var pt := M.part(S, 0)
	for x: float in BROKEN[f]:
		var a := zf(f) + (0.45 if f == 0 else 0.90)
		var b := zf(f) + 2.70
		for i in 11:
			var h := P.hs(x + i, f + 3.0)
			var u := x - WW * 0.5 + 0.06 + 0.17 * i
			var l := 0.08 + 0.26 * h
			var lo := i % 2 == 0
			M.dpoly(pt, T, [Vector3(u, 0.0, a if lo else b), Vector3(u + 0.17, 0.0, a if lo else b), Vector3(u + 0.17 * h, 0.0, a + l if lo else b - l)], Color(0.62, 0.72, 0.76, 0.75), Vector3(0, 1, 0))
		for i in 12:
			P.blot(pt, T, Vector3(x + 2.2 * (P.hs(i, x) - 0.5), 0.5 + 0.7 * P.hs(x, i), 0.01), Vector3(0.05, 0, 0), Vector3(0, 0.03, 0), Z, Color(0.7, 0.8, 0.84, 0.7), 4)
static func steps(S: Array, T: Dictionary) -> void:
	B.bx(M.part(S, 0), T, -3.4, 3.4, 0.15, 1.30, 0.0, G, P.CON, 0.02)
	for i in 4:
		B.bx(M.part(S, 0), T, -3.4, 3.4, 1.30 + 0.34 * i, 1.64 + 0.34 * i, 0.0, G - 0.15 * (i + 1), P.CON, 0.015)
	for x: float in [-3.25, 3.25]:
		var pt := M.part(S, 0)
		B.rod(pt, T, Vector3(x, 0.4, G + 0.95), Vector3(x, 1.35, G + 0.95), 0.028, P.MT, 6)
		B.rod(pt, T, Vector3(x, 1.35, G + 0.95), Vector3(x, 2.75, 1.05), 0.028, P.MT, 6)
		B.rod(pt, T, Vector3(x, 0.4, G), Vector3(x, 0.4, G + 0.95), 0.022, P.MT, 5)
		B.rod(pt, T, Vector3(x, 1.35, G), Vector3(x, 1.35, G + 0.95), 0.022, P.MT, 5)
		B.rod(pt, T, Vector3(x, 2.75, 0.0), Vector3(x, 2.75, 1.05), 0.022, P.MT, 5)
static func canopy(S: Array, T: Dictionary) -> void:
	B.bx(M.part(S, 0), T, -3.0, 3.0, 0.15, 1.55, G + 2.95, G + 3.12, PAN2, 0.02)
	for x: float in [-2.8, 2.8]:
		B.rod(M.part(S, 0), T, Vector3(x, 1.45, G + 3.0), Vector3(x, 0.2, G + 3.95), 0.022, P.MT, 5)
static func flights(S: Array, T: Dictionary, f: int) -> void:      # from this floor to the next one (or to the hut)
	var z := zf(f)
	var r := FH * 0.5 / NS
	var w := (SX1 - SX0) / NS
	P.stairs(S, P.fr(T, Vector3(SX1, -2.65, z + FH * 0.5), PI), NS, w, r, 1.40, P.CON, false)
	B.bx(M.part(S, 0), T, SX1, X1 - 0.16, -3.40, -0.35, z + FH * 0.5 - 0.16, z + FH * 0.5, P.CON2)
	P.stairs(S, P.fr(T, Vector3(SX0, -1.05, z), 0.0), NS, w, r, 1.40, P.CON, false)
	var pt := M.part(S, 0)
	var a := Vector3(SX0 + 0.1, -1.80, z + 1.0)
	var b := Vector3(SX1, -1.80, z + FH * 0.5 + 0.95)
	B.rod(pt, T, a, b, 0.025, P.MT, 5)
	for i in 5:
		var q := a.lerp(b, i / 4.0)
		B.rod(pt, T, q, q - Z * 0.95, 0.016, P.MT, 4)
	if f > 0:      # rail along the well
		B.rod(pt, T, Vector3(SX0 + 0.05, -1.80, z + 1.0), Vector3(SX0 + 0.05, -1.80, z), 0.02, P.MT, 5)

const KIT := [      # floor, what, x, y, turn
	[0, "counter", -0.1, -4.75, 0.0], [0, "sofa", -14.9, -4.2, 0.0], [0, "sofa", -13.4, -5.05, PI / 2], [0, "plant", -15.3, -1.2, 0.0], [0, "plant", 9.1, -5.0, 0.0], [0, "table", -13.4, -3.9, 0.3], [0, "plant", -3.6, -5.05, 0.0], [0, "shelf", -7.4, -5.25, PI / 2], [0, "locker", 3.6, -5.25, PI / 2],
	[1, "desk", -14.4, -4.7, -PI / 2], [1, "desk", -8.8, -4.8, -PI / 2], [1, "desk", -6.2, -4.8, -PI / 2], [1, "table", 0.6, -4.7, PI / 2], [1, "locker", 3.2, -5.25, PI / 2], [1, "rack", 8.2, -5.1, PI / 2], [1, "rack", 8.9, -5.1, PI / 2], [1, "plant", -15.4, -0.9, 0.0],
	[2, "rack", -15.2, -5.1, PI / 2], [2, "rack", -14.5, -5.1, PI / 2], [2, "desk", -9.1, -4.8, -PI / 2], [2, "desk", -6.4, -4.8, -PI / 2], [2, "desk", 0.4, -4.8, -PI / 2], [2, "shelf", 3.4, -5.25, PI / 2], [2, "plant", 9.1, -5.0, 0.0],
	[3, "table", -8.4, -4.6, PI / 2], [3, "sofa", -14.6, -5.0, PI / 2], [3, "desk", -0.6, -4.8, -PI / 2], [3, "shelf", 3.0, -5.25, PI / 2], [3, "locker", 8.6, -5.25, PI / 2], [3, "plant", -15.4, -0.9, 0.0],
	[4, "desk", -14.2, -4.8, -PI / 2], [4, "desk", -8.2, -4.8, -PI / 2], [4, "rack", -5.2, -5.1, PI / 2], [4, "desk", 0.0, -4.8, -PI / 2], [4, "desk", 2.8, -4.8, -PI / 2], [4, "locker", 8.4, -5.25, PI / 2],
	[5, "shelf", -14.4, -5.25, PI / 2], [5, "table", -7.6, -4.6, PI / 2], [5, "sofa", 0.2, -5.0, PI / 2], [5, "plant", 2.2, -5.0, 0.0], [5, "desk", 8.2, -4.8, -PI / 2], [5, "plant", -15.4, -0.9, 0.0],
	[6, "sofa", -14.6, -5.0, PI / 2], [6, "desk", -8.4, -4.8, -PI / 2], [6, "shelf", -5.4, -5.25, PI / 2], [6, "table", 0.8, -4.6, PI / 2], [6, "rack", 3.8, -5.1, PI / 2], [6, "plant", 8.9, -5.0, 0.0]]
static func furnish(S: Array, T: Dictionary, f: int, _st: String) -> void:
	var z := zf(f)
	for q: Array in KIT:
		if q[0] != f:
			continue
		var F := P.fr(T, Vector3(q[2], q[3], z), q[4])
		match q[1]:
			"counter":
				B.bx(M.part(S, 0), F, -1.6, 1.6, -0.28, 0.28, 0.0, 1.05, OAK, 0.02)
				B.bx(M.part(S, 0), F, -1.7, 1.7, -0.34, 0.38, 1.05, 1.11, P.CON2, 0.01)
			"sofa": P.sofa(S, F, 1.9, P.BLU)
			"table":
				P.table(S, F, 2.2 if f > 0 else 1.0, 0.9, 0.76 if f > 0 else 0.45, OAK)
				if f > 0:
					for i in 3:
						P.chair(S, M.sub(F, Vector3(0.72, -0.7 + 0.7 * i, 0), PI), P.BK)
			"desk":
				P.desk(S, F, 1.8, 2)
				P.chair(S, M.sub(F, Vector3(-0.75, 0.1, 0), 0.2), P.BK)
			"rack": P.rack(S, F, 2.0)
			"shelf": P.shelf(S, F, 1.9, 2.0, 3.0 + f)
			"locker": P.locker(S, F, 4, P.MT)
			"plant":
				var pt := M.part(S, 0)
				M.cyl(pt, F, Vector3(0, 0, 0.22), Z, 0.20, 0.22, 10, P.CON2, P.NE)
				for i in 9:
					var a := i * 2.4
					M.dpoly(pt, F, [Vector3(0, 0, 0.4), Vector3(cos(a) * 0.3 - sin(a) * 0.09, sin(a) * 0.3 + cos(a) * 0.09, 0.85 + 0.05 * i), Vector3(cos(a) * 0.46, sin(a) * 0.46, 0.95 + 0.07 * i), Vector3(cos(a) * 0.3 + sin(a) * 0.09, sin(a) * 0.3 - cos(a) * 0.09, 0.85 + 0.05 * i)], P.col(P.LEAF, 2 + i % 3), Vector3(0, 0.6, 0.8))

static func roof(S: Array, T: Dictionary, st: String) -> void:
	var z := TOP
	var op := st == "open"
	for i in 4:
		var a := X0 + 8.0 * i
		if i < 3:
			P.slab(S, T, a, a + 8.0, YB, 0.0, z, 0.32, P.CON2, 2.3, 0.7)
		else:
			P.slab(S, T, a, SX0, YB, 0.0, z, 0.32, P.CON2, 0.0, 0.3)
			P.slab(S, T, SX0, X1, YB, -3.45, z, 0.32, P.CON2, 2.3, 0.5)
			P.slab(S, T, SX0, X1, -0.30, 0.0, z, 0.32, P.CON2, 0.0, 0.0)
	var c := {"z": z, "old": 0.2, "rb": PAN}
	P.wall(S, T, Vector2(X0, YB), Vector2(X1, YB), 0.7, 0.28, PAN, [], c)
	P.wall(S, T, Vector2(X1, YB), Vector2(X1, 0), 0.7, 0.28, PAN, [], c)
	P.wall(S, T, Vector2(X0, 0), Vector2(X0, YB), 0.7, 0.28, PAN, [], c)
	P.wall(S, T, Vector2(X0, 0), Vector2(HUTX if not op else X1, 0), 0.7, 0.28, PAN, [], c)
	for i in 4:
		B.bx(M.part(S, 0), T, X0 - 0.16 + 8.08 * i, X0 - 0.16 + 8.08 * (i + 1), -0.18, 0.30, z + 0.68, z + 0.80, PAN2, 0.02)
	# the hut over the stairs
	var o := {"z": z, "old": 0.4, "rb": PAN}
	var k := {"z": z, "old": 0.0, "cut": 0.45, "rb": PAN}
	P.wall(S, T, Vector2(HUTX, HUTY), Vector2(X1, HUTY), 2.6, 0.2, P.CON, [], o)
	P.wall(S, T, Vector2(HUTX, 0), Vector2(HUTX, HUTY), 2.6, 0.2, P.CON, [{"u": 2.05, "w": 1.2, "z0": 0.0, "z1": 2.2, "k": "door" if st == "shut" else "hole", "ang": 0.0, "dp": P.MT, "rp": P.MT}], o)
	if not op:
		P.wall(S, T, Vector2(X1, HUTY), Vector2(X1, 0), 2.6, 0.2, P.CON, [], o)
		P.wall(S, T, Vector2(HUTX, 0), Vector2(X1, 0), 2.6, 0.2, P.CON, [{"u": 2.4, "w": 1.9, "z0": 0.9, "z1": 2.0, "k": "win", "lit": 0.0, "bars": false, "rp": P.MT, "in": -1.0}], o)
		B.bx(M.part(S, 0), T, HUTX - 0.2, X1 + 0.2, HUTY - 0.2, 0.2, z + 2.6, z + 2.78, P.CON2, 0.02)
	else:
		P.wall(S, T, Vector2(X1, HUTY), Vector2(X1, 0), 2.6, 0.2, P.CON, [], k)
	for q: Array in [[-1.0, -10.9], [1.4, -10.9]]:      # air handlers at the back
		B.bx(M.part(S, 0), T, q[0] - 0.8, q[0] + 0.8, q[1] - 0.6, q[1] + 0.6, z + 0.12, z + 0.95, P.WHT, 0.02)
	P.under(S, T, Vector3(0.2, -10.8, z), 2.6, 1.0)
	for i in 3:
		B.bx(M.part(S, 0), T, -3.0 + 0.95 * i, -2.2 + 0.95 * i, -8.9, -8.1, z, z + 0.34, P.CON, 0.02)

## Forecourt and street. Nothing solid stands where trucks or robots go.
const POSTS := [Vector2(-18.4, -1.4), Vector2(18.6, -1.2), Vector2(-14.0, 33.0), Vector2(16.0, 33.0), Vector2(-37.0, 12.0), Vector2(37.0, 8.0)]
static func around(S: Array, T: Dictionary) -> void:
	for i in POSTS.size():
		var p: Vector2 = POSTS[i]
		var pt := M.part(S, 0)
		var s := -1.0 if p.x < 0.0 else 1.0
		M.cyl(pt, T, Vector3(p.x, p.y, 0.12), Z, 0.20, 0.12, 8, P.CON2, P.NE)
		B.rod(pt, T, Vector3(p.x, p.y, 0.2), Vector3(p.x, p.y, 5.4), 0.055, P.MT, 7)
		B.rod(pt, T, Vector3(p.x, p.y, 5.4), Vector3(p.x - s * 0.9, p.y, 5.65), 0.040, P.MT, 6)
		B.bx(pt, T, p.x - s * 0.9 - 0.32, p.x - s * 0.9 + 0.32, p.y - 0.11, p.y + 0.11, 5.58, 5.70, P.BK, 0.01)
		B.bx(pt, T, p.x - s * 0.9 - 0.28, p.x - s * 0.9 + 0.28, p.y - 0.09, p.y + 0.12, 5.55, 5.60, R.flat(Color(1.0, 0.88, 0.60)), 0.0, {"edge": false})
	_planter(S, T, Vector3(-17.4, -9.4, 0), 1.8)
	_planter(S, T, Vector3(17.6, -3.2, 0), 1.6)
	for q: Array in [[-19.4, -15.4, 5.6, 1.0], [19.2, -10.6, 6.4, 4.0], [19.8, -5.4, 5.0, 7.0], [-40.5, 2.0, 6.2, 2.0], [-40.0, 20.0, 5.4, 5.0], [40.0, -4.5, 5.8, 3.0], [-24.0, 36.0, 6.0, 8.0], [27.0, 34.0, 6.0, 6.0]]:
		P.tree(S, T, Vector3(q[0], q[1], 0), q[2], q[3])
	for q: Array in [[-17.6, -14.2, 0.8], [18.0, -7.4, 0.7], [18.4, -13.4, 0.9], [-38.8, 9.0, 0.8], [2.0, 35.0, 0.9], [-8.0, 36.0, 0.8]]:
		P.bush(S, T, Vector3(q[0], q[1], 0), q[2], float(q[0]), P.LEAF)
static func _planter(S: Array, T: Dictionary, c: Vector3, l: float) -> void:
	B.bx(M.part(S, 0), T, c.x - l * 0.5, c.x + l * 0.5, c.y - 0.42, c.y + 0.42, 0.0, 0.55, P.CON, 0.03)
	for i in 3:
		P.bush(S, T, c + Vector3((i - 1) * l * 0.30, 0, 0.42), 0.42, c.x + i, P.LEAF)
static func rubble(S: Array, T: Dictionary) -> void:
	steps(S, T)
	for q: Array in [[-13.0, -3.0, 3.6, 60], [13.0, -3.0, 3.6, 60], [-12.0, -10.0, 4.0, 50], [12.0, -10.0, 4.0, 50], [-11.0, -3.0, 3.6, 60], [-6.0, -2.0, 4.0, 70], [-1.0, -2.6, 4.0, 70], [4.6, -2.0, 4.0, 70], [10.0, -2.6, 3.8, 60], [-9.0, 1.6, 2.6, 34], [0.6, 3.6, 2.6, 30], [8.0, 1.8, 2.8, 34], [-4.0, 2.0, 2.4, 30], [-3.0, -8.0, 4.5, 60], [7.0, -8.0, 4.5, 60]]:
		P.rubble(S, T, Vector3(q[0], q[1], 0), q[2], q[3], float(q[0]) + 20.0)
	for i in 64:      # floors and wall panels lying across each other
		var h := P.hs(i, 21.0)
		var w := P.hs(i, 33.0)
		var c := Vector3(-15.0 + 30.0 * fposmod(i * 0.382, 1.0), -11.5 + 12.5 * w, 0.35 + 3.6 * h * (1.0 - absf(w - 0.5)) * (1.0 - absf(-15.0 + 30.0 * fposmod(i * 0.382, 1.0)) / 19.0))
		var b := Basis(Vector3(P.hs(i, 5.0) - 0.5, P.hs(i, 6.0) - 0.5, 0.15).normalized(), 0.25 + 0.5 * P.hs(i, 7.0)) * Basis(Z, TAU * P.hs(i, 8.0))
		slabx(S, Transform3D(b, c), Vector3(1.2 + 1.3 * h, 0.8 + 0.8 * w, 0.13), PAN if i % 3 else P.CON2)
	for i in 10:      # stumps of columns and bent steel
		var x := -14.4 + 3.2 * i
		var h := 0.8 + 2.2 * P.hs(i, 4.0)
		var y := -1.0 - 7.0 * P.hs(i, 9.0)
		B.bx(M.part(S, 0), T, x - 0.22, x + 0.22, y - 0.22, y + 0.22, 0.0, h, P.CON, 0.05)
		for k in 3:
			B.rod(M.part(S, 0), T, Vector3(x - 0.12 + 0.12 * k, y, h), Vector3(x - 0.3 + 0.35 * k * P.hs(i, k), y + 0.3 * (P.hs(k, i) - 0.5), h + 0.5 + 0.5 * P.hs(k, i + 3.0)), 0.016, P.RU, 4)

static func slabx(S: Array, X: Transform3D, h: Vector3, rp: Array) -> void:      # a loose slab, any way up
	var Q: Array = []
	B.bx(M.part(Q, 0), M.sub(M.pose(Vector2.ZERO, 0.0), Vector3.ZERO), -h.x, h.x, -h.y, h.y, -h.z, h.z, rp, 0.02)
	for p: Dictionary in Q:
		var q := M.part(S, 0)
		q.sum = X.basis * (p.sum as Vector3) + X.origin * float(p.n)
		q.n = p.n
		for f: Dictionary in p.f:
			f.w = X * (f.w as PackedVector3Array)
			f.n = X.basis * (f.n as Vector3)
			f.c = X * (f.c as Vector3)
			q.f.append(f)

const RR := 27.0      # the road round the forecourt: middle line, about 0, -4
static func paint() -> Array:
	var ring: Array = []
	for i in 25:
		var a := -PI * 0.5 + PI * i / 24.0
		ring.append([RR * sin(a), -4.0 + RR * cos(a)])
	var road: Array = [[-RR, -90], [-RR, -40], [-RR, -14]] + ring + [[RR, -14], [RR, -40], [RR, -90]]
	var yard: Array = [[-21, -14], [21, -14]]
	for i in 13:
		var a := PI * 0.5 - PI * i / 12.0
		yard.append([21.4 * sin(a), -4.0 + 21.4 * cos(a)])
	return [{"k": "base", "c": [104, 116, 98], "d": [90, 102, 86], "l": [118, 130, 110], "grass": 0.6},
		{"k": "poly", "p": yard, "c": [136, 136, 131, 235], "soft": 0.15},
		{"k": "line", "p": [[-3, 3], [-1, 12], [0, 20]], "w": 7.0, "c": [148, 147, 141, 200], "soft": 0.2},
		{"k": "line", "p": road, "w": 13.6, "c": [150, 148, 140, 235], "soft": 0.10}, {"k": "line", "p": road, "w": 12.2, "c": [72, 74, 76, 250], "soft": 0.08, "rough": false},
		{"k": "tracks", "p": road, "w": 3.2, "c": [52, 53, 55, 90]},
		{"k": "spot", "x": -6, "y": 12, "r": 1.6, "c": [118, 118, 112, 80]}, {"k": "spot", "x": 9, "y": 9, "r": 1.3, "c": [118, 118, 112, 80]}]
static func lamps(st: String) -> Array:
	var o: Array = []
	for i in POSTS.size():
		var p: Vector2 = POSTS[i]
		o.append({"x": p.x - (-0.9 if p.x < 0.0 else 0.9), "y": p.y + 0.4, "r": 10.0 if i > 1 else 8.0, "a": 0.62})
	if st == "open":
		for f in NF:
			o.append({"room": [X0 + 0.16, X1 - 0.16, YP + 0.1, 0.0, zf(f), 0.62], "a": 0.95 - 0.05 * (f % 2), "left": true})
	if st in ["shut", "blown", "open"]:
		o.append({"x": 0.0, "y": 2.6, "r": 5.0, "a": 0.7})
	return o
