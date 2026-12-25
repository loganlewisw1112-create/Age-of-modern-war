extends "res://tools/art/g13_stage_storage.gd"
## G13 FLR-02-R: the VEHICLE WORKSHOP dig and fit-out kit. Everything the Storage stages proved (rock, shotcrete, mesh, ducts,
## loader, skip, handler, jumbo, towers, walkers) comes from the Storage stage kit this extends; only the workshop's own
## part-built equipment is here. x, y in tiles (4 m), z in metres, as the floor kit.
## Photos: docs/g13/stages/RESEARCH.md "Vehicle workshop".
const BOOTH_W := Color8(226, 228, 222)   # booth wall panels: white powder-coated (NORCO paint spraying centre photo)
const FILTER := Color8(58, 62, 60)       # exhaust filter media: dark grey fibre mats in frames (Abziehlack Lackierkabine photo)
const CONC := Color8(150, 150, 144)      # test weights: cast concrete blocks


## Proof-load test of a newly erected bridge: concrete test blocks (two side by side, one on top), a spreader beam, two
## slings from the hook to the spreader ends and two drops from the spreader to the lifting eyes. z0 = the blocks' foot.
## Returns the solid boxes [x0, x1, y0, y1, z0, z1] for the stage audit (crane load check, A47).
static func test_weights(pt: Dictionary, x: float, y: float, z0: float, hook_z: float) -> Array:
	var b: Array = [[x - 0.25, x, y - 0.125, y + 0.125, z0, z0 + 1.0], [x, x + 0.25, y - 0.125, y + 0.125, z0, z0 + 1.0],
		[x - 0.125, x + 0.125, y - 0.125, y + 0.125, z0 + 1.0, z0 + 1.6], [x - 0.27, x + 0.27, y - 0.03, y + 0.03, z0 + 2.5, z0 + 2.62]]
	for i in 3:
		var q: Array = b[i]
		bx(pt, q[0], q[1], q[2], q[3], q[4], q[5], CONC.darkened(0.06 * i))
		bx(pt, q[0] + 0.01, q[1] - 0.01, q[2] - 0.004, q[2] + 0.004, q[5] - 0.25, q[5] - 0.2, HAZ_K, Vector3.ZERO, {"edge": false})   # stencilled band
	var sp: Array = b[3]
	bx(pt, sp[0], sp[1], sp[2], sp[3], sp[4], sp[5], YEL)   # spreader beam, hung 0.9 m clear above the top block (B-150)
	var sling := Color8(34, 34, 36)
	var shk := Color8(200, 60, 40)
	# four sling legs (B-150): the outer two from the spreader ends to lugs on the two bottom blocks, the inner two from the
	# spreader to lugs on the top block; a lug welded on the block, a red bow shackle at each end; drawn two pixels wide
	for lg in [[x - 0.24, x - 0.19, z0 + 1.0], [x + 0.24, x + 0.19, z0 + 1.0], [x - 0.1, x - 0.08, z0 + 1.6], [x + 0.1, x + 0.08, z0 + 1.6]]:
		var top := Vector3(lg[0], y, sp[4] - 0.05)
		var bot := Vector3(lg[1], y, lg[2] + 0.1)
		for e in [-0.012, 0.0, 0.012]:
			ln(pt, top + Vector3(e, 0, 0), bot + Vector3(e, 0, 0), sling)
		bx(pt, lg[1] - 0.018, lg[1] + 0.018, y - 0.012, y + 0.012, lg[2], lg[2] + 0.07, STEEL_D)              # lug
		bx(pt, lg[1] - 0.014, lg[1] + 0.014, y - 0.016, y + 0.016, lg[2] + 0.06, lg[2] + 0.12, shk)           # shackle on the lug
		bx(pt, lg[0] - 0.014, lg[0] + 0.014, y - 0.035, y + 0.035, sp[4] - 0.07, sp[4], shk)                 # shackle under the spreader
	for sx in [x - 0.24, x + 0.24]:
		for e2 in [0.0, 0.008]:
			ln(pt, Vector3(sx + e2, y, sp[5]), Vector3(x + e2, y, hook_z), sling)                      # slings to the hook
	return b


## Shotcrete manipulator (workshop dig): the Storage kit's carrier, with the boom as solid box sections on a turret at the
## carrier's front (the MEYCO Potenza photo: a heavy box boom on a low front pedestal, its lift ram below, hoses along it) and,
## while spraying, a short grey plume from the nozzle to the face `reach` metres ahead (Shotcrete2008 photos: the mist cone
## widens to the wall). `sweep` -1..1 swings the nozzle across the face. Returns the plume's hit point (x, y tiles, z m).
static func manipulator(S: Array, x: float, y: float, yaw: float, sweep: float, on: bool, reach: float, fr: int) -> Vector3:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	var yel := Color8(222, 190, 60)
	L.bx(pt, T2, -3.2, 1.2, -1.15, 1.15, 0.5, 1.6, L.rp(yel), Vector3(0.15, 0.15, 0.0))
	L.bx(pt, T2, -2.8, -1.2, -1.1, 0.0, 1.6, 2.7, L.rp(Color8(70, 76, 84)))
	L.bx(pt, T2, -2.9, -1.1, -1.2, 0.1, 2.7, 2.8, L.rp(yel))
	L.bx(pt, T2, -3.2, -2.6, 0.0, 1.0, 1.6, 2.4, L.rp(Color8(120, 124, 128)))                         # concrete pump hopper
	for s in [-1.0, 1.0]:
		L.wheel(S, T2, -2.2, s * 1.2, 0.6, 0.45)
		L.wheel(S, T2, 0.4, s * 1.2, 0.6, 0.45)
	var ty := 1.2 * sweep
	L.bx(pt, T2, 0.2, 1.2, -0.45, 0.45, 1.6, 2.2, L.rp(yel.darkened(0.2)))                           # slew turret on the deck
	var pin := Vector3(0.8, 0.0, 2.1)
	var knee := Vector3(3.4, ty * 0.35, 2.8)
	var head := Vector3(5.6, ty * 0.6, 2.8)
	L.beam(pt, T2, pin, knee, 0.34, 0.34, L.rp(yel))                                                 # base section, box
	L.beam(pt, T2, knee, head, 0.24, 0.24, L.rp(yel.lightened(0.08)))                               # telescope
	L.rod(pt, T2, Vector3(1.1, 0.0, 1.75), Vector3(2.4, ty * 0.25, 2.55), 0.07, L.rp(STEEL_L))       # lift ram
	M.dline(pt, T2, pin + Vector3(0.0, 0.2, 0.2), head + Vector3(0.0, 0.14, 0.14), Color8(30, 30, 30), Vector3(0, 0, 1))   # hose
	var tip := Vector3(6.2, ty * 0.65, 2.5)
	L.beam(pt, T2, head, tip, 0.16, 0.16, L.rp(STEEL_D))                                             # nozzle head
	var hit := Vector3(reach, ty, 1.3)
	if on:
		for k in 5:   # the mist cone, widening to the face; puffs shift a little each frame
			var a := tip.lerp(hit, float(k) / 5.0)
			var b := tip.lerp(hit, float(k + 1) / 5.0)
			var j := 0.04 * float(hs(fr, k, 3) % 3 - 1)
			var wd := 0.12 + 0.16 * float(k)
			L.beam(pt, T2, a + Vector3(0.0, j, 0.0), b + Vector3(0.0, -j, 0.0), wd, wd * 0.8, L.rp(Color8(118, 118, 112) if k % 2 == 0 else Color8(138, 136, 128)), {"edge": false})
	var c := cos(yaw)
	var sn := sin(yaw)
	return Vector3(x + (hit.x * c - hit.y * sn) / 4.0, y + (hit.x * sn + hit.y * c) / 4.0, hit.z)


## Dunnage: timber bearers on the slab that a part waits on (z 0 .. h).
static func dunnage(pt: Dictionary, x0: float, x1: float, ys: Array, h := 0.2) -> void:
	for yy in ys:
		bx(pt, x0, x1, float(yy) - 0.04, float(yy) + 0.04, 0.0, h, TIMBER.darkened(0.15))


## The second bridge's girder waiting on dunnage before it is lifted (box girder, walkway handrail posts, end-truck seats).
static func girder_down(pt: Dictionary, x: float, y0: float, y1: float, z0: float) -> void:
	bx(pt, x - 0.12, x + 0.12, y0, y1, z0, z0 + 0.45, Color8(240, 190, 40))
	bx(pt, x - 0.12, x + 0.12, y0, y0 + 0.08, z0 + 0.45, z0 + 0.5, Color8(200, 150, 30))
	bx(pt, x - 0.12, x + 0.12, y1 - 0.08, y1, z0 + 0.45, z0 + 0.5, Color8(200, 150, 30))
	var k := 0
	var yy := y0 + 0.3
	while yy < y1 - 0.2:   # walkway handrail stanchions (the walkway in the bridge-crane photo)
		bx(pt, x + 0.1, x + 0.12, yy - 0.01, yy + 0.01, z0 + 0.45, z0 + 1.45, YEL.darkened(0.1))
		yy += 0.5
		k += 1
	ln(pt, Vector3(x + 0.11, y0 + 0.3, z0 + 1.45), Vector3(x + 0.11, y0 + 0.3 + 0.5 * (k - 1), z0 + 1.45), YEL)


## An end truck on dunnage: frame, two wheels, the travel motor and gearbox (Ows bridge crane installation photo).
static func end_truck(pt: Dictionary, x: float, y: float) -> void:
	dunnage(pt, x - 0.25, x + 0.25, [y - 0.05, y + 0.05], 0.15)
	bx(pt, x - 0.22, x + 0.22, y - 0.08, y + 0.08, 0.15, 0.7, Color8(200, 150, 30))
	for wx in [x - 0.14, x + 0.14]:
		disc_y(pt, wx, y - 0.09, 0.42, 0.09, 0.03, STEEL_D)
	bx(pt, x - 0.06, x + 0.06, y + 0.08, y + 0.2, 0.25, 0.6, Color8(60, 110, 170))   # motor + gearbox


## A booth wall panel run along y = py (facing +y), x0..x1: white panels 0.5 tile (2 m) wide to 3.6 m with dark joints and
## the light box along the top; `frame_to` x: beyond it only the posts stand (panels not hung yet).
static func booth_wall(pt: Dictionary, py: float, x0: float, x1: float, frame_to: float) -> void:
	var x := x0
	while x < x1 - 0.01:
		var xe := minf(x + 0.5, x1)
		bx(pt, x - 0.015, x + 0.015, py, py + 0.05, 0.0, 3.8, STEEL_L)   # post
		if xe <= frame_to + 0.01:
			bx(pt, x + 0.015, xe - 0.015, py, py + 0.04, 0.0, 3.6, BOOTH_W)
			bx(pt, x + 0.06, xe - 0.06, py + 0.04, py + 0.07, 3.05, 3.45, Color8(240, 240, 226))   # light box
		x = xe
	bx(pt, x1 - 0.015, x1 + 0.015, py, py + 0.05, 0.0, 3.8, STEEL_L)
	ln(pt, Vector3(x0, py + 0.05, 3.8), Vector3(x1, py + 0.05, 3.8), STEEL_L, Vector3(0, 1, 0))   # head rail


## The exhaust filter bank at the booth's far end (x = px, facing +x): frames of dark filter mats over the grate.
static func filter_bank(pt: Dictionary, px: float, y0: float, y1: float, z1: float) -> void:
	bx(pt, px - 0.08, px, y0, y1, 0.0, z1, FILTER)
	var yy := y0
	while yy <= y1 + 0.001:
		bx(pt, px, px + 0.015, yy - 0.012, yy + 0.012, 0.0, z1, STEEL_L)
		yy += 0.5
	for zz in [0.05, z1 * 0.5, z1]:
		ln(pt, Vector3(px + 0.016, y0, zz), Vector3(px + 0.016, y1, zz), STEEL_L, Vector3(1, 0, 0))


## The ceiling filter plenum's frame (a grid of light steel at 3.8 m) over x0..x1, y0..y1, carried on the wall posts.
static func plenum(pt: Dictionary, x0: float, x1: float, y0: float, y1: float) -> void:
	var x := x0
	while x <= x1 + 0.001:
		ln(pt, Vector3(x, y0, 3.8), Vector3(x, y1, 3.8), STEEL_L)
		x += 0.5
	var y := y0
	while y <= y1 + 0.001:
		ln(pt, Vector3(x0, y, 3.8), Vector3(x1, y, 3.8), STEEL_L)
		y += 1.0
