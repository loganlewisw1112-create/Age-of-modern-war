extends RefCounted
## Turnaround. The ship stands scorched on its legs, lights on standby, belly launchers swung out and empty. Six robots work it like a pit crew, all at once:
## A and B carry missiles between them and ram two into the right launcher, C pulls the glowing barrel out of the nose gun and locks a cold one in,
## D and E on a work stand lift the burnt jaw plate off and weld a new one on, F watches all three and signals clear. Launchers shut, lights run from nose to tail, the nose gun wakes.
## One-shot. World metres = ship frame (x forward, y right). The picture stands still.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 15.6
const CAM := Vector2(7.45, 0.0)

# ---- missiles: robots reach the launcher, tail in the tube, home
const ARR := [1.45, 9.25]
const HOME := [3.75, 11.55]
const GRAB := 6.32           # hands close on the second one
const UPM := 6.50            # it leaves the rack
const TY := [3.304, 3.682]   # tube lines: middle, outer (bottom row)
const RACKY := 6.24
const RACKZ := 0.92
const HOLD := 1.26           # carrying height
const GAP := 0.40            # robot to missile axis
const AX := 4.42             # where A and B stand along the ship
const BX := 5.16
const S0 := 1.45             # missile clear of the tube
# ---- barrel
const YANK := 0.62
const OUT := [1.30, 2.10]
const LAY := 3.30
const TAKE := 4.75
const SEAT := 7.25
const LOCKED := 7.70
# ---- plate
const POP := 1.42
const DOWN := 2.95
const LIFT := 3.95
const SLAM := 6.10
const WELD := [[7.10, 7.95], [8.25, 9.15]]
const JUMP := 11.12
const LAND := 11.80
# ---- the end
const CLEAR := 13.05         # F's arm comes down
const SHUT := [12.60, 13.75]
const WAKE := [13.10, 14.50]
const GUN := 13.90

static func info() -> Dictionary:
	return {"title": "Dropship: turnaround", "len": LEN, "loop": false, "cw": 202, "ch": 138, "px": 0.5, "py": 0.595, "views": [311, 0], "K": 6}

static func ground(_t: float) -> Vector2:
	return CAM

# ================================================================ curves
static func k1(ks: Array, t: float) -> float:
	return Q.c1(ks, t)

static func k3(ks: Array, t: float) -> Vector3:      # rows [t, Vector3]
	var o := Q.ch(ks.map(func(q): return [q[0], q[1].x, q[1].y, q[1].z]), t)
	return Vector3(o[0], o[1], o[2])

static func hit(t: float, t0: float, tau := 0.09, up := 0.02) -> float:      # one knock
	var d := t - t0
	return 0.0 if d <= 0.0 else exp(-d / tau) * minf(1.0, d / up)

static func ring(t: float, t0: float, tau := 0.12, w := 24.0) -> float:
	var d := t - t0
	return 0.0 if d <= 0.0 else exp(-d / tau) * sin(d * w)

static func bump(t: float, a: float, b: float, c: float) -> float:
	return R.ss(a, b, t) * (1.0 - R.ss(b, c, t))

# ================================================================ ship
static func hull(t: float) -> Transform3D:      # the springs of the legs take every blow
	var z := 0.0
	var r := 0.0
	for h: float in HOME:
		z -= 0.007 * ring(t, h, 0.22, 15.0)
		r += 0.0012 * ring(t, h, 0.25, 13.0)
	z -= 0.004 * ring(t, SLAM, 0.18, 16.0) + 0.009 * ring(t, SHUT[1], 0.24, 15.0)
	return Transform3D(Basis(Vector3(1, 0, 0), r), Vector3(0, 0, z))

static func out(t: float) -> float:
	return R.curve([[SHUT[0], 1.0], [SHUT[1] - 0.12, 0.07, "s"], [SHUT[1], 0.0, "l"]], t)

static func state(t: float) -> Dictionary:
	var g := {"chin": FX.REST.chin + chin(t)}
	return {"t": t, "X": hull(t), "missiles": snappedf(out(t), 0.005), "wake": R.ss(0.0, 1.0, (t - WAKE[0]) / (WAKE[1] - WAKE[0])), "guns": g}

static func chin(t: float) -> Vector2:      # wakes: a twitch, looks right, left, settles
	var y := k1([[GUN, 0.0], [GUN + 0.10, 0.07], [GUN + 0.20, 0.0], [GUN + 0.32, 0.0], [GUN + 0.60, 0.50], [GUN + 0.80, 0.46], [GUN + 1.16, -0.17], [GUN + 1.30, -0.15], [GUN + 1.60, 0.0]], t)
	var p := k1([[GUN, 0.0], [GUN + 0.08, 0.09], [GUN + 0.22, 0.02], [GUN + 0.58, 0.24], [GUN + 0.80, 0.24], [GUN + 1.20, 0.12], [GUN + 1.60, 0.17]], t)
	return Vector2(y, p)

static func launcher(o: float) -> Transform3D:      # frame of the right launcher, ship frame
	var e := R.ss(0.0, 0.8, o)
	var b := FX._basis(Vector2(0, -0.20 * e))
	return Transform3D(b, FX.tp(Vector3(1.72, lerpf(1.94, 2.36, e), lerpf(0.02, -0.50, e))))

static var BURN := B.ramp([[9, 8, 8], [17, 14, 13], [28, 23, 21], [42, 35, 31], [60, 51, 45], [98, 84, 74]])
static var RUST := B.ramp([[15, 13, 12], [30, 25, 22], [48, 39, 34], [70, 57, 49], [94, 77, 66], [132, 112, 98]])
static var MB := B.ramp([[24, 25, 28], [42, 44, 49], [63, 66, 72], [88, 92, 99], [116, 121, 129], [178, 184, 194]])      # missile skin
static var RD := B.ramp([[70, 14, 12], [112, 24, 18], [150, 34, 26], [186, 46, 34], [214, 66, 50], [240, 120, 100]])
const BLOTS := [[Vector3(0.55, 2.35, 4.75), 1.05], [Vector3(0.9, 2.35, 5.45), 0.55], [Vector3(6.1, 2.7, 5.55), 0.70], [Vector3(5.5, 2.7, 5.15), 0.42], [Vector3(10.4, 2.2, 5.1), 0.70], [Vector3(11.0, 1.9, 5.45), 0.40], [Vector3(-2.6, 1.9, 5.75), 1.0], [Vector3(12.6, 1.4, 3.7), 0.75], [Vector3(8.9, 7.7, 5.6), 0.80], [Vector3(6.6, 8.3, 4.6), 0.55], [Vector3(7.3, 8.3, 4.9), 0.35], [Vector3(8.7, 8.7, 4.2), 0.45], [Vector3(4.9, 2.5, 4.3), 0.40], [Vector3(2.3, 1.4, 6.0), 0.55], [Vector3(7.6, 0.9, 6.7), 0.60], [Vector3(-0.6, 2.2, 4.5), 0.35], [Vector3(3.1, 3.9, 2.95), 0.55], [Vector3(8.8, -0.9, 6.0), 0.8]]

## Soot: ragged dark patches cut to the plates they lie on, three layers deep.
static func scorch(S: Array) -> void:
	for p: Dictionary in S:
		var add: Array = []
		for f: Dictionary in p.f:
			if (f.w as PackedVector3Array).size() > 8:
				continue
			for bi in BLOTS.size():
				var c: Vector3 = BLOTS[bi][0]
				var r: float = BLOTS[bi][1]
				var n: Vector3 = f.n
				var h := n.dot(c - (f.c as Vector3))
				if absf(h) > r * 0.8 or n.dot(Vector3(0, 0.7, 0.7)) < -0.1:
					continue
				var u := n.cross(Z)
				u = Vector3(1, 0, 0) if u.length() < 0.05 else u.normalized()
				var v := n.cross(u)
				var o := c - n * h
				var rr := sqrt(r * r - h * h)
				for l in 4:
					var w: PackedVector3Array = f.w
					var q := PackedVector3Array()
					for i in 16:
						var a := TAU * i / 16.0
						var k := rr * (1.0 - 0.21 * l) * (0.62 + 0.55 * FX.hs(i + bi * 17.0, 2.0 + l))
						q.append(o + u * cos(a) * k * 1.35 + v * sin(a) * k)
					w = clip(q, w, n)
					if w.size() >= 3:
						add.append({"k": "poly", "w": w, "col": Color(0.030, 0.024, 0.021, [0.25, 0.30, 0.34, 0.40][l]), "team": false, "n": n})
		p.dec.append_array(add)

static func clip(q: PackedVector3Array, w: PackedVector3Array, n: Vector3) -> PackedVector3Array:      # polygon q cut by the convex plate w
	var c := Vector3.ZERO
	for p in w:
		c += p
	c /= float(w.size())
	for i in w.size():
		var a := w[i]
		var e := w[(i + 1) % w.size()] - a
		if e.length() < 1e-4:
			continue
		var m := e.cross(n).normalized()
		if m.dot(c - a) < 0.0:
			m = -m
		var o := PackedVector3Array()
		for j in q.size():
			var x := q[j]
			var y := q[(j + 1) % q.size()]
			var dx := m.dot(x - a)
			var dy := m.dot(y - a)
			if dx >= 0.0:
				o.append(x)
			if (dx >= 0.0) != (dy >= 0.0):
				o.append(x.lerp(y, dx / (dx - dy)))
		q = o
		if q.size() < 3:
			return q
	return q

static var _done: Array = []
static func parts(st: Dictionary) -> Array:      # FX.ship from its own cached pieces, with soot on them and with the barrel, the jaw plate and the missiles left out
	var ks := st.duplicate()
	ks.erase("t")
	for l: Array in _done:
		if l[0] == ks:
			return l[1]
	var p := FX.full(st)
	var X: Transform3D = p.X
	var T := M.pose(Vector2.ZERO, 0.0)
	var w := float(p.wake)
	var o: Array = []
	FX._put(o, FX._piece("rr_fix", [0.0], false, func(S: Array) -> void:
		D.fore(S, T)
		for s: float in [-1.0, 1.0]:
			D.side(S, T, s)
			D.fin(S, T, s)
			D.wing_pod(S, T, s)
		D.roof(S, T)
		D.boom(S, T)
		D._grow(S, 0)
		scorch(S)), X, w)
	var hd := FX._piece("rr_head", [0.0], false, func(S: Array) -> void:
		D.head(S, T)
		FX._split(S, FX._chin)
		D._grow(S, 0)
		var J := jaw()
		S[0].f = S[0].f.filter(func(f): return not on_jaw(J, f.c))
		S[0].dec = S[0].dec.filter(func(f): return not on_jaw(J, f.w[0] if f.has("w") else f.a))
		S[1].f = S[1].f.filter(func(f): return not (f.rp == B.GN or (f.c - PIV).dot(BD) > 1.55))
		scorch([S[0]]))
	FX._put(o, [hd[0]], X, w)
	FX._put(o, [hd[1]], X * gunx(p.guns.chin), w)
	for s: float in [-1.0, 1.0]:
		var nm := "rear_l" if s < 0.0 else "rear_r"
		var tu := FX._piece(nm, [0.0], true, func(S: Array) -> void:
			D.turret(S, T, s, 0.0)
			FX._split(S, func(k: String, i: int, ps: Array) -> bool: return i >= 34 if k == "f" else (ps[0] as Vector3).z > 1.36))
		FX._put(o, [tu[0]], X, w)
		FX._put(o, [tu[1]], X * FX._about(FX.tp(Vector3(-5.5, s * 2.12, 1.82)), FX._basis(p.guns.get(nm, FX.REST[nm])) * Basis(Z, PI + s * 0.25).inverse()), w)
		FX._put(o, FX._piece("rr_launch%d" % int(s), [0.0, p.missiles], false, func(S: Array) -> void:
			D.launcher(S, T, s, float(p.missiles))
			for q: Dictionary in S:
				q.f = q.f.filter(func(f): return f.rp != B.KN)      # empty tubes
			D._grow(S, 0)), X, w)
	FX._put(o, FX._piece("roof", [0.0, 0.0, 0.0], true, func(S: Array) -> void: D.roof_bay(S, T, 0.0, 0.0)), X, w)
	FX._put(o, FX._piece("door", [0.0, 0.0, 0.0], true, func(S: Array) -> void: D.door(S, T, 0.0, 0.0)), X, w)
	for i in 4:
		var th := FX._piece("rr_eng%d" % i, [0.0], false, func(S: Array) -> void:
			D.thruster(S, T, D.ENG[i][0], D.ENG[i][1], 0.0, 0.0)
			D._grow(S, 0)
			if i == 0:
				scorch(S))
		FX._put(o, th, X, w)
		FX._put_leg(o, FX._piece("leg%d" % i, [0.0, 1.0], true, func(S: Array) -> void: D.leg(S, T, i, 1.0)), i, X, w, FX.pad(p, i))
	for i in 6:
		FX._put(o, FX._piece("tube%d" % i, [0.0, 0.0], false, func(S: Array) -> void:
			D.tube(S, T, i, 0.0)
			D.draw_pod(S, T, i, 0.0)), X, w)
	_done.push_front([ks, o])
	if _done.size() > 2:
		_done.pop_back()
	return o

# ================================================================ jaw plate. Its own frame: origin middle, x along it (toward the nose), y out of the hull, z up
static var _jaw := {}
static func jaw() -> Dictionary:
	if _jaw.is_empty():
		var q: Array = D.fq(7.94, 8.97, 0, 0.08, 0.88, 1.0).map(func(v): return FX.tp(v))
		var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		var x: Vector3 = ((q[1] - q[0]) * Vector3(1, 1, 0)).normalized()
		var F := Transform3D(Basis(x, Z.cross(x), Z), c)
		_jaw = {"F": F, "q": q.map(func(v): return F.affine_inverse() * v)}
	return _jaw

static func on_jaw(J: Dictionary, c: Vector3) -> bool:
	var v: Vector3 = (J.F as Transform3D).affine_inverse() * c
	return v.y > -0.03 and v.y < 0.13 and absf(v.x) < 0.83 and v.z > lerpf(J.q[0].z, J.q[1].z, v.x / 1.64 + 0.5) - 0.02 and v.z < lerpf(J.q[3].z, J.q[2].z, v.x / 1.64 + 0.5) + 0.02

static func plate_piece(old: bool) -> Array:      # drawn exactly as the ship draws it, in the ship frame
	return FX._piece("rr_plate%d" % int(old), [0.0], false, func(S: Array) -> void:
		var T := M.pose(Vector2.ZERO, 0.0)
		var q := M.part(S, 1)
		var j := D.fq(7.94, 8.97, 0, 0.08, 0.88, 1.0)
		var n := D.fn(j)
		var jt := D.pn(q, T, j, n, D.PY, 0.05, 0.05, true, 0.4)
		for k in 4:
			D.sm(q, T, jt[0].lerp(jt[1], 0.18 + 0.13 * k).lerp(jt[3], 0.20), jt[0].lerp(jt[1], 0.26 + 0.13 * k).lerp(jt[3], 0.75), n, 0.05, D.HOLE)
		M.face(q, T, j, j[0] + n, B.FR)      # its back
		if old:
			for f: Dictionary in q.f:
				f.rp = RUST
			for d: Dictionary in q.dec:
				d.col = (d.col as Color).lerp(Color(0.05, 0.04, 0.035, d.col.a), 0.6)
			for b: Array in [[0.41, 0.50, 0.20, 0], [0.74, 0.36, 0.10, 3], [0.17, 0.70, 0.085, 7], [0.60, 0.74, 0.045, 5], [0.86, 0.66, 0.035, 2], [0.28, 0.22, 0.040, 9]]:      # burnt through
				var c: Vector3 = jt[0].lerp(jt[1], b[0]).lerp(jt[3].lerp(jt[2], b[0]), b[1])
				var u: Vector3 = (jt[1] - jt[0]).normalized()
				for l in 3:
					var g: Array = []
					for i in 15:
						var a := TAU * i / 15.0
						g.append(c + n * (0.004 + 0.002 * l) + (u * cos(a) * 1.25 + UPV * sin(a)) * float(b[2]) * [1.45, 1.10, 1.0][l] * (0.62 + 0.60 * FX.hs(i, float(b[3]) + 1.0)))
					M.dpoly(q, T, g, [Color8(17, 13, 12), Color8(112, 66, 44), D.HOLE][l], n)
		D._grow(S, 0))
const UPV := Vector3(0, 0, 1)

const DECK := 1.75
const SLOTZ := DECK + 0.99      # middle of a plate that stands in the slot

static func plate_off(old: bool, t: float) -> Vector3:      # shift from its seat, plate frame
	var s: float = SLOTZ - (jaw().F as Transform3D).origin.z
	if old:
		var jolt := 0.012 * hit(t, 0.62, 0.05) + 0.020 * hit(t, 1.02, 0.06)
		return Vector3(0, jolt, 0) + k3([[POP - 0.14, Vector3.ZERO], [POP, Vector3(0, 0.10, 0.01)], [POP + 0.40, Vector3(0, 0.36, 0.0)], [POP + 0.62, Vector3(0, 0.39, -0.10)], [DOWN - 0.12, Vector3(0, 0.38, s + 0.07)], [DOWN, Vector3(0, 0.38, s)]], t)
	return k3([[LIFT, Vector3(0, 0.17, s)], [LIFT + 0.22, Vector3(0, 0.17, s + 0.05)], [LIFT + 0.95, Vector3(0, 0.21, s * 0.45)], [LIFT + 1.45, Vector3(0, 0.22, 0.045)], [SLAM - 0.24, Vector3(0, 0.17, 0.0)], [SLAM - 0.12, Vector3(0, 0.20, 0.0)], [SLAM, Vector3(0, 0.0, 0.0)]], t)

static func plate_x(old: bool, t: float) -> Transform3D:      # world motion of the piece
	var F: Transform3D = jaw().F
	var h := hull(t) if (old and t < POP) or (not old and t > SLAM - 0.02) else Transform3D.IDENTITY
	return h * Transform3D(Basis.IDENTITY, F.basis * plate_off(old, t))

# ================================================================ barrel. Its own frame: x along the bore, 0 = breech end, 0.36 = mouth of the sleeve
const PIV := Vector3(12.25, 0.0, 1.86)
static var BD := Vector3(1.0, 0.0, -0.16).normalized()

static func gunx(a: Vector2) -> Transform3D:
	return FX._about(PIV, FX._basis(a) * FX._basis(FX.REST.chin).inverse())

static func aim_b(d: Vector3) -> Basis:
	var x := d.normalized()
	var z := (Z - x * x.z).normalized()
	return Basis(x, z.cross(x), z)

static func seat(t: float) -> Transform3D:
	return hull(t) * gunx(state(t).guns.chin) * Transform3D(aim_b(BD), PIV + Vector3(0, 0.126, 0) + BD * 0.62)

static func slot(i: int) -> Transform3D:      # 0 near C: the cold one waits there; 1 behind it
	return Transform3D(Basis.IDENTITY, Vector3(13.20, 0.36 + 0.27 * i, 0.94))

static func barrel(old: bool, t: float) -> Transform3D:
	var A := seat(t)
	var E := slot(1 if old else 0)
	var r: float
	var s: float
	var w: float
	var lift := Vector3.ZERO
	if old:
		s = 0.030 * hit(t, YANK, 0.05) + k1([[OUT[0], 0.0], [OUT[0] + 0.14, 0.03], [OUT[1] - 0.12, 0.42], [OUT[1], 0.46]], t)
		w = k1([[OUT[1] - 0.04, 0.0], [2.55, 0.42], [LAY - 0.10, 0.985], [LAY, 1.0]], t)
		lift = Vector3(0, 0.10, 0.10) * pow(sin(PI * clampf(w, 0.0, 1.0)), 1.2)
		r = 0.0
	else:
		s = k1([[6.35, 0.44], [6.62, 0.36], [6.78, 0.34], [SEAT - 0.05, 0.03], [SEAT, 0.0]], t)
		w = k1([[TAKE + 0.10, 1.0], [TAKE + 0.32, 0.95], [6.10, 0.03], [6.40, 0.0]], t)
		lift = Vector3(0, -0.10, 0.03) * pow(sin(PI * clampf(w, 0.0, 1.0)), 1.2)
		r = 0.6 * R.ss(LOCKED - 0.28, LOCKED, t)
	A.origin += A.basis.x * s
	return Transform3D(Basis(A.basis.get_rotation_quaternion().slerp(E.basis.get_rotation_quaternion(), w)) * Basis(Vector3(1, 0, 0), r), A.origin.lerp(E.origin, w) + lift)

static func heat(x: float, t: float) -> float:
	return clampf(1.15 - absf(x - 0.62) / 0.95, 0.0, 1.0) * lerpf(1.0, 0.30, R.ss(2.0, 13.0, t))

static var _ramps := {}
static func glow(h: float, base: Array) -> Array:
	var k := int(round(clampf(h, 0.0, 1.0) * 12.0))
	var key := "%d%s" % [k, base == B.FR]
	if not _ramps.has(key):
		var c := Color8(150, 22, 10).lerp(Color8(255, 118, 34), clampf((k / 12.0 - 0.35) / 0.65, 0.0, 1.0))
		_ramps[key] = range(6).map(func(i): return (base[i] as Color).lerp(c.lightened(0.055 * i).darkened(0.20 - 0.04 * i), clampf(k / 12.0 * 1.6, 0.0, 0.97)))
	return _ramps[key]

static func draw_barrel(S: Array, T: Dictionary, X: Transform3D, hot: float, t: float) -> void:
	var pt := M.part(S, 1)
	var F := B.fx(T, X.origin, X.basis.x, X.basis.z)
	var h := func(x: float) -> float: return heat(x, t) * hot
	B.rod(pt, F, Vector3(0, 0, 0), Vector3(0.36, 0, 0), 0.044, glow(h.call(0.2) * 0.8, B.ST), 7)
	for e: float in [0.05, 0.13]:
		B.rod(pt, F, Vector3(e, 0, 0), Vector3(e + 0.04, 0, 0), 0.055, glow(h.call(0.1) * 0.6, B.ST), 7)
	for i in 6:
		var x := lerpf(0.36, 1.41, i / 6.0)
		M.cyl(pt, F, Vector3(x + 0.0875, 0, 0), Vector3(1, 0, 0), 0.063, 0.0880, 7, glow(h.call(x + 0.09), B.GN), {"edge": hot <= 0.0}, 0.3)
	B.rod(pt, F, Vector3(1.284, 0, 0), Vector3(1.55, 0, 0), 0.0924, glow(h.call(1.42) * 0.7, B.FR), 7)
	B.disc(pt, F, Vector3(1.552, 0, 0), Vector3(1, 0, 0), 0.045, D.HOLE, 8)

# ================================================================ missiles. Frame: x toward the nose, 0 = base of the nose cone (tail -1.30, tip +0.31)
const MR := 0.133
static func line(k: int, s: float, t: float) -> Transform3D:      # on the way into its tube, s metres short of home
	var L := hull(t) * launcher(out(t))
	return Transform3D(L.basis, L * Vector3(1.568 + s, float(TY[k]) - 3.304, -0.21))

static func slide(k: int, t: float) -> float:
	var h: float = HOME[k]
	return k1([[h - 1.50, S0], [h - 1.26, S0 - 0.10], [h - 0.78, 0.55], [h - 0.60, 0.46], [h - 0.24, 0.47], [h - 0.05, 0.07], [h, 0.0]], t)

static func missile(k: int, t: float) -> Transform3D:
	setup()
	var a: float = ARR[k]
	var pa := Q.pos(acts.a, t)
	var bob := 0.010 * sin(t * 11.0) * R.ss(0.2, 0.6, (Q.pos(acts.a, t + 0.05) - Q.pos(acts.a, t - 0.05)).length() * 10.0)
	var c := Transform3D(Basis.IDENTITY, Vector3(5.33, pa.y + GAP, HOLD + bob - 0.05 * bump(t, a - 0.10, a + 0.14, a + 0.36)))
	if k == 1:
		var r := Transform3D(Basis.IDENTITY, Vector3(5.33, RACKY, RACKZ))
		if t <= UPM:
			return r
		var w := k1([[UPM, 0.0], [UPM + 0.18, 0.05], [UPM + 0.80, 1.0]], t)
		c.origin = Vector3(5.33, r.origin.y, r.origin.z).lerp(c.origin, w)
	if t <= a + 0.12:
		return c
	var g := line(k, slide(k, t), t)
	var v := k1([[a + 0.12, 0.0], [a + 0.80, 1.0]], t)
	if v >= 1.0:
		return g
	return Transform3D(Basis(c.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), v)), c.origin.lerp(g.origin, v))

static func draw_missile(S: Array, T: Dictionary, X: Transform3D) -> void:
	var pt := M.part(S, 1)
	var F := B.fx(T, X.origin, X.basis.x, X.basis.z)
	var x := Vector3(1, 0, 0)
	D.cyl(pt, F, Vector3.ZERO, x, MR, 0.0, 0.028, 0.31, B.KN, 10)
	D.cyl(pt, F, Vector3.ZERO, x, MR, -0.10, MR, 0.0, MB, 10)
	D.cyl(pt, F, Vector3.ZERO, x, MR * 1.02, -0.17, MR * 1.02, -0.10, RD, 10, {"edge": false})
	D.cyl(pt, F, Vector3.ZERO, x, MR, -0.86, MR, -0.17, MB, 10)
	D.cyl(pt, F, Vector3.ZERO, x, MR * 1.05, -0.90, MR * 1.05, -0.86, B.ST, 10)
	D.cyl(pt, F, Vector3.ZERO, x, MR, -1.24, MR, -0.90, D.PX, 10)
	D.cyl(pt, F, Vector3.ZERO, x, MR * 0.72, -1.30, MR, -1.24, B.FR, 10)
	B.disc(pt, F, Vector3(-1.303, 0, 0), -x, MR * 0.6, D.HOLE, 9)
	for i in 4:      # fins folded round the tail
		var a := TAU * i / 4.0 + 0.78
		var n := Vector3(0, cos(a), sin(a))
		B.rod(pt, F, Vector3(-1.22, 0, 0) + n * (MR + 0.012), Vector3(-0.94, 0, 0) + n * (MR + 0.012), 0.016, B.ST, 5)

# ================================================================ the crew
static var acts := {}
static func setup() -> void:
	if not acts.is_empty():
		return
	var N := PI / 2.0
	var y0: float = float(TY[0]) - GAP
	var y1: float = float(TY[1]) - GAP
	var yr := RACKY - GAP
	var h0: float = HOME[0]
	var h1: float = HOME[1]
	var u := -0.06      # the second time they stand a little closer to the launcher: the foot of the front leg is near
	acts["a"] = Q.compile({"seed": 1.0, "h": [[0.0, N], [h1 + 1.7, N], [h1 + 2.3, N + 0.9]],
		"go": [{"a": -1.0, "b": ARR[0], "n": 5, "ft": "l", "ra": 0.0, "rb": 0.45, "pts": [Vector2(AX, y0 + 2.45), Vector2(AX, y0)]},
			{"a": h0 - 1.10, "b": h0 - 0.62, "n": 2, "ft": "r", "ra": 0.18, "rb": 0.18, "pts": [Vector2(AX, y0), Vector2(AX - 0.13, y0 - 0.44)]},
			{"a": h0 + 0.24, "b": h0 + 2.12, "n": 6, "ft": "l", "ra": 0.40, "rb": 0.45, "pts": [Vector2(AX - 0.13, y0 - 0.44), Vector2(AX - 0.13, y0 + 0.2), Vector2(AX, yr)]},
			{"a": 7.25, "b": ARR[1], "n": 5, "ft": "r", "ra": 0.45, "rb": 0.45, "pts": [Vector2(AX, yr), Vector2(AX + u, y1)]},
			{"a": h1 - 1.10, "b": h1 - 0.62, "n": 2, "ft": "r", "ra": 0.18, "rb": 0.18, "pts": [Vector2(AX + u, y1), Vector2(AX - 0.13, y1 - 0.46)]},
			{"a": h1 + 0.30, "b": h1 + 2.15, "n": 6, "ft": "l", "ra": 0.40, "rb": 0.45, "pts": [Vector2(AX - 0.13, y1 - 0.46), Vector2(AX + 0.05, y1 + 0.35), Vector2(3.62, 5.45)]}],
		"ex": [[13.76, 14.00, "l"], [13.98, 14.22, "r"]]})
	var bg: Array = [{"a": -1.0 + 0.04, "b": ARR[0] + 0.04, "n": 5, "ft": "r", "ra": 0.0, "rb": 0.45, "pts": [Vector2(BX, y0 + 2.45), Vector2(BX, y0)]}]
	for k in 2:
		var h: float = HOME[k]
		var y: float = [y0, y1][k]
		bg.append({"a": h - 0.66, "b": h - 0.24, "n": 2, "ft": "l", "ra": 0.15, "rb": 0.15, "pts": [Vector2(BX + u * k, y), Vector2(5.06, y + 0.33)]})
		if k == 0:
			bg.append({"a": h + 0.36, "b": h + 2.24, "n": 6, "ft": "r", "ra": 0.40, "rb": 0.45, "pts": [Vector2(5.06, y + 0.33), Vector2(BX, yr)]})
			bg.append({"a": 7.29, "b": ARR[1] + 0.04, "n": 5, "ft": "l", "ra": 0.45, "rb": 0.45, "pts": [Vector2(BX, yr), Vector2(BX + u, y1)]})
		else:
			bg.append({"a": h + 0.44, "b": h + 2.00, "n": 5, "ft": "r", "ra": 0.40, "rb": 0.45, "pts": [Vector2(5.06, y + 0.33), Vector2(4.95, 5.55)]})
	acts["b"] = Q.compile({"seed": 2.3, "go": bg, "h": [[0.0, N], [h0 - 1.22, N], [h0 - 0.72, N + 0.85], [h0 - 0.24, PI], [h0 + 0.26, PI], [h0 + 1.20, N], [h1 - 1.22, N], [h1 - 0.72, N + 0.85], [h1 - 0.24, PI], [h1 + 0.30, PI], [h1 + 1.25, N], [13.6, N], [14.2, N + 0.7]],
		"ex": [[13.62, 13.87, "r"], [13.84, 14.10, "l"]]})
	acts["c"] = Q.compile({"seed": 4.1, "h": [[0.0, N], [8.75, N], [10.0, N + 0.55]],
		"go": [{"a": OUT[0] - 0.05, "b": OUT[1] + 0.05, "n": 2, "ft": "l", "ra": 0.2, "rb": 0.25, "pts": [Vector2(13.75, -0.32), Vector2(14.08, -0.32)]},
			{"a": 5.35, "b": 5.95, "n": 2, "ft": "r", "ra": 0.2, "rb": 0.25, "pts": [Vector2(14.08, -0.32), Vector2(13.98, -0.32)]},
			{"a": 6.66, "b": 7.18, "n": 2, "ft": "r", "ra": 0.15, "rb": 0.20, "pts": [Vector2(13.98, -0.32), Vector2(13.75, -0.32)]},
			{"a": 8.70, "b": 10.0, "n": 4, "ft": "l", "ra": 0.35, "rb": 0.40, "pts": [Vector2(13.75, -0.32), Vector2(14.42, -1.90)]}]})
	var F: Transform3D = jaw().F
	var ya := atan2(F.basis.x.y, F.basis.x.x)
	for q: Array in [["d", -1.0, 5.0], ["e", 1.0, 6.4]]:
		var o := F * Vector3(float(q[1]) * 1.33, 0.52, 0.0)
		acts[q[0]] = Q.compile({"seed": q[2], "at": Vector2(o.x, o.y), "h": [[0.0, ya if q[1] < 0.0 else ya + PI]]})
	var e0 := F * Vector3(1.33, 0.52, 0.0)      # E, done welding, turns outward, steps to the edge, jumps down and turns to look at the work
	var e1 := F * Vector3(1.33, 0.86, 0.0)
	var e2 := F * Vector3(1.33, 2.02, 0.0)
	var e3 := F * Vector3(1.10, 3.20, 0.0)
	var hn := ya + N
	acts["e"] = Q.compile({"seed": 6.4, "h": [[0.0, ya + PI], [9.98, ya + PI], [10.62, hn], [12.45, hn], [13.30, hn + 1.9], [13.75, hn + 2.3]], "ex": [[10.02, 10.30, "l"], [10.26, 10.54, "r"], [13.34, 13.58, "l"], [13.56, 13.82, "r"]],
		"go": [{"a": 10.58, "b": 10.92, "n": 2, "ft": "l", "ra": 0.12, "rb": 0.12, "pts": [Vector2(e0.x, e0.y), Vector2(e1.x, e1.y)]},
			{"a": JUMP, "b": LAND, "n": 2, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(e1.x, e1.y), Vector2(e2.x, e2.y)]},
			{"a": 12.30, "b": 13.30, "n": 3, "ft": "r", "ra": 0.30, "rb": 0.30, "pts": [Vector2(e2.x, e2.y), Vector2(e3.x, e3.y)]}]})
	acts["f"] = Q.compile({"seed": 7.7, "at": Vector2(10.9, 7.9), "h": [[0.0, PI + 0.35]], "lo": [[0.0, 0.0]]})

## One of the crew. b: sq (hips lower, m), hin (bend forward), tw (chest turn), fx fy (hips shifted), rl (lean sideways), look [[t, world point, seconds]..], l / r = world grip or null (arm hangs)
static func man(id: String, t: float, b: Dictionary, z := 0.0) -> Dictionary:
	setup()
	var c: Dictionary = acts[id]
	var p := Q.actor(c, t)
	var X: Transform3D = p.root
	X.origin.z = z
	p.root = X
	var I := X.affine_inverse()
	var sq: float = b.get("sq", 0.0)
	var hin: float = b.get("hin", 0.0)
	if b.has("calm"):      # no walking sway in the leap
		var w: float = b.calm
		for q: Array in [["pyaw", 0.0], ["proll", 0.0], ["cyaw", 0.12], ["croll", 0.0]]:
			p[q[0]] = lerpf(p[q[0]], q[1], w)
		p.pel = (p.pel as Vector3).lerp(Vector3(-0.0, 0.0, 1.10), w)
	if b.has("feet"):      # in the air: [weight, left sole, right sole, toe pitch]
		var w: float = b.feet[0]
		for k: String in ["l", "r"]:
			p["f" + k] = (p["f" + k] as Vector3).lerp(b.feet[1 if k == "l" else 2], w)
			p["f" + k + "pitch"] = lerpf(p["f" + k + "pitch"], b.feet[3], w)
			p["c" + k] = ""
	p.pel = (p.pel as Vector3) + Vector3(float(b.get("fx", 0.0)) - 0.16 * hin, b.get("fy", 0.0), -sq)
	p.ppitch = float(p.ppitch) - 0.38 * hin - 0.25 * sq
	p.cpitch = float(p.cpitch) - hin
	p.cyaw = float(p.cyaw) - 0.12 + float(b.get("tw", 0.0))
	p.pyaw = float(p.pyaw) + 0.40 * float(b.get("tw", 0.0))
	p.croll = float(p.croll) + float(b.get("rl", 0.0))
	p.proll = float(p.proll) + 0.4 * float(b.get("rl", 0.0))
	var g := {}
	for k in ["l", "r"]:
		if b.get(k) != null:
			var h: Dictionary = b[k]
			g[k] = {"p": I * (h.p as Vector3), "x": I.basis * (h.x as Vector3), "z": I.basis * (h.z as Vector3), "curl": h.get("curl", 0.5), "w": h.get("w", 1.0)}
	Q.legs(p)
	for n in 7:      # the body goes where the hands need it
		var f := R.frames(p)
		for k: String in g:
			var v: Vector3 = (g[k].p as Vector3) - (f["shoulder_" + k] as Vector3)
			var e := maxf(0.0, v.length() - 0.565) * float(g[k].w)
			if e > 0.0:
				var d := v.normalized() * e
				var kn: float = b.get("knee", 0.0)      # 1 = goes down with the knees, back straight
				p.pel = (p.pel as Vector3) + Vector3(d.x * 0.35, d.y * 0.45, minf(0.0, d.z) * lerpf(0.55, 0.95, kn) + maxf(0.0, d.z) * 0.10)
				p.cpitch = float(p.cpitch) - clampf(d.x * 0.9 - d.z * lerpf(0.35, 0.0, kn), -0.05, 0.25)
				p.croll = float(p.croll) + d.y * 0.6
	Q.legs(p)
	var f := R.frames(p)
	# head
	if b.has("look"):
		var neck: Vector3 = B.bp(f.chest, Vector3(0.018, 0, 0.55))
		var cur := Vector2(float(p.cyaw), -0.12)
		for r: Array in b.look:
			var to := cur
			if r[1] is Vector3:
				var v: Vector3 = I * (r[1] as Vector3) - neck
				to = Vector2(clampf(wrapf(atan2(v.y, v.x), -PI, PI), float(p.cyaw) - 1.25, float(p.cyaw) + 1.25), clampf(atan2(v.z, Vector2(v.x, v.y).length()), -0.95, 0.60))
			var s := clampf((t - float(r[0])) / float(r[2] if r.size() > 2 else 0.32), 0.0, 1.0) if float(r[0]) > 0.0 else 1.0
			cur = cur.lerp(to, 1.0 - pow(1.0 - s, 2.4) if s < 1.0 else 1.0)
		p.hyaw = cur.x
		p.hpitch = cur.y + float(b.get("nod", 0.0))
		p.hoff = Vector3(0.030, 0.0, -0.012)
	# rifle slung flat on the back
	if b.get("sling", true):
		var q: Dictionary = f.chest
		p.rp = B.bp(q, Vector3(-0.178, 0.215, 0.440))
		p.rd = B.bd(q, Vector3(0.05, -0.52, -0.85))
		p.ru = B.bd(q, Vector3(0.0, 0.85, -0.52))
		var v := minf(1.0, (Q.pos(c, t + 0.03) - Q.pos(c, t - 0.03)).length() / 0.06 / 1.6) * float(b.get("swing", 1.0))
		var ph := TAU * Q.phase(c, t)
		for k: String in ["l", "r"]:
			var sd := -1.0 if k == "l" else 1.0
			var sw := sd * 0.17 * cos(ph + 0.35) * v
			var rest := {"p": (f["shoulder_" + k] as Vector3) + Vector3(0.075 + sw - 0.10 * hin, sd * 0.060, -0.535 + 0.35 * absf(sw)), "x": Vector3(0.25 + 1.2 * sw, 0.0, -1.0), "z": Vector3(0.1, sd, 0.05), "curl": 0.45}
			var pole := Vector3(-0.80, sd * 0.30, -0.35)
			var h := rest
			if g.has(k):
				var w := float(g[k].w)
				h = g[k] if w >= 1.0 else R.mix_item(rest, g[k], w)
				if w > 0.0 and w < 1.0:
					h.p = (h.p as Vector3) + Vector3(0.05, sd * 0.05, 0.0) * sin(PI * w)
				pole = pole.lerp(b.get("pole" + k, Vector3(-0.15, sd * 0.75, -0.80)), w)
				var v2: Vector3 = (h.p as Vector3) - (f["shoulder_" + k] as Vector3)
				p["miss_" + k] = maxf(0.0, v2.length() - 0.600) * w
				if v2.length() > 0.600:
					h.p = (f["shoulder_" + k] as Vector3) + v2.limit_length(0.600)
			h.erase("w")
			p[k + "h"] = h
			p["pole" + k] = pole
	return p

static func wt(h: Dictionary, w: float) -> Dictionary:
	var o := h.duplicate()
	o["w"] = clampf(w, 0.0, 1.0)
	return o

static func grips(rows: Array, t: float) -> Dictionary:      # hand from one hold to the next: rows [t, world grip, arc], the last row at or before t is held; w keys inside each grip
	if t <= float(rows[0][0]):
		return rows[0][1]
	for i in range(1, rows.size()):
		if t <= float(rows[i][0]):
			var s := (t - float(rows[i - 1][0])) / (float(rows[i][0]) - float(rows[i - 1][0]))
			s = s * s * (3.0 - 2.0 * s)
			var o: Dictionary = R.mix_item(rows[i - 1][1], rows[i][1], s)
			o["w"] = lerpf(rows[i - 1][1].get("w", 1.0), rows[i][1].get("w", 1.0), s)
			if rows[i].size() > 2:
				o.p = (o.p as Vector3) + (rows[i][2] as Vector3) * sin(PI * s)
			return o
	return rows[-1][1]

# ---------------------------------------------------------------- A and B: the missiles
static func cradle(X: Transform3D, a: float, curl := 0.45) -> Dictionary:      # palm under the body at station a, from the ship's side
	return {"p": X * Vector3(a, -0.095, -MR - 0.030), "x": X.basis * Vector3(0, 1.0, 0.06), "z": X.basis * Vector3(0, 0.06, -1.0), "curl": curl}

static func palm(X: Transform3D, y: float, z: float) -> Dictionary:      # flat against the nose
	return {"p": X * Vector3(0.335, y, z - 0.075), "x": X.basis * Vector3(0.10, 0.0, 1.0), "z": X.basis * Vector3(1.0, 0.0, -0.10), "curl": 0.12}

static func cur(t: float) -> int:
	return 0 if t < 4.9 else 1

static func ab_body(t: float, late := 0.0) -> Dictionary:
	var k := cur(t)
	var a: float = float(ARR[k]) + late
	var x := t - late
	var sq := 0.05 * R.ss(-1.0, 0.0, t) * (1.0 - R.ss(a + 0.2, a + 0.6, t)) + 0.10 * bump(t, a - 0.14, a + 0.15, a + 0.55)
	var hin := -0.05
	if k == 1:
		var d := R.ss(5.72, 6.26, x) * (1.0 - R.ss(UPM, UPM + 0.62, x))
		sq = sq * R.ss(7.0, 7.4, t) + 0.26 * d + 0.05 * bump(x, UPM + 0.55, UPM + 0.72, UPM + 0.95)
		hin = -0.05 * R.ss(7.0, 7.4, t) + 0.62 * d
	return {"sq": sq, "hin": hin}

static func man_a(t: float) -> Dictionary:
	var k := cur(t)
	var X := missile(k, t)
	var h: float = HOME[k]
	var b := ab_body(t)
	# his hands stay where he stands: the missile runs through them
	var st := clampf(X.basis.x.dot(Vector3(AX, X.origin.y, X.origin.z) - X.origin), -1.15, -0.10)
	var on := 1.0 if k == 0 else R.ss(5.75, GRAB - 0.03, t)
	var off := R.ss(h - 1.12, h - 0.86, t)
	b["l"] = wt(cradle(X, st + 0.17), on * (1.0 - off))
	b["r"] = wt(cradle(X, st - 0.17), on * (1.0 - R.ss(h - 1.20, h - 0.94, t)))
	b["polel"] = Vector3(-0.20, -0.22, -1.0)
	b["poler"] = Vector3(-0.20, 0.30, -1.0)
	b["fx"] = 0.03 * bump(t, float(ARR[k]) + 0.4, float(ARR[k]) + 0.9, float(ARR[k]) + 1.3)
	b["hin"] = float(b.hin) - 0.10 * R.ss(float(ARR[k]) + 0.2, float(ARR[k]) + 0.8, t) * (1.0 - off) + 0.05 * hit(t, h, 0.10)
	var mouth := Vector3(4.0, TY[k], 2.15)
	b["look"] = [[0.0, Vector3(4.4, 8.0, 1.4)], [0.35, Vector3(4.1, 2.0, 1.6), 0.4], [1.30, Vector3(4.0, TY[0], 2.2), 0.3], [3.86, Vector3(4.7, 7.0, 0.9), 0.4], [7.3, Vector3(5.6, 5.5, 1.5), 0.35], [7.75, Vector3(3.6, 2.2, 1.7), 0.35], [8.55, Vector3(4.0, TY[1], 2.1), 0.3], [11.66, Vector3(3.5, 9.0, 1.2), 0.4], [12.4, Vector3(10.9, 7.9, 1.9), 0.35], [13.6, Vector3(3.0, 3.5, 2.8), 0.4]]
	var p := man("a", t, b)
	fist(p, "l", t, 12.05, 12.75)
	return p

static func man_b(t: float) -> Dictionary:
	var k := cur(t)
	var X := missile(k, t)
	var h: float = HOME[k]
	var b := ab_body(t, 0.03)
	var on := 1.0 if k == 0 else R.ss(5.85, GRAB - 0.01, t)
	var a: float = ARR[k]
	# left hand goes to the nose, then the right; both drive it home
	var L := cradle(X, -0.02)
	var Rr := cradle(X, -0.40)
	var off := R.ss(h + 0.16, h + 0.55, t)
	b["l"] = grips([[a + 0.72, wt(L, on)], [a + 0.98, wt(palm(X, 0.075, 0.0), 1.0), Vector3(0.10, -0.06, -0.02)], [h + 0.10, wt(palm(X, 0.075, 0.0), 1.0)], [h + 0.48, wt(palm(X, 0.075, 0.0), 0.0)]], t)
	b["r"] = grips([[h - 1.26, wt(Rr, on)], [h - 0.94, wt(palm(X, -0.075, -0.02), 1.0), Vector3(0.08, -0.10, -0.03)], [h + 0.06, wt(palm(X, -0.075, -0.02), 1.0)], [h + 0.55, wt(palm(X, -0.075, -0.02), 0.0)]], t)
	var load := bump(t, h - 0.42, h - 0.24, h - 0.08)
	var drive := R.ss(h - 0.24, h, t) * (1.0 - R.ss(h + 0.10, h + 0.45, t))
	var psh := R.ss(h - 0.66, h - 0.36, t) * (1.0 - R.ss(h + 0.2, h + 0.5, t))
	b["tw"] = 0.42 * bump(t, h - 1.30, h - 0.85, h - 0.30)
	b["polel"] = Vector3(-0.20, -0.30, -1.0).lerp(Vector3(-0.10, -1.0, -0.45), psh)
	b["poler"] = Vector3(-0.20, 0.22, -1.0).lerp(Vector3(-0.10, 1.0, -0.45), psh)
	b["fx"] = -0.06 * load + 0.21 * drive - 0.02 * hit(t, h, 0.10)
	b["sq"] = float(b.sq) + 0.05 * load + 0.05 * drive
	b["hin"] = float(b.hin) + 0.02 * load + 0.14 * drive
	b["look"] = [[0.0, Vector3(4.5, 0.5, 1.6)], [1.1, Vector3(4.2, TY[0], 2.1), 0.3], [3.86, Vector3(5.1, 9.0, 1.2), 0.4], [5.3, Vector3(5.1, RACKY, 0.8), 0.35], [7.2, Vector3(5.6, 1.0, 1.5), 0.4], [8.9, Vector3(4.2, TY[1], 2.1), 0.3], [11.8, Vector3(5.0, 9.0, 1.3), 0.4], [12.75, Vector3(10.9, 7.9, 1.9), 0.35], [13.7, Vector3(3.0, 3.5, 2.8), 0.4]]
	return man("b", t, b)

# ---------------------------------------------------------------- C: the barrel
static func wrapb(X: Transform3D, a: float, roll := 0.0) -> Dictionary:      # fist over the barrel from C's side
	var b := X.basis * Basis(Vector3(1, 0, 0), roll)
	return {"p": X.origin + X.basis.x * a + b * Vector3(0, -0.085, 0.060), "x": b * Vector3(0.0, 0.86, -0.50), "z": b * Vector3(0.0, 0.50, 0.86), "curl": 0.88}

static func man_c(t: float) -> Dictionary:
	var A := barrel(true, t)
	var N := barrel(false, t)
	N.basis = aim_b(N.basis.x)
	var tw0 := 0.45 * bump(t, 0.22, 0.52, 0.90) + 0.55 * bump(t, 0.88, 1.20, 1.70)      # quarter turn that breaks the lock
	var tw1 := 0.62 * bump(t, LOCKED - 0.28, LOCKED, LOCKED + 0.40)
	var off := R.ss(8.45, 8.85, t)
	var b := {}
	b["l"] = grips([[0.0, wt(wrapb(A, 1.16, tw0), 1.0)], [LAY + 0.06, wt(wrapb(A, 1.16), 1.0)], [LAY + 0.55, wt(wrapb(A, 1.16), 0.0)], [TAKE - 0.55, wt(wrapb(N, 1.16), 0.0)], [TAKE, wt(wrapb(N, 1.16), 1.0), Vector3(0, -0.03, 0.10)], [8.42, wt(wrapb(N, 1.16, tw1), 1.0)], [8.85, wt(wrapb(N, 1.16), 0.0)]], t)
	b["r"] = grips([[0.0, wt(wrapb(A, 0.56, tw0), 1.0)], [LAY, wt(wrapb(A, 0.56), 1.0)], [LAY + 0.45, wt(wrapb(A, 0.56), 0.0)], [TAKE - 0.62, wt(wrapb(N, 0.60), 0.0)], [TAKE - 0.04, wt(wrapb(N, 0.60), 1.0), Vector3(0, -0.03, 0.10)], [LOCKED + 0.12, wt(wrapb(N, 0.60, tw1), 1.0)], [LOCKED + 0.42, wt(wrapb(N, 0.80), 0.55), Vector3(0, -0.06, 0.12)], [LOCKED + 0.60, wt(wrapb(N, 0.80), 1.0)], [8.38, wt(wrapb(N, 0.80), 1.0)], [8.78, wt(wrapb(N, 0.60), 0.0)]], t)
	var y1 := bump(t, 0.36, YANK, 1.00)
	var y2 := bump(t, 0.95, OUT[0] + 0.10, OUT[1])
	var dn := R.ss(2.15, LAY - 0.1, t) * (1.0 - R.ss(LAY + 0.10, LAY + 0.65, t)) + R.ss(TAKE - 0.55, TAKE - 0.05, t) * (1.0 - R.ss(TAKE + 0.18, 5.85, t))
	b["sq"] = 0.05 * y1 + 0.08 * y2 + 0.20 * dn + 0.04 * bump(t, 6.85, SEAT, 7.55) + 0.02
	b["hin"] = 0.05 + 0.50 * dn
	b["fy"] = -0.06 * y1 - 0.08 * y2 + 0.07 * bump(t, 6.70, SEAT, 7.60) - 0.03 * hit(t, 8.12, 0.12)      # - = toward the muzzle
	b["rl"] = -0.08 * y1 - 0.10 * y2 + 0.09 * bump(t, 6.70, SEAT, 7.60) - 0.05 * hit(t, 8.12, 0.12)
	b["tw"] = 0.10 * dn
	b["nod"] = 0.05 * hit(t, SEAT, 0.08)
	b["look"] = [[0.0, Vector3(13.4, 0.12, 1.65)], [2.3, Vector3(14.0, 0.62, 0.9), 0.4], [LAY + 0.25, Vector3(12.9, 0.12, 1.75), 0.35], [4.0, Vector3(13.9, 0.36, 0.9), 0.35], [5.4, Vector3(13.2, 0.12, 1.65), 0.4], [8.5, Vector3(14.6, 1.0, 1.2), 0.3], [9.2, Vector3(10.9, 7.9, 1.9), 0.35], [11.2, Vector3(12.0, 1.8, 3.6), 0.4], [13.2, Vector3(14.4, 0.1, 1.7), 0.35]]
	var p := man("c", t, b)
	fist(p, "l", t, 9.95, 10.85)
	return p

## Closed fist beside the head: "done".
static func fist(p: Dictionary, k: String, t: float, a: float, b: float) -> void:
	var w := R.ss(a, a + 0.34, t) * (1.0 - R.ss(b, b + 0.45, t))
	if w <= 0.0:
		return
	var sd := -1.0 if k == "l" else 1.0
	var s: Vector3 = R.frames(p)["shoulder_" + k]
	var h := {"p": s + Vector3(0.10, sd * 0.215, 0.300 + 0.02 * ring(t, a + 0.30, 0.10, 22.0)), "x": Vector3(0.10, -sd * 0.10, 1), "z": Vector3(-1, sd * 0.10, 0.10), "curl": 1.0}
	var o: Dictionary = R.mix_item(p[k + "h"], h, w)
	o.p = (o.p as Vector3) + Vector3(0.12, sd * 0.10, 0.0) * sin(PI * w)
	p[k + "h"] = o
	p["pole" + k] = (p["pole" + k] as Vector3).lerp(Vector3(0.05, sd, -0.75), w)

# ---------------------------------------------------------------- D (rear end) and E (front end): the plate
static func edge(old: bool, s: float, z: float, t: float) -> Dictionary:      # hand on the short edge
	var J := jaw()
	var F: Transform3D = J.F
	var X := plate_x(old, t) * F
	return {"p": X * Vector3(s * 0.875, 0.115, z), "x": X.basis * Vector3(-s, -0.32, 0.10), "z": X.basis * Vector3(-s * 0.32, 1.0, 0.0), "curl": 0.38}

static func hull_pt(v: Vector3) -> Vector3:
	return (jaw().F as Transform3D) * v

static func tip(t: float) -> Vector3:      # welding point: along the front edge, then along the top
	var w := k3([[WELD[0][0], Vector3(0.80, 0.075, 0.14)], [WELD[0][1], Vector3(0.80, 0.075, -0.36)], [WELD[1][0], Vector3(0.76, 0.075, -0.50)], [WELD[1][1], Vector3(0.46, 0.075, -0.52)]], t)
	var away := maxf(1.0 - R.ss(WELD[0][0] - 0.22, WELD[0][0], t), maxf(bump(t, WELD[0][1], 8.10, WELD[1][0]), R.ss(WELD[1][1], WELD[1][1] + 0.25, t)))
	return hull(t) * hull_pt(w + Vector3(0.05, 0.09, 0.0) * away + Vector3(sin(t * 61.0), 0, cos(t * 53.0)) * 0.002)

const HOOK := Vector3(1.02, 0.10, -0.42)      # the tool sticks to the hull here
static func tool(t: float) -> Array:      # [tip, direction]
	var d0 := (jaw().F as Transform3D).basis * Vector3(0.10, -0.35, 0.93)
	var d1 := (jaw().F as Transform3D).basis * Vector3(-0.42, -0.72, 0.52).normalized()
	var w := R.ss(6.72, WELD[0][0] - 0.05, t) * (1.0 - R.ss(9.30, 9.70, t))
	return [(hull_pt(HOOK) + d0 * 0.13).lerp(tip(t), w), d0.slerp(d1, w).normalized()]

static func tool_grip(t: float) -> Dictionary:
	var q := tool(t)
	return {"p": (q[0] as Vector3) - (q[1] as Vector3) * 0.255, "x": q[1], "z": (jaw().F as Transform3D).basis * Vector3(0.75, 0.55, 0.25), "curl": 0.90}

static func arc(t: float) -> float:
	for q: Array in WELD:
		if t > float(q[0]) and t < float(q[1]):
			return minf(1.0, minf((t - float(q[0])) / 0.02, (float(q[1]) - t) / 0.02))
	return 0.0

static func man_de(id: String, t0: float) -> Dictionary:
	var s := -1.0 if id == "d" else 1.0
	var t := t0 - (0.0 if id == "d" else 0.025)
	# hull-side hand holds high, the other one low
	var hi := "l" if id == "d" else "r"
	var lo := "r" if id == "d" else "l"
	var b := {}
	var ho := edge(true, s, 0.0, t0)
	var lw := edge(true, s, -0.33, t0)
	var hn := edge(false, s, 0.0, t0)
	var ln := edge(false, s, -0.33, t0)
	var rows := [[0.0, wt(ho, 1.0)], [DOWN + 0.05, wt(ho, 1.0)], [DOWN + 0.55, wt(hn, 1.0), Vector3(0, 0, 0.14)]]
	var rowl := [[0.0, wt(lw, 1.0)], [DOWN + 0.12, wt(lw, 1.0)], [DOWN + 0.66, wt(ln, 1.0), Vector3(0, 0, 0.12)]]
	if id == "d":
		rows.append_array([[9.55, wt(hn, 1.0)], [10.0, wt(hn, 0.0)]])
		rowl.append_array([[SLAM + 0.30, wt(ln, 1.0)], [SLAM + 0.62, wt(edge(false, s, -0.20, t0), 1.0), Vector3(0, 0, -0.05)], [9.40, wt(edge(false, s, -0.20, t0), 1.0)], [9.85, wt(ln, 0.0)]])
	else:
		rows.append_array([[SLAM + 0.22, wt(hn, 1.0)], [6.66, wt(tool_grip(t0), 1.0), Vector3(0, 0, 0.06)], [9.74, wt(tool_grip(t0), 1.0)], [10.15, wt(tool_grip(t0), 0.0)]])
		rowl.append_array([[SLAM + 0.45, wt(ln, 1.0)], [SLAM + 0.95, wt(ln, 0.25)], [9.3, wt(ln, 0.25)], [9.7, wt(ln, 0.0)]])
	b[hi] = grips(rows, t0)
	b[lo] = grips(rowl, t0)
	var pry := bump(t, 0.36, 0.62, 0.86) + 1.2 * bump(t, 0.84, 1.02, 1.20) + 1.5 * bump(t, 1.16, POP, POP + 0.35)
	var dn := R.ss(POP + 0.45, DOWN - 0.05, t) * (1.0 - R.ss(LIFT + 0.10, LIFT + 0.95, t))
	var heave := bump(t, LIFT - 0.10, LIFT + 0.16, LIFT + 0.6)
	var push := bump(t, SLAM - 0.16, SLAM + 0.02, SLAM + 0.55)
	var hold := R.ss(SLAM + 0.3, SLAM + 0.8, t) * (1.0 - R.ss(9.2, 9.6, t))
	var ins := s      # sideways toward the hull: left for D, right for E
	b["knee"] = 1.0
	b["sq"] = 0.03 + 0.03 * pry * 1.8 + 0.38 * dn + 0.05 * heave + 0.05 * push
	b["hin"] = 0.16 * dn - 0.06 * R.ss(LIFT + 0.8, LIFT + 1.4, t) * (1.0 - R.ss(9.3, 9.8, t))
	b["fy"] = ins * (-0.11 * dn - 0.09 * pry + 0.07 * push + (0.04 * hold if id == "d" else 0.03 * hold))
	b["tw"] = ins * (0.44 + 0.06 * push) * (1.0 - R.ss(9.5, 10.2, t))
	b["rl"] = ins * (-0.09 * pry + 0.06 * push + 0.05 * hold)
	if id == "d":
		b["look"] = [[0.0, hull_pt(Vector3(-0.5, 0.1, 0.0))], [2.0, hull_pt(Vector3(0.0, 0.3, -1.0)), 0.4], [4.4, hull_pt(Vector3(0, 0.1, 0.0)), 0.4], [6.9, hull_pt(Vector3(0.4, 0.1, 0.1)), 0.3], [9.5, hull_pt(Vector3(-0.3, 0.1, 0.0)), 0.3], [10.3, Vector3(10.9, 7.9, 1.9), 0.4], [12.0, Vector3(5.0, 6.0, 1.6), 0.4], [13.1, hull_pt(Vector3(0.6, -0.3, 0.9)), 0.4]]
	else:
		b["look"] = [[0.0, hull_pt(Vector3(0.4, 0.1, 0.0))], [2.1, hull_pt(Vector3(0.0, 0.3, -1.0)), 0.4], [4.5, hull_pt(Vector3(0, 0.1, 0.0)), 0.4], [6.4, hull_pt(HOOK), 0.25], [6.9, tip(t0), 0.25], [9.35, hull_pt(HOOK), 0.3], [10.3, hull_pt(Vector3(1.4, 2.6, -3.4)), 0.35], [11.95, Vector3(10.9, 7.9, 1.9), 0.4], [13.2, Vector3(11.0, 2.0, 3.4), 0.4], [14.1, Vector3(13.8, 0.1, 1.7), 0.35]]
	b["pole" + hi] = Vector3(-0.30, -0.15 * s * -1.0, -1.0) if id == "d" else Vector3(-0.30, -0.15, -1.0)
	b["pole" + lo] = Vector3(-0.25, 0.55 if id == "d" else -0.55, -0.75)
	var z := DECK
	if id == "e" and t0 > 10.0:
		var d := t0 - JUMP
		var T0 := LAND - JUMP
		if d > 0.0:
			z = 0.0 if d >= T0 else DECK + d * (4.905 * T0 - DECK / T0) - 4.905 * d * d
		var dip := R.ss(10.56, 10.78, t0)
		var u0 := clampf((t0 - 10.80) / (JUMP - 10.80), 0.0, 1.0)
		var load := dip * (1.0 - u0 * u0)      # leaves the crouch with the speed the leap needs
		var g := maxf(0.0, d - T0)
		var hit := 5.4 * g * (1.0 - g / 0.32) if g < 0.16 else 0.432      # the legs take the fall: the body keeps its speed and slows down over 0.16 s
		hit *= 1.0 - R.ss(LAND + 0.24, LAND + 0.86, t0)
		var run := 1.6 * g * (1.0 - g / 0.28) if g < 0.14 else 0.112
		run *= 1.0 - R.ss(LAND + 0.24, LAND + 0.86, t0)
		var tuck := 0.07 * bump(t0, JUMP, JUMP + 0.34, LAND)
		b["sq"] = 0.03 * (1.0 - R.ss(10.0, 10.4, t0)) + 0.13 * load + hit + tuck
		b["hin"] = 0.22 * load + 1.05 * hit
		b["fx"] = 0.14 * pow(clampf((t0 - JUMP + 0.20) / 0.20, 0.0, 1.0), 2.0) * (1.0 - R.ss(JUMP + 0.05, LAND, t0)) + run
		b["calm"] = R.ss(JUMP - 0.24, JUMP - 0.10, t0) * (1.0 - R.ss(LAND + 0.10, LAND + 0.40, t0))
		b.erase("knee")
		b["swing"] = 1.0 - bump(t0, JUMP - 0.30, JUMP - 0.10, LAND + 0.5) if t0 < JUMP - 0.1 else R.ss(LAND + 0.1, LAND + 0.5, t0)      # no walking swing in the leap
		if d > 0.0 and d < T0:
			var u := d / T0
			b["feet"] = [minf(1.0, minf(d / 0.10, (T0 - d) / 0.14)), Vector3(0.10 - 0.05 * u, -0.17, 0.30 - 0.24 * R.ss(0.35, 1.0, u)), Vector3(-0.04 - 0.02 * u, 0.17, 0.26 - 0.20 * R.ss(0.35, 1.0, u)), lerpf(-0.45, -0.20, u)]
	var p := man(id, t0, b, z)
	if id == "e" and t0 > JUMP - 0.3 and t0 < LAND + 0.7:      # arms swing up with the leap and out for balance
		var w := bump(t0, JUMP - 0.12, JUMP + 0.28, LAND + 0.60)
		var fr := R.frames(p)
		for k: String in ["l", "r"]:
			var sd := -1.0 if k == "l" else 1.0
			var up := {"p": (fr["shoulder_" + k] as Vector3) + Vector3(0.20, sd * 0.30, -0.28 + 0.10 * sd), "x": Vector3(0.65, sd * 0.45, -0.35), "z": Vector3(0.3, sd * 0.6, 0.7), "curl": 0.35}
			p[k + "h"] = R.mix_item(p[k + "h"], up, w)
			p["pole" + k] = (p["pole" + k] as Vector3).lerp(Vector3(-0.5, sd, -0.3), w)
	if id == "d":
		fist(p, "r", t0, 10.55, 11.40)
	return p

# ---------------------------------------------------------------- F: crew chief, rifle in his right hand
static func man_f(t: float) -> Dictionary:
	var b := {"sling": false, "look": [[0.0, Vector3(5.0, 4.0, 1.8)], [1.9, Vector3(13.8, 0.4, 1.4), 0.4], [3.4, Vector3(4.6, 3.3, 2.0), 0.35], [5.2, Vector3(11.8, 2.4, 3.2), 0.4], [7.6, Vector3(4.8, 5.5, 1.4), 0.4], [9.9, Vector3(14.4, -1.4, 1.9), 0.35], [10.7, Vector3(10.8, 2.6, 3.7), 0.35], [11.5, Vector3(4.8, 3.6, 2.0), 0.35], [12.15, Vector3(3.8, 5.0, 1.8), 0.3], [12.7, Vector3(2.5, 3.3, 3.0), 0.35], [13.5, Vector3(12.5, 0.5, 3.6), 0.45]]}
	var ld := bump(t, 12.25, 12.55, 12.80)
	var ch := bump(t, CLEAR - 0.16, CLEAR + 0.02, CLEAR + 0.6)
	b["tw"] = 0.09 + 0.10 * ld + 0.22 * ch
	b["hin"] = -0.02 * ld + 0.08 * ch
	b["fx"] = 0.02 * sin(t * 0.9) - 0.02 * ld + 0.05 * ch
	b["fy"] = 0.022 * sin(t * 0.63 + 1.0)
	var p := man("f", t, b)
	var s: Vector3 = R.frames(p).shoulder_l
	var c := TAU * k1([[12.42, 0.0], [12.92, 2.0]], t)
	var up := {"p": s + Vector3(0.10 + 0.075 * cos(c), -0.13 + 0.075 * sin(c), 0.545), "x": Vector3(0.10 * cos(c), -0.05 + 0.10 * sin(c), 1), "z": Vector3(-1, 0, 0.1), "curl": 0.05}
	var chop := {"p": s + Vector3(0.560, -0.06, 0.06), "x": Vector3(1, -0.05, 0.05), "z": Vector3(0, -1, 0.05), "curl": 0.0}
	var rest := R.grip(p, "rifle", "l")
	p.lh = grips([[12.10, rest], [12.45, up, Vector3(0.10, -0.12, 0.0)], [CLEAR - 0.14, up], [CLEAR + 0.04, chop, Vector3(0.12, -0.02, 0.08)], [13.75, chop], [14.25, rest, Vector3(0.0, -0.10, -0.06)]], t)
	if t <= 12.10 or t >= 14.25:
		p.lh = "rifle"
	else:
		p.lh.erase("w")
		var v: Vector3 = (p.lh.p as Vector3) - s
		p.lh.p = s + v.limit_length(0.600)
	p.polel = k3([[12.10, p.polel], [12.40, Vector3(0.05, -1.0, -0.35)], [13.75, Vector3(-0.1, -0.7, -1.0)], [14.25, p.polel]], t)
	return p

static func world(t: float) -> Array:
	return [man_a(t), man_b(t), man_c(t), man_de("d", t), man_de("e", t), man_f(t)]

static func squad(t: float) -> Array:
	var o := world(t)
	for p: Dictionary in o:
		p.root = Transform3D(Basis.IDENTITY, Vector3(-CAM.x, -CAM.y, 0)) * (p.root as Transform3D)
	return o

# ================================================================ what stands and lies around
static func rack(S: Array, T: Dictionary) -> void:      # missile rack: two cradles, two ends
	for x: float in [4.10, 5.62]:
		var pt := M.part(S, 1)
		B.bx(pt, T, x - 0.05, x + 0.05, 6.09, 7.02, 0.0, 0.07, D.PX, 0.02)
		for y: float in [RACKY, 6.84]:
			B.bx(pt, T, x - 0.04, x + 0.04, y - 0.05, y + 0.05, 0.07, 0.68, D.PY, 0.015)
			for e: float in [-1.0, 1.0]:
				B.rod(pt, T, Vector3(x, y, 0.66), Vector3(x, y + e * 0.155, 0.86), 0.030, B.ST, 6)
		B.rod(pt, T, Vector3(x, RACKY, 0.36), Vector3(x, 6.84, 0.36), 0.025, B.FR, 6)
	var q := M.part(S, 1)
	for y: float in [6.13, 6.98]:
		B.rod(q, T, Vector3(4.10, y, 0.05), Vector3(5.62, y, 0.05), 0.030, B.FR, 6)

static func caddy(S: Array, T: Dictionary) -> void:      # barrel stand
	for x: float in [13.42, 14.52]:
		var pt := M.part(S, 1)
		B.bx(pt, T, x - 0.04, x + 0.04, 0.12, 0.86, 0.0, 0.05, D.PX, 0.015)
		B.bx(pt, T, x - 0.03, x + 0.03, 0.455, 0.525, 0.05, 0.80, D.PY, 0.01)
		B.bx(pt, T, x - 0.035, x + 0.035, 0.22, 0.77, 0.78, 0.83, D.PX, 0.01)
		for y: float in [0.24, 0.495, 0.75]:
			B.rod(pt, T, Vector3(x, y, 0.82), Vector3(x, y, 0.96), 0.020, B.ST, 5)
	B.rod(M.part(S, 1), T, Vector3(13.42, 0.49, 0.30), Vector3(14.52, 0.49, 0.30), 0.025, B.FR, 6)

static func stand(S: Array, T: Dictionary) -> void:      # work stand in front of the jaw
	var F0: Transform3D = jaw().F
	var F := B.fx(T, Vector3(F0.origin.x, F0.origin.y, 0.0), F0.basis.x, Z)
	var pt := M.part(S, 1)
	B.bx(pt, F, -1.66, 1.66, 0.02, 1.06, DECK - 0.09, DECK, D.PX, 0.02)
	for i in 9:
		var x := -1.44 + 0.36 * i
		M.dline(pt, F, Vector3(x, 0.06, DECK + 0.002), Vector3(x, 1.02, DECK + 0.002), B.SEAM, Z)
	B.wear(pt, F, Vector3(-1.62, 1.04, DECK + 0.003), Vector3(1.62, 1.04, DECK + 0.003), Z, 0.5)
	for x: float in [-1.52, 1.52]:
		for y: float in [0.12, 0.96]:
			var q := M.part(S, 1)
			B.bx(q, F, x - 0.045, x + 0.045, y - 0.045, y + 0.045, 0.05, DECK - 0.08, D.PY, 0.01)
			B.bx(q, F, x - 0.11, x + 0.11, y - 0.11, y + 0.11, 0.0, 0.05, B.FR, 0.02)
		B.rod(M.part(S, 1), F, Vector3(x, 0.12, 0.35), Vector3(x, 0.96, 1.35), 0.026, B.ST, 6)
	for q: Array in [[0.96, -1.0], [0.12, 1.0]]:
		B.rod(M.part(S, 1), F, Vector3(-1.52 * float(q[1]), q[0], 0.30), Vector3(1.52 * float(q[1]), q[0], 1.40), 0.026, B.ST, 6)
	var r := M.part(S, 1)      # slot rail for two plates
	for x: float in [-0.52, 0.52]:
		var h := lerpf(jaw().q[0].z, jaw().q[1].z, x / 1.64 + 0.5) + SLOTZ      # as high as the lower edge that rests on it
		B.bx(r, F, x - 0.05, x + 0.05, 0.08, 0.62, DECK, h, D.PY, 0.02)
		for y: float in [0.13, 0.325, 0.58]:
			B.rod(r, F, Vector3(x, y, h - 0.02), Vector3(x, y, h + 0.10), 0.018, B.ST, 5)

static func things(S: Array, T: Dictionary, t: float) -> void:
	rack(S, T)
	caddy(S, T)
	stand(S, T)
	for k in 2:
		if t < HOME[k] or out(t) > 0.5:
			draw_missile(S, T, missile(k, t))
	draw_barrel(S, T, barrel(true, t), 1.0, t)
	draw_barrel(S, T, barrel(false, t), 0.0, t)
	for old: bool in [true, false]:
		FX._put(S, plate_piece(old), plate_x(old, t), 1.0)
	var q := tool(t)
	var pt := M.part(S, 6)
	M.cyl(pt, T, (q[0] as Vector3) - (q[1] as Vector3) * 0.035, q[1], 0.008, 0.035, 6, B.ST, {"edge": false})
	M.cyl(pt, T, (q[0] as Vector3) - (q[1] as Vector3) * 0.150, q[1], 0.021, 0.080, 7, B.GN)

static func bay(S: Array, T: Dictionary, t: float) -> void:      # what the missing plate uncovers
	if t < POP - 0.14 or t > SLAM:
		return
	var X := hull(t) * (jaw().F as Transform3D)
	var F := B.fx(T, X.origin, X.basis.x, Z)
	var pt := M.part(S, 1)
	var n := Vector3(0, 1, 0)
	var j: Array = jaw().q
	M.dpoly(pt, F, j.map(func(v): return Vector3(v.x, v.y + 0.012, v.z)), Color8(13, 12, 13), n)
	for i in 5:
		var u := 0.10 + 0.20 * i
		B.rod(pt, F, (j[0] as Vector3).lerp(j[1], u) + n * 0.02, (j[3] as Vector3).lerp(j[2], u) + n * 0.02, 0.020, B.FR, 5)
	for i in 3:
		var a: Vector3 = (j[0] as Vector3).lerp(j[3], 0.22 + 0.26 * i) + n * 0.035
		var e: Vector3 = (j[1] as Vector3).lerp(j[2], 0.22 + 0.26 * i) + n * 0.035
		B.cable(pt, F, [a, a.lerp(e, 0.35) - Z * 0.05, a.lerp(e, 0.7) + Z * 0.03, e], 0.018, [B.CB, RD, B.ST][i], 3)

static func shift(S: Array, from: int) -> void:
	R._move(S, from, S.size(), Transform3D(Basis.IDENTITY, Vector3(-CAM.x, -CAM.y, 0)))

static func props(S: Array, T: Dictionary, t: float) -> void:
	var st := state(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-CAM.x, -CAM.y, 0)) * (st.X as Transform3D)
	st["spot"] = Transform3D(Basis.IDENTITY, Vector3(-CAM.x, -CAM.y, 0))
	FX.shadow(S, st)
	var n := S.size()
	things(S, T, t)
	K.shadow_only(S, n)
	shift(S, n)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var st := state(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-CAM.x, -CAM.y, 0)) * (st.X as Transform3D)
	st["spot"] = Transform3D(Basis.IDENTITY, Vector3(-CAM.x, -CAM.y, 0))
	S.append_array(parts(st))
	var n := S.size()
	things(S, T, t)
	bay(S, T, t)
	smoke(S, T, t)
	shift(S, n)

static func haze(S: Array, c: Vector3, t: float, k: float, seed: float, r := 0.06, rise := 0.55) -> void:
	var pt := M.part(S, 8)
	for i in 8:
		var a := fposmod(t * 0.62 + i / 8.0, 1.0)
		var h := FX.hs(i + floorf(t * 0.62 + i / 8.0), seed)
		R.puff(pt, c + Vector3((h - 0.5) * 0.12 + 0.12 * a, 0.05 * (h - 0.5), rise * a * 1.5), r * (0.6 + 2.2 * a), Color(0.52, 0.51, 0.50, 0.15 * k * minf(1.0, a * 6.0) * (1.0 - a)))

static func smoke(S: Array, T: Dictionary, t: float) -> void:
	var X := barrel(true, t)
	for x: float in [0.45, 0.85]:
		haze(S, X * Vector3(x, 0, 0.05), t, lerpf(1.0, 0.35, R.ss(3.0, 14.0, t)), x * 9.0)
	haze(S, Vector3(0.7, 2.2, 5.1), t, 0.9, 3.3, 0.12, 0.8)
	haze(S, Vector3(8.4, 7.5, 5.7), t, 0.7, 5.1, 0.10, 0.8)
	var G := aim_b(BD)
	# the lock breaks, the barrel scrapes out, the new one seats
	R.sparks(S, T, PIV + Vector3(0, 0.126, 0) + BD * 1.0, t - OUT[0], 8, 1.6, Vector3(0.5, 0.6, 0.4), 0.35, 5)
	R.sparks(S, T, PIV + Vector3(0, 0.126, 0) + BD * 1.0, t - SEAT, 6, 1.4, Vector3(0.2, 0.7, 0.5), 0.30, 9)
	# plate
	for e: float in [-0.7, 0.0, 0.7]:
		dustlet(S, hull_pt(Vector3(e, 0.10, -0.45)), t - POP, 0.10, Vector3(0, 0.10, -0.25), Color(0.16, 0.14, 0.13, 0.26))
		dustlet(S, hull_pt(Vector3(e, 0.08, -0.45)), t - SLAM, 0.07, Vector3(0, 0.12, -0.12), Color(0.55, 0.53, 0.49, 0.18))
	R.sparks(S, T, hull_pt(Vector3(0.75, 0.08, 0.2)), t - POP, 9, 2.0, Vector3(0.3, 0.9, 0.3), 0.40, 13)
	R.sparks(S, T, hull_pt(Vector3(-0.75, 0.08, 0.2)), t - POP - 0.05, 7, 1.8, Vector3(-0.3, 0.9, 0.3), 0.40, 14)
	for e: float in [-1.0, 0.0, 1.0]:
		dustlet(S, (jaw().F as Transform3D) * Vector3(1.33 + 0.16 * e, 2.05, 0.0) * Vector3(1, 1, 0) + Z * 0.05, t - LAND, 0.10, Vector3(0.25 * e, 0.10, 0.10), Color(0.60, 0.58, 0.50, 0.17))
	# missiles
	for k in 2:
		var c := line(k, 0.0, t) * Vector3(0.10, 0, 0)
		R.sparks(S, T, c + Vector3(0, 0.15, -0.05), t - float(HOME[k]), 9, 1.9, Vector3(0.9, 0.5, 0.2), 0.34, 21 + k)
		dustlet(S, c, t - float(HOME[k]), 0.09, Vector3(0.25, 0.06, -0.05), Color(0.58, 0.57, 0.54, 0.20))
	# weld
	if arc(t) > 0.1:
		var a := tip(t)
		var f := 0.65 + 0.35 * FX.hs(floorf(t * 50.0), 3.0)
		var pt := M.part(S, 8)
		R.puff(pt, a, 0.30 * f, Color(1.0, 0.62, 0.42, 0.12))
		R.puff(pt, a, 0.13 * f, Color(1.0, 0.80, 0.66, 0.38))
		R.puff(pt, a, 0.045, Color(1.0, 0.98, 0.94, 0.96))
	for q: Array in WELD:
		var n := int((float(q[1]) - float(q[0])) / 0.05)
		for i in n:
			var b := float(q[0]) + i * 0.05
			if t >= b and t < b + 0.6:
				R.sparks(S, T, tip(b), t - b, 5, 1.7, Vector3(0.1, 0.9, 0.2), 0.6, i + 3)

static func dustlet(S: Array, c: Vector3, d: float, r: float, dir: Vector3, col: Color) -> void:
	if d <= 0.0 or d > 0.7:
		return
	var g := d / 0.7
	R.puff(M.part(S, 8), c + dir * sqrt(g), r * (0.7 + 1.8 * sqrt(g)), Color(col.r, col.g, col.b, col.a * (1.0 - g)))
