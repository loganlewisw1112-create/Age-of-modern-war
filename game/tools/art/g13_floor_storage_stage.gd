extends "res://tools/art/g13_floor_storage_rooms.gd"
## G13 FLR-02-R: STORAGE, the DIG and FIT-OUT stages (hall and back rooms), generated from the approved storage generators so
## walls, gates, rooms and equipment positions are the finished floor's. Finished equipment is drawn by the approved functions
## (idle: STATE "shutdown", PH_STOP); a stage only adds what is not finished and removes what is not built yet.
##   godot --headless --path . -s tools/art/g13_air_floors.gd -- --floor=storage_stage --stage=dig1|dig2|fit1|fit2 --view=hall|rooms --frames=0-23 --out=<abs dir>
## Order of the dig (nearest the main lift first): spares, control, dust plant, assay lab. DIG 1/3: control face being drilled and
## mucked, spares being sprayed. DIG 2/3: assay face drilled, dust cleaned up, control sprayed.
const ST = preload("res://tools/art/g13_stage_storage.gd")
const HEADS := {
	"spares": {"ax": "w", "g": [2.0, 3.0], "v": [1.0, 4.0], "u1": 7.0},
	"control": {"ax": "w", "g": [8.0, 9.0], "v": [7.5, 10.5], "u1": 7.0},
	"dust": {"ax": "n", "g": [10.0, 11.0], "v": [9.0, 12.5], "u1": 6.0},
	"assay": {"ax": "n", "g": [14.0, 15.0], "v": [14.0, 16.5], "u1": 6.0}}
const PROG := {   # driven fraction, sprayed fraction of the driven length
	"dig1": {"spares": [1.0, 0.7], "control": [0.92, 0.3], "dust": [0.0, 0.0], "assay": [0.0, 0.0]},
	"dig2": {"spares": [1.0, 1.0], "control": [1.0, 0.8], "dust": [1.0, 0.5], "assay": [0.95, 0.15]}}
const MUCKF := Color8(92, 84, 72)
static var STG := "dig1"
static var VIEW := "hall"


static func _args() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--stage="):
			STG = s.substr(8)
		elif s.begins_with("--view="):
			VIEW = s.substr(7)


static func is_dig() -> bool:
	return STG.begins_with("dig")


static func spec() -> Dictionary:
	_args()
	var s: Dictionary = (S0 if VIEW == "hall" else load("res://tools/art/g13_floor_storage_rooms.gd")).spec()
	STATE = "shutdown"
	s.file = "floor_storage_%s_%s" % [STG, VIEW]
	var pct := "1/3" if STG.ends_with("1") else "2/3"
	s.name = "STORAGE - %s %s - %s" % [("DIG" if is_dig() else "FIT-OUT"), pct, ("HALL" if VIEW == "hall" else "BACK ROOMS")]
	s.frames = 16
	s.key = 6
	s.paint = _paint_st()
	s.hall = _stage_hall
	s.tubes = _tubes()
	s.sub = _sub()
	s.closeups = _closeups()
	s.strip = _strip()
	return s


static func _sub() -> String:
	var a := "FIXED 20 X 14 HALL - 4 M TILE - SOLDIER 18 PX - SAME WALLS, GATES AND ROOMS AS THE FINISHED FLOOR - "
	match STG:
		"dig1": return a + "DIG 1/3: THE SMALL STORE WORKS WHILE CREWS DRIVE THE BACK ROOMS: SPARES DONE, CONTROL FACE BEING DRIVEN"
		"dig2": return a + "DIG 2/3: SPARES + CONTROL LINED, DUST PLANT DUG, ASSAY HEADING DRILLED"
		"fit1": return a + "FIT-OUT 1/3: HALL OFFLINE - BUNKERS + CAGE FINISHED, RACKING UPRIGHTS, MACHINES ON SKIDS UNDER SHEETS"
	return a + "FIT-OUT 2/3: HIGH-BAY STORE AND BALER FINISHED, CRUSHING LINE BEING ERECTED, CONVEYOR TRUSS WITHOUT BELTS"


static func _paint_st() -> Array:
	var p: Array = []
	if STG == "fit2":
		p += hatch_segs(5.75, 3.5, 20.0, 5.0, Color(0.95, 0.78, 0.2, 0.18), 0.6)
		p += _pl([Vector2(1.5, 6.0), Vector2(19.8, 6.0)], Color(0.92, 0.92, 0.88, 0.5))
	return p


# ================================================================== tubes (what is behind each gate / in the cuts)
static func _tubes() -> Array:
	var t: Array = []
	if VIEW == "hall":
		var nm := ["dust", "assay", "spares", "control"]
		var tl := [[10.0, 11.0, -3.0, -1.0, "n"], [14.0, 15.0, -3.0, -1.0, "n"], [-3.0, -1.0, 2.0, 3.0, "w"], [-3.0, -1.0, 8.0, 9.0, "w"]]
		for i in 4:
			var r: Array = tl[i]
			var d := {"kind": "room", "axis": r[4], "rect": [r[0], r[1], r[2], r[3]], "hd": 4.0, "wall": ST.ROCKS[0] if is_dig() else Color8(70, 74, 72)}
			d["gate"] = [int(r[0]), int(r[1])] if r[4] == "n" else [int(r[2]), int(r[3])]
			d["build"] = _peek.bind(nm[i])
			if is_dig() and _truck_head() == nm[i]:
				d["cross"] = _cross_lhd
			t.append(d)
	else:
		t = [
			{"kind": "room", "axis": "n", "rect": [14.0, 15.0, -3.0, -1.0], "gate": [14, 15], "hd": 4.0, "build": _noop},
			{"kind": "room", "axis": "w", "rect": [-3.0, -1.0, 8.0, 9.0], "gate": [8, 9], "hd": 4.0, "build": _noop},
			{"kind": "shaft", "axis": "n", "rect": NCUT, "gate": [10, 11], "deep": false, "build": _north_stage},
			{"kind": "shaft", "axis": "w", "rect": WCUT, "gate": [2, 3], "deep": false, "build": _west_stage}]
	return t


static func _noop(_S: Array, _t: Dictionary) -> void:
	pass


static func _truck_head() -> String:
	return "control" if STG == "dig1" else "dust"


static func _cross_lhd(S: Array) -> void:
	_lhd_cycle(S)


# ================================================================== heading geometry (u runs out from the hall wall)
static func _ub(pt: Dictionary, ax: String, u0: float, u1: float, v0: float, v1: float, z0: float, z1: float, col: Color) -> void:
	if ax == "w":
		bx(pt, -u1, -u0, v0, v1, z0, z1, col, Vector3.ZERO, {"edge": false})
	else:
		bx(pt, v0, v1, -u1, -u0, z0, z1, col, Vector3.ZERO, {"edge": false})


## Side wall at lateral plane v (facing +v: the side the camera sees), u cells u0..u1.
static func _side(pt: Dictionary, ax: String, v: float, u0: float, u1: float, z0: float, z1: float, seed: int, cols: Array, rough: float) -> void:
	if ax == "w":
		ST.rock_wall(pt, "y", v, -maxf(u0, u1), -minf(u0, u1), z0, z1, seed, cols, rough)
	else:
		ST.rock_wall(pt, "x", v, -maxf(u0, u1), -minf(u0, u1), z0, z1, seed, cols, rough)


## The end face at u = uf (facing the hall), lateral v0..v1.
static func _end(pt: Dictionary, ax: String, uf: float, v0: float, v1: float, z0: float, z1: float, seed: int, cols: Array, rough: float) -> void:
	if ax == "w":
		ST.rock_wall(pt, "x", -uf, v0, v1, z0, z1, seed + 5, cols, rough)
	else:
		ST.rock_wall(pt, "y", -uf, v0, v1, z0, z1, seed + 5, cols, rough)


static func _lat(h: Dictionary, u: float) -> Array:
	return h.g if u < 3.0 else h.v


## One drive (corridor then room) at progress q: floor, rock walls and face, the solid rock still to dig, and the lining.
static func _heading(pt: Dictionary, key: String, q: float, lined: float, seed: int) -> void:
	var h: Dictionary = HEADS[key]
	var ax: String = h.ax
	var u1: float = h.u1
	var g: Array = h.g
	var v: Array = h.v
	var uf := 1.0 + q * (u1 - 1.0)
	var ul := 1.0 + lined * (uf - 1.0)
	# floor of what is dug (muck on rough rock), corridor part then room part
	_ub(pt, ax, 1.0, minf(uf, 3.0), g[0], g[1], -0.03, 0.03, MUCKF)
	if uf > 3.0:
		_ub(pt, ax, 3.0, uf, v[0], v[1], -0.03, 0.03, MUCKF)
	# the rock still to be driven stands as a block with a lumpy top
	for sec in [[maxf(uf, 1.0), minf(3.0, u1), g], [maxf(uf, 3.0), u1, v]]:
		if sec[1] > sec[0] + 0.01:
			_ub(pt, ax, sec[0], sec[1], sec[2][0], sec[2][1], 0.0, 2.6, ST.ROCKS[2])
			_mass(pt, ax, sec[0], sec[1], sec[2][0], sec[2][1], seed)
			_side(pt, ax, sec[2][1], sec[0], sec[1], 0.0, 3.3, seed + 3, ST.ROCKS, 0.14)
	if q > 0.0:
		var ue := minf(uf, 3.0)
		# walls: far side full height, near side a low berm (the view is laid open)
		_wall(pt, ax, g[0], 1.0, ue, ul, seed)
		_side(pt, ax, g[1], 1.0, ue, 0.0, 0.6, seed + 9, ST.ROCKS, 0.1)
		if uf > 3.0:
			_wall(pt, ax, v[0], 3.0, uf, ul, seed + 1)
			_side(pt, ax, v[1], 3.0, uf, 0.0, 0.6, seed + 11, ST.ROCKS, 0.1)
			for st in [[v[0], g[0]], [g[1], v[1]]]:   # the step where the drive widens to the room
				if absf(float(st[1]) - float(st[0])) > 0.01:
					_end(pt, ax, 3.0, minf(st[0], st[1]), maxf(st[0], st[1]), 0.0, 3.8, seed + 2, ST.SHOT if ul >= 3.0 else ST.FRESH, 0.05)
		# the working face
		var f0: float = (g[0] if uf <= 3.0 else v[0])
		var f1: float = (g[1] if uf <= 3.0 else v[1])
		if q < 1.0:
			_end(pt, ax, uf, f0, f1, 0.0, 3.6, seed + 4, ST.FRESH, 0.2)
			_face_detail(pt, ax, uf, f0, f1, q, seed)


## Unexcavated rock as a broken mass: 0.25-tile blocks at uneven heights (value noise plus ledges), boulders sitting on top and
## dark joint cracks, so it reads as rock and not as paving.
static func _mass(pt: Dictionary, ax: String, u0: float, u1: float, v0: float, v1: float, seed: int) -> void:
	var nu := maxi(1, int(ceil((u1 - u0) / 0.25)))
	var nv := maxi(1, int(ceil((v1 - v0) / 0.25)))
	for i in nu:
		for j in nv:
			var a0 := u0 + (u1 - u0) * i / nu
			var a1 := u0 + (u1 - u0) * (i + 1) / nu
			var b0 := v0 + (v1 - v0) * j / nv
			var b1 := v0 + (v1 - v0) * (j + 1) / nv
			var h := ST.hs(i, j, seed)
			var low := 0.55 * sin(float(i) * 0.9 + float(seed)) + 0.45 * sin(float(j) * 1.3 + float(i) * 0.4)   # slow swell
			var z1 := 3.4 + 0.5 * low + 0.7 * float(h % 5) / 4.0 - (0.5 if h % 7 == 0 else 0.0)
			var col: Color = ST.ROCKS[h % 5].lightened(0.04 * z1 - 0.1)
			_ub(pt, ax, a0, a1, b0, b1, 2.6, z1, col)
			if h % 3 == 0:   # a boulder perched on the block
				var s := 0.05 + 0.03 * float(h % 4)
				var ca := (a0 + a1) * 0.5 + 0.03 * float(h % 3)
				var cb := (b0 + b1) * 0.5
				_ub(pt, ax, ca - s, ca + s, cb - s, cb + s, z1, z1 + 0.35 + 0.1 * float(h % 4), ST.ROCKS[(h + 1) % 5].lightened(0.1))
			if h % 4 == 1:   # joint crack: a dark slot down the block
				_ub(pt, ax, a0, a0 + 0.03, b0, b1, z1 - 0.8, z1, Color8(34, 30, 26))


## The blasted face: dark drilled holes with steel left in, bootlegs, and a muck slope at its foot cleared on one side.
static func _face_detail(pt: Dictionary, ax: String, uf: float, f0: float, f1: float, q: float, seed: int) -> void:
	var a := f0 + 0.14
	var row := 0
	while a < f1 - 0.1:
		var z := 0.5 + (0.32 if row % 2 == 1 else 0.0)
		while z < 3.2:
			var h := ST.hs(row, int(z * 10.0), seed)
			if h % 3 != 0:
				_ub(pt, ax, uf - 0.03, uf + 0.02, a - 0.02, a + 0.02, z, z + 0.1, Color8(20, 18, 16))
			a += 0.0
			z += 0.65
		a += 0.16
		row += 1
	# muck slope at the foot of the face, from the face outwards, only across the part of it the loader works
	var m0 := f0
	var m1 := f0 + (f1 - f0) * 0.45
	var n := int(ceil((m1 - m0) / 0.25))
	for i in n:
		for k in 5:
			var d := float(k) * 0.26
			var h := ST.hs(i, k, seed + 21)
			var hh := 1.7 * pow(maxf(0.0, 1.0 - d / 1.35), 1.2) * (0.75 + 0.5 * float(h % 5) / 4.0)
			if hh > 0.12:
				var v0 := m0 + (m1 - m0) * i / n
				var v1 := m0 + (m1 - m0) * (i + 1) / n
				_ub(pt, ax, uf - d - 0.25, uf - d, v0, v1, 0.0, hh, ST.ROCKS[h % 5].lightened(0.06))


## A far-side wall u0..u1: sprayed (shotcrete) up to ul, meshed and bolted for a stretch beyond it, bare blasted rock after.
static func _wall(pt: Dictionary, ax: String, v: float, u0: float, u1: float, ul: float, seed: int) -> void:
	var us := clampf(ul, u0, u1)
	var um := clampf(ul + 1.0, u0, u1)
	if us > u0:
		_side(pt, ax, v, u0, us, 0.0, 3.8, seed, ST.SHOT, 0.04)
		_side(pt, ax, v, us - 0.25 if us - 0.25 > u0 else u0, us, 0.0, 3.8, seed + 7, ST.SHOT_WET, 0.05)   # the wet, freshly sprayed edge
	if um > us:
		_side(pt, ax, v, us, um, 0.0, 3.8, seed + 1, ST.FRESH, 0.1)
		_mesh_u(pt, ax, v, us, um)
	if u1 > um:
		_side(pt, ax, v, um, u1, 0.0, 3.8, seed + 2, ST.FRESH, 0.12)
	# the finished lining carries a drain strip, a cable tray and the temporary lamps
	if us > u0:
		_cable_u(pt, ax, v, u0, us)


static func _mesh_u(pt: Dictionary, ax: String, v: float, u0: float, u1: float) -> void:
	var a := u0
	while a <= u1 + 0.001:
		_lnu(pt, ax, a, v + 0.12, 0.0, 3.8)
		a += 0.125
	var z := 0.0
	while z <= 3.8:
		if ax == "w":
			ln(pt, Vector3(-u0, v + 0.12, z), Vector3(-u1, v + 0.12, z), ST.MESHC, Vector3(0, 1, 0))
		else:
			ln(pt, Vector3(v + 0.12, -u0, z), Vector3(v + 0.12, -u1, z), ST.MESHC, Vector3(1, 0, 0))
		z += 0.5
	var b := u0 + 0.3
	while b < u1:
		for zb in [1.0, 2.4]:
			if ax == "w":
				bx(pt, -b - 0.02, -b + 0.02, v + 0.12, v + 0.17, zb, zb + 0.2, ST.STEEL_L)
			else:
				bx(pt, v + 0.12, v + 0.17, -b - 0.02, -b + 0.02, zb, zb + 0.2, ST.STEEL_L)
		b += 0.5


static func _lnu(pt: Dictionary, ax: String, u: float, v: float, z0: float, z1: float) -> void:
	if ax == "w":
		ln(pt, Vector3(-u, v, z0), Vector3(-u, v, z1), ST.MESHC, Vector3(0, 1, 0))
	else:
		ln(pt, Vector3(v, -u, z0), Vector3(v, -u, z1), ST.MESHC, Vector3(1, 0, 0))


static func _cable_u(pt: Dictionary, ax: String, v: float, u0: float, u1: float) -> void:
	var a := Vector3(-u0, v + 0.1, 3.0) if ax == "w" else Vector3(v + 0.1, -u0, 3.0)
	var b := Vector3(-u1, v + 0.1, 3.0) if ax == "w" else Vector3(v + 0.1, -u1, 3.0)
	ln(pt, a, b, Color8(24, 24, 22), Vector3(0, 1, 0) if ax == "w" else Vector3(1, 0, 0))
	ln(pt, a + Vector3(0, 0, 0.12), b + Vector3(0, 0, 0.12), Color8(180, 60, 40), Vector3(0, 1, 0) if ax == "w" else Vector3(1, 0, 0))
	ST.lamp_string(pt, a + Vector3(0, 0, 0.6), b + Vector3(0, 0, 0.6), 1.1)


## A steel set across a drive at u: two posts and a crown beam, red oxide.
static func _sset(pt: Dictionary, ax: String, u: float, v0: float, v1: float) -> void:
	for vv in [v0 + 0.1, v1 - 0.1]:
		if ax == "w":
			bx(pt, -u - 0.03, -u + 0.03, vv - 0.03, vv + 0.03, 0.0, 3.4, ST.OXIDE)
		else:
			bx(pt, vv - 0.03, vv + 0.03, -u - 0.03, -u + 0.03, 0.0, 3.4, ST.OXIDE)
	if ax == "w":
		bx(pt, -u - 0.03, -u + 0.03, v0 + 0.05, v1 - 0.05, 3.3, 3.55, ST.OXIDE)
	else:
		bx(pt, v0 + 0.05, v1 - 0.05, -u - 0.03, -u + 0.03, 3.3, 3.55, ST.OXIDE)


# ------------------------------------------------------------------ the cuts (rooms view)
static func _cut_base(pt: Dictionary, c: Array) -> void:
	bx(pt, c[0], c[1], c[2], c[3], -0.03, -0.01, ROCKF)


static func _north_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	_cut_base(pt, NCUT)
	if not is_dig():
		_fit_north(S, pt)
		return
	ST.rock_wall(pt, "y", NCUT[2] + 0.45, NCUT[0], NCUT[1], 0.0, WHM, 31, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "x", NCUT[0] + 0.45, NCUT[2], NCUT[3], 0.0, WHM, 32, ST.ROCKS, 0.1)
	if is_dig():
		for key in ["dust", "assay"]:
			_heading(pt, key, PROG[STG][key][0], PROG[STG][key][1], 40 if key == "dust" else 50)
			_sets(pt, key)
		_north_work(S)


static func _west_stage(S: Array, _t: Dictionary) -> void:
	var pt := M.part(S, 1)
	_cut_base(pt, WCUT)
	if not is_dig():
		_fit_west(S, pt)
		return
	ST.rock_wall(pt, "x", WCUT[0] + 0.45, WCUT[2], WCUT[3], 0.0, WHM, 33, ST.ROCKS, 0.1)
	ST.rock_wall(pt, "y", WCUT[2] + 0.45, WCUT[0], WCUT[1], 0.0, WHM, 34, ST.ROCKS, 0.1)
	if is_dig():
		for key in ["spares", "control"]:
			_heading(pt, key, PROG[STG][key][0], PROG[STG][key][1], 60 if key == "spares" else 70)
			_sets(pt, key)
		_west_work(S)


static func _sets(pt: Dictionary, key: String) -> void:
	var h: Dictionary = HEADS[key]
	var p: Array = PROG[STG][key]
	var uf := 1.0 + float(p[0]) * (float(h.u1) - 1.0)
	var um := 1.0 + float(p[1]) * (uf - 1.0) + 1.0
	for u in [1.4, 1.9, 2.4, 2.9]:
		if u < minf(uf, um):
			_sset(pt, h.ax, u, h.g[0], h.g[1])


# ------------------------------------------------------------------ the working crews in the rooms (dig)
static func _west_work(S: Array) -> void:
	var pt := M.part(S, 1)
	if STG == "dig1":
		# control: face at u 6.1, the next round's pattern is drilled by the jumbo, the loader clears the muck at the foot
		var uf := 1.0 + float(PROG[STG]["control"][0]) * 6.0
		var ph := fposmod(PH * 2.0, 1.0)
		ST.jumbo(S, -(uf - 1.65), 9.65, PI, 0.15, ph)
		ST.crew(S, ST.HIVIS, -uf + 0.6, 10.35, 2, ph < 0.5)          # the drill crew's offsider checks the collar of the hole
		ST.crew(S, ST.HAT, -uf + 1.2, 8.95, 6, ph > 0.4)            # and the second miner marks the next round
		# spares: the shotcrete manipulator sprays the wall, a lance hand tops up the corner beside it
		ST.shotcrete_rig(S, -4.2, 3.1, PI, sin(TAU * PH * 2.0), true)
		_spray(pt, "spares", -4.2)
		ST.sprayer(S, -6.4, 2.0, -6.4, 1.35, 1.9, Vector2(-3.5, 3.1), true)
		ST.arc(pt, -3.0, 1.2, 0.5, false)
	else:
		ST.shotcrete_rig(S, -5.2, 9.5, PI, sin(TAU * PH * 2.0), true)
		_spray(pt, "control", -5.2)
		ST.sprayer(S, -3.9, 8.7, -3.9, 7.95, 1.9, Vector2(-4.4, 9.5), true)
		ST.crate_b(pt, -6.6, 8.0, 0.3, 0.4, 0.5, 1)
		ST.cone_b(pt, -3.2, 8.2)
		ST.cone_b(pt, -1.6, 9.2)

static func _spray(pt: Dictionary, key: String, rx: float) -> void:
	# the shotcrete stream hits the far wall: a wet patch of dark spray and rebound falling
	var sw := sin(TAU * PH * 2.0)
	var h: Dictionary = HEADS[key]
	var y0: float = h.v[0]
	for k in 5:
		var q := ST.hs(int(PH * 24.0), k, 5)
		bx(pt, rx - 1.6 - 0.4 * float(q % 4) / 4.0, rx - 1.55, y0 + 0.4 + 0.15 * k, y0 + 0.43 + 0.15 * k, 0.05 + 0.5 * float(q % 5) / 5.0, 0.12 + 0.5 * float(q % 5) / 5.0, ST.SHOT[0], Vector3.ZERO, {"edge": false})
	glow(pt, Vector3(rx - 1.6, y0 + 0.5 + 0.3 * sw, 2.2), 2.0, Color(0.7, 0.7, 0.68, 0.22))


static func _crew_w(S: Array, key: String) -> void:
	var h: Dictionary = HEADS[key]
	var v1: float = h.v[1]
	var w1 := int(PH * 24.0) % 6
	ST_fig(S, ST.HAT, -3.6 if key == "spares" else -3.8, v1 - 0.45, 6, "act_0" if w1 < 3 else "idle")   # nozzle operator on the remote / spotter
	ST_fig(S, ST.HIVIS, -3.3, v1 - 1.5, 0, "idle")


static func ST_fig(S: Array, kit: Dictionary, x: float, y: float, k: int, fr: String, z := 0.0) -> void:
	fig(S, kit, x, y, k, fr, z)


static func _north_work(S: Array) -> void:
	var pt := M.part(S, 1)
	# dust plant: dug to size, mesh crew bolting the far wall, steel sets standing, the LHD clears the last muck (hall side)
	var ua := 1.0 + float(PROG[STG]["assay"][0]) * 5.0
	ST.drill_marks(pt, "y", -ua, 14.0, 16.5, 0.0, 3.6)
	ST.muck_pile(pt, 15.2, -ua + 0.9, 0.9, 0.8, 1.6, 5, 30)
	ST.jumbo(S, 15.45, -ua + 1.65, -PI / 2.0, 0.15, fposmod(PH * 2.0, 1.0), 0.0)
	ST.muck_pile(pt, 10.6, -5.0, 1.0, 0.9, 1.3, 8, 18)
	for k in 3:
		ST.cone_b(pt, 9.4 + k * 0.5, -3.2)
	ST_fig(S, ST.HAT, 9.6, -5.2, 2, "act_0" if int(PH * 24.0) % 6 < 3 else "idle")     # mesh crew bolting
	ST_fig(S, ST.FITTER, 12.0, -4.4, 4, "idle")


## The loader's whole job: load at the muck pile, tram out, tip into the bin in the hall, come back (hall + rooms views).
static func _lhd_cycle(S: Array) -> void:
	var dig1 := STG == "dig1"
	var pt := M.part(S, 1)
	# route: dig1 west gate 8-9 along y 8.5; dig2 north gate 10-11 along x 10.5
	var pile := 1.0 + float(PROG["dig1"]["control"][0]) * 6.0 - 1.45 if dig1 else 6.2
	var tipu := -3.2 if dig1 else 3.6                  # tipping point in the hall (negative = x tiles, else y tiles)
	var u_face := pile
	var u: float
	var yaw_in: float
	var lift: float
	var loaded: bool
	# phases: load .00-.10, reverse .10-.28, turn .28-.36, tram to the hall .36-.58, tip .58-.70, lower .70-.74, reverse .74-.90, turn + back .90-1.0
	var tipx := 0.9 if dig1 else 3.4                   # hall distance (tiles from the wall) at the bin
	var keys: Array = [[0.0, u_face - 0.2], [0.10, u_face], [0.28, 3.4], [0.36, 3.4], [0.58, -tipx], [0.74, -tipx], [0.90, 3.4], [1.0, u_face - 0.2]]
	u = float(ST_trk(keys))
	var outward := PH < 0.30 or PH > 0.74                # heading in/out of the face: bucket points to the face
	yaw_in = 0.0
	lift = 0.0
	loaded = false
	if PH < 0.10:
		lift = ST_ss(0.04, 0.10, PH) * 0.5
		loaded = PH > 0.06
	elif PH < 0.58:
		lift = 0.5 * (1.0 - ST_ss(0.28, 0.40, PH))
		loaded = true
	elif PH < 0.74:
		lift = ST_ss(0.58, 0.64, PH) * 1.0 - ST_ss(0.66, 0.72, PH)
		loaded = PH < 0.66
	var turn_a := ST_ss(0.28, 0.36, PH) - ST_ss(0.90, 0.98, PH)   # 0 = bucket to the face, 1 = bucket to the hall
	var ang := lerpf(0.0, PI, turn_a)
	var pos := Vector2.ZERO
	var yaw := 0.0
	if dig1:
		pos = Vector2(-u, 8.5)
		yaw = PI - ang                                   # PI = bucket west (face); 0 = bucket east (hall)
	else:
		pos = Vector2(10.5, -u)
		yaw = -PI / 2.0 + ang
	ST.lhd(S, pos.x, pos.y, yaw, lift, loaded)


static func ST_trk(keys: Array) -> Variant:
	return trk(keys)


static func ST_ss(a: float, b: float, u: float) -> float:
	return ss(a, b, u)




# ------------------------------------------------------------------ the hall
static func _peek(S: Array, t: Dictionary, key: String) -> void:
	var pt := M.part(S, 1)
	if is_dig():
		var p: Array = PROG[STG][key]
		var h: Dictionary = HEADS[key]
		var uq := minf(1.0, float(p[0]) * 6.0 / 2.0)   # how much of the corridor is driven
		if float(p[0]) <= 0.0:
			_end(pt, h.ax, 1.0, h.g[0], h.g[1], 0.0, 3.6, 21, ST.FRESH, 0.05)
			ST.drill_marks(pt, "x" if h.ax == "w" else "y", -1.0 if true else 0.0, h.g[0], h.g[1], 0.0, 3.4)
		else:
			_heading(pt, key, float(p[0]), float(p[1]), 80)
			_sets(pt, key)
	else:
		var fin := {"dust": STG == "fit2", "assay": false, "spares": STG == "fit2", "control": true}
		if fin[key]:
			match key:
				"dust": _peek_dust(S, t)
				"spares": _peek_spares(S, t)
				"control": _peek_control(S, t)
		else:
			var pt2 := M.part(S, 1)
			bx(pt2, -3.0, 15.0, -3.0, 3.0, -0.03, -0.02, Color8(104, 108, 104))
			ST.crate_b(pt2, 10.2 if key == "dust" else 14.2, -2.6, 0.5, 0.5, 0.6, 1)
			ST.crate_b(pt2, 10.2 if key == "dust" else 14.2, -2.0, 0.4, 0.4, 0.5, 2)


static func _stage_hall(S: Array) -> void:
	if is_dig():
		_hall_dig(S)
	else:
		_hall_fit(S)
	wall_services(S, [[10, 11], [14, 15]], [[2, 3], [8, 9]], false)
	if VIEW == "rooms" and is_dig():
		_lhd_cycle(S)


static func _hall_dig(S: Array) -> void:
	var pt := M.part(S, 1)
	# survey: the finished floor's footprints sprayed on the slab, with stakes at the corners
	for r in [HOP, CRUSH, METAL, STORE, STAGE, BALER, CAGE, BUNK]:
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[0], r[3], r[1], r[3]], [r[0], r[2], r[0], r[3]]]:
			ln(pt, Vector3(e[0], e[1], 0.015), Vector3(e[2], e[3], 0.015), Color8(232, 110, 40), Vector3(0, 0, 1))
		for c in [[r[0], r[2]], [r[1], r[3]]]:
			bx(pt, c[0] - 0.012, c[0] + 0.012, c[1] - 0.012, c[1] + 0.012, 0.0, 0.5, Color8(240, 230, 200))
			bx(pt, c[0], c[0] + 0.07, c[1] - 0.01, c[1] + 0.01, 0.35, 0.5, ST.CONE)
	_hall_dig_more(S)


static func _closeups() -> Array:
	return []


static func _strip() -> Array:
	return []


## Steel muck bin on legs: the loader tips into it; `lv` 0..1 how full.
static func _bin(pt: Dictionary, x0: float, x1: float, y0: float, y1: float, lv: float) -> void:
	ST.muck_skip(pt, x0, x1, y0, y1, lv)


static func _forklift(S: Array, x: float, y: float, yaw: float, fz: float, load: bool, beams := false) -> void:
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	L.bx(pt, T2, -1.4, 0.6, -0.55, 0.55, 0.3, 1.0, L.rp(Color8(222, 150, 40)), Vector3(0.15, 0.15, 0.0))
	L.bx(pt, T2, -1.4, -0.8, -0.5, 0.5, 1.0, 1.4, L.rp(Color8(60, 64, 68)))                                   # counterweight
	ST.rops(pt, T2, -0.8, 0.3, -0.5, 0.5, 1.0, 2.1, Color8(222, 150, 40))                                      # overhead guard with the driver
	L.bx(pt, T2, 0.6, 0.75, -0.45, 0.45, 0.0, 2.6, L.rp(ST.STEEL_D))                                           # mast
	L.bx(pt, T2, 0.62, 0.7, -0.4, 0.4, fz, fz + 0.5, L.rp(Color8(90, 96, 100)))                                # carriage
	L.bx(pt, T2, 0.75, 2.0, -0.4, -0.3, fz, fz + 0.06, L.rp(ST.STEEL_L))
	L.bx(pt, T2, 0.75, 2.0, 0.3, 0.4, fz, fz + 0.06, L.rp(ST.STEEL_L))
	if load and not beams:
		L.bx(pt, T2, 0.8, 1.95, -0.5, 0.5, fz + 0.06, fz + 1.0, L.rp(ST.CRATE_C[1]))
	if beams:   # a bundle of 2.7 m rack beams strapped on the forks, the tail trailing past the carriage
		for k in 4:
			L.bx(pt, T2, 0.8, 3.7, -0.32 + (k % 2) * 0.35, -0.12 + (k % 2) * 0.35, fz + 0.06 + (k / 2) * 0.16, fz + 0.2 + (k / 2) * 0.16, L.rp(Color8(230, 120, 40)))
		L.bx(pt, T2, 1.4, 1.46, -0.4, 0.4, fz + 0.06, fz + 0.4, L.rp(Color8(226, 190, 60)))
	for sy in [-0.55, 0.55]:
		L.wheel(S, T2, -0.8, sy, 0.3, 0.2)
		L.wheel(S, T2, 0.2, sy, 0.3, 0.2)




## The hall while the small store works and the back rooms are dug: survey, small store, muck route, laydown.
static func _hall_dig_more(S: Array) -> void:
	var pt := M.part(S, 1)
	var dig1 := STG == "dig1"
	# the small module keeps working: two loaded racks and its forklift (aisle x 4-8, y 10-13)
	ST.rack_part(pt, 4.1, 7.7, 12.3, 13.1, 4.5, 3, 3, 4)
	ST.rack_part(pt, 4.1, 7.7, 10.4, 11.2, 4.5, 3, 2, 9)
	var fk: float = ST_trk([[0.0, 0.0], [0.4, 1.0], [0.5, 1.0], [0.9, 0.0], [1.0, 0.0]])
	var fx := lerpf(8.2, 4.6, fk)
	_forklift(S, fx, 11.8, PI if PH < 0.5 else 0.0, 0.2 + 1.4 * ST_ss(0.4, 0.5, PH) * (1.0 - ST_ss(0.9, 1.0, PH)), PH > 0.1 and PH < 0.55)
	# ---- the muck route: gate -> tipping bin -> skip handler -> main lift, on its own lane clear of the aisle and the stairs
	if dig1:
		ST.tyre_marks(pt, [Vector2(-0.4, 8.5), Vector2(1.3, 8.5)])
		_bin(pt, 1.8, 2.65, 8.05, 8.95, clampf(ST_ss(0.58, 0.7, PH) + 0.3, 0.0, 1.0))
		_handler(S, [Vector2(3.15, 8.0), Vector2(3.15, 6.6), Vector2(3.0, 6.2)])
		ST.tyre_marks(pt, [Vector2(3.15, 8.0), Vector2(3.15, 6.6), Vector2(3.0, 6.2)], 0.1)
		ST.muck_skip(pt, 1.85, 2.75, 5.45, 6.3, 0.9)                      # the full skip waiting clear of the lift platform
		ST.barrier_rail(pt, Vector2(0.5, 9.5), Vector2(2.9, 9.5))         # keeps the route off the stairs
		ST.barrier_rail(pt, Vector2(3.55, 6.0), Vector2(3.55, 8.4))       # and off the store's aisle
		ST.compressor(pt, 1.15, 6.85)
		ST.gate_works(pt, 0.4, 8.5, "w", Vector2(1.6, 6.95))
	else:
		ST.tyre_marks(pt, [Vector2(10.5, -0.4), Vector2(10.5, 4.3)])
		_bin(pt, 10.05, 10.95, 4.3, 5.15, clampf(ST_ss(0.58, 0.7, PH) + 0.3, 0.0, 1.0))
		_handler(S, [Vector2(9.4, 5.0), Vector2(9.4, 5.9), Vector2(3.7, 5.9), Vector2(3.2, 6.0)])
		ST.tyre_marks(pt, [Vector2(9.4, 5.0), Vector2(9.4, 5.9), Vector2(3.7, 5.9), Vector2(3.2, 6.0)], 0.1)
		ST.muck_skip(pt, 1.85, 2.75, 5.45, 6.3, 0.9)
		ST.barrier_rail(pt, Vector2(11.5, 0.9), Vector2(11.5, 4.6))
		ST.barrier_rail(pt, Vector2(9.3, 0.9), Vector2(9.3, 4.2))
		ST.compressor(pt, 12.6, 1.6)
		ST.gate_works(pt, 10.5, 0.4, "n", Vector2(13.2, 1.6))
		ST.gate_works(pt, 14.5, 0.4, "n", Vector2(13.2, 1.6))
	# laydown by the gates: steel sets, mesh sheets, shotcrete bags, bolts, duct rolls
	for k in 4:
		bx(pt, 6.3, 7.5, 9.6 + k * 0.1, 9.68 + k * 0.1, 0.1 + k * 0.17, 0.2 + k * 0.17, ST.OXIDE)
	bx(pt, 6.3, 7.5, 9.5, 9.55, 0.0, 0.1, ST.STEEL_D)
	for k in 5:
		bx(pt, 6.0, 7.4, 10.4, 11.0, 0.05 + k * 0.05, 0.1 + k * 0.05, ST.MESHC)
	ST.cabin(pt, 17.2, 19.4, 11.0, 11.7)
	# fans and ducts at the working gates
	var gx := [[8.5, 0.5]] if dig1 else [[10.5, 0.5], [14.5, 0.5]]
	for g in gx:
		if not dig1:
			ST.duct_fan(pt, g[0] + 0.55, g[1] + 1.0, 0.5, 10.0)
			ST.duct(pt, Vector3(g[0] - 0.3, 1.6, 2.8), Vector3(g[0] - 0.3, 0.3, 2.8), 0.3)
	if dig1:
		ST.duct_fan(pt, 0.9, 7.7, 0.5, 10.0)
		ST.duct(pt, Vector3(1.2, 8.3, 2.8), Vector3(0.25, 8.3, 2.8), 0.3)
	ST_fig(S, ST.HIVIS, 2.0 if dig1 else 9.9, 9.25 if dig1 else 3.2, 4, "act_0")      # banksman at the tipping point
	if dig1:
		ST_fig(S, ST.HAT, 1.5, 6.1, 0, "idle")
	else:
		ST_fig(S, ST.HAT, 12.0, 2.6, 0, "idle")
	if dig1:
		for k in 6:
			bx(pt, 1.0 + k * 0.5, 1.12 + k * 0.5, 8.1 + 0.15 * (k % 3), 8.22 + 0.15 * (k % 3), 0.0, 0.1, ST.ROCKS[k % 5], Vector3.ZERO, {"edge": false})


## A skip handler (forklift on the lane) shuttling a full skip along `route` and back empty.
static func _handler(S: Array, route: Array) -> void:
	var r2: Array = route.duplicate()
	r2.reverse()
	var full: Array = route + r2.slice(1)
	var q := along(full, fposmod(PH * 1.0, 1.0))
	var pt := M.part(S, 1)
	var p: Vector2 = q.p
	var loaded: bool = PH < 0.5
	_forklift(S, p.x, p.y, float(q.yaw), 0.35, false)
	var fwd := Vector2.from_angle(float(q.yaw))
	var lp := p + fwd * 0.4
	if loaded:
		ST.muck_skip(pt, lp.x - 0.22, lp.x + 0.22, lp.y - 0.22, lp.y + 0.22, 0.5)
	else:
		bx(pt, lp.x - 0.22, lp.x + 0.22, lp.y - 0.22, lp.y + 0.22, 0.35, 0.95, Color8(92, 90, 82))

# ================================================================== FIT-OUT
static func _fin_hall(S: Array, names: Array) -> void:
	# finished equipment: the approved functions, at rest (the shutdown state at PH_STOP)
	var ph0 := PH
	PH = PH_STOP
	STATE = "shutdown"
	for n in names:
		match n:
			"bunkers": bunkers(S)
			"cage": cage(S)
			"baler": baler(S)
			"store": store(S)
			"weigh": weigh(S)
			"staging": staging(S)
			"hopper": hopper(S)
	PH = ph0





static func _hall_fit(S: Array) -> void:
	var pt := M.part(S, 1)
	var fit2 := STG == "fit2"
	_fin_hall(S, ["bunkers", "cage", "weigh"] if not fit2 else ["bunkers", "cage", "weigh", "baler", "store", "staging", "hopper"])
	if not fit2:
		_fit1_racking(S, pt)
		_fit1_line(S, pt)
	else:
		_fit2_line(S, pt)
	_fit_common(S, pt, fit2)


## Racking going up: frames in a front (full height, then half, then base plates only), beams on the first bays.
static func _rack_erect(pt: Dictionary, x0: float, x1: float, nfull: int, nhalf: int, beam_bays: int, beam_lv: int) -> void:
	var y0: float = RACK_Y[0]
	var step := 0.675
	var nf := int(floor((RACK_Y[1] - y0) / step)) + 1
	var blue := Color8(60, 100, 170)
	for i in nf:
		var y := y0 + i * step
		var hh := 10.0 if i < nfull else (4.0 if i < nfull + nhalf else 0.0)
		for xx in [x0, x1]:
			bx(pt, xx - 0.025, xx + 0.025, y - 0.02, y + 0.02, 0.0, 0.04 if hh == 0.0 else hh, Color8(160, 156, 148) if hh == 0.0 else blue)   # post on its base plate
			bx(pt, xx - 0.05, xx + 0.05, y - 0.05, y + 0.05, 0.0, 0.03, STEEL_D)
		if hh > 0.0:
			var z := 0.4
			while z < hh:
				bx(pt, x0, x1, y - 0.01, y + 0.01, z, z + 0.04, blue, Vector3.ZERO, {"edge": false})
				if int(z / 1.2) % 2 == 0:
					ln(pt, Vector3(x0, y, z), Vector3(x1, y, minf(z + 1.2, hh)), blue, Vector3(0, 1, 0))
				else:
					ln(pt, Vector3(x1, y, z), Vector3(x0, y, minf(z + 1.2, hh)), blue, Vector3(0, 1, 0))
				z += 1.2
	for i in nf - 1:
		var ya := y0 + i * step
		var yb := ya + step
		if i < beam_bays and i + 1 < nfull + nhalf:
			for l in beam_lv:
				for xx in [x0, x1]:
					bx(pt, xx - 0.03, xx + 0.03, ya, yb, 0.4 + l * 1.5, 0.54 + l * 1.5, Color8(230, 120, 40))


static func _fit1_racking(S: Array, pt: Dictionary) -> void:
	for ax in AISLES:   # stacker-crane rails laid in the slab, grouted
		bx(pt, ax - 0.4, ax - 0.36, RACK_Y[0], RACK_Y[1], 0.0, 0.08, ST.STEEL_L)
		bx(pt, ax + 0.36, ax + 0.4, RACK_Y[0], RACK_Y[1], 0.0, 0.08, ST.STEEL_L)
	_rack_erect(pt, RACKS[0][0], RACKS[0][1], 8, 0, 5, 3)
	_rack_erect(pt, RACKS[1][0], RACKS[1][1], 5, 2, 2, 2)
	_rack_erect(pt, RACKS[2][0], RACKS[2][1], 3, 2, 0, 0)
	# the scissor lift in the first aisle with a fitter on the platform bolting beams to the front frame
	var up := 0.5 - 0.5 * cos(TAU * PH)
	var ph := 0.45 + 5.0 * up
	bx(pt, 4.6, 5.2, 9.55, 10.25, 0.0, 0.35, Color8(222, 190, 60))
	for k in 3:   # scissor arms
		var z0 := 0.35 + k * ph / 3.0
		ln(pt, Vector3(4.62, 9.6, z0), Vector3(4.62, 10.2, z0 + ph / 3.0), ST.STEEL_D)
		ln(pt, Vector3(4.62, 10.2, z0), Vector3(4.62, 9.6, z0 + ph / 3.0), ST.STEEL_D)
		ln(pt, Vector3(5.18, 9.6, z0), Vector3(5.18, 10.2, z0 + ph / 3.0), ST.STEEL_D)
		ln(pt, Vector3(5.18, 10.2, z0), Vector3(5.18, 9.6, z0 + ph / 3.0), ST.STEEL_D)
	bx(pt, 4.55, 5.25, 9.5, 10.3, 0.35 + ph, 0.43 + ph, Color8(222, 190, 60))
	for e in [[4.55, 9.5, 5.25, 9.5], [5.25, 9.5, 5.25, 10.3], [4.55, 10.3, 5.25, 10.3]]:
		ln(pt, Vector3(e[0], e[1], 0.43 + ph + 1.0), Vector3(e[2], e[3], 0.43 + ph + 1.0), Color8(222, 190, 60))
		ln(pt, Vector3(e[0], e[1], 0.43 + ph + 0.5), Vector3(e[2], e[3], 0.43 + ph + 0.5), Color8(222, 190, 60))
	ST_fig(S, ST.FITTER, 4.9, 9.9, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle", 0.43 + ph)
	# forklift with a bundle of beams comes up the second aisle, goes back empty
	var q := along([Vector2(6.8, 13.6), Vector2(6.8, 9.2), Vector2(6.8, 13.6)], fposmod(PH, 1.0))
	var pp: Vector2 = q.p
	_forklift(S, pp.x, pp.y, float(q.yaw), 0.3, PH < 0.5, PH < 0.5)
	# deliveries by the racking: bundles of uprights and beams on dunnage, bracing bundles, bolt boxes, two crane masts strapped on skids
	for k in 3:
		for j in 3:
			bx(pt, 8.2 + k * 0.12, 8.3 + k * 0.12, 9.3, 11.6, 0.2 + j * 0.12, 0.3 + j * 0.12, Color8(60, 100, 170))
	for k in 3:
		bx(pt, 8.1, 9.0, 9.4 + k * 1.0, 9.5 + k * 1.0, 0.0, 0.2, ST.TIMBER.darkened(0.2))
	for k in 4:
		bx(pt, 8.9, 9.8, 10.0 + k * 0.13, 10.1 + k * 0.13, 0.2, 0.36, Color8(230, 120, 40))
	bx(pt, 8.4, 10.5, 12.95, 13.25, 0.25, 0.7, Color8(176, 60, 48))
	bx(pt, 8.4, 10.5, 13.3, 13.6, 0.25, 0.7, Color8(176, 60, 48))
	for sx in [8.8, 9.6, 10.3]:
		bx(pt, sx - 0.02, sx + 0.02, 12.93, 13.62, 0.25, 0.72, Color8(226, 190, 60), Vector3.ZERO, {"edge": false})
	ST.crate_b(pt, 7.9, 12.0, 0.35, 0.3, 0.4, 2)
	ST_fig(S, ST.HIVIS, 8.0, 11.4, 4, "act_0" if int(PH * 16.0) % 8 < 4 else "idle")     # storeman checking the delivery against the sheet
	ST_fig(S, ST.FITTER, 3.3, 10.4, 2, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")   # fitter on the anchor bolts of the third frame row


static func _fit1_line(S: Array, pt: Dictionary) -> void:
	# hopper: the foundation and bare frame, grizzly bars stacked beside it, plate for the lining
	bx(pt, 5.75, 8.25, 1.0, 3.5, 0.0, 0.25, Color8(118, 114, 106))
	for p in [[6.3, 1.3], [8.0, 1.3], [6.3, 3.0], [8.0, 3.0]]:
		bx(pt, p[0], p[0] + 0.07, p[1], p[1] + 0.07, 0.25, 2.6, ST.OXIDE)
	for e in [[6.3, 1.3, 8.0, 1.3], [8.0, 1.3, 8.0, 3.0], [6.3, 3.0, 8.0, 3.0], [6.3, 1.3, 6.3, 3.0]]:
		ln(pt, Vector3(e[0], e[1], 2.6), Vector3(e[2], e[3], 2.6), ST.OXIDE)
		ln(pt, Vector3(e[0], e[1], 1.3), Vector3(e[2], e[3], 1.3), ST.OXIDE)
	for k in 5:
		bx(pt, 5.9, 6.2, 3.55 + 0.0, 3.85, 0.1 + k * 0.1, 0.18 + k * 0.1, Color8(120, 124, 126))
	ST.welder(S, 7.5, 3.4, 7.95, 3.0, 1.5, 2)
	# the crushing line, each machine on its finished spot (screen, jaw, cone, sizing screen) under sheets on skids
	ST.sheeted(pt, [9.12, 10.0, 1.9, 2.7, 0.0, 1.1], [9.2, 9.92, 1.98, 2.62, 1.1, 1.7], [9.12, 10.0, 1.9, 2.7, 0.0, 0.0])
	ST.sheeted(pt, [10.15, 10.9, 1.8, 2.8, 0.0, 1.45], [10.25, 10.82, 1.9, 2.7, 1.45, 2.2], [10.15, 10.9, 1.62, 1.8, 0.5, 1.8])   # jaw crusher: flywheel bulge on its -y side as finished
	# cone crusher: a fitted sheet over the cone and its head, on a skid
	bx(pt, 11.2, 12.7, 1.55, 3.05, 0.0, 0.18, ST.STEEL_D)
	cz(pt, 11.95, LINE_Y, 0.18, 1.9, 2.25, ST.TARPC, 16)
	cz(pt, 11.95, LINE_Y, 1.9, 2.6, 1.3, ST.TARPC.lightened(0.1), 12, 0.7)
	for z in [0.6, 1.3]:
		cz(pt, 11.95, LINE_Y, z, z + 0.08, 2.3, Color8(226, 190, 60), 16)
	ln(pt, Vector3(11.5, 1.8, 0.18), Vector3(11.8, 2.1, 2.5), Color8(70, 72, 76))
	ln(pt, Vector3(12.4, 2.8, 0.18), Vector3(12.1, 2.5, 2.5), Color8(70, 72, 76))
	ST.sheeted(pt, [12.5, 13.3, 1.6, 3.0, 0.0, 1.2], [12.56, 13.22, 1.7, 2.9, 1.2, 1.7], [12.5, 13.3, 1.6, 1.6, 0.0, 0.0])
	ST_fig(S, ST.FITTER, 9.0, 3.2, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")        # rigger tightening the strap
	ST_fig(S, ST.HIVIS, 11.0, 3.4, 2, "idle")
	# metal recovery: scaffold round the magnet and separator bay, two workers on the decks
	ST.scaffold2(pt, 14.2, 16.4, 1.3, 3.1, 4.0, 0.7)
	bx(pt, 14.5, 16.2, 1.5, 2.9, 0.0, 1.8, Color8(70, 76, 84))
	ST.arc(pt, 15.3, 2.5, 4.4, true, 3)
	ST_fig(S, ST.FITTER, 15.0, 2.2, 4, "act_0", 2.3)
	ST_fig(S, ST.HAT, 15.9, 2.6, 2, "idle", 2.3)
	ST_fig(S, ST.HIVIS, 14.1, 3.8, 0, "idle")
	# wrapped baler and the stretch wrapper still in their crates, delivery paperwork on the pallet
	ST.sheeted(pt, [14.8, 16.95, 7.1, 9.9, 0.0, 1.4], [15.2, 16.6, 7.3, 9.7, 1.4, 2.3], [14.8, 16.95, 7.1, 7.1, 0.0, 0.0])
	ST.wrapped_crate(pt, 11.0, 12.4, 7.3, 8.5, 1.9, 1)
	ST.wrapped_crate(pt, 12.6, 13.6, 7.4, 8.4, 1.4, 2)
	ST.wrapped_crate(pt, 11.2, 12.2, 8.8, 9.6, 1.0, 3)
	ST_fig(S, ST.HIVIS, 13.1, 9.3, 2, "act_0" if int(PH * 16.0) % 8 < 4 else "idle")
	# cable drums and a pallet of cable tray, ready for the overhead runs
	ST.cable_drum(pt, 9.6, 5.4, 0.8, Color8(30, 30, 28))
	ST.cable_drum(pt, 10.4, 5.5, 0.8, Color8(24, 40, 88))
	ST.cable_drum(pt, 11.2, 5.4, 0.6, Color8(176, 60, 40))
	for k in 4:
		bx(pt, 12.0, 13.8, 5.2 + k * 0.1, 5.28 + k * 0.1, 0.1 + k * 0.1, 0.18 + k * 0.1, ST.GALV)
	ST_fig(S, ST.HAT, 10.0, 6.1, 0, "act_0" if int(PH * 16.0) % 8 < 4 else "idle")


static func _fit2_line(S: Array, pt: Dictionary) -> void:
	var hook: float = trk([[0.0, 6.0], [0.35, 2.6], [0.6, 2.6], [0.85, 6.0], [1.0, 6.0]])
	# hopper is finished (approved); the line: apron feeder frame, scalping screen frame, jaw, belt frame, cone, sizing screen, belts
	ST.conveyor_frame(pt, 8.1, 9.05, LINE_Y, 0.9)
	ST.conveyor_frame(pt, 10.9, 11.4, LINE_Y, 0.9)
	ST.conveyor_frame(pt, 13.25, 14.0, LINE_Y, 0.9)
	# scalping screen: legs, the deck frame on its springs, deck panels half laid
	for lx in [9.15, 9.95]:
		bx(pt, lx - 0.04, lx + 0.04, 1.95, 2.65, 0.0, 1.0, ST.STEEL_D)
	bx(pt, 9.1, 10.0, 1.9, 1.96, 1.0, 1.5, Color8(90, 120, 90))
	bx(pt, 9.1, 10.0, 2.64, 2.7, 1.0, 1.5, Color8(90, 120, 90))
	bx(pt, 9.1, 9.5, 1.9, 2.7, 1.0, 1.06, Color8(90, 120, 90))
	# jaw crusher: foundation frame, the fixed-jaw casing up, the swing-jaw assembly flying in on the hook
	bx(pt, 10.15, 10.9, 1.8, 2.8, 0.0, 0.8, Color8(60, 64, 66))
	bx(pt, 10.15, 10.9, 1.8, 1.9, 0.8, 2.2, Color8(60, 64, 66))
	bx(pt, 10.15, 10.9, 2.7, 2.8, 0.8, 2.2, Color8(60, 64, 66))
	bx(pt, 10.15, 10.25, 1.9, 2.7, 0.8, 2.2, Color8(60, 64, 66))
	for z in [1.6, 2.2]:
		ln(pt, Vector3(10.9, 1.8, z), Vector3(10.9, 2.8, z), ST.STEEL_L)
	ST.disc_y(pt, 10.52, 1.69, 1.3, 0.9, 0.08, Color8(40, 40, 40))   # flywheel bolted on at the -y side as finished
	bx(pt, 10.3, 10.75, 2.05, 2.55, hook, hook + 1.3, Color8(78, 84, 92))   # swing-jaw assembly on the hook
	ST.gantry(pt, 10.1, 0.9, 3.9, 6.4, 2.3, hook + 1.5)
	# cone crusher: lower shell set, the head and hopper cone on dunnage with straps beside it
	cz(pt, 11.95, LINE_Y, 0.0, 1.8, 2.2, Color8(70, 110, 140), 16)
	bx(pt, 11.3, 12.6, 3.05, 3.5, 0.0, 0.12, ST.TIMBER.darkened(0.2))
	cz(pt, 11.95, 3.3, 0.12, 0.8, 1.2, Color8(60, 64, 66), 12, 0.6)
	cz(pt, 11.95, 3.3, 0.5, 0.58, 1.24, Color8(226, 190, 60), 12)
	# sizing screen: stringers and legs, one deck set, two deck frames empty
	for lx in [12.62, 13.17]:
		bx(pt, lx - 0.04, lx + 0.04, 1.65, 2.95, 0.0, 1.2, ST.STEEL_D)
	bx(pt, 12.56, 13.22, 1.6, 3.0, 1.2, 1.28, Color8(90, 120, 90))
	for dk in [1, 2]:
		for e in [[12.56, 1.6, 13.22, 1.6], [12.56, 3.0, 13.22, 3.0], [12.56, 1.6, 12.56, 3.0], [13.22, 1.6, 13.22, 3.0]]:
			ln(pt, Vector3(e[0], e[1], 1.2 + dk * 0.25), Vector3(e[2], e[3], 1.2 + dk * 0.25), Color8(90, 120, 90))
	# metal recovery: overband magnet hanging under its frame on a chain hoist, eddy-current drum on skids, picking cabin frame
	ST.conveyor_frame(pt, 14.1, 15.6, LINE_Y, 0.9)
	ST.conveyor_frame(pt, 16.2, 19.55, LINE_Y, 0.9)
	for px in [14.35, 15.25]:
		for py in [1.8, 2.8]:
			bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, 0.0, 2.8, ST.OXIDE)
	bx(pt, 14.33, 15.27, 1.78, 1.82, 2.7, 2.85, ST.OXIDE)
	bx(pt, 14.33, 15.27, 2.78, 2.82, 2.7, 2.85, ST.OXIDE)
	var mz := 1.7 + 0.6 * (1.0 - ST_ss(0.3, 0.7, PH))
	bx(pt, 14.4, 15.2, 1.85, 2.75, mz, mz + 0.5, Color8(60, 100, 170))
	ln(pt, Vector3(14.8, 2.3, 2.7), Vector3(14.8, 2.3, mz + 0.5), ST.STEEL_L)
	bx(pt, 15.6, 16.2, 1.95, 2.65, 0.0, 0.5, ST.STEEL_D)
	bx(pt, 15.6, 16.2, 1.95, 2.65, 0.5, 1.15, Color8(200, 160, 40))
	bx(pt, 15.62, 16.18, 1.93, 1.96, 0.55, 1.1, ST.STEEL_L)       # open inspection cover leaning on the housing
	for px in [16.6, 18.6]:
		for py in [1.7, 2.9]:
			bx(pt, px - 0.02, px + 0.02, py - 0.02, py + 0.02, 0.0, 3.0, ST.STEEL_L)
	for e in [[16.6, 1.7, 18.6, 1.7], [18.6, 1.7, 18.6, 2.9], [16.6, 2.9, 18.6, 2.9], [16.6, 1.7, 16.6, 2.9]]:
		ln(pt, Vector3(e[0], e[1], 3.0), Vector3(e[2], e[3], 3.0), ST.STEEL_L)
	pg(pt, [Vector3(16.7, 3.2, 0.4), Vector3(17.3, 3.2, 0.4), Vector3(17.3, 3.2, 2.6), Vector3(16.7, 3.2, 2.6)], Color(0.6, 0.8, 0.9, 0.45), Vector3(0, 1, 0))   # glazing panels stacked on an A-frame
	bx(pt, 18.75, 19.1, 3.0, 3.35, 0.0, 0.9, Color8(200, 160, 40))
	bx(pt, 19.55, 19.95, 1.9, 2.7, 0.0, 1.2, Color8(120, 124, 126))   # transfer tower: lower lift only
	for p in [[19.55, 1.9], [19.93, 1.9], [19.55, 2.68], [19.93, 2.68]]:
		bx(pt, p[0], p[0] + 0.02, p[1], p[1] + 0.02, 1.2, 2.2, ST.OXIDE)
	# overhead conveyor trusses over the aisle, the rails laid, no belts
	for c in [18.5, 15.75]:
		for sx in [c - 0.12, c + 0.12]:
			bx(pt, sx - 0.02, sx + 0.02, 3.2, 7.6, 4.8, 5.0, Color8(90, 96, 100))
		for k in 6:
			bx(pt, c - 0.14, c + 0.14, 3.4 + k * 0.7, 3.46 + k * 0.7, 0.0, 4.8, Color8(70, 76, 84))
	# crews: rigger on the jaw with the tag line, two on the cone dunnage, fitters on the magnet frame, welder on the cabin frame
	ST_fig(S, ST.FITTER, 9.1, 3.3, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")          # rigger guiding the load with a tag line
	ln(pt, Vector3(9.1, 3.3, 1.2), Vector3(10.5, 2.3, hook + 0.2), Color8(226, 190, 60))
	ST_fig(S, ST.HIVIS, 11.4, 3.7, 2, "act_0")
	ST_fig(S, ST.FITTER, 12.4, 3.7, 6, "idle")
	ST_fig(S, ST.FITTER, 14.8, 3.3, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	ST.welder(S, 17.6, 3.5, 17.0, 2.9, 3.0, 7)
	ST_fig(S, ST.HAT, 19.0, 4.0, 0, "idle")


static func _fit_common(S: Array, pt: Dictionary, fit2: bool) -> void:
	for k in 3:
		ST.cone_b(pt, 9.0 + k * 1.3, 6.1)
	ST.barrier_rail(pt, Vector2(8.6, 4.5), Vector2(14.0, 4.5))     # the works area is fenced from the aisle
	if fit2:
		ST_fig(S, ST.HIVIS, 3.2, 6.6, 4, "act_0" if int(PH * 16.0) % 8 < 4 else "idle")


static func _fit_corr(pt: Dictionary, ax: String) -> void:
	if ax == "n":
		for c in [[10.0, 11.0], [14.0, 15.0]]:
			bx(pt, c[0], c[1], -3.0, -1.0, -0.02, 0.0, Color8(150, 156, 160))
	else:
		for c in [[2.0, 3.0], [8.0, 9.0]]:
			bx(pt, -3.0, -1.0, c[0], c[1], -0.02, 0.0, Color8(150, 156, 160))


static func _fit_north(S: Array, pt: Dictionary) -> void:
	_fit_corr(pt, "n")
	var ph0 := PH
	PH = 0.07
	STATE = "shutdown"
	if STG == "fit2":
		_dust_plant(S, pt)
	else:
		_dust_part(S, pt)
	PH = ph0
	_assay_part(S, pt)


static func _fit_west(S: Array, pt: Dictionary) -> void:
	_fit_corr(pt, "w")
	var ph0 := PH
	PH = 0.07
	STATE = "shutdown"
	if STG == "fit2":
		_spares(S, pt)
	else:
		_spares_part(S, pt)
	_control(S, pt)
	PH = ph0


static func _room_shell(pt: Dictionary, r: Array, ax: String, d0: float, d1: float, col: Color) -> void:
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, col)
	room_walls(pt, r, ax, d0, d1)


static func _dust_part(S: Array, pt: Dictionary) -> void:
	_room_shell(pt, DUST, "s", 10.0, 11.0, Color8(104, 106, 100))
	# baghouse: legs and a skirt standing; the body is lifted onto them by the chain hoist
	for lg in [[9.35, -5.65], [10.45, -5.65], [9.35, -4.55], [10.45, -4.55]]:
		rod(pt, Vector3(lg[0], lg[1], 0.0), Vector3(lg[0], lg[1], 1.4), 0.06, ST.OXIDE)
	var lift = trk([[0.0, 0.2], [0.45, 1.4], [0.8, 1.4], [1.0, 0.2]])
	bx(pt, 9.3, 10.5, -5.7, -4.5, float(lift), float(lift) + 3.2, Color8(170, 176, 180))
	ST.gantry(pt, 9.9, -6.0, -4.2, 6.0, -5.1, float(lift) + 3.4)
	ST.cone_b(pt, 11.2, -4.0)
	ST_fig(S, ST.FITTER, 10.9, -4.6, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	ST_fig(S, ST.HIVIS, 9.0, -4.0, 0, "idle")
	# the fan on skids under a sheet, ducting laid out on the floor
	bx(pt, 11.0, 11.9, -5.8, -5.0, 0.0, 0.2, ST.STEEL_D)
	ST.tarp(pt, 11.05, 11.85, -5.75, -5.05, 0.2, 1.6)
	for k in 3:
		cz(pt, 11.6 + k * 0.35, -3.4, 0.0, 0.3, 0.35, Color8(222, 150, 40), 10)


static func _assay_part(S: Array, pt: Dictionary) -> void:
	var done := STG == "fit2"
	_room_shell(pt, ASSAY, "s", 14.0, 15.0, Color8(176, 186, 196))
	bx(pt, 14.2, 15.4, -5.85, -5.5, 0.0, 0.9, Color8(214, 216, 208))        # bench frames in
	if done:
		bx(pt, 15.5, 16.35, -5.9, -5.4, 0.0, 0.9, Color8(214, 216, 208))
		bx(pt, 15.6, 16.1, -5.85, -5.45, 0.9, 1.4, Color8(90, 100, 120))
		bx(pt, 15.9, 16.35, -4.6, -3.9, 0.0, 1.8, Color8(200, 204, 206))
		ST_fig(S, ST.FITTER, 15.0, -4.5, 6, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	else:
		ST.crate_b(pt, 15.5, -5.5, 0.7, 0.5, 0.9, 1)
		ST.tarp(pt, 15.8, 16.3, -4.6, -3.9, 0.0, 1.8)
		ST.crate_b(pt, 14.2, -4.4, 0.5, 0.4, 0.6, 2)
		ST_fig(S, ST.HIVIS, 14.9, -4.2, 6, "idle")
	ST.cone_b(pt, 14.3, -3.3)


static func _spares_part(S: Array, pt: Dictionary) -> void:
	_room_shell(pt, SPARES, "e", 2.0, 3.0, Color8(110, 104, 92))
	for rx in [-6.4, -5.55, -4.7]:   # belt rolls delivered, still strapped
		cz(pt, rx, 1.55, 0.0, 1.2, 1.4, Color8(40, 40, 40), 14)
	for k in 5:   # idler rack uprights, no shelves yet
		bx(pt, -6.9, -6.86, 2.2 + k * 0.4, 2.24 + k * 0.4, 0.0, 2.2, Color8(60, 100, 170))
	ST.tarp(pt, -4.7, -3.5, 3.15, 3.75, 0.0, 1.0)
	ST_fig(S, ST.FITTER, -5.0, 2.7, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	ST.arc(pt, -6.8, 3.2, 1.0, true, 5)
