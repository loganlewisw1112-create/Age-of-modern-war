extends RefCounted
## G13 slice 8 LOG-05-R: how the maglev terminal ties into the bunker's lifts (owner interview 2026-12-10):
##   - the main UNDERSTRIKE lift keeps its fixed shaft at floor tiles 1-4 x 1-4 (sim/systems/understrike_floor11.gd:
##     LIFT = Rect2i(1, 1, 4, 4), landing at tile (5.6, 3.0); 3 light or 2 heavy vehicles + 8 infantry a trip). Here
##     it sits at the head of the service island; its doors open onto the lift plaza;
##   - the terminal's own freight lift and personnel lift stand beside it in one lift core, on the same plaza;
##   - the terminal has its own weapons lift room behind a blast door, with its own linear-motor lift in its own shaft
##     down to a second landing at the deep stores loading station (AIR-11); ammo pallets reach it on an overhead
##     conveyor from the supply bays, spent racks come back up.
## Metre-scale models on the project kit; f along the tracks, r across, z up; floor level is G.DECK. Proposals only.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const G = preload("res://tools/art/g13_maglev_models.gd")
const SV = preload("res://tools/art/g13_maglev_service.gd")
const V = preload("res://tools/art/g12_roster_models_veh.gd")

const CONC := Color8(118, 116, 106)
const CONC_D := Color8(84, 84, 78)
const PIT := Color8(30, 32, 30)
const LM_RED := G.COIL_ON              # linear-motor stator stripes (the maglev family's red)

# main lift footprint, metres (tiles 1..4 x 1..4 at 4 m a tile)
const ML_F0 := 4.0
const ML_F1 := 20.0
const ML_R0 := 4.0
const ML_R1 := 20.0


static func _haz(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, n: int, nl: Vector3) -> void:
	G._haz(pt, T, a, b, n, nl)


## Main UNDERSTRIKE lift: a 16 x 16 m concrete shaft at its fixed tiles; the far and side walls stand 6 m above the
## floor, the near side is a low parapet (cutaway) and the doors face the lift plaza (+f). plat = platform height
## above the floor (0 = at this floor, negative = gone down the shaft); doors 0..1 open; load = [[f, r, yaw], ...]
## vehicles on the platform (lift-local f, r from the shaft corner).
static func main_lift(S: Array, T: Dictionary, plat := 0.0, doors := 1.0, load := [], people := []) -> void:
	var f0 := ML_F0
	var f1 := ML_F1
	var r0 := ML_R0
	var r1 := ML_R1
	var z := G.DECK
	var cw: Array = L.rp(CONC)
	var pp := M.part(S, -1.6)
	L.bx(pp, T, f0 + 0.6, f1 - 0.6, r0 + 0.6, r1 - 0.6, -5.4, -5.0, L.rp(PIT))          # shaft (drawn 5 m deep; it carries on down)
	for q in [[f0, f0 + 0.6, r0, r1], [f0, f1, r0, r0 + 0.6], [f0, f1, r1 - 0.6, r1]]:   # shaft lining below the floor
		L.bx(pp, T, q[0], q[1], q[2], q[3], -5.0, z, L.rp(PIT))
	var wp := M.part(S, -0.2)
	L.bx(wp, T, f0, f0 + 0.6, r0, r1, z, z + 6.0, cw)                                    # back wall
	L.bx(wp, T, f0, f1, r0, r0 + 0.6, z, z + 6.0, cw)                                    # far side wall
	L.bx(wp, T, f0, f1, r1 - 0.6, r1, z, z + 1.2, cw)                                    # near parapet (cutaway)
	_haz(wp, T, Vector3(f0, r1 + 0.01, z + 1.0), Vector3(f1, r1 + 0.01, z + 1.0), 20, Vector3(0, 1, 0))
	for k in 5:   # vertical guide rails in the shaft corners and mid-walls
		var rr := r0 + 0.7 + k * (r1 - r0 - 1.4) / 4.0
		L.bx(wp, T, f0 + 0.6, f0 + 0.9, rr - 0.15, rr + 0.15, plat + z - 1.0, z + 6.0, L.rp(G.STEEL_D))
	# door portal on the plaza side: posts, lintel with the amber MAIN LIFT board, two leaves sliding into the posts
	var dp := M.part(S, 0.4)
	for q: float in [r0, r1 - 1.8]:
		L.bx(dp, T, f1 - 0.8, f1, q, q + 1.8, z, z + 6.6, L.rp(G.UD))
		_haz(dp, T, Vector3(f1 + 0.01, q + 0.05, z + 0.2), Vector3(f1 + 0.01, q + 0.05, z + 5.0), 10, Vector3(1, 0, 0))
	L.bx(dp, T, f1 - 0.8, f1, r0, r1, z + 6.0, z + 7.2, L.rp(G.UD))
	M.dpoly(dp, T, [Vector3(f1 + 0.01, (r0 + r1) * 0.5 - 2.5, z + 6.3), Vector3(f1 + 0.01, (r0 + r1) * 0.5 + 2.5, z + 6.3),
		Vector3(f1 + 0.01, (r0 + r1) * 0.5 + 2.5, z + 6.9), Vector3(f1 + 0.01, (r0 + r1) * 0.5 - 2.5, z + 6.9)], G.AMBER, Vector3(1, 0, 0))
	for k in 5:   # board lettering marks
		M.dline(dp, T, Vector3(f1 + 0.02, (r0 + r1) * 0.5 - 2.1 + k * 0.9, z + 6.4), Vector3(f1 + 0.02, (r0 + r1) * 0.5 - 2.1 + k * 0.9, z + 6.8), G.DARK, Vector3(1, 0, 0))
	var open := clampf(doors, 0.0, 1.0)
	var span := (r1 - r0 - 3.6) * 0.5
	for e in [[r0 + 1.8, 1.0], [r1 - 1.8, -1.0]]:   # leaves: closed they meet in the middle, open they hide in the posts
		var ra: float = float(e[0])
		var dirn: float = float(e[1])
		var w := span * (1.0 - open)
		if w > 0.05:
			var rb := ra + dirn * w
			L.bx(dp, T, f1 - 0.5, f1 - 0.2, minf(ra, rb), maxf(ra, rb), z, z + 6.0, L.rp(Color8(104, 110, 106)))
			_haz(dp, T, Vector3(f1 - 0.19, rb - dirn * 0.05, z + 0.1), Vector3(f1 - 0.19, rb - dirn * 0.05, z + 5.9), 10, Vector3(1, 0, 0))
	# platform (cab floor) with chequer lines, hazard edge, its own load
	var cp := M.part(S, -0.5 if plat < -0.3 else 0.0)
	var pz := z + plat
	L.bx(cp, T, f0 + 0.7, f1 - 0.3, r0 + 0.7, r1 - 0.7, pz - 0.5, pz, L.rp(G.STEEL_D))
	for k in 8:
		M.dline(cp, T, Vector3(f0 + 1.2 + k * 2.0, r0 + 0.9, pz + 0.005), Vector3(f0 + 1.2 + k * 2.0, r1 - 0.9, pz + 0.005), G.DARK, Vector3(0, 0, 1))
	_haz(cp, T, Vector3(f1 - 0.35, r0 + 0.8, pz + 0.006), Vector3(f1 - 0.35, r1 - 0.8, pz + 0.006), 16, Vector3(0, 0, 1))
	for v in load:
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(f0 + float(v[0]), r0 + float(v[1]), pz), float(v[2])), {})
		M.merge(S, S2, 0.6 if plat < -0.3 else 1.5)
	for p in people:
		SV.fig(S, T, Vector3(f0 + float(p[0]), r0 + float(p[1]), pz), Vector3(1, 0, 0), String(p[2]))
	# head frame over the shaft: two crossbeams and the hoist house at the back
	var hp := M.part(S, 1.8)
	for q: float in [r0 + 1.0, r1 - 1.0]:
		L.bx(hp, T, f0, f1 - 0.8, q - 0.35, q + 0.35, z + 6.0, z + 6.7, L.rp(G.UD))
	L.bx(hp, T, f0, f0 + 3.0, r0, r1, z + 6.0, z + 8.2, L.rp(G.UH), Vector3(0.1, 0.1, 0.1))
	for k in 4:
		L.cylr(hp, T, f0 + 1.5, z + 8.2, r0 + 2.0 + k * 3.6, r0 + 3.6 + k * 3.6, 0.6, L.rp(G.DARK), 10)   # hoist drums


## The terminal's freight lift beside the main lift: 13 x 6.6 m platform in its own shaft, guide columns, head frame,
## doors (barrier gates) to the plaza at +f. plat = platform height above floor; load = [[f, r, yaw]] (lift-local).
static func freight_lift(S: Array, T: Dictionary, f0: float, r0: float, plat := 0.0, load := []) -> void:
	var z := G.DECK
	var pp := M.part(S, -1.6)
	L.bx(pp, T, f0, f0 + 13.0, r0, r0 + 6.6, -5.0, z, L.rp(PIT))
	var lp := M.part(S, -0.5 if plat < -0.3 else -0.1)
	var pz := z + plat
	L.bx(lp, T, f0 + 0.2, f0 + 12.8, r0 + 0.2, r0 + 6.4, pz - 0.35, pz, L.rp(G.STEEL_D))
	for k in 5:
		M.dline(lp, T, Vector3(f0 + 0.8 + k * 2.6, r0 + 0.4, pz + 0.005), Vector3(f0 + 0.8 + k * 2.6, r0 + 6.2, pz + 0.005), G.DARK, Vector3(0, 0, 1))
	for v in load:
		var S2: Array = []
		V.apc(S2, M.sub(T, Vector3(f0 + float(v[0]), r0 + float(v[1]), pz), float(v[2])), {})
		M.merge(S, S2, 0.6 if plat < -0.3 else 1.4)
	var cp := M.part(S, 0.7)
	for cf: float in [f0 - 0.4, f0 + 13.4]:
		for s: float in [r0 - 0.4, r0 + 7.0]:
			L.bx(cp, T, cf - 0.3, cf + 0.3, s - 0.3, s + 0.3, z, z + 5.5, L.rp(G.UH))
			_haz(cp, T, Vector3(cf + 0.31, s - 0.3, z + 0.2), Vector3(cf + 0.31, s - 0.3, z + 1.4), 4, Vector3(1, 0, 0))
	for s: float in [r0 - 0.4, r0 + 7.0]:
		L.bx(cp, T, f0 - 0.7, f0 + 13.7, s - 0.35, s + 0.35, z + 5.5, z + 6.0, L.rp(G.UD))
	L.bx(cp, T, f0 + 5.5, f0 + 7.5, r0 - 0.4, r0 + 7.0, z + 5.5, z + 6.1, L.rp(G.UD))
	L.cylz(cp, T, f0 + 13.4, r0 - 0.4, z + 5.5, z + 5.8, 0.2, L.rp(G.AMBER), 8)
	for s: float in [r0, r0 + 6.6]:   # side guard rails along the shaft
		L.rod(cp, T, Vector3(f0, s, z + 1.0), Vector3(f0 + 13.0, s, z + 1.0), 0.04, L.rp(G.HAZ_Y), 3)


## Personnel lift lobby: a small block with a sliding door to the plaza (+f), the amber board, and its stair core.
static func personnel_lobby(S: Array, T: Dictionary, f0: float, r0: float, w := 3.4, door := 0.0) -> void:
	var z := G.DECK
	var bp := M.part(S, 0.6)
	L.bx(bp, T, f0, f0 + 8.0, r0, r0 + w, z, z + 3.6, L.rp(G.UH), Vector3(0.1, 0.1, 0.05))
	var rc := r0 + w * 0.5
	var op := clampf(door, 0.0, 1.0)
	M.dpoly(bp, T, [Vector3(f0 + 8.01, rc - 0.9, z + 0.1), Vector3(f0 + 8.01, rc + 0.9, z + 0.1), Vector3(f0 + 8.01, rc + 0.9, z + 2.3),
		Vector3(f0 + 8.01, rc - 0.9, z + 2.3)], Color8(30, 32, 30) if op > 0.5 else Color8(60, 66, 64), Vector3(1, 0, 0))
	M.dpoly(bp, T, [Vector3(f0 + 8.02, rc - 0.8, z + 2.6), Vector3(f0 + 8.02, rc + 0.8, z + 2.6), Vector3(f0 + 8.02, rc + 0.8, z + 3.2),
		Vector3(f0 + 8.02, rc - 0.8, z + 3.2)], G.AMBER, Vector3(1, 0, 0))
	G._stencil(bp, T, f0 + 1.0, r0 + w + 0.01, z + 2.6, 1.0, 6)


## Overhead ammo conveyor along a polyline of local points (f, r, z above the floor): a box-beam roller conveyor on
## steel legs every ~6 m (legs only where the line is above 1.5 m), rollers on top, hazard edge. pallets: distances
## along the line where ammo pallets ride; run = roller phase (< 0 = stopped).
static func ammo_conveyor(S: Array, T: Dictionary, pts: Array, pallets := [], run := -1.0, no_legs := Vector2(1e9, 1e9)) -> void:
	var z0 := G.DECK
	var pt := M.part(S, 1.6)
	var total := 0.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ta := a + Vector3(0, 0, z0)
		var tb := b + Vector3(0, 0, z0)
		L.beam(pt, T, ta - Vector3(0, 0, 0.25), tb - Vector3(0, 0, 0.25), 1.3, 0.4, L.rp(G.STEEL_D))
		var seg := ta.distance_to(tb)
		var n := int(seg / 0.5)
		for k in n:
			var p := ta.lerp(tb, (k + 0.5) / float(n))
			var d := (tb - ta).normalized()
			var side := Vector3(-d.y, d.x, 0).normalized() * 0.6
			M.dline(pt, T, p - side + Vector3(0, 0, 0.005), p + side + Vector3(0, 0, 0.005), G.STEEL, Vector3(0, 0, 1))
		var nl := int(seg / 6.0)
		for k in nl + 1:
			var p := ta.lerp(tb, float(k) / maxf(1.0, float(nl)))
			if p.z - z0 > 1.5 and (p.y < no_legs.x or p.y > no_legs.y):
				L.bx(pt, T, p.x - 0.12, p.x + 0.12, p.y - 0.12, p.y + 0.12, z0, p.z - 0.45, L.rp(G.STEEL_D))
		total += seg
	for it in pallets:   # loads riding the line: a distance (ammo pallet) or [distance, munition kind]
		var dd := float(it[0]) if it is Array else float(it)
		var kind := String(it[1]) if it is Array else "ammo"
		var acc := 0.0
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var seg := a.distance_to(b)
			if dd <= acc + seg:
				var p := a.lerp(b, (dd - acc) / maxf(0.001, seg))
				G.munition(S, T, p.x, p.y, z0 + p.z + 0.02, kind)
				break
			acc += seg
	if run >= 0.0:
		for k in 8:
			var t := fposmod(run + k / 8.0, 1.0)
			var dd := t * total
			var acc := 0.0
			for i in pts.size() - 1:
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[i + 1]
				var seg := a.distance_to(b)
				if dd <= acc + seg:
					var p := a.lerp(b, (dd - acc) / maxf(0.001, seg)) + Vector3(0, 0, z0 + 0.01)
					M.dpx(pt, T, p, Color8(255, 236, 170), Vector3(0, 0, 1))
					break
				acc += seg


static func line_length(pts: Array) -> float:
	var t := 0.0
	for i in pts.size() - 1:
		t += (pts[i] as Vector3).distance_to(pts[i + 1])
	return t


## The terminal's weapons lift room, attached behind a blast door in the floor's end wall (f = fw): a 17.4 x 7.2 m
## room (cut away on the near side, no roof drawn) holding the conveyor run-in, the linear-motor lift shaft at the
## back (red stator stripes on its guide rails), a cage that goes down to the deep stores and comes back with spent
## racks, and a stack of spent racks. door 0..1 open; cage_z = cage floor height above the floor (negative = down
## the shaft); cage_load = pallets on the cage; spent = spent racks on the cage.
static func weapons_room(S: Array, T: Dictionary, fw: float, r0: float, door := 1.0, cage_z := 0.0, cage_load: Variant = 0, spent := 0,
		stack := 4) -> void:
	var z := G.DECK
	var f1 := fw + 17.4
	var r1 := r0 + 7.2
	var rp := M.part(S, -0.8)
	L.bx(rp, T, fw + 0.6, f1, r0, r1, -0.45, z, L.rp(Color8(96, 98, 92)))             # room floor
	for k in int((f1 - fw) / 2.0):
		M.dline(rp, T, Vector3(fw + 1.6 + k * 2.0, r0 + 0.3, z + 0.004), Vector3(fw + 1.6 + k * 2.0, r1 - 0.3, z + 0.004), Color8(84, 86, 80), Vector3(0, 0, 1))
	var wp := M.part(S, -0.3)
	L.bx(wp, T, f1, f1 + 0.8, r0 - 0.8, r1 + 0.8, -0.45, z + 6.0, L.rp(CONC))          # back wall
	L.bx(wp, T, fw, f1, r0 - 0.8, r0, -0.45, z + 6.0, L.rp(CONC))                       # far side wall
	L.bx(wp, T, fw, f1, r1, r1 + 0.8, -0.45, z + 1.2, L.rp(CONC))                       # near parapet (cutaway)
	_haz(wp, T, Vector3(fw, r1 + 0.81, z + 1.0), Vector3(f1, r1 + 0.81, z + 1.0), 18, Vector3(0, 1, 0))
	M.dpoly(wp, T, [Vector3(f1 - 0.01, r0 + 0.6, z + 4.4), Vector3(f1 - 0.01, r0 + 4.0, z + 4.4), Vector3(f1 - 0.01, r0 + 4.0, z + 5.4),
		Vector3(f1 - 0.01, r0 + 0.6, z + 5.4)], Color8(196, 52, 48), Vector3(-1, 0, 0))       # red magazine board
	# blast door in the end wall (two thick leaves sliding into the wall)
	var dp := M.part(S, 0.3)
	var dr0 := r0 + 1.2
	var dr1 := r1 - 1.0
	L.bx(dp, T, fw - 0.2, fw + 0.8, r0 - 0.8, dr0, -0.45, z + 6.0, L.rp(G.UD))
	L.bx(dp, T, fw - 0.2, fw + 0.8, dr1, r1 + 0.8, -0.45, z + 6.0, L.rp(G.UD))
	L.bx(dp, T, fw - 0.2, fw + 0.8, dr0, dr1, z + 3.8, z + 6.0, L.rp(G.UD))
	var op := clampf(door, 0.0, 1.0)
	var half := (dr1 - dr0) * 0.5 * (1.0 - op)
	if half > 0.05:
		L.bx(dp, T, fw, fw + 0.6, dr0, dr0 + half, z, z + 3.8, L.rp(Color8(88, 92, 90)))
		L.bx(dp, T, fw, fw + 0.6, dr1 - half, dr1, z, z + 3.8, L.rp(Color8(88, 92, 90)))
		_haz(dp, T, Vector3(fw - 0.01, dr0 + half, z + 0.2), Vector3(fw - 0.01, dr0 + half, z + 3.6), 6, Vector3(-1, 0, 0))
	_haz(dp, T, Vector3(fw - 0.21, dr0, z + 3.9), Vector3(fw - 0.21, dr1, z + 3.9), 8, Vector3(-1, 0, 0))
	# the linear-motor lift: shaft opening at the back, four guide rails with red stator stripes, the cage
	var sf0 := f1 - 5.4
	var sr0 := r0 + 1.0
	var sr1 := r0 + 6.0
	var sp := M.part(S, -1.6)
	L.bx(sp, T, sf0, f1 - 0.2, sr0, sr1, -5.0, z - 0.01, L.rp(PIT))
	var gp := M.part(S, 0.2)
	for q in [[sf0, sr0], [sf0, sr1], [f1 - 0.2, sr0], [f1 - 0.2, sr1]]:
		L.bx(gp, T, float(q[0]) - 0.15, float(q[0]) + 0.15, float(q[1]) - 0.15, float(q[1]) + 0.15, cage_z + z - 2.0, z + 5.6, L.rp(G.STEEL_D))
		for k in 6:
			var zz := z + 0.4 + k * 0.85
			M.dline(gp, T, Vector3(float(q[0]) + 0.16, float(q[1]), zz), Vector3(float(q[0]) + 0.16, float(q[1]), zz + 0.45), LM_RED, Vector3(1, 0, 0))
	_haz(gp, T, Vector3(sf0 - 0.05, sr0, z + 0.006), Vector3(sf0 - 0.05, sr1, z + 0.006), 8, Vector3(0, 0, 1))
	var cp := M.part(S, -0.5 if cage_z < -0.3 else 0.1)
	var cz := z + cage_z
	L.bx(cp, T, sf0 + 0.3, f1 - 0.5, sr0 + 0.3, sr1 - 0.3, cz - 0.3, cz, L.rp(G.STEEL))
	for s: float in [sr0 + 0.3, sr1 - 0.3]:
		L.rod(cp, T, Vector3(sf0 + 0.3, s, cz + 1.1), Vector3(f1 - 0.5, s, cz + 1.1), 0.04, L.rp(G.HAZ_Y), 3)
	var loads: Array = cage_load if cage_load is Array else []
	if not (cage_load is Array):
		for k in int(cage_load):
			loads.append("ammo")
	for k in loads.size():
		G.munition(S, T, sf0 + 1.2 + (k % 2) * 2.4, sr0 + 1.4 + (k / 2) * 2.2, cz, String(loads[k]))
	for k in spent:   # spent racks: empty frames
		var ff := sf0 + 1.2 + (k % 2) * 2.4
		var rr := sr0 + 1.4 + (k / 2) * 2.2
		L.bx(cp, T, ff - 0.55, ff + 0.55, rr - 0.48, rr + 0.48, cz, cz + 0.14, L.rp(Color8(132, 104, 70)))
		for e: float in [-0.45, 0.45]:
			L.bx(cp, T, ff + e - 0.05, ff + e + 0.05, rr - 0.45, rr + 0.45, cz + 0.14, cz + 1.0, L.rp(G.STEEL_D))
	# spent rack stack by the door, to go back to the supply bay
	var kp := M.part(S, 0.5)
	for k in stack:
		L.bx(kp, T, fw + 2.0, fw + 3.1, r1 - 1.6, r1 - 0.6, z + k * 0.2, z + k * 0.2 + 0.14, L.rp(Color8(132, 104, 70)))
	SV.fig(S, T, Vector3(fw + 9.0, r1 - 2.4, z), Vector3(1, 0, 0), "idle", SV.KIT_CREW)



## Aircraft tug (towbar tractor): a low armoured body, a cab at the far end, amber beacon, four wheels; the towbar runs
## from its +f end to the airframe's nose gear at bar_to (local point, or none). The tug faces -f (it pulls toward -f).
static func tug(S: Array, T: Dictionary, f: float, r: float, z: float, bar_to := Vector3.INF, yaw := PI) -> void:
	var Tt := M.sub(T, Vector3(f, r, z), yaw)
	var pt := M.part(S, 1.6)
	L.bx(pt, Tt, -2.1, 2.1, -1.15, 1.15, 0.35, 0.95, L.rp(G.UD), Vector3(0.1, 0.1, 0.05))
	G._haz(pt, Tt, Vector3(2.11, -1.1, 0.8), Vector3(2.11, 1.1, 0.8), 8, Vector3(1, 0, 0))
	G._haz(pt, Tt, Vector3(-2.11, -1.1, 0.8), Vector3(-2.11, 1.1, 0.8), 8, Vector3(-1, 0, 0))
	L.bx(pt, Tt, 0.6, 1.9, -1.0, 0.2, 0.95, 2.0, L.rp(G.UH))                        # cab at the leading end
	M.dpoly(pt, Tt, [Vector3(1.91, -0.9, 1.3), Vector3(1.91, 0.1, 1.3), Vector3(1.91, 0.1, 1.85), Vector3(1.91, -0.9, 1.85)], G.GLASS, Vector3(1, 0, 0))
	L.cylz(pt, Tt, 1.2, -0.4, 2.0, 2.2, 0.12, L.rp(G.AMBER), 8)                      # beacon
	for q in [[1.3, -1.15], [1.3, 1.15], [-1.3, -1.15], [-1.3, 1.15]]:
		L.wheel(S, Tt, float(q[0]), float(q[1]), 0.38, 0.3)
	if bar_to != Vector3.INF:
		var a := M.wm(Tt, Vector3(-2.1, 0.0, 0.55))
		var b := M.wm(T, bar_to)
		var bp := M.part(S, 1.5)
		var T0 := {"o": T.o, "yaw": 0.0, "pos": Vector3.ZERO, "pitch": 0.0, "roll": 0.0, "par": null}
		L.rod(bp, T0, a, b, 0.07, L.rp(G.HAZ_Y), 4)
