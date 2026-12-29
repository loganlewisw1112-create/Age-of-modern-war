extends "res://tools/art/g13_geo_kit.gd"
## G13 DISC-01-R - what lies in the rock: seven natural finds (ore body, coarse-crystal body, quartz vein, void, wet cavern, hot
## ground) and three rare ones (worked stone, seamless ribs, black plates). Each is drawn four ways: as a survey mark on the
## floor map, as the trace in the face of a dig, as the opened chamber, and as the sign on the surface.
## Rule for the player's eye: nature is irregular and earthy; worked stone has straight edges and wear; the ribs repeat in curves
## without one joint or right angle and fit no human body; the plates have no grain, no dust and no broken rock round them.
## The game never names the origin. Sources: docs/g13/discoveries/FINDS.md.
const KINDS := ["ore", "coarse", "quartz", "void", "cavern", "hot", "worked", "ribs", "plates"]
const TITLE := {"ore": "ORE BODY", "coarse": "COARSE-CRYSTAL BODY", "quartz": "QUARTZ VEIN AND POCKET", "void": "VOID", "cavern": "WET CAVERN", "hot": "HOT GROUND",
	"worked": "CUT AND WORN STONE", "ribs": "RIBS WITHOUT A JOINT", "plates": "BLACK PLATES"}
const TINT := {"ore": Color8(176, 84, 48), "coarse": Color8(214, 160, 140), "quartz": Color8(226, 232, 232), "void": Color8(40, 42, 46), "cavern": Color8(84, 150, 190),
	"hot": Color8(236, 176, 50), "worked": Color8(206, 176, 118), "ribs": Color8(168, 200, 190), "plates": Color8(12, 14, 18)}
const GOSSAN := [Color8(140, 70, 42), Color8(168, 88, 48), Color8(112, 58, 40), Color8(186, 116, 62)]
const LIME := [Color8(140, 126, 104), Color8(126, 112, 92), Color8(152, 138, 114), Color8(116, 104, 86)]
const STONE := Color8(202, 176, 128)
const RIB := Color8(196, 200, 188)
const RIB_IN := Color8(70, 116, 112)
const PLATE := Color8(16, 18, 24)
static var KIND := "ore"
static var RW := 7
static var RD := 5
## How much of a find is left: fresh (as it was broken open), open (part of it cut away, from the middle outwards), worked (nothing left but the
## marks of the cutting), lost (the roof came down on it).
static var LOOK := "fresh"


static func chamber(kind: String) -> Dictionary:
	KIND = kind
	RW = 10 if kind == "cavern" else 7
	RD = 7 if kind == "cavern" else 5
	var big := kind == "cavern"
	return {"name": "find_" + kind, "canvas": [760, 500] if big else [600, 400], "org": [330, 140] if big else [262, 130], "ground": _ground_ch, "hall": _chamber, "machines": [], "lamps": []}


static func _ground_ch(img: Image) -> void:
	for y in range(-5, RD + 5):
		for x in range(-5, RW + 5):
			if x < 0 or y < 0:
				rock_tile(img, x, y, WH, 0.78, clampf(1.05 - 0.2 * maxi(-x, -y), 0.0, 1.0) * clampf(minf(RW + 3 - x, RD + 3 - y) / 3.0, 0.0, 1.0))
			elif x >= RW or y >= RD:
				rock_tile(img, x, y, 0.0, 0.5, clampf(minf(RW + 4 - x, RD + 4 - y) / 4.0, 0.0, 1.0))
	floor_tiles(img, 3, 4, RD, RD + 3)


static func rocks() -> Array:
	return LIME if KIND in ["cavern", "worked"] else ST.ROCKS


## A band running over a rock wall: pts = [[along, z, half width]]; axis and plane as ST.rock_wall.
static func band(pt: Dictionary, axis: String, p: float, pts: Array, col: Color, seed := 1) -> void:
	var nrm := Vector3(1, 0, 0) if axis == "x" else Vector3(0, 1, 0)
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var c: Array = pts[i + 1]
		var q := func(u: float, z: float) -> Vector3: return Vector3(p + 0.012, u, z) if axis == "x" else Vector3(u, p + 0.012, z)
		var cc := col.lightened(0.05 * float(ST.hs(i, seed) % 5 - 2))
		pg(pt, [q.call(a[0], a[1] - a[2]), q.call(c[0], c[1] - c[2]), q.call(c[0], c[1] + c[2]), q.call(a[0], a[1] + a[2])], cc, nrm)


static func boulders(pt: Dictionary, pts: Array, cols: Array) -> void:
	for i in pts.size():
		var p: Array = pts[i]
		var c: Color = cols[i % cols.size()]
		shard(pt, Vector3(p[0], p[1], 0.0), Vector3(p[0] + 0.04, p[1] - 0.03, p[2] * 1.5), p[2], p[2] * 0.5, c, 5 + i % 3, i * 0.9)


## What the find shows on the north wall of a chamber or in the face of a drive (x0 = left end in tiles).
static func trace(S: Array, x0: float, ln_t: float) -> void:
	var pt := M.part(S, 0)
	var X0 := func(u: float) -> float: return x0 + u * ln_t
	match KIND:
		"ore":
			for k in 3:
				var o := 0.5 + 1.5 * k
				band(pt, "y", 0.0, [[X0.call(0.02), o + 1.6, 0.32], [X0.call(0.22), o + 1.1, 0.5], [X0.call(0.5), o + 1.3, 0.38], [X0.call(0.74), o + 0.5, 0.55], [X0.call(0.98), o + 0.4, 0.3]], GOSSAN[k], k)
				band(pt, "y", 0.002, [[X0.call(0.05), o + 1.6, 0.07], [X0.call(0.22), o + 1.15, 0.12], [X0.call(0.5), o + 1.3, 0.08], [X0.call(0.74), o + 0.55, 0.14], [X0.call(0.96), o + 0.4, 0.05]], Color8(206, 178, 96), k)
		"coarse":
			for k in 26:
				var u := float(ST.hs(k, 3) % 100) / 100.0
				var z := 0.6 + 5.4 * float(ST.hs(k, 5) % 100) / 100.0
				var s := 0.3 + 0.5 * float(ST.hs(k, 7) % 100) / 100.0
				var c: Color = [Color8(222, 178, 160), Color8(232, 214, 200), Color8(206, 150, 130), Color8(214, 216, 210), Color8(50, 46, 48)][k % 5]
				if absf(z - 3.4) > 2.6 - 1.4 * absf(u - 0.5):
					continue
				var q := func(du: float, dz: float) -> Vector3: return Vector3(X0.call(u) + du / 4.0, 0.012, z + dz)
				pg(pt, [q.call(-s, -s * 0.7), q.call(s * 0.8, -s), q.call(s, s * 0.6), q.call(-s * 0.7, s * 0.9)], c, Vector3(0, 1, 0))
				ln(pt, q.call(-s, -s * 0.7), q.call(-s * 0.7, s * 0.9), c.darkened(0.3), Vector3(0, 1, 0))
		"quartz":
			band(pt, "y", 0.0, [[X0.call(0.0), 1.3, 0.5], [X0.call(0.25), 2.4, 0.75], [X0.call(0.5), 3.1, 0.6], [X0.call(0.75), 4.6, 0.8], [X0.call(1.0), 5.4, 0.45]], Color8(224, 228, 224), 1)
			band(pt, "y", 0.002, [[X0.call(0.0), 1.3, 0.1], [X0.call(0.25), 2.4, 0.2], [X0.call(0.5), 3.1, 0.12], [X0.call(0.75), 4.6, 0.22], [X0.call(1.0), 5.4, 0.08]], Color8(248, 250, 248), 2)
			band(pt, "y", 0.0, [[X0.call(0.3), 5.6, 0.1], [X0.call(0.42), 4.2, 0.14], [X0.call(0.52), 2.8, 0.1]], Color8(214, 218, 214), 3)
			band(pt, "y", 0.0, [[X0.call(0.62), 1.2, 0.08], [X0.call(0.7), 2.6, 0.12], [X0.call(0.76), 4.4, 0.1]], Color8(214, 218, 214), 4)
		"void":
			pg(pt, [Vector3(X0.call(0.42), 0.012, 0.2), Vector3(X0.call(0.6), 0.012, 0.2), Vector3(X0.call(0.66), 0.012, 2.6), Vector3(X0.call(0.57), 0.012, 5.6), Vector3(X0.call(0.52), 0.012, 6.2), Vector3(X0.call(0.45), 0.012, 3.4)], Color8(10, 10, 12), Vector3(0, 1, 0))
			ln(pt, Vector3(X0.call(0.42), 0.014, 0.2), Vector3(X0.call(0.45), 0.014, 3.4), Color8(150, 140, 122), Vector3(0, 1, 0))
			ln(pt, Vector3(X0.call(0.45), 0.014, 3.4), Vector3(X0.call(0.52), 0.014, 6.2), Color8(150, 140, 122), Vector3(0, 1, 0))
		"cavern":
			for k in 9:      # flowstone curtain and wet streaks
				var u := 0.06 + 0.11 * k
				var h := 2.2 + 2.6 * float(ST.hs(k, 9) % 100) / 100.0
				band(pt, "y", 0.0, [[X0.call(u), 6.6, 0.3], [X0.call(u + 0.012), 6.6 - h * 0.5, 0.3]], Color8(206, 176, 130), k)
				pg(pt, [Vector3(X0.call(u - 0.03), 0.013, 6.8), Vector3(X0.call(u + 0.05), 0.013, 6.8), Vector3(X0.call(u + 0.03), 0.013, 6.8 - h), Vector3(X0.call(u + 0.005), 0.013, 6.4 - h)], [Color8(214, 184, 136), Color8(194, 160, 116), Color8(226, 206, 166)][k % 3], Vector3(0, 1, 0))
		"hot":
			for k in 6:
				var u := 0.08 + 0.16 * k
				band(pt, "y", 0.0, [[X0.call(u), 0.2, 0.2], [X0.call(u + 0.04), 1.8, 0.35], [X0.call(u + 0.01), 3.4 + 0.5 * (k % 3), 0.2]], [Color8(226, 196, 60), Color8(214, 120, 40), Color8(238, 226, 150)][k % 3], k)
				ln(pt, Vector3(X0.call(u + 0.03), 0.016, 0.3), Vector3(X0.call(u + 0.02), 0.016, 4.6 + 0.3 * k), Color8(66, 40, 30), Vector3(0, 1, 0))
		"worked":
			for r in 5:       # courses of cut blocks behind the broken rock, corners rounded by wear
				var z := 0.15 + 1.15 * r
				var a := 0.14 + 0.03 * r
				var u := a
				while u < 0.9 - 0.04 * r:
					var wd := 0.12 + 0.05 * float(ST.hs(int(u * 100), r) % 3)
					pg(pt, [Vector3(X0.call(u), 0.012, z), Vector3(X0.call(u + wd - 0.012), 0.012, z), Vector3(X0.call(u + wd - 0.012), 0.012, z + 1.05), Vector3(X0.call(u), 0.012, z + 1.05)], STONE.lightened(0.05 * float(ST.hs(r, int(u * 90)) % 4 - 2)), Vector3(0, 1, 0))
					u += wd
		"ribs":
			for k in 7:       # seven equal curves, the same gap every time
				var pts: Array = []
				for i in 9:
					var t := i / 8.0
					pts.append([X0.call(0.1 + 0.115 * k + 0.1 * sin(t * PI * 0.5) * 0.6), 0.1 + 6.4 * t, 0.0])
				for i in 8:
					var a2: Array = pts[i]
					var b2: Array = pts[i + 1]
					pg(pt, [Vector3(a2[0], 0.012, a2[1]), Vector3(a2[0] + 0.17, 0.012, a2[1]), Vector3(b2[0] + 0.17, 0.012, b2[1]), Vector3(b2[0], 0.012, b2[1])], RIB.darkened(0.12 * (1.0 - i / 8.0)), Vector3(0, 1, 0))
					pg(pt, [Vector3(a2[0] + 0.17, 0.012, a2[1]), Vector3(a2[0] + 0.25, 0.012, a2[1]), Vector3(b2[0] + 0.25, 0.012, b2[1]), Vector3(b2[0] + 0.17, 0.012, b2[1])], RIB_IN, Vector3(0, 1, 0))
		"plates":
			for k in 5:      # the rock's own bedding, running up to the plate and on again without a break
				band(pt, "y", 0.0, [[X0.call(0.0), 0.8 + 1.3 * k, 0.07], [X0.call(0.5), 1.1 + 1.3 * k, 0.07], [X0.call(1.0), 0.9 + 1.3 * k, 0.07]], Color8(150, 140, 120), k)
			var taken := LOOK == "worked"
			pg(pt, [Vector3(X0.call(0.34), 0.016, 0.0), Vector3(X0.call(0.66), 0.016, 0.0), Vector3(X0.call(0.78), 0.016, 6.9), Vector3(X0.call(0.46), 0.016, 6.9)], Color8(116, 108, 96) if taken else PLATE, Vector3(0, 1, 0))
			if taken:      # the plate went on into the rock: its cut edge stays as a line
				ln(pt, Vector3(X0.call(0.5), 0.02, 0.0), Vector3(X0.call(0.62), 0.02, 6.9), PLATE, Vector3(0, 1, 0))
				ln(pt, Vector3(X0.call(0.505), 0.02, 0.0), Vector3(X0.call(0.625), 0.02, 6.9), PLATE, Vector3(0, 1, 0))
				return
			ln(pt, Vector3(X0.call(0.34), 0.02, 0.0), Vector3(X0.call(0.46), 0.02, 6.9), Color8(120, 134, 150), Vector3(0, 1, 0))
			ln(pt, Vector3(X0.call(0.52), 0.02, 0.0), Vector3(X0.call(0.64), 0.02, 6.9), Color8(44, 50, 62), Vector3(0, 1, 0))


## The two back walls and the corner between them.
static func walls_ch(pt: Dictionary) -> void:
	ST.rock_wall(pt, "y", 0.0, 0.0, float(RW), 0.0, 7.3, 21, rocks())
	ST.rock_wall(pt, "x", 0.0, 0.0, float(RD), 0.0, 7.3, 22, rocks())
	rock_corner(pt, rocks())


static func shell_ch(S: Array) -> void:
	var fl := M.part(S, -1)
	var cols: Array = rocks()
	if KIND == "ore":
		cols = [ST.ROCKS[0], ST.ROCKS[1], GOSSAN[2], ST.ROCKS[2]]
	elif KIND == "hot":
		cols = [Color8(150, 132, 92), Color8(130, 112, 84), Color8(176, 156, 86), Color8(112, 96, 80)]
	ST.rough_top(fl, 0.0, float(RW), 0.0, float(RD), -0.2, 0.05, 0.1, 7, cols)
	var pt := M.part(S, 0)
	walls_ch(pt)
	var q := M.part(S, 1)
	for m in [[0.35, 0.35, 0.5, 0.5, 1.2, 3], [RW - 0.4, 0.4, 0.55, 0.45, 1.0, 4], [0.35, RD - 0.6, 0.45, 0.6, 0.9, 5]]:
		if KIND != "plates":
			ST.mound(q, m[0], m[1], m[2], m[3], m[4], m[5], 0.0, 10)
	if INGAME:
		return
	# the lined drive that broke in from the south
	for x in [2.94, 4.0]:
		bx(q, x, x + 0.06, float(RD), float(RD) + 3.0, 0.0, 1.1, Color8(136, 138, 130))
	for x in [2.9, 4.02]:
		bx(q, x, x + 0.08, float(RD) - 0.05, float(RD) + 0.05, 0.0, 3.6, STEEL_D)
	bx(q, 2.9, 4.1, float(RD) - 0.05, float(RD) + 0.05, 3.5, 3.75, STEEL_D)
	bx(q, 3.44, 3.56, float(RD) + 0.05, float(RD) + 0.09, 3.55, 3.7, LAMP)
	# a stand light, so every chamber is lit from the same side
	rod(q, Vector3(2.55, RD - 0.35, 0.0), Vector3(2.55, RD - 0.35, 2.2), 0.06, YEL)
	bx(q, 2.45, 2.65, RD - 0.39, RD - 0.31, 2.2, 2.5, LAMP)


static func _chamber(S: Array) -> void:
	shell_ch(S)
	if KIND != "ribs":
		trace(S, 0.3, RW - 0.6)
	var pt := M.part(S, 1)
	if KIND in ["ore", "coarse", "quartz"]:
		_cut_face(S)
	match KIND:
		"ore":
			boulders(pt, _left([[1.4, 1.1, 0.75], [2.0, 0.8, 0.5], [5.2, 1.0, 0.9], [4.6, 1.5, 0.5], [6.1, 2.4, 0.6], [1.0, 2.6, 0.55], [5.6, 3.3, 0.35], [2.4, 1.6, 0.3]]), [GOSSAN[0], Color8(196, 164, 84), GOSSAN[1], GOSSAN[3]])
		"coarse":
			for c in _left([[1.2, 0.8, 1.5, 0.9, 0], [2.1, 0.7, 1.1, 0.7, 1], [4.4, 0.8, 1.9, 1.0, 2], [5.3, 1.0, 1.2, 0.8, 0], [6.0, 1.6, 0.9, 0.7, 3], [1.0, 1.9, 1.0, 0.7, 2], [3.4, 0.6, 0.9, 0.6, 1]]):
				shard(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0] + 0.1, c[1] + 0.05, c[2]), c[3], c[3] * 0.85, [Color8(222, 178, 160), Color8(232, 218, 206), Color8(204, 148, 128), Color8(196, 200, 196)][c[4]], 4, 0.4 + c[0])
			for i in 9:       # black needles
				var x := 1.5 + 0.55 * i
				if _left([[x]]).is_empty():
					continue
				shard(pt, Vector3(x, 1.1 + 0.3 * (i % 3), 0.0), Vector3(x + 0.14 * (i % 3 - 1), 1.0 + 0.3 * (i % 3), 0.9 + 0.35 * (i % 4)), 0.12, 0.08, Color8(48, 46, 52), 6)
		"quartz":
			for cl in _left([[1.7, 0.75, 1.0, 11], [4.9, 0.8, 1.25, 13], [0.6, 2.4, 0.7, 7]]):      # clusters: every crystal grows from one foot and points away from the wall
				for i in cl[3]:
					var an: float = -0.2 + 3.5 * i / float(cl[3] - 1)
					var ou: float = (0.25 + 0.3 * float(ST.hs(i, 5) % 3)) * cl[2]
					var h: float = (2.9 - 0.75 * float(i % 3)) * cl[2] * (1.0 - 0.18 * float(ST.hs(i, 9) % 3))
					var ft := Vector3(cl[0] + 0.34 * cl[2] * cos(an) * (0.4 + 0.3 * (i % 3)), cl[1] + 0.26 * cl[2] * sin(an) * (0.4 + 0.3 * (i % 3)), 0.0)
					shard(pt, ft, ft + Vector3(ou * 0.55 * cos(an), ou * 0.45 * sin(an), h), 0.5 * cl[2] * (1.0 - 0.15 * (i % 3)), 0.42 * cl[2] * (1.0 - 0.15 * (i % 3)), Color8(214, 226, 230).darkened(0.05 * (i % 3)), 6, i)
			boulders(pt, _left([[3.0, 1.9, 0.25], [4.2, 2.1, 0.3], [1.7, 2.6, 0.22], [5.9, 2.9, 0.25]]), [Color8(226, 230, 228)])
		"void":
			var g := M.part(S, -0.5)
			var edge := [Vector2(2.7, 0.0), Vector2(4.6, 0.0), Vector2(5.0, 1.0), Vector2(4.6, 1.9), Vector2(5.1, 2.8), Vector2(4.3, 3.6), Vector2(3.1, 3.2), Vector2(2.7, 2.3), Vector2(3.0, 1.4)]
			var hole: Array = []
			for e in edge:
				hole.append(Vector3(e.x, e.y, 0.32))
			pg(g, hole, Color8(8, 9, 11))
			var inner: Array = []      # the far lip catches light, the near side falls away black
			for e in edge:
				inner.append(Vector3(lerpf(e.x, 4.1, 0.12), lerpf(e.y, 2.0, 0.12) + 0.1, 0.33))
			for i in [0, 1, 8, 7]:
				ln(g, hole[i], hole[(i + 1) % 9], Color8(170, 158, 134))
				pg(g, [hole[i], hole[(i + 1) % 9], inner[(i + 1) % 9], inner[i]], Color8(58, 52, 46))
			for sl in [[2.2, 0.8, 0.7], [5.6, 0.9, 0.8], [5.7, 2.3, 0.5], [2.0, 2.9, 0.45]]:
				shard(pt, Vector3(sl[0], sl[1], 0.1), Vector3(sl[0] + 0.25, sl[1] + 0.1, sl[2]), sl[2], sl[2] * 0.8, ST.ROCKS[1], 4, sl[0])
			for i in (0 if LOOK == "fresh" and INGAME else 5):           # rope barrier on posts, clear of the lip; the crew sets it once the split is made safe
				var a := [Vector2(2.35, 3.2), Vector2(2.9, 3.85), Vector2(3.7, 4.2), Vector2(4.6, 4.05), Vector2(5.4, 3.3)]
				rod(pt, Vector3(a[i].x, a[i].y, 0.0), Vector3(a[i].x, a[i].y, 1.1), 0.05, YEL)
				if i < 4:
					ln(pt, Vector3(a[i].x, a[i].y, 1.0), Vector3(a[i + 1].x, a[i + 1].y, 1.0), RED)
		"cavern":
			cavern_life(S)
		"hot":
			for v in [[1.5, 1.2, 0.9, 1.1], [4.3, 0.9, 1.1, 1.4], [5.7, 2.2, 0.7, 0.8], [2.5, 2.9, 0.6, 0.6]]:
				cz(pt, v[0], v[1], 0.0, v[3], v[2], Color8(220, 140, 52), 11, v[2] * 0.42)
				cz(pt, v[0], v[1], v[3] * 0.62, v[3] + 0.02, v[2] * 0.66, Color8(236, 206, 84), 9, v[2] * 0.4)
				cz(pt, v[0], v[1], v[3], v[3] + 0.04, v[2] * 0.26, Color8(50, 28, 22), 8)
				steam(S, v[0], v[1], v[3], 5.0, 0.8 + v[2] * 0.5)
			var m := M.part(S, -0.4)      # mud pool with bursting bubbles
			var ring: Array = []
			for i in 16:
				var t := TAU * i / 16.0
				ring.append(Vector3(4.7 + 0.95 * cos(t) * (1.0 + 0.12 * sin(i * 2.7)), 3.1 + 0.62 * sin(t) * (1.0 + 0.1 * cos(i * 1.9)), 0.3))
			pg(m, ring, Color8(126, 122, 112))
			for i in 16:
				ln(m, ring[i], ring[(i + 1) % 16], Color8(196, 186, 142))
			for k in 5:
				var u := fposmod(PH * 3.0 + k * 0.37, 1.0)
				ringz(m, 4.3 + 0.2 * k, 2.95 + 0.13 * (k % 3), 0.32, 0.1 + 0.42 * u, Color8(176, 172, 160).lerp(Color8(126, 122, 112), u))
		"worked":
			_worked(S, pt)
		"ribs":
			_ribs(S, pt)
		"plates":
			_plates(S, pt)
	if LOOK == "lost":
		_fallen(S)
	if KIND != "cavern" and not INGAME:
		person(S, 3.5, RD - 0.9, -PI / 2, {"suit": Color8(236, 150, 44), "trousers": NAVY, "head": "hardhat", "hat": Color8(244, 244, 236), "boot": Color8(24, 24, 28), "glove": Color8(240, 200, 60)}, p_hands(2.6, -1.6, 2.8, 2.6, 1.6, 2.8, 0.0, 0.0, "tablet"))


## What of a list of pieces [x, ...] still lies there: the machine stands at x 3.5 and takes the middle first, then the rest.
static func _left(a: Array) -> Array:
	return a if LOOK in ["fresh", "lost"] else a.filter(func(c): return LOOK == "open" and absf(float(c[0]) - 3.5) > 1.55)


## The place where the splitter has cut: a clean face behind the old one with the halves of its drill holes, a step at the foot and chips on the floor.
static func _cut_face(S: Array) -> void:
	if LOOK in ["fresh", "lost"]:
		return
	var x0 := 2.1 if LOOK == "open" else 0.55
	var x1 := 4.9 if LOOK == "open" else 6.5
	var pt := M.part(S, 0.5)
	var col: Color = (rocks()[0] as Color).lightened(0.1)
	var top: Array = []
	var n := int((x1 - x0) / 0.35)
	for i in n + 1:
		top.append(Vector3(lerpf(x0, x1, float(i) / n), 0.03, (5.2 if i % (n) != 0 else 4.4) + 0.5 * float(ST.hs(i, 61) % 5) / 4.0))
	for i in n:
		var a: Vector3 = top[i]
		var b2: Vector3 = top[i + 1]
		var m := 9
		for k in m:      # the cut rock: one flat face, its tone in soft patches
			for h in 2:
				var xa := lerpf(a.x, b2.x, 0.5 * h)
				var xb := lerpf(a.x, b2.x, 0.5 * h + 0.5)
				var ta := lerpf(a.z, b2.z, 0.5 * h)
				var tb := lerpf(a.z, b2.z, 0.5 * h + 0.5)
				var t := ST.nz(xa * 1.3, 0.45 * k, 77)
				pg(pt, [Vector3(xa, 0.03, ta * k / m), Vector3(xb, 0.03, tb * k / m), Vector3(xb, 0.03, tb * (k + 1) / m), Vector3(xa, 0.03, ta * (k + 1) / m)], col.darkened(0.12).lerp(col.lightened(0.12), t), Vector3(0, 1, 0))
		ln(pt, a, b2, Color8(44, 38, 34), Vector3(0, 1, 0))
		ln(pt, a - Vector3(0, 0, 0.14), b2 - Vector3(0, 0, 0.14), Color8(70, 62, 56), Vector3(0, 1, 0))      # the old face stands out over the cut
		if i % 2 == 0:
			ln(pt, Vector3(a.x + 0.17, 0.034, 0.3), Vector3(a.x + 0.17, 0.034, a.z - 0.5), col.darkened(0.28), Vector3(0, 1, 0))
			ln(pt, Vector3(a.x + 0.19, 0.034, 0.3), Vector3(a.x + 0.19, 0.034, a.z - 0.5), col.lightened(0.2), Vector3(0, 1, 0))
	for z in [1.75, 3.5]:
		ln(pt, Vector3(x0 + 0.1, 0.036, z), Vector3(x1 - 0.1, 0.036, z), col.darkened(0.25), Vector3(0, 1, 0))
	var chips: Color = {"ore": GOSSAN[1], "coarse": Color8(222, 178, 160), "quartz": Color8(226, 230, 228)}[KIND]
	for i in 16:
		var x := lerpf(x0, x1, float(ST.hs(i, 71) % 100) / 100.0)
		var y := 0.25 + 0.9 * float(ST.hs(i, 73) % 100) / 100.0
		shard(pt, Vector3(x, y, 0.0), Vector3(x + 0.02, y, 0.16), 0.13, 0.07, chips if i % 3 != 0 else col, 5, i)


## The roof came down: slabs and heaps over everything but the front edge.
static func _fallen(S: Array) -> void:
	var q := M.part(S, 1)
	var c: Array = rocks()
	var n := 0
	for y in range(0, RD):
		for x in range(0, RW):
			var u := float(ST.hs(x, y, 83) % 100) / 100.0
			if y > 0 and u < 0.34:
				continue
			var h := (2.9 - 0.36 * y) * (0.55 + 0.6 * u)
			ST.mound(q, x + 0.5, y + 0.45, 0.62, 0.56, h, 90 + n, 0.0, 12)
			if u > 0.55:
				shard(q, Vector3(x + 0.35, y + 0.4, h * 0.45), Vector3(x + 0.75, y + 0.55, h * 0.6 + 0.9), 0.85, 0.7, c[n % c.size()], 4, u * 6.0)
			n += 1


## Three nested door frames cut from the rock, a worn floor of slabs, steps, a fallen lintel, a band of unread cut marks.
static func _worked(S: Array, pt: Dictionary) -> void:
	if LOOK == "worked":      # sawn out block by block: a clean recess with the wire's lines, stumps, the bed of the lifted slabs
		pg(pt, [Vector3(1.6, 0.03, 0.0), Vector3(5.4, 0.03, 0.0), Vector3(5.4, 0.03, 6.3), Vector3(1.6, 0.03, 6.3)], STONE.darkened(0.3), Vector3(0, 1, 0))
		for i in 7:
			ln(pt, Vector3(1.6, 0.036, 0.9 * i + 0.1), Vector3(5.4, 0.036, 0.9 * i + 0.1), STONE.darkened(0.5), Vector3(0, 1, 0))
			ln(pt, Vector3(1.6 + 0.63 * i, 0.036, 0.0), Vector3(1.6 + 0.63 * i, 0.036, 6.3), STONE.darkened(0.42), Vector3(0, 1, 0))
		for c2 in [[1.3, 1.5], [5.7, 1.5]]:
			cz(pt, c2[0], c2[1], 0.0, 0.35, 0.75, STONE.darkened(0.08), 10)
		_slabs(S, 3)
		return
	for k in 3:
		var w0 := 1.15 - 0.3 * k
		var y0 := 0.12 + 0.13 * (2 - k)
		var h := 4.6 - 0.75 * k
		var c := STONE.darkened(0.07 * k)
		for s in [-1.0, 1.0]:
			bx(pt, 3.5 + s * w0 - 0.12, 3.5 + s * w0 + 0.12, 0.02, y0 + 0.02, 0.0, h, c)
		bx(pt, 3.5 - w0 - 0.2, 3.5 + w0 + 0.2, 0.02, y0 + 0.05, h, h + 0.7, c.lightened(0.05))
	pg(pt, [Vector3(3.08, 0.13, 0.0), Vector3(3.92, 0.13, 0.0), Vector3(3.92, 0.13, 3.1), Vector3(3.08, 0.13, 3.1)], Color8(20, 16, 14), Vector3(0, 1, 0))
	bx(pt, 1.7, 5.3, 0.02, 0.3, 5.35, 5.9, STONE)
	bx(pt, 1.5, 5.5, 0.02, 0.38, 5.9, 6.3, STONE.lightened(0.06))
	for i in 16:      # the cut marks: short strokes, no two alike, half of them worn away
		if ST.hs(i, 31) % 4 == 0:
			continue
		var x := 1.8 + 0.215 * i
		ln(pt, Vector3(x, 0.302, 5.45 + 0.1 * (i % 3)), Vector3(x + 0.06, 0.302, 5.78 - 0.08 * (i % 2)), Color8(96, 78, 52), Vector3(0, 1, 0))
		ln(pt, Vector3(x + 0.08, 0.302, 5.5), Vector3(x + 0.02 * (i % 4), 0.302, 5.62), Color8(96, 78, 52), Vector3(0, 1, 0))
	for x in [1.15, 5.85]:   # niches with an offering slab
		bx(pt, x - 0.35, x + 0.35, 0.02, 0.2, 1.1, 1.3, STONE)
		pg(pt, [Vector3(x - 0.28, 0.03, 1.3), Vector3(x + 0.28, 0.03, 1.3), Vector3(x + 0.28, 0.03, 2.5), Vector3(x - 0.28, 0.03, 2.5)], Color8(30, 24, 20), Vector3(0, 1, 0))
	for r in 3:
		bx(pt, 2.6 - 0.18 * r, 4.4 + 0.18 * r, 0.42 + 0.14 * r, 0.56 + 0.14 * r, 0.0, 0.6 - 0.17 * r, STONE.darkened(0.03 * r))
	_slabs(S, 0 if LOOK != "open" else 1)
	for c2 in [[1.3, 1.5, 3.4], [5.7, 1.5, 1.4]]:   # a standing pillar and a broken one
		cz(pt, c2[0], c2[1], 0.0, 0.35, 0.75, STONE.darkened(0.08), 10)
		if LOOK != "open" or c2[2] > 2.0:
			cz(pt, c2[0], c2[1], 0.35, c2[2], 0.52, STONE, 10, 0.46)
	if LOOK == "open":      # the loose pieces went first
		return
	cyh(pt, Vector3(5.2, 2.7, 0.55), Vector3(6.0, 3.1, 0.55), 0.48, STONE.darkened(0.05), 10)
	beam(pt, Vector3(1.3, 3.0, 0.4), Vector3(2.4, 3.5, 0.5), 0.6, 0.7, STONE.darkened(0.04))


## The worn floor; gone = how many of four slabs were taken (0 none, 1 the middle rows, 3 nearly all).
static func _slabs(S: Array, gone: int) -> void:
	var g := M.part(S, -0.6)
	for i in 5:
		for j in 4:
			if ST.hs(i, j, 6) % 5 == 0 or (gone == 1 and i in [2, 3] and j > 1) or (gone == 3 and ST.hs(i, j, 9) % 4 != 0):
				continue
			var x0 := 1.2 + 0.95 * i
			var y1 := 0.95 + 0.62 * j
			pg(g, [Vector3(x0, y1, 0.27), Vector3(x0 + 0.88, y1 + 0.02, 0.27), Vector3(x0 + 0.9, y1 + 0.56, 0.27), Vector3(x0 + 0.02, y1 + 0.55, 0.27)], STONE.darkened(0.12 + 0.03 * float(ST.hs(j, i) % 4)))


static func _ribs(S: Array, pt: Dictionary) -> void:
	# seven ribs stand out of the wall and bend over; every one is one piece, thinner toward the tip
	for k in 7:
		var x := 0.75 + 0.92 * k
		if LOOK == "worked" or LOOK == "open" and k in [2, 3, 4]:      # cut off at the foot: the stump shows the same smooth ring inside
			cz(pt, x, 0.17, 0.0, 0.75, 0.44, RIB, 11, 0.42)
			cz(pt, x, 0.17, 0.75, 0.78, 0.3, RIB_IN, 9)
			continue
		var last := Vector3(x, 0.15, 0.0)
		for i in 9:
			var t := (i + 1) / 9.0
			var p := Vector3(x + 0.18 * sin(t * 2.2), 0.15 + 1.15 * (1.0 - cos(t * 1.75)) * 0.62, 6.6 * sin(t * 1.62))
			var r := 0.44 * (1.0 - 0.6 * t)
			M.cyl(pt, _T, w(last.lerp(p, 0.5)), (w(p) - w(last)).normalized(), r, w(last).distance_to(w(p)) * 0.56, 9, SH.rp(RIB))
			last = p
	# the way in: a tall lens 1.1 m wide and 4.8 m high, taller and thinner than a person needs
	var lens: Array = []
	for i in 18:
		var t := TAU * i / 18.0
		lens.append(Vector3(3.96 + 0.15 * cos(t), 0.03, 2.5 + 2.4 * sin(t)))
	pg(pt, lens, Color8(12, 22, 24), Vector3(0, 1, 0))
	for i in 18:
		ln(pt, lens[i], lens[(i + 1) % 18], RIB_IN.lightened(0.3), Vector3(0, 1, 0))
	# floor of seven-sided plates that run into each other without a gap line; a low swell instead of steps
	var g := M.part(S, -0.6)
	for p in [[2.0, 1.9, 0.62], [3.3, 2.1, 0.7], [4.7, 1.9, 0.62], [2.7, 3.0, 0.5], [4.0, 3.1, 0.5]]:
		if LOOK == "worked":      # the bed a lifted plate leaves: the same seven sides, dark
			var bed: Array = []
			for i in 7:
				bed.append(Vector3(p[0] + p[2] * cos(TAU * i / 7.0), p[1] + p[2] * 0.95 * sin(TAU * i / 7.0), 0.3))
			pg(g, bed, Color8(58, 54, 50))
			continue
		var q: Array = []
		for i in 7:
			q.append(Vector3(p[0] + p[2] * cos(TAU * i / 7.0), p[1] + p[2] * 0.95 * sin(TAU * i / 7.0), 0.3))
		pg(g, q, RIB.darkened(0.2))
		var q2: Array = []
		for v in q:
			q2.append(Vector3(lerpf(v.x, p[0], 0.35), lerpf(v.y, p[1], 0.35), 0.31))
		pg(g, q2, RIB.darkened(0.08))
		glow(g, Vector3(p[0], p[1], 0.32), 0.5, Color(RIB_IN.r, RIB_IN.g, RIB_IN.b, 0.8))


static func _plates(S: Array, pt: Dictionary) -> void:
	var g := M.part(S, -0.6)
	for i in 4:     # dust lies in even rings round the plates and never on them
		var rr := 0.95 + 0.42 * i
		for k in 40:
			var a0 := TAU * k / 40.0
			var a1 := TAU * (k + 1) / 40.0
			ln(g, Vector3(3.7 + rr * 1.25 * cos(a0), 1.75 + rr * sin(a0), 0.36), Vector3(3.7 + rr * 1.25 * cos(a1), 1.75 + rr * sin(a1), 0.36), Color8(206, 214, 218).lerp(Color8(128, 122, 110), i / 4.0))
	# four plates 0.12 m thick, all one length, each leaning a different way; two pass through the rock
	for p in [[2.7, 0.9, 0.55, 0.1, 5.4, 0.9], [4.3, 0.7, -0.35, 0.55, 5.4, 1.1], [3.5, 2.0, 0.9, -0.3, 3.2, 0.7], [5.4, 1.9, 0.1, 0.2, 1.6, 1.3]]:
		var a := Vector3(p[0], p[1], 0.0)
		var up := Vector3(p[2] * 0.6, p[3] * 0.6, p[4])
		var sd := Vector3(cos(p[5]), -sin(p[5]) * 0.8, 0.0) * 0.42
		if LOOK == "worked" or LOOK == "open" and p[1] > 1.5:      # drawn out of the floor: a slot with sharp edges, no broken rock round it
			var o := Vector3(sd.y, -sd.x, 0.0) * 0.2 + Vector3(0.0, 0.0, 0.33)
			pg(g, [a - sd - o + Vector3(0, 0, 0.66), a + sd - o + Vector3(0, 0, 0.66), a + sd + o, a - sd + o], Color8(8, 9, 12))
			ln(g, a - sd + o, a + sd + o, Color8(150, 146, 136))
			continue
		var q := [a - sd, a + sd, a + sd + up, a - sd + up]
		pg(pt, q, PLATE, Vector3.ZERO)
		ln(pt, q[0], q[3], Color8(150, 166, 184))
		ln(pt, q[3], q[2], Color8(196, 210, 224))
		ln(pt, q[1], q[2], Color8(56, 64, 78))
		ln(pt, a - sd * 0.4 + up * 0.25, a - sd * 0.1 + up * 0.9, Color8(62, 74, 96))
		rec(a - sd, a + sd + up, 0.1)


## The wet cavern: columns, stalagmites, flowstone, a pool; the animals come from g13_cave_life.gd.
static func cavern_life(S: Array) -> void:
	var life = load("res://tools/art/g13_cave_life.gd")
	life.habitat(S)


# ------------------------------------------------------------------ the face of a dig
static func face_scene(kind: String) -> Dictionary:
	KIND = kind
	return {"name": "face_" + kind, "canvas": [300, 250], "org": [120, 100], "ground": _ground_face, "hall": _face, "machines": [], "lamps": []}


static func _ground_face(img: Image) -> void:
	for y in range(-3, 6):
		for x in range(-3, 7):
			if y < 0 or x < 0:
				rock_tile(img, x, y, WH, 0.78, clampf(1.0 - 0.3 * maxi(-x, -y), 0.0, 1.0) * clampf((6 - x) / 3.0, 0.0, 1.0))
			elif x >= 3 or y >= 3:
				rock_tile(img, x, y, 0.0, 0.5, clampf(minf(6 - x, 6 - y) / 3.0, 0.0, 1.0))


static func _face(S: Array) -> void:
	ST.rough_top(M.part(S, -1), 0.0, 3.0, 0.0, 3.0, -0.2, 0.05, 0.08, 9, rocks())
	var pt := M.part(S, 0)
	ST.rock_wall(pt, "y", 0.0, 0.0, 3.0, 0.0, 7.3, 31, rocks())
	ST.rock_wall(pt, "x", 0.0, 0.0, 3.0, 0.0, 7.3, 33, ST.SHOT)
	trace(S, 0.15, 2.7)
	var q := M.part(S, 1)
	ST.mound(q, 2.3, 0.7, 0.5, 0.4, 0.9, 8, 0.0, 10)
	ST.crew(S, ST.HAT, 1.3, 1.6, 5, false)
	if KIND == "hot":
		steam(S, 1.4, 0.3, 1.0, 5.0, 0.9)


# ------------------------------------------------------------------ the floor map
## The fixed floor screen with survey marks on the rock round the hall. Three stages: a broken ring (unknown), a ring with the
## first colour in it (tentative), a closed ring with the material's own pattern (supported). No word or sign tells the origin.
static func map_scene() -> Dictionary:
	return {"name": "map", "canvas": [1800, 960], "org": [900, 330], "ground": _ground_map, "hall": _map_marks, "machines": [], "lamps": []}


static func _ground_map(img: Image) -> void:
	W = 20
	D = 14
	FIXTURES = true
	img.blit_rect(_rock_base([]), Rect2i(0, 0, CW, CH), Vector2i.ZERO)
	_hall(img, [])
	_lips(img)
	_walls(img, {})


static func _map_marks(S: Array) -> void:
	var pt := M.part(S, 1)
	var at := [[2.5, -3.2], [6.0, -4.2], [9.5, -3.0], [13.0, -4.0], [16.5, -3.1], [-3.2, 2.0], [-4.0, 5.5], [-3.0, 9.0], [-4.0, 12.3]]
	for i in KINDS.size():
		survey_mark(pt, at[i][0], at[i][1], KINDS[i], 2)
	survey_mark(pt, 19.6, -4.2, "ore", 0)
	survey_mark(pt, -4.2, -4.4, "ore", 1)


static func survey_mark(pt: Dictionary, x: float, y: float, kind: String, stage: int, z := WHM, r := 1.15) -> void:
	var c: Color = TINT[kind]
	var P2 := func(a: float, k: float) -> Vector3: return Vector3(x + r * k * cos(a), y + r * k * sin(a), z)
	if stage >= 1:
		var q: Array = []
		for i in 24:
			q.append(P2.call(TAU * i / 24.0, 0.86 * (0.86 + 0.14 * sin(i * 2.3 + x))))
		pg(pt, q, Color(c.r, c.g, c.b, 0.3 if stage == 1 else 0.62))
	if stage == 2:
		match kind:
			"ore", "quartz":
				for k in 3:
					for i in 5:
						ln(pt, Vector3(x - 0.7 + 0.28 * i, y - 0.4 + 0.35 * k + 0.12 * sin(i * 1.7), z), Vector3(x - 0.42 + 0.28 * i, y - 0.4 + 0.35 * k + 0.12 * sin(i * 1.7 + 1.7), z), c.lightened(0.45) if kind == "quartz" else Color8(236, 196, 96))
			"coarse":
				for k in 8:
					var a := k * 2.4
					var s := 0.12 + 0.03 * (k % 3)
					var o := Vector3(x + 0.55 * cos(a) * (0.4 + 0.08 * k), y + 0.55 * sin(a) * (0.4 + 0.08 * k), z)
					pg(pt, [o + Vector3(-s, -s, 0), o + Vector3(s, -s * 0.6, 0), o + Vector3(s, s, 0), o + Vector3(-s * 0.6, s, 0)], [Color8(240, 206, 190), Color8(60, 56, 60), Color8(236, 230, 224)][k % 3])
			"cavern":
				for k in 3:       # ripple rings: water
					for i in 20:
						var b0 := TAU * i / 20.0
						ln(pt, Vector3(x + (0.2 + 0.24 * k) * cos(b0), y + (0.2 + 0.24 * k) * sin(b0), z), Vector3(x + (0.2 + 0.24 * k) * cos(b0 + 0.32), y + (0.2 + 0.24 * k) * sin(b0 + 0.32), z), Color8(190, 230, 244))
			"void":             # a black split with a light lip
				var sp := [Vector2(-0.6, 0.35), Vector2(-0.15, 0.1), Vector2(0.1, 0.3), Vector2(0.65, -0.3), Vector2(0.15, -0.15), Vector2(-0.1, -0.35)]
				var qq: Array = []
				for e in sp:
					qq.append(Vector3(x + e.x, y + e.y, z))
				pg(pt, qq, Color8(4, 5, 6))
				for i in 6:
					ln(pt, qq[i], qq[(i + 1) % 6], Color8(176, 168, 150))
			"hot":
				for k in 3:
					for i in 4:
						ln(pt, Vector3(x - 0.5 + 0.5 * k + 0.1 * sin(i * 2.0), y - 0.6 + 0.28 * i, z), Vector3(x - 0.5 + 0.5 * k + 0.1 * sin(i * 2.0 + 2.0), y - 0.32 + 0.28 * i, z), Color8(150, 50, 24))
			"worked":
				for k in 3:
					var s := 0.25 + 0.2 * k
					for e in [[-s, -s, s, -s], [s, -s, s, s], [s, s, -s, s], [-s, s, -s, -s]]:
						ln(pt, Vector3(x + e[0], y + e[1], z), Vector3(x + e[2], y + e[3], z), Color8(92, 70, 40))
			"ribs":
				for k in 5:
					for i in 4:
						var a0 := -1.0 + 0.5 * i
						ln(pt, Vector3(x - 0.75 + 0.3 * k + 0.2 * cos(a0), y + 0.55 * sin(a0), z), Vector3(x - 0.75 + 0.3 * k + 0.2 * cos(a0 + 0.5), y + 0.55 * sin(a0 + 0.5), z), Color8(30, 84, 80))
			"plates":
				ln(pt, Vector3(x - 0.5, y + 0.4, z), Vector3(x + 0.3, y - 0.5, z), Color8(170, 186, 204))
				ln(pt, Vector3(x - 0.2, y + 0.55, z), Vector3(x + 0.6, y - 0.35, z), Color8(96, 108, 126))
	for i in 24:
		if stage == 0 and i % 3 != 0:
			continue
		if stage == 1 and i % 3 == 2:
			continue
		var col := AMBER if stage < 2 else Color8(120, 226, 150)
		ln(pt, P2.call(TAU * i / 24.0, 1.0), P2.call(TAU * (i + 1) / 24.0, 1.0), col)
		ln(pt, P2.call(TAU * i / 24.0, 1.04), P2.call(TAU * (i + 1) / 24.0, 1.04), col.darkened(0.25))


# ------------------------------------------------------------------ the surface
static func surface_scene(kind: String) -> Dictionary:
	KIND = kind
	return {"name": "surf_" + kind, "canvas": [400, 260], "org": [200, 40], "ground": _ground_surf, "hall": _surface, "machines": [], "lamps": []}


static func _ground_surf(img: Image) -> void:
	for py in img.get_height():
		for px in img.get_width():
			var v := Vector2(px, py) - ORG
			var tx := v.x / 64.0 + v.y / 32.0
			var ty := v.y / 32.0 - v.x / 64.0
			if tx < 0.0 or ty < 0.0 or tx > 6.0 or ty > 6.0:
				continue
			var n := P.vnoise(tx * 40.0, ty * 40.0, 30.0, 5) * 0.6 + P.vnoise(tx * 40.0, ty * 40.0, 9.0, 8) * 0.4
			var c := Color8(84, 96, 58).lerp(Color8(112, 116, 74), n)
			if P.hn(px, py, 3) > 0.86:
				c = c.lightened(0.09)
			elif P.hn(px, py, 4) > 0.9:
				c = c.darkened(0.12)
			var d := Vector2(tx - 3.0, ty - 3.0).length()
			match KIND:
				"ore":
					if d + n < 2.1: c = c.lerp(Color8(150, 78, 44), 0.75)
				"hot":
					if d + n < 2.5: c = c.lerp(Color8(196, 176, 110), 0.8)
					if d + n < 1.5: c = c.lerp(Color8(230, 200, 70), 0.6)
				"void":
					if d < 2.0: c = c.darkened(0.4 * (1.0 - d / 2.0) + (0.3 if fposmod(d * 2.6, 1.0) < 0.14 else 0.0))
				"cavern":
					if d + n * 0.4 < 1.9: c = c.lerp(Color8(150, 138, 112), 0.7)
				"coarse", "quartz":
					if d + n < 1.8: c = c.lerp(Color8(136, 122, 96), 0.7)
				"plates":
					if d < 2.02: c = c.lerp(Color8(196, 206, 206), 0.5 if d < 1.9 else 0.0)
				"ribs":
					if d > 1.35 and d < 1.6: c = c.lerp(Color8(140, 134, 110), 0.55)
			img.set_pixel(px, py, c)


static func _surface(S: Array) -> void:
	var pt := M.part(S, 1)
	match KIND:
		"ore":
			boulders(pt, [[2.4, 2.4, 0.6], [3.0, 2.7, 0.9], [3.6, 2.5, 0.55], [2.7, 3.3, 0.45], [3.5, 3.4, 0.6], [2.0, 3.0, 0.35], [4.1, 3.1, 0.3]], GOSSAN)
		"coarse":
			for c in [[2.5, 2.6, 0.9, 0.7], [3.1, 2.5, 1.2, 0.8], [3.6, 2.9, 0.8, 0.6], [2.9, 3.2, 0.6, 0.55], [3.9, 3.4, 0.4, 0.4]]:
				shard(pt, Vector3(c[0], c[1], 0.0), Vector3(c[0] + 0.06, c[1], c[2]), c[3], c[3] * 0.85, [Color8(222, 178, 160), Color8(232, 218, 206)][int(c[0] * 10.0) % 2], 4, c[0])
		"quartz":
			for i in 9:
				var x := 1.7 + 0.32 * i
				shard(pt, Vector3(x, 3.6 - 0.14 * i, 0.0), Vector3(x + 0.05, 3.55 - 0.14 * i, 0.5 + 0.35 * (ST.hs(i, 2) % 3)), 0.42, 0.24, Color8(232, 234, 228), 5, i)
			boulders(pt, [[2.4, 4.2, 0.18], [3.4, 4.0, 0.16], [4.0, 3.6, 0.2], [2.0, 2.8, 0.15]], [Color8(236, 238, 232)])
		"void":
			for i in 4:
				var a := 0.7 + 1.5 * i
				rod(pt, Vector3(3.0 + 1.4 * cos(a), 3.0 + 1.4 * sin(a), 0.0), Vector3(3.0 + 1.36 * cos(a), 3.0 + 1.36 * sin(a), 0.9), 0.07, Color8(110, 86, 58))
		"cavern":
			var g := M.part(S, -0.5)
			var mouth: Array = []
			for i in 14:
				var t := TAU * i / 14.0
				mouth.append(Vector3(3.0 + 0.95 * cos(t) * (1.0 + 0.12 * sin(i * 2.1)), 3.0 + 0.8 * sin(t) * (1.0 + 0.1 * cos(i * 1.7)), 0.02))
			pg(g, mouth, Color8(10, 12, 12))
			for i in 14:
				if i >= 6 and i < 13:
					var a3: Vector3 = mouth[i]
					var b3: Vector3 = mouth[(i + 1) % 14]
					pg(g, [a3, b3, Vector3(lerpf(b3.x, 3.0, 0.25), lerpf(b3.y, 3.0, 0.25) + 0.12, 0.03), Vector3(lerpf(a3.x, 3.0, 0.25), lerpf(a3.y, 3.0, 0.25) + 0.12, 0.03)], LIME[i % 4].darkened(0.25))
			boulders(pt, [[1.8, 2.4, 0.4], [2.4, 1.9, 0.5], [3.4, 1.8, 0.45], [4.2, 2.6, 0.35], [2.0, 3.8, 0.3]], LIME)
			for i in 9:
				var a4 := 2.6 + 0.35 * i
				cz(pt, 3.0 + 1.35 * cos(a4), 3.0 + 1.2 * sin(a4), 0.0, 0.7, 0.35, Color8(70, 118, 58), 7, 0.1)
		"hot":
			for v in [[2.6, 2.7], [3.5, 3.1], [2.9, 3.7]]:
				cz(pt, v[0], v[1], 0.0, 0.35, 0.6, Color8(226, 160, 60), 9, 0.25)
				steam(S, v[0], v[1], 0.3, 6.0, 1.0)
			for i in 3:       # trees killed by the ground
				var x := [1.6, 4.4, 4.0][i] as float
				var y := [2.2, 2.4, 4.3][i] as float
				rod(pt, Vector3(x, y, 0.0), Vector3(x + 0.03, y, 3.4), 0.12, Color8(150, 142, 126))
				rod(pt, Vector3(x, y, 2.0), Vector3(x + 0.2, y - 0.1, 3.0), 0.07, Color8(150, 142, 126))
		"worked":
			for r in 4:       # steps going down under the turf, between two walls
				bx(pt, 2.6, 3.4, 2.3 + 0.28 * r, 2.58 + 0.28 * r, 0.0, 0.16 * r + 0.04, STONE.darkened(0.3 - 0.08 * r))
			pg(M.part(S, -0.5), [Vector3(2.6, 1.95, 0.02), Vector3(3.4, 1.95, 0.02), Vector3(3.4, 2.32, 0.02), Vector3(2.6, 2.32, 0.02)], Color8(16, 14, 12))
			bx(pt, 2.4, 2.6, 1.8, 3.5, 0.0, 0.8, STONE)
			bx(pt, 3.4, 3.6, 1.8, 3.5, 0.0, 0.8, STONE)
			bx(pt, 2.3, 3.7, 1.75, 1.95, 0.0, 1.3, STONE.lightened(0.05))
			for q in [[1.2, 4.2, 3.4, 4.35], [4.3, 1.4, 4.45, 3.2], [1.0, 1.2, 1.15, 2.6]]:
				bx(pt, q[0], q[2], q[1], q[3], 0.0, 0.3, STONE.darkened(0.08))
		"ribs":
			for i in 7:       # seven tips, even all the way round
				var a5 := TAU * i / 7.0
				var o := Vector3(3.0 + 1.47 * cos(a5), 3.0 + 1.47 * sin(a5), 0.0)
				shard(pt, o, o + Vector3(-0.22 * cos(a5), -0.22 * sin(a5), 1.7), 0.26, 0.09, RIB, 8)
		"plates":
			var a6 := Vector3(2.9, 2.9, 0.0)
			var up := Vector3(0.1, -0.05, 4.6)
			var sd := Vector3(0.32, 0.05, 0.0)
			pg(pt, [a6 - sd, a6 + sd, a6 + sd + up, a6 - sd + up], PLATE, Vector3.ZERO)
			ln(pt, a6 - sd, a6 - sd + up, Color8(150, 166, 184))
			ln(pt, a6 - sd + up, a6 + sd + up, Color8(196, 210, 224))
	if not INGAME:
		fig(S, TROOP, 4.6, 4.7, 5)


# ------------------------------------------------------------------ samples as they lie in the tray (four origins)
static func lumps(out: Image, x: int, y: int) -> void:
	pass
