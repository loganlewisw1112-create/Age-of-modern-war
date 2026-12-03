extends RefCounted
## G12 land and town models (docs/g12/LAND_AND_TOWN_ART.md): the Fortified House a town house becomes while soldiers
## hold it, the farm kit a depot gets when it is turned into a farmstead, and the cutting site beside a forager.
## Metre-scale models on the project mesh kit (4 m per tile; a soldier is 1.8 m): +f is the front (lower right of the
## screen), +r the right side (lower left). Each is its own design, drawn from reference pictures of the real thing:
##   house   the town's one-storey masonry house prepared for defence the way field manuals show it: ground-floor windows
##           filled with sandbags, a loophole left over each, the door blocked and a side entry cut, wire on the
##           approach, a lookout post broken through the roof.
##   farm    a small-holding kit: a corrugated grain bin with a cone roof and auger, a windpump on a lattice mast, a
##           polytunnel and raised beds.
##   forage  a forestry cutting site: a log on a sawhorse under a chainsaw, a stack of cut lengths, a stump.
const P = preload("res://tools/art/pix.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")

const WALL := Color8(176, 160, 132)
const WALL_D := Color8(150, 134, 108)
const TILE := Color8(132, 76, 60)
const SAND := Color8(156, 140, 104)
const SAND_D := Color8(126, 112, 82)
const WOOD := Color8(132, 104, 70)
const WOOD_D := Color8(96, 74, 50)
const CUT := Color8(214, 186, 132)
const BARK := Color8(92, 70, 50)
const STEEL := Color8(150, 154, 152)
const STEEL_D := Color8(78, 80, 78)
const DARK := Color8(34, 36, 38)
const DIRT := Color8(112, 100, 78)
const GREEN := Color8(86, 132, 62)
const GREEN_D := Color8(62, 104, 50)
const POLY := Color8(206, 214, 204)
const ORANGE := Color8(214, 110, 40)
const TEAMG := Color8(152, 152, 152)


static func _wr(pt: Dictionary, T: Dictionary, f0: float, f1: float, r: float, z0: float, z1: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f0, r + 0.02, z0), Vector3(f1, r + 0.02, z0), Vector3(f1, r + 0.02, z1), Vector3(f0, r + 0.02, z1)], col, Vector3(0, 1, 0), team)


static func _wf(pt: Dictionary, T: Dictionary, f: float, r0: float, r1: float, z0: float, z1: float, col: Color, team := false) -> void:
	M.dpoly(pt, T, [Vector3(f + 0.02, r0, z0), Vector3(f + 0.02, r1, z0), Vector3(f + 0.02, r1, z1), Vector3(f + 0.02, r0, z1)], col, Vector3(1, 0, 0), team)


static func _top(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z: float, col: Color) -> void:
	M.dpoly(pt, T, [Vector3(f0, r0, z + 0.02), Vector3(f1, r0, z + 0.02), Vector3(f1, r1, z + 0.02), Vector3(f0, r1, z + 0.02)], col, Vector3(0, 0, 1))


## A course of sandbags: a sand box with bag seams on its two near faces.
static func _bags(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float) -> void:
	L.bx(pt, T, f0, f1, r0, r1, z0, z1, L.rp(SAND), Vector3(0.04, 0.04, 0.04))
	var rows := maxi(1, int(round((z1 - z0) / 0.3)))
	for i in range(1, rows):
		var z := lerpf(z0, z1, float(i) / rows)
		M.dline(pt, T, Vector3(f0, r1 + 0.02, z), Vector3(f1, r1 + 0.02, z), SAND_D, Vector3(0, 1, 0))
		M.dline(pt, T, Vector3(f1 + 0.02, r0, z), Vector3(f1 + 0.02, r1, z), SAND_D, Vector3(1, 0, 0))


## The Fortified House on a size-2 footprint (8 x 8 m): the town's one-storey house, prepared for defence.
static func house(S: Array, T: Dictionary) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -3.85, 3.85, -3.85, 3.85, 0.0, 0.1, L.rp(DIRT), Vector3.ZERO, {"edge": false})
	var pt := M.part(S, 1)
	# the house: 6.2 m deep, 5.2 m wide, walls to 3.0 m, tiled gable roof to 5.0 m
	L.bx(pt, T, -3.3, 2.9, -2.6, 2.6, 0.1, 3.0, L.rp(WALL))
	var tri := PackedVector2Array([Vector2(-2.95, 3.0), Vector2(2.95, 3.0), Vector2(0.0, 5.0)])
	M.loft(pt, T, [[-3.55, tri], [3.15, tri]], L.rp(TILE))
	# right wall: two windows filled with sandbags up to a loophole, steel shutter above
	for f in [-2.0, 0.7]:
		_wr(pt, T, f, f + 1.3, 2.6, 0.9, 2.3, STEEL_D)
		_wr(pt, T, f, f + 1.3, 2.62, 0.9, 1.75, SAND)
		for k in 2:
			M.dline(pt, T, Vector3(f, 2.66, 1.2 + k * 0.3), Vector3(f + 1.3, 2.66, 1.2 + k * 0.3), SAND_D, Vector3(0, 1, 0))
		_wr(pt, T, f + 0.2, f + 1.1, 2.64, 1.85, 2.1, DARK)
	# front wall: the door blocked with timber and a team-colour marker, a sandbagged window each side
	_wf(pt, T, 2.9, -0.55, 0.55, 0.1, 2.2, WOOD_D)
	for k in 4:
		M.dline(pt, T, Vector3(2.94, -0.55, 0.5 + k * 0.45), Vector3(2.94, 0.55, 0.5 + k * 0.45), WOOD, Vector3(1, 0, 0))
	_wf(pt, T, 2.92, -0.35, 0.35, 1.5, 1.95, TEAMG, true)
	for r0 in [1.2, -2.1]:
		_wf(pt, T, 2.9, r0, r0 + 0.9, 0.9, 2.3, SAND)
		_wf(pt, T, 2.92, r0 + 0.15, r0 + 0.75, 1.85, 2.1, DARK)
	# sandbag fighting position at the front door and a blast wall along the right side
	_bags(pt, T, 3.05, 3.75, -1.5, 1.5, 0.1, 1.2)
	_bags(pt, T, -1.0, 2.4, 2.95, 3.6, 0.1, 1.0)
	# side entry cut in the back of the right wall, with a timber frame
	_wr(pt, T, -3.15, -2.4, 2.6, 0.1, 2.0, DARK)
	M.dline(pt, T, Vector3(-3.15, 2.64, 2.0), Vector3(-2.4, 2.64, 2.0), WOOD, Vector3(0, 1, 0))
	# lookout post broken through the near roof slope: bag ring and hatch; a whip aerial; the flag; the chimney
	var rf := M.part(S, 2)
	_bags(rf, T, -0.9, 0.7, 0.9, 2.2, 3.3, 4.05)
	_top(rf, T, -0.6, 0.4, 1.2, 1.9, 4.05, DARK)
	L.rod(rf, T, Vector3(-2.6, 0.0, 5.0), Vector3(-2.6, 0.0, 7.2), 0.04, L.rp(STEEL_D), 3)
	L.rod(rf, T, Vector3(2.3, 0.0, 5.0), Vector3(2.3, 0.0, 6.5), 0.04, L.rp(STEEL), 3)
	M.dpoly(rf, T, [Vector3(2.3, 0.0, 6.5), Vector3(2.3, 1.2, 6.36), Vector3(2.3, 1.2, 5.7), Vector3(2.3, 0.0, 5.84)], TEAMG, Vector3.ZERO, true)
	L.bx(rf, T, -2.0, -1.3, -1.0, -0.4, 3.8, 5.2, L.rp(WALL_D))
	# concertina wire across the front approach
	var wr := M.part(S, 3)
	for i in 9:
		var r := -3.4 + i * 0.85
		for k in 8:
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			M.dline(wr, T, Vector3(3.6 + cos(a0) * 0.22, r + 0.2 * sin(a0 * 0.5), 0.45 + sin(a0) * 0.35),
				Vector3(3.6 + cos(a1) * 0.22, r + 0.2 * sin(a1 * 0.5), 0.45 + sin(a1) * 0.35), STEEL)


## The farm plot on a size-2 footprint (8 x 8 m): tilled ground inside a post-and-wire fence with a gate gap at the
## front. phase 0..1 turns the windpump.
static func farm(S: Array, T: Dictionary, phase := 0.0) -> void:
	var gr := M.part(S, 0)
	L.bx(gr, T, -3.85, 3.85, -3.85, 3.85, 0.0, 0.08, L.rp(Color8(104, 86, 60)), Vector3.ZERO, {"edge": false})
	for i in 9:   # furrows
		M.dline(gr, T, Vector3(2.5, -3.5 + i * 0.3, 0.1), Vector3(3.6, -3.5 + i * 0.3, 0.1), Color8(86, 70, 48), Vector3(0, 0, 1))
	var fn := M.part(S, 1)
	for k in 8:
		var q := -3.7 + k * 1.057
		for pp in [Vector3(q, -3.7, 0), Vector3(q, 3.7, 0), Vector3(-3.7, q, 0), Vector3(3.7, q, 0)]:
			if pp.x > 3.6 and absf(pp.y) < 1.0:
				continue      # gate gap
			L.rod(fn, T, pp, pp + Vector3(0, 0, 1.0), 0.05, L.rp(WOOD), 3)
	for z in [0.5, 0.9]:
		M.dline(fn, T, Vector3(-3.7, -3.7, z), Vector3(3.7, -3.7, z), STEEL_D)
		M.dline(fn, T, Vector3(-3.7, 3.7, z), Vector3(3.7, 3.7, z), STEEL_D)
		M.dline(fn, T, Vector3(-3.7, -3.7, z), Vector3(-3.7, 3.7, z), STEEL_D)
		M.dline(fn, T, Vector3(3.7, -3.7, z), Vector3(3.7, -1.0, z), STEEL_D)
		M.dline(fn, T, Vector3(3.7, 1.0, z), Vector3(3.7, 3.7, z), STEEL_D)
	# two raised beds with crop rows and a polytunnel behind them
	for i in 2:
		var r0 := -2.3 + i * 1.25
		L.bx(gr, T, -0.3, 2.2, r0, r0 + 0.95, 0.0, 0.3, L.rp(WOOD_D))
		_top(gr, T, -0.2, 2.1, r0 + 0.1, r0 + 0.85, 0.3, GREEN_D)
		for k in 6:
			M.dline(gr, T, Vector3(-0.1 + k * 0.4, r0 + 0.15, 0.36), Vector3(-0.1 + k * 0.4, r0 + 0.8, 0.36), GREEN, Vector3(0, 0, 1))
	var pt := M.part(S, 1)
	L.cylf(pt, T, -2.6, -0.6, 0.85, 0.05, L.rp(POLY), 12, {}, -1.0, -1.7)                      # polytunnel
	for k in 4:
		L.ring(pt, T, -2.5 + k * 0.6, 0.05, 0.86, STEEL, 14, -1.7)
	# grain bin: corrugated cylinder, cone roof, ladder, unloading auger
	L.cylz(pt, T, -1.3, 1.3, 0.0, 3.4, 1.15, L.rp(STEEL), 14)
	for k in 5:
		var z := 0.55 + k * 0.6
		for j in 14:
			var a0 := TAU * j / 14.0
			var a1 := TAU * (j + 1) / 14.0
			M.dline(pt, T, Vector3(-1.3 + cos(a0) * 1.16, 1.3 + sin(a0) * 1.16, z), Vector3(-1.3 + cos(a1) * 1.16, 1.3 + sin(a1) * 1.16, z), STEEL_D)
	L.cylz(pt, T, -1.3, 1.3, 3.4, 4.3, 1.22, L.rp(Color8(170, 172, 168)), 14, {}, 0.12)
	L.rod(pt, T, Vector3(-0.2, 1.3, 0.0), Vector3(-0.2, 1.3, 3.4), 0.035, L.rp(STEEL_D), 3)
	L.rod(pt, T, Vector3(-0.35, 2.3, 0.35), Vector3(1.6, 2.6, 2.3), 0.12, L.rp(ORANGE), 6)       # auger
	L.bx(pt, T, -0.6, -0.1, 2.1, 2.5, 0.0, 0.5, L.rp(ORANGE))
	# windpump: lattice mast, tail vane, multi-blade wheel that turns
	var ms := M.part(S, 2)
	var top := Vector3(1.9, 2.1, 5.4)
	for c in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]:
		L.rod(ms, T, Vector3(1.9 + c.x, 2.1 + c.y, 0.0), top, 0.04, L.rp(STEEL_D), 3)
	for k in 3:
		var z := 1.2 + k * 1.3
		var h := 0.45 * (1.0 - z / 5.4)
		M.dline(ms, T, Vector3(1.9 - h, 2.1 + h, z), Vector3(1.9 + h, 2.1 + h, z), STEEL_D)
		M.dline(ms, T, Vector3(1.9 + h, 2.1 - h, z), Vector3(1.9 + h, 2.1 + h, z), STEEL_D)
	var hub := top + Vector3(0.35, 0.0, 0.0)
	L.rod(ms, T, top, hub, 0.07, L.rp(STEEL), 4)
	for b in 8:
		var a := TAU * (b + phase) / 8.0
		var tip := hub + Vector3(0.0, cos(a) * 0.95, sin(a) * 0.95)
		var tip2 := hub + Vector3(0.0, cos(a + 0.3) * 0.95, sin(a + 0.3) * 0.95)
		M.dpoly(ms, T, [hub, tip, tip2], STEEL if b % 2 == 0 else Color8(196, 198, 194), Vector3(1, 0, 0))
	M.dpoly(ms, T, [top, top + Vector3(-1.2, 0.0, 0.35), top + Vector3(-1.2, 0.0, -0.35)], ORANGE, Vector3(0, 1, 0))


## A log across (centre c, along r), with pale cut ends.
static func _log(pt: Dictionary, T: Dictionary, f: float, z: float, r0: float, r1: float, rad: float) -> void:
	L.cylr(pt, T, f, z, r0, r1, rad, L.rp(BARK), 8)
	for r in [r0 - 0.02, r1 + 0.02]:
		var pts: Array = []
		for i in 8:
			pts.append(Vector3(f + cos(TAU * i / 8.0) * rad * 0.82, r, z + sin(TAU * i / 8.0) * rad * 0.82))
		M.dpoly(pt, T, pts, CUT, Vector3(0, 1 if r > r0 else -1, 0))


## The cutting site on a size-1 footprint (4 x 4 m), its origin at its middle. frame 0..3: the saw goes down through the log and
## the chips fly; on the last frame the cut length has dropped.
static func forage(S: Array, T: Dictionary, frame := 0) -> void:
	var pt := M.part(S, 1)
	# stack of cut lengths: 3 + 2 + 1
	for row in 3:
		for i in 3 - row:
			_log(pt, T, -1.5 + i * 0.44 + row * 0.22, 0.3 + row * 0.38, 0.25, 1.6, 0.2)
	# stump
	L.cylz(pt, T, 1.25, 1.2, 0.08, 0.55, 0.32, L.rp(BARK), 8)
	_top(pt, T, 1.05, 1.45, 1.0, 1.4, 0.55, CUT)
	# sawhorse: two X trestles and a tie bar, a log on it
	for r in [-1.25, -0.35]:
		L.rod(pt, T, Vector3(0.1, r, 0.08), Vector3(0.9, r, 1.1), 0.06, L.rp(WOOD), 4)
		L.rod(pt, T, Vector3(0.9, r, 0.08), Vector3(0.1, r, 1.1), 0.06, L.rp(WOOD), 4)
	L.rod(pt, T, Vector3(0.5, -1.25, 0.35), Vector3(0.5, -0.35, 0.35), 0.045, L.rp(WOOD_D), 4)
	var cutr := 0.1
	_log(pt, T, 0.5, 0.82, -1.6, cutr, 0.2)
	if frame < 3:
		_log(pt, T, 0.5, 0.82, cutr + 0.04, 0.75, 0.2)
	else:
		_log(pt, T, 0.75, 0.3, cutr + 0.12, cutr + 0.75, 0.2)
	# chainsaw: orange body, bar coming down through the cut
	var sw := M.part(S, 2)
	var drop := [0.0, 0.16, 0.34, 0.34][frame] as float
	var body := Vector3(-0.15, cutr + 0.02, 1.24 - drop)
	L.bx(sw, T, body.x - 0.2, body.x + 0.12, body.y - 0.08, body.y + 0.08, body.z - 0.1, body.z + 0.12, L.rp(ORANGE))
	L.beam(sw, T, body + Vector3(0.12, 0.0, 0.0), body + Vector3(0.85, 0.0, -0.05), 0.03, 0.09, L.rp(STEEL_D))
	if frame < 3:
		var rng := [[0.5, 0.2, 0.5], [0.9, -0.15, 0.75], [1.1, 0.3, 0.3], [0.7, 0.45, 0.95], [1.3, -0.3, 0.55], [1.0, 0.1, 1.05]]
		for i in rng.size():
			var c: Array = rng[(i + frame * 2) % rng.size()]
			var cp := Vector3(0.6 + float(c[0]) * 0.5, cutr + float(c[1]) * 0.8, 0.5 + float(c[2]) * (0.7 + 0.25 * frame))
			M.dpx(sw, T, cp, CUT)
			M.dpx(sw, T, cp + Vector3(0.1, 0.0, 0.0), Color8(232, 208, 150))
	# sawdust on the ground under the cut
	var gr := M.part(S, 0)
	L.bx(gr, T, -1.85, 1.85, -1.85, 1.85, 0.0, 0.08, L.rp(DIRT), Vector3.ZERO, {"edge": false})    # trodden ground, 4 x 4 m
	_top(gr, T, 0.2, 1.3, cutr - 0.4, cutr + 0.6, 0.08, Color8(196, 172, 124))
