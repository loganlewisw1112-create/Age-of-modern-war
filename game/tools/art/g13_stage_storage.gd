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
const MUCKC := Color8(92, 84, 72)        # blasted muck (the mound tint)
const TIMBER := Color8(168, 134, 88)     # dunnage, boards, drum flanges (fit-out kit)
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


## A rock (or shotcrete) wall: plane at p facing +x (axis "x", spans y a0..a1) or +y (axis "y", spans x a0..a1), z0..z1 metres.
## Drawn as one broken skin of triangular facets (no boxes, so no courses or steps): the vertices of a jittered grid sit back
## from the plane by a noise depth, each facet is lit by its own normal, and the tone changes in patches. Bare rock gets
## small facets and slanting joint lines in sheets (NATM face, tunnel-portal photos); shotcrete palettes (3 tones or fewer)
## get large soft lumps that follow the rock (Auckland shotcrete photo). The top edge is ragged; a cap closes the crest.
## Nothing stands proud of the plane p; the solid behind it is recorded for the audit. `frac` < 1 builds part of the span.
static func rock_wall(pt: Dictionary, axis: String, p: float, a0: float, a1: float, z0: float, z1: float, seed: int,
		cols: Array, rough := 0.12, frac := 1.0, cell := 0.16, zcell := 0.75, scell := 0.34, lump := 0.0) -> void:
	# scell: the shotcrete lump size (tiles); lump > 0 adds that much extra per-vertex depth jitter (always set back) and
	# darker patches, for a short sprayed face that would otherwise read flat (s2-art3l); the defaults change nothing
	var end := a0 + (a1 - a0) * frac
	if end - a0 < 0.02 or z1 - z0 < 0.05:
		return
	var soft := cols.size() <= 3
	var da := scell if soft else maxf(0.14, cell + 0.04)
	var dz := 1.2 * scell / 0.34 if soft else zcell
	var n := maxi(1, int(ceil((end - a0) / da)))
	var m := maxi(1, int(ceil((z1 - z0) / dz)))
	var dep := 0.06 + rough * 0.9
	var nrm := Vector3(1, 0, 0) if axis == "x" else Vector3(0, 1, 0)
	var V: Array = []
	var tmin := z1
	for i in n + 1:
		var col: Array = []
		var a := a0 + (end - a0) * float(i) / n
		if i > 0 and i < n:
			a += da * 0.38 * (float(hs(i, 3, seed) % 100) / 99.0 - 0.5)
		var top := z1
		if z1 > 2.0:
			top = z1 - 0.75 * nz(a * 1.1, 0.5, seed + 3) - 0.3 * float(hs(i, 5, seed) % 10) / 9.0
		tmin = minf(tmin, top)
		for j in m + 1:
			var z := z0 + (top - z0) * float(j) / m
			if j > 0 and j < m:
				z += dz * 0.34 * (float(hs(i, j, seed + 1) % 100) / 99.0 - 0.5)
			var r := 0.55 * nz(a * (1.2 if soft else 2.2), z * (0.35 if soft else 0.7), seed) + 0.45 * nz(a * (2.0 if soft else 5.0), z * (0.6 if soft else 1.6), seed + 2)
			var d := 0.02 + dep * r + lump * float(hs(i, j, seed + 8) % 100) / 99.0
			if j == m:
				d = 0.02 + dep * 0.5
			col.append(Vector3(p - d, a, z) if axis == "x" else Vector3(a, p - d, z))
		V.append(col)
	# the solid behind the skin
	if axis == "x":
		bx(pt, p - dep - 0.45, p - dep - 0.03, a0, end, z0, maxf(z0 + 0.05, tmin - 0.1), cols[0])
		rec_box(p - 0.05, p, a0, end, z0, tmin, "rockface")
	else:
		bx(pt, a0, end, p - dep - 0.45, p - dep - 0.03, z0, maxf(z0 + 0.05, tmin - 0.1), cols[0])
		rec_box(a0, end, p - 0.05, p, z0, tmin, "rockface")
	for i in n:
		for j in m:
			var v00: Vector3 = V[i][j]
			var v10: Vector3 = V[i + 1][j]
			var v01: Vector3 = V[i][j + 1]
			var v11: Vector3 = V[i + 1][j + 1]
			var am := (v00.y + v11.y) * 0.5 if axis == "x" else (v00.x + v11.x) * 0.5
			var zm := (v00.z + v11.z) * 0.5
			var tone := nz(am * (0.9 if soft else 1.4), zm * 0.45, seed + 5)
			var cf := tone * float(cols.size() - 1)
			var c0 := clampi(int(floor(cf)), 0, cols.size() - 1)
			var c1 := mini(c0 + 1, cols.size() - 1)
			var base: Color = (cols[c0] as Color).lerp(cols[c1] as Color, cf - floor(cf))
			base = base.lightened(float(hs(i, j, seed + 6) % 7 - 3) * (0.006 if soft else 0.014))
			if lump > 0.0 and nz(am * 3.1, zm * 0.9, seed + 9) > 0.56:
				base = base.darkened(0.2)   # a darker patch: thicker, still-damp spray
			if hs(i, j, seed + 4) % 2 == 0:
				_tri(pt, v00, v10, v11, base, nrm)
				_tri(pt, v00, v11, v01, base.darkened(0.02), nrm)
				if not soft and nz(am * 2.3 - zm * 0.5, zm * 0.9 + am * 1.7, seed + 7) > 0.7:
					ln(pt, v00, v11, Color8(34, 30, 26))   # a joint: the slanting dark crack along the facet edge
			else:
				_tri(pt, v00, v10, v01, base, nrm)
				_tri(pt, v10, v11, v01, base.darkened(0.02), nrm)
				if not soft and nz(am * 2.3 - zm * 0.5, zm * 0.9 + am * 1.7, seed + 7) > 0.7:
					ln(pt, v10, v01, Color8(34, 30, 26))
	# the crest: broken rock running back from the ragged top edge. Three rows of jittered vertices shared by neighbours (so
	# no per-column caps or straight course lines), heights lumped by noise, each facet lit by its own slope, tone in patches
	# and a little darker going back, joints and loose chips here and there (s2-art3h, after the blasted-face photos)
	var bdir := Vector3(-1, 0, 0) if axis == "x" else Vector3(0, -1, 0)
	var adir := Vector3(0, 1, 0) if axis == "x" else Vector3(1, 0, 0)
	var C: Array = []
	for i in n + 1:
		var t0: Vector3 = V[i][m]
		var ta := t0.y if axis == "x" else t0.x
		var crow: Array = [t0]
		for k in range(1, 4):
			var bk := (dep + 0.4) * float(k) / 3.0 + 0.06 * (float(hs(i, 20 + k, seed) % 100) / 99.0 - 0.5)
			var sa := 0.0
			if i > 0 and i < n:
				sa = da * 0.42 * (float(hs(i, 30 + k, seed) % 100) / 99.0 - 0.5)
			var zz := t0.z - 0.06 * float(k) + 0.55 * (nz(ta * 3.1, float(k) * 0.8, seed + 11) - 0.5) + 0.18 * (float(hs(i, 40 + k, seed) % 100) / 99.0 - 0.5)
			crow.append(Vector3(t0.x, t0.y, 0.0) + bdir * bk + adir * sa + Vector3(0, 0, maxf(z0 + 0.1, zz)))
		C.append(crow)
	for i in n:
		for k in 3:
			var c00: Vector3 = C[i][k]
			var c10: Vector3 = C[i + 1][k]
			var c01: Vector3 = C[i][k + 1]
			var c11: Vector3 = C[i + 1][k + 1]
			var am2 := (c00.y + c11.y) * 0.5 if axis == "x" else (c00.x + c11.x) * 0.5
			var tn := nz(am2 * 1.7, float(k) * 0.9, seed + 12)
			var cf2 := tn * float(cols.size() - 1)
			var k0 := clampi(int(floor(cf2)), 0, cols.size() - 1)
			var cc: Color = (cols[k0] as Color).lerp(cols[mini(k0 + 1, cols.size() - 1)] as Color, cf2 - floor(cf2))
			cc = cc.darkened(0.05 + 0.04 * float(k) + 0.03 * float(hs(i, 50 + k, seed) % 3))
			var up := Vector3(0, 0, 1)
			if hs(i, 60 + k, seed) % 2 == 0:
				_tri(pt, c00, c10, c11, cc, up)
				_tri(pt, c00, c11, c01, cc.darkened(0.04), up)
				if not soft and nz(am2 * 2.9, float(k) * 1.3, seed + 13) > 0.68:
					ln(pt, c00, c11, Color8(34, 30, 26))
			else:
				_tri(pt, c00, c10, c01, cc, up)
				_tri(pt, c10, c11, c01, cc.darkened(0.04), up)
				if not soft and nz(am2 * 2.9, float(k) * 1.3, seed + 13) > 0.68:
					ln(pt, c10, c01, Color8(34, 30, 26))
			if not soft and hs(i, 70 + k, seed) % 5 == 0:   # a loose blasted chip lying on the crest
				var q := (c00 + c11) * 0.5
				var s := 0.02 + 0.015 * float(hs(i, 80 + k, seed) % 3)
				bx(pt, q.x - s, q.x + s, q.y - s, q.y + s, q.z, q.z + 0.1, (cols[hs(i, 90 + k, seed) % cols.size()] as Color).darkened(0.12), Vector3.ZERO, {"edge": false})
	# the visible end (the +a end): close the skin to the solid
	var e0: Vector3 = V[n][0]
	var e1: Vector3 = V[n][m]
	var bk := (Vector3(-dep - 0.45, 0, 0) if axis == "x" else Vector3(0, -dep - 0.45, 0))
	var en := Vector3(0, 1, 0) if axis == "x" else Vector3(1, 0, 0)
	_tri(pt, e0, e1, e1 + bk, (cols[0] as Color).darkened(0.1), en)
	_tri(pt, e0, e1 + bk, e0 + bk, (cols[0] as Color).darkened(0.1), en)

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


## A pile of blasted muck (kept for its callers): the faceted mound.
static func muck_pile(pt: Dictionary, cx: float, cy: float, rx: float, ry: float, h: float, seed: int, n := 26) -> void:
	mound(pt, cx, cy, rx, ry, h, seed, 0.0, n)

## Temporary string light: a cable run with a lamp every step (tiles) and a soft glow.
static func lamp_string(pt: Dictionary, a: Vector3, b: Vector3, step := 0.9, on := true) -> void:
	ln(pt, a, b, Color8(20, 20, 18))
	var n := maxi(1, int(a.distance_to(b) / step))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		bx(pt, q.x - 0.03, q.x + 0.03, q.y - 0.03, q.y + 0.03, q.z - 0.2, q.z - 0.05, LAMP if on else STEEL_D)
		if on:
			glow(pt, Vector3(q.x, q.y, q.z - 0.25), 1.2, Color(1.0, 0.86, 0.55, 0.12))


## Lay-flat / spiral ventilation duct along a polyline (a, b are tiles + metres), with hangers; recorded for the audit.
static func duct(pt: Dictionary, a: Vector3, b: Vector3, r := 0.35, col := Color8(222, 150, 40)) -> void:
	rod(pt, a, b, r, col)
	rec_box(minf(a.x, b.x) - r / 4.0, maxf(a.x, b.x) + r / 4.0, minf(a.y, b.y) - r / 4.0, maxf(a.y, b.y) + r / 4.0, minf(a.z, b.z) - r, maxf(a.z, b.z) + r, "duct")
	rec_box(a.x, a.x, a.y, a.y, a.z, a.z, "duct end")   # the two ends, in order, for the connectivity check (s2-art3l)
	rec_box(b.x, b.x, b.y, b.y, b.z, b.z, "duct end")
	var n := maxi(1, int(a.distance_to(b) / 0.5))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		if i % 2 == 0:
			ln(pt, q, q + Vector3(0, 0, 0.5), STEEL_D)

## Axial duct fan on a stand: spinning blades seen on its mouth (face on +x), `spin` turns per loop.
static func duct_fan(pt: Dictionary, x: float, y: float, r: float, spin: float) -> void:
	bx(pt, x - 0.05, x + 0.05, y - 0.12, y + 0.12, 0.0, 0.5, STEEL_D)
	cz(pt, x, y, 0.5, 1.5, r, Color8(200, 140, 40), 12)
	rec_box(x - r / 4.0, x + r / 4.0, y - r / 4.0, y + r / 4.0, 1.5, 1.5, "fan mouth")   # the top disc, for the duct check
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
		for hz in [0.0, 0.07]:   # two hose loops sag from the boom and rise to the drill: the bundle that hangs over the booms in the photo
			M.dline(pt, T2, Vector3(1.8, by, 2.15 + hz), Vector3(tip * 0.5 + 0.2, by * 0.8, zt - 0.45 + hz), Color8(24, 24, 22), Vector3(0, 0, 1))
			M.dline(pt, T2, Vector3(tip * 0.5 + 0.2, by * 0.8, zt - 0.45 + hz), Vector3(dx - 0.35, by, zt + 0.45 + hz), Color8(24, 24, 22), Vector3(0, 0, 1))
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


## Articulated LHD (Load_Haul_Dump Cobar photos): rear frame (engine block, operator canopy) and front frame (lift arms,
## bucket) yaw separately about the centre hinge at (x, y); yaw_r / yaw_f their headings. `lift` 0..1 raises the arms
## (bucket floor 0.12 m to 2.72 m, over a skip's lugs), `dump` 0..1 pitches the bucket forward to tip; `nr` rocks aboard.
## Not recorded as a prop: the stage audit models it from its logged pose.
static func lhd(S: Array, x: float, y: float, yaw_r: float, yaw_f: float, lift: float, dump := 0.0, col := ORANGE_M, nr := 0) -> void:
	var rec := REC_ON
	REC_ON = false
	var pt := M.part(S, 1)
	var TR := M.sub(_T, w(Vector3(x, y, 0.0)), yaw_r)
	var TF := M.sub(_T, w(Vector3(x, y, 0.0)), yaw_f)
	L.bx(pt, TR, -3.75, -0.55, -1.1, 1.1, 0.55, 1.7, L.rp(col), Vector3(0.15, 0.15, 0.0))             # rear: engine and cab block
	L.bx(pt, TR, -3.75, -3.35, -0.9, 0.9, 1.7, 2.0, L.rp(Color8(60, 64, 68)))                          # radiator grille top
	rops(pt, TR, -3.35, -1.65, -1.05, 0.0, 1.7, 2.9, col)
	L.bx(pt, TR, -0.55, 0.0, -0.7, 0.7, 0.7, 1.3, L.rp(Color8(60, 64, 68)))                            # hinge, rear half
	L.bx(pt, TF, 0.0, 0.55, -0.7, 0.7, 0.7, 1.3, L.rp(Color8(60, 64, 68)))                             # hinge, front half
	L.bx(pt, TF, -0.08, 0.08, -0.08, 0.08, 0.5, 1.6, L.rp(Color8(200, 170, 50)))                       # hinge pin
	L.bx(pt, TF, 0.55, 1.85, -1.1, 1.1, 0.5, 1.2, L.rp(col))                                          # front frame
	for hy in [-0.8, 0.8]:
		L.bx(pt, TF, 1.75, 1.85, hy - 0.1, hy + 0.1, 1.2, 1.4, L.rp(LAMP))
	for s in [-1.0, 1.0]:
		L.wheel(S, TR, -2.35, s * 1.2, 0.95, 0.5)
		L.wheel(S, TF, 1.15, s * 1.2, 0.95, 0.5)
	var bz := 0.12 + 2.6 * lift
	for s in [-1.0, 1.0]:
		M.dline(pt, TF, Vector3(0.65, s * 0.95, 1.1), Vector3(1.95, s * 0.95, bz + 0.45), Color8(60, 64, 68), Vector3(0, 1, 0))   # lift arms
		M.dline(pt, TF, Vector3(0.65, s * 0.95 - s * 0.05, 1.12), Vector3(1.95, s * 0.95 - s * 0.05, bz + 0.47), Color8(60, 64, 68), Vector3(0, 1, 0))
	var TB := M.sub(TF, Vector3(1.85, 0.0, bz + 0.45), 0.0, 0.6 * dump)                              # bucket pivots at the arm ends
	L.bx(pt, TB, 0.0, 1.3, -1.3, 1.3, -0.33, 0.62, L.rp(Color8(70, 64, 58)))                           # bucket
	L.bx(pt, TB, 0.15, 1.2, -1.15, 1.15, -0.13, 0.64, L.rp(Color8(46, 44, 42)))                       # inside
	for k in 5:                                                                                      # teeth
		L.bx(pt, TB, 1.3, 1.52, -1.2 + k * 0.6, -1.0 + k * 0.6, -0.33, -0.21, L.rp(STEEL_L))
	for k in nr:   # the load: one rock per k, so the dump removes them one at a time (highest k first)
		var q := hs(k, 3, 9)
		L.bx(pt, TB, 0.2 + 0.15 * float(q % 6), 0.8 + 0.1 * float(q % 4), -1.0 + 0.3 * k, -0.6 + 0.3 * k, 0.57, 1.0 + 0.1 * float(q % 4),
			L.rp(ROCKS[q % ROCKS.size()]))
	REC_ON = rec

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
	for sy in [y0 + 0.04, y1 - 0.1]:   # ad34 f2: the cabin sits on two steel skids
		bx(pt, x0 - 0.04, x1 + 0.04, sy, sy + 0.06, 0.0, 0.3, STEEL_D)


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


## Gate works: barrier bar, lamps on posts, a sign, hoses and cable laid across the floor into the gate. The boom barrier
## is raised upright on the +x / +y post (never over the lane): the vent duct runs in along the other jamb 3.6 m up, so a
## boom there touched it (A50, s2-art3k); the sign hangs low on the duct-side post. Posts, boom and sign are recorded.
static func gate_works(pt: Dictionary, gx: float, gy: float, ax: String, hose_from: Vector2) -> void:
	var a := Vector2(gx, gy)
	for k in 2:
		var o := Vector2(0.62 * (k * 2 - 1), 0.0) if ax == "n" else Vector2(0.0, 0.62 * (k * 2 - 1))
		bx(pt, a.x + o.x - 0.025, a.x + o.x + 0.025, a.y + o.y - 0.025, a.y + o.y + 0.025, 0.0, 1.3, STEEL_D)
		bx(pt, a.x + o.x - 0.035, a.x + o.x + 0.035, a.y + o.y - 0.035, a.y + o.y + 0.035, 1.3, 1.4, Color8(255, 236, 190))
		glow(pt, Vector3(a.x + o.x, a.y + o.y, 1.4), 1.6, Color(1.0, 0.86, 0.5, 0.16))
		rec_box(a.x + o.x - 0.035, a.x + o.x + 0.035, a.y + o.y - 0.035, a.y + o.y + 0.035, 0.0, 1.4, "gate post")
		if k == 1:
			var out := Vector2(0.06, 0.0) if ax == "n" else Vector2(0.0, 0.06)
			var tipb := Vector3(a.x + o.x + out.x, a.y + o.y + out.y, 3.6)
			ln(pt, Vector3(a.x + o.x, a.y + o.y, 1.1), tipb, Color8(236, 236, 228), Vector3(0, 0, 1))      # boom barrier, raised upright
			ln(pt, Vector3(a.x + o.x + 0.012, a.y + o.y, 1.1), tipb + Vector3(0.012, 0, 0), CONE, Vector3(0, 0, 1))
			rec_box(a.x + o.x - 0.07, a.x + o.x + 0.07, a.y + o.y - 0.07, a.y + o.y + 0.07, 1.1, 3.6, "gate boom")
		else:
			bx(pt, a.x + o.x - 0.1, a.x + o.x + 0.1, a.y + o.y - 0.1, a.y + o.y + 0.1, 0.6, 1.1, Color8(236, 210, 40))   # hard hat zone sign
			rec_box(a.x + o.x - 0.1, a.x + o.x + 0.1, a.y + o.y - 0.1, a.y + o.y + 0.1, 0.6, 1.1, "gate sign")
	for c in [[Color8(200, 70, 40), 0.0], [Color8(40, 90, 160), 0.08], [Color8(20, 20, 18), -0.1]]:
		var off: Vector2 = Vector2(0, c[1] - 0.3) if ax == "w" else Vector2(c[1] - 0.3, 0)
		ln(pt, Vector3(hose_from.x, hose_from.y, 0.04), Vector3(a.x + off.x + (0.7 if ax == "w" else 0.0), a.y + off.y + (0.7 if ax == "n" else 0.0), 0.04), c[0], Vector3(0, 0, 1))
		ln(pt, Vector3(a.x + off.x + (0.7 if ax == "w" else 0.0), a.y + off.y + (0.7 if ax == "n" else 0.0), 0.04), Vector3(a.x + off.x - 0.8 * (1 if ax == "w" else 0), a.y + off.y - 0.8 * (1 if ax == "n" else 0), 0.04), c[0], Vector3(0, 0, 1))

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

## Smooth value noise 0..1 (lattice hash, smoothstep blend): the relief and tone of a rock face vary continuously.
static func nz(a: float, b: float, seed: int) -> float:
	var ia := int(floor(a))
	var ib := int(floor(b))
	var fa: float = a - floor(a)
	var fb: float = b - floor(b)
	fa = fa * fa * (3.0 - 2.0 * fa)
	fb = fb * fb * (3.0 - 2.0 * fb)
	var v00 := float(hs(ia, ib, seed)) / 999.0
	var v10 := float(hs(ia + 1, ib, seed)) / 999.0
	var v01 := float(hs(ia, ib + 1, seed)) / 999.0
	var v11 := float(hs(ia + 1, ib + 1, seed)) / 999.0
	return lerpf(lerpf(v00, v10, fa), lerpf(v01, v11, fa), fb)


## Records a solid for the stage audit (RUN/tmp/s2-art3e/audit.gd) without drawing it: [x0, x1, y0, y1, z0, z1, source].
static func rec_box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tag: String) -> void:
	if REC_ON:
		REC.append([minf(x0, x1), maxf(x0, x1), minf(y0, y1), maxf(y0, y1), minf(z0, z1), maxf(z0, z1), REC_SRC + ":" + tag])

## A facet's colour: the palette tone times a half-Lambert light from the kit light (upper left, high), so planes that
## lean toward the light are paler and the ones turned away are darker (n in metres, any length).
static func shade(col: Color, n: Vector3) -> Color:
	var l := n.normalized().dot(Vector3(-0.5, 0.35, 0.79).normalized())
	var f := 0.5 + 0.5 * l
	return Color(clampf(col.r * (0.62 + 0.62 * f), 0.0, 1.0), clampf(col.g * (0.62 + 0.62 * f), 0.0, 1.0), clampf(col.b * (0.62 + 0.62 * f), 0.0, 1.0))

static func _tri(pt: Dictionary, a: Vector3, b: Vector3, c: Vector3, col: Color, toward: Vector3) -> Vector3:
	var n := (w(b) - w(a)).cross(w(c) - w(a))
	if n.dot(toward) < 0.0:
		n = -n
	pg(pt, [a, b, c], shade(col, n), Vector3.ZERO)
	return n

## The top of unexcavated rock seen from above (x0..x1, y0..y1 tiles): a broken height field of facets about zt metres
## (amp up and down), each lit by its own slope, with skirts down to zb on the four sides so no gap shows.
static func rough_top(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, zb: float, zt: float, amp: float, seed: int, cols: Array) -> void:
	var nx := maxi(1, int(ceil((x1 - x0) / 0.22)))
	var ny := maxi(1, int(ceil((y1 - y0) / 0.22)))
	var V: Array = []
	for i in nx + 1:
		var col: Array = []
		for j in ny + 1:
			var x := x0 + (x1 - x0) * float(i) / nx
			var y := y0 + (y1 - y0) * float(j) / ny
			if i > 0 and i < nx:
				x += (x1 - x0) / nx * 0.36 * (float(hs(i, j, seed) % 100) / 99.0 - 0.5)
			if j > 0 and j < ny:
				y += (y1 - y0) / ny * 0.36 * (float(hs(j, i, seed + 1) % 100) / 99.0 - 0.5)
			var z := zt + amp * 2.0 * (nz(x * 0.8, y * 0.8, seed) - 0.5) + 0.45 * (nz(x * 3.2, y * 3.2, seed + 1) - 0.5)
			col.append(Vector3(x, y, maxf(zb + 0.1, z)))
		V.append(col)
	for i in nx:
		for j in ny:
			var v00: Vector3 = V[i][j]
			var v10: Vector3 = V[i + 1][j]
			var v01: Vector3 = V[i][j + 1]
			var v11: Vector3 = V[i + 1][j + 1]
			var c: Color = cols[clampi(int(nz(v00.x * 0.9, v00.y * 0.9, seed + 2) * float(cols.size())), 0, cols.size() - 1)]
			c = c.lightened(float(hs(i, j, seed + 3) % 5 - 2) * 0.012)
			_tri(pt, v00, v10, v11, c, Vector3(0, 0, 1))
			_tri(pt, v00, v11, v01, c.darkened(0.02), Vector3(0, 0, 1))
	for side in 4:
		var cnt := ny if side < 2 else nx
		for k in cnt:
			var a: Vector3 = V[0 if side == 0 else nx][k] if side < 2 else V[k][0 if side == 2 else ny]
			var b: Vector3 = V[0 if side == 0 else nx][k + 1] if side < 2 else V[k + 1][0 if side == 2 else ny]
			var tw: Vector3 = [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 1, 0)][side]
			var c2: Color = cols[hs(k, side, seed) % cols.size()]
			_tri(pt, a, b, Vector3(b.x, b.y, zb), c2, tw)
			_tri(pt, a, Vector3(b.x, b.y, zb), Vector3(a.x, a.y, zb), c2.darkened(0.03), tw)

## A heap of blasted muck: a mound of lit facets (rings of jittered vertices falling from the crest to the toe) strewn with
## small angular chips of mixed tone, 1 to 3 px at the floor scale. rx/ry radii in tiles, h metres, z0 its base.
static func mound(pt: Dictionary, cx: float, cy: float, rx: float, ry: float, h: float, seed: int, z0 := 0.0, chips := 24) -> void:
	var rings := [0.0, 0.3, 0.55, 0.78, 1.0]
	var ns := 14
	var V: Array = []
	for ri in rings.size():
		var row: Array = []
		var r: float = rings[ri]
		for k in ns:
			var ang := TAU * float(k) / ns + 0.2 * float(hs(ri, k, seed) % 10) / 9.0
			var jr := r * (0.88 + 0.24 * float(hs(k, ri, seed + 1) % 10) / 9.0) if ri > 0 else 0.0
			var hz := h * (1.0 - pow(minf(1.0, jr), 1.4)) * (0.88 + 0.24 * float(hs(ri, k, seed + 2) % 10) / 9.0)
			if ri == rings.size() - 1:
				hz = 0.0
			row.append(Vector3(cx + cos(ang) * rx * jr, cy + sin(ang) * ry * jr, z0 + hz))
		V.append(row)
	for ri in rings.size() - 1:
		for k in ns:
			var k2 := (k + 1) % ns
			var a: Vector3 = V[ri][k]
			var b: Vector3 = V[ri][k2]
			var c: Vector3 = V[ri + 1][k]
			var d: Vector3 = V[ri + 1][k2]
			var col: Color = (ROCKS[hs(ri, k, seed + 3) % ROCKS.size()] as Color).lerp(MUCKC, 0.35)
			if ri > 0:
				_tri(pt, a, b, d, col, Vector3(0, 0, 1))
			_tri(pt, a, d, c, col.darkened(0.03), Vector3(0, 0, 1))
	var src := REC_SRC
	REC_SRC = src + ":muck"   # the chips lie on the heap's surface: they are part of the heap for the audit
	for i in chips:
		var q := hs(i, seed, 7)
		var ang := TAU * float(q) / 1000.0
		var rr := 0.15 + 0.8 * sqrt(float((q * 7) % 1000) / 1000.0)
		var px := cx + cos(ang) * rx * rr
		var py := cy + sin(ang) * ry * rr
		var top := z0 + h * (1.0 - pow(rr, 1.4)) * 0.9
		var s := 0.018 + 0.012 * float(q % 3)
		var cc: Color = (FRESH[q % FRESH.size()] as Color) if q % 3 == 0 else (ROCKS[q % ROCKS.size()] as Color).lightened(0.08)
		bx(pt, px - s, px + s, py - s * 0.8, py + s * 0.8, top - 0.05, top + 0.08 + 0.06 * float(q % 3), cc, Vector3.ZERO, {"edge": false})
	REC_SRC = src
	rec_box(cx - rx * 0.45, cx + rx * 0.45, cy - ry * 0.45, cy + ry * 0.45, z0, z0 + h * 0.6, "muck")

