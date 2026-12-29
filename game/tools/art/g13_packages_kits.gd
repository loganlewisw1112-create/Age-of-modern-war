extends RefCounted
## G13 slice 7: the five visible package kits as models, fitted to each vehicle by the tables below (metres, x forward, y to the side, z up; the
## same frame as the vehicle models). What real kit each one follows stands in docs/g13/packages/RESEARCH.md. Bare steel, no team colour, no text.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const UP := Vector3(0, 0, 1)
const OBJ := 7                                   # object id of every kit part in the depth picture
const ST := Color8(150, 150, 145)                # rolled steel plate
const ST2 := Color8(130, 131, 129)               # the next plate, a little darker
const ST_D := Color8(88, 91, 93)                 # brackets, studs, frames in shade
const BAR := Color8(190, 190, 182)               # lit edge of a flat bar
const BAR_D := Color8(108, 108, 104)
const BOLT := Color8(56, 58, 58)
const TUBE := Color8(74, 78, 82)                 # mast tube
const HEAD := Color8(128, 132, 130)
const LENS := Color8(40, 84, 116)
const GLINT := Color8(176, 220, 240)

## Which slots a vehicle has (contracts section 3). plates: regions [group h hull / t turret, direction, from, to, z from, z to, plate length, plate height];
## direction s = both sides (from / to along x), f = front (along y), a = every upright face but the rear one (along x).
## slat: [rear x, front x, side y, z from, z to, half width of the free way behind a ramp or door, optional [x, x] of a side bay whose door swings up].
## mast: [group, x, y, roof z, height it rises]. cage: [group, x from, x to, half width, roof z, top z].
## nose: [x and z where it lies on the glacis, x and z of the bow edge, z of its underside, half width].
const KIT := {
	"mbt": {"plates": [["h", "s", -3.9, 3.4, 0.5, 1.14, 0.92, 0.8], ["t", "a", -2.4, 2.05, 1.2, 2.1, 0.62, 0.4]],
		"slat": [-4.1, 3.0, 1.95, 0.52, 1.36, 0.0], "mast": ["t", -1.55, 0.3, 2.03, 2.2], "cage": ["t", -1.95, 1.05, 1.25, 2.02, 2.98],
		"nose": [3.0, 1.01, 3.97, 0.74, 0.38, 1.8]},
	"ifv": {"plates": [["h", "s", -3.2, 2.9, 0.7, 1.86, 0.85, 0.58], ["t", "a", -0.95, 1.2, 1.95, 2.5, 0.62, 0.45]],
		"slat": [-3.62, 1.7, 1.71, 0.75, 1.98, 0.8], "mast": ["t", -0.15, -0.3, 2.45, 2.2], "cage": ["t", -0.95, 0.9, 1.0, 2.45, 3.38],
		"nose": [2.65, 1.32, 3.32, 0.94, 0.56, 1.55]},
	"a_old_tank": {"plates": [["h", "s", -3.2, 2.9, 0.5, 1.14, 0.92, 0.8], ["t", "a", -0.6, 1.5, 1.15, 1.95, 0.5, 0.42]],
		"slat": [-3.86, 2.3, 1.72, 0.5, 1.42, 0.0], "mast": ["t", -0.25, 0.42, 1.92, 2.2], "cage": ["t", -0.7, 1.3, 0.95, 1.9, 2.8],
		"nose": [2.45, 1.02, 3.22, 0.8, 0.48, 1.55]},
	"a_laser_tank": {"plates": [["h", "s", -3.4, 2.4, 0.6, 1.5, 0.92, 0.8], ["h", "a", -1.4, 1.4, 1.52, 2.05, 0.75, 0.5]],
		"slat": [-3.42, 2.3, 1.68, 0.6, 1.62, 0.0], "mast": ["h", -0.95, 0.92, 2.02, 2.4], "cage": ["h", -1.35, 1.1, 1.2, 2.0, 4.2],
		"nose": [2.65, 1.25, 3.32, 0.94, 0.66, 1.55]},
	"a_spaag": {"plates": [["h", "s", -3.4, 2.4, 0.55, 1.2, 0.92, 0.8], ["t", "a", -1.4, 1.3, 1.25, 2.3, 0.62, 0.5]],
		"slat": [-3.46, 2.3, 1.7, 0.55, 1.46, 0.0], "mast": ["t", 0.1, 0.0, 2.32, 2.4], "cage": ["t", -0.3, 1.3, 0.95, 2.3, 3.05]},
	"a_guided_arty": {"plates": [["h", "s", -3.4, 2.4, 0.62, 1.5, 0.92, 0.8], ["h", "a", -3.3, 0.6, 1.55, 2.7, 0.75, 0.55]],
		"slat": [-3.42, 2.3, 1.68, 0.6, 1.62, 0.0], "mast": ["h", -1.75, 0.15, 2.76, 2.0], "cage": ["h", -2.75, 0.1, 1.08, 2.75, 3.62]},
	"a_sp_howitzer": {"plates": [["h", "s", -3.4, 2.4, 0.62, 1.5, 0.92, 0.8], ["t", "a", -3.4, 0.6, 1.55, 2.7, 0.75, 0.55]],
		"slat": [-4.02, 2.2, 1.68, 0.6, 1.62, 0.0], "mast": ["t", -2.35, 0.0, 2.7, 2.0], "cage": ["t", -2.95, 0.3, 1.1, 2.7, 3.66]},
	"a_g71_breacher": {"plates": [["h", "s", -3.0, 0.5, 0.75, 1.85, 0.85, 0.55]],
		"slat": [-3.22, 0.35, 1.6, 0.75, 1.9, 0.0], "mast": ["h", -2.35, 0.25, 1.9, 2.2], "cage": ["h", -2.85, -0.25, 1.3, 1.9, 3.2]},
	"a_g71_flame_tank": {"plates": [["h", "s", -3.3, 2.4, 0.55, 1.45, 0.92, 0.8], ["h", "s", -1.3, 1.0, 1.5, 2.25, 0.62, 0.45]],
		"slat": [-3.42, 2.3, 1.71, 0.55, 1.62, 0.0], "mast": ["h", -2.75, 0.0, 1.5, 2.4], "cage": ["h", -2.25, 1.15, 1.3, 1.5, 2.95]},
	"g71_hunter_tank": {"plates": [["h", "s", -3.4, 2.4, 0.62, 1.5, 0.92, 0.8], ["h", "a", -1.8, 0.9, 1.52, 2.4, 0.62, 0.45]],
		"slat": [-3.42, 2.3, 1.76, 0.6, 1.62, 0.0], "mast": ["h", -0.95, 0.0, 2.36, 2.2], "cage": ["h", -1.75, 0.65, 1.02, 2.3, 3.2],
		"nose": [2.7, 1.26, 3.4, 0.93, 0.66, 1.55]},
	"a_apc": {"plates": [["h", "s", -3.4, 2.3, 1.12, 2.2, 0.8, 0.55]],
		"slat": [-3.52, 1.9, 1.62, 0.95, 2.2, 0.8], "mast": ["h", -1.6, 0.0, 2.28, 2.2], "cage": ["h", -0.55, 1.5, 1.12, 2.28, 3.32],
		"nose": [2.75, 1.5, 3.47, 1.04, 0.62, 1.28]},
	"a_cg_apc": {"plates": [["h", "s", -3.6, 1.9, 0.75, 2.5, 0.85, 0.6]],
		"slat": [-3.82, 1.85, 1.84, 0.7, 1.95, 0.85], "mast": ["h", -2.45, 0.35, 2.56, 2.2], "cage": ["h", -1.95, 1.05, 1.15, 2.55, 3.7]},
	"g7_cn_strike_apc": {"plates": [["h", "s", -4.1, 2.4, 1.2, 2.5, 0.85, 0.6]],
		"slat": [-4.24, 2.3, 1.62, 1.0, 2.35, 0.8, [-3.7, -1.6]], "mast": ["h", -1.2, 0.0, 2.55, 2.2], "cage": ["h", -0.65, 1.7, 1.12, 2.55, 3.75],
		"nose": [3.2, 1.52, 4.12, 1.12, 0.72, 1.36]},
	"g7_op_tactical_apc": {"plates": [["h", "s", -3.5, 2.1, 1.15, 2.4, 0.85, 0.6]],
		"slat": [-3.64, 2.0, 1.62, 1.0, 2.25, 0.8, [-3.1, -1.1]], "mast": ["h", -1.35, 0.0, 2.45, 2.2], "cage": ["h", -0.35, 1.45, 1.12, 2.45, 3.45],
		"nose": [2.8, 1.46, 3.67, 1.08, 0.72, 1.36]},
	"a_aerostat": {"plates": [["h", "s", 0.9, 2.4, 0.72, 1.36, 0.75, 0.6], ["h", "f", -0.8, 0.8, 0.75, 1.2, 0.8, 0.5], ["h", "s", -2.6, -1.42, 0.75, 1.6, 0.8, 0.6, 0.5], ["h", "s", -1.4, 0.8, 0.75, 1.28, 0.8, 0.6]]},
	"a_ambulance": {"plates": [["h", "s", 0.6, 3.1, 0.95, 1.52, 0.8, 0.6], ["h", "s", -1.15, 0.5, 0.62, 1.32, 0.9, 0.7], ["h", "s", -3.3, -2.75, 0.62, 1.32, 0.9, 0.7], ["h", "f", -1.0, 1.0, 0.95, 1.55, 0.7, 0.6]]},
	"a_bridge_layer": {"plates": [["h", "s", -3.4, 2.6, 0.7, 1.5, 0.92, 0.8]]},
	"a_cg_suit_cage_truck": {"plates": [["h", "s", 1.6, 3.4, 4.65, 5.35, 0.8, 0.7], ["h", "f", -1.8, 1.8, 4.65, 5.35, 0.8, 0.7], ["h", "s", -3.4, 3.4, 0.78, 1.18, 0.9, 0.5],
		["h", "s", -3.4, 3.4, 1.2, 2.4, 0.5, 0.6, 1.6]]},
	"a_cg_ward_coach": {"plates": [["h", "s", -3.6, 3.2, 1.45, 2.4, 0.9, 0.5], ["h", "f", -1.0, 1.0, 0.8, 1.9, 0.7, 0.55]]},
	"a_command_vehicle": {"plates": [["h", "s", -3.4, 2.4, 1.15, 1.95, 0.85, 0.8]]},
	"a_ew_truck": {"plates": [["h", "s", 2.5, 4.36, 1.2, 1.86, 0.95, 0.7], ["h", "f", -1.1, 1.1, 1.2, 1.72, 0.75, 0.6], ["h", "s", -4.4, 0.2, 1.5, 2.25, 0.95, 0.75]],
		"win": [2.62, 4.22, 1.9, 2.66, 1.22]},
	"a_g71_mlrs": {"plates": [["h", "s", 1.3, 3.2, 1.2, 1.85, 0.8, 0.7], ["h", "f", -1.4, 1.4, 1.15, 1.75, 0.75, 0.6], ["h", "s", -3.4, 3.2, 0.8, 1.14, 0.95, 0.5]]},
	"a_loiter_truck": {"plates": [["h", "s", 2.5, 4.36, 1.2, 1.86, 0.95, 0.7], ["h", "f", -1.1, 1.1, 1.2, 1.72, 0.75, 0.6], ["h", "s", 0.5, 1.5, 1.5, 2.6, 0.95, 0.55]],
		"win": [2.62, 4.22, 1.9, 2.66, 1.22]},
	"a_mine_clearer": {"plates": [["h", "s", -3.4, 2.4, 0.62, 1.5, 0.92, 0.8], ["h", "a", -2.2, 1.4, 1.52, 2.3, 0.75, 0.7]]},
	"a_mlrs": {"plates": [["h", "s", 1.3, 3.2, 1.3, 1.9, 0.8, 0.7], ["h", "f", -1.4, 1.4, 1.3, 1.85, 0.75, 0.6], ["h", "s", -3.4, 3.2, 0.9, 1.28, 0.95, 0.5]]},
	"a_recon_car": {"plates": [["h", "s", -1.0, 0.95, 0.5, 1.25, 0.8, 0.8], ["h", "s", -2.8, 2.6, 0.95, 1.25, 0.8, 0.6], ["h", "s", -2.2, 0.2, 1.28, 1.78, 0.8, 0.6], ["h", "f", -1.0, 1.0, 0.7, 1.05, 0.7, 0.4]]},
	"a_timber_harwarder": {"plates": [["h", "s", 3.95, 5.5, 1.35, 2.4, 0.7, 0.55], ["h", "s", 1.95, 3.9, 1.45, 1.98, 0.95, 0.6], ["h", "f", -1.0, 1.0, 0.85, 1.4, 0.75, 0.6]]},
	"logistics_truck": {"plates": [["h", "s", 2.5, 4.36, 1.2, 1.86, 0.95, 0.7], ["h", "f", -1.1, 1.1, 1.2, 1.72, 0.75, 0.6], ["h", "s", -4.3, 1.5, 1.2, 1.9, 1.0, 0.7]],
		"win": [2.62, 4.22, 1.9, 2.66, 1.22]},
}


static func has(id: String, pack: String) -> bool:
	return KIT.has(id) and (KIT[id] as Dictionary).has(pack)


## Does part of this kit stand on the turret / on the hull?
static func groups(id: String, pack: String) -> Array:
	var k = KIT[id][pack]
	if pack == "plates":
		var g: Array = []
		for r in k:
			if not g.has(r[0]):
				g.append(r[0])
		return g
	return [k[0]] if pack == "mast" or pack == "cage" else ["h"]


## Builds kit `pack` of vehicle id into S. Th / Tt: transforms of hull and turret, S0: the vehicle in its rest pose (surfaces are read from it),
## st: state {up 0..1 mast, fold 0..1 side bay}, only: "" both groups, "h" or "t" one of them.
static func build(S: Array, id: String, pack: String, Th: Dictionary, Tt: Dictionary, S0: Array, hk: float, st := {}, only := "") -> void:
	var k = KIT[id][pack]
	match pack:
		"plates":
			for r in k:
				if only == "" or only == r[0]:
					_clad(id, S, Tt if r[0] == "t" else Th, S0, r, hk)
			if (KIT[id] as Dictionary).has("win") and only != "t":
				_window(S, Th, KIT[id].win, hk)
		"slat":
			_slat(S, Th, k, hk, float(st.get("fold", 0.0)))
		"mast":
			_mast(S, Tt if k[0] == "t" else Th, Vector3(k[1], k[2], k[3]), float(k[4]), float(st.get("up", 0.0)), hk)
		"cage":
			_cage(S, Tt if k[0] == "t" else Th, k, hk)
		"nose":
			_nose(S, Th, k, hk)
	for p in S:
		p["obj"] = OBJ


# ------------------------------------------------------------------ surfaces of the vehicle
static func _inside(pl: PackedVector2Array, q: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(q, pl)


## Farthest point of the vehicle along direction n through p (its distance from p), -1e9 if none.
static func ray(S: Array, p: Vector3, n: Vector3) -> float:
	var u := n.cross(UP).normalized()
	var v := u.cross(n)
	var best := -1e9
	for pt in S:
		for fc in pt.f:
			var fnn: Vector3 = fc.n
			var dn := fnn.dot(n)
			if dn < 0.05:
				continue
			var pl := PackedVector2Array()
			for q: Vector3 in fc.w:
				pl.append(Vector2((q - p).dot(u), (q - p).dot(v)))
			if _inside(pl, Vector2.ZERO):
				best = maxf(best, ((fc.c as Vector3) - p).dot(fnn) / dn)
	return best


## A plate of thickness th on four base points (order round), standing so metres off its surface; bolts, a lit upper edge, studs behind it.
static func slab(pt: Dictionary, T: Dictionary, q: Array, n: Vector3, so: float, th: float, rp: Array, hk: float, studs := true) -> void:
	var a: Array = []
	var b: Array = []
	var c := Vector3.ZERO
	for p: Vector3 in q:
		a.append(p + n * so)
		b.append(p + n * (so + th))
		c += p
	c = c / float(q.size()) + n * (so + th * 0.5)
	var dt := 2 if c.z < 0.95 and absf(n.z) < 0.6 else 1      # the renderer darkens low faces by one tone: bare steel stays the lightest part
	M.face(pt, T, b, c, rp, {"dt": dt})
	for i in q.size():
		var j := (i + 1) % q.size()
		M.face(pt, T, [a[i], a[j], b[j], b[i]], c, rp, {"edge": false})
	if studs and so > 0.02:
		for i in q.size():
			var s: Vector3 = (q[i] as Vector3).lerp(c - n * (so + th * 0.5), 0.16)
			L.rod(pt, T, s - n * 0.02, s + n * (so + 0.01), 0.03, L.rp(ST_D), 4)
	var o := n * (so + th + 0.012)
	var m := c - n * (so + th * 0.5)
	for i in q.size():      # bolt heads: one in every corner, and between them on long plates
		var p0: Vector3 = (q[i] as Vector3).lerp(m, 0.2)
		var p1: Vector3 = (q[(i + 1) % q.size()] as Vector3).lerp(m, 0.2)
		if hk >= 2.0 or i < 2:
			M.dpx(pt, T, p0 + o, BOLT, n)
		if hk >= 2.0 and p0.distance_to(p1) > 0.55:
			M.dpx(pt, T, (p0 + p1) * 0.5 + o, BOLT, n)


## Add-on plates over the vehicle's own faces: each face in the region is laid out in rows of plates that follow its slanted ends.
static func _clad(id: String, S: Array, T: Dictionary, S0: Array, r: Array, hk: float) -> void:
	var pt := M.part(S, 2.0)
	if not _laid.has([id, r]):
		_laid[[id, r]] = _lay_out(S0, r)
	for q in _laid[[id, r]]:
		slab(pt, T, q[0], q[1], 0.05, 0.08, L.rp(ST if q[2] else ST2), hk)


static var _laid := {}
## Where the plates of region r go: [[four base points, normal, lighter plate?], ...].
static func _lay_out(S0: Array, r: Array) -> Array:
	var out: Array = []
	var dir := String(r[1])
	var done: Array = []
	for p0 in S0:
		if float(p0.layer) < 0.0:
			continue
		for fc in p0.f:
			var n: Vector3 = fc.n
			if absf(n.z) > 0.78 or bool(fc.glass):
				continue
			if dir == "s" and absf(n.y) < 0.8 or dir == "f" and n.x < 0.55 or dir == "a" and n.x < -0.6:
				continue
			var h := UP.cross(n).normalized()
			var v := n.cross(h).normalized()
			var c: Vector3 = fc.c
			if r.size() > 8 and absf(c.y) < float(r[8]):      # a load hanging between the legs stays bare
				continue
			var pl := PackedVector2Array()
			var lo := Vector2(1e9, 1e9)
			var hi := -lo
			for q: Vector3 in fc.w:
				var e := Vector2((q - c).dot(h), (q - c).dot(v))
				pl.append(e)
				lo = lo.min(e)
				hi = hi.max(e)
			if hi.x - lo.x < 0.35 or hi.y - lo.y < 0.2:
				continue
			# the region's limits in the face's own axes
			var z0 := (float(r[4]) - c.z) / v.z
			var z1 := (float(r[5]) - c.z) / v.z
			lo.y = maxf(lo.y, z0) + 0.03
			hi.y = minf(hi.y, z1) - 0.03
			var ax := h.y if dir == "f" else h.x
			var ac := c.y if dir == "f" else c.x
			if dir != "a" and absf(ax) > 0.3:
				var x0 := (float(r[2]) - ac) / ax
				var x1 := (float(r[3]) - ac) / ax
				lo.x = maxf(lo.x, minf(x0, x1))
				hi.x = minf(hi.x, maxf(x0, x1))
			elif c.x < float(r[2]) or c.x > float(r[3]):
				continue
			if hi.x - lo.x < 0.35 or hi.y - lo.y < 0.22:
				continue
			var nv := maxi(1, roundi((hi.y - lo.y) / float(r[7])))
			for j in nv:
				var v0 := lerpf(lo.y, hi.y, float(j) / nv) + (0.02 if j > 0 else 0.0)
				var v1 := lerpf(lo.y, hi.y, float(j + 1) / nv) - (0.02 if j < nv - 1 else 0.0)
				var e0 := _span(pl, v0, lo.x, hi.x)
				var e1 := _span(pl, v1, lo.x, hi.x)
				while e1.y - e1.x < 0.5 * (e0.y - e0.x) and v1 - v0 > 0.25:      # a facet that runs out to a point: the plate ends lower
					v1 -= 0.04
					e1 = _span(pl, v1, lo.x, hi.x)
				if e0.y - e0.x < 0.3 or e1.y - e1.x < 0.15 or v1 - v0 < 0.2:
					continue
				var nu := maxi(1, roundi((maxf(e0.y - e0.x, e1.y - e1.x)) / float(r[6])))
				for i in nu:
					var g := 0.025
					var u00 := lerpf(e0.x, e0.y, float(i) / nu) + g
					var u10 := lerpf(e0.x, e0.y, float(i + 1) / nu) - g
					var u11 := lerpf(e1.x, e1.y, float(i + 1) / nu) - g
					var u01 := lerpf(e1.x, e1.y, float(i) / nu) + g
					var mid := c + h * ((u00 + u10 + u11 + u01) * 0.25) + v * ((v0 + v1) * 0.5)
					var hid := 0
					for w: Vector2 in [Vector2(0, 0), Vector2(0.3, 0), Vector2(-0.3, 0)]:
						if ray(S0, mid + h * (w.x * (u10 - u00)), n) > 0.16:
							hid += 1
					if hid > 1:
						continue
					var dup := false
					for d: Vector3 in done:
						if d.distance_to(mid) < 0.2:
							dup = true
					if dup:
						continue
					done.append(mid)
					out.append([[c + h * u01 + v * v1, c + h * u11 + v * v1, c + h * u10 + v * v0, c + h * u00 + v * v0], n, (i + j) % 2 == 0])
	return out


static func _span(pl: PackedVector2Array, y: float, x0: float, x1: float) -> Vector2:
	var a := 1e9
	var b := -1e9
	for i in pl.size():
		var p := pl[i]
		var q := pl[(i + 1) % pl.size()]
		if (p.y - y) * (q.y - y) <= 0.0 and absf(p.y - q.y) > 0.0001:
			var x := lerpf(p.x, q.x, (y - p.y) / (q.y - p.y))
			a = minf(a, x)
			b = maxf(b, x)
	return Vector2(maxf(a, x0), minf(b, x1))


## The frame of plate round a cab's side window: pillars and a roof rail, bolted, the glass left free. w = [x0, x1, z0, z1, y].
static func _window(S: Array, T: Dictionary, w: Array, hk: float) -> void:
	var pt := M.part(S, 2.0)
	for s: float in [-1.0, 1.0]:
		var y := s * float(w[4])
		var n := Vector3(0, s, 0)
		for b: Array in [[w[0], w[0] + 0.62, w[2], w[3]], [w[1] - 0.14, w[1], w[2], w[3]], [w[0] + 0.64, w[1] - 0.16, w[3] - 0.16, w[3]]]:
			slab(pt, T, [Vector3(b[0], y, b[3]), Vector3(b[1], y, b[3]), Vector3(b[1], y, b[2]), Vector3(b[0], y, b[2])], n, 0.04, 0.06, L.rp(ST2), hk, false)


# ------------------------------------------------------------------ slat cage
## Welded flat bars in bolted panels, held off the hull on bracket arms (after the cages of the M113 and Stryker).
static func _slat(S: Array, T: Dictionary, k: Array, hk: float, fold: float) -> void:
	var pt := M.part(S, 2.0)
	var xr := float(k[0]) - 0.26
	var xf := float(k[1])
	var yi := float(k[2])
	var yo := yi + 0.24
	var z0 := float(k[3])
	var z1 := float(k[4])
	var gap := float(k[5])
	var ends: Array = []
	var stops: Array = [xr, xf] if k.size() < 7 else [xr, float((k[6] as Array)[0]), float((k[6] as Array)[1]), xf]
	for j in stops.size() - 1:
		var n := maxi(3 if stops.size() == 2 else 1, roundi((float(stops[j + 1]) - float(stops[j])) / 1.25))
		for i in n:
			ends.append([lerpf(stops[j], stops[j + 1], float(i) / n), lerpf(stops[j], stops[j + 1], float(i + 1) / n), j == 1])
	for s: float in [-1.0, 1.0]:
		for e: Array in ends:
			var a := Vector3(float(e[0]) + (0.0 if float(e[0]) == xr else 0.03), s * yo, 0)
			var b := Vector3(float(e[1]) - 0.03, s * yo, 0)
			if bool(e[2]) and fold > 0.0:       # the panel before a side bay swings up on its top rail together with the bay's own door
				_panel(pt, T, a, b, z0, z1, hk, Vector3(0, s * 0.97, 0.24))
				for x: float in [a.x + 0.15, b.x - 0.15]:
					L.rod(pt, T, Vector3(x, s * (yi - 0.12), z1), Vector3(x, s * yo, z1), 0.035, L.rp(ST_D), 4)
				continue
			_panel(pt, T, a, b, z0, z1, hk)
			for x: float in [a.x + 0.15, b.x - 0.15]:
				for z: float in [z1 - 0.1, z0 + 0.12]:
					L.rod(pt, T, Vector3(x, s * (yi - 0.12), z), Vector3(x, s * yo, z), 0.035, L.rp(ST_D), 4)
		_panel(pt, T, Vector3(xf, s * yo, 0), Vector3(xf + 0.1, s * (yi - 0.04), 0), z0, z1, hk)       # closing piece at the front
		if gap > 0.0:       # a ramp or doors behind: only the corners are closed
			_panel(pt, T, Vector3(xr, s * yo, 0), Vector3(xr, s * gap, 0), z0, z1, hk)
			L.rod(pt, T, Vector3(xr, s * (gap + 0.1), z1 - 0.1), Vector3(xr + 0.3, s * (gap + 0.1), z1 - 0.1), 0.035, L.rp(ST_D), 4)
	if gap <= 0.0:
		for i in 3:
			_panel(pt, T, Vector3(xr, lerpf(-yo, yo, i / 3.0) + 0.02, 0), Vector3(xr, lerpf(-yo, yo, (i + 1) / 3.0) - 0.02, 0), z0, z1, hk)
			var y := lerpf(-yo, yo, (i + 0.5) / 3.0)
			L.rod(pt, T, Vector3(xr, y, z1 - 0.1), Vector3(xr + 0.32, y, z1 - 0.1), 0.035, L.rp(ST_D), 4)


static func _panel(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, z0: float, z1: float, hk: float, dn := Vector3(0, 0, -1)) -> void:
	var zb := Vector3(0, 0, z1)
	var za := zb + dn * (z1 - z0)
	var rs: Array = L.rp(ST)
	L.beam(pt, T, a + za, b + za, 0.06, 0.07, rs)
	L.beam(pt, T, a + zb, b + zb, 0.06, 0.07, rs)
	var ln := a.distance_to(b)
	var nu := maxi(1, roundi(ln / 0.62))
	var nz := maxi(2, roundi((z1 - z0) / 0.205))
	for j in range(1, nz):
		var z := za.lerp(zb, float(j) / nz)
		M.dline(pt, T, a + z, b + z, BAR)
		if hk >= 2.0:
			M.dline(pt, T, a + z + dn * 0.055, b + z + dn * 0.055, BAR_D)
	for i in nu + 1:
		var p := a.lerp(b, float(i) / nu)
		L.beam(pt, T, p + za, p + zb, 0.055, 0.055, rs, {"edge": false})


# ------------------------------------------------------------------ roof cage
## Tube frame with a welded bar grid on four posts, sloping skirts at the sides and behind (after the roof cages of tanks since 2022).
static func _cage(S: Array, T: Dictionary, k: Array, hk: float) -> void:
	var pt := M.part(S, 3.0)
	var x0 := float(k[1])
	var x1 := float(k[2])
	var w := float(k[3])
	var zb := float(k[4])
	var z := float(k[5])
	var rs: Array = L.rp(ST)
	var ph := [Vector3(x0 + 0.12, -w + 0.12, zb), Vector3(x1 - 0.12, -w + 0.12, zb), Vector3(x1 - 0.12, w - 0.12, zb), Vector3(x0 + 0.12, w - 0.12, zb)]
	for p: Vector3 in ph:
		var t := Vector3(p.x, p.y, z)
		L.bx(pt, T, p.x - 0.12, p.x + 0.12, p.y - 0.12, p.y + 0.12, zb - 0.01, zb + 0.05, L.rp(ST_D))
		L.rod(pt, T, p, t, 0.055, L.rp(ST2), 6)
		var ix := 0.38 if p.x < (x0 + x1) * 0.5 else -0.38
		var iy := 0.38 if p.y < 0.0 else -0.38
		L.rod(pt, T, t - UP * 0.4, t + Vector3(ix, 0, 0), 0.03, L.rp(ST_D), 4)
		L.rod(pt, T, t - UP * 0.4, t + Vector3(0, iy, 0), 0.03, L.rp(ST_D), 4)
	var c := [Vector3(x0, -w, z), Vector3(x1, -w, z), Vector3(x1, w, z), Vector3(x0, w, z)]
	for i in 4:
		L.beam(pt, T, c[i], c[(i + 1) % 4], 0.08, 0.08, rs)
	var nx := maxi(3, roundi((x1 - x0) / 0.36))
	var ny := maxi(3, roundi(2.0 * w / 0.36))
	for i in range(1, nx):
		var x := lerpf(x0, x1, float(i) / nx)
		_bar(pt, T, Vector3(x, -w, z), Vector3(x, w, z), hk)
	for i in range(1, ny):
		var y := lerpf(-w, w, float(i) / ny)
		_bar(pt, T, Vector3(x0, y, z), Vector3(x1, y, z), hk)
	# skirts: hinged on the frame, hanging outward
	for e: Array in [[c[0], c[1], Vector3(0, -0.2, -0.3)], [c[2], c[3], Vector3(0, 0.2, -0.3)], [c[3], c[0], Vector3(-0.2, 0, -0.3)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var d: Vector3 = e[2]
		L.beam(pt, T, a + d, b + d, 0.05, 0.05, rs)
		var n := maxi(2, roundi(a.distance_to(b) / 0.3))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			_bar(pt, T, p, p + d, hk)


static func _bar(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, hk: float) -> void:
	M.dline(pt, T, a, b, BAR)
	if hk >= 2.0:
		M.dline(pt, T, a - UP * 0.055, b - UP * 0.055, BAR_D)


# ------------------------------------------------------------------ sensor mast
## Telescopic mast on a bolted roof plate with a sensor head: day and heat camera behind two windows, laser window, sun hood (after the Fennek's).
static func _mast(S: Array, T: Dictionary, p: Vector3, rise: float, up: float, hk: float) -> void:
	var pt := M.part(S, 3.0)
	var z := p.z
	L.bx(pt, T, p.x - 0.32, p.x + 0.32, p.y - 0.32, p.y + 0.32, z - 0.01, z + 0.05, L.rp(ST))
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		M.dpx(pt, T, Vector3(p.x + s.x * 0.26, p.y + s.y * 0.26, z + 0.06), BOLT, UP)
		L.rod(pt, T, Vector3(p.x + s.x * 0.24, p.y + s.y * 0.24, z + 0.04), Vector3(p.x + s.x * 0.1, p.y + s.y * 0.1, z + 0.24), 0.03, L.rp(ST_D), 4)   # gussets
	L.cylz(pt, T, p.x, p.y, z + 0.04, z + 0.28, 0.17, L.rp(ST2), 10)                                             # collar with the clamp
	var h := rise * up
	var zt := z + 0.28
	for i in 3:                                                                                                  # three tubes, each thinner
		var z2 := z + 0.28 + h * float(i + 1) / 3.0
		if z2 - zt > 0.02:
			L.cylz(pt, T, p.x, p.y, zt, z2, 0.135 - 0.03 * i, L.rp(TUBE), 8)
			L.cylz(pt, T, p.x, p.y, z2 - 0.07, z2, 0.16 - 0.03 * i, L.rp(ST2), 8)
		zt = z2
	if up > 0.0:                                                                                                 # the cable coils round the tube
		var n := 14
		var a := Vector3(p.x - 0.2, p.y, z + 0.1)
		for i in range(1, n + 1):
			var t := TAU * i / 4.0
			var b := Vector3(p.x - cos(t) * 0.17, p.y + sin(t) * 0.17, z + 0.1 + (h + 0.12) * i / n)
			M.dline(pt, T, a, b, Color8(34, 34, 34), (a + b) * 0.5 - Vector3(p.x, p.y, (a.z + b.z) * 0.5))
			a = b
	else:                                                                                                        # ... or lies in rings on the plate
		for q in 3:
			L.cylz(pt, T, p.x - 0.42, p.y, z + 0.02 + q * 0.05, z + 0.06 + q * 0.05, 0.17 - q * 0.02, L.rp(Color8(40, 40, 40)), 8, {"edge": false})
	var hz := z + 0.3 + h
	L.bx(pt, T, p.x - 0.14, p.x + 0.14, p.y - 0.3, p.y + 0.3, hz, hz + 0.1, L.rp(ST_D))                             # yoke
	for s: float in [-1.0, 1.0]:
		L.bx(pt, T, p.x - 0.08, p.x + 0.08, p.y + s * 0.3 - 0.03, p.y + s * 0.3 + 0.03, hz + 0.05, hz + 0.34, L.rp(ST_D))
	L.bx(pt, T, p.x - 0.26, p.x + 0.24, p.y - 0.26, p.y + 0.26, hz + 0.12, hz + 0.52, L.rp(HEAD))                    # sensor box
	L.bx(pt, T, p.x - 0.1, p.x + 0.36, p.y - 0.28, p.y + 0.28, hz + 0.52, hz + 0.57, L.rp(ST))                      # sun hood
	var f := Vector3(1, 0, 0)
	var x := p.x + 0.25
	M.dpoly(pt, T, [Vector3(x, p.y - 0.2, hz + 0.18), Vector3(x, p.y + 0.05, hz + 0.18), Vector3(x, p.y + 0.05, hz + 0.44), Vector3(x, p.y - 0.2, hz + 0.44)], LENS, f)
	M.dpoly(pt, T, [Vector3(x, p.y + 0.1, hz + 0.28), Vector3(x, p.y + 0.21, hz + 0.28), Vector3(x, p.y + 0.21, hz + 0.44), Vector3(x, p.y + 0.1, hz + 0.44)], Color8(120, 40, 34), f)
	M.dpx(pt, T, Vector3(x + 0.01, p.y - 0.12, hz + 0.38), GLINT, f)
	for s: float in [-1.0, 1.0]:                                                                                  # cooling fins
		for i in 3:
			M.dline(pt, T, Vector3(p.x - 0.16 + i * 0.12, p.y + s * 0.265, hz + 0.18), Vector3(p.x - 0.16 + i * 0.12, p.y + s * 0.265, hz + 0.44), ST_D, Vector3(0, s, 0))


# ------------------------------------------------------------------ nose armour
## Thick blocks bolted side by side over glacis and bow edge on brackets, the towing eyes left free below (after the block sets of the M60).
static func _nose(S: Array, T: Dictionary, k: Array, hk: float) -> void:
	var pt := M.part(S, 2.0)
	var xa := float(k[0])
	var za := float(k[1])
	var xt := float(k[2])
	var zt := float(k[3])
	var zb := float(k[4])
	var w := float(k[5])
	var prof := [Vector2(xa, za + 0.02), Vector2(xa + 0.1, za + 0.2), Vector2(xt + 0.38, zt + 0.16), Vector2(xt + 0.43, zt + 0.06), Vector2(xt + 0.38, zb + 0.08), Vector2(xt - 0.02, zb),
		Vector2(xt - 0.02, zt)]
	var n := 4
	for i in n:
		var y0 := lerpf(-w, w, float(i) / n) + 0.025
		var y1 := lerpf(-w, w, float(i + 1) / n) - 0.025
		_extr(pt, T, prof, y0, y1, L.rp(ST if i % 2 == 0 else ST2))
		var top := Vector3(prof[2].x - prof[1].x, 0, prof[2].y - prof[1].y)
		var nt := Vector3(-top.z, 0, top.x).normalized()
		for u: float in [0.12, 0.5, 0.88]:
			for y: float in [y0 + 0.1, y1 - 0.1]:
				if hk >= 2.0 or u != 0.5:
					M.dpx(pt, T, Vector3(prof[1].x, y, prof[1].y) + top * u + nt * 0.012, BOLT, nt)
		M.dline(pt, T, Vector3(prof[1].x, y0, prof[1].y) + top * 0.5 + nt * 0.012, Vector3(prof[1].x, y1, prof[1].y) + top * 0.5 + nt * 0.012, BAR_D, nt)
		for y: float in [y0 + 0.1, y1 - 0.1]:
			M.dpx(pt, T, Vector3(xt + 0.42, y, (zt + zb) * 0.5 + 0.08), BOLT, Vector3(1, 0, 0))
	for s: float in [-1.0, 1.0]:
		L.beam(pt, T, Vector3(xt - 0.1, s * w * 0.5, zb - 0.03), Vector3(xt + 0.34, s * w * 0.5, zb + 0.04), 0.12, 0.08, L.rp(ST_D))       # bracket under the seam
		for q: float in [-0.09, 0.09]:                                                                            # towing eye
			L.rod(pt, T, Vector3(xt + 0.3, s * w * 0.5 + q, zb + 0.02), Vector3(xt + 0.52, s * w * 0.5 + q, zb - 0.06), 0.03, L.rp(ST_D), 4)
		L.rod(pt, T, Vector3(xt + 0.52, s * w * 0.5 - 0.09, zb - 0.06), Vector3(xt + 0.52, s * w * 0.5 + 0.09, zb - 0.06), 0.03, L.rp(ST_D), 4)


static func _extr(pt: Dictionary, T: Dictionary, prof: Array, y0: float, y1: float, rp: Array) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in prof:
		c += p
	c /= float(prof.size())
	var ref := Vector3(c.x, (y0 + y1) * 0.5, c.y)
	for i in prof.size():
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[(i + 1) % prof.size()]
		M.face(pt, T, [Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y)], ref, rp)
	for y: float in [y0, y1]:
		M.face(pt, T, prof.map(func(p): return Vector3(p.x, y, p.y)), ref, rp)
