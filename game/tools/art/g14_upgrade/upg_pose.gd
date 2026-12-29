## Pose state for the art upgrade models. The lane wrapper sets `a` (the REBUILD12 pose keys) before it calls a model;
## the shared helpers (tracks, wheels, rotors, barrels) read it here, so every model that uses them moves.
const M = preload("res://tools/art/g7_cn_mesh.gd")

static var a := {}
static var spinS = null          # the real scene while only the spinning parts are drawn (a.spin_only)
static var _info := {}
static var cnt := {"hd": 0, "disc": 0, "lk": 0, "wa": 0, "rec": 0}


static func f(k: String, d := 0.0) -> float:
	return float(a.get(k, d))



## Only the separately turning part (turret, roof gun) is drawn, or the vehicle without it (up14_parts.gd).
static func only() -> bool:
	return f("only") > 0.0


static func bare() -> bool:
	return f("bare") > 0.0


## Has launch tube i fired already? a.shots = rockets gone.
static func fired(i: int) -> bool:
	return i < int(f("shots"))


## Transform T turned up by el about the hinge h (its own x forward).
static func tilt(T: Dictionary, h: Vector3, el: float) -> Dictionary:
	return T if el == 0.0 else M.sub(M.sub(T, h, 0.0, el), -h)


## The two elevation rams under a launcher tilted by el about h: from a on the base to b on the launcher (y on both sides).
static func rams(pt: Dictionary, T: Dictionary, h: Vector3, el: float, a0: Vector3, b0: Vector3) -> void:
	if el == 0.0:
		return
	var L := load("res://tools/art/g12_lib.gd")
	for s: float in [-1.0, 1.0]:
		var p := Vector3(a0.x, a0.y * s, a0.z)
		var d := b0 - h
		var q := Vector3(h.x + d.x * cos(el) - d.z * sin(el), b0.y * s, h.z + d.x * sin(el) + d.z * cos(el))
		L.rod(pt, T, p, q, 0.06, L.rp(Color8(150, 154, 158)), 6)
		L.rod(pt, T, p, p.lerp(q, 0.55), 0.11, L.rp(Color8(46, 48, 46)), 6)
		L.beam(pt, T, Vector3(h.x + 1.3, a0.y * s * 0.8, a0.z), Vector3(h.x - 0.05, a0.y * s * 0.8, h.z - 0.04), 0.2, 0.16, L.rp(Color8(92, 98, 94)))
		L.cylr(pt, T, h.x, h.z, minf(a0.y * s * 0.66, a0.y * s * 0.95), maxf(a0.y * s * 0.66, a0.y * s * 0.95), 0.13, L.rp(Color8(150, 154, 158)), 8, {"edge": false})


## Metres travelled in this frame.
static func dist() -> float:
	return f("ph") if a.has("ph") else f("D")


## Angle a wheel of radius r has turned.
static func wa(r: float) -> float:
	cnt.wa += 1
	cnt["wr"] = r
	return -dist() / maxf(r, 0.01)


## Shift of a track link of pitch p along the run.
static func lk(p: float) -> float:
	cnt.lk += 1
	return -fposmod(dist(), p)


static func off() -> bool:
	return bool(a.get("spin_off", false))


## Extra angle of a rotor / prop / fan with nb blades.
static func ph(nb: int) -> float:
	cnt.hd += 1
	cnt["nb"] = nb
	return TAU / float(maxi(1, nb)) * (f("spin") if a.has("spin") else f("rot"))


## The part a spinning piece is drawn into.
static func rpt(pt: Dictionary) -> Dictionary:
	if spinS == null or pt.has("spin"):
		return pt
	var p := M.part(spinS, float(pt.layer), float(pt.bias))
	p["spin"] = true
	return p


static func disc(pt: Dictionary, T: Dictionary, pts: Array, col: Color, nl := Vector3.ZERO) -> void:
	if off():
		return
	M.dpoly(rpt(pt), T, pts, col, nl)


static func bl(pt: Dictionary, T: Dictionary, p0: Vector3, p1: Vector3, col: Color, nl := Vector3.ZERO) -> void:
	if off():
		return
	M.dline(rpt(pt), T, p0, p1, col, nl)


## Recoiling barrel: the transform moved back along its own x by rec * travel.
static func rT(T: Dictionary, travel := 0.3) -> Dictionary:
	cnt.rec += 1
	var r := f("rec")
	return T if r == 0.0 else M.sub(T, Vector3(-r * travel, 0, 0))


# ------------------------------------------------------------------ surface queries on a built scene (identity pose)
static func _in2(px: float, py: float, xs: PackedFloat32Array, ys: PackedFloat32Array) -> bool:
	var c := false
	var n := xs.size()
	var j := n - 1
	for i in n:
		if (ys[i] > py) != (ys[j] > py) and px < (xs[j] - xs[i]) * (py - ys[i]) / (ys[j] - ys[i]) + xs[i]:
			c = not c
		j = i
	return c


## Highest (dir 1) or lowest (dir -1) surface point straight above / below (x, y). Returns [point, normal] or [].
static func vert(S: Array, x: float, y: float, dir := 1.0) -> Array:
	var best := []
	for p in S:
		for fc in p.f:
			var n: Vector3 = fc.n
			if absf(n.z) < 0.05:
				continue
			var w: PackedVector3Array = fc.w
			var xs := PackedFloat32Array()
			var ys := PackedFloat32Array()
			for q in w:
				xs.append(q.x)
				ys.append(q.y)
			if not _in2(x, y, xs, ys):
				continue
			var c: Vector3 = fc.c
			var z := c.z - (n.x * (x - c.x) + n.y * (y - c.y)) / n.z
			if best.is_empty() or z * dir > (best[0] as Vector3).z * dir:
				best = [Vector3(x, y, z), n if n.z * dir > 0.0 else -n]
	return best


## Outermost surface point on side s (+1 right, -1 left) at (x, z). Returns [point, normal] or [].
static func side(S: Array, x: float, z: float, s: float) -> Array:
	var best := []
	for p in S:
		for fc in p.f:
			var n: Vector3 = fc.n
			if absf(n.y) < 0.05:
				continue
			var w: PackedVector3Array = fc.w
			var xs := PackedFloat32Array()
			var zs := PackedFloat32Array()
			for q in w:
				xs.append(q.x)
				zs.append(q.z)
			if not _in2(x, z, xs, zs):
				continue
			var c: Vector3 = fc.c
			var y := c.y - (n.x * (x - c.x) + n.z * (z - c.z)) / n.y
			if best.is_empty() or y * s > (best[0] as Vector3).y * s:
				best = [Vector3(x, y, z), n if n.y * s > 0.0 else -n]
	return best


static func bbox(S: Array) -> AABB:
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := -lo
	for p in S:
		for fc in p.f:
			for q in fc.w:
				lo = lo.min(q)
				hi = hi.max(q)
	return AABB(lo, hi - lo)


## Facts about a model, measured once from its neutral pose: bounding box, battle damage spots, engine smoke point,
## landing gear feet. `fly` models get gear points under the hull; ground models get side and deck damage.
static var _s0 := {}


## The model's top surface under (x, y) in model metres, measured on the rest pose: [point, normal] or [].
static func top(id: String, x: float, y: float) -> Array:
	return vert(_s0[id], x, y) if _s0.has(id) else []


static func info(id: String, lib: Script, fn: String, fly: bool, hint := {}) -> Dictionary:
	if _info.has(id):
		return _info[id]
	var keep := a
	var ks = spinS
	a = {}
	spinS = null
	var S: Array = []
	lib.call(fn, S, M.pose(Vector2.ZERO, 0.0), {})
	a = keep
	spinS = ks
	_s0[id] = S
	var bb := bbox(S)
	var L := bb.size.x
	var W := bb.size.y
	var H := bb.size.z
	var cx := bb.position.x + L * 0.5
	var z0 := bb.position.z
	var sz := clampf(L * 0.055, 0.26, 1.6)
	var spots: Array = []
	var cand: Array = []
	if fly:
		cand = [["v", cx + L * 0.12, 0.0], ["v", cx - L * 0.1, W * 0.2], ["v", cx - L * 0.22, -W * 0.14]]
	else:
		cand = [["s", cx + L * 0.16, z0 + H * 0.42, 1.0], ["s", cx - L * 0.12, z0 + H * 0.42, -1.0], ["v", cx - L * 0.2, W * 0.14], ["v", cx + L * 0.2, -W * 0.12]]
	for c in hint.get("dmg", cand):
		var h := vert(S, float(c[1]), float(c[2])) if String(c[0]) == "v" else side(S, float(c[1]), float(c[2]), float(c[3]))
		if not h.is_empty():
			spots.append([h[0], h[1], sz * (1.0 if spots.is_empty() else 0.8)])
	var eh := vert(S, cx - L * float(hint.get("eng", 0.32)), 0.0)
	if eh.is_empty():
		eh = vert(S, cx - L * 0.15, 0.0)
	var eng: Vector3 = eh[0] if not eh.is_empty() else Vector3(cx - L * 0.3, 0, z0 + H * 0.8)
	var gear: Array = []
	var glen := 0.0
	if fly:
		glen = float(hint.get("glen", 0.0))
		var gp: Array = hint.get("gear_at", [[0.3, 0.0], [-0.1, 0.16], [-0.1, -0.16]])
		for g in gp:
			var h := vert(S, cx + L * float(g[0]), W * float(g[1]), -1.0)
			if h.is_empty():
				h = vert(S, cx + L * float(g[0]), 0.0, -1.0)
			if not h.is_empty():
				gear.append(h[0])
	# engine nozzles: the hot-coloured faces in the rear half, grouped left / centre / right
	var hs := {}
	for p in S:
		for fc in p.f:
			var rp: Array = fc.rp
			if rp.size() < 3 or not (rp[rp.size() / 2] is Color):
				continue
			var col: Color = rp[rp.size() / 2]
			var c: Vector3 = fc.c
			if col.r > 0.78 and col.g > 0.3 and col.g < 0.86 and col.b < 0.45 and c.x < cx:
				var k := 0 if absf(c.y) < 0.15 else int(signf(c.y))
				if not hs.has(k):
					hs[k] = [Vector3.ZERO, 0, 1e9]
				hs[k][0] += c
				hs[k][1] += 1
				hs[k][2] = minf(float(hs[k][2]), c.x)
	var noz: Array = []
	for k in hs:
		var m: Vector3 = hs[k][0] / float(hs[k][1])
		noz.append(Vector3(float(hs[k][2]), m.y, m.z))
	noz = hint.get("noz", noz)
	eng = hint.get("eng_at", eng)
	var d := {"bb": bb, "spots": spots, "eng": eng, "gear": gear, "glen": glen, "L": L, "W": W, "H": H, "z0": z0, "noz": noz}
	_info[id] = d
	return d
