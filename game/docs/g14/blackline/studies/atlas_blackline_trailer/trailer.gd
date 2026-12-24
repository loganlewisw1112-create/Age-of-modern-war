extends RefCounted
## Atlas box trailer for the Blackline, 16.5 x 3.8 x 4.4 m. x = 0 at the middle, x forward, y right, z up, ground z = 0.
## Keys: ramp 0..1, door 0..1 or [left, right], gun 0..1 (hatch, ring gun and lift), gyaw, gel, smoke 0..1, light "white" | "off",
##       clamp 0..1 or Array of 24, cut {"near": -1 | 1} = roof and near wall off, legs 0..1 (landing legs down), nodock (cut view without the near row).
##       shutter 0..1 (ammunition locker open), locker 0..1 (battery lockers under the floor open), nose 0..1 (generator door open), nopair (without the docks of the heavy and spotter).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("../blackline_study/mastodon.gd")
const K = preload("../blackline_study/veh_kit.gd")
const B = preload("../blackline_study/blackline_model.gd")
const A = preload("atlas_kit.gd")
const D = preload("mechanic.gd")
const G = preload("ring_gun.gd")

const XF := 8.25
const XR := -8.25
const OW := 1.90      # outside of the ribs
const PW := 1.855     # bottom of the ribs
const IW := 1.78      # inside wall
const FL := 1.68      # floor
const CE := 4.20      # ceiling
const RT := 4.36      # roof
const KX := 7.10      # kingpin
const WR := 0.60
const AX := [-7.20, -5.88, -4.56, -3.24]
const RY := 1.62      # half width of the ramp opening
const RH := 4.16      # top of the ramp opening
const DX0 := 4.38     # side doors
const DX1 := 5.58
const DH := 4.04
const DR0 := 3.40     # docks run back from here
const PITCH := 0.90
const DY := 1.50      # robot's middle line in its dock
const MX := 3.85      # hover mechanic's panel
const HD := Vector3(6.21, -1.09, FL)      # heavy's dock, against the left wall, facing the ramp
const SD := Vector3(6.24, 1.19, FL)       # spotter's dock, against the right wall, facing the ramp
const GX := 7.40      # ring gun and lift
const L1 := 2.44      # ramp leaves
const L2 := 2.30
const ZU := Vector3(0, 0, 1)
const XU := Vector3(1, 0, 0)
const RIB := 0.275

static func f(a: Dictionary, k: String, d := 0.0) -> float:
	return float(a.get(k, d))
static func dr(a: Dictionary, s: float) -> float:
	var v = a.get("door", 0.0)
	return float(v[0 if s < 0.0 else 1]) if v is Array else float(v)

## Dock i: 0-11 left wall, 12-23 right wall, 0 and 12 at the front. Backs to the wall, facing the walkway.
static func dock(i: int) -> Transform3D:
	var s := -1.0 if i < 12 else 1.0
	return K.at(Vector3(DR0 - PITCH * (i % 12 + 0.5), s * DY, FL), -s * PI / 2.0)

static func ramp_ang() -> float:
	return asin((FL - 0.05) / (L1 + L2 - 0.05))
static func ramp_z(x: float) -> float:      # standing height on floor, ramp or ground
	return FL if x > XR else maxf(0.0, FL + 0.015 - (XR - x) * tan(ramp_ang()))
const DL := 2.36      # side door leaf
static func stair_ang() -> float:
	return asin((FL - 0.06) / DL)
## Tread i of the side stairs: [distance out from the wall, height]
static func tread(i: int) -> Vector2:
	var t := 0.30 + i * 0.36
	return Vector2(OW + cos(stair_ang()) * t + 0.10, FL - sin(stair_ang()) * t + 0.10)

static func trailer(S: Array, T: Dictionary, a := {}) -> void:
	C.rng.seed = 77
	C.redl = 1.0
	C.lamp = 1.0
	B.lit = 1.0
	var cut: Dictionary = a.get("cut", {})
	var near := float(cut.get("near", 0.0))
	_wheels(S, T, near)
	_frame(S, T, a)
	_bay(S, T, a, near)
	_ramp(S, T, f(a, "ramp"), near)
	_front(S, T, f(a, "nose"))
	for s: float in [-1.0, 1.0]:
		if s == near:
			_cut_edge(S, T, s)
			continue
		if near == 0.0:
			_side(S, T, s, dr(a, s))
		else:
			_far_rim(S, T, s)
	_tail(S, T, near)
	if near == 0.0:
		_roof(S, T, f(a, "gun"), f(a, "smoke"))
	if not a.get("nolift", false):
		_lift(S, T, a, near)

# ---------------------------------------------------------------- running gear
static func _wheels(S, T, near: float) -> void:
	for x: float in AX:
		for s: float in [-1.0, 1.0]:
			A.tyre(S, M.sub(T, Vector3(x, s * 1.61, WR)), s, WR, 0.50)
	var p := M.part(S, 0)
	for x: float in AX:
		L.rod(p, T, Vector3(x, -1.4, WR), Vector3(x, 1.4, WR), 0.075, A.g(A.CHS), 10)
		for s: float in [-1.0, 1.0]:      # trailing arm and air bag
			L.beam(p, T, Vector3(x + 0.55, s * 0.72, 1.12), Vector3(x, s * 0.78, WR), 0.10, 0.13, A.g(A.GRD))
			L.cylz(p, T, x - 0.28, s * 0.78, 0.74, 1.14, 0.15, A.g(A.RUB), 12, {"edge": false})

static func _frame(S, T, a: Dictionary) -> void:
	var p := M.part(S, 0)
	for s: float in [-1.0, 1.0]:
		L.bx(p, T, -8.05, 4.4, minf(s * 0.52, s * 0.68), maxf(s * 0.52, s * 0.68), 1.14, 1.50, A.g(A.CHS))
	for i in 13:
		L.bx(p, T, -7.9 + i * 1.0, -7.82 + i * 1.0, -1.80, 1.80, 1.36, 1.50, A.g(A.CHS))
	L.bx(p, T, XR + 0.02, XF - 0.02, -1.84, 1.84, 1.50, FL - 0.01, A.g(A.GRD))
	L.bx(p, T, 5.9, XF - 0.05, -0.95, 0.95, 1.475, 1.51, A.g(A.CHS))      # coupling plate
	L.rod(p, T, Vector3(KX, 0, 1.38), Vector3(KX, 0, 1.50), 0.06, A.g(A.STL), 12)
	for s: float in [-1.0, 1.0]:
		var ny := Vector3(0, s, 0)
		var r := M.part(S, 1)
		# guards over the wheels
		L.bx(r, T, -7.98, -2.50, minf(s * 1.34, s * 1.92), maxf(s * 1.34, s * 1.92), 1.29, 1.35, A.g(A.GRA))
		L.bx(r, T, -7.98, -2.50, minf(s * 1.88, s * 1.93), maxf(s * 1.88, s * 1.93), 1.20, 1.36, A.g(A.GRL))
		for x: float in [-8.00, -2.48]:
			L.beam(r, T, Vector3(x, s * 1.63, 1.32), Vector3(x + (0.24 if x > -5.0 else -0.06), s * 1.63, 0.92), 0.58, 0.05, A.g(A.GRA))
		L.bx(r, T, -8.08, -8.05, minf(s * 1.36, s * 1.88), maxf(s * 1.36, s * 1.88), 0.30, 0.95, A.g(A.RUB))      # mud flap
		A.q(r, T, [Vector3(-8.08, s * 1.48, 0.42), Vector3(-8.08, s * 1.76, 0.42), Vector3(-8.08, s * 1.76, 0.50), Vector3(-8.08, s * 1.48, 0.50)], A.GOLD, Vector3(-1, 0, 0))
		# lockers, spare wheel, side guard rails
		for x: Array in [[0.75, 1.75], [1.80, 2.80]]:
			if f(a, "locker") > 0.02:
				_locker_open(r, T, x[0], x[1], s)
				continue
			L.bx(r, T, x[0], x[1], minf(s * 1.3, s * 1.86), maxf(s * 1.3, s * 1.86), 0.70, 1.40, A.g(A.GRL), Vector3(0, 0, 0.02))
			A.q(r, T, [Vector3(x[0] + 0.06, s * 1.865, 0.76), Vector3(x[1] - 0.06, s * 1.865, 0.76), Vector3(x[1] - 0.06, s * 1.855, 1.34), Vector3(x[0] + 0.06, s * 1.855, 1.34)], A.GRA, ny, 0.004)
			for e: float in [0.22, 0.78]:
				var m: float = lerpf(x[0], x[1], e)
				L.bx(r, T, m - 0.04, m + 0.04, minf(s * 1.85, s * 1.89), maxf(s * 1.85, s * 1.89), 1.22, 1.32, A.g(A.STL))
			A.q(r, T, [Vector3(x[0] + 0.10, s * 1.865, 0.80), Vector3(x[0] + 0.30, s * 1.865, 0.80), Vector3(x[0] + 0.30, s * 1.865, 0.86), Vector3(x[0] + 0.10, s * 1.865, 0.86)], A.GOLD, ny, 0.012)
		for z: float in [0.74, 1.04]:
			L.bx(r, T, -2.05, 0.62, minf(s * 1.8, s * 1.85), maxf(s * 1.8, s * 1.85), z, z + 0.12, A.g(A.STL.darkened(0.30)))
		for x: float in [-1.95, -0.70, 0.52]:
			L.bx(r, T, x - 0.03, x + 0.03, minf(s * 1.76, s * 1.81), maxf(s * 1.76, s * 1.81), 0.70, 1.50, A.g(A.CHS))
		if s > 0.0:
			var W := M.sub(T, Vector3(-0.70, 1.12, 0.86))
			A.tyre(S, W, 1.0, 0.52, 0.40)
		else:
			L.rod(r, T, Vector3(-1.75, -1.38, 0.92), Vector3(0.35, -1.38, 0.92), 0.24, A.g(A.GRD), 16)      # air tank
			for x: float in [-1.35, -0.05]:
				L.rod(r, T, Vector3(x - 0.03, -1.38, 0.92), Vector3(x + 0.03, -1.38, 0.92), 0.255, A.g(A.GOLD.darkened(0.15)), 16)
		# landing leg: box, inner leg, foot, brace
		var d := f(a, "legs")
		var lx := 3.42
		L.bx(r, T, lx - 0.10, lx + 0.10, minf(s * 1.3, s * 1.48), maxf(s * 1.3, s * 1.48), 0.62, 1.50, A.g(A.GRL))
		var z0 := lerpf(0.50, 0.05, d)
		L.bx(r, T, lx - 0.07, lx + 0.07, minf(s * 1.32, s * 1.46), maxf(s * 1.32, s * 1.46), z0, 0.66, A.g(A.STL))
		L.bx(r, T, lx - 0.17, lx + 0.17, minf(s * 1.23, s * 1.55), maxf(s * 1.23, s * 1.55), z0 - 0.05, z0, A.g(A.GRD))
		L.beam(r, T, Vector3(lx - 0.05, s * 1.39, 0.90), Vector3(lx - 0.62, s * 0.75, 1.42), 0.06, 0.06, A.g(A.GRD))
		A.q(r, T, [Vector3(lx - 0.10, s * 1.48, 0.64), Vector3(lx + 0.10, s * 1.48, 0.64), Vector3(lx + 0.10, s * 1.48, 0.78), Vector3(lx - 0.10, s * 1.48, 0.78)], A.GOLD, ny)
		# bottom rail with gold reflector dashes and amber side lamps
		L.bx(r, T, XR, XF, minf(s * 1.82, s * 1.915), maxf(s * 1.82, s * 1.915), 1.47, FL + 0.03, A.g(A.GRL))
		var i := 0
		while XR + 0.25 + i * 0.46 < XF - 0.3:
			var x := XR + 0.25 + i * 0.46
			A.q(r, T, [Vector3(x, s * 1.915, 1.545), Vector3(x + 0.30, s * 1.915, 1.545), Vector3(x + 0.30, s * 1.915, 1.62), Vector3(x, s * 1.915, 1.62)], A.GOLD, ny)
			i += 1
	L.beam(p, T, Vector3(3.42, -1.35, 1.02), Vector3(3.42, 1.35, 1.02), 0.05, 0.08, A.g(A.GRD))

## Battery locker under the floor with its lid hanging open. Shut, it looks like any trailer toolbox.
static func _locker_open(r, T, x0: float, x1: float, s: float) -> void:
	var ny := Vector3(0, s, 0)
	var y0 := s * 1.30
	var y1 := s * 1.86
	for v: Array in [[x0, x1, 0.70, 0.74], [x0, x1, 1.36, 1.40], [x0, x0 + 0.04, 0.74, 1.36], [x1 - 0.04, x1, 0.74, 1.36]]:
		L.bx(r, T, v[0], v[1], minf(y0, y1), maxf(y0, y1), v[2], v[3], A.g(A.GRL))
	A.q(r, T, [Vector3(x0 + 0.04, s * 1.36, 0.74), Vector3(x1 - 0.04, s * 1.36, 0.74), Vector3(x1 - 0.04, s * 1.36, 1.36), Vector3(x0 + 0.04, s * 1.36, 1.36)], C.BLK, ny)
	for i in 2:
		_module(r, T, x0 + 0.07, x1 - 0.07, s * 1.80, 0.40, 0.77 + i * 0.295, 1.035 + i * 0.295, s, 4 - i)
	L.bx(r, T, x0, x1, minf(s * 1.87, s * 1.90), maxf(s * 1.87, s * 1.90), 0.12, 0.70, A.g(A.GRA))
	A.q(r, T, [Vector3(x0 + 0.05, s * 1.90, 0.17), Vector3(x1 - 0.05, s * 1.90, 0.17), Vector3(x1 - 0.05, s * 1.90, 0.65), Vector3(x0 + 0.05, s * 1.90, 0.65)], A.GRD, ny)
	for e: float in [0.2, 0.8]:
		var m := lerpf(x0, x1, e)
		L.rod(r, T, Vector3(m - 0.06, s * 1.885, 0.70), Vector3(m + 0.06, s * 1.885, 0.70), 0.018, A.g(A.STL), 8)

# ---------------------------------------------------------------- box, outside
static func _ribs(pt, T, s: float, x0: float, x1: float, z0: float, z1: float, yo := OW, yi := PW) -> void:
	var n := maxi(1, int(round((x1 - x0) / RIB)))
	var w := (x1 - x0) / n
	var ref := func(x: float) -> Vector3: return Vector3(x, s * (yi - 0.3), (z0 + z1) * 0.5)
	for i in n:
		var x := x0 + i * w
		var v := [Vector2(0.0, yi), Vector2(0.30, yi), Vector2(0.42, yo), Vector2(0.88, yo), Vector2(1.0, yi)]
		for k in 4:
			var p: Vector2 = v[k]
			var q: Vector2 = v[k + 1]
			var xa := x + p.x * w
			var xb := x + q.x * w
			M.face(pt, T, [Vector3(xa, s * p.y, z0), Vector3(xb, s * q.y, z0), Vector3(xb, s * q.y, z1), Vector3(xa, s * p.y, z1)], ref.call((xa + xb) * 0.5), A.g(A.GRA if k != 0 else A.GRD), {"edge": false, "dt": 1 if k == 1 else (-1 if k == 3 else 0)})
		if i > 0 or true:
			M.dline(pt, T, Vector3(x + 0.88 * w, s * (yo + 0.002), z0), Vector3(x + 0.88 * w, s * (yo + 0.002), z1), A.GRL.lightened(0.05), Vector3(0, s, 0))

static func _side(S, T, s: float, o: float) -> void:
	var p := M.part(S, 1)
	var ny := Vector3(0, s, 0)
	var z0 := FL + 0.03
	var z1 := 4.24
	_ribs(p, T, s, XR + 0.14, DX0, z0, z1)
	_ribs(p, T, s, DX1, XF - 0.14, z0, z1)
	_ribs(p, T, s, DX0, DX1, DH, z1)
	_door(S, T, s, o)
	# top rail, corner posts, corner castings
	L.bx(p, T, XR, XF, minf(s * 1.8, s * 1.915), maxf(s * 1.8, s * 1.915), z1, RT, A.g(A.GRL))
	for x: float in [XR, XF - 0.14]:
		L.bx(p, T, x, x + 0.14, minf(s * 1.8, s * 1.915), maxf(s * 1.8, s * 1.915), z0, z1, A.g(A.GRL))
	for x: float in [XR - 0.01, XF - 0.19]:
		for z: float in [1.46, 4.21]:
			L.bx(p, T, x, x + 0.20, minf(s * 1.74, s * 1.935), maxf(s * 1.74, s * 1.935), z, z + 0.17, A.g(A.GOLD))
			var ex := Vector3(-1 if x < 0.0 else 1, 0, 0)
			var hs := [[Vector3(x + 0.10, s * 1.937, z + 0.085), ny], [Vector3(x - 0.002 if x < 0.0 else x + 0.202, s * 1.8375, z + 0.085), ex]]
			for hl: Array in hs:
				if z > 3.0:
					_lens(p, T, hl[0], hl[1])
				else:
					C.disc(p, T, hl[0], hl[1], 0.045, A.BLK, 10, 0.030)
	if s < 0.0:      # weak panel behind the ammunition locker, so a blast goes out through the wall
		for x: float in [7.055, 8.095]:
			M.dline(p, T, Vector3(x, s * (OW + 0.003), FL + 0.10), Vector3(x, s * (OW + 0.003), FL + 2.10), A.BLK, ny)
	# plain cargo box: only a small size code, handling marks and the team patch (owner 2026-12-23: no Atlas markings on the trailer)
	var d := M.part(S, 2)
	var u := Vector3(s, 0, 0)
	var cx := 7.0 if s > 0.0 else 7.9
	A.text(d, T, "2160 42", Vector3(cx, s * OW, 3.68), u, ZU, 0.17, ny, A.WHT.darkened(0.1), 0.18)
	A.marks(d, T, Vector3(6.1 if s > 0.0 else 6.8, s * OW, 2.12), u, ZU, 0.55, 0.026, 6, ny, A.WHT.darkened(0.35))
	A.q(d, T, [Vector3(7.10, s * OW, 2.62), Vector3(7.62, s * OW, 2.62), Vector3(7.62, s * OW, 3.06), Vector3(7.10, s * OW, 3.06)], Color.WHITE, ny, 0.010, true)
	for x: float in [-7.9, -2.4, 3.6, 7.9]:
		A.q(d, T, [Vector3(x - 0.07, s * 1.915, 4.27), Vector3(x + 0.07, s * 1.915, 4.27), Vector3(x + 0.07, s * 1.915, 4.32), Vector3(x - 0.07, s * 1.915, 4.32)], A.AMB, ny)

## Side door: a piece of the ribbed wall, hinged at the floor. Shut, its edges hide in the ribs. Open, its inside is a flight of steps.
static func _door(S, T, s: float, o: float) -> void:
	# local frame: x forward along the wall, u up the leaf; built flat in the wall, then turned out about the sill
	var h := DL
	var e := smoothstep(0.0, 1.0, o)
	var an := e * (PI / 2.0 + stair_ang())
	var cy := cos(an)
	var sy := sin(an)
	# point on the leaf: x, v up the leaf, w outward from the wall plane
	var at := func(x: float, v: float, w: float) -> Vector3:
		return Vector3(x, s * (PW - 0.02 + sy * v + cy * w), FL + 0.02 + cy * v - sy * w)
	var p := M.part(S, 1)
	var ps: Array = []
	var n := int(round((DX1 - DX0) / RIB))
	var w := (DX1 - DX0) / n
	var out: Vector3 = (at.call(5.0, 1.0, 1.0) - at.call(5.0, 1.0, 0.0))
	var b := at.call(4.98, h * 0.5, -0.02) as Vector3
	for i in n:
		var x := DX0 + i * w
		var v := [Vector2(0.0, 0.02), Vector2(0.30, 0.02), Vector2(0.42, 0.065), Vector2(0.88, 0.065), Vector2(1.0, 0.02)]
		for k in 4:
			var xa: float = x + v[k].x * w
			var xb: float = x + v[k + 1].x * w
			var ref: Vector3 = at.call((xa + xb) * 0.5, h * 0.5, -0.25)
			M.face(p, T, [at.call(xa, 0.01, v[k].y), at.call(xb, 0.01, v[k + 1].y), at.call(xb, h, v[k + 1].y), at.call(xa, h, v[k].y)], ref, A.g(A.GRA if k != 0 else A.GRD), {"edge": false, "dt": 1 if k == 1 else (-1 if k == 3 else 0)})
		M.dline(p, T, at.call(x + 0.88 * w, 0.01, 0.067), at.call(x + 0.88 * w, h, 0.067), A.GRL.lightened(0.05), out)
	if o < 0.02:      # shut: only a hair seam and a flat pull in one rib
		for x: float in [DX0 + 0.01, DX1 - 0.01]:
			M.dline(p, T, at.call(x, 0.0, 0.03), at.call(x, h, 0.03), A.BLK, out)
		M.dline(p, T, at.call(DX0, h, 0.069), at.call(DX1, h, 0.069), A.GRD, out)
		return
	# leaf body and its black inside
	M.prism(p, T, [at.call(DX0 + 0.01, 0.0, 0.02), at.call(DX1 - 0.01, 0.0, 0.02), at.call(DX1 - 0.01, h, 0.02), at.call(DX0 + 0.01, h, 0.02)], (at.call(5.0, 0.0, -0.05) as Vector3) - (at.call(5.0, 0.0, 0.02) as Vector3), C.rp(C.TAN))
	C.shade = 0.80
	var q := M.part(S, 2)
	var i := 0
	while i < 6:      # treads stand level when the leaf is down
		var t := 0.30 + i * 0.36
		var c := at.call(5.0, t, -0.05) as Vector3
		var y0 := c.y + s * (-0.06)
		var y1 := c.y + s * (0.20 * e)
		var zt := c.z + 0.075 * e
		L.bx(q, T, DX0 + 0.12, DX1 - 0.12, minf(y0, y1), maxf(y0, y1), zt - 0.035, zt, C.rp(C.OCHRE))
		A.q(q, T, [Vector3(DX0 + 0.14, y1 - s * 0.035, zt), Vector3(DX1 - 0.14, y1 - s * 0.035, zt), Vector3(DX1 - 0.14, y1 - s * 0.01, zt), Vector3(DX0 + 0.14, y1 - s * 0.01, zt)], Color8(196, 202, 208), ZU)
		i += 1
	for x: float in [DX0 + 0.09, DX1 - 0.09]:      # stringers and the two rams that lower the leaf
		var a0: Vector3 = at.call(x, 0.10, -0.09)
		var a1: Vector3 = at.call(x, h - 0.06, -0.09)
		L.beam(q, T, a0, a1, 0.06, 0.08, C.rp(C.BROWN))
		var j := Vector3(x + (0.05 if x > 5.0 else -0.05), s * (IW + 0.02), FL + 1.55)
		K.ram(q, T, j, at.call(x, h * 0.62, -0.08), 0.028, 0.9)
	# black reveal round the opening
	for x: float in [DX0, DX1]:
		L.bx(q, T, x - 0.03, x + 0.03, minf(s * IW, s * OW), maxf(s * IW, s * OW), FL, DH, C.rp(C.DARK))
	L.bx(q, T, DX0, DX1, minf(s * IW, s * OW), maxf(s * IW, s * OW), DH - 0.03, DH + 0.03, C.rp(C.DARK))
	L.bx(q, T, DX0, DX1, minf(s * IW, s * OW), maxf(s * IW, s * OW), FL - 0.02, FL + 0.02, C.rp(C.OCHRE))

static func _front(S, T, nose := 0.0) -> void:
	var p := M.part(S, 1)
	L.bx(p, T, XF - 0.12, XF, -1.80, 1.80, FL, RT - 0.02, A.g(A.GRA))
	for i in 9:
		if absf(-1.6 + i * 0.40) > 1.0:
			L.bx(p, T, XF - 0.01, XF + 0.035, -1.66 + i * 0.40, -1.54 + i * 0.40, FL + 0.1, RT - 0.15, A.g(A.GRL))
	L.bx(p, T, XF, XF + 0.10, -0.42, 0.42, 1.95, 2.35, A.g(A.GRD))      # plugs for the lines
	if nose > 0.02:
		_generator(S, T)
		return
	# fridge unit: explains the hum and the heat of the chargers. Behind its louvres sits a quiet generator.
	L.bx(p, T, XF, XF + 0.50, -0.95, 0.95, 2.74, 4.12, A.g(A.GRL), Vector3(0.10, 0.0, 0.08))
	A.q(p, T, [Vector3(XF + 0.44, -0.72, 2.86), Vector3(XF + 0.44, 0.72, 2.86), Vector3(XF + 0.44, 0.72, 3.92), Vector3(XF + 0.44, -0.72, 3.92)], A.BLK, XU, 0.07)
	for i in 9:
		L.bx(p, T, XF + 0.42, XF + 0.515, -0.70, 0.70, 2.90 + i * 0.115, 2.935 + i * 0.115, A.g(A.RIM))
	for c: float in [-0.42, 0.42]:
		C.disc(p, T, Vector3(XF + 0.32, c, 4.125), ZU, 0.15, A.BLK, 20)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			A.q(p, T, [Vector3(XF + 0.06, s * 0.95, 2.92 + i * 0.10), Vector3(XF + 0.36, s * 0.95, 2.92 + i * 0.10), Vector3(XF + 0.36, s * 0.95, 2.97 + i * 0.10), Vector3(XF + 0.06, s * 0.95, 2.97 + i * 0.10)], A.BLK, Vector3(0, s, 0.05), 0.012)

## The false fridge unit with its louvred door swung open: engine, generator, silencer and control box.
static func _generator(S, T) -> void:
	var p := M.part(S, 1)
	var x0 := XF
	var x1 := XF + 0.46
	A.q(p, T, [Vector3(x0 + 0.004, -0.92, 2.78), Vector3(x0 + 0.004, 0.92, 2.78), Vector3(x0 + 0.004, 0.92, 4.08), Vector3(x0 + 0.004, -0.92, 4.08)], C.BLK, XU)
	L.bx(p, T, x0, x1, -0.95, 0.95, 2.74, 2.80, A.g(A.GRL))
	L.bx(p, T, x0, x1, -0.95, 0.95, 4.06, 4.12, A.g(A.GRL))
	for s: float in [-1.0, 1.0]:
		L.bx(p, T, x0, x1, minf(s * 0.95, s * 0.90), maxf(s * 0.95, s * 0.90), 2.80, 4.06, A.g(A.GRL))
		C.disc(p, T, Vector3(XF + 0.26, s * 0.42, 4.125), ZU, 0.15, A.BLK, 20)
		for i in 6:
			A.q(p, T, [Vector3(XF + 0.06, s * 0.95, 2.92 + i * 0.10), Vector3(XF + 0.36, s * 0.95, 2.92 + i * 0.10), Vector3(XF + 0.36, s * 0.95, 2.97 + i * 0.10), Vector3(XF + 0.06, s * 0.95, 2.97 + i * 0.10)], A.BLK, Vector3(0, s, 0), 0.012)
	var q := M.part(S, 2)
	for x: float in [0.08, 0.36]:      # rails on rubber feet
		L.bx(q, T, x0 + x - 0.03, x0 + x + 0.03, -0.80, 0.72, 2.84, 2.90, A.g(A.STL.darkened(0.2)))
		for y: float in [-0.70, 0.0, 0.62]:
			L.cylz(q, T, x0 + x, y, 2.80, 2.84, 0.035, A.g(A.RUB), 10, {"edge": false})
	L.bx(q, T, x0 + 0.07, x0 + 0.38, -0.42, 0.12, 2.92, 3.26, A.g(A.STL.darkened(0.35)), Vector3(0.02, 0.02, 0.02))      # engine
	L.bx(q, T, x0 + 0.10, x0 + 0.35, -0.38, 0.08, 3.26, 3.42, A.g(A.STL.darkened(0.15)), Vector3(0.03, 0.02, 0.03))
	for i in 3:
		var y := -0.30 + i * 0.15
		L.rod(q, T, Vector3(x0 + 0.36, y, 3.32), Vector3(x0 + 0.42, y, 3.32), 0.030, A.g(A.STL), 10)
		L.bx(q, T, x0 + 0.378, x0 + 0.386, y - 0.05, y + 0.05, 2.98, 3.20, A.g(A.GRL))
	L.rod(q, T, Vector3(x0 + 0.22, 0.12, 3.13), Vector3(x0 + 0.22, 0.60, 3.13), 0.185, A.g(A.GRL.lightened(0.05)), 22)      # generator
	for y: float in [0.20, 0.30, 0.40, 0.50]:
		L.rod(q, T, Vector3(x0 + 0.22, y, 3.13), Vector3(x0 + 0.22, y + 0.02, 3.13), 0.192, A.g(A.GRD), 22)
	L.rod(q, T, Vector3(x0 + 0.22, 0.60, 3.13), Vector3(x0 + 0.22, 0.66, 3.13), 0.11, A.g(A.STL), 16)
	K.ring(q, T, Vector3(x0 + 0.23, -0.52, 3.16), Vector3(0, 1, 0), 0.20, -0.03, 0.20, 0.03, C.rp(C.PODD), false, 22)      # cooling fan and radiator
	L.bx(q, T, x0 + 0.05, x0 + 0.42, -0.70, -0.60, 2.92, 3.42, A.g(A.GRD), Vector3(0.01, 0.01, 0.01))
	for i in 9:
		L.bx(q, T, x0 + 0.42, x0 + 0.426, -0.69, -0.61, 2.95 + i * 0.05, 2.97 + i * 0.05, A.g(A.STL))
	L.rod(q, T, Vector3(x0 + 0.20, -0.62, 3.70), Vector3(x0 + 0.20, 0.02, 3.70), 0.105, A.g(A.STL.darkened(0.1)), 18)      # silencer and pipes
	L.rod(q, T, Vector3(x0 + 0.20, -0.08, 3.40), Vector3(x0 + 0.20, -0.08, 3.62), 0.032, A.g(A.STL), 10)
	L.rod(q, T, Vector3(x0 + 0.26, -0.42, 3.78), Vector3(x0 + 0.26, -0.42, 4.06), 0.032, A.g(A.STL), 10)
	L.bx(q, T, x0 + 0.02, x0 + 0.34, 0.26, 0.82, 3.50, 3.98, A.g(A.GRA), Vector3(0.015, 0.015, 0.015))      # control box
	A.q(q, T, [Vector3(x0 + 0.345, 0.32, 3.72), Vector3(x0 + 0.345, 0.58, 3.72), Vector3(x0 + 0.345, 0.58, 3.90), Vector3(x0 + 0.345, 0.32, 3.90)], Color8(96, 128, 138), XU)
	for i in 4:
		C.disc(q, T, Vector3(x0 + 0.347, 0.64 + (i % 2) * 0.09, 3.76 + (i / 2) * 0.09), XU, 0.022, [A.GOLD, A.STL, A.STL, A.WHT][i], 10)
	C.hose(q, T, [Vector3(x0 + 0.30, 0.45, 3.50), Vector3(x0 + 0.40, 0.46, 3.40), Vector3(x0 + 0.36, 0.44, 3.30)], 0.018, A.GOLD, 6)
	C.hose(q, T, [Vector3(x0 + 0.30, 0.70, 3.50), Vector3(x0 + 0.36, 0.76, 3.20), Vector3(x0 + 0.20, 0.78, 2.86)], 0.018, C.BLK, 6)
	# door, swung right out to the far side
	var d := M.part(S, 3)
	L.bx(d, T, x1, x1 + 1.86, -0.99, -0.94, 2.78, 4.08, A.g(A.GRL))
	A.q(d, T, [Vector3(x1 + 0.10, -0.94, 2.90), Vector3(x1 + 1.76, -0.94, 2.90), Vector3(x1 + 1.76, -0.94, 3.96), Vector3(x1 + 0.10, -0.94, 3.96)], A.BLK, Vector3(0, 1, 0), 0.004)
	for i in 9:
		L.bx(d, T, x1 + 0.10, x1 + 1.76, -0.945, -0.915, 2.94 + i * 0.115, 2.975 + i * 0.115, A.g(A.RIM))
	for z: float in [2.95, 3.90]:
		L.rod(d, T, Vector3(x1, -0.955, z - 0.06), Vector3(x1, -0.955, z + 0.06), 0.022, A.g(A.STL), 8)

static func _roof(S, T, gun: float, smoke: float) -> void:
	var p := M.part(S, 1)
	var hx0 := G.HX0
	var hx1 := G.HX1
	var hw := G.HW
	for r: Array in [[XR, hx0, -1.82, 1.82], [hx1, XF, -1.82, 1.82], [hx0, hx1, -1.82, -hw], [hx0, hx1, hw, 1.82]]:
		L.bx(p, T, r[0], r[1], r[2], r[3], CE + 0.04, RT - 0.03, A.g(A.GRA), Vector3.ZERO, {"edge": false})
	var n := 30
	var w := (XF - XR - 0.24) / n
	for i in n:      # raised cross ribs, broken round the hatch
		var x := XR + 0.12 + i * w
		var sp := [[-1.81, 1.81]] if x + w < hx0 + 0.02 or x > hx1 - 0.02 else [[-1.81, -hw], [hw, 1.81]]
		for y: Array in sp:
			L.bx(p, T, x + 0.05, x + w - 0.13, y[0], y[1], RT - 0.03, RT + 0.012, A.g(A.GRL), Vector3(0.03, 0.0, 0.03), {"edge": false})
	var d := M.part(S, 2)
	for x: float in [-5.6, 0.9, 3.9]:      # ordinary whirlybird vents
		L.cylz(d, T, x, 1.10, RT, RT + 0.10, 0.17, A.g(A.GRD), 18, {"edge": false})
		C.ball(d, T, Vector3(x, 1.10, RT + 0.14), Vector3(0.21, 0.21, 0.13), Color8(112, 116, 122), 16, -0.4, PI / 2)
		for k in 8:
			var t := TAU * k / 8.0
			M.dline(d, T, Vector3(x + cos(t) * 0.21, 1.10 + sin(t) * 0.21, RT + 0.14), Vector3(x + cos(t + 0.3) * 0.05, 1.10 + sin(t + 0.3) * 0.05, RT + 0.27), A.BLK, Vector3(cos(t), sin(t), 0.6))
	G.lids(S, T, gun)
	_smoke(S, T, smoke)

## Smoke tubes at the four roof corners, flush lids when shut.
static func _smoke(S, T, u: float) -> void:
	for x: float in [XR + 0.62, 5.15]:
		for s: float in [-1.0, 1.0]:
			var p := M.part(S, 2)
			var c := Vector3(x, s * 1.48, RT + 0.012)
			if u < 0.02:
				M.dline(p, T, c + Vector3(-0.26, -0.17, 0.004), c + Vector3(0.26, -0.17, 0.004), A.GRD, ZU)
				M.dline(p, T, c + Vector3(-0.26, 0.17, 0.004), c + Vector3(0.26, 0.17, 0.004), A.GRD, ZU)
				continue
			C.shade = 0.66
			L.bx(p, T, c.x - 0.27, c.x + 0.27, c.y - 0.18, c.y + 0.18, c.z, c.z + 0.02, C.rp(C.BLK))
			L.bx(p, T, c.x - 0.25, c.x + 0.25, minf(c.y - s * 0.20, c.y - s * 0.50), maxf(c.y - s * 0.20, c.y - s * 0.50), c.z, c.z + 0.022, C.rp(C.TAN))
			var h := 0.16 * u
			L.bx(p, T, c.x - 0.22, c.x + 0.22, c.y - 0.08, c.y + 0.08, c.z, c.z + h, C.rp(C.DARK.lightened(0.08)))
			for i in 4:
				var dir := Vector3((-0.5 + 0.33 * i) * 0.8, s * 0.85, 0.62).normalized()
				var o := c + Vector3(-0.165 + 0.11 * i, 0, h)
				L.rod(p, T, o, o + dir * 0.20, 0.046, C.rp(C.PODD), 12)
				C.disc(p, T, o + dir * 0.203, dir, 0.034, C.BLK, 12)

static func _tail(S, T, near: float) -> void:
	var p := M.part(S, 1)
	var X := Vector3(-1, 0, 0)
	for s: float in [-1.0, 1.0]:
		if s == near:
			continue
		L.bx(p, T, XR, XR + 0.14, minf(s * RY, s * 1.82), maxf(s * RY, s * 1.82), FL, RH, A.g(A.GRL))
	if near == 0.0:
		L.bx(p, T, XR, XR + 0.14, -1.82, 1.82, RH, RT, A.g(A.GRL))
		for i in 3:
			A.q(p, T, [Vector3(XR, -0.22 + i * 0.18, 4.23), Vector3(XR, -0.14 + i * 0.18, 4.23), Vector3(XR, -0.14 + i * 0.18, 4.29), Vector3(XR, -0.22 + i * 0.18, 4.29)], A.AMB, X)
	# bumper: lamps, stripes, number plate
	L.bx(p, T, XR - 0.10, XR + 0.06, -1.86, 1.86, 1.16, 1.47, A.g(A.GRD))
	A.hazard(p, T, Vector3(XR - 0.10, -1.15, 1.20), Vector3(XR - 0.10, 1.15, 1.20), Vector3(0, 0, 0.14), X, 0.17)
	for s: float in [-1.0, 1.0]:
		A.q(p, T, [Vector3(XR - 0.10, s * 1.26, 1.22), Vector3(XR - 0.10, s * 1.8, 1.22), Vector3(XR - 0.10, s * 1.8, 1.41), Vector3(XR - 0.10, s * 1.26, 1.41)], A.BLK, X)
		for i in 3:
			A.lamp(p, T, Vector3(XR - 0.11, s * (1.15 + i * 0.18), 1.315), X, 0.058, [Color8(120, 34, 28), A.AMB, Color8(210, 214, 216)][i])
		L.bx(p, T, XR - 0.10, XR - 0.02, minf(s * 0.55, s * 0.63), maxf(s * 0.55, s * 0.63), 0.62, 1.18, A.g(A.CHS))
	L.bx(p, T, XR - 0.12, XR - 0.02, -1.55, 1.55, 0.52, 0.64, A.g(A.GRA))
	A.hazard(p, T, Vector3(XR - 0.12, -1.50, 0.55), Vector3(XR - 0.12, 1.50, 0.55), Vector3(0, 0, 0.07), X, 0.17)

## Rear ramp in two leaves. Shut, its outside is a pair of ordinary container doors with lock bars.
static func _ramp(S, T, o: float, near := 0.0) -> void:
	var R := M.sub(T, Vector3(XR + 0.03, 0, FL + 0.0), PI, lerpf(PI / 2.0, -ramp_ang(), smoothstep(0.0, 0.75, o)))
	var ex := smoothstep(0.45, 1.0, o)
	var W := RY - 0.015
	var n := -ZU
	var p := M.part(S, 1)
	C.shade = 0.72
	L.bx(p, R, 0.0, L1, -W, W, -0.07, 0.0, A.g(A.GRA))
	A.q(p, R, [Vector3(0.0, -W, 0.0), Vector3(L1, -W, 0.0), Vector3(L1, W, 0.0), Vector3(0.0, W, 0.0)], C.BLK, ZU, 0.002)
	L.cylr(p, R, 0.0, -0.04, -W, W, 0.05, C.rp(C.OCHRE), 12, {"edge": false})
	for i in 15:
		L.bx(p, R, 0.10 + i * 0.155, 0.14 + i * 0.155, -W + 0.12, W - 0.12, 0.0, 0.020, C.rp(C.OCHRE), Vector3.ZERO, {"edge": false})
	for s: float in [-1.0, 1.0]:
		L.bx(p, R, 0.04, L1 - 0.02, minf(s * (W - 0.07), s * W), maxf(s * (W - 0.07), s * W), 0.0, 0.06, C.rp(C.BROWN))
		A.q(p, R, [Vector3(0.05, s * (W - 0.10), 0.0), Vector3(L1, s * (W - 0.10), 0.0), Vector3(L1, s * (W - 0.13), 0.0), Vector3(0.05, s * (W - 0.13), 0.0)], Color8(190, 197, 204), ZU, 0.004)
	if ex > 0.02:      # second leaf slides out of the first
		var q := M.part(S, 1)
		var x0 := L1 - 0.02
		var x1 := L1 + L2 * ex
		L.bx(q, R, x0, x1, -W + 0.10, W - 0.10, -0.055, -0.012, C.rp(C.TAN))
		var i := 0
		while x0 + 0.10 + i * 0.155 < x1 - 0.08:
			L.bx(q, R, x0 + 0.10 + i * 0.155, x0 + 0.14 + i * 0.155, -W + 0.20, W - 0.20, -0.012, 0.008, C.rp(C.PODD), Vector3.ZERO, {"edge": false})
			i += 1
		L.beam(q, R, Vector3(x1 - 0.02, -W + 0.10, -0.035), Vector3(x1 - 0.02, W - 0.10, -0.035), 0.08, 0.03, C.rp(C.OCHRE))
		for s: float in [-1.0, 1.0]:
			A.q(q, R, [Vector3(x0, s * (W - 0.16), -0.012), Vector3(x1, s * (W - 0.16), -0.012), Vector3(x1, s * (W - 0.19), -0.012), Vector3(x0, s * (W - 0.19), -0.012)], Color8(190, 197, 204), ZU, 0.004)
	# outside: two doors, ribs, four lock bars, hinges, placards
	var d := M.part(S, 2)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			L.bx(d, R, 0.16 + i * 0.37, 0.35 + i * 0.37, minf(s * 0.05, s * (W - 0.06)), maxf(s * 0.05, s * (W - 0.06)), -0.105, -0.07, A.g(A.GRL.darkened(0.08)), Vector3.ZERO, {"edge": false})
		for y: float in [0.38, 1.14]:
			L.rod(d, R, Vector3(0.04, s * y, -0.135), Vector3(L1 - 0.04, s * y, -0.135), 0.024, A.g(A.STL), 8)
			for x: float in [0.12, 0.78, 1.50, L1 - 0.12]:
				L.bx(d, R, x - 0.03, x + 0.03, s * y - 0.055, s * y + 0.055, -0.16, -0.10, A.g(A.RIM))
			L.beam(d, R, Vector3(0.95, s * y, -0.165), Vector3(0.95, s * (y - 0.24), -0.165), 0.045, 0.02, A.g(A.GOLD))
		for x: float in [0.25, 0.85, 1.45, 2.05]:
			L.bx(d, R, x - 0.07, x + 0.07, minf(s * (W - 0.10), s * (W + 0.0)), maxf(s * (W - 0.10), s * W), -0.13, -0.06, A.g(A.RIM))
	M.dline(d, R, Vector3(0.0, 0, -0.072), Vector3(L1, 0, -0.072), A.BLK, n)
	A.q(d, R, [Vector3(0.42, 0.62, -0.106), Vector3(0.70, 0.62, -0.106), Vector3(0.70, 0.98, -0.106), Vector3(0.42, 0.98, -0.106)], Color8(188, 190, 184), n)
	if o > 0.02:      # rams on both sides of the opening
		for s: float in [-1.0, 1.0]:
			if s == near:
				continue
			var e := M.wm(R, Vector3(1.55, -s * (W - 0.02), 0.03))
			var h := M.wm(T, Vector3(XR + 0.12, s * (RY - 0.03), 3.48))
			K.ram(p, M.pose(T.o, 0.0), h, e, 0.040, 1.25)

# ---------------------------------------------------------------- opened-up view
static func _cut_edge(S, T, s: float) -> void:
	var p := M.part(S, 1)
	L.bx(p, T, XR, XF, minf(s * IW, s * 1.9), maxf(s * IW, s * 1.9), FL - 0.01, FL + 0.07, A.g(A.GRL))
	A.q(p, T, [Vector3(XR, s * IW, FL + 0.07), Vector3(XF, s * IW, FL + 0.07), Vector3(XF, s * 1.9, FL + 0.07), Vector3(XR, s * 1.9, FL + 0.07)], Color8(152, 157, 164), ZU, 0.003)
static func _far_rim(S, T, s: float) -> void:
	var p := M.part(S, 1)
	L.bx(p, T, XR, XF, minf(s * (IW + 0.03), s * 1.9), maxf(s * (IW + 0.03), s * 1.9), FL, CE, A.g(A.GRA))
	A.q(p, T, [Vector3(XR, s * IW, CE), Vector3(XF, s * IW, CE), Vector3(XF, s * 1.9, CE), Vector3(XR, s * 1.9, CE)], Color8(152, 157, 164), ZU, 0.003)
	A.q(p, T, [Vector3(XF - 0.12, -1.80, RT - 0.02), Vector3(XF, -1.80, RT - 0.02), Vector3(XF, 1.80, RT - 0.02), Vector3(XF - 0.12, 1.80, RT - 0.02)], Color8(152, 157, 164), ZU, 0.004)

# ---------------------------------------------------------------- inside
static func _bay(S, T, a: Dictionary, near: float) -> void:
	C.shade = 0.80
	var wc := Color8(56, 60, 66)
	var lc: Color = Color8(236, 242, 246) if String(a.get("light", "white")) == "white" else Color8(60, 64, 70)
	var w := M.part(S, 0)
	C._wall(w, T, [Vector3(XR + 0.02, -IW, FL), Vector3(XF - 0.12, -IW, FL), Vector3(XF - 0.12, IW, FL), Vector3(XR + 0.02, IW, FL)], ZU, C.DARK.lightened(0.12))
	C._wall(w, T, [Vector3(XF - 0.13, -IW, FL), Vector3(XF - 0.13, IW, FL), Vector3(XF - 0.13, IW, CE), Vector3(XF - 0.13, -IW, CE)], Vector3(-1, 0, 0), wc)
	var k := M.part(S, 0)      # walkway: ribbed strip with pale edges
	L.bx(k, T, XR + 0.05, GX - 0.50, -0.55, 0.55, FL, FL + 0.010, C.rp(C.DARK.lightened(0.02)))
	for i in 74:
		L.bx(k, T, XR + 0.14 + i * 0.20, XR + 0.18 + i * 0.20, -0.48, 0.48, FL + 0.010, FL + 0.018, C.rp(C.BROWN), Vector3.ZERO, {"edge": false})
	for s: float in [-1.0, 1.0]:
		A.q(k, T, [Vector3(XR + 0.05, s * 0.565, FL + 0.004), Vector3(GX - 0.55, s * 0.565, FL + 0.004), Vector3(GX - 0.55, s * 0.595, FL + 0.004), Vector3(XR + 0.05, s * 0.595, FL + 0.004)], Color8(176, 184, 192), ZU)
	if near == 0.0:
		C._wall(w, T, [Vector3(XR + 0.14, -IW, CE), Vector3(5.4, -IW, CE), Vector3(5.4, IW, CE), Vector3(XR + 0.14, IW, CE)], -ZU, wc)
	for s: float in [-1.0, 1.0]:
		if s == near:
			continue
		var ny := Vector3(0, -s, 0)
		var y := s * IW
		var o := dr(a, s) if near == 0.0 else 0.0
		for x: Array in ([[XR + 0.02, XF - 0.12]] if o < 0.02 else [[XR + 0.02, DX0], [DX1, XF - 0.12]]):
			C._wall(w, T, [Vector3(x[0], y, FL), Vector3(x[1], y, FL), Vector3(x[1], y, 3.0), Vector3(x[0], y, 3.0)], ny, wc)
			C._wall(w, T, [Vector3(x[0], y, 3.0), Vector3(x[1], y, 3.0), Vector3(x[1], y, CE), Vector3(x[0], y, CE)], ny, wc.lightened(0.05))
		var b := M.part(S, 0)
		for i in 13:      # frames between the docks
			var x := DR0 - PITCH * i
			L.bx(b, T, x - 0.025, x + 0.025, minf(y, y - s * 0.05), maxf(y, y - s * 0.05), FL, CE - 0.02, C.rp(C.BROWN))
		L.rod(b, T, Vector3(XR + 0.25, y - s * 0.05, 4.08), Vector3(XF - 0.25, y - s * 0.05, 4.08), 0.030, C.rp(lc), 6)
		L.bx(b, T, XR + 0.80, DR0, minf(y, y - s * 0.09), maxf(y, y - s * 0.09), 3.62, 3.70, C.rp(C.DARK))      # power rail over the docks
		for i in 12:
			_charger(b, T, Vector3(DR0 - PITCH * (i + 0.5), y, FL), s, int((a["charge"] as Array)[i + (0 if s < 0.0 else 12)]) if a.has("charge") else 4)
		if o < 0.02:      # inside of the shut door: steps folded flat
			var q := M.part(S, 0)
			L.bx(q, T, DX0 + 0.02, DX1 - 0.02, minf(y, y - s * 0.04), maxf(y, y - s * 0.04), FL + 0.02, DH, C.rp(C.TAN.lightened(0.05)))
			for i in 6:
				L.bx(q, T, DX0 + 0.12, DX1 - 0.12, minf(y - s * 0.04, y - s * 0.075), maxf(y - s * 0.04, y - s * 0.075), FL + 0.22 + i * 0.36, FL + 0.46 + i * 0.36, C.rp(C.OCHRE))
			for x: float in [DX0 + 0.05, DX1 - 0.05]:
				L.bx(q, T, x - 0.025, x + 0.025, minf(y - s * 0.04, y - s * 0.09), maxf(y - s * 0.04, y - s * 0.09), FL + 0.06, DH - 0.04, C.rp(C.BROWN))
		_tail_stores(S, T, s)
		_charge_shelf(S, T, s)
		_front_stores(S, T, s, a)
		_mag_racks(S, T, s, a.get("taken", []))
		_workshop(S, T, s)
		_screen(S, T, s, Vector3(MX, y, FL + 2.13), 0.74, 0.36, 2, 2)
		if s > 0.0:
			_screen(S, T, s, Vector3(-7.88, y, FL + 1.66), 0.34, 0.20, 2, 1)
		D.recess(S, M.sub(T, Vector3(MX, y - s * 0.002, FL + 1.32), -s * PI / 2.0))
	for i in 24:
		if near != 0.0 and a.get("nodock", false) and (-1.0 if i < 12 else 1.0) == near:
			continue
		var at := dock(i)
		var gr = a.get("clamp", 1.0)
		_rack(S, M.sub(T, at.origin, atan2(at.basis.x.y, at.basis.x.x)), float(gr[i]) if gr is Array else float(gr))
	if not a.get("nopair", false) and not (a.get("nodock", false) and near == -1.0):
		C._dock(S, T, HD, PI, 0.53, 1.98, true, f(a, "clamp2", 1.0))
	if not a.get("nopair", false) and not (a.get("nodock", false) and near == 1.0):
		C._dock(S, T, SD, PI, 0.45, 1.72, false, f(a, "clamp2", 1.0))
	C.shade = 1.0

## Slim charger on the wall over a dock: box, status lamps, two leads to the dock's back plate. o = wall at the floor.
static func _charger(b, T, o: Vector3, s: float, lit := 4) -> void:      # lit = charge lamps on, 0..4
	var y := o.y
	L.bx(b, T, o.x - 0.15, o.x + 0.15, minf(y, y - s * 0.10), maxf(y, y - s * 0.10), FL + 1.98, FL + 2.24, C.rp(C.DARK), Vector3(0.015, 0.015, 0.01))
	for k in 4:
		A.q(b, T, [Vector3(o.x - 0.11 + k * 0.045, y - s * 0.10, FL + 2.15), Vector3(o.x - 0.08 + k * 0.045, y - s * 0.10, FL + 2.15), Vector3(o.x - 0.08 + k * 0.045, y - s * 0.10, FL + 2.18), Vector3(o.x - 0.11 + k * 0.045, y - s * 0.10, FL + 2.18)], Color8(150, 196, 206) if k < lit else Color8(38, 44, 50), Vector3(0, -s, 0))
	for e: float in [-0.10, 0.10]:
		C.hose(b, T, [Vector3(o.x + e, y - s * 0.05, FL + 1.98), Vector3(o.x + e * 1.3, y - s * 0.06, FL + 1.80), Vector3(o.x + e * 0.5, y - s * 0.05, FL + 1.64)], 0.015, C.BLK, 4)
		L.rod(b, T, Vector3(o.x + e, y - s * 0.04, FL + 2.24), Vector3(o.x + e, y - s * 0.04, 3.64), 0.014, C.rp(C.BLK), 5)

## Dock back plate, pads and shoes as on the dropship rack. Its shoulder clamps swing UP when open, so neighbouring docks never meet.
static func _rack(S: Array, F: Dictionary, grip := 1.0) -> void:
	var back := 0.27
	var h := 1.42
	var pt := M.part(S, 1)
	B.bx(pt, F, -back, -back + 0.07, -0.13, 0.13, 0.05, h + 0.30, B.PH, 0.02)
	B.bx(pt, F, -back + 0.05, -back + 0.13, -0.085, 0.085, 0.92, 1.06, B.FR, 0.02)
	B.bx(pt, F, -back + 0.05, -back + 0.11, -0.10, 0.10, h - 0.10, h + 0.06, B.FR, 0.02)
	for s: float in [-1.0, 1.0]:
		var a := lerpf(1.50, 0.0, grip)
		var p := Vector3(-back + 0.05, s * 0.15, h + 0.02)
		var e := p + Vector3(0.0, s * 0.20, 0.05)
		var d := Vector3(cos(a), s * 0.10, sin(a)).normalized()
		B.rod(pt, F, p - Vector3(0, s * 0.05, 0), e, 0.028, B.ST, 8)
		B.rod(pt, F, e, e + d * 0.30, 0.030, B.PH, 6)
		B.rod(pt, F, e + d * 0.30, e + d * 0.30 + Vector3(sin(a) * 0.05, -s * 0.10, -0.05 * cos(a)), 0.026, B.FR, 6)
		B.bx(pt, F, -0.15, 0.20, s * 0.14 - 0.075, s * 0.14 + 0.075, 0.0, 0.025, B.ST, 0.01)
	K.strip(pt, F, Vector3(-back + 0.072, -0.07, h + 0.24), Vector3(-back + 0.072, 0.07, h + 0.24), 0.022, Vector3(1, 0, 0), 0.0)

## By the ramp: the heavy's big gun in its two halves, muzzles up, one on each wall.
const GB := Vector3(-7.72, -1.58, FL + 0.10)      # rear half, left wall
const GF := Vector3(-7.57, 1.62, FL + 0.10)       # barrel half, right wall
static func _tail_stores(S, T, s: float) -> void:
	var p := M.part(S, 1)
	var y := s * IW
	var o := GB if s < 0.0 else GF
	var w := 0.24 if s < 0.0 else 0.12
	L.bx(p, T, o.x - w, o.x + w, minf(y, y - s * 0.34), maxf(y, y - s * 0.34), FL + 0.02, FL + 0.09, C.rp(C.DARK), Vector3(0.01, 0.01, 0.01))
	for z: float in [0.62, 1.34]:      # wall brackets
		L.bx(p, T, o.x - w * 0.8, o.x + w * 0.8, minf(y, y - s * 0.05), maxf(y, y - s * 0.05), FL + z, FL + z + 0.07, C.rp(C.OCHRE))

## Under the left mechanic: two shelves of breaching charges.
static func _charge_shelf(S, T, s: float) -> void:
	if s > 0.0:
		return
	var p := M.part(S, 1)
	var y := s * IW
	for z: float in [FL + 0.10, FL + 0.44]:
		L.bx(p, T, MX - 0.40, MX + 0.40, y, y + 0.17, z, z + 0.03, C.rp(C.OCHRE))
		L.rod(p, T, Vector3(MX - 0.40, y + 0.17, z + 0.10), Vector3(MX + 0.40, y + 0.17, z + 0.10), 0.010, C.rp(C.STEEL), 6)

## At the front: ammunition for the roof gun on the left, power and computer cabinet on the right.
## Battery module: dark case in a slot, seen from the side n (0, +-1, 0), with a handle, charge bars and a power plug.
static func _module(p, T, x0: float, x1: float, yf: float, dep: float, z0: float, z1: float, s: float, full := 4) -> void:
	var n := Vector3(0, s, 0)
	var yb := yf - s * dep
	L.bx(p, T, x0, x1, minf(yf, yb), maxf(yf, yb), z0, z1, C.rp(C.DARK.lightened(0.10)), Vector3(0.012, 0.008, 0.012))
	var y := yf + s * 0.003
	var h := z1 - z0
	A.q(p, T, [Vector3(x0 + 0.03, y, z0 + 0.03), Vector3(x1 - 0.03, y, z0 + 0.03), Vector3(x1 - 0.03, y, z1 - 0.03), Vector3(x0 + 0.03, y, z1 - 0.03)], C.BLK, n)
	var m := lerpf(x0, x1, 0.5)
	L.rod(p, T, Vector3(m - 0.12, yf + s * 0.028, z0 + h * 0.5), Vector3(m + 0.12, yf + s * 0.028, z0 + h * 0.5), 0.010, C.rp(C.STEEL), 6)
	for e: float in [-0.12, 0.12]:
		L.rod(p, T, Vector3(m + e, yf, z0 + h * 0.5), Vector3(m + e, yf + s * 0.028, z0 + h * 0.5), 0.010, C.rp(C.STEEL), 6)
	for k in 4:
		var x := x0 + 0.06 + k * 0.032
		A.q(p, T, [Vector3(x, y, z0 + h * 0.35), Vector3(x + 0.022, y, z0 + h * 0.35), Vector3(x + 0.022, y, z0 + h * 0.65), Vector3(x, y, z0 + h * 0.65)], Color8(150, 196, 206) if k < full else Color8(70, 76, 84), n, 0.014)
	C.disc(p, T, Vector3(x1 - 0.09, y + s * 0.012, z0 + h * 0.5), n, minf(0.040, h * 0.28), C.STEEL, 12)
	C.disc(p, T, Vector3(x1 - 0.09, y + s * 0.016, z0 + h * 0.5), n, minf(0.024, h * 0.17), A.GOLD, 10)

## Front stores. Left: armoured ammunition locker with a roller shutter. Right: battery bank that keeps the docks charging without the truck.
static func _front_stores(S, T, s: float, a := {}) -> void:
	var p := M.part(S, 1)
	var y := s * IW
	if s < 0.0:
		var arm := C.rp(C.CREAM)
		for x: float in [7.06, 8.055]:
			L.bx(p, T, x, x + 0.045, y, y + 0.38, FL + 0.02, FL + 2.06, arm, Vector3(0.0, 0.01, 0.0))
		L.bx(p, T, 7.06, 8.10, y, y + 0.38, FL + 0.02, FL + 0.14, arm)
		L.bx(p, T, 7.06, 8.10, y, y + 0.40, FL + 2.02, FL + 2.20, arm, Vector3(0.0, 0.05, 0.03))      # drum of the shutter
		var o := f(a, "shutter")
		if o > 0.02:
			A.q(p, T, [Vector3(7.105, y + 0.02, FL + 0.14), Vector3(8.055, y + 0.02, FL + 0.14), Vector3(8.055, y + 0.02, FL + 2.02), Vector3(7.105, y + 0.02, FL + 2.02)], C.BLK, Vector3(0, 1, 0))
			for i in 4:
				var z := FL + 0.30 + i * 0.46
				L.bx(p, T, 7.10, 8.06, y, y + 0.36, z - 0.03, z, C.rp(C.OCHRE))
				if i == 1:      # this shelf holds the 60 mm magazines of the heavy
					continue
				for k in 3:
					var x := 7.14 + k * 0.31
					L.bx(p, T, x, x + 0.27, y + 0.03, y + 0.33, z, z + 0.27, C.rp(Color8(74, 80, 74)), Vector3(0.0, 0.0, 0.01))
					A.q(p, T, [Vector3(x + 0.04, y + 0.33, z + 0.10), Vector3(x + 0.23, y + 0.33, z + 0.10), Vector3(x + 0.23, y + 0.33, z + 0.15), Vector3(x + 0.04, y + 0.33, z + 0.15)], A.GOLD.darkened(0.15), Vector3(0, 1, 0))
		var zs := lerpf(FL + 0.14, FL + 1.96, o)
		var n := int(ceil((FL + 2.02 - zs) / 0.094))
		for i in n:      # slats
			var z := FL + 2.02 - (i + 1) * 0.094
			L.bx(p, T, 7.105, 8.055, y + 0.345, y + 0.370, maxf(z, zs) + 0.006, z + 0.094, C.rp(C.OCHRE), Vector3(0, 0.008, 0.008), {"edge": false})
		if o < 0.5:
			L.bx(p, T, 7.45, 7.71, y + 0.365, y + 0.395, FL + 0.20, FL + 0.24, C.rp(C.STEEL))
	else:
		L.bx(p, T, 7.10, 8.08, y - 0.31, y, FL + 0.02, FL + 2.0, C.rp(C.CREAM), Vector3(0.0, 0.02, 0.02))
		for i in 6:
			var z := FL + 0.17 + i * 0.295
			_module(p, T, 7.16, 8.02, y - 0.335, 0.05, z, z + 0.255, -s, 4 if i < 5 else 3)
		# cable over the side door to the rail that feeds the docks
		var c := y - 0.040
		L.rod(p, T, Vector3(7.30, c, FL + 2.0), Vector3(7.30, c, 4.15), 0.020, C.rp(C.BLK), 6)
		L.rod(p, T, Vector3(7.30, c, 4.15), Vector3(3.33, c, 4.15), 0.020, C.rp(C.BLK), 6)
		L.rod(p, T, Vector3(3.33, c, 4.15), Vector3(3.33, c, 3.68), 0.020, C.rp(C.BLK), 6)
	# fire bottles beside the lift, a pipe along the ceiling and a nozzle over every dock
	for k in 2:
		var b := Vector3(8.02, s * (0.92 + k * 0.24), FL + 0.06)
		L.cylz(p, T, b.x, b.y, b.z, b.z + 1.05, 0.085, C.rp(C.TAN.lightened(0.10)), 18, {"edge": false})
		var rs := [[0.085, 1.05], [0.076, 1.085], [0.055, 1.105], [0.0, 1.115]]
		for i in 3:      # rounded top
			K.ring(p, T, b, ZU, rs[i][0], rs[i][1], rs[i + 1][0], rs[i + 1][1], C.rp(C.TAN.lightened(0.10)), false, 18)
		L.cylz(p, T, b.x, b.y, b.z + 0.86, b.z + 0.90, 0.0865, C.rp(Color8(150, 34, 30)), 18, {"edge": false})
		L.rod(p, T, Vector3(b.x, b.y, b.z + 1.10), Vector3(b.x, b.y, b.z + 1.20), 0.026, C.rp(C.STEEL), 10)
		L.rod(p, T, Vector3(b.x, b.y, b.z + 1.17), Vector3(b.x, b.y, 4.165), 0.013, C.rp(C.STEEL), 6)
		for z: float in [0.30, 0.78]:
			L.bx(p, T, b.x + 0.02, XF - 0.13, b.y - 0.10, b.y + 0.10, FL + z, FL + z + 0.04, C.rp(C.OCHRE))
	var yp := y - s * 0.17
	L.rod(p, T, Vector3(8.02, s * 0.92, 4.165), Vector3(8.02, yp, 4.165), 0.013, C.rp(C.STEEL), 6)
	L.rod(p, T, Vector3(8.02, yp, 4.165), Vector3(XR + 0.60, yp, 4.165), 0.013, C.rp(C.STEEL), 6)
	for i in 14:
		var x := 2.95 - PITCH * i if i < 12 else (3.85 if i == 12 else 6.30)
		L.cylz(p, T, x, yp, 4.105, 4.160, 0.026, C.rp(C.STEEL.lightened(0.1)), 10, {"edge": false})

## Six full rifle magazines beside every dock: two rows of three in a wall clip.
static func _mag_racks(S, T, s: float, taken := []) -> void:      # taken = clips (1-12, +12 on the right) with two magazines gone
	var p := M.part(S, 1)
	var y := s * IW
	for i in range(1, 13):
		var x := DR0 - PITCH * i + (0.09 if i == 12 else 0.0)
		L.bx(p, T, x - 0.145, x + 0.145, minf(y, y - s * 0.055), maxf(y, y - s * 0.055), FL + 0.78, FL + 1.24, C.rp(C.DARK), Vector3(0.012, 0, 0.012))
		for r in 2:
			var z := FL + 1.20 - r * 0.215
			for k in 3:
				if r == 0 and k < 2 and taken.has(i + (0 if s < 0.0 else 12)):
					continue
				B.magazine(p, M.sub(T, Vector3(x + 0.004 + (k - 1) * 0.090, y - s * 0.085, z)), Vector3.ZERO, 0.0273)
			L.bx(p, T, x - 0.140, x + 0.140, minf(y - s * 0.05, y - s * 0.122), maxf(y - s * 0.05, y - s * 0.122), z - 0.182, z - 0.170, C.rp(C.OCHRE))
			L.rod(p, T, Vector3(x - 0.140, y - s * 0.120, z - 0.075), Vector3(x + 0.140, y - s * 0.120, z - 0.075), 0.005, C.rp(C.STEEL), 5)

## Under the right mechanic: spare parts and tools for both of them. The scene lays a real spare robot arm on the lower shelf.
static func _workshop(S, T, s: float) -> void:
	if s < 0.0:
		return
	var p := M.part(S, 1)
	var y := s * IW
	var n := Vector3(0, -s, 0)
	L.bx(p, T, MX - 0.44, MX + 0.44, y - 0.03, y, FL + 0.05, FL + 0.78, C.rp(C.DARK), Vector3(0.01, 0, 0.01))
	for x: float in [MX - 0.44, MX + 0.42]:
		L.bx(p, T, x, x + 0.02, y - 0.20, y - 0.03, FL + 0.05, FL + 0.50, C.rp(C.OCHRE))
	for z: float in [0.07, 0.29]:
		L.bx(p, T, MX - 0.44, MX + 0.44, y - 0.20, y, FL + z, FL + z + 0.02, C.rp(C.OCHRE))
	for k in 2:      # spare fans
		var c := Vector3(MX - 0.27 + k * 0.33, y - 0.045, FL + 0.62)
		K.ring(p, T, c, n, 0.112, 0.0, 0.112, 0.055, C.rp(C.CREAM), false, 22)
		K.ring(p, T, c, n, 0.098, 0.055, 0.112, 0.055, C.rp(C.PODD), false, 22)
		C.disc(p, T, c + n * 0.012, n, 0.098, C.BLK, 20)
		for i in 5:
			var t := TAU * i / 5.0 + 0.3
			M.dpoly(p, T, [c + n * 0.03 + Vector3(cos(t), 0, sin(t)) * 0.02, c + n * 0.03 + Vector3(cos(t + 0.10), 0, sin(t + 0.10)) * 0.092, c + n * 0.03 + Vector3(cos(t + 0.55), 0, sin(t + 0.55)) * 0.090], Color8(104, 110, 120), n)
		C.disc(p, T, c + n * 0.034, n, 0.022, C.STEEL, 10)
	for k in 4:      # tool heads on pegs: welder, gripper, driver, cutter
		var x := MX + 0.215 + k * 0.058
		L.rod(p, T, Vector3(x, y - 0.055, FL + 0.74), Vector3(x, y - 0.055, FL + 0.66), 0.018, C.rp(C.PODD), 8)
		L.rod(p, T, Vector3(x, y - 0.055, FL + 0.66), Vector3(x, y - 0.055, FL + 0.55 + 0.01 * (k % 2)), [0.007, 0.012, 0.009, 0.006][k], C.rp([Color8(170, 104, 52), C.STEEL, C.STEEL.lightened(0.15), C.STEEL][k]), 8)
		if k == 1:
			for e: float in [-0.014, 0.014]:
				L.rod(p, T, Vector3(x + e * 0.5, y - 0.055, FL + 0.56), Vector3(x + e, y - 0.055, FL + 0.52), 0.006, C.rp(C.STEEL), 6)
		elif k == 3:
			C.disc(p, T, Vector3(x, y - 0.070, FL + 0.55), n, 0.026, C.STEEL.lightened(0.1), 14)
	for k in 5:      # joint motors in a tray
		C.disc(p, T, Vector3(MX - 0.34 + k * 0.17, y - 0.199, FL + 0.375), n, 0.050, C.PODD, 16)
		L.rod(p, T, Vector3(MX - 0.34 + k * 0.17, y - 0.195, FL + 0.375), Vector3(MX - 0.34 + k * 0.17, y - 0.06, FL + 0.375), 0.055, C.rp(C.TAN.lightened(0.12)), 14)
		C.disc(p, T, Vector3(MX - 0.34 + k * 0.17, y - 0.202, FL + 0.375), n, 0.020, C.BLK, 10)

## Wall screen with the four outside cameras: ahead, behind, left, right.
static func _screen(S, T, s: float, c: Vector3, w: float, h: float, cols: int, rows: int) -> void:
	var p := M.part(S, 1)
	var y := c.y
	var n := Vector3(0, -s, 0)
	L.bx(p, T, c.x - w * 0.5 - 0.03, c.x + w * 0.5 + 0.03, minf(y, y - s * 0.045), maxf(y, y - s * 0.045), c.z - h * 0.5 - 0.03, c.z + h * 0.5 + 0.03, C.rp(C.DARK), Vector3(0.012, 0.0, 0.012))
	var yy := y - s * 0.047
	var qd := func(x0: float, x1: float, z0: float, z1: float, col: Color, e: float) -> void:
		A.q(p, T, [Vector3(x0, yy, z0), Vector3(x1, yy, z0), Vector3(x1, yy, z1), Vector3(x0, yy, z1)], col, n, e)
	for i in cols * rows:
		var tw := w / cols
		var th := h / rows
		var x0 := c.x - w * 0.5 + (i % cols) * tw + 0.008
		var z0 := c.z - h * 0.5 + (i / cols) * th + 0.008
		var x1 := x0 + tw - 0.016
		var z1 := z0 + th - 0.016
		var hz := z0 + (z1 - z0) * (0.42 + 0.05 * (i % 2))
		qd.call(x0, x1, z0, z1, Color8(96, 128, 138), 0.002)
		qd.call(x0, x1, z0, hz, Color8(44, 62, 68), 0.004)
		for k in 5:      # skyline
			var bx := lerpf(x0, x1 - 0.05, fposmod(0.13 + k * 0.23 + i * 0.31, 1.0))
			qd.call(bx, bx + 0.022 + 0.010 * (k % 3), hz, hz + (z1 - hz) * (0.25 + 0.16 * ((k + i) % 4)), Color8(60, 82, 90), 0.006)
		var m := (x0 + x1) * 0.5
		A.q(p, T, [Vector3(m - 0.055, yy, z0), Vector3(m + 0.055, yy, z0), Vector3(m + 0.010, yy, hz), Vector3(m - 0.010, yy, hz)], Color8(74, 98, 106), n, 0.007)      # road
		qd.call(x0 + 0.010, x0 + 0.028, z1 - 0.026, z1 - 0.012, Color8(214, 232, 236), 0.009)

## Camera lens behind the hole of a corner casting. From a few steps away it is just the usual black hole.
static func _lens(p, T, c: Vector3, n: Vector3) -> void:
	C.disc(p, T, c, n, 0.045, A.BLK, 16, 0.030)
	K.ring(p, T, c, n, 0.030, 0.002, 0.038, 0.002, C.rp(Color8(48, 50, 54)), false, 18)
	C.disc(p, T, c + n * 0.003, n, 0.030, Color8(22, 34, 52), 16)
	C.disc(p, T, c + n * 0.005, n, 0.016, Color8(40, 66, 98), 14)
	C.disc(p, T, c + n * 0.007 + Vector3(0, 0, 0.010), n, 0.006, Color8(190, 210, 224), 8)

## Gun station: two columns on the front wall carry the gun ring; the gunner's platform rises between them.
static func _lift(S, T, a: Dictionary, near: float) -> void:
	C.shade = 0.80
	var u := f(a, "gun")
	var p := M.part(S, 1)
	for y: float in [-0.70, 0.70]:
		L.bx(p, T, XF - 0.26, XF - 0.13, y - 0.06, y + 0.06, FL, CE, C.rp(C.OCHRE), Vector3(0, 0, 0))
		L.rod(p, T, Vector3(XF - 0.28, y, FL + 0.1), Vector3(XF - 0.28, y, CE - 0.05), 0.022, C.rp(C.STEEL), 8)
	G.station(S, T, a, u)
