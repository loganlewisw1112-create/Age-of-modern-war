## Art upgrade (2026-12-11): Overlord, upgraded (G14). Same layout as the current drawing: dark armoured flying fortress,
## pointed bow, side sponsons, four octagonal lift fans, swept mid wings with stores, pyramid bridge with a pad on the
## roof, twin fins, main turret forward, close-in guns, chin cannon.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const K = preload("upg_models2.gd")
const U6 = preload("upg_models6.gd")
const W = preload("upg_models12.gd")
const B = preload("upg_models13.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const OV := Color8(88, 92, 100)
const OV_D := Color8(64, 68, 76)
const OV_L := Color8(112, 116, 122)
const OV_K := Color8(40, 43, 48)
const AMBER := Color8(232, 176, 66)
const DZ := 4.0      # deck height
const SY := 11.8     # sponson centre line
const FY := 21.5     # fan centre line


static func _fan(S: Array, T: Dictionary, c: Vector3, r: float, s: float, ph: float) -> void:
	var pt := M.part(S, 0.9)
	L.cylz(pt, T, c.x, c.y, c.z - 3.2, c.z - 2.6, r * 0.82, L.rp(OV_K), 8, {}, r * 0.98)
	L.cylz(pt, T, c.x, c.y, c.z - 2.6, c.z + 2.4, r, L.rp(OV_D), 8)
	L.cylz(pt, T, c.x, c.y, c.z + 2.4, c.z + 2.75, r * 1.03, L.rp(OV), 8, {}, r * 0.95)
	L.cylz(pt, T, c.x, c.y, c.z + 0.9, c.z + 1.3, r * 1.008, L.rp(U.TEAMG), 8, {"edge": false, "team": true})
	L.cylz(pt, T, c.x, c.y, c.z - 0.2, c.z - 0.05, r * 1.008, L.rp(AMBER), 8, {"edge": false})
	L.cylz(pt, T, c.x, c.y, c.z - 1.6, c.z - 1.5, r * 1.006, L.rp(OV_K), 8, {"edge": false})
	var top := c + Vector3(0, 0, 2.77)
	var d: Array = []
	for k in 8:
		var an := TAU * (k + 0.5) / 8.0
		d.append(top + Vector3(cos(an), sin(an), 0) * r * 0.9)
		var p := c + Vector3(cos(an), sin(an), 0) * r * 1.0
		M.dline(pt, T, p + Vector3(0, 0, -2.5), p + Vector3(0, 0, 2.3), OV_K, Vector3(cos(an), sin(an), 0))
		for z: float in [-2.0, -1.0, 0.4, 1.9]:
			var a2 := TAU * k / 8.0
			M.dpx(pt, T, c + Vector3(cos(a2) * r * 0.935, sin(a2) * r * 0.935, z), U.RIVET, Vector3(cos(a2), sin(a2), 0))
	M.dpoly(pt, T, d, Color8(22, 24, 28), UP)
	for k in 4:
		var an := PI * 0.25 * k
		M.dline(pt, T, top + Vector3(cos(an), sin(an), 0.03) * r * 0.9, top - Vector3(cos(an), sin(an), -0.03) * r * 0.9, U.STEEL_D, UP)
	K.hdisc(pt, T, top + Vector3(0, 0, 0.02), r * 0.86, 7, ph, false)
	L.cylz(pt, T, c.x, c.y, top.z, top.z + 0.7, r * 0.17, L.rp(U.STEEL_D), 10, {"edge": false}, r * 0.08)
	U6.circle(pt, T, top + Vector3(0, 0, 0.04), r * 0.5, Color8(60, 64, 70), 20)
	# outer marker bar with lamps, access hatch on the shroud
	var ob := c + Vector3(0, s * r * 0.96, 2.78)
	M.dpoly(pt, T, [ob + Vector3(-2.4, -0.25, 0), ob + Vector3(2.4, -0.25, 0), ob + Vector3(2.4, 0.25, 0), ob + Vector3(-2.4, 0.25, 0)], U.TEAMG, UP, true)
	M.dline(pt, T, ob + Vector3(-2.9, s * 0.35, 0), ob + Vector3(2.9, s * 0.35, 0), AMBER, UP)
	M.dpx(pt, T, c + Vector3(0, s * r * 0.94, 1.9), U.RED if s < 0.0 else U.GREEN, Vector3(0, s, 0))
	U._rect(pt, T, [c + Vector3(1.0, s * r * 0.93, 0.2), c + Vector3(-1.0, s * r * 0.93, 0.2), c + Vector3(-1.0, s * r * 0.93, -1.3), c + Vector3(1.0, s * r * 0.93, -1.3)], OV_K, Vector3(0, s, 0))


static func overlord(S: Array, T: Dictionary, a := {}) -> void:
	var pt := M.part(S, 1)
	var sk: Array = L.rp(OV)
	var dk: Array = L.rp(OV_D)
	# ---- main hull: hexagonal section, pointed bow, squared stern
	M.loft(pt, T, [[31.0, U6.hexs(0.35, 2.9, 0.45, 0.8, 0.6)], [26.0, U6.hexs(3.4, 2.5, 1.3, 0.82, 0.6)], [20.0, U6.hexs(7.2, 2.1, 1.9, 0.85, 0.62)],
		[12.0, U6.hexs(10.0, 2.0, 2.0, 0.85, 0.62)], [-28.0, U6.hexs(10.0, 2.0, 2.0, 0.85, 0.62)], [-33.0, U6.hexs(8.2, 2.3, 1.6, 0.85, 0.7)]], sk)
	M.dpoly(pt, T, [Vector3(-33.02, -6.9, 3.9), Vector3(-33.02, 6.9, 3.9), Vector3(-33.02, 5.7, 0.7), Vector3(-33.02, -5.7, 0.7)], OV_K, Vector3(-1, 0, 0))
	# ---- side sponsons with pointed prows; they carry the fan arms and wing roots
	for s: float in [-1.0, 1.0]:
		var nl := Vector3(0, s, 0)
		var sp := M.part(S, 0.95)
		M.loft(sp, T, [[32.0, U6.hexs(0.25, 1.5, 0.3, 0.7, 0.6, s * SY)], [26.0, U6.hexs(2.2, 1.5, 1.2, 0.75, 0.6, s * SY)], [19.0, U6.hexs(3.4, 1.5, 1.5, 0.8, 0.6, s * SY)],
			[-26.0, U6.hexs(3.4, 1.5, 1.5, 0.8, 0.6, s * SY)], [-30.0, U6.hexs(2.2, 1.6, 1.1, 0.8, 0.6, s * SY)]], dk)
		var sz := 3.02
		for i in 11:
			M.dline(sp, T, Vector3(18.0 - i * 4.2, s * (SY - 2.6), sz), Vector3(18.0 - i * 4.2, s * (SY + 2.6), sz), OV_K, UP)
		U._rivets(sp, T, Vector3(18.0, s * (SY + 2.3), sz), Vector3(-25.0, s * (SY + 2.3), sz), 44, UP)
		for i in 16:      # flank ports
			var px := 17.0 - i * 2.7
			M.dline(sp, T, Vector3(px, s * (SY + 3.15), 1.9), Vector3(px - 0.8, s * (SY + 3.15), 1.9), U.GL_DEEP if i % 4 else U.GL_SKY, Vector3(0, s, 0.3))
		M.dline(sp, T, Vector3(19.0, s * (SY + 3.42), 1.52), Vector3(-26.0, s * (SY + 3.42), 1.52), OV_K, nl)
		M.dline(sp, T, Vector3(18.0, s * (SY + 3.1), 0.8), Vector3(-25.0, s * (SY + 3.1), 0.8), AMBER.darkened(0.2), Vector3(0, s, -0.4))
		# fan arms and fans
		for e: Array in [[13.0, 0.4], [-20.0, 1.3]]:
			var fx := float(e[0])
			L.bx(sp, T, fx - 2.6, fx + 2.6, minf(s * (SY + 2.6), s * (FY - 5.6)), maxf(s * (SY + 2.6), s * (FY - 5.6)), 0.6, 2.9, sk, Vector3(0.5, 0.5, 0.0))
			M.dline(sp, T, Vector3(fx, s * (SY + 2.8), 2.92), Vector3(fx, s * (FY - 5.8), 2.92), OV_K, UP)
			U._rivets(sp, T, Vector3(fx + 1.6, s * (SY + 2.9), 2.92), Vector3(fx + 1.6, s * (FY - 5.9), 2.92), 5, UP)
			_fan(S, T, Vector3(fx, s * FY, 1.0), 6.6, s, float(e[1]) + s)
		# ---- wing: swept, team panel, control surfaces, stores underneath
		var wg := M.part(S, 1.05)
		var Wn: Array = U6.foil(wg, T, Vector3(5.5, s * (SY + 2.4), 3.0), Vector3(-9.0, s * (SY + 2.4), 3.0), Vector3(-2.5, s * 26.5, 3.3), Vector3(-8.5, s * 26.5, 3.3), UP, 0.9, 0.35, sk, L.rp(OV_L))
		U6.fpanel(wg, T, Wn, 0.3, 0.62, 0.22, 0.6)
		U6.controls(wg, T, Wn, [0.08, 0.5, 0.94], [], 1.0)
		for u: float in [0.2, 0.45, 0.7, 0.9]:
			M.dline(wg, T, U6.fo(Wn, u, 0.05), U6.fo(Wn, u, 0.7), OV_K, UP)
		M.dline(wg, T, U6.fo(Wn, 0.03, 0.3), U6.fo(Wn, 0.97, 0.3), OV_K, UP)
		U._rivets(wg, T, U6.fo(Wn, 0.05, 0.16), U6.fo(Wn, 0.95, 0.16), 16, UP)
		for i in 4:
			M.dline(wg, T, U6.fo(Wn, 0.72 + i * 0.04, 0.36), U6.fo(Wn, 0.72 + i * 0.04, 0.5), U.STENCIL, UP)
		M.dpx(wg, T, U6.fo(Wn, 1.0, 0.3) + Vector3(0, s * 0.1, 0), U.RED if s < 0.0 else U.GREEN, nl)
		var st := M.part(S, 0.85)
		var yb := s * (SY + 2.4)
		for e: Array in [[0.42, 0.55]]:
			var py := lerpf(yb, s * 26.5, float(e[0]))
			L.bx(st, T, -3.6, -1.6, py - 0.18, py + 0.18, 1.9, 2.9, L.rp(OV_K))
			B.rocket_pod(st, T, -1.0, py, 1.3, 4.4, 0.85, Color8(96, 100, 80))
		for e: Array in [[0.18, 1.6], [0.28, 1.6], [0.62, 1.9], [0.72, 1.9]]:
			var py := lerpf(yb, s * 26.5, float(e[0]))
			L.bx(st, T, -3.2, -1.4, py - 0.1, py + 0.1, float(e[1]) + 0.3, 2.9, L.rp(OV_K))
			W.missile(st, T, 0.6, py, float(e[1]), 5.0, 0.3, U.RED)
		W.missile(st, T, -1.6, s * 26.9, 3.2, 6.0, 0.26, U.WHITE)
		# ---- fin: canted outward, team panel, sensor pod on the tip
		var fn := M.part(S, 1.4)
		var Fw: Array = U6.foil(fn, T, Vector3(-19.0, s * 7.6, DZ), Vector3(-30.5, s * 7.6, DZ), Vector3(-27.0, s * 10.0, 15.0), Vector3(-32.0, s * 10.0, 15.0), Vector3.ZERO, 0.9, 0.36, L.rp(OV_D), L.rp(OV_L))
		for sd: float in [1.0, -1.0]:
			var fnl: Vector3 = (Fw[4] as Vector3) * sd
			U6.fpanel(fn, T, Fw, 0.22, 0.84, 0.2, 0.58, sd)
			M.dline(fn, T, U6.fo(Fw, 0.04, 0.72, sd), U6.fo(Fw, 0.97, 0.72, sd), OV_K, fnl)
			M.dline(fn, T, U6.fo(Fw, 0.5, 0.72, sd), U6.fo(Fw, 0.5, 1.0, sd), OV_K, fnl)
			M.dline(fn, T, U6.fo(Fw, 0.12, 0.05, sd), U6.fo(Fw, 0.12, 0.7, sd), OV_K, fnl)
			U._rivets(fn, T, U6.fo(Fw, 0.05, 0.12, sd), U6.fo(Fw, 0.95, 0.12, sd), 14, fnl)
			for i in 5:
				M.dline(fn, T, U6.fo(Fw, 0.03 + i * 0.03, 0.62, sd), U6.fo(Fw, 0.03 + i * 0.03, 0.68, sd), U.STEEL, fnl)
			for i in 3:
				M.dline(fn, T, U6.fo(Fw, 0.07, 0.3 + i * 0.04, sd), U6.fo(Fw, 0.12, 0.3 + i * 0.04, sd), U.STENCIL, fnl)
		L.cylf(fn, T, -31.0, -26.5, 0.55, 15.4, L.rp(OV_K), 8, {}, 0.55, s * 10.5)
		L.cylf(fn, T, -26.5, -25.7, 0.55, 15.4, L.rp(U.STEEL_D), 8, {}, 0.2, s * 10.5)
		M.dpx(fn, T, Vector3(-26.15, s * 10.1, 15.4), U.GL_SKY, FWD)
		L.rod(fn, T, Vector3(-29.0, s * 10.1, 15.9), Vector3(-29.6, s * 10.1, 17.6), 0.06, L.rp(OV_K), 3)
		# ---- deck edge: rails, team stripe, lamps, mooring points
		U6.rail(pt, T, Vector3(19.0, s * 6.3, DZ), Vector3(11.0, s * 8.4, DZ), 1.0)
		U6.rail(pt, T, Vector3(-11.0, s * 8.4, DZ), Vector3(-18.0, s * 8.4, DZ), 1.0)
		M.dpoly(pt, T, [Vector3(-9.5, s * 7.1, DZ + 0.03), Vector3(-18.0, s * 7.1, DZ + 0.03), Vector3(-18.0, s * 8.0, DZ + 0.03), Vector3(-9.5, s * 8.0, DZ + 0.03)], U.TEAMG, UP, true)
		for i in 12:
			M.dline(pt, T, Vector3(18.0 - i * 4.0, s * 8.25, DZ + 0.03), Vector3(17.0 - i * 4.0, s * 8.25, DZ + 0.03), AMBER, UP)
		for i in 14:
			var px := 10.0 - i * 2.8
			M.dline(pt, T, Vector3(px, s * 9.3, 3.1), Vector3(px - 0.9, s * 9.3, 3.1), U.GL_DEEP if i % 3 else U.GL_SKY, Vector3(0, s, 0.6))
		# ---- deck fittings each side: missile cells, team panel, hatches, vents, lockers, side gun, close-in gun
		U6.vls(pt, T, 5.2, (2.6 if s > 0.0 else -6.5), DZ, 3, 3, 1.3)
		M.dpoly(pt, T, [Vector3(14.4, s * 1.6, DZ + 0.03), Vector3(10.4, s * 1.6, DZ + 0.03), Vector3(10.4, s * 6.4, DZ + 0.03), Vector3(14.4, s * 6.4, DZ + 0.03)], U.TEAMG, UP, true)
		U._rect(pt, T, [Vector3(14.4, s * 1.6, DZ + 0.035), Vector3(10.4, s * 1.6, DZ + 0.035), Vector3(10.4, s * 6.4, DZ + 0.035), Vector3(14.4, s * 6.4, DZ + 0.035)], OV_K, UP)
		U6.hatch(pt, T, Vector3(2.5, s * 7.2, DZ + 0.03), 0.8, 0.6)
		U6.hatchr(pt, T, Vector3(-19.5, s * 4.0, DZ + 0.03), 0.7)
		U6.vent(pt, T, Vector3(-21.5, s * 5.6, DZ + 0.03), 0.5)
		U6.vent(pt, T, Vector3(16.5, s * 5.0, DZ + 0.03), 0.45)
		U6.locker(pt, T, -24.5, -22.0, minf(s * 3.0, s * 5.2), maxf(s * 3.0, s * 5.2), DZ, 1.1, OV_D)
		U6.raft(pt, T, Vector3(-10.2, s * 6.2, DZ + 0.4))
		U6.bollards(pt, T, Vector3(21.5, s * 4.2, DZ))
		U6.ciws(S, T, Vector3(22.5, s * SY, 2.9), s * 0.35, 1.6)
		U6.turret(S, T, Vector3(-13.0, s * SY, 3.0), 1.5, s * 1.35, 3.6, 1.5)
		U6.turret(S, T, Vector3(-25.0, s * 4.6, DZ), 1.7, PI - s * 0.4, 4.2, 1.6)
		L.bx(pt, T, 7.6, 9.2, minf(s * (SY - 1.2), s * (SY + 0.6)), maxf(s * (SY - 1.2), s * (SY + 0.6)), 3.0, 4.1, L.rp(Color8(96, 100, 80)))
		M.dline(pt, T, Vector3(9.22, s * (SY - 1.0), 3.6), Vector3(9.22, s * (SY + 0.4), 3.6), U.HAZ, FWD)
		# ---- engines: two a side at the stern
		for ey: float in [2.2, 5.0]:
			U6.nozzle(S, T, -33.0, s * ey, 2.3, 1.15, 2.4, 0.7)
	# ---- deck plating, centre line, fore-deck markings
	U6.plating(pt, T, -32.0, 19.0, -8.2, 8.2, DZ + 0.02, 4.0, OV_K)
	M.dline(pt, T, Vector3(28.0, 0.0, DZ - 0.6), Vector3(20.0, 0.0, DZ + 0.03), OV_K, UP)
	for sd: float in [-1.0, 1.0]:
		M.dline(pt, T, Vector3(29.5, sd * 0.6, 3.3), Vector3(20.0, sd * 6.0, DZ + 0.02), OV_K, UP)
	U6.hatchc(pt, T, Vector3(23.5, 0.0, DZ - 0.25), 0.8, 0.65)
	U6.monitor(pt, T, Vector3(27.5, 0.0, 3.4), 0.0)
	# ---- main turret forward, second turret aft of the bridge
	U6.turret(S, T, Vector3(18.0, 0.0, DZ), 3.0, 0.0, 8.0, 2.0)
	U6.turret(S, T, Vector3(-14.5, 0.0, DZ), 2.4, PI, 6.0, 1.9)
	# ---- chin cannon under the bow
	var ch := M.part(S, 0.7)
	L.cylz(ch, T, 22.0, 0.0, -0.9, 0.3, 1.5, L.rp(OV_K), 10)
	L.bx(ch, T, 21.0, 24.2, -1.1, 1.1, -1.9, -0.7, dk, Vector3(0.5, 0.2, 0.15))
	for k in 3:
		var an := TAU * k / 3.0 + 0.5
		L.rod(ch, T, Vector3(24.0, cos(an) * 0.34, -1.3 + sin(an) * 0.34), Vector3(29.2, cos(an) * 0.34, -1.3 + sin(an) * 0.34), 0.17, L.rp(Color8(30, 32, 36)), 6)
	for bx2: float in [25.6, 27.4, 29.0]:
		L.cylf(ch, T, bx2, bx2 + 0.25, 0.6, -1.3, L.rp(U.STEEL_D), 8, {"edge": false}, 0.6)
	L.cylf(ch, T, 19.4, 21.0, 0.8, -1.3, L.rp(Color8(96, 100, 80)), 8, {}, 0.8, 1.5)     # ammunition drum
	# ---- bridge: two-tier pyramid, window band, roof pad, mast, radars
	var br := M.part(S, 1.8)
	L.bx(br, T, -10.0, 5.0, -6.6, 6.6, DZ, DZ + 3.4, L.rp(OV_L), Vector3(3.2, 2.4, 2.6))
	L.bx(br, T, -6.6, 1.2, -3.8, 3.8, DZ + 3.4, DZ + 6.2, L.rp(OV_L), Vector3(1.3, 0.8, 0.8))
	var z1 := DZ + 6.22
	U6.windows(br, T, Vector3(0.27, -2.7, z1 - 0.5), Vector3(0.27, 2.7, z1 - 0.5), Vector3(0.6, 0.0, -1.3), 5, Vector3(-3, 0, z1 - 1))
	for sd: float in [-1.0, 1.0]:
		U6.windows(br, T, Vector3(-0.6, sd * 3.2, z1 - 0.5), Vector3(-5.2, sd * 3.2, z1 - 0.5), Vector3(0.0, sd * 0.38, -1.3), 4, Vector3(-3, 0, z1 - 1))
		# lower tier: doors, ladders, searchlights, panel seams
		M.dline(br, T, Vector3(3.3, sd * 5.2, DZ + 1.7), Vector3(-8.4, sd * 5.2, DZ + 1.7), OV_K, Vector3(0, sd, 0.6))
		U._rect(br, T, [Vector3(-2.0, sd * 6.3, DZ + 0.4), Vector3(-3.4, sd * 6.3, DZ + 0.4), Vector3(-3.4, sd * 4.9, DZ + 2.2), Vector3(-2.0, sd * 4.9, DZ + 2.2)], OV_K, Vector3(0, sd, 0.6))
		M.dpx(br, T, Vector3(-2.3, sd * 5.6, DZ + 1.3), U.STEEL, Vector3(0, sd, 0.6))
		for i in 6:
			M.dline(br, T, Vector3(-6.0 - i * 0.02, sd * (6.2 - i * 0.37), DZ + 0.5 + i * 0.5), Vector3(-6.8, sd * (6.2 - i * 0.37), DZ + 0.5 + i * 0.5), U.STEEL, Vector3(0, sd, 0.6))
		for i in 5:
			M.dline(br, T, Vector3(1.4 - i * 0.5, sd * 5.6, DZ + 1.3), Vector3(1.4 - i * 0.5, sd * 5.0, DZ + 2.1), U.HOLE, Vector3(0, sd, 0.6))
		L.cylz(br, T, 1.6, sd * 4.2, DZ + 3.4, DZ + 4.0, 0.3, L.rp(U.STEEL_D), 8, {"edge": false})
		M.dpx(br, T, Vector3(1.92, sd * 4.2, DZ + 3.8), U.HOT, FWD)
		U6.rail(br, T, Vector3(1.6, sd * 3.95, DZ + 3.4), Vector3(-7.4, sd * 3.95, DZ + 3.4), 0.9)
	# roof: team pad with landing circle, mast with yard, radar bar, dome, whip aerials
	M.dpoly(br, T, U6.q4(-0.6, -5.4, -2.8, 2.8, z1), U.TEAMG, UP, true)
	U6.circle(br, T, Vector3(-3.0, 0.0, z1 + 0.01), 1.9, Color8(150, 226, 240), 24)
	M.dline(br, T, Vector3(-2.2, -0.6, z1 + 0.01), Vector3(-3.8, -0.6, z1 + 0.01), Color8(150, 226, 240), UP)
	M.dline(br, T, Vector3(-2.2, 0.6, z1 + 0.01), Vector3(-3.8, 0.6, z1 + 0.01), Color8(150, 226, 240), UP)
	M.dline(br, T, Vector3(-3.0, -0.6, z1 + 0.01), Vector3(-3.0, 0.6, z1 + 0.01), Color8(150, 226, 240), UP)
	var ms := M.part(S, 2.2)
	L.cylz(ms, T, -7.6, 0.0, DZ + 3.4, DZ + 12.5, 0.32, L.rp(OV_D), 8, {"edge": false}, 0.16)
	L.beam(ms, T, Vector3(-7.6, -3.2, DZ + 9.6), Vector3(-7.6, 3.2, DZ + 9.6), 0.25, 0.25, L.rp(OV_D))
	L.bx(ms, T, -7.9, -7.3, -2.4, 2.4, DZ + 10.6, DZ + 11.5, L.rp(OV_L), Vector3(0.0, 0.0, 0.3))
	L.cylz(ms, T, -7.6, 0.0, DZ + 12.5, DZ + 13.4, 0.7, L.rp(U.WHITE), 10, {"edge": false}, 0.3)
	for sd: float in [-1.0, 1.0]:
		L.rod(ms, T, Vector3(-7.6, sd * 3.1, DZ + 9.6), Vector3(-7.9, sd * 3.3, DZ + 13.0), 0.04, L.rp(OV_K), 3)
		U6.cable(ms, T, Vector3(-7.6, sd * 3.0, DZ + 9.6), Vector3(-4.0, sd * 3.5, DZ + 6.2), 0.25, OV_K, 6)
		M.dpx(ms, T, Vector3(-7.6, sd * 3.25, DZ + 9.8), U.RED if sd < 0.0 else U.GREEN, UP)
	M.dpx(ms, T, Vector3(-7.6, 0.0, DZ + 13.45), U.RED, UP)
	# engine deck aft of the bridge: intakes, exhaust grilles, uptake
	var ed := M.part(S, 1.5)
	L.bx(ed, T, -31.0, -27.0, -5.6, 5.6, DZ, DZ + 1.6, L.rp(OV_D), Vector3(0.6, 0.2, 0.5))
	for i in 9:
		M.dline(ed, T, Vector3(-27.5, -4.0 + i * 1.0, DZ + 1.62), Vector3(-30.6, -4.0 + i * 1.0, DZ + 1.62), U.HOLE, UP)
	for sd: float in [-1.0, 1.0]:
		M.dpoly(ed, T, [Vector3(-26.95, sd * 1.2, DZ + 0.3), Vector3(-26.95, sd * 4.4, DZ + 0.3), Vector3(-27.4, sd * 4.2, DZ + 1.4), Vector3(-27.4, sd * 1.3, DZ + 1.4)], U.HOLE, FWD)
		U6.pipe(ed, T, [Vector3(-19.0, sd * 2.2, DZ + 0.3), Vector3(-26.5, sd * 2.2, DZ + 0.3)], 0.16, U.STEEL_D)
