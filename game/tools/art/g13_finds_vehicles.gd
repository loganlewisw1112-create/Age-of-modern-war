extends "res://tools/art/g13_finds.gd"
## G13 DISC-R1 and IND-R1 - the three Human A machines that carry what a dig gives, each with its working cycle:
## the quartz splitter-loader, the cask carrier (for finds of unknown nature) and the spoil ejector truck.
## Local metres: x forward, y right, z up. Sources and sizes: docs/g13/materials/MATERIALS.md and docs/g13/spoil/SPOIL.md.
const BODY := Color8(214, 112, 38)
const FRAME := Color8(60, 64, 68)
const BED := Color8(92, 88, 80)
const CHROME := Color8(196, 204, 208)
const CASK := Color8(226, 206, 60)
const QZ := Color8(222, 230, 230)


static func lb(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, c: Color, ti := Vector3.ZERO) -> void:
	SH.bx(pt, T, a.x, b.x, a.y, b.y, a.z, b.z, SH.rp(c), ti)


static func ram(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r := 0.09) -> void:
	var m = a.lerp(b, 0.55)
	SH.rod(pt, T, a, m, r * 1.5, SH.rp(FRAME))
	SH.rod(pt, T, m, b, r, SH.rp(CHROME))


static func cab(pt: Dictionary, T: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	lb(pt, T, Vector3(x0, y0, z0), Vector3(x1, y1, z1), Color8(66, 72, 80))
	lb(pt, T, Vector3(x0 - 0.05, y0 - 0.05, z1), Vector3(x1 + 0.05, y1 + 0.05, z1 + 0.14), BODY)
	var zm = lerpf(z0, z1, 0.35)
	SH.glass(pt, T, Vector3(x1 + 0.02, y0 + 0.1, z1 - 0.08), Vector3(x1 + 0.02, y1 - 0.1, z1 - 0.08), Vector3(x1 + 0.02, y1 - 0.1, zm), Vector3(x1 + 0.02, y0 + 0.1, zm), Vector3(1, 0, 0))
	for s in [[y0 - 0.02, -1.0], [y1 + 0.02, 1.0]]:
		SH.glass(pt, T, Vector3(x0 + 0.15, s[0], z1 - 0.08), Vector3(x1 - 0.1, s[0], z1 - 0.08), Vector3(x1 - 0.1, s[0], zm), Vector3(x0 + 0.15, s[0], zm), Vector3(0, s[1], 0))


static func team(pt: Dictionary, T: Dictionary, x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	for s in [-1.0, 1.0]:
		M.dpoly(pt, T, [Vector3(x0, s * y, z0), Vector3(x1, s * y, z0), Vector3(x1, s * y, z1), Vector3(x0, s * y, z1)], Color8(120, 120, 130), Vector3(0, s, 0), true)


static func rubble(pt: Dictionary, T: Dictionary, x0: float, x1: float, hw: float, z: float, h: float, cols: Array, n: int, seed := 1) -> void:
	if x1 - x0 < 0.15 or h < 0.05:
		return
	lb(pt, T, Vector3(x0, -hw, z), Vector3(x1, hw, z + h * 0.62), cols[0], Vector3(0.25, 0.25, 0.3))
	for i in n:
		var u = float(ST.hs(i, seed) % 100) / 100.0
		var v = float(ST.hs(i, seed + 7) % 100) / 100.0 * 2.0 - 1.0
		var s = 0.22 + 0.16 * float(ST.hs(i, seed + 3) % 3)
		var x = lerpf(x0 + s, x1 - s, u)
		var top = z + h * (0.62 + 0.3 * (1.0 - v * v)) + 0.05 * (i % 3)
		lb(pt, T, Vector3(x - s, v * (hw - s) - s, top - 0.42), Vector3(x + s, v * (hw - s) + s, top), (cols[i % cols.size()] as Color).lightened(0.04 * (i % 3)), Vector3(s * 0.5, s * 0.5, s * 0.5))


# ------------------------------------------------------------------ 1. spoil ejector truck, 10.2 x 3.0 x 2.6 m, 30 t
## push 0..1 plate travel to the rear, gate 0..1 tailgate swung down, load 0..1 fill, steer = bend at the hinge (rad)
static func ejector(S: Array, T: Dictionary, push := 0.0, gate := 0.0, load := 1.0, steer := 0.0) -> void:
	var pt = M.part(S, 1)
	var F2 = M.sub(T, Vector3(1.35, 0, 0), steer)
	lb(pt, F2, Vector3(0.75, -1.35, 0.6), Vector3(3.75, 1.35, 1.65), BODY, Vector3(0.35, 0.0, 0.1))
	lb(pt, F2, Vector3(2.75, -1.0, 1.65), Vector3(3.45, 1.0, 1.72), FRAME)
	for i in 5:
		M.dline(pt, F2, Vector3(3.78, -0.9 + 0.45 * i, 0.75), Vector3(3.6, -0.9 + 0.45 * i, 1.5), FRAME, Vector3(1, 0, 0))
	cab(pt, F2, 1.15, 2.45, -1.35, -0.1, 1.65, 2.46)
	SH.cylz(pt, F2, 1.35, 0.95, 1.65, 2.3, 0.13, SH.rp(FRAME), 8)
	for y in [-1.05, 1.05]:
		lb(pt, F2, Vector3(3.66, y - 0.16, 1.2), Vector3(3.8, y + 0.16, 1.45), LAMP)
	team(pt, F2, 0.9, 1.1, 1.37, 0.8, 1.5)
	lb(pt, T, Vector3(0.95, -0.55, 0.75), Vector3(2.2, 0.55, 1.2), FRAME)
	SH.cylz(pt, T, 1.35, 0.0, 0.6, 1.5, 0.2, SH.rp(YEL), 8)
	# body: floor and two sides, open to the rear; it never lifts
	lb(pt, T, Vector3(-4.9, -0.7, 0.75), Vector3(1.0, 0.7, 1.0), FRAME)
	lb(pt, T, Vector3(-5.0, -1.45, 1.0), Vector3(0.95, 1.45, 1.14), BED)
	for s in [-1.0, 1.0]:
		lb(pt, T, Vector3(-5.0, s * 1.36 - 0.09, 1.14), Vector3(0.95, s * 1.36 + 0.09, 2.45), BED)
		lb(pt, T, Vector3(-5.0, s * 1.4 - 0.12, 2.4), Vector3(0.95, s * 1.4 + 0.12, 2.52), BODY)
		for i in 5:
			M.dline(pt, T, Vector3(-4.4 + 1.2 * i, s * 1.47, 1.1), Vector3(-4.4 + 1.2 * i, s * 1.47, 2.4), BED.darkened(0.35), Vector3(0, s, 0))
	lb(pt, T, Vector3(0.8, -1.3, 1.14), Vector3(0.95, 1.3, 1.9), FRAME)
	var px = lerpf(0.35, -4.75, push)
	for k in 3:      # the three-stage ram that drives the plate
		var a = lerpf(0.8, px, k / 3.0)
		var b = lerpf(0.8, px, (k + 1) / 3.0)
		SH.cylf(pt, T, minf(a, b), maxf(a, b) + 0.02, 0.24 - 0.05 * k, 1.6, SH.rp(YEL if k == 0 else CHROME), 8)
	lb(pt, T, Vector3(px - 0.14, -1.26, 1.15), Vector3(px, 1.26, 2.42), Color8(196, 160, 50))
	rubble(pt, T, -4.85, px - 0.16, 1.2, 1.14, 1.75 * clampf(load, 0.0, 1.0), ST.ROCKS, int(18.0 * clampf(load * (1.0 - push), 0.0, 1.0)), 4)
	var G2 = M.sub(T, Vector3(-5.0, 0, 1.1), 0.0, 0.0)
	var ga = gate * PI * 0.62
	var up = Vector3(-sin(ga), 0.0, cos(ga)) * 1.25
	M.dpoly(pt, G2, [Vector3(-0.02, -1.42, 0), Vector3(-0.02, 1.42, 0), Vector3(-0.02, 1.42, 0) + up, Vector3(-0.02, -1.42, 0) + up], BED.lightened(0.12), Vector3.ZERO)
	SH.beam(pt, G2, Vector3(-0.05, 0, 0) + up * 0.02, Vector3(-0.05, 0, 0) + up, 2.84, 0.1, SH.rp(BED.lightened(0.08)))
	for s in [-1.0, 1.0]:
		SH.wheel(S, T, -2.9, s * 1.18, 0.86, 0.6)
		SH.wheel(S, F2, 2.05, s * 1.18, 0.86, 0.6)
		lb(pt, T, Vector3(-5.03, s * 1.2 - 0.12, 0.8), Vector3(-4.95, s * 1.2 + 0.12, 0.96), RED)


# ------------------------------------------------------------------ 2. quartz splitter-loader, 8.0 x 2.2 x 2.3 m, 8 t hopper
## wedge 0..1 how deep the splitter wedge is driven, arms = turn of the gathering arms (0..1), load 0..1, belt = belt phase
static func splitter(S: Array, T: Dictionary, wedge := 0.0, arms := 0.0, load := 0.5, belt := 0.0, reach := 1.0) -> void:
	SH.tracks(S, T, -3.0, 2.0, 0.86, 0.42, 0.78)
	var pt = M.part(S, 1)
	lb(pt, T, Vector3(-2.9, -0.66, 0.4), Vector3(1.9, 0.66, 0.85), FRAME)
	lb(pt, T, Vector3(-1.2, -1.08, 0.85), Vector3(1.0, -0.42, 1.45), BODY, Vector3(0.1, 0.1, 0.0))
	cab(pt, T, 0.0, 1.0, -1.08, -0.42, 1.45, 2.15)
	team(pt, T, -1.0, -0.8, 1.1, 0.9, 1.35)
	lb(pt, T, Vector3(-1.2, 0.42, 0.85), Vector3(0.9, 1.08, 1.4), BODY, Vector3(0.1, 0.1, 0.0))
	# chain belt: up the middle from the apron to the hopper
	var b0 = Vector3(2.5, 0, 0.3)
	var b1 = Vector3(-1.4, 0, 1.95)
	SH.beam(pt, T, b0, b1, 0.72, 0.16, SH.rp(Color8(48, 48, 46)))
	for s in [-1.0, 1.0]:
		SH.beam(pt, T, b0 + Vector3(0, s * 0.38, 0.1), b1 + Vector3(0, s * 0.38, 0.1), 0.06, 0.2, SH.rp(BODY))
	for i in 9:
		var t = (i + fposmod(belt, 1.0)) / 9.0
		var p = b0.lerp(b1, t) + Vector3(0, 0, 0.1)
		M.dline(pt, T, p + Vector3(0, -0.34, 0.02), p + Vector3(0, 0.34, 0.02), Color8(120, 118, 108), Vector3(0, 0, 1))
		if load > 0.02 and i % 2 == 0:
			lb(pt, T, p + Vector3(-0.17, -0.2, 0.0), p + Vector3(0.17, 0.16, 0.3), QZ, Vector3(0.08, 0.08, 0.08))
	# apron with two gathering arms that sweep rock onto the belt
	M.dpoly(pt, T, [Vector3(3.5, -1.1, 0.06), Vector3(3.5, 1.1, 0.06), Vector3(2.2, 0.7, 0.45), Vector3(2.2, -0.7, 0.45)], Color8(120, 118, 110), Vector3.ZERO)
	for s in [-1.0, 1.0]:
		lb(pt, T, Vector3(2.2, s * 1.02 - 0.08, 0.05), Vector3(3.4, s * 1.02 + 0.08, 0.5), BODY)
		var a = TAU * arms * s + (0.0 if s > 0.0 else PI)
		var c = Vector3(2.75, s * 0.55, 0.36)
		SH.cylz(pt, T, c.x, c.y, 0.2, 0.42, 0.26, SH.rp(FRAME), 10)
		SH.beam(pt, T, c + Vector3(0.18 * cos(a), 0.18 * sin(a), 0.06), c + Vector3(0.18 * cos(a) + 0.42, 0.18 * sin(a) - s * 0.36, 0.0), 0.12, 0.14, SH.rp(YEL))
	# hopper: the unloading belt runs under it to the rear
	lb(pt, T, Vector3(-4.0, -0.95, 1.0), Vector3(-1.4, 0.95, 1.12), BED)
	for s in [-1.0, 1.0]:
		lb(pt, T, Vector3(-4.0, s * 0.95 - 0.06, 1.1), Vector3(-1.4, s * 0.95 + 0.06, 1.95), BODY)
	lb(pt, T, Vector3(-4.03, -0.95, 1.1), Vector3(-3.95, 0.95, 1.6), BODY)
	rubble(pt, T, -3.9, -1.5, 0.86, 1.12, 1.15 * load, [QZ, Color8(204, 212, 210), Color8(236, 238, 234)], int(14.0 * load), 6)
	# boom with the splitter: a drill beside a wedge set, both on one head
	var hp = Vector3(1.6, 0.74, 1.3)
	var el = hp + Vector3(1.25 * reach, 0.0, 1.0)
	var hd = el + Vector3(1.15 * reach, 0.0, -0.25)
	SH.beam(pt, T, hp, el, 0.24, 0.26, SH.rp(BODY))
	SH.beam(pt, T, el, hd, 0.2, 0.22, SH.rp(BODY))
	ram(pt, T, hp + Vector3(0.1, 0, -0.35), hp.lerp(el, 0.7), 0.08)
	lb(pt, T, hd + Vector3(-0.25, -0.2, -0.22), hd + Vector3(0.1, 0.2, 0.22), FRAME)
	SH.rod(pt, T, hd + Vector3(-0.5, -0.14, 0.0), hd + Vector3(0.62, -0.14, 0.0), 0.15, SH.rp(YEL), 8)
	SH.rod(pt, T, hd + Vector3(0.62, -0.14, 0.0), hd + Vector3(0.75 + 0.55 * wedge, -0.14, 0.0), 0.09, SH.rp(CHROME), 6)
	SH.rod(pt, T, hd + Vector3(-0.4, 0.2, 0.0), hd + Vector3(1.0 - 0.7 * wedge, 0.2, 0.0), 0.05, SH.rp(FRAME))


# ------------------------------------------------------------------ 3. cask carrier, 9.5 x 2.6 x 2.8 m, one cask
## lid 0..1 lifted off and set aside, blk 0..1 block hung on the crane (0 none), swing = crane yaw, saw = the saw frame is aboard
static func cask(S: Array, T: Dictionary, lid := 0.0, hook := Vector3(-1.3, 0.0, 3.1), blk := false, saw := true, wire := 0.0, has := true, col := PLATE) -> void:
	var pt = M.part(S, 1)
	lb(pt, T, Vector3(-4.7, -0.6, 0.72), Vector3(3.2, 0.6, 1.0), FRAME)
	lb(pt, T, Vector3(-4.75, -1.25, 1.0), Vector3(1.0, 1.25, 1.16), BED)
	lb(pt, T, Vector3(2.7, -1.25, 0.65), Vector3(4.7, 1.25, 1.55), BODY, Vector3(0.25, 0.0, 0.06))
	cab(pt, T, 2.75, 4.25, -1.2, 1.2, 1.55, 2.55)
	for y in [-0.95, 0.95]:
		lb(pt, T, Vector3(4.62, y - 0.18, 0.95), Vector3(4.76, y + 0.18, 1.2), LAMP)
	team(pt, T, 2.8, 3.0, 1.27, 0.8, 1.5)
	# crane between cab and bed: post, two arms, hook line
	SH.cylz(pt, T, 1.75, 0.0, 1.0, 2.0, 0.32, SH.rp(FRAME), 10)
	var base = Vector3(1.75, 0, 2.1)
	var fl = Vector2(hook.x - base.x, hook.y - base.y)
	var dir = fl.normalized()
	var tip = Vector3(hook.x, hook.y, maxf(hook.z + 0.55, 3.0))
	var kn = base + Vector3(dir.x, dir.y, 0) * fl.length() * 0.42 + Vector3(0, 0, 1.5)
	SH.beam(pt, T, base, kn, 0.28, 0.32, SH.rp(BODY))
	SH.beam(pt, T, kn, tip, 0.22, 0.24, SH.rp(BODY))
	ram(pt, T, base + Vector3(dir.x, dir.y, 0) * 0.25, base.lerp(kn, 0.62) + Vector3(dir.x, dir.y, 0) * 0.3, 0.08)
	M.dline(pt, T, tip, hook, Color8(20, 20, 20), Vector3.ZERO)
	SH.cylz(pt, T, hook.x, hook.y, hook.z - 0.1, hook.z + 0.08, 0.1, SH.rp(YEL), 6)
	# outriggers down while the crane works
	if blk or lid > 0.0:
		for s in [-1.0, 1.0]:
			lb(pt, T, Vector3(1.05, s * 1.55 - 0.3, 0.8), Vector3(1.3, s * 1.55 + 0.3, 0.98), FRAME)
			SH.rod(pt, T, Vector3(1.17, s * 1.8, 0.1), Vector3(1.17, s * 1.8, 0.95), 0.08, SH.rp(CHROME))
			lb(pt, T, Vector3(0.95, s * 1.8 - 0.22, 0.0), Vector3(1.4, s * 1.8 + 0.22, 0.1), FRAME)
	# the cask: thick wall, four clamps, bolted lid
	var c = Vector3(-1.3, 0, 0)
	SH.cylz(pt, T, c.x, c.y, 1.16, 1.3, 0.98, SH.rp(FRAME), 16)
	SH.cylz(pt, T, c.x, c.y, 1.3, 2.4, 0.86, SH.rp(CASK), 16)
	for z in [1.55, 2.1]:
		SH.cylz(pt, T, c.x, c.y, z, z + 0.09, 0.9, SH.rp(FRAME), 16)
	for i in 4:
		var a = PI * 0.25 + PI * 0.5 * i
		SH.beam(pt, T, c + Vector3(1.12 * cos(a), 1.12 * sin(a), 1.16), c + Vector3(0.88 * cos(a), 0.88 * sin(a), 2.05), 0.12, 0.12, SH.rp(RED))
	if lid > 0.0:
		var ring: Array = []
		for i in 16:
			ring.append(c + Vector3(0.62 * cos(TAU * i / 16.0), 0.62 * sin(TAU * i / 16.0), 2.415))
		M.dpoly(pt, T, ring, Color8(16, 16, 18), Vector3(0, 0, 1))
	var lc2 = c + Vector3(-2.15, 0, 0) * lid
	var lz = 2.4 - 1.22 * lid
	SH.cylz(pt, T, lc2.x, lc2.y, lz, lz + 0.22, 0.86, SH.rp(CASK.darkened(0.06)), 16)
	SH.cylz(pt, T, lc2.x, lc2.y, lz + 0.22, lz + 0.32, 0.18, SH.rp(FRAME), 8)
	if blk:
		lb(pt, T, hook + Vector3(-0.36, -0.36, -0.95), hook + Vector3(0.36, 0.36, -0.25), col)
		for q in [Vector2(-0.36, -0.36), Vector2(0.36, -0.36), Vector2(0.36, 0.36), Vector2(-0.36, 0.36)]:
			M.dline(pt, T, hook + Vector3(q.x, q.y, -0.25), hook, YEL, Vector3.ZERO)
	if saw:
		wire_saw(pt, M.sub(T, Vector3(-3.95, 0.0, 1.16), PI * 0.5), wire, false)
	for f in [3.7, -2.0, -3.4]:
		for s in [-1.0, 1.0]:
			SH.wheel(S, T, f, s * 1.05, 0.55, 0.42)


## Diamond wire saw: a frame with a drive wheel that slides back on a rail and keeps the loop tight; two small wheels turn the wire to
## the rock, where it runs through two drilled holes behind the block. loop = the wire is out and cutting.
static func wire_saw(pt: Dictionary, T: Dictionary, run: float, loop := true, cut := 0.0, face := 2.4) -> void:
	lb(pt, T, Vector3(-1.0, -0.4, 0.0), Vector3(0.9, 0.4, 0.14), FRAME)
	var dx = -0.5 - 0.35 * cut
	lb(pt, T, Vector3(dx - 0.3, -0.36, 0.14), Vector3(dx + 0.3, -0.06, 0.8), BODY)
	SH.cylr(pt, T, dx, 0.85, 0.0, 0.12, 0.48, SH.rp(YEL), 14)
	for k in 3:
		var a = TAU * run * 3.0 + TAU * k / 3.0
		M.dline(pt, T, Vector3(dx, 0.14, 0.85), Vector3(dx + 0.42 * cos(a), 0.14, 0.85 + 0.42 * sin(a)), FRAME, Vector3(0, 1, 0))
	lb(pt, T, Vector3(0.6, -0.12, 0.14), Vector3(0.74, 0.0, 1.7), FRAME)
	for z in [0.45, 1.55]:
		SH.cylr(pt, T, 0.68, z, 0.02, 0.12, 0.17, SH.rp(CHROME), 10)
	if loop:
		for z in [0.45, 1.55]:
			var n = 8
			for i in n:
				var u = (i + fposmod(run * 12.0, 1.0)) / float(n)
				M.dline(pt, T, Vector3(0.68, 0.1, z).lerp(Vector3(face, 0.1, z), i / float(n)), Vector3(0.68, 0.1, z).lerp(Vector3(face, 0.1, z), (i + 1) / float(n)), Color8(214, 200, 120), Vector3.ZERO)
				M.dpx(pt, T, Vector3(0.68, 0.1, z).lerp(Vector3(face, 0.1, z), u), Color8(255, 250, 210), Vector3.ZERO)
	for z in [0.43, 1.31]:
		M.dline(pt, T, Vector3(dx, 0.14, z), Vector3(0.68, 0.12, 0.4 if z < 1.0 else 1.6), Color8(214, 200, 120), Vector3.ZERO)


# ------------------------------------------------------------------ working pictures: a drive with a face, one step per picture
static var STEP := 0
static var MACH := "splitter"


static func step_scene(mach: String, step: int, kind: String) -> Dictionary:
	MACH = mach
	STEP = step
	KIND = kind
	return {"name": "step%s%s%d" % [mach, kind, step], "canvas": [430, 300], "org": [170, 96], "ground": _ground_step, "hall": _step, "machines": [], "lamps": []}


static func _ground_step(img: Image) -> void:
	for y in range(-4, 9):
		for x in range(-4, 11):
			if y < 0 or x < 0:
				rock_tile(img, x, y, WH, 0.78, clampf(1.0 - 0.25 * maxi(-x, -y), 0.0, 1.0) * clampf((9 - x) / 3.0, 0.0, 1.0))
			elif x >= 5 or y >= 4:
				rock_tile(img, x, y, 0.0, 0.5, clampf(minf(9 - x, 8 - y) / 4.0, 0.0, 1.0))


static func at(x: float, y: float, yaw: float) -> Dictionary:
	return M.sub(_T, w(Vector3(x, y, 0.0)), yaw)


static func _step(S: Array) -> void:
	ST.rough_top(M.part(S, -1), 0.0, 5.0, 0.0, 4.0, -0.2, 0.05, 0.06, 12, ST.ROCKS)
	var pt = M.part(S, 0)
	ST.rock_wall(pt, "y", 0.0, 0.0, 5.0, 0.0, 5.0, 41, ST.SHOT if MACH != "ejector" else ST.ROCKS)
	ST.rock_wall(pt, "x", 0.0, 0.0, 4.0, 0.0, 5.0, 43, ST.ROCKS)
	rock_corner(pt, ST.ROCKS, 5.0, 41, 43)
	var q = M.part(S, 1)
	ST.lamp_string(q, Vector3(0.3, 0.12, 4.2), Vector3(4.8, 0.12, 4.2), 0.9)
	match MACH:
		"splitter":
			_quartz_face(pt, STEP)
			var x: float = [1.3, 1.3, 1.62, 3.6][STEP]
			if STEP < 3:
				splitter(S, at(x, 1.9, PI), [0.0, 1.0, 0.0][STEP], [0.0, 0.0, 0.3][STEP], [0.0, 0.05, 0.8][STEP], 0.4)
			else:      # backs up and its floor belt fills a flat car
				splitter(S, at(1.9, 1.9, PI), 0.0, 0.0, 0.45, 0.2)
				var T3 = at(3.42, 1.9, 0.0)
				lb(q, T3, Vector3(-2.2, -1.0, 0.45), Vector3(2.2, 1.0, 0.6), FRAME)
				for s in [-1.0, 1.0]:
					lb(q, T3, Vector3(-2.2, s * 1.0 - 0.05, 0.6), Vector3(2.2, s * 1.0 + 0.05, 1.0), YEL)
					for f in [-1.5, 1.5]:
						SH.wheel(S, T3, f, s * 0.9, 0.4, 0.3)
				rubble(q, T3, -2.1, 1.2, 0.85, 0.6, 1.0, [QZ, Color8(204, 212, 210), Color8(236, 238, 234)], 14, 9)
			_man(S, 1.3, 3.2, -PI * 0.75)
		"cask":
			_find_block(pt, STEP)
			if STEP == 0:
				var Ts = at(0.95, 1.5, PI)
				wire_saw(q, Ts, PH, true, 0.4, 2.7)
				cask(S, at(3.1, 2.6, 0.0), 0.0, Vector3(-1.3, 0.0, 3.1), false, false)
			elif STEP == 1:
				cask(S, at(1.75, 1.75, 0.0), 1.0, Vector3(-3.4, -3.0, 2.2), true, false, 0.0, true, _block_col())
			elif STEP == 2:
				cask(S, at(1.75, 1.75, 0.0), 1.0, Vector3(-1.3, 0.0, 3.2), true, false, 0.0, true, _block_col())
			else:
				cask(S, at(2.9, 1.9, 0.0), 0.0, Vector3(-1.3, 0.0, 3.1), false, true)
			_man(S, 0.9, 3.3, 0.0, true)
		"ejector":
			if STEP == 0:     # under the loader's bucket
				ejector(S, at(2.6, 2.5, 0.0), 0.0, 0.0, 0.7)
				ST.lhd(S, 2.05, 1.42, PI * 0.5, PI * 0.5, 0.95, 0.55, ST.ORANGE_M, 4)
			elif STEP == 1:
				ejector(S, at(2.8, 2.2, 0.0), 0.0, 0.0, 1.0, 0.3)
				ST.tyre_marks(M.part(S, -0.5), [Vector2(0.2, 2.2), Vector2(2.6, 2.2)], 0.28)
			else:
				var k: float = 0.45 if STEP == 2 else 0.97
				var x: float = 2.3 if STEP == 2 else 2.6
				ejector(S, at(x, 1.6, 0.0), k, 1.0, 1.0)
				ST.mound(q, 0.72, 1.6, 0.55 + 0.35 * k, 0.6 + 0.3 * k, 0.9 + 1.1 * k, 15, 0.0, 26)
				if STEP == 3:
					ST.mound(q, 0.35, 0.9, 0.5, 0.6, 2.3, 16, 0.0, 16)
			_man(S, 0.9, 3.4, 0.0)


static func _block_col() -> Color:
	return {"worked": STONE, "ribs": RIB, "plates": PLATE}.get(KIND, PLATE)


static func _man(S: Array, x: float, y: float, yaw: float, suit := false) -> void:
	person(S, x, y, yaw, {"suit": Color8(238, 238, 230) if suit else Color8(236, 150, 44), "trousers": Color8(238, 238, 230) if suit else NAVY, "head": "hardhat",
		"hat": Color8(244, 244, 236), "boot": Color8(24, 24, 28), "glove": Color8(70, 120, 200) if suit else Color8(240, 200, 60)}, p_hands(2.6, -1.6, 2.8, 2.6, 1.6, 2.8, 0.0, 0.0, "tablet"))


static func _quartz_face(pt: Dictionary, step: int) -> void:
	for k in 3:      # the vein on the west face
		band(pt, "x", 0.0, [[0.5, 0.7 + 1.0 * k, 0.4], [1.4, 1.2 + 1.0 * k, 0.5], [2.6, 1.0 + 1.0 * k, 0.45], [3.5, 1.7 + 0.8 * k, 0.3]], [QZ, Color8(206, 214, 212), Color8(238, 240, 236)][k], k)
	if step == 0:      # a row of drilled holes
		for i in 6:
			M.dpx(pt, _T, w(Vector3(0.03, 1.2 + 0.22 * i, 2.0)), Color8(20, 20, 20), Vector3(1, 0, 0))
	elif step == 1:    # the crack runs from hole to hole
		for i in 5:
			ln(pt, Vector3(0.03, 1.2 + 0.22 * i, 2.0 + 0.1 * (i % 2)), Vector3(0.03, 1.42 + 0.22 * i, 2.0 + 0.1 * ((i + 1) % 2)), Color8(20, 20, 20), Vector3(1, 0, 0))
		ln(pt, Vector3(0.03, 1.2, 2.0), Vector3(0.03, 1.05, 0.4), Color8(20, 20, 20), Vector3(1, 0, 0))
	else:
		pg(pt, [Vector3(0.03, 1.1, 0.0), Vector3(0.03, 2.4, 0.0), Vector3(0.03, 2.3, 2.1), Vector3(0.03, 1.2, 2.0)], Color8(150, 158, 158), Vector3(1, 0, 0))
		boulders(pt, [[0.6, 1.5, 0.5], [0.75, 2.0, 0.55], [0.45, 2.2, 0.4], [0.95, 1.75, 0.35], [0.5, 1.8, 0.6]] if step == 2 else [[0.6, 1.5, 0.3]], [QZ, Color8(204, 212, 210)])


static func _find_block(pt: Dictionary, step: int) -> void:
	var c = _block_col()
	pg(pt, [Vector3(0.03, 0.6, 0.0), Vector3(0.03, 2.4, 0.0), Vector3(0.03, 2.2, 2.6), Vector3(0.03, 0.8, 2.6)], c.darkened(0.25), Vector3(1, 0, 0))
	if step == 0:
		bx(pt, 0.03, 0.26, 1.3, 1.62, 0.35, 1.75, c)
		var rim: Color = c.lightened(0.62)      # sawn edges catch the lamps: without them a black block on black rock does not read
		for e in [[Vector3(0.265, 1.3, 1.76), Vector3(0.265, 1.625, 1.76)], [Vector3(0.265, 1.625, 0.35), Vector3(0.265, 1.625, 1.76)], [Vector3(0.265, 1.3, 0.35), Vector3(0.265, 1.3, 1.76)],
				[Vector3(0.03, 1.3, 1.76), Vector3(0.265, 1.3, 1.76)], [Vector3(0.03, 1.625, 1.76), Vector3(0.265, 1.625, 1.76)]]:
			ln(pt, e[0], e[1], rim)
		for z in [0.45, 1.6]:
			M.dpx(pt, _T, w(Vector3(0.27, 1.46, z)), LAMP, Vector3(1, 0, 0))


# ------------------------------------------------------------------ spoil: the works that the approved Storage floor does not show
static func spoil_scene(what: String) -> Dictionary:
	MACH = what
	return {"name": "spoil_" + what, "canvas": [560, 380], "org": [220, 120], "ground": _ground_spoil, "hall": _spoil, "machines": [], "lamps": []}


static func _ground_spoil(img: Image) -> void:
	for y in range(-4, 9):
		for x in range(-4, 12):
			if y < 0 or x < 0:
				rock_tile(img, x, y, WH, 0.78, clampf(1.0 - 0.2 * maxi(-x, -y), 0.0, 1.0) * clampf((10 - x) / 3.0, 0.0, 1.0))
			elif x >= 7 or y >= 5:
				rock_tile(img, x, y, 0.0, 0.5, clampf(minf(11 - x, 9 - y) / 4.0, 0.0, 1.0))
	if MACH == "chute":
		floor_tiles(img, 0, 7, 0, 5)


static func _spoil(S: Array) -> void:
	var pt = M.part(S, 0)
	var q = M.part(S, 1)
	if MACH == "chute":       # under the aggregate bunkers: a chute with a clam gate, truck below on a weighbridge
		ST.rock_wall(pt, "y", 0.0, 0.0, 7.0, 0.0, 7.3, 51, ST.SHOT)
		ST.rock_wall(pt, "x", 0.0, 0.0, 5.0, 0.0, 7.3, 52, ST.SHOT)
		rock_corner(pt, ST.SHOT, 7.3, 51, 52)
		for i in 3:      # three bunkers against the wall, open at the top so the stone inside shows; each has a side chute with a gate
			var x = 1.3 + 2.0 * i
			var c: Color = [Color8(150, 146, 136), Color8(112, 106, 98), Color8(190, 180, 154)][i]
			bx(q, x - 0.8, x + 0.8, 0.05, 0.8, 3.6, 6.4, BED)
			ST.mound(q, x, 0.42, 0.7, 0.32, 0.9 - 0.2 * i, 80 + i, 6.35, 12)
			bx(q, x - 0.8, x + 0.8, 0.81, 0.83, 5.9, 6.1, c)
			for s in [-1.0, 1.0]:
				rod(q, Vector3(x + s * 0.75, 0.76, 0.0), Vector3(x + s * 0.75, 0.76, 3.7), 0.13, STEEL_D)
				rod(q, Vector3(x + s * 0.75, 0.1, 0.0), Vector3(x + s * 0.75, 0.1, 3.7), 0.13, STEEL_D)
			beam(q, Vector3(x, 0.75, 4.5), Vector3(x, 1.22, 3.3), 1.0, 0.5, BED.lightened(0.1))
			bx(q, x - 0.14, x + 0.14, 1.2, 1.25, 2.95, 3.6, YEL)
			ram(q, _T, w(Vector3(x, 0.95, 4.6)), w(Vector3(x, 1.24, 3.6)), 0.07)
		bx(M.part(S, -0.5), 0.1, 3.0, 0.95, 1.8, 0.0, 0.08, STEEL_D)
		ejector(S, at(1.75, 1.36, 0.0), 0.0, 0.0, 0.35 + 0.5 * PH)
		for i in 9:     # crushed stone falling from the open gate
			var z = 3.0 - fposmod(PH * 6.0 + i * 0.13, 1.0) * 0.9
			bx(q, 1.2 + 0.025 * i, 1.26 + 0.025 * i, 1.28 + 0.02 * (i % 3), 1.33 + 0.02 * (i % 3), z, z + 0.25, ST.ROCKS[i % 5].lightened(0.2))
		_man(S, 3.6, 2.4, PI)
		ejector(S, at(4.4, 3.6, PI), 0.0, 0.0, 0.0, 0.25)
	else:                    # an old chamber being filled again; the top is sealed with sprayed concrete
		ST.rough_top(M.part(S, -1), 0.0, 7.0, 0.0, 5.0, -0.2, 0.05, 0.06, 12, ST.ROCKS)
		ST.rock_wall(pt, "y", 0.0, 0.0, 7.0, 0.0, 6.0, 53, ST.ROCKS)
		ST.rock_wall(pt, "x", 0.0, 0.0, 5.0, 0.0, 6.0, 54, ST.ROCKS)
		rock_corner(pt, ST.ROCKS, 6.0, 53, 54)
		for i in 3:
			ST.mound(q, 0.7, 0.8 + 1.4 * i, 1.1, 1.0, 4.6 - 0.5 * i, 60 + i, 0.0, 26)
		ST.mound(q, 1.9, 1.9, 1.0, 1.1, 2.6, 64, 0.0, 26)
		ejector(S, at(4.0, 1.9, 0.0), 0.6, 1.0, 1.0)
		ST.shotcrete_rig(S, 4.6, 4.0, PI, 0.2, true)
		_man(S, 5.9, 3.1, PI)
		ST.lamp_string(q, Vector3(2.0, 0.12, 5.0), Vector3(6.8, 0.12, 5.0), 0.9)
