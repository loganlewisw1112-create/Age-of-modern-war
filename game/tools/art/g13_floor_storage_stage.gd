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
const HOP_GRZ := 0.3    # B-159: top of the grizzly bars over the lift's muck bin (m)
const TIP_FZ := 2.3    # B-159/B-164: fork height over the grizzly while the skip tips forward (m)
const HD_STOP := 0.2   # B-164: the handler stops 0.2 tile short of the hopper point, so the tipped skip pours onto the bars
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
	s.frames = nf()
	s.key = 6
	s.paint = _paint_st()
	s.hall = _stage_hall
	s.tubes = _tubes()
	s.sub = _sub()
	s.closeups = _closeups()
	s.strip = _strip()
	return s


## Pose log: printed with --poslog and kept in VLOG for the stage audit (RUN/tmp/s2-art3e/audit.gd).
static var VLOG: Array = []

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
		if is_dig():   # the loader straddles the wall plane: drawn whole in its cut, clipped at the wall in the hall (finding 1)
			t[3 if STG == "dig1" else 2]["cross"] = _cross_lhd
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


## A shotcrete end face at u = uf: the soft skin on small lumps (0.17-tile cells, depth jitter 0.12) with darker patches,
## so a short shoulder reads as spray over rock, not as a cast box (Auckland shotcrete photo).
static func _shot_end(pt: Dictionary, ax: String, uf: float, v0: float, v1: float, z0: float, z1: float, seed: int) -> void:
	ST.rock_wall(pt, "x" if ax == "w" else "y", -uf, v0, v1, z0, z1, seed + 5, ST.SHOT, 0.14, 1.0, 0.16, 0.75, 0.17, 0.12)


static func _lat(h: Dictionary, u: float) -> Array:
	return h.g if u < 3.0 else h.v


## One drive (corridor then room) at progress q: floor, rock walls and face, the solid rock still to dig, and the lining.
## The near-side berms stand beyond the drive's edge (their solid never reaches into the drive).
static func _heading(pt: Dictionary, key: String, q: float, lined: float, seed: int) -> void:
	var h: Dictionary = HEADS[key]
	var ax: String = h.ax
	var u1: float = h.u1
	var g: Array = h.g
	var v: Array = h.v
	var uf := 1.0 + q * (u1 - 1.0)
	var ul := 1.0 + lined * (uf - 1.0)
	_ub(pt, ax, 1.0, minf(uf, 3.0), g[0], g[1], -0.03, 0.03, MUCKF)
	if uf > 3.0:
		_ub(pt, ax, 3.0, uf, v[0], v[1], -0.03, 0.03, MUCKF)
	for sec in [[maxf(uf, 1.0), minf(3.0, u1), g], [maxf(uf, 3.0), u1, v]]:
		if sec[1] > sec[0] + 0.01:
			_ub(pt, ax, sec[0], sec[1], sec[2][0], sec[2][1], 0.0, 2.6, ST.ROCKS[2])
			_mass(pt, ax, sec[0], sec[1], sec[2][0], sec[2][1], seed)
			_side(pt, ax, sec[2][1], sec[0], sec[1], 0.0, 3.3, seed + 3, ST.ROCKS, 0.14)
	if q > 0.0:
		var ue := minf(uf, 3.0)
		_wall(pt, ax, g[0], 1.0, ue, ul, seed)
		_side(pt, ax, g[1] + 0.62, 1.0, ue, 0.0, 0.6, seed + 9, ST.ROCKS, 0.1)
		if uf > 3.0:
			_wall(pt, ax, v[0], 3.0, uf, ul, seed + 1)
			_side(pt, ax, v[1] + 0.62, 3.0, uf, 0.0, 0.6, seed + 11, ST.ROCKS, 0.1)
			for st in [[v[0], g[0]], [g[1], v[1]]]:
				if absf(float(st[1]) - float(st[0])) > 0.01:
					if ul >= 3.0:   # the sprayed shoulder: a lumpy skin over the rock, darker patches (s2-art3l)
						_shot_end(pt, ax, 3.0, minf(st[0], st[1]), maxf(st[0], st[1]), 0.0, 3.8, seed + 2)
					else:
						_end(pt, ax, 3.0, minf(st[0], st[1]), maxf(st[0], st[1]), 0.0, 3.8, seed + 2, ST.FRESH, 0.05)
		var f0: float = (g[0] if uf <= 3.0 else v[0])
		var f1: float = (g[1] if uf <= 3.0 else v[1])
		if q < 1.0:
			_end(pt, ax, uf, f0, f1, 0.0, 3.6, seed + 4, ST.FRESH, 0.2)
			_face_detail(pt, ax, uf, f0, f1, q, seed)

## Unexcavated rock as one broken mass: a faceted height field about 3.3 m over the solid block (no stacked slabs).
static func _mass(pt: Dictionary, ax: String, u0: float, u1: float, v0: float, v1: float, seed: int) -> void:
	if ax == "w":
		ST.rough_top(pt, -u1, -u0, v0, v1, 2.6, 3.3, 0.5, seed, ST.ROCKS)
	else:
		ST.rough_top(pt, v0, v1, -u1, -u0, 2.6, 3.3, 0.5, seed, ST.ROCKS)

## The blasted face: dark drilled holes with steel left in (bootlegs), and the muck heap at its foot on the loader's lane.
static func _face_detail(pt: Dictionary, ax: String, uf: float, f0: float, f1: float, q: float, seed: int) -> void:
	var a := f0 + 0.14
	var row := 0
	while a < f1 - 0.1:
		var z := 0.5 + (0.32 if row % 2 == 1 else 0.0)
		while z < 3.2:
			var h := ST.hs(row, int(z * 10.0), seed)
			if h % 3 != 0:
				_ub(pt, ax, uf - 0.03, uf + 0.02, a - 0.02, a + 0.02, z, z + 0.1, Color8(20, 18, 16))
			z += 0.65
		a += 0.16
		row += 1
	var vm := clampf(f0 + 1.0, f0 + 0.7, f1 - 0.7)   # the heap is mucked from the lane centre (8.5 / 10.5)
	if ax == "w":
		ST.mound(pt, -uf, vm, 1.35, 0.75, 1.7, seed + 21, 0.0, 40)
	else:
		ST.mound(pt, vm, -uf, 0.75, 1.35, 1.7, seed + 21, 0.0, 40)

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
		_lnu(pt, ax, a, v + 0.02, 0.0, 3.8)
		a += 0.125
	var z := 0.0
	while z <= 3.8:
		if ax == "w":
			ln(pt, Vector3(-u0, v + 0.02, z), Vector3(-u1, v + 0.02, z), ST.MESHC, Vector3(0, 1, 0))
		else:
			ln(pt, Vector3(v + 0.02, -u0, z), Vector3(v + 0.02, -u1, z), ST.MESHC, Vector3(1, 0, 0))
		z += 0.5
	var b := u0 + 0.3
	while b < u1:
		for zb in [1.0, 2.4]:
			if ax == "w":
				bx(pt, -b - 0.02, -b + 0.02, v + 0.0, v + 0.04, zb, zb + 0.2, ST.STEEL_L)   # bolt plate on the mesh
			else:
				bx(pt, v + 0.0, v + 0.04, -b - 0.02, -b + 0.02, zb, zb + 0.2, ST.STEEL_L)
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
		# control: face at u 6.5; the jumbo stands on the north side of the room drilling the next round, the loader mucks the lane
		var uf := 1.0 + float(PROG[STG]["control"][0]) * 6.0
		var ph := fposmod(PH * 2.0, 1.0)
		ST.jumbo(S, -(uf - 1.65), 10.1, PI, 0.15, ph)
		_vlog("jumbo", -(uf - 1.65), 10.1, PI, {"type": "jumbo"})
		ST.crew(S, ST.HIVIS, -uf + 0.45, 9.65, 2, ph < 0.5)
		_toe_rocks(pt, Vector2(-(uf - 0.3), 8.5), Vector2(1.0, 0.0))
		rec_fig(S, ST.HAT, -uf + 0.75, 9.25, 6, "act_0")            # the scaler bars loose rock down off the face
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
	var ua := 1.0 + float(PROG[STG]["assay"][0]) * 5.0
	ST.drill_marks(pt, "y", -ua, 14.0, 16.5, 0.0, 3.6)
	ST.jumbo(S, 15.45, -ua + 1.65, -PI / 2.0, 0.15, fposmod(PH * 2.0, 1.0), 0.0)
	_vlog("jumbo", 15.45, -ua + 1.65, -PI / 2.0, {"type": "jumbo"})
	if STG == "dig2":   # the dust room is dug: its last muck at the far wall, the loader's toe, the crew
		ST.muck_pile(pt, 10.6, -5.55, 1.0, 0.7, 1.3, 8, 18)
		_toe_rocks(pt, Vector2(10.5, -5.5), Vector2(0.0, 1.0))
		for k in 3:
			ST.cone_b(pt, 11.9 + k * 0.25, -3.3)
		rec_fig(S, ST.HAT, 9.55, -5.35, 2, "act_0")
		rec_fig(S, ST.FITTER, 12.1, -4.4, 4, "idle")

static func _lhd_cycle(S: Array) -> void:
	var st := _lhd_state()
	var h: Vector2 = st.h
	var bz := 0.12 + 2.6 * float(st.lift)
	var pz := bz + 0.45
	var a := 0.6 * float(st.dump)
	ST.lhd(S, h.x, h.y, st.yr, st.yf, st.lift, st.dump, ST.ORANGE_M, _bucket_rocks())
	_vlog("lhd", h.x, h.y, st.yf, {"type": "lhd", "yr": st.yr, "yf": st.yf, "bz0": pz - (1.52 * sin(a) + 0.33 * cos(a)), "bz1": pz + 0.65})

static func ST_trk(keys: Array) -> Variant:
	return trk(keys)

static func ST_ss(a: float, b: float, u: float) -> float:
	return ss(a, b, u)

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

static func _hall_dig(S: Array) -> void:
	var pt := M.part(S, 1)
	# survey: the finished floor's footprints sprayed on the slab, with stakes at the corners (none left standing in a lane)
	for r in [HOP, CRUSH, METAL, STORE, STAGE, BALER, CAGE, BUNK]:
		for e in [[r[0], r[2], r[1], r[2]], [r[1], r[2], r[1], r[3]], [r[0], r[3], r[1], r[3]], [r[0], r[2], r[0], r[3]]]:
			ln(pt, Vector3(e[0], e[1], 0.015), Vector3(e[2], e[3], 0.015), Color8(232, 110, 40), Vector3(0, 0, 1))
		for c in [[r[0], r[2]], [r[1], r[3]]]:
			if _in_lane(Vector2(c[0], c[1])):
				continue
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


## Forklift (store truck, skip handler, beam truck): counterweight, guard with driver, mast, carriage and forks. Logged with
## what it carries for the audit; not recorded as a prop.
static func _forklift(S: Array, x: float, y: float, yaw: float, fz: float, load: bool, beams := false, tag := "", carries := "") -> void:
	var rec := REC_ON
	REC_ON = false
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
		for bxm in [2.4, 3.3]:   # the two timber bearers strapped under the bundle, beyond the fork tips
			L.bx(pt, T2, bxm, bxm + 0.12, -0.45, 0.45, fz + 0.06 - 0.3, fz + 0.06, L.rp(ST.TIMBER.darkened(0.2)))
	for sy in [-0.55, 0.55]:
		L.wheel(S, T2, -0.8, sy, 0.3, 0.2)
		L.wheel(S, T2, 0.2, sy, 0.3, 0.2)
	REC_ON = rec
	if tag != "":
		_vlog(tag, x, y, yaw, {"type": "forklift", "fz": fz, "carries": "beams" if beams else ("crate" if load else carries)})

## A crate on three timber bearers (a pallet) at the forklift's fork position, its underside at b: on the forks b = fz + 0.06;
## set down on the floor b = 0.11 (the bearers' height). The forks pass between the bearers.
static func _fork_crate(S: Array, x: float, y: float, yaw: float, b: float) -> void:
	var rec := REC_ON
	REC_ON = false
	var pt := M.part(S, 1)
	var T2 := M.sub(_T, w(Vector3(x, y, 0.0)), yaw)
	for by in [[-0.5, -0.42], [-0.2, 0.2], [0.42, 0.5]]:
		L.bx(pt, T2, 0.8, 1.95, by[0], by[1], b - 0.11, b, L.rp(ST.TIMBER.darkened(0.2)))
	L.bx(pt, T2, 0.8, 1.95, -0.5, 0.5, b, b + 0.94, L.rp(ST.CRATE_C[1]))
	REC_ON = rec

static func _hall_dig_more(S: Array) -> void:
	var pt := M.part(S, 1)
	var dig1 := STG == "dig1"
	# the small module keeps working: two loaded racks and its forklift (aisle x 4-8, y 10-13); it faces west and reverses back
	ST.rack_part(pt, 4.1, 7.7, 12.3, 13.1, 4.5, 3, 3, 4)
	ST.rack_part(pt, 4.1, 7.7, 10.4, 11.2, 4.5, 3, 2, 9)
	var fk: float = ST_trk([[0.0, 0.0], [0.4, 1.0], [0.5, 1.0], [0.9, 0.0], [1.0, 0.0]])
	var fx := lerpf(8.2, 4.6, fk)
	_forklift(S, fx, 11.8, PI, 0.2 + 1.4 * ST_ss(0.4, 0.5, PH) * (1.0 - ST_ss(0.9, 1.0, PH)), PH > 0.1 and PH < 0.55, false, "store_forklift")
	# ---- the muck route: the loader tips into the skip, the handler carries that skip full to the lift hopper and back empty
	var r := _lhd_route()
	var tm: Array = []
	for q in r.p1:
		if (q as Vector2).x > 0.2 and (q as Vector2).y > 0.2:
			tm.append(q)
	if tm.size() > 1:
		ST.tyre_marks(pt, tm)
	if dig1:
		ST.barrier_rail(pt, Vector2(0.3, 11.3), Vector2(3.0, 11.3))
		ST.compressor(pt, 1.15, 6.55)
		ST.gate_works(pt, 0.4, 8.5, "w", Vector2(1.6, 6.7))
		ST.duct_fan(pt, 0.9, 7.35, 0.5, 10.0)
		# the vent duct rises from the fan's mouth, then is hung 3.6 m up along the gate's north jamb (y 7.98), beside the
		# loader lane (8.14-8.86), never over it (as dig2: no duct end hangs free, s2-art3l)
		ST.duct(pt, Vector3(1.02, 7.35, 1.5), Vector3(1.02, 7.35, 3.6), 0.3)
		ST.duct(pt, Vector3(1.02, 7.35, 3.6), Vector3(1.02, 7.98, 3.6), 0.3)
		ST.duct(pt, Vector3(1.02, 7.98, 3.6), Vector3(-0.3, 7.98, 3.6), 0.3)
		rec_fig(S, ST.HIVIS, 0.95, 10.35, 1, "act_0")      # banksman inside the turning circle, in sight of the tip
		rec_fig(S, ST.HAT, 1.5, 5.6, 0, "idle")
	else:
		ST.compressor(pt, 12.6, 1.6)
		ST.gate_works(pt, 10.5, 0.4, "n", Vector2(13.2, 1.6))
		ST.gate_works(pt, 14.5, 0.4, "n", Vector2(13.2, 1.6))
		for g in [[10.5, 0.5], [14.5, 0.5]]:
			# fan and duct on the WEST jamb (x g-0.48): from the camera, anything hung 3.6 m up east of the lane (x 10.26-11.96)
			# projects across the loader's cab, so the duct rises from the fan's mouth and runs in along the west jamb (s2-art3h)
			# (the riser stands 1.1 tiles west of the lane so the loader's cab never passes over it on screen either)
			ST.duct_fan(pt, g[0] - 1.2, g[1] + 0.1, 0.5, 10.0)
			ST.duct(pt, Vector3(g[0] - 1.08, g[1] + 0.1, 1.5), Vector3(g[0] - 1.08, g[1] + 0.1, 3.6), 0.3)
			ST.duct(pt, Vector3(g[0] - 1.08, g[1] + 0.1, 3.6), Vector3(g[0] - 0.48, g[1] + 0.1, 3.6), 0.3)
			ST.duct(pt, Vector3(g[0] - 0.48, g[1] + 0.1, 3.6), Vector3(g[0] - 0.48, -0.3, 3.6), 0.3)
		rec_fig(S, ST.HIVIS, 8.6, 3.7, 0, "act_0")         # banksman south of the handler lane, in sight of the tip
		# the handler's banksman 1.4 tiles south of its lane (y 2.55, pick 11.5 / park 12.0), clear of it while it lifts (B-148)
		rec_fig(S, ST.HAT, 12.3, 3.95, 0, "idle")
	_handler(S, [])
	ST.tyre_marks(pt, _handler_path(), 0.1)
	for k in 4:
		bx(pt, 6.3, 7.5, 9.6 + k * 0.1, 9.68 + k * 0.1, 0.1 + k * 0.17, 0.2 + k * 0.17, ST.OXIDE)
	bx(pt, 6.3, 7.5, 9.5, 9.55, 0.0, 0.1, ST.STEEL_D)
	for k in 5:
		bx(pt, 6.0, 7.4, 10.4, 11.0, 0.05 + k * 0.05, 0.1 + k * 0.05, ST.MESHC)
	ST.cabin(pt, 17.2, 19.4, 11.0, 11.7)
	if dig1:
		for k in 6:   # spill on the floor at the gate, run over by the tyres
			bx(pt, 0.9 + k * 0.1, 1.0 + k * 0.1, 8.1 + 0.15 * (k % 3), 8.22 + 0.15 * (k % 3), 0.0, 0.1, ST.ROCKS[k % 5], Vector3.ZERO, {"edge": false})

static func _handler(S: Array, _route: Array) -> void:
	var st := _hd_state()
	var t: float = st.t
	var k: Array = st.k
	var p: Vector2 = st.p
	var yaw: float = st.yaw
	var fz: float = st.fz
	var pt := M.part(S, 1)
	_forklift(S, p.x, p.y, yaw, fz, false, false, "handler", "skip" if st.carry else "")
	var hc := _hopper_pos()
	# B-159: the hopper is wider than the skip on the three sides away from the handler, so its grizzly shows past the
	# skip; the muck in its mouth rises as the rocks land and drains to the lift over the next 40 frames
	var back: Vector2 = (_handler_path()[0] - hc).normalized()
	var vx := absf(back.y) > 0.5
	var ah := fposmod(t - k[7] - 2.0, float(nf()))
	_hopper(pt, hc.x, hc.y, back, ah / 6.0 if ah < 6.0 else maxf(0.0, 1.0 - (ah - 6.0) / 40.0))
	# B-159: four oversize rocks bounce off the landing zone and roll out across the bars on the camera side (+v), past
	# the skip's edge, over three frames each, then drop through the wide gap at the bars' end
	for r4 in 4:
		var ar := ah - (0.6 + 1.1 * float(r4))
		if ar >= 0.0 and ar < 3.0:
			var rv := 0.18 + 0.075 * ar
			var ru := -0.33 + 0.06 * float(r4) + 0.03 * ar
			var rs := 0.05 + 0.01 * float(r4 % 2)
			var rec4 := REC_ON
			REC_ON = false
			_uvb(pt, hc.x, hc.y, vx, ru - rs, ru + rs, rv - rs, rv + rs, HOP_GRZ, HOP_GRZ + 0.2 + 0.04 * float(r4 % 2), ST.ROCKS[(r4 + 1) % 5].lightened(0.1), false)
			REC_ON = rec4
	var sk := _skip_pos()
	# B-164: the tip is a forward-tipping skip. Over the grizzly the body rotates nose-down about its front hinge, 82 deg
	# over frames 124-127, the load slides out over the flared front lip in a tumbling stream (126-2) and the heap in the
	# skip shrinks, the body rights itself over 129.5-132.5 (f1.5-f4.5, B-211), and the forks come down as the handler backs off
	# from f8. a = frames since the handler stopped at the bars (k[7]); the carry out (k[5]-k[7]) stays full (B-149).
	var tt := t + float(nf()) if t < k[0] else t
	var a: float = tt - float(k[7])
	var th := 0.0
	var full := 0
	if bool(st.carry):
		if t >= k[5] or t < k[0]:
			full = 14
			if tt >= k[7]:
				# B-211: the body rights itself at an even ~27 deg a frame over a 5.5-8.5 (f2 68, f3 41, f4 14, f5 0 deg), the
				# size of the tip-down steps, taking f4-f5 from the level empty hold before the forks come down at f8
				th = deg_to_rad(82.0) * (_tram(a, 0.0, 3.0, 0.5) - clampf((a - 5.5) / 3.0, 0.0, 1.0))
				full = 14 - clampi(int(round(14.0 * clampf((a - 1.8) / 3.7, 0.0, 1.0))), 0, 14)
		var fw := Vector2.from_angle(yaw)
		var c := p + fw * 0.5
		var rec := REC_ON
		REC_ON = false
		_skip3(pt, c.x, c.y, fz - 0.25, full, th, yaw)
		if tt >= k[7]:
			_pour(pt, c + fw * (0.5 / 4.0), fz + 0.05, fw, th, a)
		REC_ON = rec
	else:
		var src := REC_SRC
		REC_SRC = src + "/skip"
		var ro := REC_ONLY   # the audit records the skip's walls, pockets and load as before (same 2.4 m footprint)
		REC_ONLY = true
		_skip2(pt, sk.x, sk.y, 0.0, _landed(), 0.0, vx)
		REC_ONLY = ro
		if not REC_ONLY:
			var hp := _handler_path()
			var s1 := 2.4 if STG == "dig1" else 5.55
			_skip3(pt, sk.x, sk.y, 0.0, _landed(), 0.0, (_atx(hp, s1 - 0.3) - _atx(hp, s1 + 0.3)).angle())
		REC_SRC = src
		for j2 in 7:   # rocks falling from the bucket lip into the skip, one a frame
			_fall_rock(pt, sk.x, sk.y, j2, (63.0 + float(j2)) / float(nf()), 1.0 / float(nf()), 2.0, 0.6)

## B-164: the load leaving the tipped skip. pv: the hinge (tiles), pz its height (m), fw the forward direction, th the
## body's angle, a frames since the stop. The stream falls from the front lip to the grizzly bars: rocks of several sizes
## in 9 columns across the 2 m mouth, staggered so every frame shows them at different heights, drifting forward as they
## fall, over a broken curtain of fines; rocks bounce on the bars and a spill heap builds there and drains through.
static func _pour(pt: Dictionary, pv: Vector2, pz: float, fw: Vector2, th: float, a: float) -> void:
	var lt := Vector2(-fw.y, fw.x)
	var flow := clampf((a - 1.6) / 0.8, 0.0, 1.0) * clampf((6.4 - a) / 1.2, 0.0, 1.0)
	var lf := 0.7 * cos(th) + 1.3 * sin(th)           # the lip, metres ahead of the hinge
	var lz := pz - 0.7 * sin(th) + 1.3 * cos(th)      # and its height
	var zl := HOP_GRZ + 0.02
	var gy := absf(lt.y) > 0.5                          # the stream's width runs along y
	# spill heap on the bars under the stream: builds while it pours, drains through the bars by a = 9
	var hb := 0.28 * clampf((a - 2.0) / 2.0, 0.0, 1.0) * (1.0 - clampf((a - 6.0) / 3.0, 0.0, 1.0))
	var land := pv + fw * ((lf + 0.35) / 4.0)
	if hb > 0.02:
		ST.mound(pt, land.x, land.y, 0.08 if gy else 0.24, 0.24 if gy else 0.08, hb, 17, zl, 10)
	if flow <= 0.0 or lz <= zl + 0.2:
		return
	var span := 0.55 + 0.45 * flow                     # half width of the stream (m)
	# fines: a broken dusty curtain from the lip to the bars, 6 segments that shift each frame
	for s6 in 6:
		var q := ST.hs(s6 + int(round(a)), 7, 2)
		var z1 := lerpf(lz, zl, float(s6) / 6.0)
		var z0 := lerpf(lz, zl, float(s6 + 1) / 6.0) + 0.05
		var d := (lf + 0.08 + 0.25 * float(s6) / 6.0) / 4.0
		var w0 := span * (0.75 + 0.25 * float(q % 3) / 2.0) / 4.0
		var jo := (-0.06 + 0.12 * float(q % 5) / 4.0) / 4.0
		var c0 := pv + fw * d + lt * jo
		var e0 := c0 - lt * w0 - fw * 0.04
		var e1 := c0 + lt * w0 + fw * 0.04
		bx(pt, minf(e0.x, e1.x), maxf(e0.x, e1.x), minf(e0.y, e1.y), maxf(e0.y, e1.y), z0, z1, Color8(150, 134, 108).lightened(0.05 * float(q % 3)), Vector3.ZERO, {"edge": false})
	# rocks: 9 columns across the mouth, 4 in each, at staggered heights; a column runs only when the flow is high enough
	for j in 9:
		if float(ST.hs(j, 3, 9) % 10) / 10.0 > flow + 0.15:
			continue
		for i in 5:
			var q := ST.hs(j * 5 + i, 19, 5)
			var sf := fposmod(float(i) / 5.0 + 0.37 * float(j) + 0.29 * a, 1.0)
			var r := (-span + 2.0 * span * float(j) / 8.0 + (-0.08 + 0.16 * float(q % 5) / 4.0)) / 4.0
			var d := (lf + 0.12 + 0.35 * sf) / 4.0
			var z := lerpf(lz, zl + 0.05, sf)
			var sz := (0.12 + 0.06 * float(q % 4)) / 4.0     # 0.24-0.6 m across
			var c1 := pv + fw * d + lt * r
			bx(pt, c1.x - sz, c1.x + sz, c1.y - sz, c1.y + sz, z, z + 0.25 + 0.1 * float(q % 3), ST.FRESH[q % 4].lightened(0.14), Vector3.ZERO, {"edge": false})
	# rocks bouncing off the bars at the landing zone, up to 0.45 m high
	for b5 in 8:
		var q := ST.hs(b5, 23, int(round(a)))
		var r := (-span + 2.0 * span * float(q % 9) / 8.0) / 4.0
		var c2 := land + fw * ((0.1 * float(q % 3) - 0.1) / 4.0) + lt * r
		var hz := zl + 0.45 * absf(sin(1.3 * a + float(b5)))
		var sz := (0.1 + 0.04 * float(q % 3)) / 4.0
		bx(pt, c2.x - sz, c2.x + sz, c2.y - sz, c2.y + sz, hz, hz + 0.3, ST.FRESH[q % 4].lightened(0.1), Vector3.ZERO, {"edge": false})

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


## Racking going up on the FINISHED pitch: uprights every 0.6 tile (10 rows y 7.9..13.3), beam planes at 0.15 + 2.0 m per level,
## the same boxes the finished store draws. Rows are built from the far end (y 7.9): full height, then half height, then
## base plates only at the near end (the visible front).
static func _rack_erect(pt: Dictionary, rk: Array, nfull: int, nhalf: int, beam_bays: int, beam_lv: int) -> void:
	var blue := Color8(60, 100, 170)
	var y0: float = RACK_Y[0]
	for i in 10:
		var y := y0 + 0.6 * i
		var hh := 10.0 if i < nfull else (4.15 if i < nfull + nhalf else 0.0)
		for rx in rk:
			if hh > 0.0:
				bx(pt, rx - 0.02, rx + 0.02, y - 0.02, y + 0.02, 0.0, hh, blue)
			bx(pt, rx - 0.05, rx + 0.05, y - 0.05, y + 0.05, 0.0, 0.03, ST.STEEL_D)   # base plate with its anchor bolts
	for i in 9:
		if i < beam_bays and i + 1 < nfull:
			for lv in beam_lv:
				var bz := 0.15 + lv * 2.0
				bx(pt, rk[0], rk[1], y0 + 0.6 * i, y0 + 0.6 * (i + 1), bz, bz + 0.06, Color8(230, 120, 40))

static func _fit1_racking(S: Array, pt: Dictionary) -> void:
	for ax in AISLES:   # stacker-crane rails laid in the slab, grouted
		bx(pt, ax - 0.4, ax - 0.36, RACK_Y[0], RACK_Y[1], 0.0, 0.08, ST.STEEL_L)
		bx(pt, ax + 0.36, ax + 0.4, RACK_Y[0], RACK_Y[1], 0.0, 0.08, ST.STEEL_L)
	_rack_erect(pt, RACKS[0], 6, 2, 4, 3)
	_rack_erect(pt, RACKS[1], 4, 3, 2, 2)
	_rack_erect(pt, RACKS[2], 2, 3, 0, 0)
	_scissor(S, pt, 4.9, 9.4, 10.0, 0.5 - 0.5 * cos(TAU * PH))
	# beam bundle re-staged along the open cross aisle (y 7.2, in front of the racks), never inside an aisle: the forklift faces
	# west, reverses the bundle 2.6 tiles to the staging point, lowers it until its two strapped timber bearers take it on the
	# slab, drops the forks 0.1 m clear under it, backs off 0.4 tile, drives back in, lifts it again and returns
	var sb := 2.6
	var t := PH * float(nf())
	var s := 0.0
	var fz := 0.5
	if t < 4.0:
		fz = 0.3 + 0.2 * _tram(t, 0.0, 4.0, 0.5)
	elif t < 26.0:
		s = sb * _tram(t, 4.0, 26.0)
	elif t < 30.0:
		s = sb
		fz = 0.5 - 0.3 * _tram(t, 26.0, 30.0, 0.5)
	elif t < 35.0:
		s = sb + 0.4 * _tram(t, 30.0, 35.0, 0.5)
		fz = 0.2
	elif t < 40.0:
		s = sb + 0.4 * (1.0 - _tram(t, 35.0, 40.0, 0.5))
		fz = 0.2
	elif t < 44.0:
		s = sb
		fz = 0.2 + 0.3 * _tram(t, 40.0, 44.0, 0.5)
	elif t < 62.0:
		s = sb * (1.0 - _tram(t, 44.0, 62.0))
	else:
		fz = 0.5 - 0.2 * _tram(t, 62.0, 64.0, 0.5)
	var carry := not (t >= 26.0 and t < 44.0 and fz <= 0.24)   # the bearers stand on the slab once the forks are at 0.24 m
	var pp := Vector2(5.16 + s, 7.2)
	_forklift(S, pp.x, pp.y, PI, fz, false, carry, "beam_forklift")
	if not carry:
		_beam_bundle(pt, 5.16 + sb - 0.5625, 7.2, 0.3)
	# deliveries by the racking: bundles of uprights and beams on dunnage, bolt boxes, two crane masts strapped on skids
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
	ST_fig(S, ST.HIVIS, 8.0, 11.4, 4, "act_0" if int(PH * 16.0) % 8 < 4 else "idle")
	ST_fig(S, ST.FITTER, 3.3, 10.4, 2, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")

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
	# the swing jaw is lowered until its bearing housings sit on the machined seats (seat top 2.25 m: foot 1.1 m) and lifted off again,
	# at a heavy-load hoist speed: <= 0.15 m a 500 ms frame (18 m/min, the audit's crane check, A47)
	var zj: float = trk([[0.0, 3.6], [0.42, 1.1], [0.55, 1.1], [0.97, 3.6], [1.0, 3.6]])
	ST.conveyor_frame(pt, 8.1, 9.05, LINE_Y, 0.9)
	ST.conveyor_frame(pt, 10.9, 11.4, LINE_Y, 0.9)
	ST.conveyor_frame(pt, 13.25, 14.0, LINE_Y, 0.9)
	# scalping screen: legs, the deck frame on its springs, deck panels half laid
	for lx in [9.15, 9.95]:
		bx(pt, lx - 0.04, lx + 0.04, 1.95, 2.65, 0.0, 1.0, ST.STEEL_D)
	bx(pt, 9.1, 10.0, 1.9, 1.96, 1.0, 1.5, Color8(90, 120, 90))
	bx(pt, 9.1, 10.0, 2.64, 2.7, 1.0, 1.5, Color8(90, 120, 90))
	bx(pt, 9.1, 9.5, 1.9, 2.7, 1.0, 1.06, Color8(90, 120, 90))
	# jaw crusher: foundation, side frames and the fixed jaw wall up, the toggle plate waiting at the back
	bx(pt, 10.15, 10.9, 1.8, 2.8, 0.0, 0.8, Color8(60, 64, 66))
	bx(pt, 10.15, 10.9, 1.8, 1.9, 0.8, 2.2, Color8(60, 64, 66))
	bx(pt, 10.15, 10.9, 2.7, 2.8, 0.8, 2.2, Color8(60, 64, 66))
	bx(pt, 10.15, 10.25, 1.9, 2.7, 0.8, 2.2, Color8(60, 64, 66))
	bx(pt, 10.25, 10.29, 1.95, 2.65, 0.85, 2.1, Color8(70, 70, 72))                          # fixed jaw liner
	for by in [1.85, 2.75]:   # the bearing seats machined on the side frames
		bx(pt, 10.5, 10.67, by - 0.05, by + 0.05, 2.2, 2.25, Color8(150, 150, 148))
	bx(pt, 10.84, 10.9, 2.1, 2.5, 0.8, 1.3, Color8(60, 64, 66))                              # toggle block at the back
	var src := REC_SRC   # the hanging load (swing jaw, hook block) is tagged so the audit checks it against everything else (A47)
	REC_SRC = src + "/load"
	_swing_jaw(pt, zj)
	REC_SRC = src
	_vlog("crane_load", 10.585, 2.3, 0.0, {"type": "load", "boxes": [
		[10.4, 10.8, 1.93, 2.67, zj, zj + 1.3],                  # jaw stock, liner, ribs, toggle seat
		[10.48, 10.69, 1.78, 1.92, zj + 1.15, zj + 1.55],        # bearing housings
		[10.48, 10.69, 2.68, 2.82, zj + 1.15, zj + 1.55],
		[10.5, 10.67, 1.93, 2.67, zj + 1.29, zj + 1.47],         # pitman eye
		[10.55, 10.62, 1.62, 2.98, zj + 1.25, zj + 1.51],        # eccentric shaft
		[10.485, 10.685, 2.22, 2.38, zj + 2.55, zj + 2.95]]})    # hook and hook block
	# the two flywheels wait on dunnage beside the frame: they go on the shaft ends once the jaw is seated
	bx(pt, 10.2, 10.95, 3.3, 3.8, 0.0, 0.12, ST.TIMBER.darkened(0.2))
	for k in 2:
		cz(pt, 10.575, 3.55, 0.12 + k * 0.22, 0.32 + k * 0.22, 1.35, Color8(40, 40, 40), 16)
		cz(pt, 10.575, 3.55, 0.12 + k * 0.22, 0.34 + k * 0.22, 0.3, Color8(120, 120, 118), 8)
	_bridge(pt, 10.585, 2.3, zj + 2.7)
	for by in [1.85, 2.75]:   # the two slings from the hook block to the shaft ends
		ln(pt, Vector3(10.585, 2.3, zj + 2.7), Vector3(10.585, by, zj + 1.55), Color8(226, 190, 60))
		ln(pt, Vector3(10.59, 2.3, zj + 2.7), Vector3(10.59, by, zj + 1.55), Color8(226, 190, 60))
	# cone crusher: lower shell set, the head and hopper cone on dunnage with straps beside it
	cz(pt, 11.95, LINE_Y, 0.0, 1.8, 2.2, Color8(70, 110, 140), 16)
	for k in 10:   # the ring of tramp-release springs round the shell (cream coils in the cone-crusher photo)
		var ka := TAU * float(k) / 10.0
		cz(pt, 11.95 + cos(ka) * 0.6, LINE_Y + sin(ka) * 0.6, 0.35, 1.55, 0.13, Color8(226, 220, 190), 6)
	cz(pt, 11.95, LINE_Y, 1.8, 2.4, 1.6, Color8(70, 110, 140), 14, 0.9)       # upper frame, the mantle's dome under it
	bx(pt, 11.5, 12.4, LINE_Y - 0.04, LINE_Y + 0.04, 2.4, 2.5, Color8(60, 64, 66))   # spider arms across the feed opening
	bx(pt, 11.91, 11.99, LINE_Y - 0.4, LINE_Y + 0.4, 2.4, 2.5, Color8(60, 64, 66))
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
	ln(pt, Vector3(14.8, 2.3, 2.7), Vector3(14.8, 2.3, mz + 0.5), Color8(30, 30, 30))
	ln(pt, Vector3(14.81, 2.3, 2.7), Vector3(14.81, 2.3, mz + 0.5), Color8(30, 30, 30))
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
	ST_fig(S, ST.FITTER, 9.35, 3.05, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")          # rigger guiding the load with a tag line
	ln(pt, Vector3(9.35, 3.05, 1.2), Vector3(10.45, 2.3, zj + 0.4), Color8(226, 190, 60))
	ST_fig(S, ST.HIVIS, 11.4, 3.75, 2, "act_0")
	ST_fig(S, ST.FITTER, 12.4, 3.75, 6, "idle")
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
	STATE = "shutdown"
	if STG == "fit2":
		var ph0 := PH
		PH = 0.07
		_dust_plant(S, pt)
		PH = ph0
		_cable_pull(S, pt, "n", 10.5, 0.0)
		_tower(S, pt, 12.1, -3.55, 0.0)
		_room_walk(S, Vector2(9.3, -3.45), Vector2(11.3, -3.45), 0.3, ST.HIVIS, "dust")
	else:
		_room_walk(S, Vector2(9.3, -3.45), Vector2(11.3, -3.45), 0.0, ST.HIVIS, "dust")
		_dust_part(S, pt)
		_corr_walk(S, "n", 10.5, 0.0)
	_assay_part(S, pt)
	_room_walk(S, Vector2(14.2, -3.4), Vector2(16.2, -3.4), 0.5, ST.HAT, "assay")
	if STG == "fit2":
		_tower(S, pt, 16.2, -5.6, 0.5)
		_corr_walk(S, "n", 14.5, 0.35)
	else:
		_cable_pull(S, pt, "n", 14.5, 0.5)

static func _fit_west(S: Array, pt: Dictionary) -> void:
	_fit_corr(pt, "w")
	STATE = "shutdown"
	var ph0 := PH
	if STG == "fit2":
		PH = 0.07
		_spares(S, pt)
		PH = ph0
		_corr_walk(S, "w", 2.5, 0.2)
		_tower(S, pt, -3.5, 1.4, 0.25)
	else:
		_spares_part(S, pt)
		_cable_pull(S, pt, "w", 2.5, 0.25)
	PH = 0.07
	_control(S, pt)
	PH = ph0
	_corr_walk(S, "w", 8.5, 0.6 if STG == "fit1" else 0.1)
	_room_walk(S, Vector2(-3.4, 1.8), Vector2(-3.4, 3.7), 0.1, ST.HAT, "spares")          # clear of the access tower (1.25-1.55)
	_room_walk(S, Vector2(-3.65, 7.8), Vector2(-3.65, 9.9), 0.7, ST.FITTER, "control")     # beside the control cabinet (x -3.45..-3.15), short of the tower
	if STG == "fit2":
		_tower(S, pt, -3.5, 10.2, 0.6)

static func _room_shell(pt: Dictionary, r: Array, ax: String, d0: float, d1: float, col: Color) -> void:
	bx(pt, r[0], r[1], r[2], r[3], -0.01, 0.0, col)
	room_walls(pt, r, ax, d0, d1)


## The dust room while the baghouse is erected (finished geometry: four legs to 1.4 m, body 1.4-4.6 m): the body is seated
## on its legs with its hopper and rotary valve under it, inspection doors on the near face, roof walkway with handrail,
## the explosion-vent opening still blanked on its flange; a fitter on a scissor lift (JCB scissor-lift photo) bolts the
## door frames, the fan skid is inched along on toe jacks, ducting laid out.
static func _dust_part(S: Array, pt: Dictionary) -> void:
	_room_shell(pt, DUST, "s", 10.0, 11.0, Color8(104, 106, 100))
	_baghouse(pt)
	_scissor(S, pt, 9.9, -4.42, -3.82, 0.5 - 0.5 * cos(TAU * PH))
	ST.cone_b(pt, 11.2, -4.0)
	ST_fig(S, ST.FITTER, 10.9, -4.6, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	ST_fig(S, ST.HIVIS, 9.0, -4.0, 0, "idle")
	var fdx := 0.3 * (0.5 - 0.5 * cos(TAU * PH))   # the fan skid is inched along by a fitter on toe jacks and back
	bx(pt, 11.0 - fdx, 11.9 - fdx, -5.8, -5.0, 0.0, 0.2, ST.STEEL_D)
	ST.tarp(pt, 11.05 - fdx, 11.85 - fdx, -5.75, -5.05, 0.2, 1.6)
	ST_fig(S, ST.FITTER, 12.05 - fdx, -5.4, 6, "act_0" if int(PH * 16.0) % 4 < 2 else "idle")
	for k in 3:
		cz(pt, 11.65 + k * 0.3, -3.25, 0.0, 0.3, 0.35, Color8(222, 150, 40), 10)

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

static func _vlog(n: String, x: float, y: float, yaw: float, extra := {}) -> void:
	var e := {"n": n, "x": x, "y": y, "yaw": yaw}
	e.merge(extra)
	VLOG.append(e)
	if OS.get_cmdline_user_args().has("--poslog"):
		print("VPOS %s %s %d %.4f %.4f %.4f" % [STG + "_" + VIEW, n, int(round(PH * float(nf()))), x, y, yaw])

## Polyline with every corner cut by a quadratic arc of radius r (tiles): vehicles then turn over about a tile of travel.
static func _rpath(pts: Array, r: float) -> Array:
	var out: Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var ra := minf(r, minf(a.distance_to(b), b.distance_to(c)) * 0.5)
		var p0 := b + (a - b).normalized() * ra
		var p2 := b + (c - b).normalized() * ra
		for k in 9:
			var t := float(k) / 8.0
			out.append(p0.lerp(b, t).lerp(b.lerp(p2, t), t))
	out.append(pts[pts.size() - 1])
	return out

static func _plen(path: Array) -> float:
	var t := 0.0
	for i in path.size() - 1:
		t += (path[i] as Vector2).distance_to(path[i + 1])
	return t

## Pose at distance s (tiles) along the path. The machine always FACES THE START (forks toward the first point): it drives
## forward when s falls and reverses when s grows, so its heading only changes with the path's bends and never snaps.
static func _pose(path: Array, s: float) -> Dictionary:
	var run := 0.0
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var sl := a.distance_to(b)
		if s <= run + sl or i == path.size() - 2:
			var f := clampf((s - run) / maxf(sl, 0.000001), 0.0, 1.0)
			var w := 3.0 if STG == "dig1" else 2.0
			var pa: Vector2 = _at(path, maxf(s - w, 0.0))
			var pb: Vector2 = _at(path, minf(s + w, _plen(path)))
			return {"p": a.lerp(b, f), "yaw": (pa - pb).angle()}
		run += sl
	return {"p": path[0], "yaw": 0.0}


static func _at(path: Array, s: float) -> Vector2:
	var run := 0.0
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var sl := a.distance_to(b)
		if s <= run + sl or i == path.size() - 2:
			return a.lerp(b, clampf((s - run) / maxf(sl, 0.000001), 0.0, 1.0))
		run += sl
	return path[0]

## Muck skip 0.6 tile square with a bottom hatch: runners, four plates, lugs, `nr` rocks inside (one per count), hatch open 0..1.
## u/v box about (cx, cy): u along the handler's forks, v across them. vx: v runs along x (the handler drives along y).
static func _uvb(pt: Dictionary, cx: float, cy: float, vx: bool, u0: float, u1: float, v0: float, v1: float, z0: float, z1: float, col: Color, edge := true) -> void:
	var r := [cx + v0, cx + v1, cy + u0, cy + u1] if vx else [cx + u0, cx + u1, cy + v0, cy + v1]
	if edge:
		bx(pt, r[0], r[1], r[2], r[3], z0, z1, col)
	else:
		bx(pt, r[0], r[1], r[2], r[3], z0, z1, col, Vector3.ZERO, {"edge": false})

static func _skip2(pt: Dictionary, cx: float, cy: float, z0: float, nr: int, hatch := 0.0, vx := true) -> void:
	var h := 0.3
	bx(pt, cx - h, cx + h, cy - h, cy - h + 0.04, z0 + 0.3, z0 + 1.6, Color8(98, 96, 86))
	bx(pt, cx - h, cx + h, cy + h - 0.04, cy + h, z0 + 0.3, z0 + 1.6, Color8(98, 96, 86))
	bx(pt, cx - h, cx - h + 0.04, cy - h, cy + h, z0 + 0.3, z0 + 1.6, Color8(86, 84, 76))
	bx(pt, cx + h - 0.04, cx + h, cy - h, cy + h, z0 + 0.3, z0 + 1.6, Color8(86, 84, 76))
	for rv in [-0.09, 0.09]:   # fork pockets along the forks (u), under the forklift's tines
		_uvb(pt, cx, cy, vx, -h, h, rv - 0.03, rv + 0.03, z0, z0 + 0.3, ST.STEEL_D, true)
	for sx in [cx - 0.22, cx + 0.22]:
		bx(pt, sx - 0.02, sx + 0.02, cy - 0.04, cy + 0.04, z0 + 1.6, z0 + 1.95, Color8(222, 190, 60))
	if hatch <= 0.0:
		bx(pt, cx - h, cx + h, cy - h, cy + h, z0 + 0.3, z0 + 0.36, Color8(60, 58, 54))
	else:   # B-159: the floor is two flaps hinged on the skip's sides (v = +-h); they swing down through 75 degrees
		var th := deg_to_rad(75.0) * clampf(hatch, 0.0, 1.0)
		for sd in [-1.0, 1.0]:
			for i in 6:
				var a0 := h - h * float(i) / 6.0 * cos(th)
				var a1 := h - h * float(i + 1) / 6.0 * cos(th)
				var za := z0 + 0.33 - 1.2 * float(i) / 6.0 * sin(th)
				var zb := z0 + 0.33 - 1.2 * float(i + 1) / 6.0 * sin(th)
				var va := minf(a0, a1) - 0.012
				var vb := maxf(a0, a1) + 0.012
				_uvb(pt, cx, cy, vx, -h, h, va if sd > 0.0 else -vb, vb if sd > 0.0 else -va, zb - 0.03, za + 0.03, Color8(52, 50, 46), i == 0 or i == 5)
	# the load (B-149): a muck bed that rises with the rock count to just under the 1.6 m rim, heaped 0.45 m above it when
	# full (as ST.muck_skip's muck_pile), with the rocks lying on the heap's surface. The same count gives the same load
	# landed or carried, so the carried skip shows its load to the rim the whole way and empties only over the tip.
	if nr > 0:
		var f := clampf(float(nr) / 14.0, 0.0, 1.0)
		var bed := z0 + 0.36 + 1.2 * f
		bx(pt, cx - h + 0.04, cx + h - 0.04, cy - h + 0.04, cy + h - 0.04, z0 + 0.36, bed, ST.MUCKC.darkened(0.12), Vector3.ZERO, {"edge": false})
		var hh := 0.45 * f
		ST.mound(pt, cx, cy, h - 0.05, h - 0.05, hh, 6, bed, 0)
		for k in nr:
			var q := ST.hs(k, 5, 3)
			var rx := cx - 0.2 + 0.4 * float(q % 10) / 9.0
			var ry := cy - 0.2 + 0.4 * float((q / 10) % 10) / 9.0
			var rr := minf(1.0, Vector2(rx - cx, ry - cy).length() / (h - 0.05))
			var rz := bed + hh * (1.0 - pow(rr, 1.4)) - 0.06
			var s := 0.05 + 0.015 * float(q % 4)
			bx(pt, rx - s, rx + s, ry - s, ry + s, rz, rz + 0.14 + 0.05 * float(q % 3), ST.ROCKS[q % 5].lightened(0.04), Vector3.ZERO, {"edge": false})

## B-164: forward-tipping fork skip, after the tipping skips in RUN/tmp/s2-dbg13/RESEARCH.md (the Kipplore V-skips: a body
## with flared walls on a cradle that stays on the chassis and turns about a hinge to empty; the Granby side-dump car). A
## cradle on the forks (two fork pockets, a back bearer, a front cross member and the hinge tube) and a body that rotates
## nose-down by `th` about the hinge at its front floor edge, so the load slides out over the flared front lip. 2.4 m
## square at the rim (0.6 tile, as before); the floor runs 1.7 m behind the hinge and the front wall leans out 0.7 m.
## yaw: the forks' direction (forward = toward the lip). The load: `nr` of 14, a bed rising to the rim, heaped above it.
static func _skip3(pt: Dictionary, cx: float, cy: float, z0: float, nr: int, th: float, yaw: float) -> void:
	var T0 := M.sub(_T, w(Vector3(cx, cy, z0)), yaw)
	var hw := 1.2
	var steel := L.rp(ST.STEEL_D)
	for rv in [-0.36, 0.36]:
		L.bx(pt, T0, -1.2, 1.2, rv - 0.12, rv + 0.12, 0.0, 0.3, steel)
	L.bx(pt, T0, -1.2, -1.0, -hw, hw, 0.14, 0.3, steel)
	L.bx(pt, T0, 0.36, 0.64, -hw, hw, 0.12, 0.22, steel)
	L.cylr(pt, T0, 0.5, 0.3, -hw - 0.05, hw + 0.05, 0.08, L.rp(Color8(46, 46, 44)))
	var Tk := M.sub(T0, Vector3(0.5, 0.0, 0.3), 0.0, -th)
	var cw := L.rp(Color8(64, 74, 88))   # painted blue-grey, so the light rock stream reads against it
	L.bx(pt, Tk, -1.7, 0.0, -hw, hw, 0.0, 0.06, L.rp(Color8(50, 56, 66)))   # floor
	L.bx(pt, Tk, -1.7, -1.64, -hw, hw, 0.0, 1.3, cw)                        # back wall
	L.bx(pt, M.sub(Tk, Vector3.ZERO, 0.0, -atan2(0.7, 1.3)), 0.0, 0.06, -hw, hw, 0.0, 1.48, cw)   # flared front wall
	var Ts := M.sub(Tk, Vector3.ZERO, PI / 2.0)   # side walls: trapezoids lofted across the body
	var sec := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.7, 0.0), Vector2(1.7, 1.3), Vector2(-0.7, 1.3)])
	for r0 in [-hw, hw - 0.05]:
		M.loft(pt, Ts, [[r0, sec], [r0 + 0.0001, sec], [r0 + 0.0499, sec], [r0 + 0.05, sec]], L.rp(Color8(76, 86, 100)))
	var rim := L.rp(Color8(214, 132, 44))   # painted rim rails, so the body's turn reads at game scale
	for sd in [-hw, hw]:
		L.rod(pt, Tk, Vector3(-1.7, sd, 1.3), Vector3(0.7, sd, 1.3), 0.06, rim)
		L.rod(pt, Tk, Vector3(-1.7, sd, 0.03), Vector3(0.0, sd, 0.03), 0.05, rim)
	L.rod(pt, Tk, Vector3(-1.7, -hw, 1.3), Vector3(-1.7, hw, 1.3), 0.06, rim)
	L.rod(pt, Tk, Vector3(0.7, -hw, 1.3), Vector3(0.7, hw, 1.3), 0.06, rim)
	if nr <= 0:
		return
	var f := clampf(float(nr) / 14.0, 0.0, 1.0)
	var top := 0.06 + 1.2 * f
	for i in 3:   # the bed, stepped to follow the flared front
		var za := 0.06 + (top - 0.06) * float(i) / 3.0
		var zb := 0.06 + (top - 0.06) * float(i + 1) / 3.0
		L.bx(pt, Tk, -1.62, 0.7 * za / 1.3 - 0.03, -hw + 0.05, hw - 0.05, za, zb, L.rp(ST.MUCKC.darkened(0.12)), Vector3.ZERO, {"edge": false})
	var hh := 0.45 * f
	var fe := 0.7 * top / 1.3 - 0.05
	var fc := 0.5 * (fe - 1.62)
	var ex := 0.5 * (fe + 1.62)
	for i in 3:   # the heap above the rim
		var e := 1.0 - 0.28 * float(i)
		L.bx(pt, Tk, fc - ex * e, fc + ex * e, -(hw - 0.06) * e, (hw - 0.06) * e, top + hh * float(i) / 3.0, top + hh * float(i + 1) / 3.0, L.rp(ST.MUCKC.lightened(0.03 * float(i))), Vector3.ZERO, {"edge": false})
	for k in nr:   # the rocks lying on the heap
		var q := ST.hs(k, 5, 3)
		var rf := fc - 0.8 * ex + 1.6 * ex * float(q % 10) / 9.0
		var rr := -0.85 + 1.7 * float((q / 10) % 10) / 9.0
		var rn := minf(1.0, maxf(absf(rf - fc) / ex, absf(rr) / hw))
		var rz := top + hh * (1.0 - rn) - 0.05
		var s := 0.2 + 0.06 * float(q % 4)
		L.bx(pt, Tk, rf - s, rf + s, rr - s, rr + s, rz, rz + 0.14 + 0.05 * float(q % 3), L.rp(ST.ROCKS[q % 5].lightened(0.04)), Vector3.ZERO, {"edge": false})

## A rock in free fall above (cx, cy): rock k of the dump, released at t0, `fall` long; lands inside the skip or hopper.
static func _fall_rock(pt: Dictionary, cx: float, cy: float, k: int, t0: float, fall: float, z_hi: float, z_lo: float, sp := 0.18) -> void:
	var f := (PH - t0) / fall
	if f <= 0.0 or f >= 1.0:
		return
	var q := ST.hs(k, 11, 4)
	var rx := cx - sp + 2.0 * sp * float(q % 10) / 9.0
	var ry := cy - sp + 2.0 * sp * float((q / 10) % 10) / 9.0
	var z := lerpf(z_hi, z_lo, f * f)
	var s := 0.06 + 0.012 * float(q % 3)
	bx(pt, rx - s, rx + s, ry - s, ry + s, z, z + 0.25, ST.ROCKS[q % 5].lightened(0.08), Vector3.ZERO, {"edge": false})

## Muck bin at the main lift (B-159, after the Force Crag grizzly hopper photo): a grizzly of 9 bars over the bin's pit, set
## in a 0.24 m steel collar at floor level, so the skip's floor is 1.75 m above the bars when it tips. It is 0.9 tile across
## and reaches 0.45 tile past the hopper point on the three sides away from the handler (back = toward the handler's stop),
## 0.28 on the handler's side so the mast and wheels stay clear: wider than the 0.6 tile skip, so the bars show past its
## near edge. lv: muck in the pit under the bars, 0..1.
static func _hopper(pt: Dictionary, cx: float, cy: float, back := Vector2(0.0, 1.0), lv := 0.0) -> void:
	var vx := absf(back.y) > 0.5
	var sg := signf(back.y) if vx else signf(back.x)
	var u0 := -0.45 if sg > 0.0 else -0.28
	var u1 := 0.28 if sg > 0.0 else 0.45
	var fc := Color8(110, 100, 92)
	_uvb(pt, cx, cy, vx, u0 + 0.04, u1 - 0.04, -0.41, 0.41, 0.0, 0.01, Color8(14, 12, 10), false)
	_uvb(pt, cx, cy, vx, u0, u0 + 0.04, -0.45, 0.45, 0.0, HOP_GRZ - 0.06, fc)
	_uvb(pt, cx, cy, vx, u1 - 0.04, u1, -0.45, 0.45, 0.0, HOP_GRZ - 0.06, fc)
	_uvb(pt, cx, cy, vx, u0 + 0.04, u1 - 0.04, -0.45, -0.41, 0.0, HOP_GRZ - 0.06, fc.darkened(0.1))
	_uvb(pt, cx, cy, vx, u0 + 0.04, u1 - 0.04, 0.41, 0.45, 0.0, HOP_GRZ - 0.06, fc.darkened(0.1))
	if lv > 0.0:   # muck in the pit under the bars
		var zt := 0.01 + 0.15 * clampf(lv, 0.0, 1.0)
		_uvb(pt, cx, cy, vx, u0 + 0.05, u1 - 0.05, -0.4, 0.4, 0.01, zt, ST.MUCKC.darkened(0.15), false)
		for k in 6:
			var q := ST.hs(k, 13, 2)
			var ru := lerpf(u0 + 0.1, u1 - 0.1, float(q % 7) / 6.0)
			var rw := -0.32 + 0.64 * float((q / 7) % 7) / 6.0
			_uvb(pt, cx, cy, vx, ru - 0.04, ru + 0.04, rw - 0.04, rw + 0.04, zt - 0.02, zt + 0.06, ST.ROCKS[q % 5], false)
	for e in [u0 + 0.04, u1 - 0.08]:   # bearers under the bars
		_uvb(pt, cx, cy, vx, e, e + 0.04, -0.41, 0.41, HOP_GRZ - 0.1, HOP_GRZ - 0.06, ST.STEEL_D)
	for k in 9:
		var bw := -0.4 + 0.1 * float(k)
		_uvb(pt, cx, cy, vx, u0 + 0.02, u1 - 0.02, bw - 0.013, bw + 0.013, HOP_GRZ - 0.06, HOP_GRZ, ST.STEEL_L)

## LHD cycle (loop of NF frames): loads at the muck pile, reverses to the turning bay in the room, spins 180 deg over 4 frames,
## trams forward through the gate centre line to the skip in the hall, dumps rock by rock, reverses back through the gate to
## the bay, spins back over 4 frames and creeps to the pile. u runs out from the hall wall, v is the lateral tile.
static func _lhd_geom() -> Dictionary:
	if STG == "dig1":
		return {"u_load": 5.07, "u_t": 4.25, "u_tip": -1.45, "cv": 8.5, "vt": 8.65}
	return {"u_load": 4.55, "u_t": 4.0, "u_tip": -4.0, "cv": 10.5, "vt": 10.75}

## The muck skip's place on the floor at the tipping point, and the hopper at the main lift that the handler empties it into.
static func _skip_pos() -> Vector2:
	return _lhd_route().skip

## Rocks in the bucket: one more each frame while crowding (frames 0-6), seven while carrying, one fewer each frame of the
## tip (frames 63-69), none on the way back.
static func _bucket_rocks() -> int:
	var t := PH * float(nf())
	if t < 7.0:
		return mini(7, int(floor(t)) + 1)
	if t < 63.0:
		return 7
	if t < 70.0:
		return maxi(0, 7 - (int(floor(t)) - 62))
	return 0

## Rocks that have landed in the floor skip from the bucket: two per bucket rock (14 in all), each landing a frame after it
## leaves the lip.
static func _landed() -> int:
	var t := PH * float(nf())
	if t < 63.0:
		return 0
	return mini(14, 2 * maxi(0, int(floor(t)) - 63))

## The skip handler's route (forklift origin, tiles). It always faces the start: forks toward the hopper at the main lift.
## dig1: hopper stop (2.55, 6.0) south to the pick point (2.55, 8.4), then an arc of 1.2 tiles to its parking spot facing
## west, clear of the loader's turn. dig2: hopper stop (5.95, 2.55) east to the pick point (11.5, 2.55) and on to parking (12.55),
## 1.05 tile back from the skip so the loader tips into it with the handler clear (B-160).
static func _handler_path() -> Array:
	if STG == "dig1":
		var p: Array = [Vector2(2.55, 6.0), Vector2(2.55, 8.4)]
		for k in range(1, 9):
			var f := PI - PI / 2.0 * float(k) / 8.0
			p.append(Vector2(3.75 + 1.2 * cos(f), 8.4 + 1.2 * sin(f)))
		return p
	return [Vector2(5.95, 2.55), Vector2(11.5, 2.55), Vector2(12.55, 2.55)]

static func _beam_bundle(pt: Dictionary, cx: float, cy: float, z: float) -> void:
	for bxm in [2.4, 3.3]:   # its two strapped timber bearers (forklift-local x 2.4 and 3.3 m, the bundle centre at 2.25 m)
		var bxx: float = cx - (float(bxm) + 0.06 - 2.25) / 4.0
		bx(pt, bxx - 0.015, bxx + 0.015, cy - 0.1125, cy + 0.1125, z - 0.3, z, ST.TIMBER.darkened(0.2))
	for k in 4:
		bx(pt, cx - 0.36, cx + 0.36, cy - 0.09 + (k % 2) * 0.09, cy + 0.0 + (k % 2) * 0.09, z + (k / 2) * 0.16, z + 0.14 + (k / 2) * 0.16, Color8(230, 120, 40))
	for sx in [cx - 0.2, cx + 0.2]:
		bx(pt, sx - 0.01, sx + 0.01, cy - 0.1, cy + 0.11, z, z + 0.33, Color8(226, 190, 60), Vector3.ZERO, {"edge": false})

## Scissor lift in the first aisle (aisle 0.7 tile = 2.8 m; the lift is 1.2 m wide): wheeled chassis, stacked X arms, deck with rails.
static func _scissor(S: Array, pt: Dictionary, x: float, y0: float, y1: float, up: float) -> void:
	var ph := 0.5 + 1.6 * up
	var yel := Color8(222, 190, 60)
	for wy in [y0 + 0.1, y1 - 0.1]:
		for wx in [x - 0.16, x + 0.16]:
			cz(pt, wx, wy, 0.0, 0.0 + 0.3, 0.2, Color8(40, 40, 40), 8)
	bx(pt, x - 0.15, x + 0.15, y0, y1, 0.25, 0.55, yel)
	var ya := y0 + 0.05
	var yb := y1 - 0.05
	var n := 3
	var dz := (ph - 0.55) / float(n)
	for sx in [x - 0.13, x + 0.13]:
		for k in n:
			var z0 := 0.55 + k * dz
			rod(pt, Vector3(sx, ya, z0), Vector3(sx, yb, z0 + dz), 0.03, Color8(178, 182, 186))
			rod(pt, Vector3(sx, yb, z0), Vector3(sx, ya, z0 + dz), 0.03, Color8(178, 182, 186))
	bx(pt, x - 0.2, x + 0.2, y0 - 0.05, y1 + 0.05, ph, ph + 0.1, yel)
	for e in [[x - 0.2, y0 - 0.05, x - 0.2, y1 + 0.05], [x + 0.2, y0 - 0.05, x + 0.2, y1 + 0.05], [x - 0.2, y1 + 0.05, x + 0.2, y1 + 0.05]]:
		ln(pt, Vector3(e[0], e[1], ph + 1.1), Vector3(e[2], e[3], ph + 1.1), yel)
		ln(pt, Vector3(e[0], e[1], ph + 0.55), Vector3(e[2], e[3], ph + 0.55), yel)
	ST_fig(S, ST.FITTER, x, (y0 + y1) * 0.5, 4, "act_0" if int(PH * 16.0) % 4 < 2 else "idle", ph + 0.1)
	if int(PH * 16.0) % 4 < 2:
		ST.arc(pt, x, y1 + 0.1, ph + 1.5, true, 3)

## Bridge crane over the jaw (New_Bridge_Crane_Installation photo): runway beams on four columns, girder on end trucks,
## trolley with its hoist, two falls of rope (2 px dark) down to the hook block.
static func _bridge(pt: Dictionary, xb: float, yt: float, zhook: float) -> void:
	var zr := 7.0
	var yel := Color8(226, 190, 60)
	for cx in [8.6, 14.2]:
		for cy in [0.75, 4.3]:
			bx(pt, cx - 0.05, cx + 0.05, cy - 0.05, cy + 0.05, 0.0, zr, ST.STEEL_D)
	for cy in [0.75, 4.3]:
		bx(pt, 8.6, 14.2, cy - 0.05, cy + 0.05, zr, zr + 0.25, Color8(150, 60, 50))      # runway beams, dark red as in the photos
		bx(pt, xb - 0.2, xb + 0.2, cy - 0.1, cy + 0.1, zr + 0.25, zr + 0.5, Color8(70, 74, 80))   # end trucks on the rails
	bx(pt, xb - 0.12, xb + 0.12, 0.75, 4.3, zr + 0.25, zr + 0.75, yel)                    # bridge girder
	bx(pt, xb - 0.18, xb + 0.18, yt - 0.15, yt + 0.15, zr + 0.75, zr + 1.05, Color8(70, 74, 80))   # trolley and hoist
	for dy in [-0.05, 0.05]:   # two falls of the hoist rope, each two pixels wide
		for e in [0.0, 0.008]:
			ln(pt, Vector3(xb + e, yt + dy, zr + 0.25), Vector3(xb + e, yt + dy, zhook + 0.25), Color8(28, 28, 28))
	var src := REC_SRC
	REC_SRC = src + "/load"
	bx(pt, xb - 0.1, xb + 0.1, yt - 0.08, yt + 0.08, zhook, zhook + 0.25, yel)            # hook block
	bx(pt, xb - 0.02, xb + 0.02, yt - 0.02, yt + 0.02, zhook - 0.15, zhook, Color8(60, 60, 60))   # the hook
	REC_SRC = src

## A fitter walks the door corridor between the hall gate and the room door with a crate on the shoulder, there and back.
static func _corr_walk(S: Array, ax: String, c: float, ph: float) -> void:
	var a := Vector2(-1.2, c) if ax == "w" else Vector2(c, -1.2)
	var b := Vector2(-2.8, c) if ax == "w" else Vector2(c, -2.8)
	var wp := _walk_pose(a, b, ph)
	_walker(S, ST.HIVIS, wp, "walker_%s%.1f" % [ax, c], true)

## An electrician pulls a cable from a drum at the room door along the corridor and back (the cable follows him).
static func _cable_pull(S: Array, pt: Dictionary, ax: String, c: float, ph: float) -> void:
	var dr := Vector2(-2.9, c) if ax == "w" else Vector2(c, -2.9)
	var a := Vector2(-2.66, c) if ax == "w" else Vector2(c, -2.66)
	var b := Vector2(-1.3, c) if ax == "w" else Vector2(c, -1.3)
	var wp := _walk_pose(a, b, ph)
	var p: Vector2 = wp.p
	ST.cable_drum(pt, dr.x, dr.y, 0.5, Color8(24, 40, 88))
	ln(pt, Vector3(dr.x, dr.y, 0.12), Vector3(p.x, p.y, 0.12), Color8(24, 40, 88), Vector3(0, 0, 1))
	_walker(S, ST.FITTER, wp, "cable_%s%.1f" % [ax, c], false)

## A worker carries a crate along a strip of the room floor from a to b and back.
static func _room_walk(S: Array, a: Vector2, b: Vector2, ph: float, kit: Dictionary, tag: String) -> void:
	_walker(S, kit, _walk_pose(a, b, ph), "walk_" + tag, true)

## Mobile access tower with a fitter on the deck, raised and lowered (wheeled base, four posts, rails).
static func _tower(S: Array, pt: Dictionary, x: float, y: float, ph: float) -> void:
	var up := 0.5 - 0.5 * cos(TAU * (PH + ph))
	var z := 0.9 + 1.6 * up
	for px in [x - 0.12, x + 0.12]:
		for py in [y - 0.12, y + 0.12]:
			bx(pt, px - 0.015, px + 0.015, py - 0.015, py + 0.015, 0.2, z, Color8(190, 194, 196))
			cz(pt, px, py, 0.0, 0.2, 0.1, Color8(40, 40, 40), 6)
	bx(pt, x - 0.15, x + 0.15, y - 0.15, y + 0.15, z, z + 0.06, ST.TIMBER)
	for e in [[x - 0.15, y - 0.15, x + 0.15, y - 0.15], [x + 0.15, y - 0.15, x + 0.15, y + 0.15], [x - 0.15, y + 0.15, x + 0.15, y + 0.15]]:
		ln(pt, Vector3(e[0], e[1], z + 1.0), Vector3(e[2], e[3], z + 1.0), Color8(222, 190, 60))
	fig(S, ST.FITTER, x, y, 2, "act_0" if int(PH * 16.0) % 4 < 2 else "idle", z + 0.06)
	_vlog("tower", x, y, 0.0)


## Frames per loop. Shown at 500 ms a frame (docs/g13/stages GIFs): the dig loops run 64 s (one full loader and skip cycle at
## site speed, under 2 m/s), the fit-out loops 32 s (people walk under 1 m/s and turn over four frames).
static func nf() -> int:
	return 128 if STG.begins_with("dig") else 64

## Trapezoid travel 0..1 between frames t0 and t1 (accelerates over the first `acc` of the time, cruises, brakes over the last).
static func _tram(t: float, t0: float, t1: float, acc := 0.2) -> float:
	var u := clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	var vm := 1.0 / (1.0 - acc)
	if u < acc:
		return vm * u * u / (2.0 * acc)
	if u < 1.0 - acc:
		return vm * (acc * 0.5 + (u - acc))
	return 1.0 - vm * (1.0 - u) * (1.0 - u) / (2.0 * acc)

## Point at distance s (tiles) along a polyline, carried on straight past either end.
static func _atx(path: Array, s: float) -> Vector2:
	var L := _plen(path)
	if s < 0.0:
		var d0: Vector2 = ((path[0] as Vector2) - (path[1] as Vector2)).normalized()
		return (path[0] as Vector2) + d0 * (-s)
	if s > L:
		var n := path.size()
		var d1: Vector2 = ((path[n - 1] as Vector2) - (path[n - 2] as Vector2)).normalized()
		return (path[n - 1] as Vector2) + d1 * (s - L)
	return _at(path, s)

## The loader's route (hinge points, tiles). Part 1 runs from the loading point at the face out along the drive's centre
## line, through the gate centre and round a turning arc in the hall to B (the loader reverses along it with the rear
## leading, so the rear swings round while it articulates); part 2 runs from B forward to the tipping point over the skip.
static func _lhd_route() -> Dictionary:
	if STG == "dig1":   # control face to the west: lane y 8.5; arc centre (1.2, 9.85) r 1.35 tiles, rear swings south
		var p1: Array = [Vector2(-4.98, 8.5), Vector2(1.2, 8.5)]
		for k in range(1, 13):
			var a := PI / 2.0 * float(k) / 12.0
			p1.append(Vector2(1.2 + 1.35 * sin(a), 9.85 - 1.35 * cos(a)))
		return {"p1": p1, "p2": [Vector2(2.55, 9.85), Vector2(2.55, 8.78)], "skip": Vector2(2.55, 7.9)}
	# dig2: dust room to the north: lane x 10.5; arc centre (9.15, 1.2) r 1.35 tiles, rear swings west
	var q1: Array = [Vector2(10.5, -4.21), Vector2(10.5, 1.2)]
	for k in range(1, 13):
		var a2 := PI / 2.0 * float(k) / 12.0
		q1.append(Vector2(9.15 + 1.35 * cos(a2), 1.2 + 1.35 * sin(a2)))
	return {"p1": q1, "p2": [Vector2(9.15, 2.55), Vector2(10.12, 2.55)], "skip": Vector2(11.0, 2.55)}

## Loader timeline (frames of 128): 0-7 crowds into the heap, a rock a frame into the bucket; 7-9 backs off; 9-51 reverses
## the 30-33 m out to B (trapezoid, peak 1 m a frame = 2 m/s); 51-53 stops; 53-61 drives forward to the skip raising the
## arms; 61-69 tips (bucket pitched, rocks out one a frame); 69-77 reverses to B lowering; 77-79 stops; 79-121 trams forward
## back to the face; 121-128 creeps into the heap with the bucket down.
static func _lhd_state() -> Dictionary:
	var r := _lhd_route()
	var p1: Array = r.p1
	var p2: Array = r.p2
	var sB := _plen(p1)
	var lg := _plen(p2)
	var t := PH * float(nf())
	var part := 1
	var s := 0.0
	var d := 0.0
	var lift := 0.12
	var dump := 0.0
	if t < 7.0:
		s = -0.12
		lift = 0.0
	elif t < 9.0:
		s = -0.12 * (1.0 - _tram(t, 7.0, 9.0, 0.5))
		lift = 0.12 * _tram(t, 7.0, 9.0, 0.5)
	elif t < 51.0:
		s = sB * _tram(t, 9.0, 51.0)
	elif t < 53.0:
		s = sB
	elif t < 79.0:
		part = 2
		if t < 61.0:
			d = lg * _tram(t, 53.0, 61.0, 0.3)
			lift = lerpf(0.12, 1.0, _tram(t, 53.0, 61.0, 0.5))
		elif t < 69.0:
			d = lg
			lift = 1.0
			dump = _tram(t, 61.0, 63.0, 0.5) * (1.0 - _tram(t, 68.0, 69.0, 0.5))
		elif t < 77.0:
			d = lg * (1.0 - _tram(t, 69.0, 77.0, 0.3))
			lift = lerpf(1.0, 0.12, _tram(t, 69.0, 77.0, 0.5))
		else:
			d = 0.0
	elif t < 121.0:
		s = sB * (1.0 - _tram(t, 79.0, 121.0))
	else:
		s = -0.12 * _tram(t, 121.0, 125.0, 0.5)
		lift = 0.12 * (1.0 - _tram(t, 121.0, 124.0, 0.5))
	# heading: the front frame looks 0.55 tile ahead along the route, the rear frame 0.65 tile behind, so the machine bends
	# at the hinge only where the route bends; on part 2 the bend left at B straightens out over the first 0.55 tile
	var h: Vector2
	var yf: float
	var yr: float
	var fB := ((_atx(p1, sB - 0.55) - (p1[p1.size() - 1] as Vector2)).angle())
	var rB := (((p1[p1.size() - 1] as Vector2) - _atx(p1, sB + 0.65)).angle())
	if part == 1:
		h = _atx(p1, s)
		yf = (_atx(p1, s - 0.55) - h).angle()
		yr = (h - _atx(p1, s + 0.65)).angle()
	else:
		h = _atx(p2, d)
		var th := ((p2[1] as Vector2) - (p2[0] as Vector2)).angle()
		yr = th + angle_difference(th, rB) * maxf(0.0, 1.0 - d / 0.65)
		yf = th + angle_difference(th, fB) * maxf(0.0, 1.0 - d / 0.55)
	return {"h": h, "yf": yf, "yr": yr, "lift": lift, "dump": dump, "t": t, "s": s, "d": d}

static func _hopper_pos() -> Vector2:
	return Vector2(2.55, 5.5) if STG == "dig1" else Vector2(5.45, 2.55)

## Handler timeline (frames of 128). dig1: tips 124-8 (wraps; B-164: the skip tips forward 124-127, pours 126-1, rights
## itself 2-5, the forks come down from 8), reverses 8-22 to the pick point, sets the empty skip down
## 22-26, backs round to parking 26-40, waits, drives back 88-102, lifts the full skip 102-106, drives to the hopper 106-124.
## dig2 the same with its longer straight run (reverse 8-38, set down 38-42, back off 1.05 tile to park 42-50, wait,
## drive back 78-86, lift 86-90, forward 90-124). B-159: the forks rise to TIP_FZ over the last 6 frames in, so the skip
## floor is 1.75 m above the grizzly, and come down to 1.6 m over the first 4 frames back. Speeds stay under 1.6 m/s (0.8 m a frame).
static func _hd_state() -> Dictionary:
	var t := PH * float(nf())
	var path := _handler_path()
	var s1 := 2.4 if STG == "dig1" else 5.55
	var s2 := _plen(path)
	var k: Array = [8.0, 22.0, 26.0, 40.0, 88.0, 102.0, 106.0, 124.0] if STG == "dig1" else [8.0, 38.0, 42.0, 50.0, 78.0, 86.0, 90.0, 124.0]
	var s := 0.0
	var fz := 1.6
	var carry := true
	if t < k[0]:
		s = HD_STOP
		fz = TIP_FZ
	elif t < k[1]:
		s = HD_STOP + (s1 - HD_STOP) * _tram(t, k[0], k[1], 0.12 if STG == "dig1" else 0.1)
		fz = lerpf(TIP_FZ, 1.6, _tram(t, k[0], k[0] + 4.0, 0.5))
	elif t < k[2]:
		s = s1
		fz = lerpf(1.6, 0.25, _tram(t, k[1], k[2], 0.5))
	elif t < k[3]:
		s = s1 + (s2 - s1) * _tram(t, k[2], k[3])
		carry = false
	elif t < k[4]:
		s = s2
		carry = false
	elif t < k[5]:
		s = s2 - (s2 - s1) * _tram(t, k[4], k[5])
		carry = false
	elif t < k[6]:
		s = s1
		fz = lerpf(0.25, 1.6, _tram(t, k[5], k[6], 0.5))
	elif t < k[7]:
		s = HD_STOP + (s1 - HD_STOP) * (1.0 - _tram(t, k[6], k[7], 0.12))
		fz = lerpf(1.6, TIP_FZ, _tram(t, k[7] - 6.0, k[7], 0.5))
	else:   # at the hopper, tipping (k[7] to the loop end)
		s = HD_STOP
		fz = TIP_FZ
	var p := _atx(path, s)
	var yaw := (_atx(path, s - 0.3) - _atx(path, s + 0.3)).angle()
	return {"p": p, "yaw": yaw, "fz": fz if carry else 0.25, "carry": carry, "t": t, "k": k}

## True when a point lies within 0.9 tile of the loader's or the handler's route (where nothing may stand).
static func _in_lane(q: Vector2) -> bool:
	var r := _lhd_route()
	for path in [r.p1, r.p2, _handler_path()]:
		for i in (path as Array).size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var ab := b - a
			var u := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
			if q.distance_to(a + ab * u) < 0.9:
				return true
	return false

## A standing figure that is also recorded as an obstacle for the audit (fig records people when REC_ON).
static func rec_fig(S: Array, kit: Dictionary, x: float, y: float, k: int, fr: String, z := 0.0) -> void:
	fig(S, kit, x, y, k, fr, z)

## The heap's loose toe: seven rocks just in front of the bucket lip at the loading point. The bucket takes one a frame while
## it crowds (frames 0-6); after it leaves, the scaler bars rock down off the face and they roll back one by one (70-106).
static func _toe_rocks(pt: Dictionary, c: Vector2, out: Vector2) -> void:
	var t := PH * float(nf())
	var side := Vector2(-out.y, out.x)
	for k in 7:
		var gone := t >= float(k) and t < 70.0 + 6.0 * float(k)
		var q := ST.hs(k, 4, 17)
		var p := c + out * (0.02 + 0.06 * float(q % 3)) + side * (-0.24 + 0.08 * float(k))   # all beyond the bucket lip
		var s := 0.03 + 0.01 * float(q % 3)
		var col: Color = (ST.ROCKS[q % 5] as Color).lightened(0.06)
		if not gone:
			bx(pt, p.x - s, p.x + s, p.y - s, p.y + s, 0.0, 0.25 + 0.05 * float(q % 3), col, Vector3.ZERO, {"edge": false})
		else:
			var tf := 70.0 + 6.0 * float(k)
			if t >= tf - 2.0:   # falling from the face crown down onto the toe over two frames
				var f := (t - (tf - 2.0)) / 2.0
				var z := lerpf(3.0, 0.0, f * f)
				var pp := p - out * (0.3 * (1.0 - f))
				bx(pt, pp.x - s, pp.x + s, pp.y - s, pp.y + s, z, z + 0.25, col, Vector3.ZERO, {"edge": false})

## The swing-jaw assembly of a single-toggle jaw crusher (Rock_crusher_jaws photo: flat plates in red oxide): the moving jaw
## body with its toothed manganese liner on the face toward the fixed jaw, the eccentric shaft through the eye at its top,
## a bearing housing on each shaft end (these seat on the side frames), the toggle seat at its foot. zj = its foot (m).
static func _swing_jaw(pt: Dictionary, zj: float) -> void:
	var red := Color8(150, 64, 46)
	bx(pt, 10.45, 10.72, 1.93, 2.67, zj, zj + 1.3, red)                                   # jaw stock (ribbed back)
	for k in 3:
		bx(pt, 10.72, 10.76, 1.98 + k * 0.3, 2.04 + k * 0.3, zj + 0.1, zj + 1.15, red.darkened(0.15))   # back ribs
	bx(pt, 10.41, 10.45, 1.95, 2.65, zj + 0.05, zj + 1.2, Color8(70, 70, 72))              # manganese liner
	for k in 5:   # its teeth: horizontal ridges down the face
		ln(pt, Vector3(10.405, 1.96, zj + 0.18 + k * 0.22), Vector3(10.405, 2.64, zj + 0.18 + k * 0.22), Color8(150, 150, 150), Vector3(1, 0, 0))
	cz(pt, 10.585, 2.3, zj + 1.3, zj + 1.32, 0.3, red, 10)
	ST.disc_y(pt, 10.585, 2.3, zj + 1.38, 0.36, 0.74, Color8(120, 54, 40))             # the eye round the shaft (pitman head)
	ST.disc_y(pt, 10.585, 2.3, zj + 1.38, 0.13, 1.36, Color8(170, 170, 166))           # eccentric shaft
	for by in [1.85, 2.75]:   # bearing housings on the shaft ends, landing on the side frames
		bx(pt, 10.5, 10.67, by - 0.06, by + 0.06, zj + 1.22, zj + 1.55, Color8(60, 64, 66))
		bx(pt, 10.48, 10.69, by - 0.07, by + 0.07, zj + 1.15, zj + 1.22, Color8(60, 64, 66))
	bx(pt, 10.72, 10.8, 2.1, 2.5, zj, zj + 0.2, Color8(60, 64, 66))                         # toggle seat at the foot

static func _baghouse(pt: Dictionary) -> void:
	var body := Color8(170, 176, 180)
	for lg in [[9.35, -5.65], [10.45, -5.65], [9.35, -4.55], [10.45, -4.55]]:
		rod(pt, Vector3(lg[0], lg[1], 0.0), Vector3(lg[0], lg[1], 1.4), 0.06, ST.OXIDE)
		bx(pt, lg[0] - 0.04, lg[0] + 0.04, lg[1] - 0.04, lg[1] + 0.04, 0.0, 0.03, ST.STEEL_D)   # base plate
	for e in [[9.35, -4.55, 10.45, -4.55], [10.45, -5.65, 10.45, -4.55]]:   # knee bracing between the legs
		ln(pt, Vector3(e[0], e[1], 0.2), Vector3(e[2], e[3], 1.25), ST.OXIDE)
		ln(pt, Vector3(e[2], e[3], 0.2), Vector3(e[0], e[1], 1.25), ST.OXIDE)
	# hopper: a pyramid from the body's underside to the outlet, rotary valve and a dust skip under it
	var c := [Vector3(9.3, -5.7, 1.4), Vector3(10.5, -5.7, 1.4), Vector3(10.5, -4.5, 1.4), Vector3(9.3, -4.5, 1.4)]
	var o := [Vector3(9.8, -5.2, 0.9), Vector3(10.0, -5.2, 0.9), Vector3(10.0, -5.0, 0.9), Vector3(9.8, -5.0, 0.9)]
	for i in 4:
		var j := (i + 1) % 4
		var nn := (ST.w(o[i]) - ST.w(c[i])).cross(ST.w(c[j]) - ST.w(c[i]))
		pg(pt, [c[i], c[j], o[j], o[i]], ST.shade(Color8(150, 156, 160), -nn if nn.z > 0.0 else nn), Vector3.ZERO)
	bx(pt, 9.8, 10.0, -5.2, -5.0, 0.6, 0.9, Color8(60, 110, 170))
	bx(pt, 9.55, 10.25, -5.45, -4.75, 0.0, 0.5, Color8(110, 110, 100))
	# bag housing: the body with its corner angles, a row of three inspection doors on the near (+y) face, the dirty-air
	# inlet flange on the +x face (blanked), the clean-air plenum, the roof walkway and handrail, the pulse-jet header
	bx(pt, 9.3, 10.5, -5.7, -4.5, 1.4, 4.6, body)
	for cx in [9.3, 10.5]:
		bx(pt, cx - 0.02, cx + 0.02, -4.52, -4.48, 1.4, 4.6, Color8(140, 146, 150))
	for k in 3:
		var dx := 9.4 + k * 0.37
		bx(pt, dx, dx + 0.3, -4.5, -4.48, 2.0, 3.3, Color8(150, 156, 160))
		bx(pt, dx + 0.24, dx + 0.27, -4.48, -4.47, 2.5, 2.8, Color8(40, 40, 40))     # door clamp
	bx(pt, 9.3, 10.5, -4.52, -4.49, 3.6, 3.7, Color8(120, 126, 130))                 # plenum seam
	bx(pt, 10.5, 10.53, -5.45, -4.75, 2.9, 4.1, Color8(120, 126, 130))               # vent flange
	bx(pt, 10.53, 10.54, -5.4, -4.8, 3.0, 4.0, Color8(60, 66, 70))                   # blanking plate
	bx(pt, 9.35, 10.45, -5.65, -5.55, 4.6, 4.75, Color8(60, 110, 170))
	for e in [[9.3, -4.5, 10.5, -4.5], [10.5, -5.7, 10.5, -4.5], [9.3, -5.7, 10.5, -5.7]]:
		ln(pt, Vector3(e[0], e[1], 5.7), Vector3(e[2], e[3], 5.7), Color8(226, 190, 60))
		ln(pt, Vector3(e[0], e[1], 5.15), Vector3(e[2], e[3], 5.15), Color8(226, 190, 60))
	for p in [[9.3, -4.5], [10.5, -4.5], [10.5, -5.7]]:
		ln(pt, Vector3(p[0], p[1], 4.6), Vector3(p[0], p[1], 5.7), Color8(226, 190, 60))
	cz(pt, 9.9, -5.1, 4.6, 4.95, 0.45, Color8(150, 156, 160), 10)                     # outlet stub with its flange
	cz(pt, 9.9, -5.1, 4.95, 5.0, 0.55, Color8(120, 126, 130), 10)

## Walk there and back once a loop, easing to a stop at each end. At each end the walker stands and turns through the side
## facings, 45 degrees a frame over four frames (no mirror snap). `k` is the facing drawn, `d` the stride distance.
static func _walk_pose(a: Vector2, b: Vector2, ph: float) -> Dictionary:
	var tau := fposmod(PH + ph, 1.0)
	var f := 0.5 - 0.5 * cos(TAU * tau)
	var yab := (b - a).angle()
	var w := 2.5 / float(nf())
	var yaw := yab if tau < 0.5 else yab + PI
	var turning := false
	if tau < w or tau > 1.0 - w:
		var q := ((tau + w) if tau < w else (tau - 1.0 + w)) / (2.0 * w)
		yaw = yab + PI + PI * q
		turning = true
	elif absf(tau - 0.5) < w:
		yaw = yab + PI * (tau - 0.5 + w) / (2.0 * w)
		turning = true
	return {"p": a.lerp(b, f), "k": face_k(yaw), "moving": not turning and absf(sin(TAU * tau)) > 0.12, "d": f * a.distance_to(b) * 8.0}

static func _walker(S: Array, kit: Dictionary, wp: Dictionary, tag: String, crate: bool) -> void:
	var p: Vector2 = wp.p
	var k: int = wp.k
	var rec := REC_ON
	REC_ON = false
	fig(S, kit, p.x, p.y, k, ("walk_%d" % (int(float(wp.d) / 0.55) % 6)) if bool(wp.moving) else ("idle" if crate else "act_0"))
	if crate:
		bx(M.part(S, 1), p.x - 0.07, p.x + 0.07, p.y - 0.07, p.y + 0.07, 1.5, 1.8, ST.CRATE_C[0])
	REC_ON = rec
	_vlog(tag, p.x, p.y, float(k) * PI / 4.0, {"type": "person"})

