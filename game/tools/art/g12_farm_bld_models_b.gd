extends RefCounted
## G12 farms (farm12gb, 2026-12-07): game models for the Container Grow Lab (a_container_lab) and the Vertical Grow
## Tower (a_grow_tower), built from the approved design models (tools/art/g12_farm_models_b.gd, sheet
## docs/g12/contact/farm/farm_human_a_2.png). Generator: tools/art/g12_farm_bld_b.gd. View:
## presentation/view/farm12_view_b.gd. Metres, f forward, r right, z up, centred on the 16 m plot.
## The working scene is the approved game-size cut-away (sheet: "roofs off", "hall roof off"): each container's roof
## and near long wall are left off, the tower hall's near walls are low. Which side is near depends on the view side
## f, so the scene args carry "f"; inside a container the rows are slid to the far wall and the walkway is on the near
## side from every view side (the interior is mirrored across the container's long axis for f 1 and 2).
##   build(id, S, T, {"part": ...}): full (the closed building, no farm state), static (the fixed working scene),
##   lit (one container's interior lit), cart, stack, jack, grow / pack / idle workers (Lab); lift, ts, th, fill,
##   carry, stack, work (Tower). Moving and changing parts are separate parts so the generator can cut overlays.
## Checks: clear(id) (no moving part passes through floors, walls, racks or other parts), motion(id) (frame steps).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const W = preload("res://tools/art/g12_wood_models.gd")
const D = preload("res://tools/art/g12_farm_models_b.gd")

const LIST := [["a_container_lab", 4, "a", "lab"], ["a_grow_tower", 4, "a", "tower"]]
const OBJ := 9
const JF := 12                # frames of one worker job loop
const NFL := 40               # tray lift frames per cycle: up 0..UP_N-1, down UP_N..NFL-1
const UP_N := 22
const NJ := 32                # pallet jack frames per trip: out 0..15, back 16..31
const NFILL := 5              # crate fill pictures: 0 empty .. 4 full
const SMAX := 8               # crates on a full stack (defs_g12_farm.json smax 8: two layers of 4)
const HM_N := 10              # frames of the tower seeder carrying a full crate to the pallet
const LAB_JOBS := ["plant", "tend", "cut"]
const TOWER_JOBS := ["seed", "tend", "cut", "pack"]
const TOWER_SLOT_JOBS := [["seed", "tend", "pack"], ["tend", "cut"]]   # defs_g12_farm.json a_grow_tower jobs per slot
const TSLOT := [Vector3(1.65, -3.5, 0.14), Vector3(1.5, 1.55, 0.14)]   # seeder, harvester (a little back from the machines;
# the harvester at the cutter's -r half, so from side 2 the cutter does not stand in front of him; the seeder 0.15 m
# further back and 0.1 m toward the magazine, so from sides 1 and 2 the hopper does not hide him when he bends)
const PACK_AT := Vector3(2.0, 1.75, 0.14)                               # the tower seeder packs here in the harvest stage
const STAGES := [[0.9, 0.6, 0.35, 1.0], [0.35, 1.0, 0.75, 0.5], [0.6, 0.85, 1.0, 0.3]]
const SLOT_I := 9             # tower shelf the lift serves in the pictures (0 = lowest)
const SLOT_K := 4             # tray place along f (4 = nearest the front glass)
const LANE_F := 7.0           # jack lane along the door ends
const HL0 := Vector3(0.0, -0.26, 0.97)
const HR0 := Vector3(0.0, 0.26, 0.97)
const SHADE := Color(0.03, 0.04, 0.07, 0.5)   # an unlit container: dark over its floor and cut wall lining
const WCUT := 1.1             # working scene: container side walls cut down to this height over the floor (dollhouse)
const TCUT_Z := [0.45, 6.85, 7.8]   # Tower working scene: the cut-open notch from z0 up to z1 (side 2) or z2 (side 3), m
static var _tcut: Array = []   # cut boxes [f0, f1, r0, r1, z0, z1] (model metres) while the tower static is built
# Lab grower and harvest cart along each container's walkway (container-local f), per view side [f][c]: the grower
# works the end of the panel rows nearest the camera's line past the next container (door half from sides 0 and 1,
# rear end from sides 2 and 3; container 2 from side 0 at the rear, clear of the cold store), the cart beside him.
static var grow_f: Array = [[1.75, 1.75, -4.3], [1.75, 1.75, 1.75], [1.75, 1.75, 1.75], [1.75, 1.75, 1.75]]
static var cart_f: Array = [[2.75, 2.75, -3.4], [2.75, 2.75, 2.75], [0.85, 0.85, 0.85], [0.85, 0.85, 0.85]]
# From sides 2 and 3 a grower's line of sight runs back along the next container toward the camera, through its panel
# rows: that container's rows are cut low over the stretch the grower and his cart are seen through (local f).
const ROW_CUT := [-2.45, 0.5]
const ROW_CUT_Z := 1.5        # panel row top over the floor in that stretch (3 of the 5 plant channels stay)


## Does container k have its rows cut low (a grower works behind it) at view side f?
static func row_cut(k: int, f: int) -> bool:
	return (f == 2 and k < 2) or (f == 3 and k > 0)

# packer loop (Lab): at = feet (f, r - container centre r, z), yaw absolute
const PACK := [
	{"at": Vector3(5.88, 0.7, 0.1), "yaw": PI, "crouch": 0.8, "bend": 0.6, "hl": Vector3(0.45, -0.24, 0.27), "hr": Vector3(0.45, 0.24, 0.27), "hold": "crate"},
	{"at": Vector3(5.88, 0.68, 0.1), "yaw": PI * 1.1, "crouch": 0.35, "bend": 0.3, "hl": Vector3(0.38, -0.24, 0.62), "hr": Vector3(0.38, 0.24, 0.62), "hold": "crate"},
	{"at": Vector3(5.9, 0.65, 0.1), "yaw": PI * 1.25, "stride": 0.6, "hl": Vector3(0.28, -0.24, 1.02), "hr": Vector3(0.28, 0.24, 1.02), "hold": "crate"},
	{"at": Vector3(6.0, 0.55, 0.1), "yaw": PI * 1.5, "bend": 0.15, "hl": Vector3(0.48, -0.24, 1.45), "hr": Vector3(0.48, 0.24, 1.45), "hold": "crate"},
	{"at": Vector3(5.9, 0.65, 0.1), "yaw": PI * 1.25, "stride": -0.6, "bend": 0.2, "hl": Vector3(0.32, -0.24, 0.9), "hr": Vector3(0.32, 0.24, 0.9)}]
# the tower harvester carrying a full crate from the fill spot to the packing pallet
const CARRY := [
	{"at": Vector3(2.0, 1.75, 0.14), "yaw": PI * 0.5, "crouch": 0.7, "bend": 0.6, "hl": Vector3(0.5, -0.24, 0.25), "hr": Vector3(0.5, 0.24, 0.25), "hold": "crate"},
	{"at": Vector3(2.0, 1.75, 0.14), "yaw": PI * 0.3, "hl": Vector3(0.3, -0.24, 1.0), "hr": Vector3(0.3, 0.24, 1.0), "hold": "crate"},
	{"at": Vector3(2.0, 1.8, 0.14), "yaw": PI * 0.1, "stride": 0.5, "hl": Vector3(0.3, -0.24, 1.05), "hr": Vector3(0.3, 0.24, 1.05), "hold": "crate"},
	{"at": Vector3(2.05, 1.9, 0.14), "yaw": 0.0, "stride": -0.3, "hl": Vector3(0.35, -0.24, 1.3), "hr": Vector3(0.35, 0.24, 1.3), "hold": "crate"},
	{"at": Vector3(2.05, 1.9, 0.14), "yaw": 0.0, "bend": 0.15, "hl": Vector3(0.5, -0.24, 1.55), "hr": Vector3(0.5, 0.24, 1.55), "hold": "crate"},
	{"at": Vector3(2.0, 1.85, 0.14), "yaw": 0.0, "hl": Vector3(0.38, -0.24, 1.2), "hr": Vector3(0.38, 0.24, 1.2)}]
const FILL_AT := Vector3(2.0, 2.3, 0.14)
const TPAL := Vector3(2.9, 2.0, 0.14)


static func near_r(f: int) -> float:
	return 1.0 if f == 0 or f == 3 else -1.0


static func near_f(f: int) -> float:
	return 1.0 if f <= 1 else -1.0


## Tower cut-away for view side f. From sides 2 and 3 the tower stands between the camera and the processing hall,
## and the lines of sight from the hall's work enter the tower 1.5 to 3.6 m up and climb through it, so the tower is
## cut open low. Side 2: its front 1.5 m slab over the full width (front wall, rack ends) and the near half back to
## f -5.3 (aisle, near rack, near side wall), from 0.45 m up to just under shelf 7 (6.85 m). Side 3 looks along the
## tower's long diagonal at the seeding line: the full width back to f -4.0 and the near half to the back wall, up to
## just under shelf 8 (7.8 m); taking the full width back to f -5.3 only raised the seed tray leaving the magazine
## from 4 to 10 px, so it stays at -4.0. Corner posts, the upper tower,
## the roof plant and the lift rails stay. Sides 0 and 1: no cut.
static func tower_cut(f: int) -> Array:
	if f < 2:
		return []
	var z0: float = TCUT_Z[0]
	var z1: float = TCUT_Z[1] if f == 2 else TCUT_Z[2]
	var fe: float = D.TF1 + 0.115
	var ra := -D.TW - 0.25 if f == 2 else -0.9
	var rb := 0.9 if f == 2 else D.TW + 0.25
	var ff := -2.11 if f == 2 else -4.0
	var fb := -5.3 if f == 2 else D.TF0 - 0.2
	return [[ff, fe, -D.TW - 0.25, D.TW + 0.25, z0, z1], [fb, ff, ra, rb, z0, z1]]


## Box b meets cut box c (a flat axis of b counts when it lies inside c's range).
static func _overlaps(b: Array, c: Array) -> bool:
	for ax in 3:
		var b0: float = b[ax * 2]
		var b1: float = b[ax * 2 + 1]
		if b1 - b0 < 0.0001:
			if b0 <= c[ax * 2] or b0 >= c[ax * 2 + 1]:
				return false
		elif b0 >= c[ax * 2 + 1] or b1 <= c[ax * 2]:
			return false
	return true


## Pieces of box b outside cut box c (both [f0, f1, r0, r1, z0, z1]; b may be flat on one axis).
static func _sub_box(b: Array, c: Array) -> Array:
	if not _overlaps(b, c):
		return [b]
	var out: Array = []
	var r := b.duplicate()
	for ax in 3:
		var lo := ax * 2
		if r[lo] < c[lo]:
			var p := r.duplicate()
			p[lo + 1] = minf(r[lo + 1], c[lo])
			out.append(p)
			r[lo] = c[lo]
		if r[lo + 1] > c[lo + 1]:
			var p := r.duplicate()
			p[lo] = maxf(r[lo], c[lo + 1])
			out.append(p)
			r[lo + 1] = c[lo + 1]
	return out


static func _cut_boxes(b: Array) -> Array:
	var bs: Array = [b]
	for c: Array in _tcut:
		var nb: Array = []
		for q: Array in bs:
			nb.append_array(_sub_box(q, c))
		bs = nb
	return bs


## Tower box, clipped by the cut-away.
static func _tb(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, rp: Array, opt := {}) -> void:
	for b: Array in _cut_boxes([f0, f1, r0, r1, z0, z1]):
		if b[1] - b[0] > 0.004 and b[3] - b[2] > 0.004 and b[5] - b[4] > 0.004:
			L.bx(pt, T, b[0], b[1], b[2], b[3], b[4], b[5], rp, Vector3.ZERO, opt)


static func _in_cut(p: Vector3) -> bool:
	for c: Array in _tcut:
		if p.x > c[0] and p.x < c[1] and p.y > c[2] and p.y < c[3] and p.z > c[4] and p.z < c[5]:
			return true
	return false


## Tower line decal, clipped by the cut-away.
static func _tl(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, col: Color, nl := Vector3.ZERO) -> void:
	var segs: Array = [[a, b]]
	for c: Array in _tcut:
		var ns: Array = []
		for s: Array in segs:
			var p: Vector3 = s[0]
			var d: Vector3 = (s[1] as Vector3) - p
			var t0 := 0.0
			var t1 := 1.0
			for ax in 3:
				if absf(d[ax]) < 0.000001:
					if p[ax] <= c[ax * 2] or p[ax] >= c[ax * 2 + 1]:
						t0 = 1.0
						t1 = 0.0
				else:
					var u0: float = (c[ax * 2] - p[ax]) / d[ax]
					var u1: float = (c[ax * 2 + 1] - p[ax]) / d[ax]
					t0 = maxf(t0, minf(u0, u1))
					t1 = minf(t1, maxf(u0, u1))
			if t0 >= t1:
				ns.append(s)
				continue
			if t0 > 0.0:
				ns.append([p, p + d * t0])
			if t1 < 1.0:
				ns.append([p + d * t1, s[1]])
		segs = ns
	for s: Array in segs:
		if (s[0] as Vector3).distance_to(s[1]) > 0.02:
			M.dline(pt, T, s[0], s[1], col, nl)


## Tower flat rectangle decal (axis-aligned), clipped by the cut-away.
static func _tp(pt: Dictionary, T: Dictionary, pts: Array, col: Color, nl := Vector3.ZERO, team := false) -> void:
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := -lo
	for q: Vector3 in pts:
		lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
		hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
	var bs := _cut_boxes([lo.x, hi.x, lo.y, hi.y, lo.z, hi.z])
	if bs.size() == 1 and bs[0] == [lo.x, hi.x, lo.y, hi.y, lo.z, hi.z]:
		M.dpoly(pt, T, pts, col, nl, team)
		return
	var flat := 0 if hi.x - lo.x < 0.0001 else (1 if hi.y - lo.y < 0.0001 else 2)
	var u := (flat + 1) % 3
	var v := (flat + 2) % 3
	for b: Array in bs:
		if b[u * 2 + 1] - b[u * 2] < 0.02 or b[v * 2 + 1] - b[v * 2] < 0.02:
			continue
		var out: Array = []
		for k: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
			var w := Vector3.ZERO
			w[flat] = b[flat * 2]
			w[u] = b[u * 2 + int(k[0])]
			w[v] = b[v * 2 + int(k[1])]
			out.append(w)
		M.dpoly(pt, T, out, col, nl, team)


static func build(id: String, S: Array, T: Dictionary, a := {}) -> void:
	var i0 := S.size()
	var part := String(a.get("part", "full"))
	if id == "a_container_lab":
		_lab(S, T, part, a)
	else:
		_tower(S, T, part, a)
	var obj := int(a.get("obj", 0))
	if obj != 0:
		for q in range(i0, S.size()):
			S[q]["obj"] = obj


## Box with its r range mirrored when m < 0.
static func _bm(pt: Dictionary, T: Dictionary, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, rp: Array, m: float, opt := {}) -> void:
	if m < 0.0:
		L.bx(pt, T, f0, f1, -r1, -r0, z0, z1, rp, Vector3.ZERO, opt)
	else:
		L.bx(pt, T, f0, f1, r0, r1, z0, z1, rp, Vector3.ZERO, opt)


## Grow tray, a little shorter along f than the design (1.12 m) so it slides between the rack posts (1.18 m apart).
static func gtray(pt: Dictionary, T: Dictionary, c: Vector3, st: float) -> void:
	L.bx(pt, T, c.x - 0.56, c.x + 0.56, c.y - 0.9, c.y + 0.9, c.z, c.z + 0.07, L.rp(D.DARK))
	if st >= 0.0:
		var h := tray_h(st)
		L.bx(pt, T, c.x - 0.51, c.x + 0.51, c.y - 0.85, c.y + 0.85, c.z + 0.07, c.z + 0.07 + h, L.rp(D.SOIL if st < 0.04 else D._leaf(st)), Vector3(0.03, 0.03, 0.03), {"edge": false})
		for q in 6:
			M.dpx(pt, T, Vector3(c.x - 0.36 + (q % 3) * 0.36, c.y - 0.45 + (q / 3) * 0.9, c.z + 0.08 + h), D.LEAF_D if st >= 0.04 else D.SOIL.lightened(0.2), Vector3(0, 0, 1))


static func tray_h(st: float) -> float:
	return 0.04 + 0.26 * maxf(st, 0.0)


# ================================================================== worker poses
static func _lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var o := {}
	for k: String in ["turn", "bend", "crouch", "stride"]:
		o[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), t)
	o["hl"] = (a.get("hl", HL0) as Vector3).lerp(b.get("hl", HL0) as Vector3, t)
	o["hr"] = (a.get("hr", HR0) as Vector3).lerp(b.get("hr", HR0) as Vector3, t)
	var ha := String(a.get("hold", ""))
	var hb := String(b.get("hold", ""))
	var hold := ha if t < 0.001 else (hb if t > 0.999 else (ha if ha == hb else ""))
	if hold != "":
		o["hold"] = hold
		o["hold_fill"] = float(a.get("hold_fill", 1.0))
	if a.has("at"):
		o["at"] = (a.at as Vector3).lerp(b.at as Vector3, t)
		o["yaw"] = lerpf(float(a.yaw), float(b.yaw), t)
	return o


## Frame j of a looping job made of key poses (keys spread evenly over JF frames).
static func loop_pose(keys: Array, j: int, jf := JF) -> Dictionary:
	var n := keys.size()
	if n == 1:
		return _lerp_pose(keys[0], keys[0], 0.0)
	var x := float(posmod(j, jf)) * float(n) / float(jf)
	var ki := int(floor(x)) % n
	return _lerp_pose(keys[ki], keys[(ki + 1) % n], x - floor(x))


## Frame q of an open (not looping) sequence of keys over n frames.
static func seq_pose(keys: Array, q: int, n: int) -> Dictionary:
	var x := float(clampi(q, 0, n - 1)) * float(keys.size() - 1) / float(maxi(1, n - 1))
	var ki := mini(int(floor(x)), keys.size() - 2)
	return _lerp_pose(keys[ki], keys[ki + 1], x - float(ki))


static func _mirror(o: Dictionary, m: float) -> Dictionary:
	if m > 0.0:
		return o
	var p := o.duplicate()
	p["turn"] = float(o.get("turn", 0.0)) * m
	for k: String in ["hl", "hr"]:
		var v: Vector3 = o.get(k, HL0 if k == "hl" else HR0)
		p[k] = Vector3(v.x, v.y * m, v.z)
	return p


static func lab_keys(job: String) -> Array:
	match job:
		"plant":
			return [D.job_pose("grow", 0), {"turn": -PI * 0.5, "bend": 0.45, "hl": Vector3(0.42, -0.12, 1.0), "hr": Vector3(0.42, 0.12, 1.0), "hold": "plug"}]
		"tend":
			return [{"hl": Vector3(0.3, -0.15, 1.2), "hr": Vector3(0.38, 0.12, 1.55), "hold": "tablet"},
				{"bend": 0.1, "hl": Vector3(0.3, -0.15, 1.2), "hr": Vector3(0.4, 0.15, 1.85), "hold": "tablet"}]
		"cut":
			return [D.job_pose("grow", 1), D.job_pose("grow", 2)]
		"pack":
			return PACK
	return [{}]


static func tower_keys(job: String) -> Array:
	match job:
		"seed":
			return [D.job_pose("seed", 0), D.job_pose("seed", 1), D.job_pose("seed", 2)]
		"tend":
			return [{"hl": Vector3(0.3, -0.15, 1.2), "hr": Vector3(0.38, 0.12, 1.5), "hold": "tablet"},
				{"bend": 0.3, "hl": Vector3(0.3, -0.15, 1.15), "hr": Vector3(0.42, 0.15, 1.05), "hold": "tablet"}]
		"cut":
			return [D.job_pose("harv", 0), D.job_pose("harv", 1)]
		"pack":
			return [{"bend": 0.5, "hl": Vector3(0.42, -0.15, 0.62), "hr": Vector3(0.42, 0.15, 0.62)},
				{"turn": PI * 0.5, "bend": 0.2, "hl": Vector3(0.45, -0.15, 1.0), "hr": Vector3(0.45, 0.15, 1.0)}]
	return [{}]


## Lab grower spot of container c at view side f: [feet, yaw, mirror].
static func grow_spot(c: int, f: int) -> Array:
	var m := near_r(f)
	var rc: float = D.CR[c]
	return [Vector3(D.CF + float(grow_f[f][c]), rc + 0.68 * m, D.Z0 + 0.1), -PI * 0.5 * m, m]


## Harvest cart of container c at view side f, container-local (f, r, z).
static func cart_spot(c: int, f: int) -> Vector3:
	return Vector3(float(cart_f[f][c]), 0.7 * near_r(f), D.Z0 + 0.1)


## Pose of a Lab worker: spot "g" (grower, job plant / tend / cut / idle) or "p" (packer, pack / idle), frame j.
## Returns [feet, yaw, pose].
static func lab_worker(c: int, f: int, spot: String, job: String, j: int) -> Array:
	var rc: float = D.CR[c]
	if spot == "p":
		if job == "idle":
			return [Vector3(5.9, rc + 0.65, 0.1), PI * 1.25, {}]
		var o := loop_pose(PACK, j)
		var at: Vector3 = o.at
		return [Vector3(at.x, rc + at.y, at.z), float(o.yaw), o]
	var g := grow_spot(c, f)
	if job == "idle":
		return [g[0], g[1], {}]
	return [g[0], g[1], _mirror(loop_pose(lab_keys(job), j), float(g[2]))]


## Pose of a Tower worker in slot k (0 seeder, 1 harvester), job (or idle), frame j: [feet, yaw, pose]. The seeder
## packs at PACK_AT (facing the fill crate), else each works at its own spot facing the line.
static func tower_worker(k: int, job: String, j: int) -> Array:
	if job == "idle":
		return [TSLOT[k], PI, {}]
	if job == "pack":
		return [PACK_AT, PI * 0.5, loop_pose(tower_keys(job), j)]
	return [TSLOT[k], PI, loop_pose(tower_keys(job), j)]


static func carry_pose(q: int) -> Array:
	var o := seq_pose(CARRY, q, HM_N)
	return [o.at, float(o.yaw), o]


# ================================================================== CONTAINER GROW LAB
static func _lab(S: Array, T: Dictionary, part: String, a: Dictionary) -> void:
	var f := int(a.get("f", 0))
	var c := int(a.get("c", 0))
	var rc: float = D.CR[clampi(c, 0, 2)]
	match part:
		"full":
			D.grow_lab(S, T, {"cut": false, "crew": 0})
		"static":
			_lab_static(S, T, f, _ints(a.get("omit", [])), _ints(a.get("litc", [])))
		"lit":
			_interior(S, M.sub(T, Vector3(D.CF, rc, 0.0)), near_r(f), true, c, f)
		"cart":
			var pt := M.part(S, 1)
			var m := near_r(f)
			D.cart(pt, M.sub(T, Vector3(D.CF, rc, 0.0)), cart_spot(c, f), 0.0, [float(a.get("m", 0)) / float(NFILL - 1)])
		"stack":
			D.pallet(M.part(S, 1), T, Vector3(6.0, rc - 0.4, 0.1), -PI * 0.5, int(a.get("n", 0)))
		"jack":
			_jack(S, T, c, int(a.get("q", 0)))
		"doors":
			_store_doors(M.part(S, 1), T)
		"worker":
			var w := lab_worker(c, f, String(a.get("spot", "g")), String(a.get("job", "idle")), int(a.get("j", 0)))
			D.crew(S, T, w[0], float(w[1]), w[2])
		_:
			_lab_static(S, T, f, [], [])


## The fixed working scene: plot, the three cut-away containers (interiors dark unless litc), steps, services.
## omit: containers whose interior is left out (their lit overlay is being cut or composed).
static func _ints(v) -> Array:
	return v if v is Array else [int(v)]


static func _lab_static(S: Array, T: Dictionary, f: int, omit: Array, litc: Array) -> void:
	var m := near_r(f)
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.1, L.rp(D.CONC_D), Vector3.ZERO, {"edge": false})
	for i in 4:
		var q := -7.85 + i * 4.0
		M.dline(gr, T, Vector3(q, -7.85, 0.11), Vector3(q, 7.85, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-7.85, q, 0.11), Vector3(7.85, q, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
	for i in 3:
		var rc: float = D.CR[i]
		M.dline(gr, T, Vector3(5.1, rc - 1.25, 0.12), Vector3(7.7, rc - 1.25, 0.12), D.HAZ, Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(5.1, rc + 1.25, 0.12), Vector3(7.7, rc + 1.25, 0.12), D.HAZ, Vector3(0, 0, 1))
	M.dline(gr, T, Vector3(7.6, -6.9, 0.12), Vector3(7.6, 6.9, 0.12), D.HAZ, Vector3(0, 0, 1))
	for i in 3:
		var rc: float = D.CR[i]
		var Tc := M.sub(T, Vector3(D.CF, rc, 0.0))
		_shell(S, Tc, m)
		if not omit.has(i):
			_interior(S, Tc, m, litc.has(i), i, f)
		var pt := M.part(S, 1)
		L.bx(pt, T, D.CF + D.HL, D.CF + D.HL + 0.5, rc + 0.05, rc + 0.95, 0.0, D.Z0 - 0.02, L.rp(D.STEEL_D))
	_cold_store(S, T, f)
	var sv := M.part(S, 1)
	L.cylz(sv, T, -4.9, 5.4, 0.1, 2.3, 1.05, L.rp(D.TANK), 14)
	L.cylz(sv, T, -4.9, 5.4, 2.3, 2.45, 0.6, L.rp(D.TANK.darkened(0.2)), 10)
	for i in 3:
		M.dline(sv, T, Vector3(-4.9 + 1.06, 5.4, 0.5 + i * 0.6), Vector3(-4.9 + 0.75, 5.4 + 0.75, 0.5 + i * 0.6), D.TANK.lightened(0.2), Vector3(1, 0.7, 0))
	L.rod(sv, T, Vector3(-4.9, 4.35, 0.3), Vector3(-4.9, 2.82, 0.3), 0.06, L.rp(Color8(60, 70, 80)), 5)
	L.bx(sv, T, -2.2, 0.2, 4.8, 6.4, 0.1, 2.0, L.rp(D.A_DARK))
	for i in 6:
		M.dline(sv, T, Vector3(-2.0 + i * 0.38, 6.41, 0.4), Vector3(-2.0 + i * 0.38, 6.41, 1.7), D.DARK, Vector3(0, 1, 0))
	W._team(sv, T, -2.0, 0.0, 5.0, 6.2, 2.01)
	M.dpx(sv, T, Vector3(0.21, 5.6, 1.5), Color8(90, 220, 120), Vector3(1, 0, 0))
	L.rod(sv, T, Vector3(-1.0, 6.4, 0.3), Vector3(-1.0, 2.82, 0.3), 0.06, L.rp(D.DARK), 4)
	L.rod(sv, T, Vector3(-6.9, 7.3, 0.1), Vector3(-6.9, 7.3, 6.0), 0.07, L.rp(D.STEEL_D), 5)
	L.bx(sv, T, -7.05, -6.75, 6.7, 7.9, 6.0, 6.3, L.rp(D.DARK))
	for i in 3:
		M.dpx(sv, T, Vector3(-6.74, 6.9 + i * 0.4, 6.15), D.LAMP, Vector3(1, 0, 0))
	L.cylz(sv, T, -6.9, 7.3, 6.3, 6.5, 0.18, L.rp(D.PALE), 8)
	L.rod(sv, T, Vector3(7.75, 7.6, 0.1), Vector3(7.75, 7.6, 5.2), 0.04, L.rp(D.STEEL), 3)
	M.dpoly(sv, T, [Vector3(7.75, 7.6, 5.2), Vector3(7.75, 6.3, 5.05), Vector3(7.75, 6.3, 4.35), Vector3(7.75, 7.6, 4.5)], D.TEAMG, Vector3.ZERO, true)


## The cut-away shell of one container (local frame, door end +f): sleepers, rear bay with the climate unit, far
## long wall at -m * HW, rear bulkhead, low sills at the door end and the near side, top rail.
static func _shell(S: Array, T: Dictionary, m: float) -> void:
	var gr := M.part(S, 0)
	for f: float in [-5.6, -1.9, 1.9, 5.6]:
		L.bx(gr, T, f - 0.25, f + 0.25, -1.35, 1.35, 0.0, D.Z0, L.rp(D.CONC))
	var pt := M.part(S, 1)
	var hu: Array = L.rp(D.A_HULL)
	var hd: Array = L.rp(D.A_DARK)
	var top := D.Z0 + D.CH
	var HL: float = D.HL
	var HW: float = D.HW
	L.bx(pt, T, -HL, -5.35, -HW, HW, D.Z0, D.Z0 + 0.15, hd)
	L.bx(pt, T, -6.0, -5.4, -0.95, 0.95, D.Z0 + 0.15, D.Z0 + 2.3, L.rp(D.PALE))
	for i in 9:
		var z := D.Z0 + 0.35 + i * 0.2
		M.dline(pt, T, Vector3(-6.01, -0.85, z), Vector3(-6.01, 0.85, z), D.STEEL_D, Vector3(-1, 0, 0))
	M.dpx(pt, T, Vector3(-6.01, 0.0, D.Z0 + 1.3), D.DARK, Vector3(-1, 0, 0))
	var s := -m
	var wt := D.Z0 + WCUT                                                            # cut-away: far side wall top
	L.bx(pt, T, -HL, -HL + 0.16, s * HW - 0.08, s * HW + 0.08, D.Z0, top, hd)
	L.bx(pt, T, HL - 0.16, HL, s * HW - 0.08, s * HW + 0.08, D.Z0, wt, hd)
	L.bx(pt, T, -HL, -5.35, -HW, HW, top - 0.18, top, hu)                          # roof over the climate bay
	_bm(pt, T, -5.35, HL, -HW, -HW + 0.08, D.Z0, wt, hu, m)
	for i in 38:
		var f := -5.2 + i * 0.29
		M.dline(pt, T, Vector3(f, -m * (HW + 0.005), D.Z0 + 0.12), Vector3(f, -m * (HW + 0.005), wt - 0.06), Color8(82, 90, 82), Vector3(0, -m, 0))
	W._team_side(pt, T, -4.8, 4.8, -m * (HW + 0.01), -m, wt - 0.3, wt - 0.1)
	L.bx(pt, T, -5.43, -5.35, -HW, HW, D.Z0, top, hu)
	L.bx(pt, T, HL - 0.08, HL, -HW, 0.05, D.Z0, D.Z0 + 0.35, hu)
	L.bx(pt, T, HL - 0.08, HL, 0.95, HW, D.Z0, D.Z0 + 0.35, hu)
	_bm(pt, T, -5.35, HL, HW - 0.08, HW, D.Z0, D.Z0 + 0.35, hu, m)
	_bm(pt, T, -5.35, HL, -HW, -HW + 0.1, wt - 0.06, wt, hd, m)                     # cap on the cut wall


## Interior of one container (local frame), the walkway on the +m side: floor, white lining of the far wall, tank and
## cabinet, four rows of plant panels, LED arrays, seedling bench. lit: grow lights on, seedlings on the bench; else
## lights off and a dark shade over the open roof, near side and door end.
static func _interior(S: Array, T: Dictionary, m: float, lit: bool, c: int, vf := 0) -> void:
	var pt := M.part(S, 1)
	var Z0: float = D.Z0
	var HL: float = D.HL
	var HW: float = D.HW
	var top := Z0 + D.CH
	L.bx(pt, T, -5.35, HL - 0.08, -HW + 0.08, HW - 0.08, Z0, Z0 + 0.1, L.rp(Color8(120, 124, 118)))
	_bm(pt, T, -5.35, HL - 0.08, -HW + 0.08, -HW + 0.1, Z0 + 0.1, Z0 + WCUT - 0.06, L.rp(Color8(178, 182, 174)), m, {"edge": false})
	L.bx(pt, T, -5.3, -4.62, -1.12 if m > 0.0 else -0.2, 0.2 if m > 0.0 else 1.12, Z0 + 0.1, Z0 + 0.9, L.rp(D.WHITE))
	M.dpx(pt, T, Vector3(-4.6, -0.5 * m, Z0 + 0.6), Color8(60, 120, 170), Vector3(1, 0, 0))
	_bm(pt, T, -5.3, -5.0, 0.45, 1.1, Z0 + 0.2, Z0 + 2.1, L.rp(D.STEEL_D), m)
	M.dpx(pt, T, Vector3(-4.99, 0.8 * m, Z0 + 1.6), Color8(90, 220, 120) if lit else D.RED, Vector3(1, 0, 0))
	var st: Array = STAGES[clampi(c, 0, 2)]
	var rows := [[-1.02, int(m)], [-0.64, 0], [-0.26, 0], [0.12, 0]]
	var spans: Array = [[-4.45, 3.15]]
	var low: Array = []
	if row_cut(c, vf):
		spans = [[-4.45, ROW_CUT[0]], [ROW_CUT[1], 3.15]]
		low = ROW_CUT
	for q in 4:
		for sp: Array in spans:
			D._wall(S, T, float(rows[q][0]) * m, sp[0], sp[1], int(rows[q][1]), float(st[q]))
		if not low.is_empty():
			_wall_low(S, T, float(rows[q][0]) * m, low[0], low[1], int(rows[q][1]), float(st[q]), Z0 + ROW_CUT_Z)
	for r: float in [-0.83, -0.45, -0.07]:
		for sp: Array in spans:
			D._leds(S, T, r * m, sp[0], sp[1], lit)
	for r: float in [-1.02, -0.64, -0.26, 0.12]:
		for sp: Array in spans:
			L.rod(pt, T, Vector3(maxf(-4.5, float(sp[0]) - 0.05), r * m, Z0 + 2.45), Vector3(minf(3.2, float(sp[1]) + 0.05), r * m, Z0 + 2.45), 0.035, L.rp(D.STEEL), 4)
	var bz := Z0 + 0.88
	_bm(pt, T, 3.45, 5.75, -1.12, -0.45, bz - 0.06, bz, L.rp(D.STAIN), m)
	for f: float in [3.5, 5.7]:
		for r: float in [-1.08, -0.5]:
			L.rod(pt, T, Vector3(f, r * m, Z0 + 0.1), Vector3(f, r * m, bz - 0.06), 0.025, L.rp(D.STAIN), 4)
	_bm(pt, T, 3.5, 5.7, -1.1, -0.47, Z0 + 0.28, Z0 + 0.32, L.rp(D.STAIN), m)
	for e: Array in [[3.55, 4.55], [4.65, 5.65]]:
		var f0: float = e[0]
		var f1: float = e[1]
		_bm(pt, T, f0, f1, -1.08, -0.5, bz, bz + 0.05, L.rp(Color8(150, 156, 156)), m)
		if lit:
			D._seed_tray(pt, T, f0 + 0.05, f1 - 0.05, -1.03 if m > 0.0 else 0.55, -0.55 if m > 0.0 else 1.03, bz + 0.05, 0.6)
	_bm(pt, T, 3.6, 5.6, -1.0, -0.6, Z0 + 1.62, Z0 + 1.68, L.rp(D.LED if lit else D.LED_OFF), m)
	for f: float in [3.7, 5.5]:
		L.rod(pt, T, Vector3(f, -0.8 * m, Z0 + 1.68), Vector3(f, -0.8 * m, D.top_of()), 0.015, L.rp(D.STEEL_D), 3)
	if lit:
		M.dpoly(pt, T, [Vector3(3.55, -1.06 * m, bz + 0.12), Vector3(5.65, -1.06 * m, bz + 0.12), Vector3(5.65, -0.52 * m, bz + 0.12), Vector3(3.55, -0.52 * m, bz + 0.12)], D.GLOW, Vector3(0, 0, 1))
	# the wall cabinet over the bench hung on the far side wall, which the cut-away takes down to WCUT: left off
	L.cylz(pt, T, 5.95, -0.8 * m, Z0 + 0.1, Z0 + 1.2, 0.22, L.rp(D.WHITE), 10)
	if not lit:   # dark: a shade over the floor and the cut wall lining only, so it never dims a worker seen across it
		var zf := Z0 + 0.11
		M.dpoly(pt, T, [Vector3(-5.35, -HW, zf), Vector3(HL, -HW, zf), Vector3(HL, HW, zf), Vector3(-5.35, HW, zf)], SHADE, Vector3(0, 0, 1))
		var rf := -m * (HW - 0.11)
		M.dpoly(pt, T, [Vector3(-5.35, rf, Z0 + 0.12), Vector3(HL - 0.08, rf, Z0 + 0.12), Vector3(HL - 0.08, rf, Z0 + WCUT - 0.07), Vector3(-5.35, rf, Z0 + WCUT - 0.07)], SHADE, Vector3(0, m, 0))


## A stretch f0..f1 of a panel row cut low to top zt (design panel row, tools/art/g12_farm_models_b.gd _wall): panel,
## gutter, channel ribs and the plant channels below the cut.
static func _wall_low(S: Array, T: Dictionary, r: float, f0: float, f1: float, sides: int, st: float, zt: float) -> void:
	var pt := M.part(S, 1)
	var Z0: float = D.Z0
	L.bx(pt, T, f0, f1, r - 0.025, r + 0.025, Z0 + 0.3, zt, L.rp(D.PANEL_W), Vector3.ZERO, {"edge": false})
	L.bx(pt, T, f0, f1, r - 0.06, r + 0.06, Z0 + 0.2, Z0 + 0.3, L.rp(D.PALE.darkened(0.2)))
	L.bx(pt, T, f0, f1, r - 0.03, r + 0.03, zt - 0.03, zt, L.rp(D.PALE.darkened(0.35)))          # cut edge
	var n := maxi(1, int((f1 - f0) / 0.6))
	for i in n + 1:
		var f := f0 + i * (f1 - f0) / float(n)
		for s: float in [-1.0, 1.0]:
			M.dline(pt, T, Vector3(f, r + s * 0.027, Z0 + 0.32), Vector3(f, r + s * 0.027, zt - 0.04), D.PALE.darkened(0.25), Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		if sides != 0 and int(s) != sides:
			continue
		for k in 5:
			var z := Z0 + 0.6 + k * 0.4
			if z < zt:
				D._strip(pt, T, f0 + 0.05, f1 - 0.05, r, s, z, st)


## Jack trip of container c: the stack pallet pushed out to the lane, along it and into the cold store (frames
## 0..NJ/2-1, full pallet), then pulled back with an empty pallet (frames NJ/2..NJ-1).
static func _jack_path(c: int) -> PackedVector2Array:
	var rc: float = D.CR[c]
	var r0 := rc - 0.4
	var pts := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		var s := t * t * (3.0 - 2.0 * t)
		pts.append(Vector2(6.0 + (LANE_F - 6.0) * s, r0 + 2.0 * t))
	for i in range(1, 9):
		var th := PI * 0.5 * float(i) / 8.0
		pts.append(Vector2(LANE_F - 1.5 + 1.5 * cos(th), 4.0 + 1.5 * sin(th)))
	pts.append(Vector2(3.9, 5.5))
	return pts


static func _along(pts: PackedVector2Array, u: float) -> Array:
	var tot := 0.0
	for i in range(1, pts.size()):
		tot += pts[i].distance_to(pts[i - 1])
	var s := clampf(u, 0.0, 1.0) * tot
	var acc := 0.0
	for i in range(1, pts.size()):
		var d := pts[i].distance_to(pts[i - 1])
		if acc + d >= s or i == pts.size() - 1:
			var t := clampf((s - acc) / maxf(d, 0.0001), 0.0, 1.0)
			var p := pts[i - 1].lerp(pts[i], t)
			var dir := (pts[i] - pts[i - 1]).normalized()
			if t > 0.5 and i < pts.size() - 1:
				dir = dir.lerp((pts[i + 1] - pts[i]).normalized(), t - 0.5).normalized()
			elif t <= 0.5 and i > 1:
				dir = (pts[i - 1] - pts[i - 2]).normalized().lerp(dir, t + 0.5).normalized()
			return [p, atan2(dir.y, dir.x)]
		acc += d
	return [pts[pts.size() - 1], 0.0]


## Jack frame q of container c: {pc (pallet centre on the ground), yaw (forks along yaw, handle at -yaw), full,
## wp (worker feet), wyaw, pose}.
static func jack_state(c: int, q: int) -> Dictionary:
	var h := NJ / 2
	var out := q < h
	var u := float(q) / float(h - 1) if out else 1.0 - float(q - h) / float(h - 1)
	var pa := _along(_jack_path(c), u)
	var p: Vector2 = pa[0]
	var y: float = pa[1]
	var dir := Vector2(cos(y), sin(y))
	var wp := p - dir * 1.6
	var lift := 0.16 * clampf((6.1 - p.x) / 0.5, 0.0, 1.0) if p.y > 4.4 else 0.0   # up the cold store sill
	var st := 0.55 * sin(float(q) * PI * 0.5)
	var pose: Dictionary
	var wy := y
	if out:
		pose = {"bend": 0.25, "stride": st, "hl": Vector3(0.35, -0.14, 1.0), "hr": Vector3(0.35, 0.14, 1.0)}
	else:
		wy = y + PI
		pose = {"stride": st, "hl": Vector3(-0.3, -0.2, 0.95), "hr": Vector3(-0.3, 0.2, 0.95)}
	return {"pc": Vector3(p.x, p.y, 0.1 + lift), "yaw": y, "full": out, "wp": Vector3(wp.x, wp.y, 0.1), "wyaw": wy, "pose": pose}


static func _jack(S: Array, T: Dictionary, c: int, q: int) -> void:
	var js := jack_state(c, q)
	var pt := M.part(S, 1)
	var pc: Vector3 = js.pc
	D.jack(pt, T, pc, float(js.yaw))
	D.pallet(pt, T, pc + Vector3(0, 0, 0.1), float(js.yaw), SMAX if bool(js.full) else 0)
	D.crew(S, T, js.wp, float(js.wyaw), js.pose)


## The cold store (design D.cold_store). From side 3 it stands between the camera and container 2's packer, so there
## it is cut away like the containers: roof off and the long wall facing the Lab down to WCUT, showing its floor and
## a stored pallet; the door end, the unit end and the far long wall stay.
static func _cold_store(S: Array, T: Dictionary, f: int) -> void:
	if f != 3:
		D.cold_store(S, T, Vector3(3.2, 5.6, 0.1), false)
		return
	var pt := M.part(S, 1)
	var Tc := M.sub(T, Vector3(3.2, 5.6, 0.1))
	var wh: Array = L.rp(D.WHITE)
	var zc := 0.15 + WCUT
	L.bx(pt, Tc, -1.5, 1.5, -1.22, 1.22, 0.0, 0.15, L.rp(D.CONC))
	L.bx(pt, Tc, -1.28, 1.38, -1.1, 1.1, 0.15, 0.16, L.rp(Color8(150, 158, 160)))
	L.bx(pt, Tc, -1.4, -1.28, -1.22, 1.22, 0.15, 2.74, wh)
	L.bx(pt, Tc, 1.38, 1.5, -1.22, 1.22, 0.15, 2.74, wh)
	L.bx(pt, Tc, -1.28, 1.38, 1.1, 1.22, 0.15, 2.74, wh)
	L.bx(pt, Tc, -1.28, 1.38, -1.22, -1.1, 0.15, zc, wh)
	for i in 9:
		var fq := -1.25 + i * 0.3
		M.dline(pt, Tc, Vector3(fq, 1.225, 0.3), Vector3(fq, 1.225, 2.6), Color8(170, 172, 166), Vector3(0, 1, 0))
		M.dline(pt, Tc, Vector3(fq, -1.225, 0.3), Vector3(fq, -1.225, zc - 0.08), Color8(170, 172, 166), Vector3(0, -1, 0))
	L.bx(pt, Tc, -1.62, -1.4, -1.0, 1.0, 0.3, 2.5, L.rp(D.STEEL_D))
	for i in 6:
		M.dline(pt, Tc, Vector3(-1.625, -0.85, 0.5 + i * 0.3), Vector3(-1.625, 0.85, 0.5 + i * 0.3), D.DARK, Vector3(-1, 0, 0))
	var nf := Vector3(1, 0, 0)
	M.dline(pt, Tc, Vector3(1.505, 0.0, 0.25), Vector3(1.505, 0.0, 2.55), Color8(150, 150, 146), nf)
	for s2: float in [-1.0, 1.0]:
		M.dline(pt, Tc, Vector3(1.505, s2 * 0.5, 0.4), Vector3(1.505, s2 * 0.5, 2.4), D.STEEL_D, nf)
	M.dpoly(pt, Tc, [Vector3(1.505, -1.1, 2.6), Vector3(1.505, 1.1, 2.6), Vector3(1.505, 1.1, 2.7), Vector3(1.505, -1.1, 2.7)], D.TEAMG, nf, true)
	M.dpx(pt, Tc, Vector3(1.51, 1.0, 2.2), Color8(80, 190, 230), nf)
	D.pallet(M.part(S, 1), Tc, Vector3(-0.72, 0.1, 0.16), -PI * 0.5, SMAX)


## The cold store doors standing open (drawn while a jack is out).
static func _store_doors(pt: Dictionary, T: Dictionary) -> void:
	var Tc := M.sub(T, Vector3(3.2, 5.6, 0.1))
	M.dpoly(pt, Tc, [Vector3(1.52, -1.1, 0.25), Vector3(1.52, 1.1, 0.25), Vector3(1.52, 1.1, 2.55), Vector3(1.52, -1.1, 2.55)], Color8(30, 40, 46), Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		var lf := [Vector3(1.52, s * 1.2, 0.25), Vector3(2.3, s * 1.65, 0.25), Vector3(2.3, s * 1.65, 2.55), Vector3(1.52, s * 1.2, 2.55)]
		M.dpoly(pt, Tc, lf, D.WHITE.darkened(0.1), Vector3(0, s, 0))
		M.dpoly(pt, Tc, lf, D.WHITE.darkened(0.25), Vector3(0, -s, 0))


# ================================================================== VERTICAL GROW TOWER
static func _tower(S: Array, T: Dictionary, part: String, a: Dictionary) -> void:
	var f := int(a.get("f", 0))
	match part:
		"full":
			D.grow_tower(S, T, {"cut": false, "crew": 0})
		"static":
			_tower_static(S, T, f, bool(a.get("lit", true)), int(a.get("lobj", 0)))
		"lift":
			_lift(S, T, int(a.get("q", -1)))
		"ts", "th":
			var tp = line_tray(part, int(a.get("q", 0)))
			if tp != null:
				gtray(M.part(S, 1), T, tp[0], float(tp[1]))
		"fill":
			D.crate(M.part(S, 1), T, FILL_AT, 0.0, float(a.get("m", 0)) / float(NFILL - 1))
		"carry":
			var cp := carry_pose(int(a.get("q", 0)))
			D.crew(S, T, cp[0], float(cp[1]), cp[2])
		"stack":
			D.pallet(M.part(S, 1), T, TPAL, PI * 0.5, int(a.get("n", 0)))
		"work":
			var w := tower_worker(int(a.get("k", 0)), String(a.get("job", "idle")), int(a.get("j", 0)))
			D.crew(S, T, w[0], float(w[1]), w[2])
		_:
			_tower_static(S, T, f, true)


static func shelf_z(i: int) -> float:
	return D.TIER0 + i * D.TIERP


static func slot_fc(k: int) -> float:
	return D.TF0 + 0.3 + (k + 0.5) * 1.26


## Lift state at frame q (-1 parked): {mf, lz, trays: [[centre, stage], ...]} (trays on the carriage, in the hatch,
## moving into or out of the racks, and the two served rack places when they hold a tray).
static func lift_state(q: int) -> Dictionary:
	var mf0: float = D.TF1 - 0.95
	var fc := slot_fc(SLOT_K)
	var zh := 0.95
	var zs := shelf_z(SLOT_I)
	var trays: Array = []
	var mf := mf0
	var lz := zh
	var plus_full := false     # the +r rack place holds the seeded tray
	var minus_full := true     # the -r rack place holds the ripe tray
	if q < 0:
		return {"mf": mf, "lz": lz, "trays": [[Vector3(fc, 1.9, zs), 0.5], [Vector3(fc, -1.9, zs), 1.0]]}
	if q <= 3:
		pass
	elif q <= 5:
		var t := float(q - 3) / 2.0
		trays.append([Vector3(lerpf(0.1, mf0, t), 0.0, lerpf(0.9, zh, t)), 0.0])
	elif q <= 17:
		var s := _ss(float(q - 5) / 12.0)
		mf = lerpf(mf0, fc, s)
		lz = lerpf(zh, zs + 0.02, s)
		trays.append([Vector3(mf, 0.0, lz), 0.0])
	elif q <= 21:
		mf = fc
		lz = zs + 0.02
		var t := float(q - 17) / 4.0
		trays.append([Vector3(fc, 1.9 * t, zs + (0.02 if q < 21 else 0.0)), 0.0])
	elif q <= 25:
		mf = fc
		lz = zs + 0.02
		plus_full = true
		minus_full = false
		var t := float(q - 21) / 4.0
		trays.append([Vector3(fc, -1.9 * (1.0 - t), zs + 0.02), 1.0])
	elif q <= 37:
		plus_full = true
		minus_full = false
		var s := _ss(float(q - 25) / 12.0)
		mf = lerpf(fc, mf0, s)
		lz = lerpf(zs + 0.02, zh, s)
		trays.append([Vector3(mf, 0.0, lz), 1.0])
	else:
		plus_full = true
		minus_full = false
		var t := float(q - 37) / 2.0
		trays.append([Vector3(lerpf(mf0, 0.1, t), 0.0, lerpf(zh, 0.9, t)), 1.0])
	if plus_full:
		trays.append([Vector3(fc, 1.9, zs), 0.0])
	if minus_full:
		trays.append([Vector3(fc, -1.9, zs), 1.0])
	return {"mf": mf, "lz": lz, "trays": trays}


static func _ss(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## The moving lift (mast, drive, carriage) and its trays at frame q (-1 parked).
static func _lift(S: Array, T: Dictionary, q: int) -> void:
	var ls := lift_state(q)
	var pt := M.part(S, 1)
	var mf: float = ls.mf
	var lz: float = ls.lz
	L.bx(pt, T, mf - 1.05, mf - 0.7, -0.22, 0.22, 0.18, D.TH - 0.5, L.rp(D.HAZ))
	for i in 12:
		var z := 0.6 + i * 1.0
		M.dline(pt, T, Vector3(mf - 0.69, -0.2, z), Vector3(mf - 0.69, 0.2, z + 0.4), D.HAZ_K, Vector3(1, 0, 0))
	L.bx(pt, T, mf - 1.3, mf - 0.45, -0.4, 0.4, 0.18, 0.75, L.rp(D.A_DARK))
	L.bx(pt, T, mf - 0.7, mf + 0.65, -0.88, 0.88, lz - 0.22, lz, L.rp(D.HAZ))
	L.bx(pt, T, mf - 0.7, mf - 0.55, -0.88, 0.88, lz, lz + 0.45, L.rp(D.HAZ))
	for k in 5:
		M.dline(pt, T, Vector3(mf + 0.66, -0.8 + k * 0.38, lz - 0.21), Vector3(mf + 0.66, -0.62 + k * 0.38, lz - 0.01), D.HAZ_K, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		M.dpx(pt, T, Vector3(mf + 0.66, s * 0.85, lz + 0.05), D.AMBER, Vector3(1, 0, 0))
	for tr: Array in ls.trays:
		gtray(pt, T, tr[0], float(tr[1]))


## Tray on the hall line at lift frame q: "ts" the next tray on the seeding line, "th" the ripe tray on the harvest
## line. [centre, stage] or null when there is none on that line.
static func line_tray(kind: String, q: int) -> Variant:
	var cz := 0.9
	if kind == "ts":
		if q <= 3:
			return [Vector3(0.1, -1.55 + 1.55 * float(q) / 3.0, cz), 0.0]
		if q <= 5:
			return null
		if q <= 13:
			return [Vector3(0.1, lerpf(-5.4, -3.65, float(q - 6) / 7.0), cz), -1.0]
		if q <= 29:
			return [Vector3(0.1, -3.65, cz), -1.0 if q < 18 else 0.0]
		if q <= 37:
			return [Vector3(0.1, lerpf(-3.65, -1.55, float(q - 29) / 8.0), cz), 0.0]
		return [Vector3(0.1, -1.55, cz), 0.0]
	if q <= 3:
		return [Vector3(0.1, 1.85 * float(q + 1) / 4.0, cz), 1.0]
	if q <= 29:
		return [Vector3(0.1, 1.85, cz), 1.0 - float(q - 3) / 26.0]
	return null


## The fixed working scene of the tower: plot, tower (racks with the two served places empty, lift rails), hall with
## its near walls low for view side f, line machines, services. lit: grow lights on (running), else dark.
static func _tower_static(S: Array, T: Dictionary, f: int, lit: bool, lobj := 0) -> void:
	var TF0: float = D.TF0
	var TF1: float = D.TF1
	var TW: float = D.TW
	var TH: float = D.TH
	var HF1: float = D.HF1
	var HR0: float = D.HR0
	var HR1: float = D.HR1
	var HH: float = D.HH
	var gr := M.part(S, 0)
	L.bx(gr, T, -7.85, 7.85, -7.85, 7.85, 0.0, 0.1, L.rp(D.CONC_D), Vector3.ZERO, {"edge": false})
	for i in 4:
		var q := -7.85 + i * 4.0
		M.dline(gr, T, Vector3(q, -7.85, 0.11), Vector3(q, 7.85, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
		M.dline(gr, T, Vector3(-7.85, q, 0.11), Vector3(7.85, q, 0.11), Color8(100, 98, 92), Vector3(0, 0, 1))
	for i in 6:
		var r := 0.5 + i * 0.42
		M.dline(gr, T, Vector3(HF1 + 0.2, r, 0.12), Vector3(HF1 + 0.6, r + 0.3, 0.12), D.HAZ, Vector3(0, 0, 1))
	var tw := M.part(S, 1)
	var hu: Array = L.rp(D.A_HULL)
	var hd: Array = L.rp(D.A_DARK)
	for fq: float in [TF0, TF1]:
		for r: float in [-TW, TW]:
			L.bx(tw, T, fq - 0.18, fq + 0.18, r - 0.18, r + 0.18, 0.0, TH, hd)
	_tcut = tower_cut(f)
	_tb(tw, T, TF0 - 0.12, TF0 + 0.05, -TW, TW, 0.0, TH, hu)
	_tb(tw, T, TF0, TF1, -TW - 0.12, -TW + 0.05, 0.0, TH, hu)
	L.bx(tw, T, TF0 - 0.15, TF1 + 0.15, -TW - 0.15, TW + 0.15, TH - 0.4, TH, hu)
	_tb(tw, T, TF0, TF1, TW - 0.05, TW + 0.1, 0.0, 0.5, hu)
	# the front wall up to the hall roof, with the open hatch the trays pass through (z 0.3..1.4, r -0.95..0.95)
	_tb(tw, T, TF1 - 0.05, TF1 + 0.1, -TW, -0.95, 0.0, HH + 0.3, hu)
	_tb(tw, T, TF1 - 0.05, TF1 + 0.1, 0.95, TW, 0.0, HH + 0.3, hu)
	_tb(tw, T, TF1 - 0.05, TF1 + 0.1, -0.95, 0.95, 0.0, 0.3, hu)
	_tb(tw, T, TF1 - 0.05, TF1 + 0.1, -0.95, 0.95, 1.4, HH + 0.3, hu)
	W._team_side(tw, T, TF0 + 0.4, TF1 - 0.4, TW + 0.16, 1.0, TH - 0.35, TH - 0.08)
	for i in 12:
		var z := 1.0 + i * 1.0
		_tl(tw, T, Vector3(TF0 - 0.13, -TW + 0.2, z), Vector3(TF0 - 0.13, TW - 0.2, z), Color8(84, 92, 86), Vector3(-1, 0, 0))
		_tl(tw, T, Vector3(TF0 + 0.2, -TW - 0.13, z), Vector3(TF1 - 0.2, -TW - 0.13, z), Color8(84, 92, 86), Vector3(0, -1, 0))
	for i in 4:
		var fq := TF0 + 1.2 + i * 1.4
		_tp(tw, T, [Vector3(fq, -TW - 0.13, TH - 2.2), Vector3(fq + 0.8, -TW - 0.13, TH - 2.2), Vector3(fq + 0.8, -TW - 0.13, TH - 1.2),
			Vector3(fq, -TW - 0.13, TH - 1.2)], Color8(58, 62, 62), Vector3(0, -1, 0))
	M.dpoly(tw, T, [Vector3(TF0 - 0.13, -1.0, 0.1), Vector3(TF0 - 0.13, 0.0, 0.1), Vector3(TF0 - 0.13, 0.0, 2.2), Vector3(TF0 - 0.13, -1.0, 2.2)],
		Color8(150, 156, 150), Vector3(-1, 0, 0))
	M.dpoly(tw, T, [Vector3(TF1 + 0.16, -TW + 0.3, TH - 0.35), Vector3(TF1 + 0.16, TW - 0.3, TH - 0.35), Vector3(TF1 + 0.16, TW - 0.3, TH - 0.08),
		Vector3(TF1 + 0.16, -TW + 0.3, TH - 0.08)], D.TEAMG, Vector3(1, 0, 0), true)
	_racks(S, T, lit)
	# lift rails (the mast, drive and carriage are the moving part)
	L.bx(tw, T, TF0 + 0.25, TF1 - 0.1, -0.12, 0.12, 0.0, 0.18, L.rp(D.STEEL_D))
	L.bx(tw, T, TF0 + 0.25, TF1 - 0.1, -0.12, 0.12, TH - 0.5, TH - 0.35, L.rp(D.STEEL_D))
	var gl := M.part(S, 2)
	for i in 6:
		var fq := TF0 + i * (TF1 - TF0) / 5.0
		_tb(gl, T, fq - 0.05, fq + 0.05, TW - 0.02, TW + 0.1, 0.5, TH - 0.4, hd)
	for i in 5:
		var r := -TW + i * TW * 0.5
		_tb(gl, T, TF1 - 0.02, TF1 + 0.1, r - 0.05, r + 0.05, HH + 0.3, TH - 0.4, hd)
	for z: float in [3.3, 6.06, 8.82, 11.58]:
		_tb(gl, T, TF0, TF1, TW - 0.02, TW + 0.1, z - 0.04, z + 0.04, hd)
		if z > HH + 0.3:
			_tb(gl, T, TF1 - 0.02, TF1 + 0.1, -TW, TW, z - 0.04, z + 0.04, hd)
	_tp(gl, T, [Vector3(TF0, TW + 0.11, 0.5), Vector3(TF1, TW + 0.11, 0.5), Vector3(TF1, TW + 0.11, TH - 0.4), Vector3(TF0, TW + 0.11, TH - 0.4)], D.GLASS_T, Vector3(0, 1, 0))
	_tp(gl, T, [Vector3(TF1 + 0.11, -TW, HH + 0.3), Vector3(TF1 + 0.11, TW, HH + 0.3), Vector3(TF1 + 0.11, TW, TH - 0.4), Vector3(TF1 + 0.11, -TW, TH - 0.4)], D.GLASS_T, Vector3(1, 0, 0))
	_tl(gl, T, Vector3(TF0 + 0.2, TW + 0.12, TH - 0.6), Vector3(TF1 - 0.4, TW + 0.12, 1.0), Color(0.8, 0.9, 0.95, 0.5), Vector3(0, 1, 0))
	var rp := M.part(S, 2)
	for e: Array in [[-7.0, -4.6], [-3.9, -1.5]]:
		var f0: float = e[0]
		var f1: float = e[1]
		L.bx(rp, T, f0, f1, -2.4, 1.6, TH, TH + 1.25, L.rp(D.PALE))
		for q in 2:
			var fc := f0 + (f1 - f0) * (0.28 + q * 0.44)
			L.cylz(rp, T, fc, -0.4, TH + 1.25, TH + 1.32, 0.48, L.rp(D.STEEL_D), 12)
			M.dpx(rp, T, Vector3(fc, -0.4, TH + 1.33), D.DARK, Vector3(0, 0, 1))
		for i in 6:
			M.dline(rp, T, Vector3(f0 + 0.15, 1.61, TH + 0.2 + i * 0.17), Vector3(f1 - 0.15, 1.61, TH + 0.2 + i * 0.17), D.STEEL_D, Vector3(0, 1, 0))
	for e: Array in [[Vector3(TF0, TW, TH), Vector3(TF1, TW, TH)], [Vector3(TF1, -TW, TH), Vector3(TF1, TW, TH)]]:
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		L.rod(rp, T, p0 + Vector3(0, 0, 1.0), p1 + Vector3(0, 0, 1.0), 0.03, L.rp(D.HAZ), 4)
		for q in 5:
			var pp := p0.lerp(p1, q / 4.0)
			L.rod(rp, T, pp, pp + Vector3(0, 0, 1.0), 0.025, L.rp(D.HAZ), 3)
	L.rod(rp, T, Vector3(-1.1, 2.5, TH), Vector3(-1.1, 2.5, TH + 3.2), 0.05, L.rp(D.STEEL_D), 4)
	L.cylz(rp, T, -1.1, 2.5, TH + 3.2, TH + 3.4, 0.2, L.rp(D.PALE), 8)
	M.dpx(rp, T, Vector3(-1.1, 2.5, TH + 3.5), D.RED)
	var sv := M.part(S, 1)
	for e: Array in [[-6.4, -5.2], [-3.9, -5.2]]:
		L.cylz(sv, T, float(e[0]), float(e[1]), 0.1, 3.0, 1.05, L.rp(D.TANK), 14)
		L.cylz(sv, T, float(e[0]), float(e[1]), 3.0, 3.15, 0.6, L.rp(D.TANK.darkened(0.2)), 10)
	L.cylz(sv, T, -1.9, -4.4, 0.1, 3.2, 0.42, L.rp(D.WHITE), 10, {}, 0.3)
	M.dpoly(sv, T, [Vector3(-1.47, -4.4, 1.8), Vector3(-1.47, -4.0, 1.8), Vector3(-1.47, -4.0, 2.1), Vector3(-1.47, -4.4, 2.1)], Color8(60, 110, 170), Vector3(1, 0, 0))
	for fq: float in [-6.6, -4.6, -2.6]:
		L.bx(sv, T, fq, fq + 1.7, 4.3, 5.5, 0.1, 1.4, L.rp(D.STEEL))
		L.cylz(sv, T, fq + 0.85, 4.9, 1.4, 1.46, 0.45, L.rp(D.DARK), 10)
	L.rod(sv, T, Vector3(-1.5, 4.3, 0.9), Vector3(-1.5, TW + 0.1, 0.9), 0.08, L.rp(D.STEEL_D), 5)
	# the hall, roof off: a wall is full height on a far side and 0.5 m on a near side
	var hl := M.part(S, 1)
	var nr := near_r(f)
	var nf := near_f(f)
	L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR1, 0.0, 0.14, L.rp(Color8(176, 178, 170)))
	var zr0 := 0.5 if nr < 0.0 else HH
	var zr1 := 0.5 if nr > 0.0 else HH
	var zf1 := 0.5 if nf > 0.0 else HH
	var zb := 0.5 if nf < 0.0 else HH
	L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR0 + 0.15, 0.0, zr0, hu)
	L.bx(hl, T, TF1 + 0.1, HF1, HR1 - 0.15, HR1, 0.0, zr1, hu)
	L.bx(hl, T, HF1 - 0.15, HF1, HR0, HR1, 0.0, zf1, hu)
	L.bx(hl, T, TF1 + 0.1, TF1 + 0.25, HR0, -TW, 0.0, zb, hu)
	for e: Array in [[HF1 - 0.15, HR0], [HF1 - 0.15, HR1 - 0.15]]:
		L.bx(hl, T, float(e[0]), float(e[0]) + 0.15, float(e[1]), float(e[1]) + 0.15, 0.0, HH, hd)
	if zr0 > 1.0:
		L.bx(hl, T, TF1 + 0.1, HF1, HR0, HR0 + 0.15, HH - 0.2, HH, hd)
	if zr1 > 1.0:
		L.bx(hl, T, TF1 + 0.1, HF1, HR1 - 0.15, HR1, HH - 0.2, HH, hd)
	if zf1 > 1.0:
		L.bx(hl, T, HF1 - 0.15, HF1, HR0, HR1, HH - 0.2, HH, hd)
	var i0 := S.size()
	_hall_line(S, T, lit)
	_tcut = []
	if lobj != 0:   # the hall line tagged as one object (visibility count)
		for q in range(i0, S.size()):
			S[q]["obj"] = lobj
	var ap := M.part(S, 1)
	L.rod(ap, T, Vector3(7.5, -7.4, 0.1), Vector3(7.5, -7.4, 5.2), 0.04, L.rp(D.STEEL), 3)
	M.dpoly(ap, T, [Vector3(7.5, -7.4, 5.2), Vector3(7.5, -6.1, 5.05), Vector3(7.5, -6.1, 4.35), Vector3(7.5, -7.4, 4.5)], D.TEAMG, Vector3.ZERO, true)


## Racks: NT shelves a side, trays at every stage except the two places the lift serves (moving part).
static func _racks(S: Array, T: Dictionary, lit: bool) -> void:
	for s: int in [-1, 1]:
		var pt := M.part(S, 1)
		var r0 := 0.95 if s > 0 else -2.85
		var r1 := 2.85 if s > 0 else -0.95
		for k in 6:
			var fq: float = D.TF0 + 0.3 + k * 1.26
			for r: float in [r0, r1]:
				_tb(pt, T, fq - 0.04, fq + 0.04, r - 0.04, r + 0.04, 0.0, D.TH - 0.4, L.rp(D.STEEL_D))
		for i in D.NT:
			var z := shelf_z(i)
			_tb(pt, T, D.TF0 + 0.26, D.TF1 - 0.16, r0, r1, z - 0.05, z, L.rp(D.STEEL_D))
			_tb(pt, T, D.TF0 + 0.3, D.TF1 - 0.2, r0 + 0.1, r1 - 0.1, z - 0.1, z - 0.05, L.rp(D.LED if lit else D.LED_OFF), {"edge": false})
			for k in 5:
				if i == SLOT_I and k == SLOT_K:
					continue
				if _in_cut(Vector3(slot_fc(k), (r0 + r1) * 0.5, z + 0.05)):
					continue
				gtray(pt, T, Vector3(slot_fc(k), (r0 + r1) * 0.5, z), D._stage(i, k, s))
			if lit and i < D.NT - 1:
				var zt := z + D.TIERP - 0.1
				var ro := r1 + 0.02 if s > 0 else r0 - 0.02
				_tp(pt, T, [Vector3(D.TF0 + 0.3, ro, z + 0.07), Vector3(D.TF1 - 0.2, ro, z + 0.07), Vector3(D.TF1 - 0.2, ro, zt),
					Vector3(D.TF0 + 0.3, ro, zt)], D.GLOW, Vector3(0, s, 0))
				_tp(pt, T, [Vector3(D.TF1 - 0.18, r0, z + 0.07), Vector3(D.TF1 - 0.18, r1, z + 0.07), Vector3(D.TF1 - 0.18, r1, zt),
					Vector3(D.TF1 - 0.18, r0, zt)], D.GLOW, Vector3(1, 0, 0))


## The hall line without its moving trays, crates and the packing pallet (overlays): transfer table, seeding line
## with the magazine and seeder, harvest line with the cutter, empty crate stack, control panel, seed sacks.
static func _hall_line(S: Array, T: Dictionary, run: bool) -> void:
	var pt := M.part(S, 1)
	var TF1: float = D.TF1
	var cz := 0.9
	_tp(pt, T, [Vector3(TF1 + 0.11, -0.95, 0.3), Vector3(TF1 + 0.11, 0.95, 0.3), Vector3(TF1 + 0.11, 0.95, 1.4), Vector3(TF1 + 0.11, -0.95, 1.4)], Color8(30, 34, 36), Vector3(1, 0, 0))
	L.bx(pt, T, TF1 + 0.12, 0.75, -0.95, 0.95, cz - 0.15, cz, L.rp(D.STEEL))
	for i in 6:
		M.dline(pt, T, Vector3(TF1 + 0.2 + i * 0.2, -0.9, cz + 0.01), Vector3(TF1 + 0.2 + i * 0.2, 0.9, cz + 0.01), D.STEEL_D, Vector3(0, 0, 1))
	for e: Array in [[-6.3, -0.95], [0.95, 2.75]]:
		var r0: float = e[0]
		var r1: float = e[1]
		L.bx(pt, T, -0.45, 0.65, r0, r1, cz - 0.12, cz, L.rp(D.STEEL))
		for q in int((r1 - r0) / 0.25):
			M.dline(pt, T, Vector3(-0.42, r0 + 0.12 + q * 0.25, cz + 0.01), Vector3(0.62, r0 + 0.12 + q * 0.25, cz + 0.01), D.STEEL_D, Vector3(0, 0, 1))
		for r: float in [r0 + 0.2, (r0 + r1) * 0.5, r1 - 0.2]:
			for fq: float in [-0.4, 0.6]:
				L.rod(pt, T, Vector3(fq, r, 0.14), Vector3(fq, r, cz - 0.12), 0.03, L.rp(D.STEEL_D), 4)
	L.bx(pt, T, -0.45, 0.65, -6.4, -6.3, 0.14, cz, L.rp(D.STEEL_D))
	for i in range(1, 6):
		L.bx(pt, T, -0.4, 0.6, -6.25, -4.6, cz + i * 0.08, cz + i * 0.08 + 0.06, L.rp(D.DARK))
	for fq: float in [-0.5, 0.7]:
		for r: float in [-6.3, -4.55]:
			L.rod(pt, T, Vector3(fq, r, cz), Vector3(fq, r, cz + 0.6), 0.025, L.rp(D.STEEL_D), 3)
	for fq: float in [-0.55, 0.75]:
		for r: float in [-4.25, -3.05]:
			L.rod(pt, T, Vector3(fq, r, 0.14), Vector3(fq, r, 2.0), 0.04, L.rp(D.A_DARK), 4)
	L.bx(pt, T, -0.6, 0.8, -4.3, -3.0, 1.95, 2.05, L.rp(D.A_DARK))
	L.bx(pt, T, -0.35, 0.55, -4.1, -3.2, 1.45, 2.5, L.rp(D.PALE), Vector3(0.0, 0.0, -0.12))
	for q in 4:
		L.rod(pt, T, Vector3(0.1, -3.95 + q * 0.2, 1.45), Vector3(0.1, -3.95 + q * 0.2, 1.08), 0.015, L.rp(D.STEEL), 3)
	L.bx(pt, T, -0.66, 0.86, 1.25, 2.05, cz + 0.42, cz + 0.95, L.rp(D.STAIN))
	for fq: float in [-0.62, 0.82]:
		L.bx(pt, T, fq - 0.04, fq + 0.04, 1.3, 2.0, 0.14, cz + 0.42, L.rp(D.STAIN))
	M.dpoly(pt, T, [Vector3(0.87, 1.3, cz + 0.42), Vector3(0.87, 2.0, cz + 0.42), Vector3(0.87, 2.0, cz + 0.5), Vector3(0.87, 1.3, cz + 0.5)], D.HAZ, Vector3(1, 0, 0))
	for i in 4:
		D.crate(pt, T, Vector3(2.6, -0.6, 0.14 + i * 0.29), 0.0, 0.0)
	L.bx(pt, T, 1.6, 2.2, D.HR0 + 0.16, D.HR0 + 0.5, 0.14, 1.9, L.rp(D.STEEL_D))
	M.dpx(pt, T, Vector3(1.9, D.HR0 + 0.51, 1.5), Color8(90, 220, 120) if run else D.RED, Vector3(0, 1, 0))
	for i in 3:
		L.bx(pt, M.sub(T, Vector3(2.9, -5.6, 0.14 + i * 0.25)), -0.4, 0.4, -0.28, 0.28, 0.0, 0.24, L.rp(D.SACK))


# ================================================================== clearance and motion checks
## Obstacle boxes [f0, f1, r0, r1, z0, z1, name] and moving sample points [point, radius, name].
static func _ob(o: Array, f0: float, f1: float, r0: float, r1: float, z0: float, z1: float, n: String) -> void:
	o.append([minf(f0, f1), maxf(f0, f1), minf(r0, r1), maxf(r0, r1), minf(z0, z1), maxf(z0, z1), n])


static func _box_pts(out: Array, c: Vector3, yaw: float, hx: float, hy: float, z0: float, z1: float, n: String, step := 0.1) -> void:
	var ca := cos(yaw)
	var sa := sin(yaw)
	var nx := maxi(1, int(ceil(hx * 2.0 / step)))
	var ny := maxi(1, int(ceil(hy * 2.0 / step)))
	var nz := maxi(1, int(ceil((z1 - z0) / step)))
	for ix in nx + 1:
		for iy in ny + 1:
			for iz in nz + 1:
				var edge := ix == 0 or ix == nx or iy == 0 or iy == ny or iz == 0 or iz == nz
				if not edge:
					continue
				var x := -hx + 2.0 * hx * ix / nx
				var y := -hy + 2.0 * hy * iy / ny
				var z := z0 + (z1 - z0) * iz / nz
				out.append([Vector3(c.x + x * ca - y * sa, c.y + x * sa + y * ca, z), 0.0, n])


static func _crew_pts(out: Array, p: Vector3, yaw: float, j: Dictionary, n: String) -> void:
	var y := yaw + float(j.get("turn", 0.0))
	var fw := Vector3(cos(y), sin(y), 0)
	var sd := Vector3(-sin(y), cos(y), 0)
	var up := Vector3(0, 0, 1)
	var bend := float(j.get("bend", 0.0))
	var crouch := float(j.get("crouch", 0.0))
	var hip := p + up * (0.92 - 0.34 * crouch) - fw * (0.08 * bend + 0.1 * crouch)
	var sp := up * cos(bend * 1.1) + fw * sin(bend * 1.1)
	var chest := hip + sp * 0.5
	for i in 5:
		out.append([hip.lerp(chest + sp * 0.3, i / 4.0), 0.17, n + " body"])
	for s: float in [-1.0, 1.0]:
		out.append([p + sd * 0.12 * s + up * 0.14, 0.08, n + " foot"])
	var a0: Vector3 = j.get("hl", HL0)
	var a1: Vector3 = j.get("hr", HR0)
	var mid := Vector3.ZERO
	for i in 2:
		var a: Vector3 = a0 if i == 0 else a1
		var hd := p + fw * a.x + sd * a.y + up * a.z
		var sh := chest - sp * 0.03 + sd * 0.2 * (-1.0 if i == 0 else 1.0)
		if sh.distance_to(hd) > 0.68:
			hd = sh + (hd - sh).normalized() * 0.68
		out.append([hd, 0.04, n + " hand"])
		mid += hd * 0.5
	if String(j.get("hold", "")) == "crate":
		_box_pts(out, mid - up * 0.12 + fw * 0.12, y + PI * 0.5, 0.3, 0.2, mid.z - 0.12, mid.z + 0.16, n + " crate", 0.15)


static func _gap(pt: Vector3, rad: float, o: Array) -> float:
	var dx := maxf(maxf(float(o[0]) - pt.x, pt.x - float(o[1])), 0.0)
	var dy := maxf(maxf(float(o[2]) - pt.y, pt.y - float(o[3])), 0.0)
	var dz := maxf(maxf(float(o[4]) - pt.z, pt.z - float(o[5])), 0.0)
	var d := sqrt(dx * dx + dy * dy + dz * dz)
	if d > 0.0:
		return d - rad
	var pen := minf(minf(minf(pt.x - float(o[0]), float(o[1]) - pt.x), minf(pt.y - float(o[2]), float(o[3]) - pt.y)), minf(pt.z - float(o[4]), float(o[5]) - pt.z))
	return -pen - rad


static func _lab_obs(f: int, stacks: int) -> Array:
	var o: Array = []
	var m := near_r(f)
	for i in 3:
		var rc: float = D.CR[i]
		var x0: float = D.CF
		var HW: float = D.HW
		var Z0: float = D.Z0
		var top := Z0 + D.CH
		_ob(o, x0 - 5.35, x0 + D.HL, rc - HW, rc + HW, 0.0, Z0 + 0.1, "c%d floor" % i)
		_ob(o, x0 - 5.35, x0 + D.HL, rc - m * HW, rc - m * (HW - 0.1), Z0, Z0 + WCUT, "c%d far wall" % i)
		_ob(o, x0 - 6.1, x0 - 5.35, rc - HW, rc + HW, 0.0, top, "c%d rear" % i)
		_ob(o, x0 + D.HL - 0.08, x0 + D.HL, rc - HW, rc + 0.05, 0.0, Z0 + 0.35, "c%d door sill" % i)
		_ob(o, x0 + D.HL - 0.08, x0 + D.HL, rc + 0.95, rc + HW, 0.0, Z0 + 0.35, "c%d door sill" % i)
		_ob(o, x0 - 5.35, x0 + D.HL, rc + m * (HW - 0.08), rc + m * HW, 0.0, Z0 + 0.35, "c%d near sill" % i)
		for r: float in [-1.02, -0.64, -0.26, 0.12]:
			_ob(o, x0 - 4.45, x0 + 3.15, rc + r * m - 0.03, rc + r * m + 0.03, Z0 + 0.2, Z0 + 2.45, "c%d panel row" % i)
		for r: float in [-0.83, -0.45, -0.07]:
			_ob(o, x0 - 4.45, x0 + 3.15, rc + r * m - 0.02, rc + r * m + 0.02, Z0 + 0.35, Z0 + 2.5, "c%d LEDs" % i)
		_ob(o, x0 + 3.45, x0 + 5.75, rc - 1.12 * m, rc - 0.45 * m, 0.0, Z0 + 0.88, "c%d bench" % i)
		var cf := float(cart_f[f][i])
		_ob(o, x0 + cf - 0.4, x0 + cf + 0.4, rc + 0.45 * m, rc + 0.95 * m, 0.0, Z0 + 1.1, "c%d cart" % i)
		_ob(o, x0 - 5.3, x0 - 5.0, rc + 0.45 * m, rc + 1.1 * m, 0.0, Z0 + 2.1, "c%d rear cabinet" % i)
		_ob(o, x0 - 5.3, x0 - 4.62, rc - 1.12 * m, rc + 0.2 * m, 0.0, Z0 + 0.9, "c%d rear tank" % i)
		_ob(o, x0 + 5.73, x0 + 6.17, rc - 0.58 * m, rc - 1.02 * m, 0.0, Z0 + 1.2, "c%d tank" % i)
		_ob(o, x0 + D.HL, x0 + D.HL + 0.5, rc + 0.05, rc + 0.95, 0.0, Z0 - 0.02, "c%d step" % i)
		if stacks >= 0:
			_ob(o, 5.6, 6.4, rc - 1.0, rc + 0.2, 0.0, 0.28 + 0.29 * ceilf(float(stacks) / 4.0), "c%d stack" % i)
	_ob(o, 1.58, 4.7, 4.38, 6.82, 0.0, 2.84, "cold store")
	_ob(o, -5.95, -3.85, 4.35, 6.45, 0.0, 2.45, "water tank")
	_ob(o, -2.2, 0.2, 4.8, 6.4, 0.0, 2.0, "cabinet")
	_ob(o, 7.7, 7.8, 7.55, 7.65, 0.0, 5.2, "flag")
	return o


static func _tower_obs(f: int) -> Array:
	var o: Array = []
	var TF0: float = D.TF0
	var TF1: float = D.TF1
	var TW: float = D.TW
	var TH: float = D.TH
	_ob(o, TF0 - 0.12, TF0 + 0.05, -TW, TW, 0.0, TH, "back wall")
	_ob(o, TF0, TF1, -TW - 0.12, -TW + 0.05, 0.0, TH, "far wall")
	_ob(o, TF0, TF1, TW - 0.05, TW + 0.1, 0.0, TH, "glass side")
	_ob(o, TF1 - 0.05, TF1 + 0.1, -TW, -0.95, 0.0, TH, "front wall")
	_ob(o, TF1 - 0.05, TF1 + 0.1, 0.95, TW, 0.0, TH, "front wall")
	_ob(o, TF1 - 0.05, TF1 + 0.1, -0.95, 0.95, 0.0, 0.3, "hatch sill")
	_ob(o, TF1 - 0.05, TF1 + 0.1, -0.95, 0.95, 1.4, TH, "hatch lintel")
	_ob(o, TF0, TF1, -TW, TW, TH - 0.5, TH, "ceiling rail")
	_ob(o, TF0, TF1, -0.12, 0.12, 0.0, 0.18, "floor rail")
	for s: int in [-1, 1]:
		var r0 := 0.95 if s > 0 else -2.85
		var r1 := 2.85 if s > 0 else -0.95
		for k in 6:
			var fq: float = TF0 + 0.3 + k * 1.26
			for r: float in [r0, r1]:
				_ob(o, fq - 0.04, fq + 0.04, r - 0.04, r + 0.04, 0.0, TH - 0.4, "rack post")
		for i in D.NT:
			var z := shelf_z(i)
			_ob(o, TF0 + 0.26, TF1 - 0.16, r0, r1, z - 0.1, z, "shelf %d" % i)
			for k in 5:
				if i == SLOT_I and k == SLOT_K:
					continue
				var fc := slot_fc(k)
				_ob(o, fc - 0.56, fc + 0.56, (r0 + r1) * 0.5 - 0.9, (r0 + r1) * 0.5 + 0.9, z, z + 0.07 + tray_h(D._stage(i, k, s)), "rack tray")
	var cz := 0.9
	_ob(o, TF1 + 0.12, 0.75, -0.95, 0.95, cz - 0.15, cz, "transfer table")
	_ob(o, -0.45, 0.65, -6.3, -0.95, cz - 0.12, cz, "seeding conveyor")
	_ob(o, -0.45, 0.65, 0.95, 2.75, cz - 0.12, cz, "harvest conveyor")
	for fq: float in [-0.5, 0.7]:
		for r: float in [-6.3, -4.55]:
			_ob(o, fq - 0.025, fq + 0.025, r - 0.025, r + 0.025, cz, cz + 0.6, "magazine post")
	for fq: float in [-0.55, 0.75]:
		for r: float in [-4.25, -3.05]:
			_ob(o, fq - 0.04, fq + 0.04, r - 0.04, r + 0.04, 0.14, 2.0, "seeder leg")
	_ob(o, -0.35, 0.55, -4.1, -3.2, 1.45, 2.5, "hopper")
	_ob(o, 0.085, 0.115, -3.97, -3.33, 1.08, 1.45, "drop tubes")
	_ob(o, -0.66, 0.86, 1.25, 2.05, cz + 0.42, cz + 0.95, "cutter hood")
	for fq: float in [-0.62, 0.82]:
		_ob(o, fq - 0.04, fq + 0.04, 1.3, 2.0, 0.14, cz + 0.42, "cutter leg")
	_ob(o, 2.3, 2.9, -0.8, -0.4, 0.14, 1.3, "empty crates")
	_ob(o, TPAL.x - 0.4, TPAL.x + 0.4, TPAL.y - 0.6, TPAL.y + 0.6, 0.0, TPAL.z + 0.14 + 0.29 * 4.0, "packing stack")
	_ob(o, D.HF1 - 0.15, D.HF1, D.HR0, D.HR1, 0.0, 0.5, "hall front wall")
	_ob(o, TF1 + 0.1, D.HF1, D.HR1 - 0.15, D.HR1, 0.0, 0.5, "hall side wall")
	_ob(o, 1.6, 2.2, D.HR0 + 0.16, D.HR0 + 0.5, 0.0, 1.9, "control panel")
	return o


## Every moving part against the fixed scene and the other moving parts of the same frame. Returns {worst, at, fail,
## lines, n} (n = sample tests).
static func clear(id: String) -> Dictionary:
	var res := {"worst": 1e9, "at": "", "fail": 0, "lines": [], "n": 0}
	if id == "a_container_lab":
		for f in 4:
			var full := _lab_obs(f, SMAX)
			for c in 3:
				for job: String in LAB_JOBS + ["idle"]:
					for j in JF:
						var pts: Array = []
						var w := lab_worker(c, f, "g", job, j)
						_crew_pts(pts, w[0], float(w[1]), w[2], "grower %d %s" % [c, job])
						_test(res, pts, full, "side %d frame %d" % [f, j], ["c%d panel row" % c, "c%d LEDs" % c])
				for j in JF:
					var pts: Array = []
					var w := lab_worker(c, f, "p", "pack", j)
					_crew_pts(pts, w[0], float(w[1]), w[2], "packer %d" % c)
					_test(res, pts, full, "side %d frame %d" % [f, j], ["c%d stack" % c])
			if f > 0:
				continue
			for c in 3:
				var others := _lab_obs(0, SMAX).filter(func(o): return String(o[6]) != "c%d stack" % c)
				for q in NJ:
					var js := jack_state(c, q)
					var pts: Array = []
					var pc: Vector3 = js.pc
					_box_pts(pts, pc, float(js.yaw), 0.6, 0.4, pc.z + 0.1, pc.z + 0.24 + (0.29 * 2.0 if bool(js.full) else 0.0), "pallet %d" % c, 0.15)
					_box_pts(pts, pc, float(js.yaw), 0.85, 0.3, pc.z + 0.02, pc.z + 0.25, "jack %d" % c, 0.15)
					_crew_pts(pts, js.wp, float(js.wyaw), js.pose, "jack driver %d" % c)
					var obs := others
					if pc.x < 5.4 and pc.y > 4.4:   # entering the cold store: its walls, roof and floor count, not its door
						obs = others.filter(func(o): return String(o[6]) != "cold store")
						for e: Array in [[1.58, 4.7, 4.38, 4.5], [1.58, 4.7, 6.7, 6.82], [1.58, 1.7, 4.38, 6.82]]:
							_ob(obs, float(e[0]), float(e[1]), float(e[2]), float(e[3]), 0.0, 2.84, "cold store wall")
						_ob(obs, 1.58, 4.7, 4.38, 6.82, 2.64, 2.84, "cold store roof")
						_ob(obs, 1.58, 4.7, 4.38, 6.82, 0.1, 0.25, "cold store floor")
					_test(res, pts, obs, "jack frame %d" % q, [])
	else:
		var obs := _tower_obs(0)
		for q in range(-1, NFL):
			var ls := lift_state(q)
			var pts: Array = []
			var mf: float = ls.mf
			var lz: float = ls.lz
			_box_pts(pts, Vector3(mf - 0.875, 0.0, 0), 0.0, 0.175, 0.22, 0.19, D.TH - 0.51, "mast", 0.2)
			_box_pts(pts, Vector3(mf - 0.875, 0.0, 0), 0.0, 0.425, 0.4, 0.19, 0.75, "drive", 0.15)
			_box_pts(pts, Vector3(mf - 0.025, 0.0, 0), 0.0, 0.675, 0.88, lz - 0.22, lz + 0.45, "carriage", 0.15)
			var own: Array = []
			for tr: Array in ls.trays:
				var c: Vector3 = tr[0]
				var on_rack := absf(c.y) > 1.85 and absf(c.z - shelf_z(SLOT_I)) < 0.001
				if on_rack:
					continue
				_box_pts(pts, c, 0.0, 0.56, 0.9, c.z + 0.005, c.z + 0.07 + tray_h(float(tr[1])), "tray", 0.15)
			for kind: String in ["ts", "th"]:
				var lt = line_tray(kind, q)
				if lt == null:
					continue
				var c: Vector3 = lt[0]
				_box_pts(own, c, 0.0, 0.56, 0.9, c.z + 0.005, c.z + 0.07 + tray_h(float(lt[1])), kind, 0.15)
			# lift and its trays vs the scene; the line trays vs the scene and each other
			_test(res, pts, obs, "lift frame %d" % q, [])
			_test(res, own, obs, "line frame %d" % q, [])
			var ts = line_tray("ts", q)
			var th = line_tray("th", q)
			if ts != null and th != null:
				var b: Vector3 = th[0]
				var tb: Array = []
				_ob(tb, b.x - 0.56, b.x + 0.56, b.y - 0.9, b.y + 0.9, b.z, b.z + 0.4, "harvest tray")
				var sp: Array = []
				var a: Vector3 = ts[0]
				_box_pts(sp, a, 0.0, 0.56, 0.9, a.z + 0.005, a.z + 0.1, "seed tray", 0.15)
				_test(res, sp, tb, "line frame %d" % q, [])
		for k in 2:
			for job: String in TOWER_SLOT_JOBS[k] + ["idle"]:
				for j in JF:
					var pts: Array = []
					var w := tower_worker(k, job, j)
					_crew_pts(pts, w[0], float(w[1]), w[2], "worker %d %s" % [k, job])
					_test(res, pts, obs, "frame %d" % j, ["seeding conveyor", "harvest conveyor", "transfer table"])
		for q in HM_N:
			var pts: Array = []
			var cp := carry_pose(q)
			_crew_pts(pts, cp[0], float(cp[1]), cp[2], "harvester carrying")
			_test(res, pts, obs.filter(func(o): return String(o[6]) != "packing stack"), "carry frame %d" % q, [])
	return res


## Hands may touch what the worker works on (skip lists the obstacle names a hand or held crate may reach).
static func _test(res: Dictionary, pts: Array, obs: Array, where: String, skip: Array) -> void:
	for p: Array in pts:
		var nm := String(p[2])
		var handy := nm.ends_with(" hand") or nm.ends_with(" crate")
		for o: Array in obs:
			if handy and skip.has(String(o[6])):
				continue
			res.n = int(res.n) + 1
			var g := _gap(p[0], float(p[1]), o)
			if g < float(res.worst):
				res.worst = g
				res.at = "%s v %s, %s" % [nm, o[6], where]
			if g < -0.01:
				res.fail = int(res.fail) + 1
				var key := "%s|%s|%s" % [nm, o[6], where]
				if res.has(key):
					continue
				res[key] = true
				if (res.lines as Array).size() < 30:
					(res.lines as Array).append("FARM12B_CONTACT %s v %s gap %.3f %s" % [nm, o[6], g, where])


## Largest step between consecutive frames: lift carriage and trays (m), jack pallet (m), worker hands (m), worker
## turn (deg). Limits 1.25 m (machines), 0.45 m (hands), 50 deg.
static func motion(id: String) -> Dictionary:
	var mach := 0.0
	var hand := 0.0
	var turn := 0.0
	var hand_at := ""
	if id == "a_container_lab":
		for c in 3:
			for q in NJ:
				var a := jack_state(c, q)
				var b := jack_state(c, (q + 1) % NJ)
				if q != NJ / 2 - 1 and q != NJ - 1:
					mach = maxf(mach, (a.pc as Vector3).distance_to(b.pc))
			for f in 4:
				for job: String in LAB_JOBS:
					for j in JF:
						var r := _step(lab_worker(c, f, "g", job, j), lab_worker(c, f, "g", job, j + 1))
						if r[0] > hand:
							hand_at = "grower %s frame %d" % [job, j]
						hand = maxf(hand, r[0])
						turn = maxf(turn, r[1])
				for j in JF:
					var r := _step(lab_worker(c, f, "p", "pack", j), lab_worker(c, f, "p", "pack", j + 1))
					if r[0] > hand:
						hand_at = "packer frame %d" % j
					hand = maxf(hand, r[0])
					turn = maxf(turn, r[1])
	else:
		for q in NFL:
			var a := lift_state(q)
			var b := lift_state((q + 1) % NFL)
			mach = maxf(mach, Vector2(float(a.mf), float(a.lz)).distance_to(Vector2(float(b.mf), float(b.lz))))
			for kind: String in ["ts", "th"]:
				var x = line_tray(kind, q)
				var y = line_tray(kind, (q + 1) % NFL)
				if x != null and y != null:
					mach = maxf(mach, (x[0] as Vector3).distance_to(y[0]))
		for k in 2:
			for job: String in TOWER_SLOT_JOBS[k]:
				for j in JF:
					var r := _step(tower_worker(k, job, j), tower_worker(k, job, j + 1))
					if r[0] > hand:
						hand_at = "tower %d %s frame %d" % [k, job, j]
					hand = maxf(hand, r[0])
					turn = maxf(turn, r[1])
		for q in HM_N - 1:
			var r := _step(carry_pose(q), carry_pose(q + 1))
			if r[0] > hand:
				hand_at = "carry frame %d" % q
			hand = maxf(hand, r[0])
			turn = maxf(turn, r[1])
	var fail := (1 if mach > 1.25 else 0) + (1 if hand > 0.45 else 0) + (1 if turn > 50.0 else 0)
	return {"mach": mach, "hand": hand, "hand_at": hand_at, "turn": turn, "fail": fail}


static func _step(a: Array, b: Array) -> Array:
	var pa: Array = []
	var pb: Array = []
	_crew_pts(pa, a[0], float(a[1]), a[2], "a")
	_crew_pts(pb, b[0], float(b[1]), b[2], "b")
	var h := 0.0
	for i in pa.size():
		if String(pa[i][2]).ends_with("hand") and i < pb.size():
			h = maxf(h, (pa[i][0] as Vector3).distance_to(pb[i][0]))
	var ya := float(a[1]) + float((a[2] as Dictionary).get("turn", 0.0))
	var yb := float(b[1]) + float((b[2] as Dictionary).get("turn", 0.0))
	return [h, absf(rad_to_deg(angle_difference(ya, yb)))]
