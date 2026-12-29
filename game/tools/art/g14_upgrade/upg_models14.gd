## Art upgrade batch 12 (2026-12-11): Canopy (full redesign), Watch Rotor, Medevac Hook, QRF Insert VTOL,
## Tethered Recon Aerostat, Drone Ambulance, Purge Bot, Interceptor Drone, FPV Kamikaze.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const K = preload("upg_models2.gd")
const U3 = preload("upg_models3.gd")
const U6 = preload("upg_models6.gd")
const U7 = preload("upg_models7.gd")
const U10 = preload("upg_models10.gd")
const W = preload("upg_models12.gd")
const B = preload("upg_models13.gd")
const DR = preload("upg_drop14.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const LG := Color8(128, 134, 136)
const MG := Color8(100, 106, 110)
const DG := Color8(72, 78, 84)
const ARC := Color8(110, 220, 250)
const AMBER := Color8(226, 170, 70)
const COPPER := Color8(196, 128, 70)
const ENV := Color8(196, 198, 190)


# ---------------------------------------------------------------- shared helpers
## Helicopter nose glazing on a K.body section table: two windscreens with crew, centre pane, side and roof windows.
static func glass(pt: Dictionary, T: Dictionary, SC: Array, ref: Vector3) -> void:
	for d: Array in [[22.5, 67.5], [112.5, 157.5], [67.5, 112.5]]:
		var q := [K.sv(SC, 2, d[1]).lerp(K.sv(SC, 1, d[1]), 0.08), K.sv(SC, 2, d[0]).lerp(K.sv(SC, 1, d[0]), 0.08), K.sv(SC, 1, d[0]).lerp(K.sv(SC, 2, d[0]), 0.12),
			K.sv(SC, 1, d[1]).lerp(K.sv(SC, 2, d[1]), 0.12)]
		var n := U._pane(pt, T, q, ref, d[0] != 67.5)
		if d[0] != 67.5:
			U3._helmet(pt, T, q, n)
			var b: Vector3 = (q[3] as Vector3).lerp(q[2], 0.5) + n * 0.06
			M.dline(pt, T, b, b + ((q[0] as Vector3).lerp(q[1], 0.4) - b) * 0.6, U.FRAME, n)
	for d: Array in [[-22.5, 22.5], [157.5, 202.5]]:
		U._pane(pt, T, [K.sv(SC, 2, d[1]).lerp(K.sv(SC, 1, d[1]), 0.25), K.sv(SC, 2, d[0]).lerp(K.sv(SC, 1, d[0]), 0.25), K.sv(SC, 1, d[0]).lerp(K.sv(SC, 2, d[0]), 0.15),
			K.sv(SC, 1, d[1]).lerp(K.sv(SC, 2, d[1]), 0.15)], ref, false)
	for d: Array in [[22.5, 67.5], [112.5, 157.5]]:
		U._pane(pt, T, [K.sv(SC, 3, d[1]).lerp(K.sv(SC, 2, d[1]), 0.3), K.sv(SC, 3, d[0]).lerp(K.sv(SC, 2, d[0]), 0.3), K.sv(SC, 2, d[0]).lerp(K.sv(SC, 3, d[0]), 0.1),
			K.sv(SC, 2, d[1]).lerp(K.sv(SC, 3, d[1]), 0.1)], ref, false)


static func trotor(pt: Dictionary, T: Dictionary, c: Vector3, r: float, nb := 4) -> void:
	var td: Array = []
	for i in 16:
		td.append(c + Vector3(cos(TAU * i / 16.0) * r, 0, sin(TAU * i / 16.0) * r))
	P.disc(pt, T, td, K.ROT)
	for k in nb:
		var an := 0.3 + P.ph(nb) + TAU * k / nb
		P.bl(pt, T, c, c + Vector3(cos(an) * r * 0.96, 0, sin(an) * r * 0.96), K.BLUR)
	M.dpx(pt, T, c, U.STEEL)


static func gear(gr: Dictionary, T: Dictionary, top: Vector3, wc: Vector3, r: float, w := 0.14) -> void:
	L.rod(gr, T, top, wc, 0.06, L.rp(U.STEEL_D), 5)
	L.rod(gr, T, top + Vector3(0.5, 0, 0), wc + Vector3(0, 0, 0.1), 0.035, L.rp(U.STEEL), 4)
	L.cylr(gr, T, wc.x, wc.z, wc.y - w, wc.y + w, r, L.rp(U.RUBBER), 10, {"edge": false})
	L.cylr(gr, T, wc.x, wc.z, wc.y + w, wc.y + w + 0.03, r * 0.45, L.rp(U.STEEL), 6, {"edge": false})
	L.cylr(gr, T, wc.x, wc.z, wc.y - w - 0.03, wc.y - w, r * 0.45, L.rp(U.STEEL), 6, {"edge": false})


static func hub(rt: Dictionary, T: Dictionary, c: Vector3, r: float, nb: int, ph: float, disc := true) -> void:
	L.cylz(rt, T, c.x, c.y, c.z - 0.6, c.z, 0.14, L.rp(U.STEEL_D), 8, {"edge": false})
	L.cylz(rt, T, c.x, c.y, c.z - 0.45, c.z - 0.36, 0.34, L.rp(U.DARK), 10, {"edge": false})
	for k in nb:
		var an := ph + TAU * k / nb
		L.rod(rt, T, c + Vector3(cos(an) * 0.3, sin(an) * 0.3, -0.4), c + Vector3(cos(an) * 0.26, sin(an) * 0.26, -0.06), 0.03, L.rp(U.STEEL), 3)
	L.cylz(rt, T, c.x, c.y, c.z - 0.06, c.z + 0.08, 0.46, L.rp(U.STEEL_D), 10, {"edge": false})
	if disc:
		K.hdisc(rt, T, c + Vector3(0, 0, 0.03), r, nb, ph)
	L.cylz(rt, T, c.x, c.y, c.z + 0.08, c.z + 0.2, 0.28, L.rp(U.DARK), 8, {"edge": false}, 0.12)


static func tfin(tl: Dictionary, T: Dictionary, q: Array, rp: Array) -> void:
	var qq: Array = []
	for v: Vector3 in q:
		qq.append(v + Vector3(0, 0.1, 0))
	M.prism(tl, T, qq, Vector3(0, -0.2, 0), rp)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(0, s * 0.115, 0)
		var a0: Vector3 = (q[0] as Vector3).lerp(q[3], 0.3)
		var a1: Vector3 = (q[1] as Vector3).lerp(q[2], 0.25)
		var b0: Vector3 = (q[0] as Vector3).lerp(q[3], 0.75)
		var b1: Vector3 = (q[1] as Vector3).lerp(q[2], 0.75)
		M.dpoly(tl, T, [a0.lerp(a1, 0.25) + o, a0.lerp(a1, 0.92) + o, b0.lerp(b1, 0.92) + o, b0.lerp(b1, 0.25) + o], U.TEAMG, Vector3(0, s, 0), true)
		M.dline(tl, T, b0.lerp(b1, 0.05) + o, b0.lerp(b1, 0.98) + o, U.DARK, Vector3(0, s, 0))


static func engine_pod(en: Dictionary, T: Dictionary, x0: float, x1: float, y: float, z: float, r: float, s: float) -> void:
	L.cylf(en, T, x0, x1, r, z, L.rp(U.HULL), 10, {}, r, y)
	L.cylf(en, T, x1, x1 + 0.35, r, z, L.rp(U.HULL_D), 10, {}, r * 0.72, y)
	M.dpoly(en, T, [Vector3(x1 + 0.37, y - r * 0.5, z - r * 0.4), Vector3(x1 + 0.37, y + r * 0.5, z - r * 0.4), Vector3(x1 + 0.37, y + r * 0.5, z + r * 0.45), Vector3(x1 + 0.37, y - r * 0.5, z + r * 0.45)], U.HOLE, FWD)
	L.cylf(en, T, x0 - 0.6, x0, r * 0.66, z + 0.05, L.rp(U.DARK), 8, {}, r * 0.92, y)
	M.dline(en, T, Vector3(x0 - 0.5, y, z + r), Vector3(x0 - 1.5, y - s * 0.3, z - 0.1), U.STAIN, UP)
	for fx: float in [lerpf(x0, x1, 0.33), lerpf(x0, x1, 0.66)]:
		L.ring(en, T, fx, z, r, U.SEAM, 10, y)
	U._rivets(en, T, Vector3(x0 + 0.15, y, z + r + 0.01), Vector3(x1 - 0.15, y, z + r + 0.01), 8, UP)


# ====================================================================== CANOPY (redesign)
## Shield-projector aircraft, new design: a quad-fan carrier with a flat emitter array on a short pylon over the
## spine. Radiator block, twin fins and two engines aft.
static func canopy_ship(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	B.body(pt, T, LG, [[7.6, 0.3, 0.1, -0.35, -0.1], [5.6, 0.95, 0.6, -0.75, 0.0], [2.0, 1.4, 0.95, -0.85, 0.1], [-3.0, 1.4, 0.95, -0.85, 0.1], [-5.6, 1.0, 0.7, -0.5, 0.1], [-7.2, 0.6, 0.45, -0.2, 0.1]])
	B.gcan(S, T, [[7.0, 0.22, 0.22, 0.28], [6.1, 0.56, 0.44, 0.98], [5.0, 0.64, 0.66, 1.4], [4.0, 0.58, 0.84, 1.4], [3.4, 0.4, 0.9, 1.12]], [Vector3(5.6, 0.22, 1.12), Vector3(5.6, -0.22, 1.12), Vector3(4.5, 0, 1.38)])
	for s: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(5.6, s * 0.96, 0.0), Vector3(-5.6, s * 1.02, 0.1), LG.darkened(0.4), Vector3(0, s, 0.2))
		U._rivets(pt, T, Vector3(1.8, s * 1.42, -0.3), Vector3(-2.8, s * 1.42, -0.3), 12, Vector3(0, s, 0))
		M.dpoly(pt, T, [Vector3(4.6, s * 1.12, -0.05), Vector3(2.6, s * 1.36, 0.0), Vector3(2.6, s * 1.25, -0.5), Vector3(4.6, s * 1.02, -0.45)], U.TEAMG, Vector3(0, s, -0.2), true)
		U._rect(pt, T, [Vector3(1.6, s * 1.42, 0.0), Vector3(0.5, s * 1.42, 0.0), Vector3(0.5, s * 1.3, -0.65), Vector3(1.6, s * 1.3, -0.65)], LG.darkened(0.45), Vector3(0, s, -0.2))
		for i in 5:
			M.dpoly(pt, T, [Vector3(-0.2 - i * 0.55, s * 1.28, 0.55), Vector3(-0.5 - i * 0.55, s * 1.28, 0.55), Vector3(-0.5 - i * 0.55, s * 1.36, 0.3), Vector3(-0.2 - i * 0.55, s * 1.36, 0.3)], U.GL_DEEP, Vector3(0, s, 0.4))
		# fan arms and four ducted lift fans
		for e: Array in [[3.0, 4.6, 2.0], [-3.4, 4.6, 2.0]]:
			var fx := float(e[0])
			var fy := s * float(e[1])
			var fr := float(e[2])
			var fn := M.part(S, 1.1)
			L.beam(fn, T, Vector3(fx, s * 1.2, 0.0), Vector3(fx, fy - s * fr, 0.0), 0.9, 0.36, L.rp(LG.darkened(0.1)))
			M.dline(fn, T, Vector3(fx, s * 1.3, 0.19), Vector3(fx, fy - s * fr, 0.19), LG.darkened(0.45), UP)
			L.cylz(fn, T, fx, fy, -0.5, 0.45, fr, L.rp(LG.darkened(0.06)), 20, {"edge": false})
			L.cylz(fn, T, fx, fy, 0.45, 0.52, fr, L.rp(U.STEEL_D), 20, {"edge": false}, fr * 0.94)
			L.cylz(fn, T, fx, fy, -0.15, -0.05, fr * 1.015, L.rp(U.TEAMG), 20, {"edge": false, "team": true})
			L.cylz(fn, T, fx, fy, 0.2, 0.27, fr * 1.015, L.rp(AMBER), 20, {"edge": false})
			var d: Array = []
			for k in 20:
				d.append(Vector3(fx + cos(TAU * k / 20.0) * fr * 0.9, fy + sin(TAU * k / 20.0) * fr * 0.9, 0.53))
			M.dpoly(fn, T, d, Color8(34, 36, 40), UP)
			for k in 3:
				var an := 0.5 + TAU * k / 3.0
				M.dline(fn, T, Vector3(fx, fy, 0.56), Vector3(fx + cos(an) * fr * 0.9, fy + sin(an) * fr * 0.9, 0.56), U.STEEL_D, UP)
			K.hdisc(fn, T, Vector3(fx, fy, 0.55), fr * 0.86, 5, 0.3 + fx, false)
			L.cylz(fn, T, fx, fy, 0.5, 0.72, 0.36, L.rp(U.STEEL_D), 10, {"edge": false}, 0.2)
			for k in 8:
				var an := TAU * k / 8.0
				M.dpx(fn, T, Vector3(fx + cos(an) * fr * 1.01, fy + sin(an) * fr * 1.01, 0.34), U.RIVET, Vector3(cos(an), sin(an), 0))
			M.dpx(fn, T, Vector3(fx, fy + s * fr * 1.02, 0.1), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
		# fins
		W.fin(pt, T, [Vector3(-4.6, s * 0.9, 0.6), Vector3(-6.4, s * 2.0, 2.9), Vector3(-7.4, s * 2.0, 2.9), Vector3(-6.9, s * 0.8, 0.4)], Vector3(0, s * 0.9, -0.44), 0.12, LG.darkened(0.2))
	# radiator block with fin rows, team top and two stacks
	var rd := M.part(S, 1.3)
	L.bx(rd, T, -5.0, -2.6, -1.0, 1.0, 0.9, 1.45, L.rp(MG), Vector3(0.15, 0.3, 0.06))
	M.dpoly(rd, T, [Vector3(-2.9, -0.6, 1.46), Vector3(-4.5, -0.6, 1.46), Vector3(-4.5, 0.6, 1.46), Vector3(-2.9, 0.6, 1.46)], U.TEAMG, UP, true)
	for i in 8:
		for sd: float in [-1.0, 1.0]:
			M.dline(rd, T, Vector3(-2.9 - i * 0.24, sd * 1.01, 0.95), Vector3(-2.9 - i * 0.24, sd * 0.96, 1.42), U.HOLE, Vector3(0, sd, 0.1))
	for sd: float in [-1.0, 1.0]:
		L.cylz(rd, T, -3.7, sd * 0.36, 1.45, 2.05, 0.22, L.rp(Color8(46, 48, 52)), 10, {"edge": false})
		L.cylz(rd, T, -3.7, sd * 0.36, 2.05, 2.12, 0.26, L.rp(U.STEEL_D), 10, {"edge": false})
	# projector: a flat emitter array on a short faired pylon, like a radar plate. Emitter tiles in two rings round a
	# centre lens, rim nodes, capacitor band, cooling fins underneath, two cable trunks down to the hull.
	var ms := M.part(S, 1.7)
	var mx := -0.2
	var pz := 2.1
	L.bx(ms, T, mx - 1.3, mx + 1.3, -0.4, 0.4, 0.9, pz, L.rp(LG.darkened(0.16)), Vector3(0.7, 0.5, 0.12))
	for i in 5:
		for sd: float in [-1.0, 1.0]:
			M.dline(ms, T, Vector3(mx - 0.4 + i * 0.2, sd * 0.36, 1.2), Vector3(mx - 0.4 + i * 0.2, sd * 0.3, 1.9), U.HOLE, Vector3(0, sd, 0.2))
	for sd: float in [-1.0, 1.0]:
		U6.cable(ms, T, Vector3(mx - 1.6, sd * 0.7, 0.95), Vector3(mx - 0.9, sd * 0.9, pz), 0.25, Color8(40, 42, 46), 6)
	var pr := 2.5
	L.cylz(ms, T, mx, 0.0, pz - 0.1, pz + 0.12, pr * 0.72, L.rp(MG), 12, {"edge": false}, pr)
	L.cylz(ms, T, mx, 0.0, pz + 0.12, pz + 0.46, pr, L.rp(LG.lightened(0.06)), 12, {"edge": false})
	L.cylz(ms, T, mx, 0.0, pz + 0.2, pz + 0.27, pr * 1.006, L.rp(COPPER), 12, {"edge": false})
	L.cylz(ms, T, mx, 0.0, pz + 0.33, pz + 0.39, pr * 1.006, L.rp(U.TEAMG), 12, {"edge": false, "team": true})
	var tz2 := pz + 0.47
	var face: Array = []
	for k in 12:
		face.append(Vector3(mx + cos(TAU * k / 12.0) * pr * 0.93, sin(TAU * k / 12.0) * pr * 0.93, tz2))
	M.dpoly(ms, T, face, Color8(44, 50, 58), UP)
	for e: Array in [[6, 0.95, 0.3], [12, 1.75, 0.3]]:
		var n := int(e[0])
		var rr := float(e[1])
		var hw := float(e[2])
		for k in n:
			var an := TAU * k / n + (0.26 if n == 6 else 0.0)
			var c := Vector3(mx + cos(an) * rr, sin(an) * rr, tz2 + 0.01)
			var d := Vector3(cos(an), sin(an), 0) * hw
			var tg := Vector3(-sin(an), cos(an), 0) * hw
			M.dpoly(ms, T, [c - d - tg, c + d - tg, c + d + tg, c - d + tg], Color8(40, 104, 132), UP)
			M.dpoly(ms, T, [c - d * 0.45 - tg * 0.45, c + d * 0.45 - tg * 0.45, c + d * 0.45 + tg * 0.45, c - d * 0.45 + tg * 0.45], ARC, UP)
	L.cylz(ms, T, mx, 0.0, tz2, tz2 + 0.14, 0.42, L.rp(U.STEEL_D), 10, {"edge": false})
	L.cylz(ms, T, mx, 0.0, tz2 + 0.14, tz2 + 0.2, 0.32, L.rp(ARC), 10, {"edge": false}, 0.18)
	for k in 12:
		var an := TAU * k / 12.0 + PI / 12.0
		L.cylz(ms, T, mx + cos(an) * pr * 0.88, sin(an) * pr * 0.88, tz2, tz2 + 0.12, 0.1, L.rp(U.DARK), 6, {"edge": false})
		M.dpx(ms, T, Vector3(mx + cos(an) * pr * 0.88, sin(an) * pr * 0.88, tz2 + 0.13), AMBER, UP)
		M.dpx(ms, T, Vector3(mx + cos(an) * pr * 1.01, sin(an) * pr * 1.01, pz + 0.05), U.RIVET, Vector3(cos(an), sin(an), 0))
	for k in 6:
		var an := TAU * k / 6.0
		M.dline(ms, T, Vector3(mx + cos(an) * 0.45, sin(an) * 0.45, tz2 + 0.01), Vector3(mx + cos(an) * pr * 0.92, sin(an) * pr * 0.92, tz2 + 0.01), Color8(26, 30, 36), UP)
	# spine detail, nose sensor, belly beacon
	B.louvres(pt, T, 3.0, 4, 0.4, 0.97)
	U6.hatchc(pt, T, Vector3(-1.6, 0.0, 0.95), 0.28, 0.22)
	L.cylz(pt, T, 6.4, 0.0, -0.75, -0.4, 0.22, L.rp(Color8(46, 48, 52)), 8, {"edge": false}, 0.26)
	M.dpx(pt, T, Vector3(6.64, 0.0, -0.6), ARC, FWD)
	W.pitot(pt, T, 7.6, 0.6)
	for s: float in [-1.0, 1.0]:
		W.engine(S, T, -6.4, -7.5, s * 0.5, 0.1, 0.38, Color8(60, 62, 66))


# ====================================================================== WATCH ROTOR
## Armed scout helicopter after the OH-58D Kiowa Warrior: mast-mounted sight ball over a four-blade rotor, stub wings
## with a rocket pod and two missiles a side, wheeled gear, team tailplane and fin.
const WR := [[4.8, 0.22, -0.3, 0.25], [4.2, 0.62, -0.15, 0.62], [3.2, 0.86, 0.1, 0.92], [2.2, 0.92, 0.2, 1.02], [-0.8, 0.92, 0.2, 1.02],
	[-2.0, 0.5, 0.62, 0.52], [-6.2, 0.15, 0.92, 0.18]]


static func watch_rotor(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	K.body(pt, T, WR, sk, 8, 1)
	K.body(pt, T, WR, L.rp(U.DARK), 8, 0, 1)
	glass(pt, T, WR, Vector3(3.0, 0, 0.2))
	K.skin(pt, T, WR, [2.2, 1.2, 0.2, -0.8, -2.0, -3.0, -4.0, -5.0], [-30.0], 2.2, -6.0, -55.0, 60.0)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var y := s * 0.88
		U._rect(pt, T, [Vector3(3.1, y, 1.0), Vector3(2.2, y, 1.1), Vector3(2.2, y, -0.6), Vector3(3.1, y, -0.5)], U.DARK, nl)
		U._pane(pt, T, [Vector3(1.9, s * 0.94, 0.95), Vector3(0.9, s * 0.94, 0.95), Vector3(0.9, s * 0.94, 0.3), Vector3(1.9, s * 0.94, 0.3)], Vector3(1.4, 0, 0.5), false)
		U._rect(pt, T, [Vector3(2.0, s * 0.95, 1.05), Vector3(0.0, s * 0.95, 1.05), Vector3(0.0, s * 0.95, -0.65), Vector3(2.0, s * 0.95, -0.65)], U.DARK, nl)
		# stub wing, rocket pod, two missiles
		var q := [Vector3(0.9, s * 0.85, -0.05), Vector3(0.7, s * 2.5, -0.05), Vector3(-0.1, s * 2.5, -0.05), Vector3(-0.3, s * 0.85, -0.05)]
		K.slab(pt, T, q, 0.14, sk)
		M.dpoly(pt, T, [K.sq(q, 0.15, 0.15), K.sq(q, 0.9, 0.15), K.sq(q, 0.9, 0.85), K.sq(q, 0.15, 0.85)], U.TEAMG, UP, true)
		var st := M.part(S, 0.9)
		L.bx(st, T, -0.1, 0.6, s * 1.5 - 0.05, s * 1.5 + 0.05, -0.4, -0.19, L.rp(U.DARK))
		B.rocket_pod(st, T, 0.3, s * 1.5, -0.68, 1.7, 0.27, U.HULL_D)
		for z: float in [-0.32, -0.62]:
			W.missile(st, T, 0.4, s * 2.35, z, 1.7, 0.1, U.RED)
		L.bx(st, T, -0.1, 0.7, s * 2.35 - 0.04, s * 2.35 + 0.04, -0.6, -0.19, L.rp(U.DARK))
		# main gear, team band and stencil on the boom, tailplane
		gear(st, T, Vector3(0.8, s * 0.6, -0.6), Vector3(0.5, s * 1.15, -1.3), 0.26)
		M.dpoly(pt, T, [K.sp(WR, -4.2, -30.0, s, 0.04), K.sp(WR, -4.7, -30.0, s, 0.04), K.sp(WR, -4.7, 45.0, s, 0.04), K.sp(WR, -4.2, 45.0, s, 0.04)], U.TEAMG, K.sn(5.0, s), true)
		for i in 3:
			M.dline(pt, T, K.sp(WR, -2.8 - i * 0.18, 0.0, s, 0.04) + Vector3(0, 0, -0.1), K.sp(WR, -2.8 - i * 0.18, 0.0, s, 0.04) + Vector3(0, 0, 0.1), U.STENCIL, K.sn(0.0, s))
		var tp := [Vector3(-4.9, s * 0.1, 0.95), Vector3(-5.1, s * 1.4, 0.95), Vector3(-5.7, s * 1.4, 0.95), Vector3(-5.7, s * 0.1, 0.95)]
		K.slab(pt, T, tp, 0.1, sk)
		M.dpoly(pt, T, [K.sq(tp, 0.2, 0.15), K.sq(tp, 0.92, 0.15), K.sq(tp, 0.92, 0.85), K.sq(tp, 0.2, 0.85)], U.TEAMG, UP, true)
		L.bx(pt, T, -5.75, -5.0, s * 1.4 - 0.04, s * 1.4 + 0.04, 0.6, 1.3, L.rp(U.HULL_D))
	# engine housing, exhaust, rotor with the mast sight above it
	var rt := M.part(S, 1.6)
	L.bx(rt, T, -1.9, 1.6, -0.48, 0.48, 1.1, 1.75, sk, Vector3(0.7, 0.8, 0.1))
	M.dpoly(rt, T, [Vector3(1.0, -0.3, 1.45), Vector3(1.0, 0.3, 1.45), Vector3(0.82, 0.26, 1.7), Vector3(0.82, -0.26, 1.7)], U.HOLE, Vector3(1, 0, 0.5))
	L.cylf(rt, T, -2.3, -1.6, 0.2, 1.5, L.rp(U.DARK), 8, {}, 0.28)
	M.dline(rt, T, Vector3(-2.2, 0.0, 1.7), Vector3(-3.4, 0.0, 1.1), U.STAIN, UP)
	for i in 4:
		M.dline(rt, T, Vector3(-0.6 - i * 0.2, -0.3, 1.76), Vector3(-0.6 - i * 0.2, 0.3, 1.76), U.HOLE, UP)
	hub(rt, T, Vector3(0.5, 0, 2.35), 5.6, 4, float(a.get("rot", 0.3)), not bool(a.get("spin_off", false)))
	var sg := M.part(S, 1.8)
	L.cylz(sg, T, 0.5, 0.0, 2.5, 2.85, 0.09, L.rp(U.STEEL_D), 6, {"edge": false})
	L.cylz(sg, T, 0.5, 0.0, 2.85, 3.0, 0.24, L.rp(Color8(50, 54, 50)), 12, {"edge": false}, 0.4)
	L.cylz(sg, T, 0.5, 0.0, 3.0, 3.3, 0.4, L.rp(Color8(50, 54, 50)), 12, {"edge": false})
	L.cylz(sg, T, 0.5, 0.0, 3.3, 3.45, 0.4, L.rp(Color8(50, 54, 50)), 12, {"edge": false}, 0.2)
	for sd: float in [-1.0, 1.0]:
		M.dpoly(sg, T, [Vector3(0.91, sd * 0.2 - 0.1, 3.05), Vector3(0.91, sd * 0.2 + 0.1, 3.05), Vector3(0.91, sd * 0.2 + 0.1, 3.27), Vector3(0.91, sd * 0.2 - 0.1, 3.27)], U.HOLE, FWD)
		M.dpx(sg, T, Vector3(0.92, sd * 0.2, 3.18), U.GL_SKY, FWD)
	# tail fin with team panel, tail rotor, tail wheel, nose fittings
	var tl := M.part(S, 1.3)
	tfin(tl, T, [Vector3(-5.2, 0, 1.0), Vector3(-6.3, 0, 3.0), Vector3(-6.9, 0, 3.0), Vector3(-6.3, 0, 0.75)], sk)
	L.cylr(tl, T, -6.3, 2.3, 0.1, 0.36, 0.1, L.rp(U.STEEL_D), 6)
	trotor(tl, T, Vector3(-6.3, 0.38, 2.3), 1.05, 2)
	M.dpx(tl, T, Vector3(-6.6, 0.0, 3.05), U.RED, UP)
	gear(tl, T, Vector3(-4.6, 0.0, 0.7), Vector3(-4.9, 0.0, -1.38), 0.18, 0.08)
	var ns := M.part(S, 1.2)
	L.beam(ns, T, Vector3(3.7, 0.0, 1.05), Vector3(4.0, 0.0, 1.5), 0.04, 0.16, L.rp(U.DARK))
	L.beam(ns, T, Vector3(3.6, 0.0, -0.8), Vector3(3.9, 0.0, -1.2), 0.04, 0.16, L.rp(U.DARK))
	L.beam(ns, T, Vector3(-3.0, 0.0, 1.1), Vector3(-3.2, 0.0, 1.5), 0.04, 0.2, L.rp(U.DARK))
	M.dpx(ns, T, Vector3(-1.9, 0.0, 1.3), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		L.rod(ns, T, Vector3(4.3, s * 0.35, 0.3), Vector3(4.8, s * 0.35, 0.32), 0.02, L.rp(U.STEEL), 3)


# ====================================================================== MEDEVAC HOOK
## Rescue helicopter with a T-tail: wide cabin with sliding doors and red-cross panels, a stowed rescue hoist over the
## right door, searchlight, five-blade rotor, twin engines, tricycle gear on sponsons.
const HK := [[7.2, 0.3, -0.3, 0.3], [6.5, 0.8, -0.1, 0.76], [5.4, 1.1, 0.15, 1.06], [4.2, 1.22, 0.3, 1.26], [-1.6, 1.22, 0.3, 1.26],
	[-3.1, 0.72, 0.8, 0.72], [-8.2, 0.2, 1.3, 0.24]]


static func medevac_hook(S: Array, T: Dictionary, a := {}) -> void:
	T = DR.lift(T, a)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	K.body(pt, T, HK, sk, 8, 1)
	K.body(pt, T, HK, L.rp(U.DARK), 8, 0, 1)
	glass(pt, T, HK, Vector3(5.0, 0, 0.2))
	K.skin(pt, T, HK, [4.2, 3.2, 1.0, -1.6, -3.1, -4.4, -5.6, -6.8], [-30.0], 4.2, -8.0, -55.0, 60.0)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var y := s * 1.16
		U._rect(pt, T, [Vector3(5.3, y, 1.15), Vector3(4.3, y, 1.25), Vector3(4.3, y, -0.7), Vector3(5.3, y, -0.6)], U.DARK, nl)
		U._pane(pt, T, [Vector3(5.2, y, 1.05), Vector3(4.45, y, 1.15), Vector3(4.45, y, 0.3), Vector3(5.2, y, 0.25)], Vector3(4.8, 0, 0.5), false)
		if s > 0.0 or not a.has("dr"):
			U._rect(pt, T, [Vector3(3.6, s * 1.17, 1.2), Vector3(1.2, s * 1.17, 1.2), Vector3(1.2, s * 1.17, -0.8), Vector3(3.6, s * 1.17, -0.8)], U.DARK, nl)
		for fx: float in ([3.0, 1.85] if s > 0.0 or not a.has("dr") else []):
			U._pane(pt, T, [Vector3(fx + 0.42, s * 1.17, 1.0), Vector3(fx - 0.42, s * 1.17, 1.0), Vector3(fx - 0.42, s * 1.17, 0.35), Vector3(fx + 0.42, s * 1.17, 0.35)], Vector3(fx, 0, 0.5), false)
		M.dline(pt, T, Vector3(3.7, s * 1.19, 1.3), Vector3(-1.2, s * 1.19, 1.3), U.STEEL_D, nl)
		U3._cross(pt, T, Vector3(-0.3, s * 1.18, 0.25), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.6, nl)
		U3._cross(pt, T, K.sp(HK, 6.2, 0.0, s, 0.04), Vector3(1, s * -0.3, 0).normalized(), Vector3(0, 0, 1), 0.28, Vector3(0.3, s, 0))
		M.dpoly(pt, T, [Vector3(4.1, s * 1.19, -0.3), Vector3(-1.5, s * 1.19, -0.3), Vector3(-1.5, s * 1.19, -0.42), Vector3(4.1, s * 1.19, -0.42)], U3.MEDW, nl)
		# sponson with main gear, boarding step
		L.bx(pt, T, -1.8, 0.8, minf(s * 1.0, s * 1.75), maxf(s * 1.0, s * 1.75), -1.0, -0.4, sk, Vector3(0.5, 0.6, 0.15))
		var gr := M.part(S, 0.9)
		gear(gr, T, Vector3(-0.4, s * 1.5, -0.9), Vector3(-0.6, s * 1.6, -1.6), 0.34)
		L.bx(pt, T, 1.4, 3.4, minf(s * 1.0, s * 1.45), maxf(s * 1.0, s * 1.45), -1.02, -0.92, L.rp(U.STEEL_D))
		# engines beside the pylon
		var en := M.part(S, 1.3)
		engine_pod(en, T, -1.7, 1.6, s * 0.84, 1.95, 0.46, s)
		# boom: team band, stencil, flare box
		M.dpoly(pt, T, [K.sp(HK, -6.0, -30.0, s, 0.04), K.sp(HK, -6.5, -30.0, s, 0.04), K.sp(HK, -6.5, 45.0, s, 0.04), K.sp(HK, -6.0, 45.0, s, 0.04)], U.TEAMG, K.sn(5.0, s), true)
		for i in 3:
			M.dline(pt, T, K.sp(HK, -4.2 - i * 0.2, 0.0, s, 0.04) + Vector3(0, 0, -0.13), K.sp(HK, -4.2 - i * 0.2, 0.0, s, 0.04) + Vector3(0, 0, 0.13), U.STENCIL, K.sn(0.0, s))
		L.bx(pt, T, -4.0, -3.4, minf(s * 0.5, s * 0.76), maxf(s * 0.5, s * 0.76), 0.45, 0.75, dk)
	# rescue hoist stowed over the right door: arm, drum, hook clipped in, brace
	var hs := M.part(S, 1.4)
	L.bx(hs, T, 2.2, 3.7, 1.0, 1.32, 1.3, 1.6, dk, Vector3(0.2, 0.1, 0.05))
	L.cylf(hs, T, 2.5, 3.2, 0.2, 1.52, L.rp(U.STEEL_D), 10, {"edge": false}, 0.2, 1.52)
	L.cylf(hs, T, 2.75, 2.95, 0.21, 1.52, L.rp(U.STEEL), 10, {"edge": false}, 0.21, 1.52)
	L.rod(hs, T, Vector3(3.2, 1.52, 1.52), Vector3(3.7, 1.52, 1.4), 0.05, L.rp(U.STEEL_D), 4)
	M.dpx(hs, T, Vector3(3.72, 1.54, 1.36), U.HAZ, Vector3(0, 1, 0))
	L.rod(hs, T, Vector3(2.4, 1.1, 1.9), Vector3(2.6, 1.5, 1.6), 0.03, L.rp(U.STEEL), 3)
	# pylon with roof cross, rotor
	var rt := M.part(S, 1.6)
	L.bx(rt, T, -2.3, 2.8, -0.5, 0.5, 1.5, 2.3, sk, Vector3(0.8, 0.9, 0.12))
	U3._cross(rt, T, Vector3(-1.1, 0.0, 2.32), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.42, UP)
	hub(rt, T, Vector3(0.8, 0, 2.95), 8.6, 5, float(a.get("rot", 0.3)))
	# T-tail: swept fin, team tailplane on top, tail rotor, tail bumper
	var tl := M.part(S, 1.3)
	tfin(tl, T, [Vector3(-7.0, 0, 1.5), Vector3(-8.7, 0, 4.4), Vector3(-9.6, 0, 4.4), Vector3(-8.6, 0, 1.1)], sk)
	for s: float in [-1.0, 1.0]:
		var tp := [Vector3(-8.4, 0, 4.52), Vector3(-8.7, s * 2.2, 4.52), Vector3(-9.6, s * 2.2, 4.52), Vector3(-9.7, 0, 4.52)]
		K.slab(tl, T, tp, 0.14, sk)
		M.dpoly(tl, T, [K.sq(tp, 0.1, 0.15), K.sq(tp, 0.94, 0.15), K.sq(tp, 0.94, 0.6), K.sq(tp, 0.1, 0.6)], U.TEAMG, UP, true)
		M.dline(tl, T, K.sq(tp, 0.05, 0.68), K.sq(tp, 0.97, 0.68), U.DARK, UP)
	L.cylr(tl, T, -8.6, 3.0, 0.1, 0.42, 0.12, L.rp(U.STEEL_D), 6)
	trotor(tl, T, Vector3(-8.6, 0.44, 3.0), 1.5)
	M.dpx(tl, T, Vector3(-9.2, 0.0, 4.56), U.RED, UP)
	L.rod(tl, T, Vector3(-7.6, 0.0, 1.1), Vector3(-8.0, 0.0, 0.5), 0.04, L.rp(U.STEEL_D), 4)
	# nose gear, searchlight, sensor ball, wire cutters, antennas, beacon
	var ns := M.part(S, 1.2)
	gear(ns, T, Vector3(5.0, 0.0, -0.7), Vector3(5.2, 0.0, -1.66), 0.26, 0.1)
	L.cylz(ns, T, 6.8, 0.0, -1.0, -0.55, 0.27, dk, 8)
	M.dpx(ns, T, Vector3(7.06, 0.05, -0.8), U.GL_SKY, FWD)
	L.cylf(ns, T, 5.9, 6.2, 0.2, -1.05, L.rp(U.STEEL_D), 8, {"edge": false}, 0.24, 0.6)
	M.dpx(ns, T, Vector3(6.22, 0.6, -1.05), U.HOT, FWD)
	L.beam(ns, T, Vector3(5.6, 0.0, 1.2), Vector3(5.9, 0.0, 1.65), 0.04, 0.18, L.rp(U.DARK))
	L.beam(ns, T, Vector3(5.3, 0.0, -0.95), Vector3(5.6, 0.0, -1.4), 0.04, 0.18, L.rp(U.DARK))
	L.beam(ns, T, Vector3(-4.6, 0.0, 1.5), Vector3(-4.8, 0.0, 1.95), 0.04, 0.22, L.rp(U.DARK))
	M.dpx(ns, T, Vector3(-2.7, 0.0, 1.65), U.RED, UP)
	for s: float in [-1.0, 1.0]:
		L.rod(ns, T, Vector3(6.3, s * 0.5, 0.75), Vector3(6.8, s * 0.5, 0.78), 0.02, L.rp(U.STEEL), 3)
	if a.has("dr"):   # the lift: open door, hoist arm, cable and litter
		DR.hoist(S, T, a)


# ====================================================================== QRF INSERT VTOL
## Assault tiltrotor after the V-280 Valor: slim cabin with side doors, straight high wing, tilting tip nacelles (drawn
## in the hover) with three-blade proprotors, V... single swept fin with tailplanes, refuelling probe, tricycle gear.
const VQ := [[8.2, 0.3, -0.4, 0.3], [7.3, 0.8, -0.15, 0.76], [6.1, 1.05, 0.1, 1.06], [4.8, 1.15, 0.2, 1.22], [-2.6, 1.15, 0.2, 1.22],
	[-5.4, 0.8, 0.8, 0.72], [-8.6, 0.3, 1.3, 0.32]]
const VQW := 6.6


static func qrf_vtol(S: Array, T: Dictionary, a := {}) -> void:
	T = DR.lift(T, a)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	K.body(pt, T, VQ, sk, 8, 1)
	K.body(pt, T, VQ, L.rp(U.DARK), 8, 0, 1)
	glass(pt, T, VQ, Vector3(5.6, 0, 0.2))
	K.skin(pt, T, VQ, [4.8, 3.6, 2.4, 1.2, 0.0, -1.2, -2.6, -4.0, -5.4, -6.8], [-32.0], 4.7, -8.2, -55.0, 62.0)
	L.bx(pt, T, -0.8, 3.0, -1.25, 1.25, 1.3, 1.9, sk, Vector3(0.7, 0.7, 0.25))          # wing saddle
	var wg := M.part(S, 1.1)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var q := [Vector3(2.4, 0, 1.85), Vector3(2.1, s * (VQW - 0.5), 2.0), Vector3(0.4, s * (VQW - 0.5), 2.0), Vector3(0.0, 0, 1.85)]
		K.slab(wg, T, q, 0.38, sk)
		K.wing_detail(wg, T, q, 5, 0.7, [0.2, 0.6, 0.97])
		M.dpoly(wg, T, [K.sq(q, 0.2, 0.12), K.sq(q, 0.42, 0.12), K.sq(q, 0.42, 0.66), K.sq(q, 0.2, 0.66)], U.TEAMG, UP, true)
		# nacelle in the hover: body, team band, intake, exhaust, spinner, proprotor
		var nc := M.part(S, 1.5)
		var ny := s * VQW
		L.cylz(nc, T, 1.25, ny, 1.1, 3.3, 0.6, sk, 12, {"edge": false}, 0.5)
		L.cylz(nc, T, 1.25, ny, 0.6, 1.1, 0.4, dk, 10, {"edge": false}, 0.6)
		L.cylz(nc, T, 1.25, ny, 0.45, 0.6, 0.3, L.rp(U.DARK), 8, {"edge": false}, 0.4)
		L.cylz(nc, T, 1.25, ny, 1.7, 1.95, 0.61, L.rp(U.TEAMG), 12, {"edge": false, "team": true}, 0.595)
		M.dpoly(nc, T, [Vector3(1.86, ny - 0.22, 2.5), Vector3(1.86, ny + 0.22, 2.5), Vector3(1.8, ny + 0.2, 3.0), Vector3(1.8, ny - 0.2, 3.0)], U.HOLE, FWD)
		for z: float in [1.4, 2.3]:
			L.cylz(nc, T, 1.25, ny, z, z + 0.04, 0.61, L.rp(U.SEAM), 12, {"edge": false})
		L.cylz(nc, T, 1.25, ny, 3.3, 3.75, 0.42, L.rp(U.STEEL_D), 10, {"edge": false}, 0.14)
		K.hdisc(nc, T, Vector3(1.25, ny, 3.5), 4.3, 3, float(a.get("rot", 0.3)) + s)
		M.dpx(nc, T, Vector3(1.25, ny + s * 0.62, 2.9), U.RED if s < 0.0 else U.GREEN, nl)
		# side door (shut) with window, cabin windows, sponson, main gear
		if not a.has("dr"):
			U._rect(pt, T, [Vector3(3.6, s * 1.1, 1.1), Vector3(1.6, s * 1.1, 1.1), Vector3(1.6, s * 1.1, -0.85), Vector3(3.6, s * 1.1, -0.85)], U.DARK, nl)
			U._pane(pt, T, [Vector3(3.1, s * 1.1, 0.95), Vector3(2.1, s * 1.1, 0.95), Vector3(2.1, s * 1.1, 0.35), Vector3(3.1, s * 1.1, 0.35)], Vector3(2.6, 0, 0.5), false)
		M.dline(pt, T, Vector3(3.7, s * 1.12, 1.22), Vector3(-0.6, s * 1.12, 1.22), U.STEEL_D, nl)
		M.dline(pt, T, Vector3(1.45, s * 1.13, -0.1), Vector3(1.45, s * 1.13, 0.4), U.HAZ, nl)
		for fx: float in [0.6, -0.8, -2.0]:
			K.porthole(pt, T, VQ, fx, 18.0, s, 0.22)
		L.bx(pt, T, -2.8, 1.2, minf(s * 0.9, s * 1.65), maxf(s * 0.9, s * 1.65), -1.25, -0.35, sk, Vector3(0.9, 1.0, 0.25))
		U._rivets(pt, T, Vector3(-2.0, s * 1.62, -0.6), Vector3(0.5, s * 1.62, -0.6), 8, Vector3(0, s, 0.2))
		var gr := M.part(S, 0.9)
		gear(gr, T, Vector3(-0.6, s * 1.4, -1.1), Vector3(-0.8, s * 1.5, -1.72), 0.34)
		# boom markings, tailplane
		M.dpoly(pt, T, [K.sp(VQ, -6.4, -30.0, s, 0.04), K.sp(VQ, -6.9, -30.0, s, 0.04), K.sp(VQ, -6.9, 45.0, s, 0.04), K.sp(VQ, -6.4, 45.0, s, 0.04)], U.TEAMG, K.sn(5.0, s), true)
		for i in 4:
			M.dline(pt, T, K.sp(VQ, -4.2 - i * 0.22, 5.0, s, 0.05), K.sp(VQ, -4.2 - i * 0.22, 20.0, s, 0.05), U.STENCIL, K.sn(12.0, s))
		M.dline(pt, T, K.sp(VQ, -2.6, -50.0, s), K.sp(VQ, -5.4, -55.0, s), U.DARK, K.sn(-52.0, s))
		var tp := [Vector3(-7.0, s * 0.1, 1.5), Vector3(-7.4, s * 2.8, 1.5), Vector3(-8.5, s * 2.8, 1.5), Vector3(-8.6, s * 0.1, 1.5)]
		K.slab(wg, T, tp, 0.16, sk)
		M.dline(wg, T, K.sq(tp, 0.05, 0.65), K.sq(tp, 0.97, 0.65), U.DARK, UP)
		U._rivets(wg, T, K.sq(tp, 0.08, 0.3), K.sq(tp, 0.95, 0.3), 8, UP)
		M.dpoly(wg, T, [K.sq(tp, 0.5, 0.12), K.sq(tp, 0.92, 0.12), K.sq(tp, 0.92, 0.58), K.sq(tp, 0.5, 0.58)], U.TEAMG, UP, true)
	# saddle top, fin with aerial, nose gear, refuelling probe, sensor ball, chin gun
	var tz := 1.92
	for i in 6:
		M.dline(pt, T, Vector3(0.2 + i * 0.14, -0.6, tz), Vector3(0.2 + i * 0.14, 0.6, tz), U.HOLE, UP)
	U._rect(pt, T, [Vector3(2.7, -0.85, tz), Vector3(-0.4, -0.85, tz), Vector3(-0.4, 0.85, tz), Vector3(2.7, 0.85, tz)], U.SEAM, UP)
	M.dpx(pt, T, Vector3(1.9, 0.0, tz + 0.02), U.RED, UP)
	L.beam(pt, T, K.top(VQ, 4.0), K.top(VQ, 3.8) + Vector3(0, 0, 0.45), 0.05, 0.25, L.rp(U.DARK))
	L.beam(pt, T, K.top(VQ, -3.4), K.top(VQ, -3.6) + Vector3(0, 0, 0.45), 0.05, 0.25, L.rp(U.DARK))
	var tl := M.part(S, 1.3)
	tfin(tl, T, [Vector3(-6.2, 0, 1.5), Vector3(-8.0, 0, 4.8), Vector3(-9.0, 0, 4.8), Vector3(-8.8, 0, 1.4)], sk)
	L.rod(tl, T, Vector3(-8.2, 0.0, 4.8), Vector3(-9.9, 0.0, 5.1), 0.03, L.rp(U.DARK), 3)
	M.dpx(tl, T, Vector3(-8.9, 0.0, 4.84), U.RED, UP)
	var ns := M.part(S, 1.2)
	gear(ns, T, Vector3(5.4, 0.0, -0.8), Vector3(5.6, 0.0, -1.76), 0.26, 0.1)
	L.rod(ns, T, Vector3(7.2, 0.7, -0.5), Vector3(9.8, 0.75, -0.55), 0.045, L.rp(U.STEEL_D), 5)
	L.rod(ns, T, Vector3(9.8, 0.75, -0.55), Vector3(10.1, 0.75, -0.55), 0.07, L.rp(U.STEEL), 5)
	L.cylz(ns, T, 7.0, -0.2, -1.15, -0.7, 0.3, dk, 8)
	M.dpx(ns, T, Vector3(7.28, -0.15, -0.95), U.GL_SKY, FWD)
	L.cylz(ns, T, 5.9, 0.3, -1.3, -0.95, 0.2, L.rp(U.STEEL_D), 8, {"edge": false})
	L.rod(ns, T, Vector3(6.0, 0.3, -1.15), Vector3(7.1, 0.3, -1.2), 0.04, L.rp(U.DARK), 4)
	if a.has("dr"):   # the troop drop: open doors, rope beams, ropes and men
		DR.ropes(S, T, a)


# ====================================================================== TETHERED RECON AEROSTAT
## Winch truck flying a surveillance aerostat: 6x6 with cab, winch drum between side frames, fairlead arm, generator;
## tether up to a finned envelope with a team band and a sensor gondola.
static func aerostat(S: Array, T: Dictionary, a := {}) -> void:
	var wh := M.part(S, 0.1)
	for s: float in [-1.0, 1.0]:
		for fx: float in [1.6, -0.7, -1.7]:
			U7._wheel(wh, T, fx, s, 0.42, 0.62, 0.98)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(U.HULL)
	var dk: Array = L.rp(U.HULL_D)
	L.bx(pt, T, -2.5, 2.5, -0.9, 0.9, 0.5, 0.82, dk)
	L.bx(pt, T, 2.5, 2.65, -0.95, 0.95, 0.4, 0.7, L.rp(U.STEEL_D))                         # bumper
	# cab: sloped windscreen, side windows, doors, team roof, lights, mirror, aerial
	L.bx(pt, T, 0.9, 2.5, -0.95, 0.95, 0.82, 1.95, sk, Vector3(0.4, 0.0, 0.08))
	for sd: float in [-1.0, 1.0]:
		U._pane(pt, T, [Vector3(2.5, sd * 0.84, 1.3), Vector3(2.5, sd * 0.06, 1.3), Vector3(2.14, sd * 0.06, 1.88), Vector3(2.14, sd * 0.78, 1.88)], Vector3(1.6, 0, 1.3), false)
		U._pane(pt, T, [Vector3(1.95, sd * 0.955, 1.82), Vector3(1.2, sd * 0.955, 1.82), Vector3(1.2, sd * 0.96, 1.35), Vector3(2.15, sd * 0.96, 1.35)], Vector3(1.6, 0, 1.4), false)
		U._rect(pt, T, [Vector3(2.2, sd * 0.962, 1.9), Vector3(1.1, sd * 0.962, 1.9), Vector3(1.1, sd * 0.962, 0.9), Vector3(2.2, sd * 0.962, 0.9)], U.DARK, Vector3(0, sd, 0))
		M.dpx(pt, T, Vector3(2.66, sd * 0.7, 0.62), U.HOT, FWD)
		M.dpx(pt, T, Vector3(2.66, sd * 0.55, 0.62), U.HOT, FWD)
		L.rod(pt, T, Vector3(2.3, sd * 0.95, 1.5), Vector3(2.4, sd * 1.2, 1.55), 0.02, L.rp(U.DARK), 3)
		for i in 9:
			M.dpx(pt, T, Vector3(-2.2 + i * 0.5, sd * 0.91, 0.66), U.TEAMG, Vector3(0, sd, 0))
		# outrigger pads, side frames of the winch
		L.bx(pt, T, -0.2, 0.1, minf(sd * 0.9, sd * 1.15), maxf(sd * 0.9, sd * 1.15), 0.3, 0.7, L.rp(U.STEEL_D))
		L.bx(pt, T, -1.35, -0.05, minf(sd * 0.62, sd * 0.72), maxf(sd * 0.62, sd * 0.72), 0.82, 1.6, sk, Vector3(0.3, 0.3, 0.0))
	M.dpoly(pt, T, [Vector3(2.0, -0.7, 1.96), Vector3(1.1, -0.7, 1.96), Vector3(1.1, 0.7, 1.96), Vector3(2.0, 0.7, 1.96)], U.TEAMG, UP, true)
	for i in 4:
		M.dline(pt, T, Vector3(2.51, -0.3 + i * 0.2, 0.9), Vector3(2.51, -0.3 + i * 0.2, 1.2), U.HOLE, FWD)
	L.rod(pt, T, Vector3(1.0, 0.8, 1.95), Vector3(0.9, 0.8, 3.1), 0.025, L.rp(U.DARK), 3)
	M.dpx(pt, T, Vector3(1.5, 0.0, 1.98), AMBER, UP)
	# winch: drum wound with cable, motor, fairlead arm with sheave
	var wn := M.part(S, 1.3)
	L.cylr(wn, T, -0.7, 1.25, -0.6, 0.6, 0.4, L.rp(U.STEEL_D), 14, {"edge": false})
	L.cylr(wn, T, -0.7, 1.25, -0.5, 0.5, 0.33, L.rp(Color8(60, 60, 56)), 14, {"edge": false})
	for i in 7:
		var yy := -0.42 + i * 0.14
		M.dline(wn, T, Vector3(-0.7 - 0.34, yy, 1.25), Vector3(-0.7, yy, 1.59), U.STEEL, UP)
	L.bx(wn, T, -0.9, -0.5, 0.72, 0.95, 1.05, 1.45, L.rp(U.HAZ))
	L.beam(wn, T, Vector3(-0.7, 0.0, 1.6), Vector3(-0.3, 0.0, 2.2), 0.1, 0.1, L.rp(U.STEEL_D))
	L.cylr(wn, T, -0.3, 2.25, -0.06, 0.06, 0.14, L.rp(U.STEEL), 8, {"edge": false})
	# generator box and helium bottles on the rear deck
	L.bx(pt, T, -2.45, -1.5, -0.85, 0.2, 0.82, 1.5, sk, Vector3(0.05, 0.05, 0.05))
	for i in 5:
		M.dline(pt, T, Vector3(-2.3 + i * 0.16, -0.86, 0.95), Vector3(-2.3 + i * 0.16, -0.86, 1.4), U.HOLE, Vector3(0, -1, 0))
	U._rect(pt, T, [Vector3(-1.6, -0.75, 1.51), Vector3(-2.35, -0.75, 1.51), Vector3(-2.35, 0.1, 1.51), Vector3(-1.6, 0.1, 1.51)], U.SEAM, UP)
	for i in 2:
		L.cylf(pt, T, -2.4, -1.5, 0.15, 1.0, L.rp(U.WHITE.darkened(0.15)), 8, {"edge": false}, 0.15, 0.42 + i * 0.32)
		L.cylf(pt, T, -1.5, -1.42, 0.08, 1.0, L.rp(U.STEEL), 6, {"edge": false}, 0.05, 0.42 + i * 0.32)
	# tether and aerostat
	if P.f("nobal") > 0.0:
		return
	var bz := 7.4 + P.f("bzup")
	var bx0 := -0.2 - 0.25 * P.f("bzup")
	var ae := M.part(S, 2.2)
	L.rod(ae, T, Vector3(-0.3, 0.0, 2.3), Vector3(bx0, 0.0, bz - 2.05), 0.025, L.rp(Color8(40, 42, 40)), 3)
	U10._fus(ae, T, [[bx0 + 2.9, 0.12], [bx0 + 2.4, 0.75], [bx0 + 1.5, 1.2], [bx0 + 0.3, 1.4], [bx0 - 1.0, 1.3], [bx0 - 2.0, 0.95], [bx0 - 2.8, 0.45], [bx0 - 3.1, 0.15]], bz, ENV, 14)
	L.cylf(ae, T, bx0 + 0.5, bx0 + 1.1, 1.395, bz, L.rp(U.TEAMG), 14, {"edge": false, "team": true}, 1.3)
	for k in 8:
		var an := TAU * k / 8.0 + 0.2
		M.dline(ae, T, Vector3(bx0 + 2.4, cos(an) * 0.76, bz + sin(an) * 0.76), Vector3(bx0 + 1.5, cos(an) * 1.21, bz + sin(an) * 1.21), ENV.darkened(0.25), Vector3(0, cos(an), sin(an)))
		M.dline(ae, T, Vector3(bx0 + 0.3, cos(an) * 1.41, bz + sin(an) * 1.41), Vector3(bx0 - 1.0, cos(an) * 1.31, bz + sin(an) * 1.31), ENV.darkened(0.25), Vector3(0, cos(an), sin(an)))
		M.dline(ae, T, Vector3(bx0 - 1.0, cos(an) * 1.31, bz + sin(an) * 1.31), Vector3(bx0 - 2.0, cos(an) * 0.96, bz + sin(an) * 0.96), ENV.darkened(0.25), Vector3(0, cos(an), sin(an)))
	for e: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0.87, -0.5), Vector3(0, -0.87, -0.5)]:
		var nrm := Vector3(0, -e.z, e.y)
		W.fin(ae, T, [Vector3(bx0 - 1.5, 0, bz) + e * 1.1, Vector3(bx0 - 2.5, 0, bz) + e * 2.3, Vector3(bx0 - 3.3, 0, bz) + e * 2.3, Vector3(bx0 - 3.0, 0, bz) + e * 0.3], nrm, 0.14, ENV.darkened(0.1), false)
	# gondola: sensor ball, antennas, rigging
	L.bx(ae, T, bx0 - 0.4, bx0 + 0.5, -0.3, 0.3, bz - 1.85, bz - 1.4, L.rp(MG), Vector3(0.1, 0.1, 0.05))
	L.cylz(ae, T, bx0 + 0.25, 0.0, bz - 2.15, bz - 1.85, 0.22, L.rp(Color8(46, 48, 52)), 10, {"edge": false}, 0.26)
	M.dpx(ae, T, Vector3(bx0 + 0.5, 0.0, bz - 2.0), U.GL_SKY, FWD)
	M.dpx(ae, T, Vector3(bx0 - 0.42, 0.0, bz - 1.6), U.RED, Vector3(-1, 0, 0))
	for sd: float in [-1.0, 1.0]:
		M.dline(ae, T, Vector3(bx0 + 0.5, sd * 0.3, bz - 1.4), Vector3(bx0 + 1.4, sd * 0.7, bz - 1.05), Color8(40, 42, 40), Vector3(0, sd, 0))
		M.dline(ae, T, Vector3(bx0 - 0.4, sd * 0.3, bz - 1.4), Vector3(bx0 - 1.2, sd * 0.7, bz - 1.1), Color8(40, 42, 40), Vector3(0, sd, 0))
	L.rod(ae, T, Vector3(bx0 - 0.2, 0.0, bz - 1.85), Vector3(bx0 - 0.3, 0.0, bz - 2.4), 0.02, L.rp(U.DARK), 3)


# ====================================================================== DRONE AMBULANCE
## Unmanned casualty carrier: six-wheel chassis under an enclosed litter pod with a red-cross lid, viewing window,
## carry rails, sensor head, lights, two aerials.
static func drone_ambulance(S: Array, T: Dictionary, a := {}) -> void:
	var wh := M.part(S, 0.1)
	for s: float in [-1.0, 1.0]:
		for fx: float in [0.9, 0.0, -0.9]:
			U7._wheel(wh, T, fx, s, 0.27, 0.48, 0.7)
	var pt := M.part(S, 1)
	L.bx(pt, T, -1.3, 1.3, -0.5, 0.5, 0.3, 0.58, L.rp(U.HULL_D))
	L.bx(pt, T, -1.15, 1.05, -0.52, 0.52, 0.58, 1.0, L.rp(U.HULL), Vector3(0.2, 0.12, 0.08))
	# lid: white panel with the cross, hinge and latches, viewing window at the head end
	M.dpoly(pt, T, [Vector3(0.55, -0.4, 1.01), Vector3(-0.85, -0.4, 1.01), Vector3(-0.85, 0.4, 1.01), Vector3(0.55, 0.4, 1.01)], U3.MEDW, UP)
	U3._cross(pt, T, Vector3(-0.15, 0.0, 1.015), FWD, Vector3(0, 1, 0), 0.34, UP)
	M.dpoly(pt, T, [Vector3(0.88, -0.3, 0.97), Vector3(0.62, -0.34, 1.01), Vector3(0.62, 0.34, 1.01), Vector3(0.88, 0.3, 0.97)], U.GL_MID, UP)
	M.dline(pt, T, Vector3(0.84, -0.2, 0.99), Vector3(0.68, -0.05, 1.015), U.GL_GLARE, UP)
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		L.rod(pt, T, Vector3(0.8, s * 0.56, 0.85), Vector3(-0.9, s * 0.56, 0.85), 0.025, L.rp(U.STEEL), 3)
		for x: float in [0.6, -0.7]:
			L.rod(pt, T, Vector3(x, s * 0.5, 0.85), Vector3(x, s * 0.56, 0.85), 0.02, L.rp(U.STEEL_D), 3)
			M.dpx(pt, T, Vector3(x * 0.5, s * 0.47, 1.0), U.STEEL, UP)
		U3._cross(pt, T, Vector3(-0.1, s * 0.535, 0.74), FWD, UP, 0.13, nl)
		M.dline(pt, T, Vector3(1.0, s * 0.535, 0.62), Vector3(-1.1, s * 0.535, 0.62), U.SEAM, nl)
		M.dpoly(pt, T, [Vector3(-0.7, s * 0.51, 0.52), Vector3(-1.2, s * 0.51, 0.52), Vector3(-1.2, s * 0.51, 0.4), Vector3(-0.7, s * 0.51, 0.4)], U.TEAMG, nl, true)
		M.dpx(pt, T, Vector3(1.31, s * 0.36, 0.46), U.HOT, FWD)
		M.dpx(pt, T, Vector3(-1.31, s * 0.36, 0.46), U.RED, Vector3(-1, 0, 0))
		L.rod(pt, T, Vector3(-1.05, s * 0.35, 0.95), Vector3(-1.15, s * 0.35, 1.75), 0.018, L.rp(U.DARK), 3)
	# sensor head on the nose, beacon, rear team panel
	L.bx(pt, T, 1.05, 1.32, -0.2, 0.2, 0.58, 0.82, L.rp(U.DARK))
	M.dpx(pt, T, Vector3(1.33, -0.08, 0.72), U.GL_SKY, FWD)
	M.dpx(pt, T, Vector3(1.33, 0.08, 0.72), Color8(120, 220, 200), FWD)
	L.cylz(pt, T, -0.98, 0.0, 0.98, 1.1, 0.06, L.rp(AMBER), 6, {"edge": false})
	M.dpoly(pt, T, [Vector3(-0.9, -0.3, 1.012), Vector3(-1.06, -0.3, 0.98), Vector3(-1.06, 0.3, 0.98), Vector3(-0.9, 0.3, 1.012)], U.TEAMG, UP, true)


# ====================================================================== PURGE BOT
## Decontamination hover-bot: domed body on a skirt with a cyan sensor ring, team cap with beacon, four rotor arms with
## shrouded fans, two spray lances and a tank band.
static func purge_bot(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var dk := Color8(58, 62, 68)
	L.cylz(pt, T, 0.0, 0.0, 0.12, 0.3, 0.5, L.rp(Color8(40, 42, 46)), 14, {"edge": false}, 0.66)
	L.cylz(pt, T, 0.0, 0.0, 0.3, 0.62, 0.68, L.rp(dk), 16, {"edge": false})
	L.cylz(pt, T, 0.0, 0.0, 0.36, 0.46, 0.695, L.rp(Color8(70, 220, 215)), 16, {"edge": false})
	L.cylz(pt, T, 0.0, 0.0, 0.62, 0.95, 0.66, L.rp(dk.lightened(0.12)), 16, {"edge": false}, 0.46)
	L.cylz(pt, T, 0.0, 0.0, 0.95, 1.05, 0.44, L.rp(U.TEAMG), 14, {"edge": false, "team": true}, 0.36)
	L.cylz(pt, T, 0.0, 0.0, 1.05, 1.15, 0.08, L.rp(AMBER), 6, {"edge": false})
	for k in 12:
		var an := TAU * k / 12.0
		M.dpx(pt, T, Vector3(cos(an) * 0.69, sin(an) * 0.69, 0.56), U.RIVET, Vector3(cos(an), sin(an), 0))
	M.dline(pt, T, Vector3(0.66, -0.2, 0.75), Vector3(0.66, 0.2, 0.75), U.HAZ, FWD)
	# spray lances and tank band at the front
	for s: float in [-1.0, 1.0]:
		L.rod(pt, T, Vector3(0.55, s * 0.25, 0.5), Vector3(1.05, s * 0.3, 0.42), 0.035, L.rp(U.STEEL), 4)
		M.dpx(pt, T, Vector3(1.07, s * 0.3, 0.42), Color8(70, 220, 215), FWD)
	L.cylf(pt, T, -0.3, 0.3, 0.13, 0.78, L.rp(U.WHITE.darkened(0.12)), 8, {"edge": false}, 0.13, -0.6)
	L.cylf(pt, T, -0.3, 0.3, 0.13, 0.78, L.rp(U.WHITE.darkened(0.12)), 8, {"edge": false}, 0.13, 0.6)
	# rotor arms with shrouded fans and lamps
	var ar := M.part(S, 1.3)
	for k in 4:
		var an := PI * 0.25 + PI * 0.5 * k
		var d := Vector3(cos(an), sin(an), 0)
		var c := d * 1.3 + Vector3(0, 0, 0.72)
		L.rod(ar, T, d * 0.6 + Vector3(0, 0, 0.66), c, 0.055, L.rp(Color8(46, 48, 52)), 5)
		L.cylz(ar, T, c.x, c.y, c.z - 0.14, c.z + 0.1, 0.36, L.rp(dk), 12, {"edge": false})
		L.cylz(ar, T, c.x, c.y, c.z - 0.02, c.z + 0.03, 0.37, L.rp(U.TEAMG), 12, {"edge": false, "team": true})
		var dd: Array = []
		for j in 12:
			dd.append(c + Vector3(cos(TAU * j / 12.0) * 0.31, sin(TAU * j / 12.0) * 0.31, 0.11))
		M.dpoly(ar, T, dd, Color8(30, 32, 36), UP)
		K.hdisc(ar, T, c + Vector3(0, 0, 0.13), 0.3, 3, an, false)
		M.dpx(ar, T, c + Vector3(0, 0, 0.14), U.STEEL, UP)
		M.dpx(ar, T, c + d * 0.37 + Vector3(0, 0, -0.05), Color8(170, 240, 240), d)


# ====================================================================== INTERCEPTOR DRONE / FPV
static func interceptor_drone(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	U10._fus(pt, T, [[0.45, 0.015], [0.32, 0.07], [-0.25, 0.07], [-0.4, 0.045]], 0.0, MG, 8)
	L.cylf(pt, T, 0.32, 0.45, 0.07, 0.0, L.rp(U.RED), 8, {"edge": false}, 0.015)
	L.cylf(pt, T, 0.0, 0.12, 0.073, 0.0, L.rp(U.TEAMG), 8, {"edge": false, "team": true}, 0.073)
	for e: Vector3 in [Vector3(0, 1, 1), Vector3(0, -1, 1), Vector3(0, 1, -1), Vector3(0, -1, -1)]:
		var d := e.normalized()
		var nrm := Vector3(0, -d.z, d.y)
		W.fin(pt, T, [Vector3(0.05, 0, 0) + d * 0.06, Vector3(-0.1, 0, 0) + d * 0.34, Vector3(-0.2, 0, 0) + d * 0.34, Vector3(-0.22, 0, 0) + d * 0.06], nrm, 0.015, LG, false)
		if e.z > 0.0:   # team panel on both sides of the two upper wings
			for sd: float in [1.0, -1.0]:
				M.dpoly(pt, T, [Vector3(0.035, 0, 0) + d * 0.09 + nrm * sd * 0.012, Vector3(-0.1, 0, 0) + d * 0.34 + nrm * sd * 0.012, Vector3(-0.2, 0, 0) + d * 0.34 + nrm * sd * 0.012,
					Vector3(-0.22, 0, 0) + d * 0.09 + nrm * sd * 0.012], U.TEAMG, nrm * sd, true)
		W.fin(pt, T, [Vector3(-0.28, 0, 0) + d * 0.04, Vector3(-0.34, 0, 0) + d * 0.16, Vector3(-0.4, 0, 0) + d * 0.16, Vector3(-0.4, 0, 0) + d * 0.04], nrm, 0.012, DG, false)
	M.dpx(pt, T, Vector3(0.25, 0.0, 0.075), U.GL_SKY, UP)
	U10._prop(pt, T, Vector3(-0.42, 0.0, 0.0), 0.13)


static func fpv(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	L.bx(pt, T, -0.12, 0.12, -0.045, 0.045, 0.0, 0.035, L.rp(Color8(40, 42, 46)))
	L.bx(pt, T, -0.1, 0.06, -0.04, 0.04, 0.035, 0.085, L.rp(DG))
	# team panel: a marker plate on top of the battery and the edge below it, seen from above in every heading
	var q := 1.0 if float(a.get("hk", 1.0)) >= 2.0 else 1.7   # at normal size the plate would be one pixel: drawn larger there
	L.bx(pt, T, -0.02 - 0.12 * q, -0.02 + 0.12 * q, -0.08 * q, 0.08 * q, 0.085, 0.09, L.rp(DG))
	M.dpoly(pt, T, [Vector3(-0.02 - 0.12 * q, -0.08 * q, 0.12), Vector3(-0.02 + 0.12 * q, -0.08 * q, 0.12), Vector3(-0.02 + 0.12 * q, 0.08 * q, 0.12),
		Vector3(-0.02 - 0.12 * q, 0.08 * q, 0.12)], U.TEAMG, UP, true)
	for sy: float in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(-0.1, sy * 0.0405, 0.05), Vector3(0.06, sy * 0.0405, 0.05), Vector3(0.06, sy * 0.0405, 0.085), Vector3(-0.1, sy * 0.0405, 0.085)], U.TEAMG, Vector3(0, sy, 0), true)
	if float(a.get("hk", 1.0)) >= 2.0:   # the battery strap: at normal size it would cover the plate
		M.dline(pt, T, Vector3(-0.02, -0.042, 0.093), Vector3(-0.02, 0.042, 0.093), AMBER, UP)
	M.dpx(pt, T, Vector3(0.125, 0.0, 0.03), U.GL_SKY, FWD)
	# warhead slung under the frame
	L.cylf(pt, T, -0.08, 0.1, 0.035, -0.04, L.rp(Color8(96, 104, 76)), 6, {"edge": false}, 0.035)
	L.cylf(pt, T, 0.1, 0.17, 0.035, -0.04, L.rp(COPPER), 6, {"edge": false}, 0.008)
	L.rod(pt, T, Vector3(-0.1, 0.0, 0.08), Vector3(-0.13, 0.0, 0.2), 0.006, L.rp(U.DARK), 3)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var c := Vector3(sx * 0.17, sy * 0.19, 0.03)
			L.rod(pt, T, Vector3(sx * 0.04, sy * 0.03, 0.02), c, 0.012, L.rp(Color8(34, 36, 40)), 3)
			var ad := Vector3(sx * 0.13, sy * 0.16, 0.0).normalized()      # team tape along each arm, seen through the propeller discs
			var aw := Vector3(-ad.y, ad.x, 0.0) * 0.032
			var a0 := Vector3(sx * 0.055, sy * 0.05, 0.045)
			M.dpoly(pt, T, [a0 + aw, a0 + ad * 0.13 + aw, a0 + ad * 0.13 - aw, a0 - aw], U.TEAMG, UP, true)
			L.cylz(pt, T, c.x, c.y, 0.02, 0.07, 0.022, L.rp(U.STEEL_D), 6, {"edge": false})
			K.hdisc(pt, T, c + Vector3(0, 0, 0.075), 0.11, 2, sx + sy, false)
