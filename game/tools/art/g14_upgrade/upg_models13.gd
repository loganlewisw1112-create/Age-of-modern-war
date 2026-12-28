## Art upgrade batch 11 (2026-12-11): Flail (back on its original design), Spindle (redesign), Stonefall, Hammerhead,
## Nightjar, Canopy, Lodestar, Stormwing, Falcon.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const U6 = preload("upg_models6.gd")
const U10 = preload("upg_models10.gd")
const W = preload("upg_models12.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const LG := Color8(128, 134, 136)
const LW := Color8(152, 156, 148)       # warm light grey of the older jets
const MG := Color8(100, 106, 110)
const DG := Color8(72, 78, 84)
const ARC := Color8(110, 220, 250)
const AMBER := Color8(226, 170, 70)
const TANB := Color8(150, 134, 96)
const RADOME := Color8(98, 66, 52)


# ---------------------------------------------------------------- shared helpers
## Faceted tall body. Rows are [x, half width, top z, bottom z, shoulder z].
static func body(pt: Dictionary, T: Dictionary, col: Color, st: Array) -> void:
	var secs: Array = []
	for e: Array in st:
		var w := float(e[1])
		var zt := float(e[2])
		var zb := float(e[3])
		var zs := float(e[4])
		secs.append([float(e[0]), PackedVector2Array([Vector2(-w, zs), Vector2(-w * 0.6, zt), Vector2(w * 0.6, zt), Vector2(w, zs), Vector2(w * 0.7, zb), Vector2(-w * 0.7, zb)])])
	M.loft(pt, T, secs, L.rp(col), {"edge": false})


## Faceted gunship canopy. Rows front to rear are [x, half width, sill z, roof z]. Frames at every station, roof spine,
## sills, glare streaks and one helmet per seat position.
static func gcan(S: Array, T: Dictionary, st: Array, seats: Array, lay := 1.4) -> void:
	var cn := M.part(S, lay)
	var secs: Array = []
	var rings: Array = []
	for e: Array in st:
		var x := float(e[0])
		var w := float(e[1])
		var zb := float(e[2])
		var zt := float(e[3])
		secs.append([x, PackedVector2Array([Vector2(-w, zb), Vector2(-w * 0.62, zt), Vector2(w * 0.62, zt), Vector2(w, zb)])])
		rings.append([Vector3(x, -w, zb), Vector3(x, -w * 0.62, zt + 0.02), Vector3(x, w * 0.62, zt + 0.02), Vector3(x, w, zb)])
	M.loft(cn, T, secs, L.rp(U.GL_MID), {"glass": true})
	for i in rings.size():
		var r: Array = rings[i]
		if i > 0 and i < rings.size() - 1:
			for k in 3:
				M.dline(cn, T, r[k], r[k + 1], U.FRAME, UP)
		if i < rings.size() - 1:
			var n: Array = rings[i + 1]
			M.dline(cn, T, ((r[1] as Vector3) + r[2]) * 0.5, ((n[1] as Vector3) + n[2]) * 0.5, U.FRAME, UP)      # roof spine
			for k: int in [0, 3]:
				var sd := -1.0 if k == 0 else 1.0
				M.dline(cn, T, (r[k] as Vector3) + Vector3(0, sd * 0.02, 0.02), (n[k] as Vector3) + Vector3(0, sd * 0.02, 0.02), U.FRAME, Vector3(0, sd, 0.3))
				var k2 := 1 if k == 0 else 2
				M.dline(cn, T, r[k2], n[k2], U.FRAME, Vector3(0, sd, 1))
			if i >= 1 and i <= 2:
				for sd: float in [-1.0, 1.0]:
					var a: Vector3 = (r[0] as Vector3).lerp(r[1], 0.75)
					var b: Vector3 = (n[0] as Vector3).lerp(n[1], 0.3)
					M.dline(cn, T, Vector3(lerpf(a.x, b.x, 0.2), sd * absf(a.y), a.z), Vector3(lerpf(a.x, b.x, 0.7), sd * absf(b.y), b.z), U.GL_GLARE, Vector3(0.2, sd, 0.6))
	for hc: Vector3 in seats:
		M.dpoly(cn, T, [hc + Vector3(0.17, -0.17, 0), hc + Vector3(0.17, 0.17, 0), hc + Vector3(-0.17, 0.17, 0), hc + Vector3(-0.17, -0.17, 0)], Color8(58, 66, 62), UP)
		M.dline(cn, T, hc + Vector3(0.18, -0.12, 0.01), hc + Vector3(0.18, 0.12, 0.01), AMBER.darkened(0.3), UP)


static func intake(pt: Dictionary, T: Dictionary, x0: float, x1: float, s: float, ya: float, yb: float, z0: float, z1: float, col: Color) -> void:
	var y0 := minf(s * ya, s * yb)
	var y1 := maxf(s * ya, s * yb)
	L.bx(pt, T, x0, x1, y0, y1, z0, z1, L.rp(col), Vector3(0.0, 0.5, 0.06))
	M.dpoly(pt, T, [Vector3(x1 + 0.01, y0 + 0.06, z0 + 0.06), Vector3(x1 + 0.01, y1 - 0.06, z0 + 0.06), Vector3(x1 + 0.01, y1 - 0.06, z1 - 0.06), Vector3(x1 + 0.01, y0 + 0.06, z1 - 0.06)], U.HOLE, FWD)


static func louvres(pt: Dictionary, T: Dictionary, x: float, n: int, hw: float, z: float, y := 0.0, dx := 0.2) -> void:
	for i in n:
		M.dline(pt, T, Vector3(x - i * dx, y - hw, z), Vector3(x - i * dx, y + hw, z), U.HOLE, UP)


static func rocket_pod(pt: Dictionary, T: Dictionary, x: float, y: float, z: float, ln: float, r: float, col: Color) -> void:
	U10._fus(pt, T, [[x + ln * 0.5, r], [x - ln * 0.36, r], [x - ln * 0.5, r * 0.55]], z, col, 12, y)
	L.cylf(pt, T, x + ln * 0.2, x + ln * 0.27, r * 1.03, z, L.rp(AMBER), 12, {"edge": false}, r * 1.03, y)
	var d: Array = []
	for k in 12:
		d.append(Vector3(x + ln * 0.5 + 0.01, y + cos(TAU * k / 12.0) * r * 0.88, z + sin(TAU * k / 12.0) * r * 0.88))
	M.dpoly(pt, T, d, U.DARK, FWD)
	M.dpx(pt, T, Vector3(x + ln * 0.5 + 0.02, y, z), AMBER, FWD)
	for k in 6:
		M.dpx(pt, T, Vector3(x + ln * 0.5 + 0.02, y + cos(TAU * k / 6.0) * r * 0.55, z + sin(TAU * k / 6.0) * r * 0.55), AMBER, FWD)


static func tri(pt: Dictionary, T: Dictionary, Wn: Array, pts: Array) -> void:
	var o: Array = []
	for e: Array in pts:
		o.append(W.wp(Wn, float(e[0]), float(e[1])))
	M.dpoly(pt, T, o, U.TEAMG, UP, true)


static func grid(pt: Dictionary, T: Dictionary, Wn: Array, col: Color) -> void:
	for u: float in [0.25, 0.5, 0.75]:
		W.wl(pt, T, Wn, u, 0.04, u, 0.74, col.darkened(0.3))
	W.wl(pt, T, Wn, 0.03, 0.45, 0.97, 0.45, col.darkened(0.3))


# ====================================================================== FLAIL
## Flak gunship, original layout: tall faceted body, big gunship canopy on the nose, two staggered drum magazines with
## team caps behind it, amber feed chutes running down both canopy sides to the chin-mounted rotary cannon, short
## drooped wings with tip pods, V fins, twin engines.
static func flail(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	body(pt, T, LG, [[4.5, 0.4, 0.2, -0.5, -0.1], [3.2, 0.85, 0.5, -0.8, -0.1], [1.0, 1.25, 0.95, -0.9, 0.0], [-1.6, 1.3, 1.0, -0.85, 0.05], [-3.6, 0.95, 0.75, -0.5, 0.1], [-5.0, 0.55, 0.45, -0.2, 0.1]])
	# hull detail: seams, rivet rows, rear louvres, access doors, nose sensor
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(3.2, s * 0.86, -0.1), Vector3(-3.6, s * 0.96, 0.1), LG.darkened(0.4), Vector3(0, s, 0.2))
		M.dline(pt, T, Vector3(1.0, s * 0.76, 0.96), Vector3(-3.6, s * 0.58, 0.76), LG.darkened(0.4), UP)
		U._rivets(pt, T, Vector3(0.6, s * 1.28, -0.3), Vector3(-1.5, s * 1.32, -0.3), 7, Vector3(0, s, 0))
		U._rect(pt, T, [Vector3(-0.2, s * 1.3, -0.1), Vector3(-1.3, s * 1.32, -0.1), Vector3(-1.3, s * 1.25, -0.6), Vector3(-0.2, s * 1.23, -0.6)], LG.darkened(0.42), Vector3(0, s, -0.2))
		for i in 4:
			M.dline(pt, T, Vector3(-2.4 - i * 0.24, s * 0.2, 0.92 - i * 0.03), Vector3(-2.4 - i * 0.24, s * 0.55, 0.92 - i * 0.03), U.HOLE, UP)
		L.bx(pt, T, 1.6, 3.0, minf(s * 0.95, s * 1.12), maxf(s * 0.95, s * 1.12), -0.75, -0.15, L.rp(LG.darkened(0.14)), Vector3(0.25, 0.1, 0.0))     # cheek armour
		L.rod(pt, T, Vector3(1.4, s * 0.8, -1.25), Vector3(-1.8, s * 0.8, -1.25), 0.05, L.rp(U.DARK), 4)                                    # skid
		for x: float in [1.0, -1.4]:
			L.rod(pt, T, Vector3(x, s * 0.7, -0.85), Vector3(x, s * 0.8, -1.25), 0.04, L.rp(U.STEEL_D), 4)
	L.cylz(pt, T, 4.3, 0.0, 0.2, 0.36, 0.14, L.rp(U.DARK), 8, {"edge": false})
	M.dpx(pt, T, Vector3(4.45, 0.0, 0.3), U.GL_SKY, FWD)
	# canopy
	gcan(S, T, [[4.1, 0.2, 0.24, 0.3], [3.3, 0.56, 0.42, 1.02], [2.2, 0.62, 0.72, 1.5], [1.3, 0.56, 0.9, 1.48], [0.8, 0.4, 0.95, 1.15]], [Vector3(2.9, 0, 1.12), Vector3(1.75, 0, 1.46)])
	# drum magazines: stepped base, amber band, rivets, team cap with hatch
	var gn := M.part(S, 1.5)
	for e: Array in [[-0.3, 0.72], [-1.75, -0.72]]:
		var dx := float(e[0])
		var dy := float(e[1])
		L.cylz(gn, T, dx, dy, 0.85, 1.12, 0.92, L.rp(LG.darkened(0.2)), 16, {"edge": false})
		L.cylz(gn, T, dx, dy, 1.12, 1.62, 0.74, L.rp(LG.darkened(0.06)), 16, {"edge": false})
		L.cylz(gn, T, dx, dy, 1.3, 1.37, 0.76, L.rp(AMBER), 16, {"edge": false})
		L.cylz(gn, T, dx, dy, 1.62, 1.7, 0.8, L.rp(LG.darkened(0.25)), 16, {"edge": false})
		L.cylz(gn, T, dx, dy, 1.7, 1.8, 0.6, L.rp(U.TEAMG), 16, {"edge": false, "team": true})
		for k in 10:
			var an := TAU * k / 10.0
			M.dpx(gn, T, Vector3(dx + cos(an) * 0.93, dy + sin(an) * 0.93, 1.0), U.RIVET, Vector3(cos(an), sin(an), 0))
			M.dpx(gn, T, Vector3(dx + cos(an) * 0.7, dy + sin(an) * 0.7, 1.71), U.DARK, UP)
		M.dline(gn, T, Vector3(dx - 0.25, dy, 1.81), Vector3(dx + 0.25, dy, 1.81), U.TEAMG.darkened(0.35), UP)
	# feed chutes: one from each drum, round the canopy and down to the gun
	for s: float in [-1.0, 1.0]:
		var p0 := Vector3(0.35, 0.9, 1.35) if s > 0.0 else Vector3(-1.1, -1.05, 1.35)
		var path := [p0, Vector3(1.2, s * 1.0, 1.25), Vector3(2.3, s * 0.92, 1.0), Vector3(3.1, s * 0.84, 0.45), Vector3(3.6, s * 0.74, -0.3), Vector3(3.7, s * 0.62, -0.9)]
		for i in path.size() - 1:
			var pa: Vector3 = path[i]
			var pb: Vector3 = path[i + 1]
			L.beam(gn, T, pa, pb, 0.2, 0.11, L.rp(AMBER))
			for j in 3:
				var q := pa.lerp(pb, (j + 0.5) / 3.0)
				M.dline(gn, T, q + Vector3(0, -0.09, 0.07), q + Vector3(0, 0.09, 0.07), AMBER.darkened(0.45), UP)
	# chin gun: housing with pivot discs, ammunition box, six barrels round a core, clamp rings, muzzle shroud
	var gz := -1.2
	var hs := M.part(S, 0.8)
	L.bx(hs, T, 2.5, 4.3, -0.72, 0.72, gz - 0.5, gz + 0.45, L.rp(LG.lightened(0.12)), Vector3(0.1, 0.0, 0.0))
	L.bx(hs, T, 1.5, 2.5, -0.6, 0.6, gz - 0.35, gz + 0.35, L.rp(LG.darkened(0.12)))
	for s: float in [-1.0, 1.0]:
		var d: Array = []
		for k in 12:
			d.append(Vector3(3.3 + cos(TAU * k / 12.0) * 0.26, s * 0.73, gz + sin(TAU * k / 12.0) * 0.26))
		M.dpoly(hs, T, d, U.DARK, Vector3(0, s, 0))
		M.dpx(hs, T, Vector3(3.3, s * 0.74, gz), U.STEEL, Vector3(0, s, 0))
		U._rivets(hs, T, Vector3(2.65, s * 0.73, gz + 0.35), Vector3(4.15, s * 0.73, gz + 0.35), 6, Vector3(0, s, 0))
		U._rivets(hs, T, Vector3(2.65, s * 0.73, gz - 0.4), Vector3(4.15, s * 0.73, gz - 0.4), 6, Vector3(0, s, 0))
		M.dline(hs, T, Vector3(1.6, s * 0.61, gz), Vector3(2.4, s * 0.61, gz), LG.darkened(0.45), Vector3(0, s, 0))
	for i in 4:
		M.dline(hs, T, Vector3(2.7 + i * 0.1, -0.5, gz + 0.46), Vector3(2.9 + i * 0.1, -0.2, gz + 0.46), U.HAZ, UP)
	L.cylf(hs, T, 4.3, 4.75, 0.6, gz, L.rp(U.STEEL_D), 14, {"edge": false}, 0.52)
	L.cylf(hs, T, 4.75, 7.3, 0.2, gz, L.rp(Color8(40, 42, 44)), 8, {"edge": false}, 0.2)
	for k in 6:
		var an := TAU * k / 6.0 + 0.26
		L.cylf(hs, T, 4.75, 7.35, 0.12, gz + sin(an) * 0.36, L.rp(U.STEEL), 6, {"edge": false}, 0.12, cos(an) * 0.36)
	for x: float in [5.3, 6.2, 6.95]:
		L.cylf(hs, T, x, x + 0.14, 0.53, gz, L.rp(U.STEEL_D), 14, {"edge": false}, 0.53)
	L.cylf(hs, T, 7.35, 7.95, 0.58, gz, L.rp(Color8(54, 56, 58)), 14, {"edge": false}, 0.58)
	var mz: Array = []
	for k in 14:
		mz.append(Vector3(7.96, cos(TAU * k / 14.0) * 0.48, gz + sin(TAU * k / 14.0) * 0.48))
	M.dpoly(hs, T, mz, U.HOLE, FWD)
	for k in 6:
		var an := TAU * k / 6.0 + 0.26
		M.dpx(hs, T, Vector3(7.97, cos(an) * 0.32, gz + sin(an) * 0.32), U.STEEL_D, FWD)
	# drooped wings with team panel, tip pod, flap and lamps
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 0.1, 2.5, 1.2, -0.5, 1.5, 4.5, -0.3, -0.7, 0.2)
		W.wing(pt, T, Wn, LG)
		W.wteam(pt, T, Wn, 0.14, 0.86, 0.12, 0.66)
		W.wdetail(pt, T, Wn, s, LG)
		U10._fus(pt, T, [[0.3, 0.1], [0.0, 0.26], [-2.0, 0.26], [-2.3, 0.14]], -1.12, Color8(56, 58, 62), 10, s * 4.55)
		L.cylf(pt, T, -0.5, -0.4, 0.27, -1.12, L.rp(AMBER), 10, {"edge": false}, 0.27, s * 4.55)
		W.fin(pt, T, [Vector3(-2.7, s * 0.85, 0.65), Vector3(-4.2, s * 1.9, 2.9), Vector3(-5.2, s * 1.9, 2.9), Vector3(-4.9, s * 0.85, 0.5)], Vector3(0, s * 0.9, -0.42), 0.12, LG.darkened(0.25))
		var H := W.wq(s, -3.5, 1.4, 0.8, -4.4, 0.9, 2.7, 0.1, 0.0, 0.1)
		W.wing(pt, T, H, LG.darkened(0.12))
	L.rod(pt, T, Vector3(-3.0, 0.0, 0.85), Vector3(-3.2, 0.0, 2.0), 0.025, L.rp(U.DARK), 3)
	M.dpx(pt, T, Vector3(-2.6, 0.0, 0.9), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		W.engine(S, T, -4.2, -5.5, s * 0.55, 0.15, 0.42, Color8(60, 62, 66))


# ====================================================================== SPINDLE
## Chin-turret gunship, redesigned: slim chined fuselage with a tandem canopy, swept team-colour wings with sensor pods
## and missiles, side intakes, canted fins, and a low teardrop nose turret with a long fluted cannon.
static func spindle(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	body(pt, T, DG, [[6.6, 0.06, 0.04, -0.08, 0.0], [4.8, 0.48, 0.36, -0.42, 0.0], [2.4, 0.85, 0.68, -0.6, 0.05], [-0.5, 1.0, 0.75, -0.6, 0.1], [-3.4, 0.8, 0.6, -0.4, 0.1], [-5.0, 0.5, 0.4, -0.15, 0.1]])
	gcan(S, T, [[4.6, 0.18, 0.34, 0.4], [3.7, 0.46, 0.5, 0.98], [2.5, 0.5, 0.64, 1.2], [1.3, 0.46, 0.72, 1.12], [0.7, 0.3, 0.74, 0.9]], [Vector3(3.3, 0, 1.02), Vector3(2.0, 0, 1.2)])
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 1.0, 3.6, 0.95, -1.6, 1.4, 5.6, 0.1, 0.0, 0.2)
		W.wing(pt, T, Wn, DG)
		W.wteam(pt, T, Wn, 0.08, 0.6, 0.1, 0.68)
		tri(pt, T, Wn, [[0.66, 0.12], [0.94, 0.12], [0.94, 0.68], [0.66, 0.68]])
		for i in 4:
			W.wl(pt, T, Wn, 0.2 + i * 0.2, 0.1, 0.2 + i * 0.2, 0.68, DG)
		W.wdetail(pt, T, Wn, s, DG)
		# tip sensor pod with lens, missile on an under-wing pylon
		U10._fus(pt, T, [[-0.9, 0.08], [-1.3, 0.24], [-3.3, 0.24], [-3.7, 0.12]], 0.12, Color8(52, 54, 58), 10, s * 5.72)
		M.dpx(pt, T, Vector3(-0.88, s * 5.72, 0.12), ARC, FWD)
		L.cylf(pt, T, -2.5, -2.4, 0.25, 0.12, L.rp(AMBER), 10, {"edge": false}, 0.25, s * 5.72)
		var rk := M.part(S, 0.9)
		L.bx(rk, T, -1.4, -0.2, s * 3.2 - 0.05, s * 3.2 + 0.05, -0.3, 0.05, L.rp(U.DARK))
		W.missile(rk, T, -0.6, s * 3.2, -0.45, 2.8, 0.13)
		# side intake, cheek team flash, fin
		intake(pt, T, 0.2, 1.7, s, 0.8, 1.35, -0.2, 0.4, DG.lightened(0.06))
		M.dpoly(pt, T, [Vector3(4.2, s * 0.62, 0.0), Vector3(3.2, s * 0.76, 0.02), Vector3(3.0, s * 0.72, -0.3), Vector3(4.0, s * 0.58, -0.3)], U.TEAMG, Vector3(0, s, -0.2), true)
		W.fin(pt, T, [Vector3(-2.2, s * 0.75, 0.5), Vector3(-4.2, s * 1.9, 2.6), Vector3(-5.3, s * 1.9, 2.6), Vector3(-4.7, s * 0.75, 0.45)], Vector3(0, s * 0.88, -0.48), 0.12, DG.darkened(0.1))
		M.dline(pt, T, Vector3(4.6, s * 0.5, 0.0), Vector3(-3.4, s * 0.82, 0.1), DG.darkened(0.4), Vector3(0, s, 0.2))
		for i in 3:
			M.dpx(pt, T, Vector3(-0.4 - i * 0.3, s * 0.5, 0.77), AMBER, UP)
	louvres(pt, T, -1.4, 5, 0.3, 0.72)
	U6.hatchc(pt, T, Vector3(-0.2, 0.0, 0.72), 0.26, 0.2)
	L.bx(pt, T, -2.9, -2.4, -0.05, 0.05, 0.6, 1.05, L.rp(U.DARK))
	W.pitot(pt, T, 6.6, 0.6)
	# nose sensor ball, conformal ammunition fairing
	L.cylz(pt, T, 5.4, 0.0, -0.5, -0.25, 0.17, L.rp(U.WHITE.darkened(0.15)), 8, {"edge": false}, 0.2)
	M.dpx(pt, T, Vector3(5.58, 0.0, -0.4), U.GL_SKY, FWD)
	L.bx(pt, T, 1.2, 2.9, -0.42, 0.42, -0.82, -0.58, L.rp(TANB), Vector3(0.3, 0.3, 0.06))
	# teardrop turret: bearing ring, shallow bowl, slim cradle, long cannon with fluted sleeve and slotted brake
	var Tt := M.sub(T, Vector3(3.7, 0.0, -0.5), float(a.get("turret", 0.0)))
	var tu := M.part(S, 0.8)
	L.cylz(tu, Tt, 0.0, 0.0, -0.1, 0.0, 0.5, L.rp(U.STEEL_D), 14, {"edge": false})
	L.cylz(tu, Tt, 0.0, 0.0, -0.16, -0.1, 0.52, L.rp(AMBER), 14, {"edge": false})
	L.cylz(tu, Tt, 0.0, 0.0, -0.5, -0.16, 0.3, L.rp(Color8(58, 62, 68)), 14, {"edge": false}, 0.5)
	U10._fus(tu, Tt, [[1.5, 0.08], [1.0, 0.17], [-0.2, 0.19], [-0.7, 0.08]], -0.5, DG.lightened(0.18), 8)
	L.rod(tu, Tt, Vector3(1.4, 0.0, -0.5), Vector3(4.2, 0.0, -0.5), 0.045, L.rp(U.DARK), 6)
	L.cylf(tu, Tt, 1.45, 2.5, 0.09, -0.5, L.rp(U.STEEL_D), 8, {"edge": false}, 0.075)
	for i in 4:
		M.dline(tu, Tt, Vector3(1.6 + i * 0.22, -0.095, -0.5), Vector3(1.75 + i * 0.22, -0.095, -0.5), U.HOLE, Vector3(0, -1, 0))
		M.dline(tu, Tt, Vector3(1.6 + i * 0.22, 0.095, -0.5), Vector3(1.75 + i * 0.22, 0.095, -0.5), U.HOLE, Vector3(0, 1, 0))
	L.cylf(tu, Tt, 4.1, 4.5, 0.075, -0.5, L.rp(U.STEEL), 8, {"edge": false}, 0.075)
	M.dpx(tu, Tt, Vector3(4.25, -0.08, -0.5), U.HOLE, Vector3(0, -1, 0))
	M.dpx(tu, Tt, Vector3(4.25, 0.08, -0.5), U.HOLE, Vector3(0, 1, 0))
	M.dpx(tu, Tt, Vector3(0.3, -0.4, -0.3), Color8(120, 220, 200), Vector3(0.5, -1, 0))
	for s: float in [-1.0, 1.0]:
		W.engine(S, T, -4.2, -5.2, s * 0.5, 0.12, 0.36, MG)


# ====================================================================== STONEFALL
## Heavy bomber-gunship: faceted light body over a tan bomb bay, rocket pods and missiles under stub wings, chin gun,
## ribbed dorsal spine with a team strip, single fin, twin engines.
static func stonefall(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	body(pt, T, LG, [[5.0, 0.4, 0.25, -0.5, -0.05], [3.4, 0.9, 0.7, -0.7, 0.0], [1.0, 1.3, 1.0, -0.7, 0.1], [-2.5, 1.2, 0.9, -0.6, 0.1], [-4.6, 0.7, 0.55, -0.2, 0.1]])
	gcan(S, T, [[4.6, 0.2, 0.3, 0.36], [3.8, 0.52, 0.5, 1.0], [2.8, 0.58, 0.74, 1.35], [2.0, 0.5, 0.86, 1.25]], [Vector3(3.2, 0, 1.1)])
	# bomb bay: tan box with ribs, door seam, shackle row, hazard edge
	var by := M.part(S, 0.8)
	L.bx(by, T, -2.4, 2.4, -1.05, 1.05, -1.7, -0.68, L.rp(TANB), Vector3(0.2, 0.2, 0.0))
	for s: float in [-1.0, 1.0]:
		for i in 7:
			M.dline(by, T, Vector3(-1.9 + i * 0.62, s * 1.06, -0.75), Vector3(-1.9 + i * 0.62, s * 1.06, -1.65), TANB.darkened(0.35), Vector3(0, s, 0))
		M.dline(by, T, Vector3(-2.1, s * 1.06, -1.2), Vector3(2.1, s * 1.06, -1.2), TANB.darkened(0.45), Vector3(0, s, 0))
		for i in 6:
			M.dpx(by, T, Vector3(-1.6 + i * 0.62, s * 1.07, -0.95), U.HOLE, Vector3(0, s, 0))
	for i in 5:
		M.dline(by, T, Vector3(2.41, -0.9 + i * 0.4, -1.6), Vector3(2.41, -0.7 + i * 0.4, -1.3), U.HAZ, FWD)
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 1.2, 4.0, 1.2, 0.2, 2.8, 4.7, 0.2, 0.0, 0.22)
		W.wing(pt, T, Wn, LG)
		W.wteam(pt, T, Wn, 0.12, 0.88, 0.14, 0.66)
		W.wdetail(pt, T, Wn, s, LG)
		for i in 4:
			M.dpx(pt, T, W.wp(Wn, 0.2 + i * 0.06, 0.07, 0.03), AMBER, UP)
		var rk := M.part(S, 0.9)
		L.bx(rk, T, -1.4, 0.4, s * 2.9 - 0.07, s * 2.9 + 0.07, -0.25, 0.15, L.rp(U.DARK))
		rocket_pod(rk, T, -0.2, s * 2.9, -0.75, 2.6, 0.5, LG.darkened(0.2))
		L.bx(rk, T, -1.2, 0.0, s * 4.0 - 0.05, s * 4.0 + 0.05, -0.2, 0.15, L.rp(U.DARK))
		W.missile(rk, T, -0.5, s * 4.0, -0.36, 2.8, 0.13, U.RED)
		L.rod(pt, T, Vector3(0.0, s * 4.75, 0.2), Vector3(-2.4, s * 4.75, 0.2), 0.06, L.rp(U.DARK), 4)
		W.missile(pt, T, -0.9, s * 4.95, 0.2, 2.8, 0.13, U.RED)
		var H := W.wq(s, -3.2, 1.5, 0.8, -4.2, 0.9, 2.8, 0.2, 0.0, 0.1)
		W.wing(pt, T, H, LG.darkened(0.2))
		intake(pt, T, -0.4, 1.2, s, 1.1, 1.6, 0.15, 0.75, LG.darkened(0.08))
		M.dline(pt, T, Vector3(3.4, s * 0.9, 0.0), Vector3(-4.4, s * 0.72, 0.1), LG.darkened(0.4), Vector3(0, s, 0.2))
		U._rivets(pt, T, Vector3(0.8, s * 1.3, -0.3), Vector3(-2.3, s * 1.2, -0.3), 8, Vector3(0, s, 0))
	# dorsal spine with ribs and team strip
	L.bx(pt, T, -3.4, 1.4, -0.36, 0.36, 0.9, 1.28, L.rp(LG.darkened(0.12)), Vector3(0.5, 0.4, 0.06))
	M.dpoly(pt, T, [Vector3(0.8, -0.16, 1.29), Vector3(-2.9, -0.16, 1.29), Vector3(-2.9, 0.16, 1.29), Vector3(0.8, 0.16, 1.29)], U.TEAMG, UP, true)
	for i in 8:
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(0.6 - i * 0.48, s * 0.37, 0.95), Vector3(0.6 - i * 0.48, s * 0.32, 1.26), U.HOLE, Vector3(0, s, 0.2))
	W.fin(pt, T, [Vector3(-2.6, 0, 1.0), Vector3(-4.0, 0, 3.3), Vector3(-5.0, 0, 3.3), Vector3(-4.7, 0, 0.6)], Vector3(0, 1, 0), 0.16, LG.darkened(0.2))
	# chin gun turret
	var tu := M.part(S, 0.8)
	L.cylz(tu, T, 4.0, 0.0, -0.95, -0.55, 0.36, L.rp(U.STEEL_D), 10, {"edge": false}, 0.42)
	L.bx(tu, T, 4.1, 4.8, -0.14, 0.14, -0.95, -0.7, L.rp(LG.lightened(0.1)))
	L.rod(tu, T, Vector3(4.8, 0.0, -0.82), Vector3(6.0, 0.0, -0.82), 0.06, L.rp(U.DARK), 6)
	L.bx(tu, T, 5.9, 6.25, -0.13, 0.13, -0.95, -0.69, L.rp(MG.lightened(0.2)))
	for s: float in [-1.0, 1.0]:
		W.engine(S, T, -4.0, -5.4, s * 0.6, 0.2, 0.5, Color8(60, 62, 66))


# ====================================================================== HAMMERHEAD
## Stealth flying wing with a saw-tooth trailing edge, tip winglets, cheek sensor blocks, dorsal dome and long probe.
static func hammerhead(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[7.0, 0.05, 0.04], [4.6, 0.9, 0.4], [1.0, 1.7, 0.62], [-2.4, 1.6, 0.5], [-4.0, 1.0, 0.3]])
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 4.2, 7.4, 1.2, -3.4, 1.6, 7.2, 0.0, 0.0, 0.26)
		W.wing(pt, T, Wn, DG)
		# saw teeth along the trailing edge
		for i in 4:
			var u0 := 0.08 + i * 0.22
			var pa := W.wp(Wn, u0, 1.0, 0.0)
			var pb := W.wp(Wn, u0 + 0.22, 1.0, 0.0)
			var pc := (pa + pb) * 0.5 + Vector3(-1.1, 0, 0)
			M.prism(pt, T, [pa + Vector3(0.2, 0, 0.05), pb + Vector3(0.2, 0, 0.05), pc + Vector3(0, 0, 0.05)], Vector3(0, 0, -0.1), L.rp(DG.darkened(0.12)))
		tri(pt, T, Wn, [[0.1, 0.3], [0.36, 0.34], [0.36, 0.56], [0.1, 0.52]])
		tri(pt, T, Wn, [[0.48, 0.5], [0.78, 0.56], [0.78, 0.8], [0.48, 0.76]])
		tri(pt, T, Wn, [[0.06, 0.66], [0.3, 0.7], [0.3, 0.8], [0.06, 0.78]])
		W.wl(pt, T, Wn, 0.03, 0.18, 0.97, 0.3, DG.darkened(0.4))
		W.wl(pt, T, Wn, 0.03, 0.86, 0.97, 0.9, U.DARK)
		for u: float in [0.3, 0.6]:
			W.wl(pt, T, Wn, u, 0.86, u, 1.0, U.DARK)
			W.wl(pt, T, Wn, u, 0.1, u, 0.86, DG.darkened(0.35))
		for i in 5:
			M.dpx(pt, T, W.wp(Wn, 0.5 + i * 0.07, 0.12, 0.03), AMBER, UP)
		# winglet
		W.fin(pt, T, [Vector3(-3.5, s * 7.2, 0.0), Vector3(-4.6, s * 7.6, 1.5), Vector3(-5.3, s * 7.6, 1.5), Vector3(-5.0, s * 7.2, 0.0)], Vector3(0, s * 0.97, -0.25), 0.1, DG.darkened(0.15), false)
		M.dpx(pt, T, Vector3(-3.6, s * 7.25, 0.05), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		# cheek sensor block with apertures
		L.bx(pt, T, 2.6, 4.2, minf(s * 1.3, s * 2.1), maxf(s * 1.3, s * 2.1), 0.05, 0.5, L.rp(DG.lightened(0.12)), Vector3(0.3, 0.1, 0.05))
		for i in 4:
			M.dline(pt, T, Vector3(4.0 - i * 0.2, s * 1.4, 0.51), Vector3(4.0 - i * 0.2, s * 2.0, 0.51), U.HOLE, UP)
		M.dline(pt, T, Vector3(4.4, s * 0.7, 0.3), Vector3(-3.8, s * 1.1, 0.26), DG.darkened(0.4), Vector3(0, s, 0.3))
	# flush cockpit glass, dome, vents, hatch
	W.canopy(S, T, 3.2, 5.4, 0.55, 0.3, 0.36)
	L.cylz(pt, T, 0.6, 0.0, 0.6, 0.86, 0.46, L.rp(Color8(50, 54, 58)), 12, {"edge": false}, 0.4)
	M.dpx(pt, T, Vector3(0.6, 0.0, 0.87), ARC, UP)
	louvres(pt, T, -0.6, 6, 0.6, 0.56, 0.0, 0.22)
	M.dpoly(pt, T, [Vector3(2.4, -0.5, 0.6), Vector3(1.5, -0.5, 0.62), Vector3(1.5, 0.5, 0.62), Vector3(2.4, 0.5, 0.6)], U.TEAMG, UP, true)
	U6.hatchc(pt, T, Vector3(-2.4, 0.0, 0.48), 0.26, 0.2)
	W.pitot(pt, T, 7.0, 1.2)
	# flat exhaust trough with lit nozzle
	L.bx(pt, T, -4.6, -3.6, -0.8, 0.8, 0.0, 0.34, L.rp(DG.darkened(0.2)), Vector3(0.0, 0.2, 0.05))
	W.engine(S, T, -4.2, -4.9, 0.0, 0.12, 0.34, MG)


# ====================================================================== NIGHTJAR
## Night decoy-layer: small dark jet between two long wing pods, each with three amber dispenser cells; twin fins and a
## sensor ball under the nose.
static func nightjar(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, DG, [[5.4, 0.05, 0.04], [3.5, 0.5, 0.34], [0.8, 0.82, 0.5], [-2.6, 0.76, 0.45], [-4.0, 0.46, 0.3]])
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 1.8, 3.8, 0.7, 0.8, 3.0, 3.3, 0.0, 0.0, 0.18)
		W.wing(pt, T, Wn, DG)
		W.wteam(pt, T, Wn, 0.08, 0.92, 0.12, 0.7)
		for i in 5:
			W.wl(pt, T, Wn, 0.06, 0.2 + i * 0.1, 0.94, 0.2 + i * 0.1, U.TEAMG.darkened(0.4))
		W.wl(pt, T, Wn, 0.06, 0.76, 0.94, 0.76, U.DARK)
		# pod: nose cap, three amber cells in dark frames, team band, tail cone, seam
		var py := s * 3.9
		var pd := M.part(S, 1.2)
		U10._fus(pd, T, [[3.6, 0.1], [3.0, 0.5], [2.4, 0.64], [-2.6, 0.64], [-3.3, 0.4]], 0.0, DG.lightened(0.08), 12, py)
		for i in 3:
			var cx := 1.5 - i * 1.15
			L.bx(pd, T, cx - 0.5, cx + 0.5, py - 0.44, py + 0.44, 0.5, 0.66, L.rp(U.DARK))
			L.bx(pd, T, cx - 0.4, cx + 0.4, py - 0.34, py + 0.34, 0.66, 0.78, L.rp(AMBER), Vector3(0.06, 0.06, 0.06))
			M.dline(pd, T, Vector3(cx, py - 0.3, 0.79), Vector3(cx, py + 0.3, 0.79), AMBER.darkened(0.4), UP)
		L.cylf(pd, T, -2.5, -1.9, 0.655, 0.0, L.rp(U.TEAMG), 12, {"edge": false, "team": true}, 0.655, py)
		L.cylf(pd, T, 2.3, 2.4, 0.66, 0.0, L.rp(U.STEEL_D), 12, {"edge": false}, 0.66, py)
		L.cylf(pd, T, -3.6, -3.3, 0.26, 0.0, L.rp(U.DARK), 8, {"edge": false}, 0.38, py)
		M.dline(pd, T, Vector3(2.3, py + s * 0.65, 0.0), Vector3(-2.5, py + s * 0.65, 0.0), DG.darkened(0.45), Vector3(0, s, 0))
		M.dpx(pd, T, Vector3(3.0, py + s * 0.5, 0.0), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		W.fin(pt, T, [Vector3(-1.8, s * 0.65, 0.4), Vector3(-3.6, s * 1.7, 2.3), Vector3(-4.6, s * 1.7, 2.3), Vector3(-4.0, s * 0.65, 0.36)], Vector3(0, s * 0.87, -0.5), 0.1, DG.darkened(0.12))
		M.dline(pt, T, Vector3(3.5, s * 0.36, 0.3), Vector3(-3.6, s * 0.5, 0.32), DG.darkened(0.4), Vector3(0, s, 0.3))
	W.canopy(S, T, 1.8, 3.9, 0.42, 0.3, 0.48)
	louvres(pt, T, 0.8, 4, 0.26, 0.51)
	U6.hatchc(pt, T, Vector3(-1.2, 0.0, 0.46), 0.22, 0.18)
	L.cylz(pt, T, 3.3, 0.0, -0.62, -0.2, 0.26, L.rp(Color8(46, 48, 52)), 10, {"edge": false}, 0.3)
	M.dpx(pt, T, Vector3(3.57, 0.0, -0.45), ARC, FWD)
	W.pitot(pt, T, 5.4, 0.5)
	W.engine(S, T, -3.6, -4.5, 0.0, 0.02, 0.4, MG)


# ====================================================================== CANOPY
## Shield-projector platform: broad flat plate with upright emitter vanes at the corners wired together by amber
## cables, a central octagonal projector turret, a rear radiator block with stacks, and team panels.
static func canopy_ship(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var LP := Color8(140, 146, 146)
	var V := [Vector3(8.0, 0, 0), Vector3(3.0, 5.6, 0), Vector3(-2.8, 6.6, 0), Vector3(-6.2, 3.4, 0), Vector3(-6.2, -3.4, 0), Vector3(-2.8, -6.6, 0), Vector3(3.0, -5.6, 0)]
	var top: Array = []
	for v: Vector3 in V:
		top.append(v + Vector3(0, 0, 0.3))
	M.prism(pt, T, top, Vector3(0, 0, -0.6), L.rp(LP))
	# raised inner deck
	var inn: Array = []
	for v: Vector3 in V:
		inn.append(v * 0.62 + Vector3(-0.3, 0, 0.5))
	M.prism(pt, T, inn, Vector3(0, 0, -0.2), L.rp(LP.lightened(0.08)))
	var z := 0.31
	for i in V.size():
		var va: Vector3 = V[i]
		var vb: Vector3 = V[(i + 1) % V.size()]
		M.dline(pt, T, va * 0.62 + Vector3(-0.3, 0, z), va * 0.97 + Vector3(0, 0, z), LP.darkened(0.4), UP)        # radial seams
		M.dline(pt, T, va * 0.92 + Vector3(0, 0, z), vb * 0.92 + Vector3(0, 0, z), LP.darkened(0.3), UP)           # rim seam
		for k in 5:
			M.dpx(pt, T, va.lerp(vb, (k + 0.5) / 5.0) * 0.97 + Vector3(0, 0, z), U.RIVET, UP)
	# team panels on the outer ring
	for e: Array in [[1, 2], [5, 6], [2, 3], [4, 5]]:
		var va: Vector3 = V[int(e[0])]
		var vb: Vector3 = V[int(e[1])]
		var pa := va.lerp(vb, 0.25)
		var pb := va.lerp(vb, 0.75)
		M.dpoly(pt, T, [pa * 0.86 + Vector3(0, 0, z), pb * 0.86 + Vector3(0, 0, z), pb * 0.68 + Vector3(0, 0, z), pa * 0.68 + Vector3(0, 0, z)], U.TEAMG, UP, true)
	for sd: float in [-1.0, 1.0]:      # hazard chevrons on the nose plate
		for k in 4:
			M.dline(pt, T, Vector3(6.6 - k * 0.5, sd * (0.3 + k * 0.5), z), Vector3(6.3 - k * 0.5, sd * (0.3 + k * 0.5), z), U.HAZ, UP)
	# emitter vanes on corner blocks, amber cables round the rim and in to the turret
	var vn := M.part(S, 1.6)
	var feet: Array = []
	for i in V.size():
		var c: Vector3 = (V[i] as Vector3) * 0.9
		var d := Vector3(c.x, c.y, 0).normalized()
		var t := Vector3(-d.y, d.x, 0)
		L.bx(vn, T, c.x - 0.4, c.x + 0.4, c.y - 0.4, c.y + 0.4, 0.3, 0.75, L.rp(LP.darkened(0.2)), Vector3(0.08, 0.08, 0.08))
		W.fin(vn, T, [c - d * 1.5 + Vector3(0, 0, 0.75), c - d * 0.2 + Vector3(0, 0, 2.9), c + d * 0.15 + Vector3(0, 0, 2.9), c + d * 0.35 + Vector3(0, 0, 0.75)], t, 0.1, LP.lightened(0.12), false)
		M.dline(vn, T, c - d * 0.9 + Vector3(0, 0, 1.3) + t * 0.07, c + d * 0.2 + Vector3(0, 0, 1.3) + t * 0.07, ARC.darkened(0.2), t)
		M.dline(vn, T, c - d * 0.9 + Vector3(0, 0, 1.3) - t * 0.07, c + d * 0.2 + Vector3(0, 0, 1.3) - t * 0.07, ARC.darkened(0.2), -t)
		M.dpx(vn, T, c + Vector3(0, 0, 2.95), ARC, UP)
		feet.append(c + Vector3(0, 0, 0.78))
	for i in feet.size():
		U6.cable(vn, T, feet[i], feet[(i + 1) % feet.size()], 0.38, AMBER, 8)
		U6.cable(vn, T, feet[i], Vector3(-0.3, 0, 1.1), 0.5, AMBER.darkened(0.2), 8)
	# central projector turret: two octagonal tiers, emitter head with lens, ring lights
	var tu := M.part(S, 1.8)
	L.cylz(tu, T, -0.3, 0.0, 0.5, 0.95, 1.9, L.rp(LP.darkened(0.12)), 8, {"edge": false}, 1.6)
	L.cylz(tu, T, -0.3, 0.0, 0.95, 1.45, 1.15, L.rp(MG), 8, {"edge": false}, 1.0)
	L.cylz(tu, T, -0.3, 0.0, 1.45, 1.55, 1.05, L.rp(U.STEEL_D), 8, {"edge": false})
	L.bx(tu, T, -0.9, 0.3, -0.45, 0.45, 1.55, 2.3, L.rp(MG.lightened(0.15)), Vector3(0.1, 0.25, 0.05))
	M.dpoly(tu, T, [Vector3(0.31, -0.3, 1.7), Vector3(0.31, 0.3, 1.7), Vector3(0.31, 0.26, 2.2), Vector3(0.31, -0.26, 2.2)], ARC, FWD)
	M.dline(tu, T, Vector3(0.32, 0.0, 1.7), Vector3(0.32, 0.0, 2.2), Color8(230, 250, 255), FWD)
	for k in 8:
		var an := TAU * k / 8.0
		M.dpx(tu, T, Vector3(-0.3 + cos(an) * 1.75, sin(an) * 1.75, 0.8), ARC, Vector3(cos(an), sin(an), 0.4))
		M.dpx(tu, T, Vector3(-0.3 + cos(an) * 1.1, sin(an) * 1.1, 1.3), U.DARK, Vector3(cos(an), sin(an), 0.2))
	# radiator block with fin rows, team top, two stacks
	var rd := M.part(S, 1.5)
	L.bx(rd, T, -5.6, -3.0, -1.7, 1.7, 0.3, 1.15, L.rp(MG), Vector3(0.1, 0.1, 0.05))
	M.dpoly(rd, T, [Vector3(-3.4, -1.1, 1.16), Vector3(-5.2, -1.1, 1.16), Vector3(-5.2, 1.1, 1.16), Vector3(-3.4, 1.1, 1.16)], U.TEAMG, UP, true)
	for i in 9:
		for sd: float in [-1.0, 1.0]:
			M.dline(rd, T, Vector3(-3.3 - i * 0.26, sd * 1.71, 0.4), Vector3(-3.3 - i * 0.26, sd * 1.71, 1.1), U.HOLE, Vector3(0, sd, 0))
	for sd: float in [-1.0, 1.0]:
		L.cylz(rd, T, -4.3, sd * 0.6, 1.15, 2.0, 0.3, L.rp(Color8(46, 48, 52)), 10, {"edge": false})
		L.cylz(rd, T, -4.3, sd * 0.6, 2.0, 2.08, 0.34, L.rp(U.STEEL_D), 10, {"edge": false})
	# power nodes on the deck, underside lift nozzle, two small drive nozzles
	for e: Vector3 in [Vector3(1.6, 3.2, 0.5), Vector3(2.2, -2.4, 0.5), Vector3(4.6, 0.0, 0.3)]:
		L.cylz(pt, T, e.x, e.y, e.z, e.z + 0.3, 0.32, L.rp(Color8(40, 42, 46)), 10, {"edge": false})
		M.dpx(pt, T, e + Vector3(0, 0, 0.31), AMBER, UP)
	L.cylz(pt, T, 1.0, 0.0, -0.8, -0.3, 0.3, L.rp(U.WHITE.darkened(0.1)), 10, {"edge": false}, 0.5)
	for sd: float in [-1.0, 1.0]:
		W.engine(S, T, -6.0, -6.6, sd * 2.2, 0.0, 0.3, MG)


# ====================================================================== LODESTAR
## Guidance aircraft: long dark fuselage with a radome nose, team-colour roof cells, banded antenna booms out to the
## sides at the tail, sensor windows, a beacon pod below and a cruciform tail round the engine.
static func lodestar(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	body(pt, T, DG, [[6.2, 0.62, 0.45, -0.5, 0.0], [3.0, 1.1, 0.85, -0.7, 0.05], [-3.5, 1.15, 0.9, -0.7, 0.1], [-7.2, 0.7, 0.55, -0.3, 0.1]])
	# radome with seam rings and lightning strips
	U10._fus(pt, T, [[9.4, 0.04], [8.4, 0.3], [7.2, 0.5], [6.2, 0.6]], -0.02, RADOME, 12)
	for x: float in [7.2, 6.25]:
		L.cylf(pt, T, x, x + 0.07, 0.01, -0.02, L.rp(RADOME.darkened(0.4)), 12, {"edge": false}, 0.01)
	for k in 6:
		var an := TAU * k / 6.0 + 0.3
		M.dline(pt, T, Vector3(9.2, cos(an) * 0.08, -0.02 + sin(an) * 0.08), Vector3(6.3, cos(an) * 0.6, -0.02 + sin(an) * 0.6), RADOME.darkened(0.3), Vector3(0, cos(an), sin(an)))
	W.pitot(pt, T, 9.4, 0.5)
	gcan(S, T, [[6.0, 0.3, 0.44, 0.5], [5.2, 0.52, 0.56, 0.98], [4.2, 0.56, 0.7, 1.15], [3.5, 0.5, 0.8, 1.05]], [Vector3(4.7, 0.2, 1.0), Vector3(4.7, -0.2, 1.0)])
	# roof cells, amber bars, hatches
	for i in 4:
		var x0 := 2.4 - i * 1.25
		M.dpoly(pt, T, [Vector3(x0, -0.5, 0.9), Vector3(x0 - 1.0, -0.5, 0.92), Vector3(x0 - 1.0, 0.5, 0.92), Vector3(x0, 0.5, 0.9)], U.TEAMG, UP, true)
		M.dline(pt, T, Vector3(x0 - 0.5, -0.5, 0.93), Vector3(x0 - 0.5, 0.5, 0.93), U.TEAMG.darkened(0.4), UP)
	for i in 3:
		M.dline(pt, T, Vector3(-3.0 - i * 0.3, -0.3, 0.9), Vector3(-3.0 - i * 0.3, 0.3, 0.9), AMBER, UP)
	U6.hatchc(pt, T, Vector3(-4.6, 0.0, 0.82), 0.26, 0.2)
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 2.6, 6.6, 1.15, -3.2, 2.0, 6.6, 0.0, 0.0, 0.26)
		W.wing(pt, T, Wn, DG)
		tri(pt, T, Wn, [[0.1, 0.25], [0.6, 0.3], [0.6, 0.66], [0.1, 0.62]])
		tri(pt, T, Wn, [[0.7, 0.2], [0.94, 0.22], [0.94, 0.66], [0.7, 0.66]])
		W.wdetail(pt, T, Wn, s, DG)
		grid(pt, T, Wn, DG)
		# cheek team panel, sensor window row, door
		M.dpoly(pt, T, [Vector3(5.6, s * 0.78, -0.02), Vector3(3.6, s * 1.06, 0.02), Vector3(3.6, s * 0.95, -0.5), Vector3(5.6, s * 0.68, -0.42)], U.TEAMG, Vector3(0, s, -0.2), true)
		for i in 7:
			M.dpoly(pt, T, [Vector3(2.8 - i * 0.6, s * 1.02, 0.5), Vector3(2.45 - i * 0.6, s * 1.02, 0.5), Vector3(2.45 - i * 0.6, s * 1.09, 0.28), Vector3(2.8 - i * 0.6, s * 1.09, 0.28)], U.GL_DEEP if i % 3 != 1 else AMBER.darkened(0.2), Vector3(0, s, 0.4))
		U._rect(pt, T, [Vector3(-2.2, s * 1.14, 0.05), Vector3(-3.1, s * 1.15, 0.05), Vector3(-3.1, s * 1.05, -0.55), Vector3(-2.2, s * 1.04, -0.55)], DG.darkened(0.45), Vector3(0, s, -0.2))
		M.dline(pt, T, Vector3(6.0, s * 0.64, 0.0), Vector3(-7.0, s * 0.72, 0.1), DG.darkened(0.4), Vector3(0, s, 0.2))
		# banded antenna booms
		for e: Array in [[-4.6, 4.6, 0.5], [-5.6, 3.8, 0.9]]:
			var pa := Vector3(float(e[0]), s * 0.9, 0.3)
			var pb := Vector3(float(e[0]) - 0.6, s * float(e[1]), 0.3 + float(e[2]))
			L.rod(pt, T, pa, pb, 0.07, L.rp(Color8(44, 46, 50)), 5)
			for k in 5:
				L.rod(pt, T, pa.lerp(pb, 0.25 + k * 0.16), pa.lerp(pb, 0.3 + k * 0.16), 0.09, L.rp(AMBER), 5)
			M.dpx(pt, T, pb, U.RED, Vector3(0, s, 0))
		# cruciform tail
		for zs: float in [1.0, -1.0]:
			W.fin(pt, T, [Vector3(-5.4, s * 0.6, zs * 0.3), Vector3(-7.4, s * 2.3, zs * 1.9), Vector3(-8.3, s * 2.3, zs * 1.9), Vector3(-7.4, s * 0.5, zs * 0.25)], Vector3(0, s * 0.7, -zs * 0.7), 0.1, DG.darkened(0.2), zs > 0.0)
	# beacon pod on a belly pylon
	var bp := M.part(S, 0.8)
	L.bx(bp, T, -0.6, 0.8, -0.08, 0.08, -1.1, -0.7, L.rp(U.DARK))
	U10._fus(bp, T, [[2.6, 0.08], [2.0, 0.3], [-1.6, 0.3], [-2.2, 0.16]], -1.4, U.WHITE.darkened(0.08), 10)
	L.cylf(bp, T, 2.0, 2.6, 0.305, -1.4, L.rp(Color8(118, 124, 84)), 10, {"edge": false}, 0.08)
	L.cylf(bp, T, 0.0, 0.5, 0.31, -1.4, L.rp(U.TEAMG), 10, {"edge": false, "team": true}, 0.31)
	L.rod(pt, T, Vector3(-1.0, 0.0, 0.9), Vector3(-1.2, 0.0, 2.0), 0.03, L.rp(U.DARK), 3)
	W.engine(S, T, -7.0, -8.2, 0.0, 0.1, 0.6, Color8(58, 60, 64))


# ====================================================================== STORMWING
## Light delta fighter: pure delta wing with team triangles and elevons, side intakes, single fin, tip missiles.
static func stormwing(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._jet_body(pt, T, LW, [[7.0, 0.04, 0.04], [4.6, 0.5, 0.36], [1.0, 0.85, 0.54], [-3.6, 0.8, 0.48], [-5.4, 0.5, 0.32]])
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 3.2, 8.0, 0.7, -4.0, 0.9, 5.3, 0.0, 0.0, 0.22)
		W.wing(pt, T, Wn, LW.darkened(0.12))
		tri(pt, T, Wn, [[0.1, 0.36], [0.72, 0.62], [0.72, 0.76], [0.1, 0.76]])
		grid(pt, T, Wn, LW)
		W.wl(pt, T, Wn, 0.06, 0.82, 0.96, 0.82, U.DARK)
		for u: float in [0.06, 0.5]:
			W.wl(pt, T, Wn, u, 0.82, u, 1.0, U.DARK)
		for i in 6:
			M.dpx(pt, T, W.wp(Wn, 0.12 + i * 0.14, 0.9, 0.03), U.RIVET, UP)
			M.dpx(pt, T, W.wp(Wn, 0.12 + i * 0.14, 0.1, 0.03), U.RIVET, UP)
		L.rod(pt, T, Vector3(-3.6, s * 5.35, 0.0), Vector3(-5.2, s * 5.35, 0.0), 0.05, L.rp(U.DARK), 4)
		W.missile(pt, T, -4.2, s * 5.5, 0.0, 2.4, 0.11, U.RED)
		M.dpx(pt, T, Vector3(-3.9, s * 5.32, 0.06), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		intake(pt, T, 1.2, 2.8, s, 0.6, 1.1, -0.25, 0.3, LW.darkened(0.06))
		M.dline(pt, T, Vector3(4.6, s * 0.3, 0.37), Vector3(-5.2, s * 0.4, 0.34), LW.darkened(0.4), UP)
		for i in 7:
			M.dline(pt, T, Vector3(4.0 - i * 1.3, s * 0.3, 0.4), Vector3(4.0 - i * 1.3, s * 0.75, 0.2), LW.darkened(0.3), Vector3(0, s, 1))
	for i in 7:
		M.dline(pt, T, Vector3(4.0 - i * 1.3, -0.3, 0.52), Vector3(4.0 - i * 1.3, 0.3, 0.52), LW.darkened(0.3), UP)
	W.fin(pt, T, [Vector3(-1.8, 0, 0.5), Vector3(-4.6, 0, 3.0), Vector3(-5.5, 0, 3.0), Vector3(-5.2, 0, 0.4)], Vector3(0, 1, 0), 0.14, LW)
	L.rod(pt, T, Vector3(-4.7, 0, 3.0), Vector3(-4.6, 0, 3.5), 0.03, L.rp(U.DARK), 3)
	W.canopy(S, T, 2.6, 5.0, 0.44, 0.32, 0.52)
	U6.hatchc(pt, T, Vector3(0.4, 0.0, 0.5), 0.24, 0.2)
	louvres(pt, T, -1.6, 4, 0.26, 0.5)
	W.pitot(pt, T, 7.0, 0.7)
	W.engine(S, T, -4.8, -6.0, 0.0, 0.02, 0.48, Color8(70, 72, 76))


# ====================================================================== FALCON
## Air-superiority fighter: cropped delta with tailplanes, tall single fin, big framed canopy, side intakes, missiles
## under the wings, twin engines.
static func falcon(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	body(pt, T, LW, [[8.4, 0.04, 0.03, -0.05, 0.0], [5.8, 0.52, 0.36, -0.38, 0.0], [2.0, 0.95, 0.62, -0.5, 0.05], [-3.8, 1.05, 0.6, -0.45, 0.08], [-6.4, 0.9, 0.42, -0.3, 0.08]])
	for s: float in [-1.0, 1.0]:
		var Wn := W.wq(s, 2.4, 6.2, 0.95, -2.8, 1.5, 5.8, 0.0, 0.0, 0.24)
		W.wing(pt, T, Wn, LW.darkened(0.12))
		tri(pt, T, Wn, [[0.14, 0.3], [0.74, 0.5], [0.66, 0.72], [0.14, 0.72]])
		grid(pt, T, Wn, LW)
		W.wdetail(pt, T, Wn, s, LW)
		for i in 6:
			M.dpx(pt, T, W.wp(Wn, 0.12 + i * 0.14, 0.1, 0.03), U.RIVET, UP)
		var H := W.wq(s, -4.2, 2.4, 0.9, -5.8, 1.1, 3.4, 0.0, 0.0, 0.12)
		W.wing(pt, T, H, LW.darkened(0.16))
		W.wl(pt, T, H, 0.1, 0.5, 0.95, 0.5, LW.darkened(0.45))
		tri(pt, T, H, [[0.2, 0.2], [0.8, 0.3], [0.8, 0.7], [0.2, 0.7]])
		var rk := M.part(S, 0.9)
		for e: Array in [[2.6, -0.6, 3.0], [4.2, -1.6, 2.6]]:
			L.bx(rk, T, float(e[1]) - 0.8, float(e[1]) + 0.4, s * float(e[0]) - 0.05, s * float(e[0]) + 0.05, -0.3, 0.05, L.rp(U.DARK))
			W.missile(rk, T, float(e[1]), s * float(e[0]), -0.44, float(e[2]), 0.12, U.RED)
		L.rod(pt, T, Vector3(-2.7, s * 5.85, 0.0), Vector3(-4.4, s * 5.85, 0.0), 0.05, L.rp(U.DARK), 4)
		intake(pt, T, 1.0, 3.2, s, 0.75, 1.4, -0.35, 0.3, LW.darkened(0.06))
		M.dline(pt, T, Vector3(3.2, s * 1.08, 0.31), Vector3(1.0, s * 1.08, 0.31), LW.darkened(0.4), UP)
		M.dline(pt, T, Vector3(5.8, s * 0.32, 0.37), Vector3(-6.2, s * 0.56, 0.43), LW.darkened(0.4), UP)
		for i in 8:
			M.dline(pt, T, Vector3(4.6 - i * 1.3, s * 0.4, 0.5), Vector3(4.6 - i * 1.3, s * 0.9, 0.1), LW.darkened(0.3), Vector3(0, s, 1))
		M.dpoly(pt, T, [Vector3(6.6, s * 0.36, 0.0), Vector3(5.9, s * 0.5, 0.0), Vector3(5.9, s * 0.42, -0.28), Vector3(6.6, s * 0.3, -0.22)], U.DARK, Vector3(0, s, -0.2))       # gun port
	for i in 8:
		M.dline(pt, T, Vector3(1.6 - i * 1.0, -0.4, 0.62), Vector3(1.6 - i * 1.0, 0.4, 0.62), LW.darkened(0.3), UP)
	W.fin(pt, T, [Vector3(-2.6, 0, 0.6), Vector3(-5.4, 0, 3.8), Vector3(-6.5, 0, 3.8), Vector3(-6.2, 0, 0.42)], Vector3(0, 1, 0), 0.16, LW)
	L.rod(pt, T, Vector3(-5.6, 0, 3.8), Vector3(-5.5, 0, 4.3), 0.03, L.rp(U.DARK), 3)
	M.dpx(pt, T, Vector3(-6.0, 0.0, 3.82), U.RED, UP)
	gcan(S, T, [[6.4, 0.16, 0.3, 0.36], [5.4, 0.44, 0.4, 0.92], [4.2, 0.5, 0.5, 1.14], [3.2, 0.46, 0.56, 1.0], [2.6, 0.3, 0.6, 0.74]], [Vector3(4.5, 0, 1.0)])
	U6.hatchc(pt, T, Vector3(0.6, 0.0, 0.6), 0.26, 0.2)
	louvres(pt, T, -1.2, 5, 0.3, 0.62)
	L.bx(pt, T, 1.6, 2.0, -0.04, 0.04, 0.62, 1.0, L.rp(U.DARK))
	W.pitot(pt, T, 8.4, 0.8)
	for s: float in [-1.0, 1.0]:
		W.engine(S, T, -5.8, -7.0, s * 0.5, 0.04, 0.42, Color8(70, 72, 76))
