## Art upgrade batch 15 (2026-12-12): MB-01 Wraith, MB-04 Delver, MB-12 Atlas - full new drawings of the approved
## G12 borer designs (docs/g12/MB_BORER_DESIGNS.md) at the Anvil / Juggernaut detail standard.
## References looked at: Herrenknecht AVN slurry microtunnelling machine (cone crusher behind a spoked cutting wheel,
## articulated front shield on steering cylinders, slurry feed and return lines, jacking collar) for the Wraith;
## articulated shield machines for tight curves (short shield sections joined by articulation jacks, US5135326A) for
## the Delver; Herrenknecht EPB shield (spoked cutting wheel with disc cutters and scrapers, ring of thrust cylinders
## pushing off the last segment ring, tailskin, segment erector, universal ring with a key segment) for the Atlas.
const P = preload("upg_pose.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const U = preload("upg_models.gd")
const G = preload("upg_models4.gd")
const U5 = preload("upg_models5.gd")
const U6 = preload("upg_models6.gd")

const UP := Vector3(0, 0, 1)
const FWD := Vector3(1, 0, 0)
const BACK := Vector3(-1, 0, 0)
const GRAPH := Color8(62, 68, 80)          # Wraith: matte graphite blue
const GRAPH_D := Color8(44, 48, 58)
const RUBB := Color8(30, 30, 32)
const OLIVE := Color8(96, 110, 72)         # Delver, Atlas shield
const OLIVE_D := Color8(70, 82, 54)
const WEAR := Color8(150, 152, 148)        # wear steel
const CARB := Color8(226, 226, 214)        # carbide picks
const CONC := Color8(206, 204, 192)        # precast lining
const CONC_D := Color8(160, 158, 148)
const OCHRE := Color8(204, 156, 62)
const RUST := Color8(132, 84, 52)
const PIPE_B := Color8(70, 110, 150)       # slurry feed
const PIPE_R := Color8(150, 96, 60)        # slurry return


## Point on a tube: x along, th round (0 = right, PI/2 = top), radius r about (y 0, z zc).
static func cp(x: float, th: float, r: float, zc: float) -> Vector3:
	return Vector3(x, cos(th) * r, zc + sin(th) * r)


static func cn(th: float) -> Vector3:
	return Vector3(0, cos(th), sin(th))


## Line along a tube at angle th.
static func along(pt: Dictionary, T: Dictionary, x0: float, x1: float, th: float, r: float, zc: float, col: Color) -> void:
	M.dline(pt, T, cp(x0, th, r + 0.012, zc), cp(x1, th, r + 0.012, zc), col, cn(th))


## Patch on a tube between x0..x1 and angles t0..t1 (flat-shaded decal, n steps round).
static func patch(pt: Dictionary, T: Dictionary, x0: float, x1: float, t0: float, t1: float, r: float, zc: float, col: Color, team := false, n := 4) -> void:
	for i in n:
		var a0 := lerpf(t0, t1, float(i) / n)
		var a1 := lerpf(t0, t1, float(i + 1) / n)
		M.dpoly(pt, T, [cp(x0, a0, r + 0.012, zc), cp(x1, a0, r + 0.012, zc), cp(x1, a1, r + 0.012, zc), cp(x0, a1, r + 0.012, zc)], col, cn((a0 + a1) * 0.5), team)


## Ring of bolt heads round a tube.
static func bolts(pt: Dictionary, T: Dictionary, x: float, r: float, zc: float, n: int, col: Color, ph := 0.0) -> void:
	for k in n:
		var th := ph + TAU * k / n
		M.dpx(pt, T, cp(x, th, r + 0.012, zc), col, cn(th))


## Small crawler pod pair under a tube section (uses the shared running gear, so the links run with D).
static func pods(S: Array, T: Dictionary, f0: float, f1: float, yc: float, w: float, h: float, nw: int) -> void:
	G._run(S, T, f0, f1, yc, w, h, nw, h * 0.3, false)


# ====================================================================== MB-01 WRAITH
## Silent infiltration borer: a pipe-jacking microtunnelling machine. 7.2 m long, 1.9 m bore. A matte graphite tube
## on two low crawler pods; slow crushing cone with wear ribs and intake slots; articulated front shield on four
## steering cylinders; three rubber vibration-isolation bands; slurry feed and return lines and the umbilical out of
## the tail; rear pressure door for the four infantry it carries. Nothing stands above the hull line but a stub aerial.
static func wraith(S: Array, T: Dictionary, a := {}) -> void:
	var AZ := 1.3
	var R := 0.95
	pods(S, T, -2.7, 1.5, 0.58, 0.36, 0.46, 6)
	var pt := M.part(S, 1)
	var sk: Array = L.rp(GRAPH)
	var dk: Array = L.rp(GRAPH_D)
	# saddle between the pods and the tube
	L.bx(pt, T, -2.6, 1.4, -0.5, 0.5, 0.3, 0.62, dk)
	for fx: float in [-2.2, -0.6, 1.0]:
		L.bx(pt, T, fx - 0.12, fx + 0.12, -0.8, 0.8, 0.42, 0.7, L.rp(U.STEEL_D))
	# main tube in three jacking sections with a tail cone
	L.cylf(pt, T, -3.25, -2.9, R * 0.8, AZ, dk, 20, {"edge": false}, R)
	L.cylf(pt, T, -2.9, 1.45, R, AZ, sk, 20, {}, R)
	for fx: float in [-1.45, 0.0]:
		L.ring(pt, T, fx, AZ, R, U.SEAM, 20)
		bolts(pt, T, fx + 0.07, R, AZ, 16, U.RIVET, 0.2)
		bolts(pt, T, fx - 0.07, R, AZ, 16, U.RIVET, 0.2)
	for fx: float in [-2.2, -0.72, 0.72]:      # rubber vibration-isolation bands
		L.cylf(pt, T, fx - 0.09, fx + 0.09, R + 0.025, AZ, L.rp(RUBB), 20, {"edge": false}, R + 0.025)
	# articulation: recessed joint, four steering cylinders, dust seal
	L.cylf(pt, T, 1.45, 1.75, R * 0.86, AZ, L.rp(RUBB), 18, {"edge": false}, R * 0.86)
	for k in 4:
		var th := PI * 0.25 + TAU * k / 4.0
		L.rod(pt, T, cp(1.38, th, R * 0.9, AZ), cp(1.82, th, R * 0.9, AZ), 0.06, L.rp(U.STEEL), 5)
		L.rod(pt, T, cp(1.38, th, R * 0.9, AZ), cp(1.6, th, R * 0.9, AZ), 0.09, L.rp(U.DARK), 6)
	# front shield with hazard collar, bentonite ports, lifting eyes
	L.cylf(pt, T, 1.75, 2.75, R, AZ, sk, 20, {}, R)
	L.hazard(pt, T, 2.42, 2.7, AZ, R + 0.004, 16)
	L.ring(pt, T, 2.4, AZ, R, U.DARK, 20)
	bolts(pt, T, 1.85, R, AZ, 16, U.RIVET)
	for k in 6:
		var th := TAU * k / 6.0 + 0.3
		M.dpx(pt, T, cp(2.1, th, R + 0.012, AZ), U.STEEL, cn(th))
		M.dpx(pt, T, cp(2.14, th, R + 0.012, AZ), U.HOLE, cn(th))
	for fx: float in [1.95, -0.3, -2.5]:
		L.bx(pt, T, fx - 0.07, fx + 0.07, -0.05, 0.05, AZ + R - 0.02, AZ + R + 0.09, L.rp(U.STEEL_D))
	# crown: team panel, crew hatch flush with the skin, stub aerial, laser target window
	patch(pt, T, -1.3, -0.15, PI * 0.5 - 0.42, PI * 0.5 + 0.42, R, AZ, U.TEAMG, true)
	U6.hatchc(pt, T, Vector3(0.75, 0.0, AZ + R - 0.02), 0.3, 0.05)
	G._whip(pt, T, Vector3(-2.6, 0.2, AZ + R - 0.06), 0.55)
	patch(pt, T, -2.75, -2.45, PI * 0.5 - 0.2, PI * 0.5 + 0.2, R, AZ, U.GL_SKY, false, 2)
	for s: float in [-1.0, 1.0]:
		var th := 0.0 if s > 0.0 else PI
		# side: access door with hinges and dogs, stencil block, lubrication line, grab rail, data plate
		var t0 := th - 0.36
		var t1 := th + 0.36
		for e: Array in [[-1.2, -0.25]]:
			M.dline(pt, T, cp(e[0], t0, R + 0.012, AZ), cp(e[1], t0, R + 0.012, AZ), U.SEAM, cn(th))
			M.dline(pt, T, cp(e[0], t1, R + 0.012, AZ), cp(e[1], t1, R + 0.012, AZ), U.SEAM, cn(th))
			M.dline(pt, T, cp(e[0], t0, R + 0.012, AZ), cp(e[0], t1, R + 0.012, AZ), U.SEAM, cn(th))
			M.dline(pt, T, cp(e[1], t0, R + 0.012, AZ), cp(e[1], t1, R + 0.012, AZ), U.SEAM, cn(th))
		for dx: float in [-1.1, -0.35]:
			M.dpx(pt, T, cp(dx, t1, R + 0.014, AZ), U.STEEL, cn(th))
		M.dpx(pt, T, cp(-0.72, th, R + 0.014, AZ), U.HAZ, cn(th))
		along(pt, T, -2.8, 1.35, th + s * 0.62, R, AZ, U.STEEL_D)                 # bentonite line
		for i in 6:
			M.dpx(pt, T, cp(-2.5 + i * 0.75, th + s * 0.62, R + 0.02, AZ), U.STEEL, cn(th))
		for i in 4:
			M.dline(pt, T, cp(0.25 + i * 0.1, th - 0.12, R + 0.012, AZ), cp(0.25 + i * 0.1, th + 0.12, R + 0.012, AZ), U.STENCIL, cn(th))
		along(pt, T, 0.2, 1.2, th + s * 0.3, R, AZ, U.STEEL)                        # grab rail
		M.dpx(pt, T, cp(-3.0, th, R * 0.92, AZ), U.RED, BACK)
	# tail: pressure door with a wheel lock, slurry feed and return, power umbilical on a strain relief
	var tl := M.part(S, 0.9)
	L.cylf(tl, T, -3.32, -3.25, 0.5, AZ + 0.1, L.rp(U.STEEL_D), 12, {"edge": false}, 0.5)
	M.dpx(tl, T, Vector3(-3.33, 0.0, AZ + 0.1), U.STEEL, BACK)
	for k in 5:
		var th := TAU * k / 5.0
		M.dline(tl, T, Vector3(-3.33, 0.0, AZ + 0.1), Vector3(-3.33, cos(th) * 0.2, AZ + 0.1 + sin(th) * 0.2), U.STEEL, BACK)
	L.rod(tl, T, Vector3(-3.2, -0.5, AZ - 0.55), Vector3(-3.75, -0.5, AZ - 0.7), 0.09, L.rp(PIPE_B), 6)
	L.rod(tl, T, Vector3(-3.2, 0.5, AZ - 0.55), Vector3(-3.75, 0.5, AZ - 0.7), 0.09, L.rp(PIPE_R), 6)
	L.rod(tl, T, Vector3(-3.2, 0.0, AZ - 0.7), Vector3(-3.6, 0.0, AZ - 0.82), 0.06, L.rp(RUBB), 5)
	for s: float in [-1.0, 1.0]:
		L.cylf(tl, T, -3.42, -3.34, 0.13, AZ - 0.6, L.rp(U.STEEL), 8, {"edge": false}, 0.13, s * 0.5)      # pipe flanges
	# crushing cone: blunt wear-steel cone, six raised ribs, three intake slots, nose cap. Turns slowly (spin).
	if not P.off():
		var ch := P.rpt(M.part(S, 1.4))
		var ph := P.ph(6) + float(a.get("cut", 0.0))
		L.cylf(ch, T, 2.75, 2.9, R * 0.99, AZ, L.rp(U.STEEL_D), 20, {"edge": false}, R * 0.99)
		L.cylf(ch, T, 2.9, 3.55, R * 0.97, AZ, L.rp(WEAR), 18, {"edge": false}, 0.4)
		L.cylf(ch, T, 3.55, 3.78, 0.4, AZ, L.rp(U.STEEL_D), 12, {"edge": false}, 0.16)
		for k in 6:
			var th := ph + TAU * k / 6.0
			M.dline(ch, T, cp(2.92, th, R * 0.98, AZ), cp(3.55, th + 0.25, 0.42, AZ), U.DARK, cn(th))
			M.dline(ch, T, cp(2.92, th + 0.05, R * 0.98, AZ), cp(3.55, th + 0.3, 0.42, AZ), U.STEEL, cn(th))
			if k % 2 == 0:      # intake slot
				M.dpoly(ch, T, [cp(3.02, th + 0.4, R * 0.9, AZ), cp(3.3, th + 0.5, R * 0.66, AZ), cp(3.3, th + 0.8, R * 0.66, AZ), cp(3.02, th + 0.75, R * 0.9, AZ)], U.HOLE, cn(th + 0.6) + FWD)
		for k in 12:
			M.dpx(ch, T, cp(2.83, ph + TAU * k / 12.0, R, AZ), U.RIVET, cn(ph + TAU * k / 12.0))
		M.dpx(ch, T, Vector3(3.79, 0.0, AZ), U.STEEL, FWD)


# ====================================================================== MB-04 DELVER
## General works borer: an articulated shield in three short drums joined by bellows, 8.5 m long, 2.4 m bore. Dome
## cutterhead studded with carbide picks, with four muck buckets at the rim; each drum rides a crawler pod pair and
## carries a gripper shoe on a ram each side; power packs in the middle drum, spoil pipe out of the tail.
## Pose: a.worm (0..1) snakes the joints side to side, a.dive (0..1) arches them up and down.
static func delver(S: Array, T: Dictionary, a := {}) -> void:
	var AZ := 1.55
	var R := 1.2
	var yw := [0.0, 0.0, 0.0]
	var pw := [0.0, 0.0, 0.0]
	if a.has("worm"):
		for i in 3:
			yw[i] = 0.2 * sin(TAU * (float(a.worm) - i * 0.3))
	if a.has("dive"):
		for i in 3:
			pw[i] = 0.13 * sin(TAU * (float(a.dive) - i * 0.3))
	# the three drums hang off each other at the joints (rear joint of each drum is the next drum's nose)
	var Tm := M.sub(T, Vector3(0.0, 0, 0), yw[1] * 0.5, pw[1] * 0.5)
	var Tf := M.sub(Tm, Vector3(1.45, 0, AZ), yw[0], -pw[0])
	var Tr := M.sub(Tm, Vector3(-1.45, 0, AZ), -yw[2], pw[2])
	var sk: Array = L.rp(OLIVE)
	var dk: Array = L.rp(OLIVE_D)
	# --- middle drum (x -1.15..1.15): power packs, crew hatch, team panel
	pods(S, Tm, -1.0, 1.0, 0.72, 0.34, 0.44, 4)
	var md := M.part(S, 1)
	L.bx(md, Tm, -0.9, 0.9, -0.6, 0.6, 0.3, 0.6, L.rp(U.HULL_D))
	_drum(md, Tm, -1.15, 1.15, R, AZ, sk)
	patch(md, Tm, -0.75, 0.05, PI * 0.5 - 0.36, PI * 0.5 + 0.36, R, AZ, U.TEAMG, true)
	U6.hatchc(md, Tm, Vector3(0.6, 0.0, AZ + R - 0.02), 0.32, 0.07)
	G._whip(md, Tm, Vector3(-0.95, 0.45, AZ + R - 0.08), 0.8)
	for s: float in [-1.0, 1.0]:
		var th := 0.0 if s > 0.0 else PI
		for i in 6:      # power pack louvres
			M.dline(md, Tm, cp(-0.2, th + s * (0.06 + i * 0.07), R + 0.012, AZ), cp(0.75, th + s * (0.06 + i * 0.07), R + 0.012, AZ), U.HOLE, cn(th))
		_shoe(md, Tm, -0.65, th, R, AZ, s)
	# bellows either side of the middle drum
	for e: Array in [[1.15, 1.75, Tm], [-1.75, -1.15, Tm]]:
		L.cylf(md, e[2], e[0], e[1], R * 0.9, AZ, L.rp(RUBB), 18, {"edge": false}, R * 0.9)
		for i in 4:
			L.ring(md, e[2], lerpf(e[0], e[1], (i + 0.5) / 4.0), AZ, R * 0.92, Color8(54, 54, 56), 18)
		for k in 3:      # articulation jacks across the bellows
			var th := PI * 0.5 + TAU * k / 3.0
			L.rod(md, e[2], cp(e[0] - 0.05, th, R * 0.96, AZ), cp(e[1] + 0.05, th, R * 0.96, AZ), 0.05, L.rp(U.STEEL), 4)
	# --- rear drum (local x -2.6..-0.3 about its joint): spoil pump, tail door, spoil pipe
	pods(S, M.sub(Tr, Vector3(0, 0, -AZ)), -2.4, -0.5, 0.72, 0.34, 0.44, 4)
	var rr := M.part(S, 0.95)
	L.bx(rr, Tr, -2.3, -0.6, -0.6, 0.6, 0.3 - AZ, 0.6 - AZ, L.rp(U.HULL_D))
	_drum(rr, Tr, -2.6, -0.3, R, 0.0, sk)
	L.cylf(rr, Tr, -2.85, -2.6, R * 0.78, 0.0, dk, 18, {"edge": false}, R)
	for s: float in [-1.0, 1.0]:
		var th := 0.0 if s > 0.0 else PI
		_shoe(rr, Tr, -1.75, th, R, 0.0, s)
		for i in 4:
			M.dline(rr, Tr, cp(-1.0 + i * 0.1, th - 0.14, R + 0.012, 0.0), cp(-1.0 + i * 0.1, th + 0.14, R + 0.012, 0.0), U.STENCIL, cn(th))
		M.dpx(rr, Tr, cp(-2.7, th, R * 0.9, 0.0), U.RED, BACK)
	U5._grille(rr, M.sub(Tr, Vector3(0, 0, -AZ)), -2.2, -1.5, -0.45, 0.45, AZ + R * 0.93)
	L.cylz(rr, Tr, -0.9, 0.5, R * 0.86, R + 0.28, 0.07, L.rp(U.DARK), 6, {"edge": false})        # exhaust stub
	L.rod(rr, Tr, Vector3(-2.8, 0.35, -0.5), Vector3(-3.7, 0.35, -0.75), 0.17, L.rp(RUST), 8)    # spoil pipe
	L.cylf(rr, Tr, -3.02, -2.9, 0.23, -0.53, L.rp(U.STEEL_D), 8, {"edge": false}, 0.23, 0.35)
	L.cylf(rr, Tr, -2.87, -2.84, 0.42, 0.25, L.rp(U.STEEL_D), 10, {"edge": false}, 0.42, -0.3)      # tail door
	# --- front drum (local x 0.3..2.3) and the dome cutterhead
	pods(S, M.sub(Tf, Vector3(0, 0, -AZ)), 0.5, 2.2, 0.72, 0.34, 0.44, 4)
	var fr := M.part(S, 1.1)
	L.bx(fr, Tf, 0.6, 2.1, -0.6, 0.6, 0.3 - AZ, 0.6 - AZ, L.rp(U.HULL_D))
	_drum(fr, Tf, 0.3, 2.3, R, 0.0, sk)
	L.hazard(fr, Tf, 1.98, 2.26, 0.0, R + 0.004, 18)
	for s: float in [-1.0, 1.0]:
		var th := 0.0 if s > 0.0 else PI
		_shoe(fr, Tf, 1.0, th, R, 0.0, s)
	for k in 3:      # probe-drill ports and a work light on the crown
		M.dpx(fr, Tf, cp(1.8, PI * 0.5 + (k - 1) * 0.5, R + 0.012, 0.0), U.HOLE, cn(PI * 0.5))
	L.bx(fr, Tf, 1.55, 1.7, -0.12, 0.12, R - 0.03, R + 0.1, L.rp(U.DARK))
	M.dpx(fr, Tf, Vector3(1.71, 0.0, R + 0.04), U.HAZ, FWD)
	if not P.off():
		var ch := P.rpt(M.part(S, 1.5))
		var ph := P.ph(4) + float(a.get("cut", 0.0))
		L.cylf(ch, Tf, 2.3, 2.42, R * 0.99, 0.0, L.rp(U.STEEL_D), 20, {"edge": false}, R * 0.99)      # main bearing ring
		var st: Array = [[2.42, R * 1.02, 2.62, R * 0.98], [2.62, R * 0.98, 2.86, R * 0.8], [2.86, R * 0.8, 3.02, R * 0.52], [3.02, R * 0.52, 3.1, R * 0.16]]
		for e: Array in st:
			L.cylf(ch, Tf, e[0], e[2], e[1], 0.0, L.rp(WEAR), 20, {"edge": false}, e[3])
		for k in 4:      # muck buckets at the rim
			var th := ph + TAU * k / 4.0
			M.dpoly(ch, Tf, [cp(2.44, th - 0.24, R * 1.03, 0.0), cp(2.74, th - 0.2, R * 0.9, 0.0), cp(2.74, th + 0.2, R * 0.9, 0.0), cp(2.44, th + 0.24, R * 1.03, 0.0)], Color8(20, 20, 20), cn(th) + FWD * 0.4)
			M.dline(ch, Tf, cp(2.44, th + 0.26, R * 1.04, 0.0), cp(2.74, th + 0.22, R * 0.91, 0.0), CARB, cn(th) + FWD * 0.4)
		var sr := func(x: float) -> float:      # the dome's surface radius at x
			var pv: Array = [[2.42, 1.02], [2.62, 0.98], [2.86, 0.8], [3.02, 0.52], [3.1, 0.16]]
			for i in 4:
				if x <= float(pv[i + 1][0]):
					return R * lerpf(pv[i][1], pv[i + 1][1], clampf((x - float(pv[i][0])) / (float(pv[i + 1][0]) - float(pv[i][0])), 0.0, 1.0)) + 0.03
			return R * 0.16 + 0.03
		for k in 6:      # rake bars from the rim to the nose, each with a row of picks in dark sockets
			var th := ph + TAU * k / 6.0 + 0.5
			var prev := cp(2.46, th, sr.call(2.46), 0.0)
			for j in 8:
				var t := (j + 1) / 8.0
				var x := lerpf(2.46, 3.08, t)
				var q := cp(x, th + 0.5 * t, sr.call(x), 0.0)
				M.dline(ch, Tf, prev, q, Color8(52, 54, 52), cn(th + 0.5 * t) + FWD * (0.3 + t))
				prev = q
			for j in 6:
				var t := (j + 0.5) / 6.5
				var x := lerpf(2.46, 3.08, t)
				M.dpx(ch, Tf, cp(x, th + 0.5 * t + 0.09, sr.call(x) + 0.01, 0.0), CARB, cn(th + 0.5 * t) + FWD * (0.3 + t))
		for k in 3:      # disc cutters on the shoulder between the bars
			var th := ph + TAU * k / 3.0 + 0.15
			M.dline(ch, Tf, cp(2.72, th - 0.07, sr.call(2.72), 0.0), cp(2.72, th + 0.07, sr.call(2.72), 0.0), U.DARK, cn(th) + FWD * 0.5)
		M.dpx(ch, Tf, Vector3(3.11, 0.0, 0.0), U.STEEL, FWD)


## One shield drum: skin, end rings with bolts, two panel seams.
static func _drum(pt: Dictionary, T: Dictionary, x0: float, x1: float, r: float, zc: float, sk: Array) -> void:
	L.cylf(pt, T, x0, x1, r, zc, sk, 20, {}, r)
	for fx: float in [x0 + 0.1, x1 - 0.1]:
		L.ring(pt, T, fx, zc, r, U.SEAM, 20)
		bolts(pt, T, fx + (0.07 if fx < (x0 + x1) * 0.5 else -0.07), r, zc, 18, U.RIVET, 0.17)
	L.ring(pt, T, (x0 + x1) * 0.5, zc, r, U.SEAM, 20)
	for th: float in [PI * 0.25, PI * 0.75]:
		along(pt, T, x0 + 0.1, x1 - 0.1, th, r, zc, U.SEAM)


## Gripper shoe on the drum's flank: curved wear plate with tread bars, ram housing behind it.
static func _shoe(pt: Dictionary, T: Dictionary, x: float, th: float, r: float, zc: float, s: float) -> void:
	patch(pt, T, x - 0.42, x + 0.42, th - 0.42, th + 0.42, r + 0.03, zc, Color8(118, 120, 116))
	for i in 5:
		M.dline(pt, T, cp(x - 0.34 + i * 0.17, th - 0.4, r + 0.05, zc), cp(x - 0.34 + i * 0.17, th + 0.4, r + 0.05, zc), U.DARK, cn(th))
	for e: float in [-0.44, 0.44]:
		M.dline(pt, T, cp(x - 0.42, th + e, r + 0.05, zc), cp(x + 0.42, th + e, r + 0.05, zc), U.STEEL, cn(th))
	M.dpx(pt, T, cp(x, th, r + 0.06, zc), U.HAZ, cn(th))


# ====================================================================== MB-12 ATLAS
## Lining and construction borer: a segmental-lining shield machine. About 11 m long, 3.4 m shield inside a 4.0 m
## lining. Pale precast rings of six segments (staggered joints, bolt pockets, grout ports, a short key segment),
## the olive shield pushed out of the lining's mouth on a ring of twelve thrust rams, six-spoke cutting wheel with
## disc cutters and scrapers, grey tailskin, an ochre segment rail along the crown with a hoist trolley carrying the
## next segment and a second one queued, walkway and ladder, crawlers under the shield and under the lining.
static func atlas(S: Array, T: Dictionary, a := {}) -> void:
	var AZ := 2.15
	var RL := 2.0        # lining outer radius
	var RS := 1.7        # shield radius
	G._run(S, T, 1.6, 4.3, 1.0, 0.5, 0.6, 5, 0.2, false)
	G._run(S, T, -5.2, -1.0, 1.35, 0.5, 0.52, 6, 0.17, false)
	var pt := M.part(S, 1)
	var cc: Array = L.rp(CONC)
	L.bx(pt, T, -5.0, -1.2, -1.1, 1.1, 0.25, 0.7, L.rp(U.HULL_D))
	L.bx(pt, T, 1.8, 4.1, -0.75, 0.75, 0.3, 0.75, L.rp(U.HULL_D))
	# lining: five rings, 1.3 m each
	var x0 := -5.9
	for i in 5:
		var xa := x0 + i * 1.3
		var xb := xa + 1.3
		L.cylf(pt, T, xa, xb, RL, AZ, cc, 24, {"edge": false}, RL)
		L.ring(pt, T, xa, AZ, RL, CONC_D, 24)
		var off := 0.3 + i * 0.52
		for k in 6:
			var th := off + TAU * k / 6.0 + (0.2 if k == 0 else 0.0)
			along(pt, T, xa + 0.02, xb - 0.02, th, RL, AZ, CONC_D)                          # radial joint
			for e: float in [0.14, -0.14]:                                                # bolt pockets either side of the joint
				M.dpx(pt, T, cp(xa + 0.22, th + e, RL + 0.012, AZ), U.HOLE, cn(th))
				M.dpx(pt, T, cp(xb - 0.22, th + e, RL + 0.012, AZ), U.HOLE, cn(th))
			M.dpx(pt, T, cp((xa + xb) * 0.5, th + 0.5, RL + 0.012, AZ), Color8(120, 120, 112), cn(th + 0.5))   # grout port
			M.dpx(pt, T, cp(xa + 0.1, th + 0.5, RL + 0.012, AZ), CONC_D, cn(th + 0.5))
	L.ring(pt, T, x0 + 6.5, AZ, RL, CONC_D, 24)
	# rear: open end of the lining with the back-up deck: grout tank, hose reel, tail lamps
	var bk := M.part(S, 0.9)
	L.cylf(bk, T, -5.96, -5.9, RL * 0.9, AZ, L.rp(CONC_D), 24, {"edge": false}, RL * 0.9)
	var mo: Array = []
	for k in 24:
		mo.append(cp(-5.97, TAU * k / 24.0, RL * 0.86, AZ))
	M.dpoly(bk, T, mo, Color8(24, 24, 26), BACK)
	for k in 6:      # the inside of the rings seen through the open end: joints and a lamp string
		var th := TAU * k / 6.0 + 0.3
		M.dline(bk, T, cp(-5.975, th, RL * 0.86, AZ), cp(-5.975, th, RL * 0.62, AZ), Color8(70, 70, 66), BACK)
	for k in 3:
		M.dpx(bk, T, cp(-5.98, PI * 0.5 + (k - 1) * 0.35, RL * 0.7, AZ), U.HAZ, BACK)
	L.bx(bk, T, -6.35, -5.95, -1.2, 1.2, 0.7, 0.86, L.rp(U.STEEL_D))                      # deck
	L.cylf(bk, T, -6.3, -5.98, 0.42, 1.32, L.rp(Color8(150, 154, 150)), 12, {"edge": false}, 0.42, -0.6)      # grout tank
	L.cylr(bk, T, -6.15, 1.3, 0.35, 0.95, 0.36, L.rp(U.DARK), 10, {"edge": false})        # hose reel
	L.cylr(bk, T, -6.15, 1.3, 0.3, 1.0, 0.14, L.rp(OCHRE), 8, {"edge": false})
	for s: float in [-1.0, 1.0]:
		M.dpx(bk, T, Vector3(-5.98, s * 1.55, AZ), U.RED, BACK)
		L.rod(bk, T, Vector3(-6.3, s * 1.2, 0.86), Vector3(-6.3, s * 1.2, 1.7), 0.03, L.rp(U.HAZ), 4)            # guard rail
	L.rod(bk, T, Vector3(-6.3, -1.2, 1.7), Vector3(-6.3, 1.2, 1.7), 0.03, L.rp(U.HAZ), 4)
	# thrust rams: twelve, between the newest ring and the shield's pressure ring
	var sh := M.part(S, 1.2)
	for k in 12:
		var th := TAU * (k + 0.5) / 12.0
		L.rod(sh, T, cp(0.55, th, RS * 0.96, AZ), cp(1.75, th, RS * 0.96, AZ), 0.06, L.rp(U.STEEL), 5)
		L.rod(sh, T, cp(1.1, th, RS * 0.96, AZ), cp(1.75, th, RS * 0.96, AZ), 0.1, L.rp(U.DARK), 6)
		M.dpx(sh, T, cp(0.62, th, RS * 0.96 + 0.1, AZ), Color8(118, 120, 116), cn(th))                           # ram shoe
	L.cylf(sh, T, 0.45, 0.62, RS * 1.05, AZ, L.rp(Color8(118, 120, 116)), 24, {"edge": false}, RS * 1.05)        # shoe ring on the lining face
	# tailskin (grey, slides inside the lining), shield, articulation seam, pressure ring
	L.cylf(sh, T, 1.0, 1.75, RS * 0.9, AZ, L.rp(U.DARK), 20, {"edge": false}, RS * 0.9)
	L.cylf(sh, T, 1.75, 2.0, RS, AZ, L.rp(U.STEEL_D), 24, {"edge": false}, RS)
	bolts(sh, T, 1.88, RS, AZ, 24, U.RIVET)
	L.cylf(sh, T, 2.0, 4.15, RS, AZ, L.rp(OLIVE), 24, {}, RS)
	L.ring(sh, T, 2.9, AZ, RS, U.SEAM, 24)
	bolts(sh, T, 2.83, RS, AZ, 24, U.RIVET, 0.13)
	bolts(sh, T, 2.97, RS, AZ, 24, U.RIVET, 0.13)
	L.hazard(sh, T, 3.8, 4.12, AZ, RS + 0.004, 20)
	patch(sh, T, 2.15, 2.75, PI * 0.5 - 0.42, PI * 0.5 + 0.42, RS, AZ, U.TEAMG, true)
	U6.hatchc(sh, T, Vector3(3.35, 0.0, AZ + RS - 0.02), 0.34, 0.07)
	for s: float in [-1.0, 1.0]:
		var th := 0.0 if s > 0.0 else PI
		patch(sh, T, 2.2, 2.75, th + 0.1, th + 0.5, RS, AZ, U.TEAMG, true, 2)                                    # team band on the flank
		for i in 5:      # grout and foam lines along the flank with unions
			along(sh, T, 2.05, 3.7, th - 0.25 - i * 0.07, RS, AZ, U.STEEL_D if i % 2 == 0 else U.DARK)
		for i in 4:
			M.dpx(sh, T, cp(2.3 + i * 0.4, th - 0.25, RS + 0.02, AZ), U.STEEL, cn(th))
			M.dline(sh, T, cp(3.1 + i * 0.1, th + 0.12, RS + 0.012, AZ), cp(3.1 + i * 0.1, th + 0.4, RS + 0.012, AZ), U.STENCIL, cn(th))
		U._rect(sh, T, [cp(3.05, th + 0.62, RS + 0.012, AZ), cp(3.6, th + 0.62, RS + 0.012, AZ), cp(3.6, th + 0.95, RS + 0.012, AZ), cp(3.05, th + 0.95, RS + 0.012, AZ)], U.SEAM, cn(th + 0.8))   # inspection door
	# segment rail along the crown: ochre beam on three stanchions, hoist trolley with a segment, one queued
	var rl := M.part(S, 2)
	var ZR := AZ + RL + 0.72
	for fx: float in [-5.4, -2.9, -0.3]:
		L.bx(rl, T, fx - 0.08, fx + 0.08, -0.08, 0.08, AZ + RL - 0.05, ZR, L.rp(OCHRE.darkened(0.2)))
		L.bx(rl, T, fx - 0.22, fx + 0.22, -0.3, 0.3, AZ + RL - 0.06, AZ + RL + 0.04, L.rp(U.STEEL_D))
		L.rod(rl, T, Vector3(fx, 0.0, AZ + RL + 0.1), Vector3(fx + 0.4, 0.0, ZR), 0.03, L.rp(OCHRE.darkened(0.25)), 4)
	L.bx(rl, T, -6.1, 1.5, -0.11, 0.11, ZR, ZR + 0.2, L.rp(OCHRE))
	M.dline(rl, T, Vector3(-6.1, 0.112, ZR + 0.1), Vector3(1.5, 0.112, ZR + 0.1), OCHRE.darkened(0.3), Vector3(0, 1, 0))
	M.dline(rl, T, Vector3(-6.1, -0.112, ZR + 0.1), Vector3(1.5, -0.112, ZR + 0.1), OCHRE.darkened(0.3), Vector3(0, -1, 0))
	L.bx(rl, T, 1.44, 1.52, -0.16, 0.16, ZR - 0.06, ZR + 0.26, L.rp(U.HAZ))                                      # end stop
	var hx := float(a.get("feed", 0.35)) * 6.0 - 5.0
	_seg(rl, T, hx, ZR, true)
	_seg(rl, T, -5.2, ZR, false)
	# walkway beside the rail with a handrail, ladder down the flank
	L.bx(rl, T, -5.6, 0.2, 0.35, 0.85, AZ + RL * 0.93, AZ + RL * 0.93 + 0.05, L.rp(U.STEEL_D))
	for i in 6:
		L.rod(rl, T, Vector3(-5.5 + i * 1.12, 0.85, AZ + RL * 0.93), Vector3(-5.5 + i * 1.12, 0.85, AZ + RL * 0.93 + 0.55), 0.02, L.rp(U.HAZ), 3)
	L.rod(rl, T, Vector3(-5.5, 0.85, AZ + RL * 0.93 + 0.55), Vector3(0.1, 0.85, AZ + RL * 0.93 + 0.55), 0.02, L.rp(U.HAZ), 3)
	for i in 9:
		var th := 0.05 + i * 0.13
		M.dline(pt, T, cp(-4.35, th, RL + 0.03, AZ), cp(-3.95, th, RL + 0.03, AZ), U.STEEL, cn(th))
	along(pt, T, -4.35, -4.35, 0.0, RL, AZ, U.STEEL)
	for e: float in [-4.35, -3.95]:
		M.dline(pt, T, cp(e, 0.0, RL + 0.03, AZ), cp(e, 1.15, RL + 0.03, AZ), U.STEEL, cn(0.5))
	G._whip(rl, T, Vector3(-5.9, -0.5, AZ + RL - 0.1), 1.3)
	L.cylz(rl, T, -1.6, -0.9, AZ + RL * 0.9, AZ + RL * 0.9 + 0.25, 0.09, L.rp(U.HAZ), 6, {"edge": false})        # beacon
	# cutting wheel: rim with gauge cutters, six spokes with disc cutters and scrapers, open segments, nose cone
	if not P.off():
		var ch := P.rpt(M.part(S, 1.6))
		var ph := P.ph(6) + float(a.get("cut", 0.0))
		L.cylf(ch, T, 4.15, 4.3, RS * 0.98, AZ, L.rp(U.STEEL_D), 24, {"edge": false}, RS * 0.98)
		L.cylf(ch, T, 4.3, 4.52, RS * 1.03, AZ, L.rp(U.DARK), 24, {"edge": false}, RS * 1.0)
		var fx := 4.53
		var d: Array = []
		for k in 24:
			d.append(cp(fx, TAU * k / 24.0, RS * 0.99, AZ))
		M.dpoly(ch, T, d, Color8(26, 26, 26), FWD)                                                               # dark openings behind the spokes
		for k in 6:
			var th := ph + TAU * k / 6.0
			var u := cn(th)
			var v := cn(th + PI * 0.5)
			var c := Vector3(fx + 0.02, 0, AZ)
			M.dpoly(ch, T, [c + u * 0.3 + v * 0.2, c + u * RS * 0.98 + v * 0.2, c + u * RS * 0.98 - v * 0.2, c + u * 0.3 - v * 0.2], Color8(74, 78, 70), FWD)
			M.dline(ch, T, c + u * 0.3 + v * 0.2, c + u * RS * 0.98 + v * 0.2, OLIVE_D, FWD)
			for j in 5:      # disc cutters in their housings
				var q := c + u * (0.5 + j * 0.27) + Vector3(0.02, 0, 0)
				M.dline(ch, T, q + v * 0.11, q - v * 0.11, WEAR, FWD)
				M.dpx(ch, T, q, U.DARK, FWD)
			for j in 4:      # scrapers along the trailing edge
				M.dpx(ch, T, c + u * (0.6 + j * 0.3) - v * 0.22 + Vector3(0.03, 0, 0), CARB, FWD)
			var g := cp(4.42, th + 0.26, RS * 1.035, AZ)                                                          # gauge cutter on the rim
			M.dpx(ch, T, g, WEAR, cn(th + 0.26))
			M.dpoly(ch, T, [cp(4.33, th + 0.42, RS * 1.035, AZ), cp(4.5, th + 0.42, RS * 1.02, AZ), cp(4.5, th + 0.62, RS * 1.02, AZ), cp(4.33, th + 0.62, RS * 1.035, AZ)], U.HOLE, cn(th + 0.52))   # muck bucket
		for k in 24:
			var th := TAU * k / 24.0
			M.dline(ch, T, cp(fx + 0.02, th, RS * 0.99, AZ), cp(fx + 0.02, th + TAU / 24.0, RS * 0.99, AZ), Color8(74, 78, 70), FWD)
		L.cylf(ch, T, fx, fx + 0.22, 0.34, AZ, L.rp(U.STEEL_D), 12, {"edge": false}, 0.12)
		M.dpx(ch, T, Vector3(fx + 0.23, 0, AZ), CARB, FWD)


## A precast lining segment hanging under the rail (carried by the hoist trolley, or resting in the queue).
static func _seg(pt: Dictionary, T: Dictionary, x: float, zr: float, hoist: bool) -> void:
	var zc := zr - 2.75
	for i in 4:
		var a0 := PI * 0.5 - 0.46 + i * 0.23
		var a1 := a0 + 0.23
		M.prism(pt, T, [cp(x - 0.6, a0, 2.36, zc), cp(x + 0.6, a0, 2.36, zc), cp(x + 0.6, a1, 2.36, zc), cp(x - 0.6, a1, 2.36, zc)], Vector3(0, 0, -0.26), L.rp(CONC))
	for e: float in [-0.35, 0.35]:
		M.dpx(pt, T, cp(x + e, PI * 0.5 + 0.3, 2.375, zc), U.HOLE, UP)
		M.dpx(pt, T, cp(x + e, PI * 0.5 - 0.3, 2.375, zc), U.HOLE, UP)
	if hoist:
		L.bx(pt, T, x - 0.3, x + 0.3, -0.2, 0.2, zr - 0.12, zr + 0.02, L.rp(U.DARK))               # trolley
		L.bx(pt, T, x - 0.34, x + 0.34, -0.24, 0.24, zr + 0.2, zr + 0.3, L.rp(U.STEEL_D))
		M.dpx(pt, T, Vector3(x, 0.21, zr - 0.05), U.HAZ, Vector3(0, 1, 0))
	else:
		for e: float in [-0.4, 0.4]:
			L.bx(pt, T, x + e - 0.05, x + e + 0.05, -0.16, 0.16, zr - 0.12, zr, L.rp(U.STEEL_D))     # queue hangers
