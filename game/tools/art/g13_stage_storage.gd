extends "res://tools/art/g13_floor_kit.gd"
## G13 FLR-02-R: the shared drawing kit for the DIG and FIT-OUT stages of the full floors (Storage and Vehicle
## workshop; the stage scripts are tools/art/g13_floor_storage_stage.gd and g13_floor_workshop_stage.gd). Nothing here
## changes the approved floors: a stage script builds its own scene from the approved generators' functions and this kit.
## Units as the kit: x, y in tiles (4 m), z in metres; vehicles are drawn in local metres through a sub-pose.
## Research: docs/g13/stages/RESEARCH.md (drill jumbo, NATM face, mesh + shotcrete, LHD, bridge cranes, racking, crusher).
const ROCKS := [Color8(88, 80, 70), Color8(104, 96, 84), Color8(74, 68, 60), Color8(118, 108, 92), Color8(96, 90, 82)]
const FRESH := [Color8(122, 112, 96), Color8(134, 124, 106), Color8(110, 102, 88), Color8(142, 130, 112)]
const SHOT := [Color8(146, 144, 136), Color8(134, 133, 126), Color8(152, 150, 142)]
const SHOT_WET := [Color8(96, 98, 98), Color8(88, 90, 92)]
const MESHC := Color8(150, 126, 96)
const OXIDE := Color8(160, 74, 52)
const GALV := Color8(176, 182, 184)
const TARPC := Color8(64, 104, 148)
const CONE := Color8(232, 110, 40)
const SPARK := Color8(255, 226, 150)
const CRATE_C := [Color8(150, 134, 100), Color8(120, 130, 120), Color8(96, 108, 130)]
const ORANGE_M := Color8(214, 112, 38)   # mining yellow/orange machines (LHD, jumbo carrier)
const HAT := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(236, 134, 38),
	"plate": Color8(210, 214, 206), "helm": Color8(236, 236, 228), "visor": Color8(60, 66, 60), "boot": Color8(50, 46, 40),
	"head": "open", "bulk": 2.0, "web": Color8(210, 214, 206)}      # miner: orange overalls, white hat, reflective bands
const FITTER := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(244, 108, 30),
	"plate": Color8(210, 214, 206), "helm": Color8(240, 200, 50), "visor": Color8(60, 66, 60), "boot": Color8(50, 46, 40),
	"head": "open", "bulk": 2.0, "web": Color8(210, 214, 206)}
const HIVIS := {"role": "scale", "weapon": "carbine", "wlen": 0.4, "pack": "none", "suit": Color8(226, 224, 60),
	"plate": Color8(210, 214, 206), "helm": Color8(236, 236, 228), "visor": Color8(60, 66, 60), "boot": Color8(50, 46, 40),
	"head": "open", "bulk": 2.0, "web": Color8(210, 214, 206)}


static func hs(a: int, b: int, c := 0) -> int:
	return posmod((a * 73856093) ^ (b * 19349663) ^ (c * 83492791), 1000)


static func stage_t(stage: String) -> float:
	return 0.33 if stage.ends_with("1") else 0.67


## A rock (or shotcrete) wall: plane at p facing +x (axis "x", spans y a0..a1) or +y (axis "y", spans x a0..a1), built from
## 1 m blocks that stand proud by up to `rough` tiles so the face is lumpy, z0..z1 metres. `frac` < 1 builds only that
## fraction of the span from a0 (the rest is left open).
static func rock_wall(pt: Dictionary, axis: String, p: float, a0: float, a1: float, z0: float, z1: float, seed: int,
		cols: Array, rough := 0.12, frac := 1.0, cell := 0.2, _zcell := 0.7) -> void:
	# blasted rock: columns of uneven width, each split into facets at its own heights (no joints line up along the wall),
	# facets stand proud by different amounts, the top edge is uneven, with cracks and half drill holes
	var end := a0 + (a1 - a0) * frac
	var a := a0
	var i := 0
	while a < end - 0.001:
		var h0 := hs(i, 0, seed)
		var wd := minf(cell * (0.7 + 2.2 * float(h0 % 10) / 9.0), end - a)
		var top := z1 - (0.9 * float(hs(i, 1, seed) % 10) / 9.0 if z1 > 2.0 else 0.0)
		var z := z0
		var k := 0
		while z < top - 0.05:
			var hh := hs(i, k + 2, seed)
			var zn := minf(z + 0.45 + 1.5 * float(hh % 10) / 9.0, top)
			if top - zn < 0.4:
				zn = top
			var bump := rough * (0.1 + 2.2 * float((hh / 10) % 10) / 9.0)
			var col: Color = (cols[hh % cols.size()] as Color).lightened(float((hh / 7) % 7 - 3) * 0.05)
			if axis == "x":
				bx(pt, p - 0.4, p + bump, a, a + wd, z, zn, col, Vector3.ZERO, {"edge": false})
			else:
				bx(pt, a, a + wd, p - 0.4, p + bump, z, zn, col, Vector3.ZERO, {"edge": false})
			if hh % 9 == 0:   # a crack along the facet
				if axis == "x":
					bx(pt, p + bump, p + bump + 0.015, a, a + 0.025, z, zn, Color8(30, 27, 23), Vector3.ZERO, {"edge": false})
				else:
					bx(pt, a, a + 0.025, p + bump, p + bump + 0.015, z, zn, Color8(30, 27, 23), Vector3.ZERO, {"edge": false})
			if hh % 11 == 0 and zn - z > 0.7:   # half a drill hole left from the round
				var zh := z + 0.35
				if axis == "x":
					bx(pt, p + bump, p + bump + 0.015, a + wd * 0.4, a + wd * 0.4 + 0.03, zh, zh + 0.5, Color8(18, 16, 14), Vector3.ZERO, {"edge": false})
				else:
					bx(pt, a + wd * 0.4, a + wd * 0.4 + 0.03, p + bump, p + bump + 0.015, zh, zh + 0.5, Color8(18, 16, 14), Vector3.ZERO, {"edge": false})
			z = zn
			k += 1
		a += wd
		i += 1


## Welded-wire mesh pinned to a wall plane (0.5 m grid) over frac of the span, plus rock bolts with plates.
static func mesh_wall(pt: Dictionary, axis: String, p: float, a0: float, a1: float, z0: float, z1: float, frac := 1.0) -> void:
	var end := a0 + (a1 - a0) * frac
	var a := a0
	while a <= end + 0.001:
		if axis == "x":
			ln(pt, Vector3(p, a, z0), Vector3(p, a, z1), MESHC, Vector3(1, 0, 0))
		else:
			ln(pt, Vector3(a, p, z0), Vector3(a, p, z1), MESHC, Vector3(0, 1, 0))
		a += 0.125
	var z := z0
	while z <= z1 + 0.001:
		if axis == "x":
			ln(pt, Vector3(p, a0, z), Vector3(p, end, z), MESHC, Vector3(1, 0, 0))
		else:
			ln(pt, Vector3(a0, p, z), Vector3(end, p, z), MESHC, Vector3(0, 1, 0))
		z += 0.5
	var b := a0 + 0.25
	while b < end:
		for zb in [z0 + 1.0, z0 + 2.4]:
			if zb < z1 - 0.2:
				if axis == "x":
					bx(pt, p, p + 0.02, b - 0.02, b + 0.02, zb, zb + 0.15, STEEL_L)
				else:
					bx(pt, b - 0.02, b + 0.02, p, p + 0.02, zb, zb + 0.15, STEEL_L)
		b += 0.5


## Orange survey-paint drill pattern on a face (the holes of the next round).
static func drill_marks(pt: Dictionary, axis: String, p: float, a0: float, a1: float, z0: float, z1: float) -> void:
	var a := a0 + 0.1
	var row := 0
	while a < a1:
		var z := z0 + 0.4 + (0.3 if row % 2 == 1 else 0.0)
		while z < z1 - 0.2:
			if axis == "x":
				bx(pt, p, p + 0.02, a - 0.012, a + 0.012, z, z + 0.14, CONE, Vector3.ZERO, {"edge": false})
			else:
				bx(pt, a - 0.012, a + 0.012, p, p + 0.02, z, z + 0.14, CONE, Vector3.ZERO, {"edge": false})
			z += 0.65
		a += 0.16
		row += 1


## A pile of blasted muck: angular blocks heaped to a cone, rx/ry radii in tiles, h metres.
static func muck_pile(pt: Dictionary, cx: float, cy: float, rx: float, ry: float, h: float, seed: int, n := 26) -> void:
	for i in n:
		var q := hs(i, seed, 7)
		var ang := TAU * float(q) / 1000.0
		var rr := sqrt(float((q * 7) % 1000) / 1000.0)
		var px := cx + cos(ang) * rx * rr
		var py := cy + sin(ang) * ry * rr
		var top := h * (1.0 - rr * 0.85) * (0.8 + 0.2 * float(q % 5) / 4.0)
		var s := 0.05 + 0.025 * float(q % 4)
		bx(pt, px - s, px + s, py - s, py + s, 0.0, maxf(0.18, top), ROCKS[q % ROCKS.size()], Vector3.ZERO, {"edge": false})


## Temporary string light: a cable run with a lamp every step (tiles) and a soft glow.
static func lamp_string(pt: Dictionary, a: Vector3, b: Vector3, step := 0.9, on := true) -> void:
	ln(pt, a, b, Color8(20, 20, 18))
	var n := maxi(1, int(a.distance_to(b) / step))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		bx(pt, q.x - 0.03, q.x + 0.03, q.y - 0.03, q.y + 0.03, q.z - 0.2, q.z - 0.05, LAMP if on else STEEL_D)
		if on:
			glow(pt, Vector3(q.x, q.y, q.z - 0.25), 1.2, Color(1.0, 0.86, 0.55, 0.12))


## Lay-flat / spiral ventilation duct along a polyline (a, b are tiles + metres), with hangers.
static func duct(pt: Dictionary, a: Vector3, b: Vector3, r := 0.35, col := Color8(222, 150, 40)) -> void:
	rod(pt, a, b, r, col)
	var n := maxi(1, int(a.distance_to(b) / 0.5))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		if i % 2 == 0:
			ln(pt, q, q + Vector3(0, 0, 0.5), STEEL_D)


## Axial duct fan on a stand: spinning blades seen on its mouth (face on +x), `spin` turns per loop.
static func duct_fan(pt: Dictionary, x: float, y: float, r: float, spin: float) -> void:
	bx(pt, x - 0.05, x + 0.05, y - 0.12, y + 0.12, 0.0, 0.5, STEEL_D)
	cz(pt, x, y, 0.5, 1.5, r, Color8(200, 140, 40), 12)
	var fa := TAU * PH * spin
	for k in 4:
		ln(pt, Vector3(x, y, 1.5), Vector3(x + 0.02, y + cos(fa + k * PI / 2.0) * r / 4.0 * 0.85, 1.5 + sin(fa + k * PI / 2.0) * 0.4),
			Color8(40, 40, 40), Vector3(0, 0, 1))


static func cone_b(pt: Dictionary, x: float, y: float) -> void:
	cz(pt, x, y, 0.0, 0.7, 0.2, CONE, 8, 0.05)
	bx(pt, x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.0, 0.04, HAZ_K)


static func crate_b(pt: Dictionary, x: float, y: float, lx: float, ly: float, h: float, seed: int, z0 := 0.0) -> void:
	bx(pt, x, x + lx, y, y + ly, z0, z0 + h, CRATE_C[seed % CRATE_C.size()])
	bx(pt, x - 0.01, x + lx + 0.01, y - 0.01, y + 0.02, z0 + h * 0.45, z0 + h * 0.55, HAZ_K, Vector3.ZERO, {"edge": false})


static func tarp(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	# a machine under a sheet: the sheet tented over the shape, lashed with straps
	bx(pt, x0, x1, y0, y1, z0, z1 - 0.15, TARPC)
	bx(pt, x0 + 0.05, x1 - 0.05, y0 + 0.05, y1 - 0.05, z1 - 0.15, z1, TARPC.lightened(0.12))
	for k in 3:
		var u := lerpf(x0, x1, (k + 0.5) / 3.0)
		bx(pt, u - 0.012, u + 0.012, y0 - 0.005, y1 + 0.005, z0, z1, Color8(220, 190, 70), Vector3.ZERO, {"edge": false})


## Tube scaffold: posts, ledgers every 2 m, galvanised deck at each lift, handrails, diagonal brace, access ladder.
static func scaffold(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, decks := 2) -> void:
	for p in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x0, y1), Vector2(x1, y1)]:
		bx(pt, p.x - 0.015, p.x + 0.015, p.y - 0.015, p.y + 0.015, 0.0, h + 1.0, GALV, Vector3.ZERO, {"edge": false})
	var n := maxi(1, int((x1 - x0) / 0.5))
	for k in n + 1:
		var u := lerpf(x0, x1, float(k) / n)
		if k > 0 and k < n:
			bx(pt, u - 0.012, u + 0.012, y1 - 0.012, y1 + 0.012, 0.0, h + 1.0, GALV, Vector3.ZERO, {"edge": false})
	for d in decks:
		var z := h * float(d + 1) / float(decks)
		bx(pt, x0, x1, y0, y1, z - 0.1, z, GALV.darkened(0.15))
		ln(pt, Vector3(x0, y1, z + 0.5), Vector3(x1, y1, z + 0.5), GALV)
		ln(pt, Vector3(x0, y1, z + 1.0), Vector3(x1, y1, z + 1.0), GALV)
		ln(pt, Vector3(x1, y0, z + 0.5), Vector3(x1, y1, z + 0.5), GALV)
		ln(pt, Vector3(x1, y0, z + 1.0), Vector3(x1, y1, z + 1.0), GALV)
		ln(pt, Vector3(x0, y1, z - h / decks), Vector3(x1, y1, z), GALV)       # diagonal brace
	bx(pt, x1 + 0.02, x1 + 0.06, y0 + 0.05, y0 + 0.2, 0.0, h, STEEL_L)           # ladder stiles
	var r := 0.3
	while r < h:
		bx(pt, x1 + 0.02, x1 + 0.06, y0 + 0.05, y0 + 0.2, r, r + 0.03, STEEL_D)
		r += 0.4


## Racking: `frames` upright frames along x (each two posts and bracing), beams on `beam_lv` levels (0 = bare uprights)
## and pallets on the first `loaded` levels. Orange beams, blue uprights as the finished store.
static func rack_part(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, beam_lv: int, loaded: int, seed: int) -> void:
	var n := maxi(1, int((x1 - x0) / 0.3))
	for i in n + 1:
		var x := lerpf(x0, x1 - 0.04, float(i) / n)
		for yy in [y0, y1 - 0.04]:
			bx(pt, x, x + 0.04, yy, yy + 0.04, 0.0, h, Color8(60, 88, 150))
		ln(pt, Vector3(x + 0.02, y0 + 0.02, 0.2), Vector3(x + 0.02, y1 - 0.02, h * 0.5), Color8(60, 88, 150), Vector3(1, 0, 0))
		ln(pt, Vector3(x + 0.02, y1 - 0.02, 0.2), Vector3(x + 0.02, y0 + 0.02, h * 0.5), Color8(60, 88, 150), Vector3(1, 0, 0))
	for l in beam_lv:
		var z := 0.4 + l * 1.5
		for yy in [y0, y1 - 0.04]:
			bx(pt, x0, x1, yy, yy + 0.04, z, z + 0.14, Color8(220, 120, 40))
		if l < loaded:
			for j in n:
				var q := hs(j, l, seed)
				if q % 5 != 0:
					var a := lerpf(x0, x1, float(j) / n) + 0.03
					bx(pt, a, a + (x1 - x0) / n - 0.06, y0 + 0.06, y1 - 0.06, z + 0.14, z + 0.14 + 0.6 + 0.12 * float(q % 3),
						CRATE_C[q % 3] if q % 2 == 0 else Color8(176, 140, 90))


## Welding sparks / arc flash at a point; flicker by loop phase so it differs from frame to frame.
static func arc(pt: Dictionary, x: float, y: float, z: float, on: bool, seed := 0) -> void:
	if not on:
		return
	var f := hs(int(PH * 24.0), seed, 3)
	if f % 3 == 0:
		return
	glow(pt, Vector3(x, y, z), 1.6, Color(0.7, 0.85, 1.0, 0.35))
	for k in 5:
		var q := hs(int(PH * 24.0), k, seed)
		var dx := (float(q % 100) / 100.0 - 0.5) * 0.28
		var dy := (float((q / 100) % 10) / 10.0 - 0.5) * 0.28
		bx(pt, x + dx - 0.008, x + dx + 0.008, y + dy - 0.008, y + dy + 0.008, maxf(0.02, z - 0.1 * float(q % 7)), z + 0.03 - 0.1 * float(q % 7), SPARK, Vector3.ZERO, {"edge": false})
	bx(pt, x - 0.015, x + 0.015, y - 0.015, y + 0.015, z - 0.02, z + 0.02, Color8(255, 255, 255), Vector3.ZERO, {"edge": false})


# ------------------------------------------------------------------ mining machines (local metres, +f forward)
## Open ROPS cab with a seated operator in hi-vis and a white helmet (local metres; x0..x1 along, y0..y1 across).
static func rops(pt: Dictionary, T2: Dictionary, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color) -> void:
	for px in [x0, x1]:
		for py in [y0, y1]:
			L.bx(pt, T2, px - 0.05, px + 0.05, py - 0.05, py + 0.05, z0, z1, L.rp(STEEL_D))
	L.bx(pt, T2, x0 - 0.12, x1 + 0.12, y0 - 0.12, y1 + 0.12, z1, z1 + 0.1, L.rp(col))
	var ym := (y0 + y1) * 0.5
	L.bx(pt, T2, x0 + 0.1, x0 + 0.55, ym - 0.3, ym + 0.3, z0, z0 + 0.45, L.rp(Color8(40, 42, 44)))             # seat
	L.bx(pt, T2, x0 + 0.1, x0 + 0.2, ym - 0.3, ym + 0.3, z0 + 0.45, z0 + 1.2, L.rp(Color8(40, 42, 44)))        # back
	L.bx(pt, T2, x0 + 0.25, x0 + 0.6, ym - 0.24, ym + 0.24, z0 + 0.45, z0 + 1.1, L.rp(Color8(226, 224, 60)))   # hi-vis torso
	L.bx(pt, T2, x0 + 0.25, x0 + 0.6, ym - 0.25, ym + 0.25, z0 + 0.72, z0 + 0.78, L.rp(Color8(215, 218, 210)))  # reflective band
	L.bx(pt, T2, x0 + 0.3, x0 + 0.58, ym - 0.12, ym + 0.12, z0 + 1.1, z0 + 1.4, L.rp(Color8(216, 170, 140)))    # head
	L.bx(pt, T2, x0 + 0.27, x0 + 0.62, ym - 0.15, ym + 0.15, z0 + 1.3, z0 + 1.46, L.rp(Color8(240, 240, 232))) # white helmet
	L.bx(pt, T2, x0 + 0.6, x0 + 1.05, ym - 0.3, ym - 0.2, z0 + 0.6, z0 + 0.72, L.rp(Color8(226, 224, 60)))     # arm to the controls
	L.bx(pt, T2, x0 + 0.95, x0 + 1.15, ym - 0.3, ym - 0.1, z0 + 0.3, z0 + 0.75, L.rp(Color8(30, 30, 30)))      # joystick console
	for py in [y0, y1]:
		L.bx(pt, T2, x1 - 0.02, x1 + 0.12, py - 0.1, py + 0.1, z1 - 0.15, z1, L.rp(LAMP))                        # roof work lamps


## Two-boom drill jumbo, about 11 m long with booms out, 2.3 m wide, 3 m to the canopy (Sandvik DD / Epiroc Boomer class):
## articulated carrier, ROPS cab with its operator, hose reel, jacks down, two booms each with lift ram, extension, feed
## beam, rock drill (drifter) on the feed and drill steel into the hole, hose bundles, work lamps.
## `reach` 0..1 booms out to the face, `feed` 0..1 the drifter travelling along its feed (the cycle of one hole).
static func jumbo(S: Array, x: float, y: float, yaw: float, reach: float, feed: float, lift := 0.0) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	var yel := Color8(235, 190, 50)
	L.bx(pt, T2, -5.3, -0.5, -1.15, 1.15, 0.55, 1.5, L.rp(ORANGE_M), Vector3(0.15, 0.15, 0.0))               # rear frame: engine and pumps
	L.bx(pt, T2, -5.1, -3.6, -1.2, 1.2, 1.5, 1.95, L.rp(Color8(176, 84, 34)))                               # engine hood
	L.bx(pt, T2, -5.7, -5.2, -0.9, 0.9, 0.9, 2.2, L.rp(Color8(60, 64, 68)))                                  # cable and water hose reel
	L.bx(pt, T2, -5.75, -5.15, -0.15, 0.15, 1.35, 1.75, L.rp(yel))
	L.bx(pt, T2, -0.5, 0.5, -0.8, 0.8, 0.65, 1.4, L.rp(Color8(60, 64, 68)))                                  # articulation joint
	L.bx(pt, T2, -0.1, 0.1, -0.1, 0.1, 0.5, 1.9, L.rp(yel))                                                  # pivot pin
	L.bx(pt, T2, 0.5, 2.5, -1.15, 1.15, 0.55, 1.5, L.rp(ORANGE_M), Vector3(0.15, 0.15, 0.0))                # front frame
	rops(pt, T2, -3.5, -1.7, -1.1, 0.05, 1.5, 3.0, ORANGE_M)
	for s in [-1.0, 1.0]:
		L.wheel(S, T2, -3.4, s * 1.3, 0.66, 0.45)
		L.wheel(S, T2, 1.4, s * 1.3, 0.66, 0.45)
	for jx in [-4.4, 2.0]:   # stabiliser jacks set down on the floor while drilling
		for s in [-1.0, 1.0]:
			L.bx(pt, T2, jx - 0.12, jx + 0.12, s * 1.15 - 0.1 + s * 0.2, s * 1.15 + 0.1 + s * 0.2, 0.05, 0.9, L.rp(Color8(70, 74, 78)))
			L.bx(pt, T2, jx - 0.3, jx + 0.3, s * 1.35 - 0.3, s * 1.35 + 0.3, 0.0, 0.07, L.rp(STEEL_D))
	var dr := fposmod(feed, 1.0)
	for s in [-1.0, 1.0]:
		var by: float = s * 0.9
		var tip: float = 2.6 + 3.2 * reach                              # end of the boom, where the feed beam starts
		var zt: float = 2.3 + 0.55 * s * 0.5 + 0.5 * lift
		L.bx(pt, T2, 1.0, 2.2, by - 0.3, by + 0.3, 1.5, 2.1, L.rp(Color8(90, 96, 100)))                         # boom turret
		L.beam(pt, T2, Vector3(1.7, by, 1.9), Vector3(tip, by, zt - 0.1), 0.36, 0.42, L.rp(yel))               # boom arm
		L.beam(pt, T2, Vector3(tip - 1.0, by, zt - 0.1), Vector3(tip + 0.4, by, zt), 0.28, 0.3, L.rp(Color8(214, 168, 40)))   # extension
		L.beam(pt, T2, Vector3(1.3, by * 1.4, 1.2), Vector3(2.8, by, 2.0), 0.15, 0.15, L.rp(Color8(60, 64, 68)))   # lift ram
		L.beam(pt, T2, Vector3(1.6, by * 0.7, 2.5), Vector3(tip * 0.7 + 0.5, by, zt - 0.05), 0.11, 0.11, L.rp(Color8(176, 180, 184)))   # chrome ram
		L.beam(pt, T2, Vector3(tip - 1.6, by, zt + 0.2), Vector3(tip + 2.2, by, zt + 0.2), 0.26, 0.3, L.rp(Color8(78, 84, 92)))   # feed beam
		L.bx(pt, T2, tip + 2.1, tip + 2.5, by - 0.2, by + 0.2, zt, zt + 0.4, L.rp(Color8(60, 64, 68)))          # centraliser at the front
		var dx: float = tip - 1.2 + 2.6 * dr
		L.bx(pt, T2, dx - 0.45, dx + 0.25, by - 0.22, by + 0.22, zt, zt + 0.5, L.rp(Color8(200, 60, 40)))       # rock drill on its feed
		L.beam(pt, T2, Vector3(dx + 0.25, by, zt + 0.2), Vector3(tip + 3.2, by, zt + 0.2), 0.05, 0.05, L.rp(STEEL_L))   # drill steel
		M.dline(pt, T2, Vector3(-5.2, by * 0.3, 1.9), Vector3(1.7, by, 2.0), Color8(20, 20, 18), Vector3(0, 0, 1))          # hose bundle
		M.dline(pt, T2, Vector3(1.7, by, 2.0), Vector3(dx - 0.4, by, zt + 0.55), Color8(30, 60, 140), Vector3(0, 0, 1))
		L.bx(pt, T2, tip - 0.6, tip - 0.4, by - 0.08, by + 0.08, zt + 0.35, zt + 0.5, L.rp(LAMP))               # work lamp on the boom


## Seated crew member on a vehicle is part of the machine; this is a person on foot with a tool, `job` for the pose frame.
static func crew(S: Array, kit: Dictionary, x: float, y: float, k: int, working: bool) -> void:
	fig(S, kit, x, y, k, "act_0" if working else "idle")


## Hose lying on the floor along a polyline of tile points, with yellow couplings.
static func floor_hose(pt: Dictionary, pts: Array, col := Color8(24, 24, 22)) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(2, int(a.distance_to(b) / 0.06))
		for k in n:
			var q: Vector2 = a.lerp(b, float(k) / n)
			var r: Vector2 = a.lerp(b, float(k + 1) / n)
			bx(pt, minf(q.x, r.x) - 0.02, maxf(q.x, r.x) + 0.02, minf(q.y, r.y) - 0.02, maxf(q.y, r.y) + 0.02, 0.0, 0.07, col, Vector3.ZERO, {"edge": false})
		var m: Vector2 = a.lerp(b, 0.5)
		bx(pt, m.x - 0.03, m.x + 0.03, m.y - 0.03, m.y + 0.03, 0.0, 0.1, Color8(226, 190, 50), Vector3.ZERO, {"edge": false})


## Hand-held shotcrete lance: the operator, the nozzle held to the wall at (tx, ty, tz) and the hose looping back to the pump.
static func sprayer(S: Array, x: float, y: float, nx: float, ny: float, nz: float, pump: Vector2, on: bool) -> void:
	# the operator stands on the floor at (x, y); the nozzle is held at (nx, ny, nz), about a metre from the wall behind it
	var pt := M.part(S, 1)
	fig(S, HIVIS, x, y, 6, "act_0" if on else "idle")
	var hand := Vector3(x + (nx - x) * 0.3, y + (ny - y) * 0.3, 1.25)
	rod(pt, hand, Vector3(nx, ny, nz), 0.022, STEEL_L)                                                       # the lance
	bx(pt, nx - 0.02, nx + 0.02, ny - 0.02, ny + 0.02, nz - 0.04, nz + 0.04, STEEL_D)                      # nozzle
	var mid := Vector2((x + pump.x) * 0.5, (y + pump.y) * 0.5 + 0.35)
	floor_hose(pt, [pump, mid, Vector2(x + 0.12, y + 0.15)])
	rod(pt, Vector3(x + 0.12, y + 0.15, 0.07), hand, 0.03, Color8(24, 24, 22))                              # the hose rises to the lance
	if on:
		var f := hs(int(PH * 24.0), 3, 8)
		var d := Vector2(nx - x, ny - y).normalized() * 0.28
		for k in 6:
			var u := float(k) / 6.0
			var px := nx + d.x * u
			var py := ny + d.y * u
			bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, nz - 0.05 + 0.05 * float((f + k) % 3), nz + 0.02 + 0.05 * float((f + k) % 3), Color8(150, 150, 146), Vector3.ZERO, {"edge": false})
		glow(pt, Vector3(nx + d.x, ny + d.y, nz), 1.5, Color(0.7, 0.7, 0.68, 0.22))


## Tyre marks of a loader on the slab: two dark tracks along a polyline of tile points.
static func tyre_marks(pt: Dictionary, pts: Array, gauge := 0.12) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a)
		var n := d.orthogonal().normalized() * gauge
		var m := maxi(2, int(d.length() / 0.15))
		for k in m:
			if hs(k, i, 77) % 4 == 0:
				continue
			var p := a + d * (float(k) / m)
			var q := a + d * (float(k) + 0.8) / m
			for sgn in [-1.0, 1.0]:
				var pa: Vector2 = p + n * sgn
				var pb: Vector2 = q + n * sgn
				bx(pt, minf(pa.x, pb.x) - 0.012, maxf(pa.x, pb.x) + 0.012, minf(pa.y, pb.y) - 0.012, maxf(pa.y, pb.y) + 0.012, 0.0, 0.008, Color8(34, 34, 32), Vector3.ZERO, {"edge": false})


## Red and white barrier rail on posts with a lamp on every other post.
static func barrier_rail(pt: Dictionary, a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(a.distance_to(b) / 0.6))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		bx(pt, q.x - 0.02, q.x + 0.02, q.y - 0.02, q.y + 0.02, 0.0, 1.0, STEEL_D, Vector3.ZERO, {"edge": false})
		if i % 2 == 0:
			bx(pt, q.x - 0.03, q.x + 0.03, q.y - 0.03, q.y + 0.03, 1.0, 1.1, Color8(255, 236, 190))
			glow(pt, Vector3(q.x, q.y, 1.15), 1.2, Color(1.0, 0.86, 0.5, 0.14))
	haz(pt, Vector3(a.x, a.y, 0.85), Vector3(b.x, b.y, 0.85), n * 2, Vector3(0, 0, 1))
	haz(pt, Vector3(a.x, a.y, 0.6), Vector3(b.x, b.y, 0.6), n * 2, Vector3(0, 0, 1))



## Load-haul-dump loader (the Cobar / Sandvik LH shape: very wide bucket, huge tyres, articulated, low body).
## `lift` 0..1 raises the bucket, `loaded` shows muck heaped in it.
static func lhd(S: Array, x: float, y: float, yaw: float, lift: float, loaded: bool, col := ORANGE_M) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, -3.4, -0.2, -1.1, 1.1, 0.55, 1.7, L.rp(col), Vector3(0.15, 0.15, 0.0))             # rear: engine and cab block
	rops(pt, T2, -3.0, -1.3, -1.05, 0.0, 1.7, 2.9, col)
	for hy in [-0.8, 0.8]:
		L.bx(pt, T2, 3.5, 3.6, hy - 0.1, hy + 0.1, 0.7, 0.9, L.rp(LAMP))
	L.bx(pt, T2, -0.2, 0.9, -0.9, 0.9, 0.7, 1.3, L.rp(Color8(60, 64, 68)))                            # articulation joint
	L.bx(pt, T2, 0.9, 2.2, -1.1, 1.1, 0.5, 1.2, L.rp(col))                                            # front frame
	for s in [-1.0, 1.0]:
		L.wheel(S, T2, -2.0, s * 1.2, 0.95, 0.5)
		L.wheel(S, T2, 1.5, s * 1.2, 0.95, 0.5)
		M.dline(pt, T2, Vector3(1.0, s * 0.95, 1.0), Vector3(2.4, s * 0.95, 0.7 + 1.1 * lift), Color8(60, 64, 68), Vector3(0, 1, 0))   # lift arms
	var bz := 0.12 + 1.1 * lift
	L.bx(pt, T2, 2.2, 3.5, -1.3, 1.3, bz, bz + 0.95, L.rp(Color8(70, 64, 58)))                         # bucket
	L.bx(pt, T2, 2.35, 3.4, -1.15, 1.15, bz + 0.2, bz + 0.97, L.rp(Color8(46, 44, 42)))               # inside
	for k in 5:                                                                                      # teeth
		L.bx(pt, T2, 3.5, 3.72, -1.2 + k * 0.6, -1.0 + k * 0.6, bz, bz + 0.12, L.rp(STEEL_L))
	if loaded:
		for k in 7:
			var q := hs(k, int(x * 10.0), 9)
			L.bx(pt, T2, 2.4 + 0.15 * float(q % 6), 3.0 + 0.1 * float(q % 4), -1.0 + 0.3 * k, -0.6 + 0.3 * k, bz + 0.9, bz + 1.35 + 0.1 * float(q % 4),
				L.rp(ROCKS[q % ROCKS.size()]))


## Articulated underground truck: 4 x 4, dump body that tips (`tip` 0..1), `load` 0..1 muck in the body.
static func dump_truck(S: Array, x: float, y: float, yaw: float, tip: float, load: float) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, 1.0, 3.9, -1.2, 1.2, 0.6, 1.8, L.rp(ORANGE_M), Vector3(0.15, 0.15, 0.0))             # cab unit
	L.bx(pt, T2, 2.3, 3.9, -1.1, 0.2, 1.8, 2.8, L.rp(Color8(70, 76, 84)))
	M.dpoly(pt, T2, [Vector3(3.91, -1.0, 2.0), Vector3(3.91, 0.1, 2.0), Vector3(3.91, 0.1, 2.7), Vector3(3.91, -1.0, 2.7)], GLASS, Vector3(1, 0, 0))
	L.bx(pt, T2, -0.2, 1.0, -0.9, 0.9, 0.8, 1.2, L.rp(Color8(60, 64, 68)))
	var T3 := M.sub(T2, Vector3(-4.6, 0.0, 1.0), 0.0, -0.5 * tip)                                     # body hinges at the tail
	L.bx(pt, T3, 0.0, 4.9, -1.25, 1.25, 0.0, 0.2, L.rp(Color8(80, 76, 70)))
	L.bx(pt, T3, 0.0, 4.9, -1.25, -1.05, 0.2, 1.3, L.rp(Color8(80, 76, 70)))
	L.bx(pt, T3, 0.0, 4.9, 1.05, 1.25, 0.2, 1.3, L.rp(Color8(80, 76, 70)))
	L.bx(pt, T3, 0.0, 0.2, -1.25, 1.25, 0.2, 1.3, L.rp(Color8(80, 76, 70)))
	if load > 0.01:
		for k in 9:
			var q := hs(k, 3, 11)
			L.bx(pt, T3, 0.3 + 0.5 * k, 0.8 + 0.5 * k, -0.9 + 0.2 * float(q % 8), -0.4 + 0.2 * float(q % 8), 0.2, 0.2 + (0.6 + 0.12 * float(q % 4)) * load,
				L.rp(ROCKS[q % ROCKS.size()]))
	for s in [-1.0, 1.0]:
		L.wheel(S, T2, -3.0, s * 1.2, 0.85, 0.5)
		L.wheel(S, T2, 2.4, s * 1.2, 0.85, 0.5)


## Shotcrete manipulator: a carrier with a boom ending in a nozzle; `sweep` -1..1 swings the nozzle along the wall.
static func shotcrete_rig(S: Array, x: float, y: float, yaw: float, sweep: float, on: bool) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, -3.2, 1.2, -1.15, 1.15, 0.5, 1.6, L.rp(Color8(222, 190, 60)), Vector3(0.15, 0.15, 0.0))
	L.bx(pt, T2, -2.8, -1.2, -1.1, 0.0, 1.6, 2.7, L.rp(Color8(70, 76, 84)))
	L.bx(pt, T2, -2.9, -1.1, -1.2, 0.1, 2.7, 2.8, L.rp(Color8(222, 190, 60)))
	L.bx(pt, T2, -3.2, -2.6, 0.0, 1.0, 1.6, 2.4, L.rp(Color8(120, 124, 128)))                         # concrete pump hopper
	for s in [-1.0, 1.0]:
		L.wheel(S, T2, -2.2, s * 1.2, 0.6, 0.45)
		L.wheel(S, T2, 0.4, s * 1.2, 0.6, 0.45)
	var tipy := 1.2 * sweep
	M.dline(pt, T2, Vector3(1.0, 0.0, 1.6), Vector3(4.2, tipy * 0.6, 3.4), Color8(222, 190, 60), Vector3(0, 0, 1))
	L.bx(pt, T2, 1.0, 4.2, -0.1 + tipy * 0.3, 0.1 + tipy * 0.3, 1.6 + 0.5, 1.6 + 0.7, L.rp(Color8(222, 190, 60)))
	L.bx(pt, T2, 4.0, 4.7, tipy * 0.6 - 0.08, tipy * 0.6 + 0.08, 3.2, 3.5, L.rp(STEEL_D))              # nozzle
	if on:
		M.dline(pt, T2, Vector3(4.7, tipy * 0.6, 3.3), Vector3(6.0, tipy, 3.0), Color8(120, 122, 124), Vector3(0, 0, 1))


## Towable screw compressor: canopy with louvres, drawbar, two wheels, air outlets with hoses, lifting eye.
static func compressor(pt: Dictionary, x: float, y: float, oy := 0) -> void:
	# a 3.5 m screw compressor (Atlas Copco XAS class): canopy, louvres, two wheels, drawbar, air outlets on the +x face (oy 0)
	var hx := 0.44
	var hy := 0.22
	bx(pt, x - hx, x + hx, y - hy, y + hy, 0.45, 0.6, STEEL_D)
	bx(pt, x - hx, x + hx, y - hy, y + hy, 0.6, 1.8, Color8(222, 190, 60))
	bx(pt, x - hx - 0.02, x + hx + 0.02, y - hy - 0.02, y + hy + 0.02, 1.8, 1.88, Color8(176, 150, 40))
	for k in 5:
		bx(pt, x - hx + 0.1 + k * 0.14, x - hx + 0.17 + k * 0.14, y + hy, y + hy + 0.012, 0.85, 1.5, Color8(70, 60, 30), Vector3.ZERO, {"edge": false})
	for k in 3:
		bx(pt, x + hx, x + hx + 0.012, y - hy + 0.05 + k * 0.12, y - hy + 0.1 + k * 0.12, 0.85, 1.5, Color8(70, 60, 30), Vector3.ZERO, {"edge": false})
	bx(pt, x - hx + 0.06, x - hx + 0.2, y + hy, y + hy + 0.014, 1.1, 1.6, Color8(200, 200, 196), Vector3.ZERO, {"edge": false})   # gauge panel door
	for sy in [-hy - 0.04, hy + 0.04]:
		cz(pt, x - 0.05, y + sy, 0.0, 0.5, 0.35, Color8(30, 30, 30), 10)
	bx(pt, x + hx, x + hx + 0.45, y - 0.02, y + 0.02, 0.4, 0.45, STEEL_D)            # drawbar
	bx(pt, x + hx + 0.43, x + hx + 0.5, y - 0.04, y + 0.04, 0.2, 0.45, STEEL_D)      # jockey wheel
	for k in 2:
		cz(pt, x + hx + 0.03, y - 0.1 + k * 0.2, 0.7, 0.85, 0.04, Color8(190, 150, 60), 8)
	rod(pt, Vector3(x, y, 1.88), Vector3(x, y, 2.15), 0.03, STEEL_L)
	cz(pt, x, y, 2.15, 2.19, 0.1, STEEL_L, 8)

## Site cabin: steel container office with a door and steps, two windows, roof vent, a board by the door.
static func cabin(pt: Dictionary, x0: float, x1: float, y0: float, y1: float) -> void:
	bx(pt, x0, x1, y0, y1, 0.3, 2.9, Color8(176, 182, 176))
	bx(pt, x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, 2.9, 3.0, STEEL_D)
	for k in int((x1 - x0) / 0.12):   # corrugation ribs
		bx(pt, x0 + k * 0.12, x0 + k * 0.12 + 0.04, y1, y1 + 0.012, 0.35, 2.85, Color8(150, 156, 150), Vector3.ZERO, {"edge": false})
	pg(pt, [Vector3(x0 + 0.1, y1 + 0.02, 1.2), Vector3(x0 + 0.5, y1 + 0.02, 1.2), Vector3(x0 + 0.5, y1 + 0.02, 2.2), Vector3(x0 + 0.1, y1 + 0.02, 2.2)], Color8(70, 120, 140), Vector3(0, 1, 0))
	pg(pt, [Vector3(x1 - 0.5, y1 + 0.02, 0.35), Vector3(x1 - 0.15, y1 + 0.02, 0.35), Vector3(x1 - 0.15, y1 + 0.02, 2.2), Vector3(x1 - 0.5, y1 + 0.02, 2.2)], Color8(60, 80, 100), Vector3(0, 1, 0))
	bx(pt, x1 - 0.6, x1 - 0.05, y1, y1 + 0.2, 0.0, 0.3, STEEL_L)
	bx(pt, x0 + 0.4, x0 + 0.9, y0 + 0.2, y0 + 0.5, 3.0, 3.3, STEEL_D)


## Muck skip: open-top steel box with ribs, lifting lugs and rock inside.
static func muck_skip(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, fill: float) -> void:
	bx(pt, x0, x1, y0, y1, 0.3, 1.6, Color8(92, 90, 82))
	bx(pt, x0 + 0.05, x1 - 0.05, y0 + 0.05, y1 - 0.05, 1.55, 1.62, Color8(30, 28, 26))
	for k in 5:
		bx(pt, x0 + 0.05 + k * (x1 - x0 - 0.1) / 5.0, x0 + 0.08 + k * (x1 - x0 - 0.1) / 5.0, y1, y1 + 0.02, 0.35, 1.55, Color8(120, 118, 108), Vector3.ZERO, {"edge": false})
	for k in 2:
		rod(pt, Vector3(x0 + 0.1 + k * (x1 - x0 - 0.2), (y0 + y1) * 0.5, 1.6), Vector3(x0 + 0.1 + k * (x1 - x0 - 0.2), (y0 + y1) * 0.5, 2.0), 0.05, Color8(222, 190, 60))
	for sx in [x0 + 0.05, x1 - 0.2]:
		bx(pt, sx, sx + 0.15, y0 + 0.1, y1 - 0.1, 0.0, 0.3, STEEL_D)
	muck_pile(pt, (x0 + x1) * 0.5, (y0 + y1) * 0.5, (x1 - x0) * 0.42, (y1 - y0) * 0.42, 1.6 + 0.7 * fill, 6, 22)


## Gate works: barrier bar, lamps on posts, a sign, hoses and cable laid across the floor into the gate.
static func gate_works(pt: Dictionary, gx: float, gy: float, ax: String, hose_from: Vector2) -> void:
	# an open gate in use: a post with a lamp each side, a boom barrier raised on one post, a sign, the three site lines run in
	var a := Vector2(gx, gy)
	for k in 2:
		var o := Vector2(0.62 * (k * 2 - 1), 0.0) if ax == "n" else Vector2(0.0, 0.62 * (k * 2 - 1))
		bx(pt, a.x + o.x - 0.025, a.x + o.x + 0.025, a.y + o.y - 0.025, a.y + o.y + 0.025, 0.0, 1.3, STEEL_D)
		bx(pt, a.x + o.x - 0.035, a.x + o.x + 0.035, a.y + o.y - 0.035, a.y + o.y + 0.035, 1.3, 1.4, Color8(255, 236, 190))
		glow(pt, Vector3(a.x + o.x, a.y + o.y, 1.4), 1.6, Color(1.0, 0.86, 0.5, 0.16))
		if k == 0:
			var up := Vector2(0.3, 0.0) if ax == "n" else Vector2(0.0, 0.3)
			var tipb := Vector3(a.x + o.x + up.x, a.y + o.y + up.y, 2.3)
			ln(pt, Vector3(a.x + o.x, a.y + o.y, 1.1), tipb, Color8(236, 236, 228), Vector3(0, 0, 1))      # boom barrier, raised
			ln(pt, Vector3(a.x + o.x + 0.012, a.y + o.y, 1.1), tipb + Vector3(0.012, 0, 0), CONE, Vector3(0, 0, 1))
		else:
			bx(pt, a.x + o.x - 0.1, a.x + o.x + 0.1, a.y + o.y - 0.1, a.y + o.y + 0.1, 1.5, 2.0, Color8(236, 210, 40))   # hard hat zone sign
	for c in [[Color8(200, 70, 40), 0.0], [Color8(40, 90, 160), 0.08], [Color8(20, 20, 18), -0.1]]:
		var off: Vector2 = Vector2(0, c[1] - 0.3) if ax == "w" else Vector2(c[1] - 0.3, 0)
		ln(pt, Vector3(hose_from.x, hose_from.y, 0.04), Vector3(a.x + off.x + (0.7 if ax == "w" else 0.0), a.y + off.y + (0.7 if ax == "n" else 0.0), 0.04), c[0], Vector3(0, 0, 1))
		ln(pt, Vector3(a.x + off.x + (0.7 if ax == "w" else 0.0), a.y + off.y + (0.7 if ax == "n" else 0.0), 0.04), Vector3(a.x + off.x - 0.8 * (1 if ax == "w" else 0), a.y + off.y - 0.8 * (1 if ax == "n" else 0), 0.04), c[0], Vector3(0, 0, 1))

# ================================================================== fit-out kit
const TIMBER := Color8(168, 134, 88)
const HIV_O := Color8(240, 112, 28)


## A short horizontal cylinder with its axis along y (flywheel, cable drum flange, turntable): centre tile (x, y), z metres.
static func disc_y(pt: Dictionary, x: float, y: float, z: float, r: float, thick: float, col: Color) -> void:
	rod(pt, Vector3(x, y - thick * 0.5, z), Vector3(x, y + thick * 0.5, z), r, col)


## Timber-battened export crate on a pallet, strapped, with a stencil and handling marks.
static func wrapped_crate(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, seed: int) -> void:
	for k in 3:   # pallet boards and bearers
		bx(pt, x0, x1, y0 + k * (y1 - y0 - 0.06) / 2.0, y0 + k * (y1 - y0 - 0.06) / 2.0 + 0.06, 0.0, 0.14, TIMBER.darkened(0.2))
	bx(pt, x0, x1, y0, y1, 0.14, 0.2, TIMBER.darkened(0.1))
	bx(pt, x0 + 0.01, x1 - 0.01, y0 + 0.01, y1 - 0.01, 0.2, 0.2 + h, TIMBER)
	var n := maxi(2, int((x1 - x0) / 0.12))
	for i in n + 1:   # vertical battens
		var u := lerpf(x0, x1, float(i) / n)
		bx(pt, u - 0.01, u + 0.01, y1, y1 + 0.012, 0.2, 0.2 + h, TIMBER.darkened(0.25), Vector3.ZERO, {"edge": false})
	bx(pt, x0, x1, y1, y1 + 0.014, 0.2 + h * 0.5 - 0.03, 0.2 + h * 0.5 + 0.03, TIMBER.darkened(0.25), Vector3.ZERO, {"edge": false})   # diagonal-less mid rail
	for sx in [x0 + (x1 - x0) * 0.25, x0 + (x1 - x0) * 0.75]:   # steel strapping
		bx(pt, sx - 0.012, sx + 0.012, y0 - 0.006, y1 + 0.006, 0.14, 0.22 + h, Color8(40, 44, 48), Vector3.ZERO, {"edge": false})
	bx(pt, x0 + 0.08, x0 + 0.3, y1, y1 + 0.016, 0.2 + h * 0.55, 0.2 + h * 0.8, Color8(230, 226, 214), Vector3.ZERO, {"edge": false})   # stencil panel
	bx(pt, x0 + 0.12, x0 + 0.26, y1 + 0.004, y1 + 0.02, 0.2 + h * 0.62, 0.2 + h * 0.7, OXIDE, Vector3.ZERO, {"edge": false})


## A machine under a fitted sheet on a steel skid: `lower` and `upper` are the body blocks (x0, x1, y0, y1, z0, z1), straps over both.
static func sheeted(pt: Dictionary, lower: Array, upper: Array, bulge: Array) -> void:
	var sk := [lower[0] - 0.08, lower[1] + 0.08, lower[2] - 0.05, lower[3] + 0.05]
	for yy in [sk[2], sk[3] - 0.12]:   # two skid runners with up-turned noses
		bx(pt, sk[0], sk[1], yy, yy + 0.12, 0.0, 0.16, STEEL_D)
		bx(pt, sk[0] - 0.06, sk[0], yy, yy + 0.12, 0.0, 0.08, STEEL_D, Vector3.ZERO, {"edge": false})
	bx(pt, lower[0], lower[1], lower[2], lower[3], 0.16, lower[5], TARPC)
	bx(pt, upper[0], upper[1], upper[2], upper[3], upper[4], upper[5], TARPC.lightened(0.1), Vector3(0.1, 0.1, 0.0))
	bx(pt, bulge[0], bulge[1], bulge[2], bulge[3], bulge[4], bulge[5], TARPC.darkened(0.05), Vector3(0.05, 0.05, 0.05))
	for k in 3:   # ratchet straps over the top and down both sides, with the buckles
		var u: float = lerpf(lower[0], lower[1], (k + 0.5) / 3.0)
		bx(pt, u - 0.014, u + 0.014, lower[2] - 0.006, lower[3] + 0.006, 0.16, upper[5] + 0.006, Color8(226, 190, 60), Vector3.ZERO, {"edge": false})
		bx(pt, u - 0.03, u + 0.03, lower[3] + 0.006, lower[3] + 0.02, 0.9, 1.0, STEEL_L, Vector3.ZERO, {"edge": false})
	for c in [[lower[0], lower[2]], [lower[1], lower[3]], [lower[0], lower[3]], [lower[1], lower[2]]]:   # lashing chains from the skid to the lugs
		ln(pt, Vector3(c[0], c[1], 0.16), Vector3(lerpf(c[0], (lower[0] + lower[1]) * 0.5, 0.35), lerpf(c[1], (lower[2] + lower[3]) * 0.5, 0.35), upper[5] - 0.1), Color8(70, 72, 76))
	bx(pt, (lower[0] + lower[1]) * 0.5 - 0.03, (lower[0] + lower[1]) * 0.5 + 0.03, (lower[2] + lower[3]) * 0.5 - 0.03, (lower[2] + lower[3]) * 0.5 + 0.03, upper[5], upper[5] + 0.15, STEEL_L)   # lifting eye


## Tube-and-fitting scaffold: sole boards, standards at every bay, ledgers and transoms at 2 m lifts, timber boards (`boards` 0..1
## of the deck laid), guard rails and toe boards on the open sides, face braces and a ladder through a hatch.
static func scaffold2(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, h: float, boards := 1.0) -> void:
	var nb := maxi(1, int(round((x1 - x0) / 0.6)))
	var lifts := maxi(1, int(round(h / 2.0)))
	var tube := 0.011
	for i in nb + 1:
		var x := lerpf(x0, x1, float(i) / nb)
		for y in [y0, y1]:
			bx(pt, x - 0.06, x + 0.06, y - 0.06, y + 0.06, 0.0, 0.04, TIMBER.darkened(0.15), Vector3.ZERO, {"edge": false})
			bx(pt, x - tube, x + tube, y - tube, y + tube, 0.04, h + 1.0, GALV, Vector3.ZERO, {"edge": false})
	for l in lifts + 1:
		var z := 0.3 + 2.0 * l
		for y in [y0, y1]:
			bx(pt, x0, x1, y - tube * 0.8, y + tube * 0.8, z, z + 0.05, GALV, Vector3.ZERO, {"edge": false})
		for i in nb + 1:
			var x2 := lerpf(x0, x1, float(i) / nb)
			bx(pt, x2 - tube * 0.8, x2 + tube * 0.8, y0, y1, z + 0.05, z + 0.1, GALV, Vector3.ZERO, {"edge": false})
		if l > 0:
			var np := nb * 3
			for k in np:
				if float(hs(k, l, 5) % 100) / 100.0 < boards:
					var a := lerpf(x0, x1, float(k) / np)
					bx(pt, a + 0.004, a + (x1 - x0) / np - 0.004, y0 - 0.04, y1 + 0.04, z + 0.1, z + 0.16, TIMBER.lightened(0.05 * float(k % 3)))
			for rz in [1.0, 0.5]:
				bx(pt, x0, x1, y1 - tube, y1 + tube, z + 0.16 + rz - 0.5, z + 0.16 + rz - 0.45, GALV, Vector3.ZERO, {"edge": false})
				bx(pt, x1 - tube, x1 + tube, y0, y1, z + 0.16 + rz - 0.5, z + 0.16 + rz - 0.45, GALV, Vector3.ZERO, {"edge": false})
			bx(pt, x0, x1, y1 + tube, y1 + tube + 0.012, z + 0.16, z + 0.3, TIMBER.darkened(0.3), Vector3.ZERO, {"edge": false})   # toe board
	for i in nb:   # face braces, alternating
		var a2 := lerpf(x0, x1, float(i) / nb)
		var b2 := lerpf(x0, x1, float(i + 1) / nb)
		for l in lifts:
			if (i + l) % 2 == 0:
				ln(pt, Vector3(a2, y1 + 0.012, 0.3 + 2.0 * l), Vector3(b2, y1 + 0.012, 0.3 + 2.0 * (l + 1)), GALV)
			else:
				ln(pt, Vector3(b2, y1 + 0.012, 0.3 + 2.0 * l), Vector3(a2, y1 + 0.012, 0.3 + 2.0 * (l + 1)), GALV)
	for l in lifts:   # ladder up the end bay, each lift offset one bay, stiles and rungs
		var lx := x1 + 0.03
		bx(pt, lx, lx + 0.02, y0 + 0.08, y0 + 0.1, 0.3 + 2.0 * l, 2.5 + 2.0 * l, STEEL_L, Vector3.ZERO, {"edge": false})
		bx(pt, lx, lx + 0.02, y0 + 0.2, y0 + 0.22, 0.3 + 2.0 * l, 2.5 + 2.0 * l, STEEL_L, Vector3.ZERO, {"edge": false})
		var rz := 0.5
		while rz < 2.4:
			bx(pt, lx, lx + 0.02, y0 + 0.08, y0 + 0.22, 0.3 + 2.0 * l + rz, 0.3 + 2.0 * l + rz + 0.02, STEEL_D, Vector3.ZERO, {"edge": false})
			rz += 0.3


## Cable drum on its side: two timber flanges, a core wound with cable, a stencil on the flange.
static func cable_drum(pt: Dictionary, x: float, y: float, r: float, col: Color) -> void:
	disc_y(pt, x, y - 0.16, r, r, 0.04, TIMBER)
	rod(pt, Vector3(x, y - 0.14, r), Vector3(x, y + 0.14, r), r * 0.62, col)
	disc_y(pt, x, y + 0.16, r, r, 0.04, TIMBER.lightened(0.05))
	bx(pt, x - 0.03, x + 0.03, y + 0.175, y + 0.19, r - 0.1, r + 0.1, Color8(230, 226, 214), Vector3.ZERO, {"edge": false})
	bx(pt, x - r / 4.0 - 0.02, x + r / 4.0 + 0.02, y - 0.17, y + 0.17, 0.0, 0.05, TIMBER.darkened(0.3))   # dunnage


## Welder at a joint: hi-vis fitter, arc, welding screen, gas bottles on a trolley and the leads laid back to the set.
static func welder(S: Array, x: float, y: float, jx: float, jy: float, jz: float, seed: int) -> void:
	var pt := M.part(S, 1)
	fig(S, FITTER, x, y, 4, "act_0")
	arc(pt, jx, jy, jz, true, seed)
	bx(pt, x + 0.2, x + 0.22, y - 0.35, y + 0.35, 0.0, 1.8, Color8(196, 96, 32), Vector3.ZERO, {"edge": false})   # orange weld curtain
	bx(pt, x + 0.18, x + 0.24, y - 0.37, y - 0.33, 0.0, 1.9, STEEL_D)
	bx(pt, x + 0.18, x + 0.24, y + 0.33, y + 0.37, 0.0, 1.9, STEEL_D)
	var ex := x + 0.5
	bx(pt, ex, ex + 0.35, y - 0.2, y + 0.2, 0.2, 0.9, Color8(196, 54, 40))                                   # engine-driven welding set
	ln(pt, Vector3(ex, y, 0.6), Vector3(x, y, 1.0), Color8(20, 20, 18), Vector3(0, 0, 1))
	ln(pt, Vector3(x, y, 1.0), Vector3(jx, jy, jz), Color8(20, 20, 18))
	cz(pt, ex + 0.5, y - 0.1, 0.0, 1.2, 0.1, Color8(60, 100, 170), 8)                                          # gas bottles
	cz(pt, ex + 0.5, y + 0.1, 0.0, 1.2, 0.1, Color8(196, 54, 40), 8)


## Conveyor frame without a belt: two stringers on trestles with idler sets (the belt goes on later).
static func conveyor_frame(pt: Dictionary, x0: float, x1: float, y: float, z: float) -> void:
	for yy in [y - 0.14, y + 0.14]:
		bx(pt, x0, x1, yy - 0.015, yy + 0.015, z - 0.12, z + 0.04, STEEL_D)
	var n := maxi(2, int((x1 - x0) / 0.22))
	for i in n + 1:
		var u := lerpf(x0, x1, float(i) / n)
		bx(pt, u - 0.015, u + 0.015, y - 0.14, y + 0.14, z - 0.08, z - 0.04, STEEL_L)
		if i % 2 == 0:
			for yy in [y - 0.12, y + 0.12]:
				bx(pt, u - 0.012, u + 0.012, yy - 0.012, yy + 0.012, 0.0, z - 0.12, STEEL_D, Vector3.ZERO, {"edge": false})
