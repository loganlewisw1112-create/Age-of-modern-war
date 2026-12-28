extends RefCounted
## The Blackline vault of the war frigate, in full detail. Same metres and heights as the ship; x = 0 is the middle of one 34 m bay, v = metres out from the centre line (port, y = -v).
## Each bay has the same racks on both sides (the starboard side is the port side turned round): four tiers of two squads = 48 robots, two dropship loads for the hangar above.
## Scenes: "vault" (one bay, port side), "vhall" (down the whole hall), "vrack" (squad stepping onto the carrier), "vshops" (the four workshops), "vlift" (squad lift to the hangar, cut open).
const H = preload("hangar.gd")
const M = H.M
const F = H.F
const I = H.I
const K = H.K
const B = H.B
const R = H.R
const VI = H.VI
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)      # out of the port racks, toward the middle of the hall
const Z0 := -4.4
const TOP := 14.4
const TH := 4.6      # tier height
const CV := 21.35      # where a robot stands in its rack
const SQ := [-14.6, -5.95]      # first robot of each squad; 1.35 m apart
const LX := -17.0      # squad lift, inside the wall between two hangars
const COOL := Color(0.86, 0.93, 1.0, 0.985)
const GO := Color(0.35, 1.0, 0.5, 0.985)
const AMB := Color(1.0, 0.68, 0.16, 0.985)
static var PALE := B.ramp([[70, 74, 79], [112, 118, 124], [154, 160, 166], [188, 194, 199], [212, 217, 221], [238, 241, 243]])
static var T: Dictionary
static var MARK: Array = []

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: H.b(pt, x0, x1, v0, v1, z0, z1, rp, c)
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void: H.strip(pt, a, c, w, n, col)
static func tier(t: int) -> float: return Z0 + TH * t

# ------------------------------------------------------------ robots
static func racked(S, x: float, z: float, lit: float, hide: Array = []) -> void:
	var o: Dictionary = K.rack_pose()
	o["lit"] = lit
	o["hide"] = hide
	o["root"] = VI.place(PI * 0.5, q(x, CV, z + 0.02))
	R.build(S, T, o)
	B.lit = 1.0
static func bot(S, p: Vector3, yaw: float, step := 0.0) -> void:
	H.bot(S, p, yaw, step)
	B.lit = 1.0
static func limb(S, keep: String, X: Transform3D) -> void:      # one loose body part, centred on X
	var all := ["pelvis", "belly", "chest", "head", "legl", "legr", "arml", "armr", "rifle", "carry"]
	all.erase(keep)
	var o: Dictionary = K.rack_pose()
	o["lit"] = 0.0
	o["hide"] = all
	var n0: int = S.size()
	R.build(S, T, o)
	B.lit = 1.0
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in range(n0, S.size()):
		for f in S[i].f:
			for w in f.w:
				lo = lo.min(w)
				hi = hi.max(w)
	K.move(S, n0, X * Transform3D(Basis.IDENTITY, -(lo + hi) * 0.5))

# ------------------------------------------------------------ racks
static func cell(S, x: float, z: float, st: int, near: bool, no: int) -> void:      # st 0 = robot out, 1 = asleep, 2 = awake
	var pt := M.part(S)
	b(pt, x - 0.60, x + 0.60, 21.92, 22.12, z + 0.04, z + 3.35, PALE, 0.05)
	for e: float in [-0.64, 0.64]: b(pt, x + e - 0.035, x + e + 0.035, 21.45, 22.15, z, z + 3.5, H.WL)
	b(pt, x - 0.40, x + 0.40, 21.70, 21.95, z + 2.55, z + 3.15, H.WD, 0.05)      # charger: cable and coolant go down to the back plate
	strip(pt, q(x - 0.28, 21.70, z + 3.02), q(x + 0.28, 21.70, z + 3.02), 0.10, N, [F.REDL, [AMB, GO, GO, GO][(no * 7) % 4], COOL][st])
	for e: float in [-0.16, 0.16]: rod(pt, q(x + e, 21.80, z + 2.56), q(x + e * 0.4, 21.68, z + 1.70), 0.028, H.RUB if e < 0 else H.COP, 6)
	strip(pt, q(x - 0.5, 21.90, z + 3.27), q(x + 0.5, 21.90, z + 3.27), 0.09, N, COOL)
	if near:
		for j in 7: strip(pt, q(x - 0.5, 21.91, z + 0.35 + j * 0.11), q(x - 0.28, 21.91, z + 0.35 + j * 0.11), 0.04, N, Color8(60, 64, 70))
		b(pt, x + 0.30, x + 0.54, 21.86, 21.94, z + 1.1, z + 1.55, I.DK)      # small screen
		strip(pt, q(x + 0.33, 21.86, z + 1.38), q(x + 0.51, 21.86, z + 1.38), 0.20, N, F.BLUE)
		B.lit = 1.0 if st != 1 else 0.35
		K.rack(S, M.sub(T, q(x, CV, z + 0.02), PI * 0.5), 0.0 if st == 0 else 1.0)
		B.lit = 1.0
		if st > 0: racked(S, x, z, 0.28 if st == 1 else 1.0)
	elif st > 0: I.bot(M.part(S), T, q(x, CV, z), PI * 0.5)

static func deck(pt, t: int, x0: float, x1: float, dock: Array, front := true) -> void:
	var z := tier(t)
	b(pt, x0, x1, 18.2, 22.2, z - 0.30, z, H.DKP)
	if front: H.hazard(pt, q(x0, 18.2, z - 0.10), q(x1, 18.2, z - 0.10), 0.17, N)
	strip(pt, q(x0 + 0.1, 18.2, z - 0.25), q(x1 - 0.1, 18.2, z - 0.25), 0.07, N, COOL)
	for k in int((x1 - x0) / 0.45): strip(pt, q(x0 + 0.2 + k * 0.45, 18.4, z), q(x0 + 0.2 + k * 0.45, 20.7, z), 0.06, UP, Color8(34, 37, 43))
	strip(pt, q(x0, 20.85, z), q(x1, 20.85, z), 0.08, UP, F.HAZ)
	for g: Array in [[-15.3, -7.1], [-6.7, 1.5], [2.0, 8.7], [9.1, 15.7]]:      # rails; the piece in front of the carrier sinks into the deck
		if g[0] < x0 - 0.7 or g[1] > x1 + 0.1: continue
		if dock.size() and t == dock[0] and absf((g[0] + g[1]) * 0.5 - dock[1]) < 1.0:
			for e: float in [g[0], g[1]]: b(pt, e - 0.06, e + 0.06, 18.26, 18.44, z, z + 1.25, I.YEL)
			continue
		H.rail(pt, q(g[0], 18.35, z), q(g[1], 18.35, z))

static func frame(pt, xs: Array, h := TOP) -> void:      # white uprights with punched holes, as in tall warehouse racks
	for x: float in xs:
		for v: float in [18.42, 21.2]:
			b(pt, x - 0.13, x + 0.13, v - 0.13, v + 0.13, Z0, h, H.SHUT, 0.03)
			if v < 19.0:
				for k in int((h - Z0 - 0.5) / 0.405): strip(pt, q(x, v - 0.13, Z0 + 0.25 + k * 0.405), q(x, v - 0.13, Z0 + 0.42 + k * 0.405), 0.07, N, Color8(52, 56, 62))
		for t in int(round((h - Z0) / TH)) if absf(x) > 15.0 else 0:
			var z := tier(t)
			rod(pt, q(x, 18.5, z + 0.1), q(x, 21.1, z + TH - 0.4), 0.04, H.SHUT, 6)

static func racks(S, near: bool, dock: Array, out: Dictionary, tiers := 4, shops := true) -> void:      # out: "tier,squad" -> states of its six robots
	var pt := M.part(S)
	var x1 := 15.9 if shops else 1.75
	b(pt, -15.9, x1, 22.2, 23.0, Z0 - 0.6, TOP if tiers == 4 else tier(tiers) - 0.35, H.WD, 0.0)      # back wall
	face(pt, [q(-15.9, 22.2, TOP + 0.02), q(x1, 22.2, TOP + 0.02), q(x1, 23.0, TOP + 0.02), q(-15.9, 23.0, TOP + 0.02)] if tiers == 4 else [], UP, I.SEC)
	frame(pt, [-15.75, -6.9, 1.62, 8.9, 15.75] if shops else [-15.75, -6.9, 1.62], TOP if tiers == 4 else tier(tiers) - 0.3)
	for t in tiers:
		var z := tier(t)
		if t > 0: deck(pt, t, -15.9, x1, dock)
		for s in 2:
			var st: Array = out.get("%d,%d" % [t, s], [1, 1, 1, 1, 1, 1])
			for k in 6: cell(S, SQ[s] + 1.35 * k, z, st[k], near, t * 12 + s * 6 + k)
			var c: float = SQ[s] + 3.375
			b(pt, c - 1.5, c + 1.5, 21.6, 22.1, z + 3.52, z + 4.05, I.DK, 0.04)      # squad board
			H.num(pt, str(t * 2 + s + 1), q(c - 0.12, 21.6, z + 3.60), Vector3(1, 0, 0), 0.36, N, F.WHT)
			for e: float in [-0.95, 0.95]: strip(pt, q(c + e - 0.35, 21.6, z + 3.78), q(c + e + 0.35, 21.6, z + 3.78), 0.09, N, GO if st.min() == 1 else F.REDL)
		for k in 3: rod(pt, q(-15.8, 21.5 - k * 0.22, z + 4.12), q(x1 - 0.1, 21.5 - k * 0.22, z + 4.12), 0.06, [H.COP, H.RUB, I.STL][k], 6)

static func face(pt, p: Array, n: Vector3, rp: Array) -> void:
	if p.size(): H.face(pt, p, n, rp)

# ------------------------------------------------------------ squad carrier: two masts on floor rails, a platform for six between them
static func carrier(S, x: float, z: float, load_: bool, h := TOP) -> void:
	var pt := M.part(S)
	for e: float in [-1.0, 1.0]:
		var m := x + e * 4.62
		b(pt, m - 0.42, m + 0.42, 16.35, 18.12, Z0 + 0.10, Z0 + 0.52, I.YEL, 0.06)      # end truck with its two wheels
		H.hazard(pt, q(m - 0.4, 16.35, Z0 + 0.31), q(m + 0.4, 16.35, Z0 + 0.31), 0.18, N)
		for v: float in [16.7, 17.8]: rod(pt, q(m - 0.36, v, Z0 + 0.2), q(m + 0.36, v, Z0 + 0.2), 0.16, I.STL, 14)
		b(pt, m - 0.20, m + 0.20, 16.95, 17.55, Z0 + 0.5, h - 0.75, F.N2, 0.04)      # mast
		for k in int((h - Z0 - 2.0) / 1.15): strip(pt, q(m, 16.95, Z0 + 1.7 + k * 1.15), q(m, 16.95, Z0 + 2.3 + k * 1.15), 0.16, N, Color8(30, 33, 39))
		for v: float in [16.90, 17.60]: b(pt, m - e * 0.24 - 0.04, m - e * 0.24 + 0.04, v - 0.05, v + 0.05, Z0 + 0.6, h - 0.8, H.SHUT)      # guide rails
		b(pt, m - 0.34, m + 0.34, 16.62, 16.95, Z0 + 0.6, Z0 + 1.35, H.WD, 0.05)      # hoist: drum and motor
		rod(pt, q(m - 0.26, 16.78, Z0 + 1.62), q(m + 0.26, 16.78, Z0 + 1.62), 0.22, I.STL, 14)
		if h > 10.0:
			rod(pt, q(m, 16.80, Z0 + 1.62), q(m, 16.80, h - 0.62), 0.02, H.RUB, 5)
			K.ring(pt, T, q(m - e * 0.05, 17.05, h - 0.55), Vector3(1, 0, 0), 0.24, -0.06, 0.24, 0.06, I.YEL, false, 16)
			rod(pt, q(m - e * 0.30, 17.25, h - 0.55), q(m - e * 0.30, 17.25, z + 1.0), 0.02, H.RUB, 5)
		b(pt, m - e * 0.42 - 0.10, m - e * 0.42 + 0.10, 16.80, 17.70, z - 0.35, z + 1.0, F.BK, 0.03)      # shoe that grips the mast
		for w: float in [-0.2, 0.85]: rod(pt, q(m - e * 0.24, 16.76, z + w), q(m - e * 0.24, 16.86, z + w), 0.09, I.YEL, 10)
	if h > 10.0:
		b(pt, x - 4.9, x + 4.9, 17.0, 17.5, h - 0.75, h - 0.42, F.N2, 0.04)      # top beam
		for e: float in [-4.6, 0.0, 4.6]: rod(pt, q(x + e, 17.10, h - 0.30), q(x + e, 17.40, h - 0.30), 0.13, I.YEL, 12)
	b(pt, x - 4.10, x + 4.10, 16.42, 18.12, z - 0.24, z, H.DKP, 0.02)      # platform
	H.hazard(pt, q(x - 4.1, 16.42, z - 0.12), q(x + 4.1, 16.42, z - 0.12), 0.17, N)
	for k in 6:
		var o := q(x - 3.375 + k * 1.35, 17.25, z)
		B.disc(pt, T, o + UP * 0.01, UP, 0.34, Color8(196, 200, 206), 20)
		B.disc(pt, T, o + UP * 0.014, UP, 0.28, Color8(44, 48, 55), 20)
	H.rail(pt, q(x - 4.05, 16.50, z), q(x + 4.05, 16.50, z))
	if z > Z0 + 1.0: b(pt, x - 4.0, x + 4.0, 18.08, 18.30, z - 0.03, z + 0.015, I.STL)      # lip that closes the gap
	if load_:
		for k in 6: bot(S, q(x - 3.375 + k * 1.35, 17.25, z), PI * 0.5)

# ------------------------------------------------------------ hall: floor, alcove with the lift door, ceiling
static func hall(S, v0: float, xa := -18.05, xb := 15.9) -> void:
	var pt := M.part(S)
	b(pt, xa, xb, v0, 23.0, Z0 - 0.6, Z0 - 0.04, I.SEC, 0.0)
	face(pt, [q(xa, v0, Z0 - 0.03), q(xb, v0, Z0 - 0.03), q(xb, 22.2, Z0 - 0.03), q(xa, 22.2, Z0 - 0.03)], UP, H.WD)
	var n := int(round((xb - xa) / 2.83))
	var w := (xb - xa) / n
	var v := v0
	while v < 22.0:
		var y1 := minf(v + 2.8, 22.2)
		for i in n: face(pt, [q(xa + i * w + 0.03, v + 0.03, Z0), q(xa + (i + 1) * w - 0.03, v + 0.03, Z0), q(xa + (i + 1) * w - 0.03, y1 - 0.03, Z0), q(xa + i * w + 0.03, y1 - 0.03, Z0)], UP, H.DKP if (i * 3 + int(v * 2.0)) % 4 else H.DKQ)
		v += 2.8
	for r: float in [16.7, 17.8]:      # rails let into the floor
		strip(pt, q(xa, r, Z0), q(xb, r, Z0), 0.26, UP, Color8(26, 28, 33))
		strip(pt, q(xa, r, Z0 + 0.005), q(xb, r, Z0 + 0.005), 0.12, UP, Color8(176, 182, 190))
	for r: float in [15.9, 18.25]: strip(pt, q(maxf(-15.8, xa) if xb > 0 else xa, r, Z0), q(xb - 0.1, r, Z0), 0.14, UP, F.HAZ)

static func alcove(S, no: String, open: bool) -> void:      # way to the squad lift, between the racks of two bays
	var pt := M.part(S)
	for e: float in [-1.0, 1.0]:
		var x := LX + e * 1.07
		b(pt, minf(x, x + e * 0.03), maxf(x, x + e * 0.03) + 0.02, 18.2, 22.2, Z0, TOP, H.WL, 0.0)
		for t in 4:
			if e < 0.0: H.panel(pt, q(x, 22.2, tier(t) + 0.05), Vector3(0, 4.0, 0), TH - 0.1, Vector3(1, 0, 0), 1)
	b(pt, LX - 1.05, LX + 1.05, 22.2, 23.0, Z0 + 2.75, TOP, H.WD, 0.0)
	for e: float in [-1.0, 1.0]: b(pt, minf(LX + e * 0.68, LX + e * 1.05), maxf(LX + e * 0.68, LX + e * 1.05), 22.2, 23.0, Z0 - 0.6, Z0 + 2.75, H.WD, 0.0)
	for e: float in [-0.78, 0.78]: b(pt, LX + e - 0.12, LX + e + 0.12, 21.95, 22.25, Z0, Z0 + 2.95, I.YEL, 0.03)      # door frame
	b(pt, LX - 0.9, LX + 0.9, 21.95, 22.25, Z0 + 2.72, Z0 + 3.0, I.YEL, 0.03)
	strip(pt, q(LX - 0.6, 21.95, Z0 + 2.86), q(LX + 0.6, 21.95, Z0 + 2.86), 0.12, N, GO if open else F.REDL)
	if not open:
		for e: float in [-1.0, 1.0]: b(pt, LX + minf(e * 0.02, e * 0.66), LX + maxf(e * 0.02, e * 0.66), 22.3, 22.45, Z0, Z0 + 2.72, H.WL, 0.04)
	H.num(pt, no, q(LX - 0.62, 22.19, Z0 + 3.5), Vector3(1, 0, 0), 1.0, N, F.WHT)
	strip(pt, q(LX, 22.19, Z0 + 5.4), q(LX, 22.19, TOP - 0.8), 0.16, N, COOL)
	b(pt, LX - 1.05, LX + 1.05, 18.2, 18.5, Z0 + 4.1, Z0 + 4.6, H.WL, 0.04)      # lintel with the bay number again
	strip(pt, q(LX - 0.8, 18.2, Z0 + 4.35), q(LX + 0.8, 18.2, Z0 + 4.35), 0.16, N, F.REDL)

static func boxes(pt, x0: float, v0: float, no: String) -> void:      # painted waiting square for one squad, two by three
	var x1 := x0 + 4.6
	var v1 := v0 + 3.0
	for l: Array in [[q(x0, v0, Z0), q(x1, v0, Z0)], [q(x1, v0, Z0), q(x1, v1, Z0)], [q(x1, v1, Z0), q(x0, v1, Z0)], [q(x0, v1, Z0), q(x0, v0, Z0)]]: strip(pt, l[0], l[1], 0.12, UP, Color8(204, 207, 211))
	for i in 3:
		for j in 2: B.disc(pt, T, q(x0 + 0.8 + i * 1.5, v0 + 0.75 + j * 1.5, Z0 + 0.012), UP, 0.36, Color8(110, 116, 126), 18)

static func squad(S, x0: float, v0: float, yaw: float, step := 0.0) -> void:
	for i in 3:
		for j in 2: bot(S, q(x0 + 0.8 + i * 1.5, v0 + 0.75 + j * 1.5, Z0), yaw, step * (1.0 if (i + j) % 2 else -1.0))

static func desk(S, x: float, v: float) -> void:      # wake-up desk: whoever stands here wakes a squad
	var pt := M.part(S)
	b(pt, x - 2.0, x + 2.0, v - 1.6, v + 1.4, Z0, Z0 + 0.22, H.WL, 0.04)
	H.hazard(pt, q(x - 1.95, v - 1.6, Z0 + 0.11), q(x + 1.95, v - 1.6, Z0 + 0.11), 0.13, N)
	b(pt, x - 1.6, x + 1.6, v + 0.35, v + 0.95, Z0 + 0.22, Z0 + 1.22, I.DK, 0.06)
	for k in 3:
		var a := x - 1.5 + k * 1.05
		M.dpoly(pt, T, [q(a, v + 0.36, Z0 + 1.26), q(a + 0.9, v + 0.36, Z0 + 1.26), q(a + 0.9, v + 0.85, Z0 + 1.62), q(a, v + 0.85, Z0 + 1.62)], F.BLUE, Vector3(0, 0.6, 0.8))
		b(pt, a, a + 0.9, v + 0.86, v + 0.92, Z0 + 1.2, Z0 + 1.64, I.DK)
	H.crew(S, q(x - 0.8, v - 0.15, Z0 + 0.22), -PI * 0.5, "white", "work")
	H.crew(S, q(x + 0.9, v - 0.15, Z0 + 0.22), -PI * 0.5, "yellow", "work")

# ------------------------------------------------------------ the four workshops at the forward end of the racks
static func back(pt, z: float, rp: Array) -> void:
	b(pt, 1.9, 15.6, 22.0, 22.2, z, z + 4.1, rp, 0.0)
	strip(pt, q(2.3, 21.98, z + 3.75), q(15.2, 21.98, z + 3.75), 0.22, N, COOL)

static func arm(pt, a: Vector3, e: Vector3, w: Vector3, tip: Vector3) -> void:      # jointed service arm
	b(pt, a.x - 0.22, a.x + 0.22, -a.y - 0.22, -a.y + 0.22, a.z - 0.30, a.z, I.YEL, 0.05)
	for s: Array in [[a, e, 0.11], [e, w, 0.085], [w, tip, 0.045]]: rod(pt, s[0], s[1], s[2], I.YEL if s[2] > 0.05 else I.STL, 10)
	for j: Array in [[a, 0.17], [e, 0.15], [w, 0.11]]: rod(pt, j[0] - Vector3(0.15, 0, 0), j[0] + Vector3(0.15, 0, 0), j[1], F.BK, 14)
	B.cable(pt, T, [a + UP * 0.12, a.lerp(e, 0.5) + N * 0.16, e + UP * 0.17, e.lerp(w, 0.5) + UP * 0.16, w + UP * 0.1], 0.025, H.RUB, 6)

static func repair(S, z: float) -> void:
	var pt := M.part(S)
	back(pt, z, H.WL)
	# standing cradle: a robot with its left arm off, two arms working on it
	b(pt, 3.0, 6.6, 19.6, 21.9, z, z + 0.12, H.WD, 0.03)
	H.hazard(pt, q(3.05, 19.6, z + 0.06), q(6.55, 19.6, z + 0.06), 0.10, N)
	K.rack(S, M.sub(T, q(4.8, CV - 0.55, z + 0.14), PI * 0.5), 1.0)
	var n0: int = S.size()
	racked(S, 4.8, z + 0.12, 0.6, ["arml", "rifle"])
	K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)))
	pt = M.part(S)
	arm(pt, q(3.45, 21.4, z + 0.42), q(3.05, 20.7, z + 1.75), q(3.45, 20.0, z + 2.15), q(3.98, 20.35, z + 1.95))
	arm(pt, q(6.25, 21.4, z + 0.42), q(6.65, 20.7, z + 1.70), q(6.35, 20.0, z + 2.05), q(5.75, 20.1, z + 1.55))
	limb(S, "arml", Transform3D(Basis(Vector3(0, 0, 1), 0.3), q(3.98, 20.1, z + 1.42)))
	R.sparks(S, T, q(5.55, 20.2, z + 1.52), 0.12, 16, 2.2, Vector3(0, 0.6, 0.5), 0.45, 3)
	# table with a robot on its back, one leg off
	pt = M.part(S)
	b(pt, 8.0, 10.9, 19.75, 20.85, z + 0.78, z + 0.92, H.SHUT, 0.03)
	for x: float in [8.3, 10.6]: b(pt, x - 0.12, x + 0.12, 20.1, 20.5, z, z + 0.78, F.BK, 0.03)
	n0 = S.size()
	var o: Dictionary = K.rack_pose()
	o["lit"] = 0.0
	o["hide"] = ["legr", "rifle", "carry"]
	o["root"] = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), q(8.35, 20.3, z + 1.10))      # lying along x, chest up
	R.build(S, T, o)
	B.lit = 1.0
	limb(S, "legr", Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), q(12.45, 20.35, z + 1.10)))
	pt = M.part(S)
	b(pt, 11.6, 13.5, 19.9, 20.8, z, z + 0.94, I.DK, 0.04)      # bench with drawers
	for k in 4: strip(pt, q(11.7, 19.9, z + 0.18 + k * 0.2), q(13.4, 19.9, z + 0.18 + k * 0.2), 0.03, N, Color8(150, 156, 164))
	for x: float in [8.9, 10.0]:      # lamps over the table
		rod(pt, q(x, 20.3, z + 4.1), q(x, 20.3, z + 2.95), 0.03, I.STL, 6)
		b(pt, x - 0.38, x + 0.38, 20.05, 20.55, z + 2.83, z + 2.95, H.SHUT, 0.04)
		strip(pt, q(x - 0.32, 20.05, z + 2.89), q(x + 0.32, 20.05, z + 2.89), 0.08, N, H.WARM)
	b(pt, 14.1, 15.4, 21.2, 22.0, z, z + 2.3, B.ramp([[60, 14, 12], [104, 26, 22], [146, 40, 34], [178, 58, 50], [200, 84, 74], [226, 130, 120]]), 0.04)      # red tool chest
	for k in 9: strip(pt, q(14.2, 21.2, z + 0.25 + k * 0.22), q(15.3, 21.2, z + 0.25 + k * 0.22), 0.03, N, Color8(24, 20, 20))
	H.crew(S, q(9.5, 21.35, z), PI * 0.5, "white", "work")
	H.crew(S, q(7.3, 19.4, z), 2.7, "green", "stand")
	for k in 8: b(pt, 8.0 + k * 0.62, 8.42 + k * 0.62, 21.75, 22.0, z + 2.2 + 0.0 * k, z + 2.75, [F.BK, H.WD, I.YEL][k % 3], 0.03)      # parts bins

static func power(S, z: float) -> void:      # wall of power packs; a small gantry takes them in and out
	var pt := M.part(S)
	back(pt, z, H.WD)
	b(pt, 2.6, 13.4, 21.2, 22.0, z, z + 3.55, H.WL, 0.03)
	for i in 12:
		for j in 6:
			if i == 8 and j == 3: continue
			var x := 2.75 + i * 0.885
			var w := z + 0.2 + j * 0.54
			b(pt, x, x + 0.80, 21.06, 21.4, w, w + 0.46, H.SHUT if (i * 5 + j * 3) % 7 else F.BK, 0.04)
			b(pt, x + 0.24, x + 0.56, 21.0, 21.08, w + 0.10, w + 0.17, F.BK)
			strip(pt, q(x + 0.12, 21.06, w + 0.34), q(x + 0.12 + [0.56, 0.56, 0.40, 0.24][(i * 7 + j * 5) % 4], 21.06, w + 0.34), 0.07, N, [GO, GO, GO, AMB][(i * 7 + j * 5) % 4])
	var gx := 2.75 + 8 * 0.885 + 0.40      # gantry with a pack in its grip
	for h: float in [0.06, 3.72]: b(pt, 2.6, 13.4, 20.55, 20.70, z + h, z + h + 0.12, I.STL)
	b(pt, gx - 0.75, gx - 0.60, 20.45, 20.80, z + 0.18, z + 3.72, I.YEL, 0.03)
	b(pt, gx - 0.62, gx + 0.45, 20.50, 20.75, z + 1.62, z + 1.76, I.YEL, 0.03)
	b(pt, gx - 0.40, gx + 0.40, 20.28, 20.98, z + 1.80, z + 2.26, H.SHUT, 0.04)
	strip(pt, q(gx - 0.28, 20.28, z + 2.13), q(gx + 0.28, 20.28, z + 2.13), 0.07, N, GO)
	for k in 5: rod(pt, q(3.0 + k * 2.4, 21.7, z + 3.5), q(3.0 + k * 2.4, 21.7, z + 4.25), 0.10, [H.COP, H.RUB][k % 2], 8)
	b(pt, 13.9, 15.4, 21.0, 22.0, z, z + 2.9, I.DK, 0.05)      # switch cabinet
	for k in 3: strip(pt, q(14.1, 21.0, z + 1.5 + k * 0.36), q(14.9, 21.0, z + 1.5 + k * 0.36), 0.22, N, F.BLUE if k else AMB)
	H.crew(S, q(14.3, 19.7, z), -PI * 0.5, "purple", "work")

static func guns(S, z: float) -> void:
	var pt := M.part(S)
	back(pt, z, H.SHUT)
	for r in 2:
		var w := z + 0.95 + r * 1.40
		b(pt, 2.4, 12.4, 21.55, 22.0, w - 0.20, w - 0.10, F.BK)
		b(pt, 2.4, 12.4, 21.80, 22.0, w + 0.62, w + 0.72, F.BK)
		for k in 24: B.rifle(S, B.fx(T, q(2.75 + k * 0.40, 21.70, w - 0.08), UP, N), [true, true])
	pt = M.part(S)
	for k in 10: b(pt, 2.45 + k * 1.0, 3.35 + k * 1.0, 21.2, 22.0, z + 0.05, z + 0.62, H.ORD, 0.03)      # magazine boxes
	for k in 10: strip(pt, q(2.55 + k, 21.2, z + 0.42), q(2.9 + k, 21.2, z + 0.42), 0.12, N, F.HAZ)
	b(pt, 12.9, 15.4, 20.6, 21.9, z, z + 0.95, I.DK, 0.04)      # issue counter, two rifles on it
	for k in 2: B.rifle(S, B.fx(T, q(13.1 + k * 0.15, 20.85 + k * 0.45, z + 1.12), Vector3(1, 0, 0), N), [true, k == 0])
	for x: float in [2.35, 12.5]: b(pt, x - 0.06, x + 0.06, 21.0, 21.12, z, z + 4.1, H.WD)      # cage: its two grilles are slid aside
	for k in 14: rod(pt, q(12.6 + k * 0.10, 21.06, z + 1.4), q(12.6 + k * 0.10, 21.06, z + 4.0), 0.018, I.STL, 5)
	H.crew(S, q(14.2, 21.0 - 1.0, z), -PI * 0.5, "red", "work")

static func parts(S, z: float) -> void:
	var pt := M.part(S)
	back(pt, z, H.WL)
	for h: float in [1.62, 3.42]: rod(pt, q(2.4, 21.35, z + h + 0.12), q(15.3, 21.35, z + h + 0.12), 0.05, I.STL, 8)
	for x: float in [2.4, 6.7, 11.0, 15.3]: b(pt, x - 0.05, x + 0.05, 21.25, 22.0, z, z + 3.75, F.BK)
	var out := Basis(Vector3(0, 0, 1), PI * 0.5)
	for k in 9: limb(S, "arml" if k % 2 else "armr", Transform3D(out, q(2.95 + k * 0.42, 21.35, z + 3.05)))
	for k in 8: limb(S, "legl" if k % 2 else "legr", Transform3D(out, q(7.25 + k * 0.46, 21.35, z + 2.95)))
	for k in 7: limb(S, "head", Transform3D(out, q(11.6 + k * 0.52, 21.4, z + 2.75)))
	b(pt, 11.2, 15.2, 21.1, 22.0, z + 2.42, z + 2.52, F.BK)
	for k in 5: limb(S, "chest", Transform3D(out, q(11.75 + k * 0.74, 21.4, z + 1.95)))
	b(pt, 11.2, 15.2, 21.0, 22.0, z + 1.52, z + 1.62, F.BK)
	for k in 14: b(pt, 2.5 + k * 0.62, 3.05 + k * 0.62, 21.2, 22.0, z + 0.05, z + 0.60, [H.WD, F.N2, I.YEL, H.WD][k % 4], 0.03)
	for k in 14: b(pt, 2.5 + k * 0.62, 3.05 + k * 0.62, 21.25, 22.0, z + 0.70, z + 1.20, [F.N2, H.WD, H.WD, H.ORD][k % 4], 0.03)
	for k in 6: b(pt, 11.2 + k * 0.67, 11.8 + k * 0.67, 21.1, 22.0, z + 0.05, z + 1.30, [F.BK, H.WD][k % 2], 0.03)
	H.crew(S, q(10.3, 19.6, z), -2.2, "green", "point")

static func shops(S) -> void:
	repair(S, tier(0))
	power(S, tier(1))
	guns(S, tier(2))
	parts(S, tier(3))

# ------------------------------------------------------------ squad lift, inside the wall between two hangars
static func car(S, z: float, full: bool, cut: bool) -> void:
	var pt := M.part(S)
	b(pt, -17.68, -16.30, 23.95, 29.62, z - 0.16, z, H.DKP, 0.02)
	b(pt, -17.68, -16.30, 23.95, 29.62, z + 2.42, z + 2.52, F.N2, 0.02)
	b(pt, -17.72, -17.64, 23.95, 29.62, z, z + 2.42, H.SHUT, 0.0)
	for k in 6: b(pt, -17.66, -17.62, 24.05 + k * 0.92, 24.89 + k * 0.92, z + 0.25, z + 2.2, H.WL, 0.0)
	strip(pt, q(-17.62, 24.1, z + 2.32), q(-17.62, 29.5, z + 2.32), 0.10, Vector3(1, 0, 0), COOL)
	for v: float in [23.95, 29.54]: b(pt, -17.68, -16.30, v, v + 0.08, z + (2.2 if v < 25.0 else 0.0), z + 2.42, I.YEL, 0.0)
	if cut:
		H.hazard(pt, q(-16.30, 24.0, z - 0.08), q(-16.30, 29.6, z - 0.08), 0.14, Vector3(1, 0, 0))
		for v: float in [25.2, 28.4]:      # girder over the roof, shoes on the rails, ropes
			b(pt, -17.6, -16.4, v - 0.09, v + 0.09, z + 2.52, z + 2.82, I.YEL, 0.03)
			for h: float in [-0.1, 2.6]: b(pt, -17.80, -17.62, v - 0.2, v + 0.2, z + h - 0.16, z + h + 0.16, F.BK, 0.02)
	if full:
		for k in 6: bot(S, q(-17.05, 24.50 + k * 0.88, z), 0.0)

static func shaft(S, z: float) -> void:
	var pt := M.part(S)
	var X := Vector3(1, 0, 0)
	b(pt, -18.0, -17.86, 23.0, 30.0, -5.0, 25.6, H.WD, 0.0)      # rear skin
	for j in 11: for i in 2: H.panel(pt, q(-17.86, 23.05 + i * 3.45, -4.95 + j * 2.75), Vector3(0, -3.4, 0), 2.7, X, 1)
	for w: Array in [[23.0, 23.3, -1.6, 14.4], [29.72, 30.0, -5.0, 25.6], [23.0, 23.3, 16.0, 25.6]]:
		b(pt, -18.0, -16.12, w[0], w[1], w[2], w[3], H.WL, 0.0)
		face(pt, [q(-16.11, w[0], w[2]), q(-16.11, w[1], w[2]), q(-16.11, w[1], w[3]), q(-16.11, w[0], w[3])], X, I.SEC)
	b(pt, -18.0, -16.12, 23.0, 30.0, -5.5, -5.0, I.SEC, 0.0)
	for v: float in [25.2, 28.4]:      # guide rails, buffers, ropes up to the winch
		b(pt, -17.88, -17.76, v - 0.08, v + 0.08, -5.0, 23.4, H.SHUT)
		rod(pt, q(-17.0, v, -5.0), q(-17.0, v, -4.62), 0.20, I.YEL, 14)
		for e: float in [-0.06, 0.06]: rod(pt, q(-17.0, v + e, z + 2.8), q(-17.0, v + e, 23.9), 0.020, H.RUB, 5)
		K.ring(pt, T, q(-17.0, v, 23.95), X, 0.30, -0.10, 0.30, 0.10, I.YEL, false, 18)
		K.ring(pt, T, q(-16.88, v, 23.95), X, 0.06, 0.0, 0.30, 0.0, I.STL, false, 18)
	b(pt, -17.86, -16.2, 23.3, 29.72, 23.35, 23.5, H.DKP, 0.0)      # winch floor
	rod(pt, q(-17.0, 26.2, 24.25), q(-17.0, 27.3, 24.25), 0.42, I.STL, 20)
	for k in 9: rod(pt, q(-17.0, 26.25 + k * 0.115, 24.25), q(-17.0, 26.32 + k * 0.115, 24.25), 0.46, H.RUB, 18)
	b(pt, -17.45, -16.5, 27.35, 27.85, 23.5, 24.75, F.N1, 0.06)
	rod(pt, q(-17.0, 27.85, 24.25), q(-17.0, 28.0, 24.25), 0.36, H.SHUT, 18)
	var cz := lerpf(20.0, -3.6, (z - Z0) / (18.12 - Z0))      # counterweight: down when the car is up
	for v: float in [23.42, 23.86]: b(pt, -17.2, -17.1, v - 0.03, v + 0.03, 0.0, 23.3, I.STL)
	for k in 8: b(pt, -17.5, -16.5, 23.40, 23.88, maxf(cz, -1.2) + k * 0.27, maxf(cz, -1.2) + 0.25 + k * 0.27, I.YEL if k in [0, 7] else F.BK)
	rod(pt, q(-17.0, 23.64, maxf(cz, -1.2) + 2.1), q(-17.0, 23.64, 23.9), 0.022, H.RUB, 5)
	for k in 7: strip(pt, q(-17.78, 29.55, -3.6 + k * 3.8), q(-17.78, 29.55, -1.8 + k * 3.8), 0.12, X, COOL)
	b(pt, -18.0, -16.12, 23.0, 30.0, 25.3, 25.6, H.WD, 0.0)
	# gate at the bottom
	b(pt, -17.68, -16.30, 23.02, 23.10, Z0, Z0 + 2.6, H.WL, 0.02)

static func section(S) -> void:      # what lies round the lift: barracks, strip, hangar
	var pt := M.part(S)
	var X := Vector3(1, 0, 0)
	var xf := -14.6
	var slab := func(v0: float, v1: float, z0: float, z1: float, rp: Array, x1: float) -> void:
		b(pt, -18.0, x1, v0, v1, z0, z1, rp, 0.0)
		face(pt, [q(x1 + 0.01, v0, z0), q(x1 + 0.01, v1, z0), q(x1 + 0.01, v1, z1), q(x1 + 0.01, v0, z1)], X, I.SEC)
	slab.call(30.0, 45.4, -5.0, -4.4, I.FLR, xf)
	for k in 3: slab.call(30.0, 45.4, I.BD[k] - 0.45, I.BD[k], I.FLR, xf)
	slab.call(30.0, 45.4, 14.4, 15.96, H.WD, xf)
	slab.call(9.0, 23.0, 14.4, 15.96, H.WD, xf)
	slab.call(23.0, 30.0, 14.4, 15.96, H.WD, -18.0 + 0.01)
	b(pt, -18.0, -17.9, 30.0, 45.4, -4.4, 14.4, H.WL, 0.0)
	b(pt, -18.0, xf, 45.1, 45.4, -5.0, 14.4, H.WL, 0.0)
	face(pt, [q(xf + 0.01, 45.1, -5.0), q(xf + 0.01, 45.4, -5.0), q(xf + 0.01, 45.4, 14.4), q(xf + 0.01, 45.1, 14.4)], X, I.SEC)
	for j in 4:      # bunk rooms
		var h: float = (14.4 if j == 0 else I.BD[j - 1] - 0.45) - I.BD[j]
		var pr := M.part(S)
		strip(pr, q(-17.89, 30.5, I.BD[j] + h - 0.3), q(-17.89, 44.8, I.BD[j] + h - 0.3), 0.16, X, H.WARM)
		for c in 2: b(pr, -17.9, xf - 0.05, 35.0 + c * 5.0, 35.15 + c * 5.0, I.BD[j], I.BD[j] + h, H.WL, 0.0)
		for w in 6:
			var v := 30.6 + w * 2.45 + (0.25 if w > 1 else 0.0) + (0.15 if w > 3 else 0.0)
			for u in 3:
				b(pr, -17.8, -16.9, v, v + 2.0, I.BD[j] + 0.35 + u * 1.05, I.BD[j] + 0.45 + u * 1.05, F.BK)
				b(pr, -17.78, -16.92, v + 0.05, v + 1.95, I.BD[j] + 0.45 + u * 1.05, I.BD[j] + 0.60 + u * 1.05, I.BED, 0.05)
				b(pr, -17.7, -17.0, v + 0.1, v + 0.45, I.BD[j] + 0.60 + u * 1.05, I.BD[j] + 0.70 + u * 1.05, H.SHUT, 0.04)
			for g: float in [-0.05, 2.05]: rod(pr, q(-16.88, v + g, I.BD[j]), q(-16.88, v + g, I.BD[j] + 3.0), 0.035, I.STL, 6)
	H.crew(S, q(-15.8, 32.6, I.BD[1]), 0.6, "field", "stand")
	H.crew(S, q(-15.6, 41.4, I.BD[2]), -0.4, "field", "stand")
	H.crew(S, q(-15.7, 37.4, I.BD[0]), 0.2, "field", "guard")

# ------------------------------------------------------------ scenes
static func ceiling(S, x0: float, x1: float) -> void:
	var pt := M.part(S)
	var x := x0
	while x < x1 - 4.0:      # in pieces, so the ones past the camera can be dropped alone
		for k in 8: b(pt, x, x + 4.2, -23.0 + k * 5.75, -17.3 + k * 5.75, TOP, TOP + 0.4, H.WL, 0.05)
		x += 4.25
	x = x0 + 4.0
	while x < x1:
		b(pt, x - 0.18, x + 0.18, -18.0, 18.0, TOP - 0.75, TOP, H.WL, 0.0)
		x += 8.5
	for v: float in [-12.0, -4.0, 4.0, 12.0]:
		x = x0 + 1.0
		while x < x1 - 5.0:
			b(pt, x, x + 6.4, v - 0.5, v + 0.5, TOP - 1.05, TOP - 0.85, H.WL, 0.0)
			strip(pt, q(x + 0.2, v, TOP - 1.05), q(x + 6.2, v, TOP - 1.05), 0.7, -UP, COOL)
			x += 8.5
	for v: float in [-17.25, 17.25]:
		for k in 30: b(pt, x0 + k * 4.4, x0 + 4.4 + k * 4.4, v - 0.12, v + 0.12, TOP - 0.3, TOP, I.STL)
	for e: int in 3:
		for k in 30: rod(pt, q(x0 + k * 4.4, [-1.2, -0.7, 0.8][e], TOP - 0.45), q(x0 + 4.4 + k * 4.4, [-1.2, -0.7, 0.8][e], TOP - 0.45), 0.18, [H.COP, I.STL, I.STL][e], 10)

static func bay(S, near: bool, dock: Array, out: Dictionary, no: String) -> void:
	racks(S, near, dock, out)
	if near: shops(S)
	else:
		for t in 4: back(M.part(S), tier(t), H.WL)
	alcove(S, no, false)

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	T = T0
	H.T = T0
	B.lit = 1.0
	MARK = [["hall", 0]]
	F.rng.seed = 7
	R.B.rng.seed = 7
	I.CUT = []
	var gone := [0, 0, 0, 0, 0, 0]
	match String(st.scene):
		"vault":
			hall(S, 3.0)
			var pt := M.part(S)
			for k in 3: boxes(pt, -13.6 + k * 6.6, 10.6, "3")
			strip(pt, q(-13.6, 14.9, Z0), q(-17.0, 14.9, Z0), 0.16, UP, F.REDL)
			strip(pt, q(-17.0, 14.9, Z0), q(-17.0, 22.0, Z0), 0.16, UP, F.REDL)
			strip(pt, q(6.0, 14.9, Z0), q(-13.6, 14.9, Z0), 0.16, UP, F.REDL)
			mark("racks", S)
			racks(S, true, [2, -2.575], {"0,0": gone, "0,1": gone, "1,0": gone, "2,1": [2, 2, 2, 2, 2, 2]})
			mark("workshops", S)
			shops(S)
			mark("alcove", S)
			alcove(S, "03", false)
			mark("carrier", S)
			carrier(S, -2.575, tier(2), false)
			mark("squads", S)
			squad(S, -7.0, 10.6, PI)
			squad(S, -0.4, 10.6, PI)
			for k in 6: bot(S, q(-17.0, 20.9 - k * 1.15, Z0), -PI * 0.5, 1.0 if k % 2 else -1.0)
			mark("desk", S)
			desk(S, 10.4, 11.0)
			mark("crew", S)
			H.crew(S, q(-11.0, 8.4, Z0), -1.3, "yellow", "point")
			H.crew(S, q(-8.0, 19.4, tier(3)), 1.9, "white", "stand")
		"vhall":
			for i in 4:
				var n0: int = S.size()
				hall(S, 0.0, -18.05, 15.95)
				var pt := M.part(S)
				for k in 3: boxes(pt, -13.6 + k * 6.6, 10.6, "3")
				strip(pt, q(15.9, 14.9, Z0), q(-17.0, 14.9, Z0), 0.16, UP, F.REDL)
				bay(S, i < 2, [1 + i % 3, -2.575], {"0,1": gone, "0,0": gone} if i == 0 else {"0,0": gone}, "0%d" % (3 + i if i < 3 else 1))
				if i == 0: carrier(S, -11.225, tier(1), true)
				else: carrier(S, -2.575, tier(1 + i % 3), false)
				if i == 0: squad(S, -7.0, 10.6, 0.0)
				if i == 1:
					for a in 3:
						for c in 2: bot(S, q(-12.8 + a * 1.5, 11.35 + c * 1.5, Z0), 0.0)
				K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(-34.0 * i, 0, 0)))
				n0 = S.size()
				hall(S, 0.0, -18.05, 15.95)
				pt = M.part(S)
				for k in 3: boxes(pt, -13.6 + k * 6.6, 10.6, "3")
				strip(pt, q(15.9, 14.9, Z0), q(-17.0, 14.9, Z0), 0.16, UP, F.REDL)
				bay(S, i < 2, [2, 5.35], {"0,1": gone} if i == 0 else {}, "0%d" % (3 + i if i < 3 else 1))
				carrier(S, 5.35, tier(2), false)
				if i == 0: squad(S, -0.4, 10.6, PI)
				K.move(S, n0, Transform3D(Basis(UP, PI), Vector3(-34.0 * i - 1.05, 0, 0)))
			var c0: int = S.size()
			ceiling(S, -121.0, 15.0)
			for i in range(c0, S.size()):
				for f in S[i].f: f["nocast"] = true      # the lamps hang under it, so it must not shade the hall
			H.strip(M.part(S), q(-120.0, 0, Z0), q(-4.0, 0, Z0), 0.10, UP, Color8(150, 156, 164))
			var pt := M.part(S)
			b(pt, -121.5, -121.0, -23.0, 23.0, Z0, TOP, H.WL, 0.0)      # bulkhead at the end, with its armoured door
			b(pt, -121.0, -120.6, -4.0, 4.0, Z0, Z0 + 7.0, I.YEL, 0.1)
			for e: float in [-1.0, 1.0]: b(pt, -120.7, -120.3, minf(e * 0.1, e * 3.6), maxf(e * 0.1, e * 3.6), Z0, Z0 + 6.5, H.WD, 0.1)
			strip(pt, q(-120.55, -3.4, Z0 + 6.78), q(-120.55, 3.4, Z0 + 6.78), 0.3, Vector3(1, 0, 0), F.REDL)
			desk(S, 2.0, 0.0)
		"vrack":
			hall(S, 14.6, -18.05, 2.0)
			mark("racks", S)
			racks(S, true, [1, -11.225], {"1,0": [0, 0, 0, 0, 2, 2]}, 2, false)
			mark("carrier", S)
			carrier(S, -11.225, tier(1), false, tier(2) + 1.6)
			mark("robots", S)
			for k in 3: bot(S, q(-14.6 + k * 1.35, 17.25, tier(1)), PI * 0.5)
			bot(S, q(-10.55, 19.35, tier(1)), PI * 0.5, 1.0)
			mark("crew", S)
			H.crew(S, q(-1.2, 19.5, tier(1)), 2.9, "white", "stand")
			H.crew(S, q(-4.6, 19.6, Z0), -PI * 0.5, "green", "work")
		"vshops":
			hall(S, 16.0, 1.4, 15.95)
			var pt := M.part(S)
			b(pt, 1.4, 15.9, 22.2, 23.0, Z0 - 0.6, TOP, H.WD, 0.0)
			face(pt, [q(1.4, 22.2, TOP + 0.02), q(15.9, 22.2, TOP + 0.02), q(15.9, 23.0, TOP + 0.02), q(1.4, 23.0, TOP + 0.02)], UP, I.SEC)
			frame(pt, [1.62, 8.9, 15.75])
			for t in range(1, 4): deck(pt, t, 1.4, 15.9, [])
			mark("workshops", S)
			shops(S)
		"vlift":
			hall(S, 9.0, -51.9, -14.6)
			var n0: int = S.size()
			mark("next bay", S)
			racks(S, true, [], {})
			shops(S)
			K.move(S, n0, Transform3D(Basis.IDENTITY, Vector3(-34.0, 0, 0)))
			mark("alcove", S)
			var pt := M.part(S)
			b(pt, -18.10, -18.05, 18.2, 22.2, Z0, TOP, H.WL, 0.0)
			for t in 4: H.panel(pt, q(-18.05, 22.2, tier(t) + 0.05), Vector3(0, 4.0, 0), TH - 0.1, Vector3(1, 0, 0), 1)
			b(pt, -18.05, -16.12, 22.2, 23.0, Z0 + 2.75, TOP, H.WD, 0.0)
			face(pt, [q(-16.11, 22.2, Z0 + 2.75), q(-16.11, 23.0, Z0 + 2.75), q(-16.11, 23.0, TOP), q(-16.11, 22.2, TOP)], Vector3(1, 0, 0), I.SEC)
			mark("around", S)
			section(S)
			mark("shaft", S)
			shaft(S, 18.12)
			mark("car", S)
			car(S, 18.12, false, true)
			mark("squad in the lift", S)
			for k in 6: bot(S, q(-17.05 if k % 2 else -15.6, 24.50 + k * 0.88, 18.12), 0.0, 0.0 if k % 2 else 1.0)
			mark("next squad", S)
			for k in 6: bot(S, q(-17.0, 21.3 - k * 1.05, Z0), -PI * 0.5)
			mark("hangar", S)
			H.slice(S)
	for p in S:
		for f in p.f: f.glass = true
