extends "control.gd"
## The bridge of the war frigate, between the two legs of the Gate. Ship metres as in control.gd: x fore and aft (bow +), v out to port (y = -v), z up.
## Three levels: battle room (no windows), main bridge (glass all round the front, two storeys high), admiral's deck (balcony over its rear half). Lifts run in the legs.
## Scenes: "bridge" (cut open), "bmain" (behind the captain), "bhelm", "bstar", "bbattle", "badm", "bcabin", "bgate" (legs cut open), "bout" / "bhalf" / "bshut" (lids); "bchk_*" for the collision check.
const ZB := 70.9      # battle room
const Z1 := 75.2      # helm, in the nose
const Z2 := 76.0      # main bridge
const ZA := 81.4      # admiral's deck
const CX := -169.4    # captain
const TW := 1.15      # wall thickness
const LX := -175.7    # middle of the lift doors
const XS := -166.0    # step between helm and main bridge
const BX := -173.0    # front edge of the admiral's deck
const PX := -184.4    # front wall of the cabin and the briefing room
const PV := 3.6
static var CUT := 99.0      # nothing further to starboard than this is built
static var EDGE := false      # pale cut edges on the walls, only where a picture is cut open
static var WOOD := B.ramp([[38, 26, 18], [62, 43, 30], [88, 62, 44], [110, 80, 58], [130, 98, 74], [164, 130, 102]])
static var NAVY := B.ramp([[16, 22, 36], [26, 36, 58], [38, 52, 82], [50, 68, 104], [64, 84, 124], [96, 118, 158]])
static var HOL := B.ramp([[22, 74, 104], [38, 112, 150], [62, 150, 192], [96, 184, 222], [138, 212, 240], [196, 238, 252]])
static var BLK := B.ramp([[24, 26, 30], [38, 41, 47], [54, 58, 66], [70, 75, 84], [88, 94, 104], [124, 131, 142]])
static var LAND := B.ramp([[52, 44, 32], [84, 72, 54], [118, 102, 78], [148, 130, 102], [174, 156, 126], [208, 192, 164]])

# ------------------------------------------------------------ shape of the block
static func hexa(z: float, t: float) -> Array:      # its six corners at height z, t metres inside the skin
	var i := 0
	while i < 2 and z > F.BR[i + 1][0]: i += 1
	var f: float = (z - F.BR[i][0]) / (F.BR[i + 1][0] - F.BR[i][0])
	var l: Array = []
	for k in 7: l.append(lerpf(F.BR[i][k], F.BR[i + 1][k], f))
	return F.lev([z, l[1] - t, l[2] + t, l[3] - t * 0.55, l[4] - t, l[5] - t * 0.9, 0.0])
static func hw(x: float, z: float, t := TW) -> float:      # half width of the inside
	var p := hexa(z, t)
	var a: Vector3 = p[1]
	var m: Vector3 = p[2]
	var e: Vector3 = p[3]
	return lerpf(a.y, m.y, clampf((a.x - x) / (a.x - m.x), 0, 1)) if x > m.x else lerpf(m.y, e.y, clampf((m.x - x) / (m.x - e.x), 0, 1))
static func area(z: float, t: float, x0: float, x1: float, v0: float, v1: float) -> PackedVector3Array:
	var w := PackedVector3Array(hexa(z, t))
	for h: Array in [[X, x1], [-X, -x0], [N, -v0], [-N, v1]]: w = BL.side(w, h[0], h[1], false)
	return w
static func deck(S, zt: float, x0: float, x1: float, v0: float, v1: float, th := 0.45, a := [], c := []) -> void:      # floor that follows the walls
	var pt := M.part(S)
	var w := area(zt, TW - 0.25, x0, x1, v0, v1)
	if w.size() < 3: return
	K.fc(pt, T, Array(w), Vector3(-175, 0, zt - 5), H.WD)
	K.fc(pt, T, Array(w).map(func(p): return p - UP * th), Vector3(-175, 0, zt + 5), H.WL)
	for i in w.size(): K.fc(pt, T, [w[i], w[(i + 1) % w.size()], w[(i + 1) % w.size()] - UP * th, w[i] - UP * th], Vector3(-175, 0, zt), I.SEC if EDGE else H.WD)
	var g := 1.6
	for i in range(int(floor(x0 / g)), int(ceil(x1 / g))):
		for j in range(int(floor(-v1 / g)), int(ceil(-v0 / g))):
			var e := w
			for h: Array in [[X, (i + 1) * g - 0.015], [-X, -(i * g + 0.015)], [N, (j + 1) * g - 0.015], [-N, -(j * g + 0.015)]]: if e.size() > 2: e = BL.side(e, h[0], h[1], false)
			if e.size() > 2: K.fc(pt, T, Array(e).map(func(p): return p + UP * 0.012), Vector3(-175, 0, zt - 5), (c if c.size() else CAS) if (i + j) % 2 else (a if a.size() else CAR))
static func quad(i: int, j: int, z0: float, z1: float, t: float) -> Array:
	var a := hexa(z0, t)
	var e := hexa(z1, t)
	return [a[j], a[(j + 1) % 6], e[(j + 1) % 6], e[j]]
static func wall(S, j: int, z0: float, z1: float, rows: int, kind := 1, u0 := 0.0, u1 := 1.0) -> void:      # panelled inside of one side of the block
	var pt := M.part(S)
	var q := quad(0, j, z0, z1, TW)
	q = [F.bl(q, u0, 0), F.bl(q, u1, 0), F.bl(q, u1, 1), F.bl(q, u0, 1)]
	var n := -F.bn(q)
	K.fc(pt, T, q, (q[0] + q[2]) * 0.5 - n * 5.0, H.WD)
	K.fc(pt, T, q.map(func(p): return p - n * 0.45), (q[0] + q[2]) * 0.5 + n * 5.0, H.WD)
	for e: Array in [[0, 1], [1, 2], [2, 3], [3, 0]]: K.fc(pt, T, [q[e[0]], q[e[1]], q[e[1]] - n * 0.45, q[e[0]] - n * 0.45], (q[0] + q[2]) * 0.5, I.SEC if EDGE else H.WD)
	var m := maxi(1, int(round((q[1] - q[0]).length() / 2.4)))
	for i in m:
		for k in rows:
			var P := [F.bl(q, (i + 0.012) / m, (k + 0.015) / rows), F.bl(q, (i + 0.988) / m, (k + 0.015) / rows), F.bl(q, (i + 0.988) / m, (k + 0.985) / rows), F.bl(q, (i + 0.012) / m, (k + 0.985) / rows)]
			K.pl(pt, T, P, n, 0.06, 0.04, H.WL if (i * 3 + k + j) % 5 else H.SHUT, 0.0, false)
			if kind and (i * 2 + k * 3 + j) % 4 == 0:      # vent
				for y in 5: strip(pt, P[0].lerp(P[3], 0.4 + y * 0.06).lerp(P[1].lerp(P[2], 0.4 + y * 0.06), 0.25) + n * 0.065, P[0].lerp(P[3], 0.4 + y * 0.06).lerp(P[1].lerp(P[2], 0.4 + y * 0.06), 0.75) + n * 0.065, 0.07, n, Color8(26, 29, 34))
static func windows(S, sides := [5, 0, 1, 9]) -> void:      # frames, glass, sill and head; 9 = the slanted panes above
	for w: Array in F.WIN:
		var j: int = 9 if w[0] == 2 else w[1]
		if not j in sides: continue
		var q := F.bq(w[0], w[1])
		var n := F.bn(q)
		var pt := M.part(S)
		for e: Array in [[w[3], 1.0], [w[4], -1.0]]:      # sill and head, from the skin to the inside wall
			var a: Vector3 = F.bl(q, w[5] - 0.01, e[0])
			var c: Vector3 = F.bl(q, w[6] + 0.01, e[0])
			K.fc(pt, T, [a, c, c - n * TW, a - n * TW], F.bl(q, 0.5, e[0] - e[1] * 0.3) - n * 0.5, H.SHUT)
			post(pt, a - n * 0.45, c - n * 0.45, 0.17, 0.13)
		for k in w[2] + 1:
			var u: float = F.wu(w, k)
			var a: Vector3 = F.bl(q, u, w[3]) - n * 0.45
			var c: Vector3 = F.bl(q, u, w[4]) - n * 0.45
			var d := (c - a).normalized()
			F.blk(pt, T, a, d.cross(n).normalized() * 0.11, n * 0.24, c - a, H.WD, 1.0)
		var gp := M.part(S)
		for k in w[2]:
			var u0: float = F.wu(w, k) + 0.012
			var u1: float = F.wu(w, k + 1) - 0.012
			for s: float in [1.0, -1.0]: glass(gp, [F.bl(q, u0, w[3] + 0.02) - n * 0.4, F.bl(q, u1, w[3] + 0.02) - n * 0.4, F.bl(q, u1, w[4] - 0.02) - n * 0.4, F.bl(q, u0, w[4] - 0.02) - n * 0.4], n * s)
static func ceil_(S, z: float, x0: float, x1: float, v0: float, v1: float, n := 5) -> void:
	var pt := M.part(S)
	var w := area(z, TW - 0.2, x0, x1, v0, v1)
	K.fc(pt, T, Array(w), Vector3(-175, 0, z + 5), H.WD)
	for k in n:
		var v := lerpf(v0, v1, (k + 0.5) / n)
		var a := x0 + 0.6
		var e := x1 - 0.6
		while a < e and hw(a, z) < absf(v) + 0.6: a += 0.5
		while e > a and hw(e, z) < absf(v) + 0.6: e -= 0.5
		if e - a > 3.0:
			b(pt, a, e, v + 0.9, v + 1.15, z - 0.22, z, H.WL, 0.02)
			BA.lamps(pt, a + 0.3, e, v, z - 0.16)

# ------------------------------------------------------------ people and desks; what is cut away is not built
static func cut(v: float) -> bool: return v < -CUT
static func per(S, x: float, v: float, z: float, yaw: float, k: String, col: Array, cap := false) -> void: if not cut(v): op(S, x, v, z, yaw, k, shirt(col), cap)
static func seat(S, x: float, v: float, z: float, yaw: float, kinds: Array, sd: int, k: String, col: Array, wide := 2.4, cap := false) -> void:      # desk, chair and the person at it
	if cut(v - wide * 0.5): return
	mark("desks", S)
	console(S, x, v, z, yaw, "", kinds, sd, GRN, wide, true)
	chair(S, x - cos(yaw) * 0.05, v + sin(yaw) * 0.05, z, yaw)
	op(S, x, v, z, yaw, k, shirt(col), cap)
static func guard(S, x: float, v: float, z: float, yaw: float) -> void:
	if cut(v): return
	np += 1
	mark("robot %d" % np, S)
	H.bot(S, q(x, v, z), yaw)
	mark("things", S)
static func disc(pt, x: float, v: float, z0: float, z1: float, r: float, rp: Array, n := 32) -> void: rod(pt, q(x, v, z0), q(x, v, z1), r, rp, n)
static func lit(pt, x: float, v: float, z: float, r: float, w: float, col: Color, up := true) -> void:      # lit ring, flat or round the edge
	for k in 40:
		var a := TAU * k / 40.0
		var e := TAU * (k + 1) / 40.0
		if up: strip(pt, q(x + cos(a) * r, v + sin(a) * r, z), q(x + cos(e) * r, v + sin(e) * r, z), w, UP, col)
		else: strip(pt, q(x + cos(a) * r, v + sin(a) * r, z), q(x + cos(e) * r, v + sin(e) * r, z), w, Vector3(cos(a), -sin(a), 0), col)
static func flight(pt, x0: float, z0: float, x1: float, z1: float, v0: float, v1: float) -> void:      # open steel stairs along the ship
	var n := int(round(absf(z1 - z0) / 0.2))
	var d := (x1 - x0) / n
	for k in n:
		var x := x0 + d * k
		var z := lerpf(z0, z1, float(k + 1) / n)
		b(pt, minf(x, x + d) , maxf(x, x + d) + 0.02, v0 + 0.06, v1 - 0.06, z - 0.05, z, H.DKP, 0.0)
		strip(pt, q(x + d * 0.12, v0 + 0.1, z), q(x + d * 0.12, v1 - 0.1, z), 0.05, UP, F.HAZ)
	for v: float in [v0, v1]:
		F.blk(pt, T, q((x0 + x1) * 0.5, v, (z0 + z1) * 0.5 - 0.26), Vector3(0, 0.05, 0), Vector3((x1 - x0) * 0.5, 0, (z1 - z0) * 0.5), UP * 0.30, I.YEL, 1.0)
		for k in 6: rod(pt, q(lerpf(x0, x1, k / 5.0), v, lerpf(z0, z1, k / 5.0)), q(lerpf(x0, x1, k / 5.0), v, lerpf(z0, z1, k / 5.0) + 1.0), 0.024, I.YEL, 6)
		for h: float in [0.52, 1.0]: rod(pt, q(x0, v, z0 + h), q(x1, v, z1 + h), 0.026, I.YEL, 6)
static func bigscreen(pt, c: Vector3, u: Vector3, up: Vector3, w: float, h: float, kind: String, sd: int) -> void:      # c = middle
	var n := up.cross(u).normalized()
	K.pl(pt, T, [c - u * (w * 0.5 + 0.08) - up * (h * 0.5 + 0.08) - n * 0.10, c + u * (w * 0.5 + 0.08) - up * (h * 0.5 + 0.08) - n * 0.10, c + u * (w * 0.5 + 0.08) + up * (h * 0.5 + 0.08) - n * 0.10, c - u * (w * 0.5 + 0.08) + up * (h * 0.5 + 0.08) - n * 0.10], n, 0.10, 0.03, SEAT, 0.0, false)
	scr(pt, c - u * w * 0.5 - up * h * 0.5, u, up, w, h, kind, sd)

# ------------------------------------------------------------ pictures made of light
static func holo(S, n0: int) -> void:
	for i in range(n0, S.size()):
		for f in S[i].f:
			f.rp = HOL
			f["nocast"] = true
			f.team = false
		S[i].dec = []
static func shipmodel(S, k: float, at: Vector3, light := true) -> void:      # the ship itself, shrunk
	var n0: int = S.size()
	F.build(S, T, {"door": 0.0, "thrust": 0.0, "ships": false, "brg": 1.0})
	if light: holo(S, n0)
	else: for i in range(n0, S.size()): S[i].dec = []
	shrink(S, n0, k, at, Vector3(0, 0, 0))
static func ball(pt, c: Vector3, r: float, col: Color, th: float, m := 6) -> void:      # planet drawn with thin rings
	for i in range(1, m):
		var a := PI * i / m
		var z := cos(a) * r
		var s := sin(a) * r
		for k in 28:
			var e := TAU * k / 28.0
			var g := TAU * (k + 1) / 28.0
			B.rod(pt, T, c + Vector3(cos(e) * s, sin(e) * s, z), c + Vector3(cos(g) * s, sin(g) * s, z), th, HOL, 4)
	for j in m:
		var o := PI * j / m
		for k in 28:
			var e := TAU * k / 28.0
			var g := TAU * (k + 1) / 28.0
			B.rod(pt, T, c + Vector3(cos(o) * cos(e), sin(o) * cos(e), sin(e)) * r, c + Vector3(cos(o) * cos(g), sin(o) * cos(g), sin(g)) * r, th, HOL, 4)
static func arrow(pt, p: Array, col: Color, w: float, n := UP) -> void:
	for k in p.size() - 1: strip(pt, p[k], p[k + 1], w, n, col)
	var d: Vector3 = (p[-1] - p[-2]).normalized()
	var s := d.cross(n) * w * 2.4
	poly(pt, [p[-1] - s, p[-1] + s, p[-1] + d * w * 4.0], n, col)

# ------------------------------------------------------------ main bridge
static func helm(S) -> void:      # pilot and co-pilot: stick in the right hand, power levers in the left
	for s: float in [1.0, -1.0]:
		var v := s * 1.45
		if cut(v): continue
		mark("desks", S)
		console(S, -162.4, v, Z1, 0.0, "", ["ship", "helm", "graph"], 90 + int(s), GRN, 2.7, true)
		var pt := M.part(S)
		b(pt, -162.72, -162.12, v - 0.32, v + 0.32, Z1 + 0.385, Z1 + 0.445, SEAT, 0.03)      # pilot seat: high wings, arms for stick and levers
		b(pt, -162.86, -162.72, v - 0.30, v + 0.30, Z1 + 0.42, Z1 + 1.16, SEAT, 0.04)
		disc(pt, -162.45, v, Z1, Z1 + 0.40, 0.10, I.STL, 12)
		for e: float in [1.0, -1.0]:
			b(pt, -162.62, -162.0, v + e * 0.40 - 0.06, v + e * 0.40 + 0.06, Z1 + 0.62, Z1 + 0.70, SEAT, 0.02)
			b(pt, -162.6, -162.5, v + e * 0.40 - 0.04, v + e * 0.40 + 0.04, Z1 + 0.42, Z1 + 0.64, I.STL, 0.01)
		rod(pt, q(-162.02, v - 0.40, Z1 + 0.68), q(-162.00, v - 0.40, Z1 + 0.86), 0.022, BA.RED, 8)
		for k in 2: rod(pt, q(-162.06, v + 0.37 + k * 0.06, Z1 + 0.69), q(-162.02, v + 0.37 + k * 0.06, Z1 + 0.82), 0.016, I.STL, 6)
		np += 1
		mark("person %d fly" % np, S)
		var o := {"pel": Vector3(-0.05, 0, 0.545), "hpitch": 0.04, "fl": Vector3(0.46, -0.13, 0), "fr": Vector3(0.40, 0.13, 0), "rh": BA.hd(0.36, 0.40, 0.80, Vector3(1, 0, 0), Vector3(0, 0, 1), 1.0), "lh": BA.hd(0.34, -0.40, 0.80, Vector3(1, 0, 0), Vector3(0, 0, 1), 0.9)}
		BA.off(S, VI.place(0.0, q(-162.4, v, Z1)), o, shirt(YEL if s > 0 else BLU), [], shirt([44, 52, 66]))
	for k in 3:
		for s: float in [1.0, -1.0]:
			var a: float = -s * [0.16, 0.34, 0.52][k]
			seat(S, -162.65 - [0.0, 0.62, 1.75][k], s * [4.45, 7.35, 10.05][k], Z1, a, [["helm", "list"], ["graph", "ship"], ["radar", "cam"]][k] if s > 0.0 else [["graph", "graph"], ["radar", "tac"], ["cam", "radar"]][k], 100 + k * 2 + int(s), ["look", "type", "mic"][(k + int(s > 0)) % 3], [BLU, GRE, WHI][k] if s > 0.0 else [GRE, REDC, WHI][k], 2.5, k == 1)
	mark("things", S)
static func captain(S) -> void:
	mark("captain's step", S)
	var pt := M.part(S)
	disc(pt, CX, 0.0, Z2, Z2 + 0.18, 2.5, H.WD, 40)
	disc(pt, CX, 0.0, Z2 + 0.18, Z2 + 0.36, 2.1, BLK, 40)
	lit(pt, CX, 0.0, Z2 + 0.18, 2.3, 0.07, CYA)
	lit(pt, CX, 0.0, Z2 + 0.36, 1.95, 0.05, AMB)
	throne(S, CX - 0.3, 0.0, Z2 + 0.36, "CAPTAIN")
	mark("chairs", S)
	pt = M.part(S)
	for s: float in [1.0, -1.0]:      # two small screens on arms
		var c := q(CX + 0.62, s * 0.78, Z2 + 0.36 + 1.30)
		rod(pt, q(CX - 0.3, s * 0.50, Z2 + 1.45), q(CX + 0.5, s * 0.78, Z2 + 1.45), 0.025, I.STL, 6)
		rod(pt, q(CX + 0.5, s * 0.78, Z2 + 1.45), c, 0.025, I.STL, 6)
		var u := Vector3(s * 0.45, 0.893, 0).normalized()
		bigscreen(pt, c, u, Vector3(0.35 * u.y, -0.35 * u.x, 0.937).normalized(), 0.56, 0.36, "tac" if s > 0 else "ship", 120 + int(s))
	per(S, CX - 0.3, 0.0, Z2 + 0.81, 0.0, "arms", YEL)
	if not cut(-3.5):
		throne(S, CX - 1.0, -3.6, Z2, "SECOND")
		per(S, CX - 1.0, -3.6, Z2 + 0.45, 0.0, "boss", BLU)
	per(S, CX - 0.6, 3.7, Z2, 0.15, "point", WHI, true)
static func startable(S, x: float, v: float, z: float) -> void:      # the course: planet, moon and the way in, drawn in light over a round table
	mark("star table", S)
	var pt := M.part(S)
	disc(pt, x, v, z, z + 0.72, 1.15, DSD, 32)
	disc(pt, x, v, z + 0.72, z + 0.94, 1.95, DSK, 40)
	disc(pt, x, v, z + 0.94, z + 0.955, 1.68, SEAT, 40)
	lit(pt, x, v, z + 0.955, 1.60, 0.05, CYA)
	lit(pt, x, v, z + 0.955, 0.9, 0.025, CYA)
	lit(pt, x, v, z + 0.12, 1.16, 0.05, CYA, false)
	for k in 12: strip(pt, q(x + cos(TAU * k / 12) * 1.45, v + sin(TAU * k / 12) * 1.45, z + 0.955), q(x + cos(TAU * k / 12) * 1.56, v + sin(TAU * k / 12) * 1.56, z + 0.955), 0.03, UP, WHT)
	mark("star picture", S)
	pt = M.part(S)
	var c := q(x - 0.25, v + 0.15, z + 1.95)
	ball(pt, c, 0.72, CYA, 0.008)
	var P: Array = []
	for k in 15:
		var a := -0.5 + k * 0.30
		var r := 1.62 - k * 0.055
		P.append(c + Vector3(cos(a) * r, sin(a) * r, 0.42 - k * 0.030))
	for k in 14: B.rod(pt, T, P[k], P[k + 1], 0.011, I.YEL if k > 4 else BA.RED, 5)
	for k in 15: if k % 3 == 0: B.rod(pt, T, P[k], Vector3(P[k].x, P[k].y, z + 0.96), 0.004, HOL, 4)
	ball(pt, c + Vector3(1.05, -1.05, 0.50), 0.16, CYA, 0.006, 4)
	for f in pt.f: f["nocast"] = true
	F.blk(pt, T, P[4] - UP * 0.03, Vector3(0.12, 0.05, 0), Vector3(-0.02, 0.05, 0), UP * 0.06, BA.LINEN, 0.8)
static func lobby(S, s: float) -> void:      # doorway to the lift in the leg, with its car
	mark("lift", S)
	var pt := M.part(S)
	var w := hw(LX, Z2)
	var n := Vector3(0, s, 0)      # into the room
	for e: float in [-1.0, 1.0]: b(pt, LX + e * 1.62 - 0.22, LX + e * 1.62 + 0.22, minf(s * (w - 0.22), s * (w + 1.6)), maxf(s * (w - 0.22), s * (w + 1.6)), Z2, Z2 + 2.95, H.SHUT, 0.02)
	b(pt, LX - 1.84, LX + 1.84, minf(s * (w - 0.22), s * (w + 1.6)), maxf(s * (w - 0.22), s * (w + 1.6)), Z2 + 2.6, Z2 + 2.95, H.SHUT, 0.02)
	b(pt, LX - 1.5, LX + 1.5, minf(s * (w - 0.3), s * (w + 1.6)), maxf(s * (w - 0.3), s * (w + 1.6)), Z2 - 0.3, Z2 + 0.015, H.DKP, 0.0)
	strip(pt, q(LX - 1.3, s * (w - 0.22), Z2 + 2.78), q(LX + 1.3, s * (w - 0.22), Z2 + 2.78), 0.16, n, GRN)
	for e: float in [-1.0, 1.0]: strip(pt, q(LX + e * 1.62, s * (w - 0.22), Z2 + 0.3), q(LX + e * 1.62, s * (w - 0.22), Z2 + 2.4), 0.06, n, CYA)
	car(S, LX, s * (w + 3.05), Z2, s, true)
static func car(S, x: float, v: float, z: float, s: float, open: bool) -> void:      # lift car 3.0 x 2.7 m; its door faces the middle of the ship
	var pt := M.part(S)
	var a := minf(v - 1.35, v + 1.35)
	b(pt, x - 1.5, x + 1.5, a, a + 2.7, z - 0.16, z, H.DKP, 0.02)
	b(pt, x - 1.5, x + 1.5, a, a + 2.7, z + 2.6, z + 2.74, H.WL, 0.02)
	b(pt, x - 1.5, x + 1.5, v + s * 1.35 - 0.06, v + s * 1.35 + 0.06, z, z + 2.6, H.SHUT, 0.01)
	b(pt, x - 1.56, x - 1.44, a, a + 2.7, z, z + 2.6, H.SHUT, 0.01)
	b(pt, x + 1.44, x + 1.56, a, a + 2.7, z, z + 2.6, H.SHUT, 0.01) if open else b(pt, x + 1.44, x + 1.50, a, a + 2.7, z, z + 0.9, H.SHUT, 0.01)
	strip(pt, q(x - 1.2, v, z + 2.6), q(x + 1.2, v, z + 2.6), 0.5, -UP, H.WARM)
	strip(pt, q(x - 1.43, v - 1.1, z + 2.2), q(x - 1.43, v + 1.1, z + 2.2), 0.5, X, H.WARM)
	strip(pt, q(x - 1.2, v + s * 1.28, z + 1.0), q(x + 1.2, v + s * 1.28, z + 1.0), 0.05, Vector3(0, s, 0), I.STL[4])
static func partition(S, s: float) -> void:      # front and inner walls of the cabin (port) and the briefing room (starboard)
	mark("room walls", S)
	var pt := M.part(S)
	var top := ZA - 0.45
	var w := hw(PX, Z2) + 0.1
	for e: Array in [[PV, 5.0], [6.4, w]]: b(pt, PX - 0.09, PX + 0.09, minf(s * e[0], s * e[1]), maxf(s * e[0], s * e[1]), Z2, top, H.WL, 0.01)
	b(pt, PX - 0.09, PX + 0.09, minf(s * 5.0, s * 6.4), maxf(s * 5.0, s * 6.4), Z2 + 2.3, top, H.WL, 0.01)
	b(pt, PX + 0.09, PX + 0.14, minf(s * 4.9, s * 6.5), maxf(s * 4.9, s * 6.5), Z2 + 2.3, Z2 + 2.4, H.SHUT, 0.01)
	strip(pt, q(PX + 0.14, s * 5.0, Z2 + 2.35), q(PX + 0.14, s * 6.4, Z2 + 2.35), 0.06, X, GRN)
	b(pt, -189.75, PX, minf(s * PV, s * (PV + 0.18)), maxf(s * PV, s * (PV + 0.18)), Z2, top, H.WL, 0.01)
	for i in 2: H.panel(pt, q(-189.5 + i * 2.5, s * PV, Z2 + 0.1), Vector3(2.4, 0, 0), 2.6, Vector3(0, s, 0), 1)
	for i in 3: bigscreen(pt, q(PX + 0.24, s * (8.3 + i * 2.9), Z2 + 2.35), -N, UP, 2.5, 1.4, [["radar", "graph", "list"], ["cam", "land", "tac"]][int(s < 0)][i], 130 + i)
static func maindesks(S) -> void:      # under the admiral's deck: radio and drones to port, repair and engines to starboard, facing aft to the wall screens
	for s: float in [1.0, -1.0]:
		for i in 3: seat(S, -181.2, s * (6.6 + i * 3.1), Z2, PI, ["list", "radar"] if (i + int(s > 0)) % 2 else ["ship", "graph"], 140 + i * 2 + int(s), ["type", "mic", "look"][(i + int(s < 0)) % 3], ([BLU, WHI, BLU] if s > 0 else [GRE, GRE, REDC])[i], 2.5, i == 2)
	mark("things", S)
static func cabin(S) -> void:      # the captain's own room, a few steps from the chair
	mark("cabin", S)
	var pt := M.part(S)
	var z := Z2
	b(pt, -189.2, -187.0, 13.3, 14.6, z, z + 0.42, DSD, 0.03)      # bed along the back wall
	b(pt, -189.15, -187.05, 13.35, 14.55, z + 0.42, z + 0.60, BA.LINEN, 0.05)
	b(pt, -188.5, -187.02, 13.32, 14.58, z + 0.50, z + 0.63, NAVY, 0.04)
	b(pt, -189.05, -188.65, 13.55, 14.35, z + 0.60, z + 0.72, BA.LINEN, 0.05)
	b(pt, -189.55, -188.9, 10.4, 12.6, z, z + 2.2, WOOD, 0.03)      # wardrobe
	for k in 2: strip(pt, q(-188.9, 10.5 + k * 1.1, z + 1.1), q(-188.9, 11.45 + k * 1.1, z + 1.1), 2.0, X, Color8(128, 98, 74))
	for k in 2: b(pt, -188.9, -188.86, 11.4 + k * 0.14, 11.45 + k * 0.14, z + 0.9, z + 1.3, I.STL, 0.0)
	b(pt, -188.2, -187.3, 5.3, 8.1, z + 0.72, z + 0.78, WOOD, 0.02)      # desk
	for v: float in [5.35, 7.95]: b(pt, -188.1, -187.4, v, v + 0.10, z, z + 0.72, DSD, 0.01)
	bigscreen(pt, q(-187.55, 6.0, z + 1.10), N, UP, 0.8, 0.5, "ship", 151)
	poly(pt, [q(-188.0, 7.0, z + 0.78), q(-188.0, 7.3, z + 0.78), q(-187.6, 7.35, z + 0.78), q(-187.6, 7.05, z + 0.78)], UP, Color8(220, 222, 224))
	rod(pt, q(-187.6, 7.75, z + 0.78), q(-187.6, 7.75, z + 1.15), 0.015, I.STL, 6)
	b(pt, -187.85, -187.5, 7.65, 7.85, z + 1.15, z + 1.19, I.STL, 0.01)
	strip(pt, q(-187.83, 7.75, z + 1.15), q(-187.52, 7.75, z + 1.15), 0.12, -UP, H.WARM)
	chair(S, -188.75, 6.6, z, 0.0)
	mark("cabin", S)
	pt = M.part(S)
	b(pt, -189.6, -189.2, 5.0, 9.6, z + 1.75, z + 1.80, WOOD, 0.01)      # shelf: books, the ship in small
	for k in 9: b(pt, -189.52, -189.28, 8.2 + k * 0.11, 8.29 + k * 0.11, z + 1.80, z + 2.02 + (k * 7 % 4) * 0.03, [BA.RED, BA.CURT, BA.CREAM, H.ORD][k % 4], 0.0)
	for v: float in [11.9, 13.4]:      # two easy chairs and a low table for private talks
		b(pt, -186.1, -185.3, v - 0.42, v + 0.42, z + 0.12, z + 0.44, NAVY, 0.06)
		b(pt, -185.38, -185.18, v - 0.42, v + 0.42, z + 0.12, z + 0.95, NAVY, 0.06)
		for e: float in [-0.46, 0.46]: b(pt, -186.05, -185.2, v + e - 0.07, v + e + 0.07, z + 0.12, z + 0.62, NAVY, 0.04)
	b(pt, -185.95, -185.45, 12.42, 12.88, z + 0.40, z + 0.45, WOOD, 0.01)
	b(pt, -185.75, -185.65, 12.6, 12.7, z, z + 0.40, I.STL, 0.0)
	rod(pt, q(-185.7, 12.6, z + 0.45), q(-185.7, 12.6, z + 0.55), 0.035, BA.CREAM, 10)
	b(pt, -188.4, -184.9, 9.0, 13.0, z + 0.012, z + 0.03, NAVY, 0.0)      # rug
	strip(pt, q(-188.3, 9.1, z + 0.03), q(-185.0, 9.1, z + 0.03), 0.06, UP, Color8(196, 170, 96))
	strip(pt, q(-188.3, 12.9, z + 0.03), q(-185.0, 12.9, z + 0.03), 0.06, UP, Color8(196, 170, 96))
	bigscreen(pt, q(-189.35, 7.2, z + 2.95), -N, UP, 3.6, 1.2, "helm", 152)      # what the ship sees ahead
	b(pt, -189.3, -188.75, 14.75, 15.5, z, z + 0.55, WOOD, 0.02)      # bedside chest and lamp
	rod(pt, q(-189.0, 15.1, z + 0.55), q(-189.0, 15.1, z + 0.80), 0.02, I.STL, 6)
	rod(pt, q(-189.0, 15.1, z + 0.80), q(-189.0, 15.1, z + 1.0), 0.13, BA.CREAM, 14)
	lit(pt, -189.0, 15.1, z + 0.90, 0.135, 0.16, H.WARM, false)
	mark("ship on the shelf", S)
	shipmodel(S, 1.0 / 460.0, q(-189.08, 6.4, z + 1.98), false)
static func briefing(S) -> void:      # starboard: eight seats round a table, landing map on the wall
	if CUT < 12.0: return
	mark("briefing", S)
	var pt := M.part(S)
	var z := Z2
	b(pt, -187.7, -186.5, -13.2, -6.2, z + 0.70, z + 0.76, DSK, 0.03)
	b(pt, -187.4, -186.8, -12.4, -7.0, z, z + 0.70, DSD, 0.02)
	strip(pt, q(-187.1, -12.9, z + 0.76), q(-187.1, -6.5, z + 0.76), 0.5, UP, SCR)
	strip(pt, q(-187.1, -12.6, z + 0.765), q(-187.1, -6.8, z + 0.765), 0.04, UP, CYA)
	for i in 4:
		chair(S, -188.35, -7.3 - i * 1.6, z, 0.0)
		chair(S, -185.75, -7.3 - i * 1.6, z, PI)
	for e: Array in [[-188.3, 0, 0.0, "look", BLU], [-188.3, 1, 0.0, "type", YEL], [-188.3, 3, 0.0, "mic", WHI], [-185.8, 0, PI, "look", GRE], [-185.8, 2, PI, "arms", REDC]]: per(S, e[0], -7.3 - e[1] * 1.6, z, e[2], e[3], e[4])
	bigscreen(M.part(S), q(-187.1, -3.9, z + 1.7), X, UP, 2.4, 1.4, "land", 160)
static func mainroom(S, o := {}) -> void:
	mark("floor", S)
	var c := -CUT
	deck(S, Z1, XS, -157.0, maxf(-20.0, c), 20.0, 0.5)
	deck(S, Z2, -180.6, XS, maxf(-20.0, c), 20.0, 0.5)
	for s: Array in [[-191.0, -187.6, -20.0, 20.0], [-187.6, -180.6, 1.25, 20.0], [-187.6, -180.6, -20.0, -1.25]]: if s[3] > c: deck(S, Z2, s[0], s[1], maxf(s[2], c), s[3], 0.5)
	var pt := M.part(S)
	var w := hw(XS, Z2)
	for e: Array in [[-w, -7.4], [-5.6, 5.6], [7.4, w]]:      # the step down to the helm
		if e[1] < c: continue
		b(pt, XS, XS + 0.05, maxf(e[0], c), e[1], Z1, Z2, H.WL, 0.01)
		strip(pt, q(XS + 0.05, maxf(e[0], c) + 0.1, Z2 - 0.12), q(XS + 0.05, e[1] - 0.1, Z2 - 0.12), 0.06, X, CYA)
		H.rail(pt, q(XS + 0.02, maxf(e[0], c) + 0.05, Z2), q(XS + 0.02, e[1], Z2), 0.95)
	for v: float in [-6.5, 6.5]:
		if cut(v): continue
		for k in 4: b(pt, XS, XS + 1.12 - k * 0.28, v - 0.85, v + 0.85, Z1 + 0.013, Z1 + 0.2 * (k + 1) - 0.001, H.DKP, 0.01)
		for k in 4: strip(pt, q(XS + 1.07 - k * 0.28, v - 0.8, Z1 + 0.2 * (k + 1)), q(XS + 1.07 - k * 0.28, v + 0.8, Z1 + 0.2 * (k + 1)), 0.05, UP, F.HAZ)
	mark("walls", S)
	var W4: Array = o.get("sides", [2, 3, 4])
	for j: int in W4: if j != 3: wall(S, j, Z1, 82.0, 3, 1, 0.42 if j == 2 else 0.0, 1.0 if j == 2 else 0.58)
	for j: int in W4: if j != 3: wall(S, j, Z2 + 2.96, 82.0, 1, 0, 0.0 if j == 2 else 0.58, 0.42 if j == 2 else 1.0)
	for j: int in W4: if j != 3: wall(S, j, Z1, Z2 + 2.96, 1, 0, 0.0 if j == 2 else 0.87, 0.13 if j == 2 else 1.0)
	if 3 in W4: wall(S, 3, Z1, 82.0, 3)
	mark("windows", S)
	windows(S, o.get("win", [5, 0, 1, 9]))
	mark("walls", S)
	for j: int in o.get("win", [5, 0, 1]):
		if j == 9: continue
		wall(S, j, 74.8, 75.84, 1, 0)
		wall(S, j, 81.35, 82.0, 1, 0)
		if j != 0: wall(S, j, 75.84, 81.35, 2, 1, 0.62 if j == 1 else 0.0, 1.0 if j == 1 else 0.38)
	if 9 in o.get("win", [9]):
		var h := F.bq(2, 0)
		var n := -F.bn(h)
		var up: Vector3 = (h[3] + h[2] - h[0] - h[1]).normalized()
		for k in 7: bigscreen(pt, F.bl(h, 0.5 + (k - 3) * 0.135, 0.145) + n * (TW + 0.22), Vector3(0, 1, 0), up, 3.05, 1.05, ["land", "radar", "graph", "helm", "tac", "ship", "list"][k], 240 + k)
	mark("things", S)
	helm(S)
	captain(S)
	startable(S, -176.9, 0.0, Z2)
	for e: Array in [[2.45, 0.7, "lean", BLU, false], [2.5, 2.2, "point", YEL, false], [2.42, 3.6, "lean", WHI, true], [2.6, 5.2, "stand", GRE, false]]:
		if o.get("starcrew", true): per(S, -176.9 + cos(e[1]) * e[0], sin(e[1]) * e[0], Z2, e[1] * -1.0 + PI, e[2], e[3], e[4])
	maindesks(S)
	for s: float in [1.0, -1.0]:
		if s < 0.0 and CUT < 20.0: continue
		partition(S, s)
		lobby(S, s)
		mark("stairs", S)
		flight(M.part(S), XS - 0.6, Z2, BX, ZA, minf(s * 13.3, s * 14.9), maxf(s * 13.3, s * 14.9))
	cabin(S)
	briefing(S)
	mark("stairs down", S)
	pt = M.part(S)
	if CUT > 1.3:
		flight(pt, -180.7, ZB, -187.6, Z2, -1.15, 1.15)
		for v: float in [-1.35, 1.35]: H.rail(pt, q(-187.5, v, Z2), q(-180.7, v, Z2), 1.05)
		H.rail(pt, q(-180.5, -1.3, Z2), q(-180.5, 1.3, Z2), 1.05)
	guard(S, LX + 2.6, 16.4, Z2, -PI * 0.5 + PI)
	guard(S, LX + 2.6, -16.4, Z2, PI * 0.5 + PI)

# ------------------------------------------------------------ admiral's deck
static func relief(S, x: float, v: float, z: float) -> void:      # landing ground in small, with the ship, the arrows and the enemy
	mark("map table", S)
	var pt := M.part(S)
	b(pt, x - 1.35, x + 1.35, v - 2.3, v + 2.3, z + 0.78, z + 0.90, DSK, 0.03)
	b(pt, x - 0.85, x + 0.85, v - 1.7, v + 1.7, z, z + 0.78, DSD, 0.04)
	for s: float in [-1.0, 1.0]: strip(pt, q(x - 0.8, v + s * 1.71, z + 0.1), q(x + 0.8, v + s * 1.71, z + 0.1), 0.05, Vector3(0, -s, 0), CYA)
	var hgt := func(i: int, j: int) -> float:
		var a := i / 14.0
		var c := j / 26.0
		var flat := clampf(Vector2((a - 0.42) * 2.4, (c - 0.24) * 4.4).length() - 0.62, 0.0, 1.0)
		return maxf(0.908, 0.915 + flat * clampf(minf(minf(i, 14 - i), minf(j, 26 - j)) / 3.0, 0.0, 1.0) * (0.10 + 0.085 * sin(a * 7.0 + c * 5.0) + 0.06 * sin(c * 15.0 - a * 4.0) + 0.05 * cos(a * 13.0 + c * 9.0)))
	for i in 14:
		for j in 26:
			var P := func(a: int, c: int) -> Vector3: return q(x - 1.19 + a * 0.17, v - 2.15 + c * 0.1654, z + hgt.call(a, c))
			for t: Array in [[P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1)], [P.call(i, j), P.call(i + 1, j + 1), P.call(i, j + 1)]]: M.face(pt, T, t, Vector3(x, -v, z - 4), LAND)
	var o := q(x - 0.18, v - 1.10, z + 0.945)
	for k in 3: arrow(pt, [o + Vector3(0.10, -0.30 - k * 0.04, 0.05), o + Vector3(0.28 - k * 0.28, -0.85, 0.16), o + Vector3(0.40 - k * 0.40, -1.35, 0.20)], GRN, 0.035)
	for k in 5: rod(pt, q(x - 0.8 + k * 0.38, v + 1.25 + (k % 2) * 0.3, z + 0.95), q(x - 0.8 + k * 0.38, v + 1.25 + (k % 2) * 0.3, z + 1.22), 0.03, BA.RED, 8)
	mark("ship on the map", S)
	shipmodel(S, 1.0 / 560.0, o + UP * 0.055)
static func admiral(S, o := {}) -> void:
	mark("admiral's floor", S)
	var c := -CUT
	deck(S, ZA, -190.5, BX, maxf(-20.0, c), 20.0, 0.45)
	var pt := M.part(S)
	for v: float in [-9.0, 9.0]: if not cut(v): rod(pt, q(BX - 0.5, v, Z2), q(BX - 0.5, v, ZA - 0.45), 0.16, H.WL, 12)
	b(pt, BX, BX + 0.10, maxf(-hw(BX, ZA), c), hw(BX, ZA), ZA - 0.5, ZA + 0.10, I.YEL, 0.02)
	strip(pt, q(BX + 0.10, maxf(-17.0, c + 0.1), ZA - 0.22), q(BX + 0.10, 17.0, ZA - 0.22), 0.10, X, CYA)
	var i := 0
	var v := -13.0
	while v < 12.9:      # glass rail
		if not cut(v):
			rod(pt, q(BX - 0.1, v, ZA), q(BX - 0.1, v, ZA + 1.05), 0.03, I.STL, 6)
			for s: float in [1.0, -1.0]: glass(pt, [q(BX - 0.1, v + 0.06, ZA + 0.12), q(BX - 0.1, v + 1.94, ZA + 0.12), q(BX - 0.1, v + 1.94, ZA + 1.0), q(BX - 0.1, v + 0.06, ZA + 1.0)], X * s)
		v += 2.0
		i += 1
	rod(pt, q(BX - 0.1, maxf(-13.0, c), ZA + 1.07), q(BX - 0.1, 13.0, ZA + 1.07), 0.035, I.STL, 8)
	mark("upper walls", S)
	for j: int in o.get("sides", [2, 3, 4]): wall(S, j, 82.0, 86.3, 2)
	for j: int in o.get("fsides", [1, 5]): wall(S, j, 82.0, 86.3, 2, 0)
	if o.get("nose", true):
		wall(S, 0, 82.0, 83.4, 1, 0)
	if not cut(0.4):
		mark("admiral's step", S)
		pt = M.part(S)
		disc(pt, -175.3, 0.0, ZA, ZA + 0.20, 1.5, BLK, 36)
		lit(pt, -175.3, 0.0, ZA + 0.20, 1.36, 0.05, AMB)
		throne(S, -175.4, 0.0, ZA + 0.20, "ADMIRAL")
		per(S, -175.4, 0.0, ZA + 0.65, 0.0, "arms", WHI)
	relief(S, -180.6, 0.6, ZA)
	per(S, -178.85, 1.7, ZA, PI, "table", BLU)
	per(S, -178.95, -0.5, ZA, PI, "lean", YEL, true)
	per(S, -182.35, 1.2, ZA, 0.0, "lean", GRE)
	per(S, -182.5, -0.6, ZA, 0.1, "point", REDC, true)
	per(S, -180.6, 3.4, ZA, PI * 0.5, "stand", WHI)
	for s: float in [1.0, -1.0]:
		for k in 6: seat(S, -184.6 + (k / 3) * 4.3, s * (6.2 + (k % 3) * 3.0), ZA, 0.0, [["land", "list"], ["tac", "radar"], ["bot", "list"], ["bot", "land"], ["cam", "bot"], ["graph", "list"]][k], 170 + k * 2 + int(s), ["type", "look", "mic"][(k * 2 + int(s > 0)) % 3], (BLU if s > 0 else WHI) if k < 3 else GRE, 2.4, k % 3 == 1)
	if 3 in o.get("sides", [3]):
		mark("things", S)
		pt = M.part(S)
		var x: float = hexa(83.6, TW)[4].x + 0.42
		for k in 3: if not cut((1 - k) * 4.4): bigscreen(pt, q(x, (1 - k) * 4.4, 83.75), -N, Vector3(0.45, 0, 0.893).normalized(), 3.9, 1.9, ["tac", "land", "ship"][k], 180 + k)
	guard(S, BX - 1.5, 11.4, ZA, 0.0)
	guard(S, BX - 1.5, -11.4, ZA, 0.0)

# ------------------------------------------------------------ battle room
static func battle(S, o := {}) -> void:
	mark("battle floor", S)
	var c := -CUT
	deck(S, ZB, -190.0, -160.0, maxf(-20.0, c), 20.0, 0.4, BLK, DSD)
	mark("battle walls", S)
	for j: int in o.get("sides", [0, 1, 2, 3, 4, 5]): wall(S, j, ZB - 0.05, 74.7, 2)
	mark("battle screens", S)
	var pt := M.part(S)
	var x: float = hexa(ZB, TW)[0].x - 0.45
	for k in 3:
		var v := (1 - k) * 8.6
		if cut(v - 4.0): continue
		bigscreen(pt, q(x, v, ZB + 2.05), N, UP, 8.0, 2.9, ["land", "tac", "ship"][k], 190 + k)
	for k in 4:      # guns, missiles, shields and drones
		for s: float in [1.0, -1.0]: seat(S, -169.6, s * (1.75 + k * 3.3), ZB, 0.0, [["tac", "radar", "list"], ["cam", "tac"], ["radar", "graph"], ["ship", "list"]][k], 200 + k * 2 + int(s), ["lever", "type", "look", "mic"][(k * 3 + int(s > 0)) % 4], [REDC, REDC, BLU, WHI][k], 2.8, k == 2)
	for k in 3:
		for s: float in [1.0, -1.0]: seat(S, -182.4, s * (5.2 + k * 3.2), ZB, 0.0, [["ship", "list"], ["graph", "ship"], ["cam", "bot"]][k], 220 + k * 2 + int(s), ["type", "look", "mic"][(k + int(s > 0)) % 3], [GRE, GRE, BLU][k], 2.7)
	mark("battle table", S)
	pt = M.part(S)
	var tx := -175.4
	disc(pt, tx, 0.0, ZB, ZB + 0.70, 1.7, DSD, 36)
	disc(pt, tx, 0.0, ZB + 0.70, ZB + 0.92, 2.6, DSK, 48)
	disc(pt, tx, 0.0, ZB + 0.92, ZB + 0.935, 2.3, SEAT, 48)
	for r: Array in [[2.2, 0.05, CYA], [1.6, 0.02, CYA], [1.0, 0.02, CYA]]: lit(pt, tx, 0.0, ZB + 0.935, r[0], r[1], r[2])
	lit(pt, tx, 0.0, ZB + 0.12, 1.71, 0.05, REDL, false)
	mark("battle picture", S)
	shipmodel(S, 1.0 / 150.0, q(tx, 0.0, ZB + 1.75))
	pt = M.part(S)
	for k in 5:      # enemy craft and the lines of fire
		var a := 0.5 + k * 1.15
		var e := q(tx + cos(a) * 2.1, sin(a) * 2.1, ZB + 1.65 + 0.5 * sin(k * 2.1))
		F.blk(pt, T, e, Vector3(0.10, 0.03, 0), Vector3(-0.03, 0.07, 0), UP * 0.05, BA.RED, 0.5)
		B.rod(pt, T, e, Vector3(e.x, e.y, ZB + 0.94), 0.004, BA.RED, 4)
		if k % 2 == 0: B.rod(pt, T, e, q(tx, 0, ZB + 1.80).lerp(e, 0.45), 0.006, I.YEL, 4)
	for e: Array in [[0.9, "lean", REDC, false], [2.2, "table", BLU, true], [3.9, "point", YEL, false], [5.4, "lean", WHI, true]]: per(S, tx + cos(e[0]) * 3.12, sin(e[0]) * 3.12, ZB, PI - e[0], e[1], e[2], e[3])
	mark("things", S)
	if o.get("roof", true): ceil_(S, 74.65, -187.0, -164.4, maxf(-15.0, c), 15.0, 5)
	guard(S, -185.0, 3.2, ZB, 0.0)
	guard(S, -185.0, -3.2, ZB, 0.0)

# ------------------------------------------------------------ lifts in the legs
static func lv(z: float) -> float: return hw(LX, Z2) + 3.05 + (Z2 - z) * 0.2985      # middle of the shaft: it leans with the leg, the car stays level
const ZL := 28.8      # lowest stop: launch control
static func shaftway(S, s: float, z: float) -> void:
	mark("shaft", S)
	var pt := M.part(S)
	var top := Z2 + 5.0
	for e: float in [-1.95, 1.95]:      # two toothed rails, their ties and the cable
		for g: float in [-0.18, 0.18]: post(pt, q(LX - 1.75, s * lv(ZL - 1.0) + e * 0.55 + g, ZL - 1.0), q(LX - 1.75, s * lv(top) + e * 0.55 + g, top), 0.07, 0.07)
	for k in 27:
		var h := ZL - 0.6 + k * 1.92
		b(pt, LX - 1.92, LX - 1.72, s * lv(h) - 1.4, s * lv(h) + 1.4, h, h + 0.12, I.YEL, 0.01)
	for k in 12:
		var h := ZL + 2.0 + k * 4.0
		strip(pt, q(LX - 1.70, s * lv(h) - 0.9, h), q(LX - 1.70, s * lv(h) + 0.9, h), 0.14, X, H.WARM)
	rod(pt, q(LX - 1.6, s * lv(z + 2.8), z + 2.8), q(LX - 1.6, s * lv(top), top), 0.05, I.STL, 6)
	rod(pt, q(LX - 1.6, s * lv(top) - 0.35, top), q(LX - 1.6, s * lv(top) + 0.35, top), 0.6, H.SHUT, 20)
	mark("lift car", S)
	car(S, LX, s * lv(z), z, s, false)
	per(S, LX + 0.3, s * lv(z) + 0.55, z, 0.0, "stand", BLU)
	per(S, LX + 0.2, s * lv(z) - 0.5, z, 0.1, "stand", YEL, true)
static func leg(S, s: float, z: float) -> void:      # one leg of the Gate with its front taken off
	mark("leg", S)
	var pt := M.part(S)
	var fl := func(h: float) -> Array:      # inner and outer face of the leg at height h
		var c := lerpf(36.0, 29.0, (h - 33.0) / 23.0) if h < 56.0 else lerpf(29.0, 21.0, (h - 56.0) / 28.0) if h < 84.0 else lerpf(21.0, 19.0, (h - 84.0) / 12.0)
		var w := lerpf(7.5, 5.6, (h - 33.0) / 23.0) if h < 56.0 else lerpf(5.6, 4.6, (h - 56.0) / 28.0) if h < 84.0 else lerpf(4.6, 3.2, (h - 84.0) / 12.0)
		return [c - w * 0.93, c + w * 0.93]
	var Z := [33.0, 56.0, 84.0, 95.5]
	for i in 3:
		var a: Array = fl.call(Z[i])
		var e: Array = fl.call(Z[i + 1] - 0.01)
		K.fc(pt, T, [q(-180.6, s * a[0], Z[i]), q(-180.6, s * a[1], Z[i]), q(-180.6, s * e[1], Z[i + 1]), q(-180.6, s * e[0], Z[i + 1])], Vector3(-200, 0, 60), H.WL)
		for k in 2:      # cut edge of the armour
			var d := 0.55 if k == 0 else -0.55
			K.fc(pt, T, [q(LX + 1.9, s * a[k], Z[i]), q(LX + 1.9, s * (a[k] + d), Z[i]), q(LX + 1.9, s * (e[k] + d), Z[i + 1]), q(LX + 1.9, s * e[k], Z[i + 1])], Vector3(-200, 0, 60), I.SEC)
			K.fc(pt, T, [q(LX + 1.9, s * (a[k] + d), Z[i]), q(-180.6, s * (a[k] + d), Z[i]), q(-180.6, s * (e[k] + d), Z[i + 1]), q(LX + 1.9, s * (e[k] + d), Z[i + 1])], q(-176, s * (a[k] - d * 6.0), Z[i]), H.WD)
	for k in 11:      # small rooms on the outer side of the shaft: pumps, batteries, stores, and the way down on foot
		var h := 35.0 + k * 4.4
		var a: Array = fl.call(h)
		var i0: float = lv(h) + 2.3
		var i1: float = a[1] - 0.55
		if i1 - i0 < 1.0 or h > 82.0: continue
		b(pt, -180.6, LX + 1.8, minf(s * i0, s * i1), maxf(s * i0, s * i1), h - 0.25, h, I.SEC, 0.0)
		strip(pt, q(-178.6, s * (i0 + 0.2), h + 3.7), q(-178.6, s * (i1 - 0.6), h + 3.7), 0.3, -UP, H.WARM)
		for j in int((i1 - i0) / 1.1):
			var v := i0 + 0.55 + j * 1.1
			b(pt, -180.5, -179.6, minf(s * (v - 0.45), s * (v + 0.45)), maxf(s * (v - 0.45), s * (v + 0.45)), h, h + 2.2, [DSD, H.SHUT, H.ORD][(k + j) % 3], 0.03)
			strip(pt, q(-179.6, s * (v - 0.3), h + 1.8), q(-179.6, s * (v + 0.3), h + 1.8), 0.08, X, [GRN, CYA, AMB][(k * 2 + j) % 3])
	shaftway(S, s, z)
static func passage(S, s: float) -> void:      # from the foot of the lift to launch control's back door, under the ship's roof
	mark("passage", S)
	var pt := M.part(S)
	var a := 14.0
	var e := lv(ZL) + 3.0
	b(pt, LX - 1.9, LX + 1.6, minf(s * a, s * e), maxf(s * a, s * e), ZL - 0.4, ZL, H.DKP, 0.0)
	strip(pt, q(LX + 1.6, s * a, ZL - 0.2), q(LX + 1.6, s * e, ZL - 0.2), 0.4, X, I.SEC[4])
	b(pt, LX - 2.0, LX - 1.85, minf(s * a, s * (e - 5.0)), maxf(s * a, s * (e - 5.0)), ZL, ZL + 3.0, H.WL, 0.0)
	b(pt, LX - 1.9, LX + 1.6, minf(s * a, s * (e - 5.2)), maxf(s * a, s * (e - 5.2)), ZL + 3.0, ZL + 3.25, H.WL, 0.0)
	strip(pt, q(LX + 0.2, s * (a + 0.5), ZL + 3.0), q(LX + 0.2, s * (e - 5.6), ZL + 3.0), 0.4, -UP, H.WARM)
	for k in 3: per(S, LX + 0.2, s * (19.0 + k * 4.4), ZL, PI * 0.5 * -s, "stand", [YEL, GRE, WHI][k])

# ------------------------------------------------------------ pictures
static func shell(S, st: Dictionary, o := {}) -> void:
	var d := {"door": 1.0, "slide": 1.0, "heavy": 9.0, "wave": [92, 60, 34, 15, 4, 0, 0], "thrust": 0.25, "brg": 1.0, "tower": st.get("tower", ""), "fine": 0.0}
	d.merge(o, true)
	F.build(S, T, d)
static func light(S, n0: int, z := 60.0) -> void:
	for i in range(n0, S.size()): for f in S[i].f: if f.w[0].z > z: f["nocast"] = true
static func top(S) -> void:
	mark("roof", S)
	ceil_(S, 86.3, -188.0, -164.6, -11.5, 11.5, 4)
static func outside(S: Array, T0: Dictionary, st: Dictionary) -> void:      # the whole ship with the real launch control and the real bridge behind the glass (still.py cut=real)
	CUT = 99.0
	st["brg"] = 1.0
	super.outside(S, T0, st)
	var n0: int = S.size()
	mainroom(S)
	admiral(S)
	top(S)
	light(S, n0)
	for i in range(n0, S.size()): for d in S[i].dec: if d.has("w") and absf(d.col.a - 0.07) < 0.001: d.col = Color(0.70, 0.88, 1.0, 0.16)
static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	start(T0)
	CUT = 99.0
	EDGE = false
	match String(st.scene):
		"bridge":      # the roof and the starboard side taken away, one step further on every level
			CUT = 14.6
			EDGE = true
			battle(S, {"sides": [0, 4, 5], "roof": false})
			CUT = 5.4
			var n0: int = S.size()
			mainroom(S, {"sides": [4], "win": [5, 0]})
			CUT = 1.6
			admiral(S, {"sides": [4], "fsides": [], "nose": false})
			for i in range(n0, S.size()): for f in S[i].f: f["nocast"] = true
		"bmain", "bhelm":
			shell(S, st)
			for p in S: for f in p.f: f["nocast"] = true
			var n0: int = S.size()
			mainroom(S, {"starcrew": false} if String(st.scene) == "bmain" else {})
			admiral(S)
			top(S)
			light(S, n0, 78.4)
		"bstar":
			mainroom(S)
			light(S, 0, 78.4)
		"bbattle":
			battle(S)
			light(S, 0, 73.4)
		"badm":
			shell(S, st)
			for p in S: for f in p.f: f["nocast"] = true
			var n0: int = S.size()
			mainroom(S)
			admiral(S)
			top(S)
			light(S, n0, 82.0)
		"bcabin":      # both rooms behind the bridge, their front wall taken away
			EDGE = true
			mark("floor", S)
			for v: Array in [[1.25, 20.0], [-20.0, -1.25]]: deck(S, Z2, -191.0, PX + 0.1, v[0], v[1], 0.5)
			mark("walls", S)
			wall(S, 3, Z1, 80.0, 2)
			wall(S, 2, Z1, 80.0, 2, 1, 0.68, 1.0)
			wall(S, 4, Z1, 80.0, 2, 1, 0.0, 0.32)
			mark("room walls", S)
			for v: float in [1.0, -1.0]: b(M.part(S), -189.75, PX, minf(v * PV, v * (PV + 0.18)), maxf(v * PV, v * (PV + 0.18)), Z2, 80.0, H.WL, 0.01)
			cabin(S)
			briefing(S)
			mark("stairs down", S)
			flight(M.part(S), -180.7, ZB, -187.6, Z2, -1.15, 1.15)
			trim(S, 0, [[X, PX + 0.1], [-UP, -Z1]])
			for p in S: for f in p.f: if Array(f.w).any(func(w): return w.z > Z2 + 2.6): f["nocast"] = true
		"bgate":      # the ship cut off just ahead of launch control, the fronts of the legs and the roof over the passages taken away
			shell(S, st, {"door": 0.0, "slide": 0.0, "wave": [0, 0, 0, 0, 0, 0, 0], "heavy": 0.0, "ships": false, "ctrl": 1.0, "legs": false})
			carve(S, S.size(), Vector3(XB - 0.6, -W - 0.5, 25.8), Vector3(-153.52, W + 0.5, 44.5))
			trim(S, 0, [[X, -150.0], [-UP, -26.2], [N, 47.5], [-N, 47.5]])
			for s: float in [1.0, -1.0]: carve(S, S.size(), Vector3(LX + 1.9, minf(s * 20.9, s * 50.0), 27.0), Vector3(-140.0, maxf(s * 20.9, s * 50.0), 48.0))
			for p in S:
				p.f = p.f.filter(func(f): return not Array(f.w).all(func(w): return absf(w.y) > 20.9 and w.z < 60.0))
				p.dec = p.dec.filter(func(d): return not (absf((d.w[0] if d.has("w") else d.a).y) > 20.9 and (d.w[0] if d.has("w") else d.a).z < 60.0))
			var n0: int = S.size()
			F.legs(S, T)
			trim(S, n0, [[X, LX + 1.9]])
			for s: float in [1.0, -1.0]:
				leg(S, s, Z2 if s > 0.0 else 52.0)
				passage(S, s)
			n0 = S.size()
			inside(S, {"rs": true})
			mainroom(S)
			admiral(S)
			top(S)
			for p in S: for f in p.f: f["nocast"] = true
		"bout", "bhalf", "bshut":
			st["door"] = 0.0
			st["thrust"] = 0.3
			st["lid"] = {"bout": 0.0, "bhalf": 0.55, "bshut": 1.0}[String(st.scene)]
			outside(S, T0, st)
		"bchk_main": mainroom(S)
		"bchk_adm":
			mark("floor", S)
			deck(S, Z2, -180.6, XS, -20.0, 20.0, 0.5)
			admiral(S)
		"bchk_battle": battle(S)
		"bchk_lift":
			for s: float in [1.0, -1.0]:
				leg(S, s, Z2 if s > 0.0 else 52.0)
				passage(S, s)
		"bchk_lid0", "bchk_lid5", "bchk_lid1":      # the lids open, half way and shut, against the block, the glass and the legs
			mark("skin", S)
			F.bridge(S, T, {"brg": 1.0, "lids": false})
			mark("glass and frames", S)
			windows(S)
			mark("legs", S)
			F.legs(S, T)
			var n0: int = S.size()
			F.lids(S, T, {"bchk_lid0": 0.0, "bchk_lid5": 0.5, "bchk_lid1": 1.0}[String(st.scene)])
			for i in range(n0, S.size(), 2):      # plate, then its hinge
				mark("lower lids" if i - n0 < 26 else "roof lids", S)
				MARK[-1][1] = i
				mark("hinges", S)
				MARK[-1][1] = i + 1
