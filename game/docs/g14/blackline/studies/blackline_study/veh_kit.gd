extends RefCounted
## Shared drawing helpers for the three Blackline vehicles (dropship.gd, transport.gd, pod.gd).
## Metres; x forward, y RIGHT, z up; ground at z = 0. Builds on the robot's own helpers and ramps (blackline_model.gd).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")
const Z := Vector3(0, 0, 1)

# extra ramps: hull skin sits between the robot's armour (PL) and raised armour (PH); tyre rubber; scorched metal; glowing metal
static var HL := B.ramp([[14, 15, 18], [25, 26, 30], [38, 40, 45], [55, 58, 65], [78, 82, 90], [150, 156, 167]])
static var RB := B.ramp([[9, 9, 10], [17, 17, 19], [27, 27, 30], [40, 41, 44], [56, 58, 62], [92, 95, 101]])
static var SC := B.ramp([[16, 12, 11], [32, 24, 21], [52, 40, 34], [80, 62, 52], [112, 90, 76], [168, 146, 128]])
static var IN := B.ramp([[16, 17, 20], [30, 32, 36], [46, 49, 55], [66, 70, 78], [92, 97, 106], [150, 156, 166]])   # cabin inside

static func rf(a: float, b: float) -> float:
	return B.rng.randf_range(a, b)

## A polygon seen from the side away from ref. Bent quads are split, and keep one tone.
static func fc(pt, F, pts: Array, ref: Vector3, rp: Array, o := {}) -> void:
	if pts.size() == 4:
		var n: Vector3 = (pts[2] - pts[0]).cross(pts[3] - pts[1])
		if n.length() < 1e-9:
			return
		n = n.normalized()
		if absf(n.dot(pts[1] - pts[0])) > 0.006:
			var c: Vector3 = (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
			if n.dot(c - ref) < 0.0:
				n = -n
			var q := o.duplicate()
			q["t"] = int(o.get("t", M.tone(M.wdir(F, n))))
			q["edge"] = false
			M.face(pt, F, [pts[0], pts[1], pts[2]], ref, rp, q)
			M.face(pt, F, [pts[0], pts[2], pts[3]], ref, rp, q)
			return
	M.face(pt, F, pts, ref, rp, o)

## Panel with thickness: outer skin pts, inner skin moved by d, closed edges.
static func shell(pt, F, pts: Array, d: Vector3, rp: Array, rin: Array, o := {}) -> void:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var mid := c + d * 0.5
	var inn: Array = pts.map(func(p): return p + d)
	fc(pt, F, pts, mid, rp, o)
	fc(pt, F, inn, mid, rin, {"edge": o.get("edge", true)})
	for i in pts.size():
		var k := (i + 1) % pts.size()
		fc(pt, F, [pts[i], pts[k], inn[k], inn[i]], mid, rp, {"dt": 1})

## Raised plate with worn rim and corner bolts.
static func pl(pt, F, pts: Array, n: Vector3, th: float, bev: float, rp: Array, den := 0.25, bolts := true, o := {}) -> Array:
	n = n.normalized()
	var t := B.plate(pt, F, pts, n, th, bev, rp, o)
	wear(pt, F, t, n, den)
	if bolts:
		var c := Vector3.ZERO
		for p in t:
			c += p
		c /= float(t.size())
		for p in t:
			bolt(pt, F, p + (c - p).normalized() * minf(0.07, (c - p).length() * 0.3), n)
	return t

static func bolt(pt, F, c: Vector3, n: Vector3, r := 0.016) -> void:
	B.disc(pt, F, c + n * 0.003, n, r, B.SEAM, 6)
	B.disc(pt, F, c + n * 0.005, n, r * 0.5, B.CHIP.darkened(0.35), 5)

## Bright chips along the closed outline p (or an open line).
static func wear(pt, F, p: Array, n: Vector3, den := 0.25, closed := true) -> void:
	for i in (p.size() if closed else p.size() - 1):
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % p.size()]
		var ln := a.distance_to(b)
		var x := rf(0.0, 0.08)
		while x < ln:
			var l := rf(0.015, 0.075)
			if B.rng.randf() < den:
				M.dline(pt, F, a.lerp(b, x / ln) + n * 0.005, a.lerp(b, minf(1.0, (x + l) / ln)) + n * 0.005, B.CHIP.darkened(rf(0.05, 0.5)), n)
			x += l + rf(0.02, 0.07)

static func seam(pt, F, p: Array, n: Vector3, col := B.SEAM) -> void:
	for i in p.size() - 1:
		M.dline(pt, F, p[i] + n * 0.004, p[i + 1] + n * 0.004, col, n)

static func mark(pt, F, pts: Array, n: Vector3, col: Color, team := false) -> void:
	M.dpoly(pt, F, pts.map(func(p): return p + n * 0.006), col, n, team)

## Thin red light from a to b, w wide (halo only when lit).
static func strip(pt, F, a: Vector3, b: Vector3, w: float, n: Vector3, glow := 0.10) -> void:
	n = n.normalized()
	var v := (b - a).cross(n).normalized() * w * 0.5
	var on := Color8(60, 14, 12).lerp(B.RED, B.lit)
	M.dpoly(pt, F, [a - v * 1.9 + n * 0.004, b - v * 1.9 + n * 0.004, b + v * 1.9 + n * 0.004, a + v * 1.9 + n * 0.004], B.SEAM, n)
	M.dpoly(pt, F, [a - v + n * 0.007, b - v + n * 0.007, b + v + n * 0.007, a + v + n * 0.007], on, n)
	if B.lit > 0.3 and glow > 0.0:
		M.dpoly(pt, F, [a - v * 5.0 + n * 0.012, b - v * 5.0 + n * 0.012, b + v * 5.0 + n * 0.012, a + v * 5.0 + n * 0.012], Color(1.0, 0.12, 0.07, glow * B.lit), n)

## Slotted vent on a flat face: centre c, half vectors u (along the slats) and v (across), k slats.
static func vent(pt, F, c: Vector3, u: Vector3, v: Vector3, n: Vector3, k := 5) -> void:
	n = n.normalized()
	mark(pt, F, [c - u - v, c + u - v, c + u + v, c - u + v], n, B.SEAM)
	for i in k:
		var w := v * (-1.0 + 2.0 * (i + 0.5) / k)
		M.dline(pt, F, c + w - u * 0.94 + n * 0.010, c + w + u * 0.94 + n * 0.010, Color8(58, 61, 68), n)

## Hydraulic ram: barrel of length lb fixed at a, bright rod out to b.
static func ram(pt, F, a: Vector3, b: Vector3, r: float, lb: float) -> void:
	var d := (b - a).normalized()
	lb = minf(lb, a.distance_to(b) * 0.96)
	B.rod(pt, F, a, a + d * lb, r, B.PH, 8)
	B.rod(pt, F, a + d * (lb - 0.02), a + d * (lb + r * 0.8), r * 1.18, B.FR, 8)
	B.rod(pt, F, a + d * lb, b, r * 0.55, B.ST, 6)
	for q: Vector3 in [a, b]:
		var side := d.cross(Z).normalized() if absf(d.z) < 0.95 else Vector3(0, 1, 0)
		B.rod(pt, F, q - side * r * 1.3, q + side * r * 1.3, r * 1.05, B.FR, 8)

## Piano hinge from a to b: k knuckles.
static func hinge(pt, F, a: Vector3, b: Vector3, r: float, k := 7) -> void:
	for i in k:
		B.rod(pt, F, a.lerp(b, (i + 0.06) / k), a.lerp(b, (i + 0.94) / k), r, B.PH if i % 2 == 0 else B.FR, 6)

## Ring of quads / a disc fan with round edges and no facet lines.
static func ring(pt, F, c: Vector3, ax: Vector3, r0: float, h0: float, r1: float, h1: float, rp: Array, inward := false, n := 28, o := {}) -> void:
	ax = ax.normalized()
	var u := ax.cross(Z)
	if u.length() < 0.05:
		u = Vector3(1, 0, 0)
	u = u.normalized()
	var v := ax.cross(u)
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var ea := u * cos(a) + v * sin(a)
		var eb := u * cos(b) + v * sin(b)
		var q := [c + ea * r0 + ax * h0, c + eb * r0 + ax * h0, c + eb * r1 + ax * h1, c + ea * r1 + ax * h1]
		var m: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		var ref := c + ax * (h0 + h1) * 0.5
		if absf(h1 - h0) < 0.0001:
			ref = m - ax
		elif inward:
			ref = m + (m - ref)
		var p := {"edge": false}
		p.merge(o)
		M.face(pt, F, q, ref, rp, p)

# ---------------------------------------------------------------- racks
## One robot rack. F: origin on the floor under the robot, x = the way it faces. grip 0 open .. 1 closed on the robot. h = height of the shoulder clamps.
static func rack(S: Array, F: Dictionary, grip := 1.0, back := 0.26, h := 1.42) -> void:
	var pt := M.part(S, 1)
	B.bx(pt, F, -back, -back + 0.07, -0.13, 0.13, 0.05, h + 0.30, B.PH, 0.02)
	B.bx(pt, F, -back + 0.05, -back + 0.13, -0.085, 0.085, 0.92, 1.06, B.FR, 0.02)     # lumbar pad
	B.bx(pt, F, -back + 0.05, -back + 0.11, -0.10, 0.10, h - 0.10, h + 0.06, B.FR, 0.02)
	for s: float in [-1.0, 1.0]:   # clamps swing in over the shoulders, foot shoes on the floor
		var a := lerpf(1.45, 0.12, grip)
		var p := Vector3(-back + 0.05, s * 0.15, h + 0.02)
		var e := p + Vector3(0.0, s * 0.20, 0.05)
		var d := Vector3(cos(a), s * sin(a) * 0.9, 0.0)
		B.rod(pt, F, p - Vector3(0, s * 0.05, 0), e, 0.028, B.ST, 8)
		B.rod(pt, F, e, e + d * 0.30, 0.030, B.PH, 6)
		B.rod(pt, F, e + d * 0.30, e + d * 0.30 + Vector3(0, -s * 0.10 * grip, -0.05), 0.026, B.FR, 6)
		B.bx(pt, F, -0.15, 0.20, s * 0.14 - 0.075, s * 0.14 + 0.075, 0.0, 0.025, B.ST, 0.01)
	strip(pt, F, Vector3(-back + 0.072, 0, 0.30), Vector3(-back + 0.072, 0, 0.78), 0.018, Vector3(1, 0, 0), 0.0)
	strip(pt, F, Vector3(-back + 0.072, -0.07, h + 0.24), Vector3(-back + 0.072, 0.07, h + 0.24), 0.022, Vector3(1, 0, 0), 0.0)

## Standing locked in a rack: heels against the back plate, rifle flat on the chest, muzzle down.
static func rack_pose(sway := 0.0) -> Dictionary:
	return R.full({"pel": Vector3(0.0, 0, 1.115), "cpitch": 0.02, "hpitch": -0.10 + sway, "fl": Vector3(0.0, -0.14, 0.025), "fr": Vector3(0.0, 0.14, 0.025),
		"flyaw": -0.06, "fryaw": 0.06, "rp": Vector3(0.245, 0.12, 1.640), "rd": Vector3(0.05, -0.45, -0.89), "ru": Vector3(0.30, -0.95, 0.12), "lgrip": 0.52,
		"polel": Vector3(-0.5, -0.8, -0.6), "poler": Vector3(-0.5, 0.8, -0.6), "cl": "flat", "cr": "flat"})

static func at(o: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Z, yaw), o)

# ---------------------------------------------------------------- whole-scene helpers
static func move(S: Array, from: int, X: Transform3D) -> void:
	if X != Transform3D.IDENTITY:
		R._move(S, from, S.size(), X)

## Cut everything below the ground away (landed pod nose, spikes). Use after move().
static func clip_ground(S: Array, from: int, z0 := 0.0) -> void:
	for i in range(from, S.size()):
		var keep: Array = []
		for f in S[i].f:
			var w := _cut(f.w, z0)
			if w.size() >= 3:
				f.w = w
				keep.append(f)
		S[i].f = keep
		var kd: Array = []
		for d in S[i].dec:
			var low := INF
			for k in ["a", "b"]:
				if d.has(k):
					low = minf(low, d[k].z)
			if d.has("w"):
				d.w = _cut(d.w, z0)
				if (d.w as PackedVector3Array).size() < 3:
					continue
				low = z0
			if low >= z0 or d.k == "puff":
				kd.append(d)
		S[i].dec = kd

static func _cut(w: PackedVector3Array, z0: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in w.size():
		var a := w[i]
		var b := w[(i + 1) % w.size()]
		if a.z >= z0:
			o.append(a)
		if (a.z >= z0) != (b.z >= z0):
			o.append(a.lerp(b, (z0 - a.z) / (b.z - a.z)))
	return o

## Turn parts into shadow casters only: nothing is painted, the shadow stays. Clips that draw a vehicle in effects() (which casts
## no shadow) call this from props() on a second copy.
static func shadow_only(S: Array, from: int) -> void:
	for i in range(from, S.size()):
		S[i].dec = []
		for f in S[i].f:
			f.n = Vector3.ZERO

static func env(k: String, d := "") -> String:
	return OS.get_environment(k) if OS.has_environment(k) else d
