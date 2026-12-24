extends RefCounted
## Blackline dropship, second design: the approved Anvil Dropship (g13_anvil_dropship_model.gd) rebuilt 1.4 times bigger as a Machine ship for 24 robots:
## 12 standing in the main bay, 12 in six small drop pods (two rows of three) held in claws under the belly. x forward, y RIGHT, z up; ground at z = 0 with the gear down.
## D.build(S, T, {door, ramp, gear, pod, missiles, aa, aa_yaw, gun, tilt, plume, lit, grip, cut, fine, X}): every value optional, see DEF.
##   door 0..1 rear door from shut to level (the platform robots leave from in the air)    ramp 0..1 from level down to the ground, second leaf out
##   gear 1 = down .. 0 = folded away behind its doors      pod [6 values: left row front to rear, right row front to rear]: 0 locked in, 0..0.12 clamps open, 0.12..1 driven DROP metres down; 2 = gone, tube empty
##   missiles 0..1 belly launchers swing out and open       aa 0..1 roof launcher up, aa_yaw its heading    gun = both rear turrets turned off the aft line (rad)
##   tilt 0..1 thrusters lean for forward flight            plume 0 = thrusters cold .. 1    grip 1 = racks closed on the robots
##   cut 1 = roof and near wall lifted off (picture only)     fine 0 = no rivets or scratches, for pictures at the size of the game
##   D.rack(i)            Transform3D for "root" of robot i, 0-5 left side front to rear, 6-11 right side; pose K.rack_pose()
##   D.door_point(u, y, door, ramp)   a point on the door, u 0 hinge .. 1 end of the first leaf .. 2 toe of the second leaf
##   D.exit_point()       standing point at the end of the level door, looking aft: where the jetpack leavers step off
##   D.pod_slot(i, drop)  Transform3D of pod i: its own frame stands upright, origin at the tip of the nose, x forward, PODL tall, PODR in radius. Change those two constants and the collars, claws and spacing follow
##   D.FLOOR  D.HB (underside of the hull)  D.LEN  D.WID  D.HGT
## Multiply points by the same X the ship was built with. To swap the drop pod: change draw_pod() only.
## The outside is written in the Anvil's own units (its metres), so numbers can be compared line by line; _grow() makes them 1.4 times bigger.
const K = preload("veh_kit.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")

const DEF := {"door": 0.0, "ramp": 0.0, "gear": 1.0, "pod": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "missiles": 0.0, "aa": 0.0, "aa_yaw": 0.0, "gun": 0.0, "tilt": 0.0, "plume": 0.0, "lit": 1.0, "grip": 1.0, "cut": 0.0, "fine": 1.0, "X": Transform3D.IDENTITY}
const U := 1.4                       # Anvil metre -> this ship
const HB := 3.40                     # underside of the hull above the ground, gear down
const LEN := 30.0                     # nose gun to tail fin
const WID := 17.6
const HGT := 9.1                      # on its legs
const FLOOR := HB + 0.40             # cabin floor
const PODL := 2.15                   # drop pod: length nose to top
const PODR := 0.65                   # drop pod: radius. These two constants size and place the whole cradle
const PITCH := 2.0 * PODR + 0.55     # spacing along a row
const ROWX := -4.92 + PODR + 0.22    # rearmost pod, just ahead of the rear gear house
const ROWY := 2.50                   # half under the hull, half outside it: every pod shows, and the drums stay out of the cabin
const TUBE := [Vector2(ROWX + 2.0 * PITCH, -ROWY), Vector2(ROWX + PITCH, -ROWY), Vector2(ROWX, -ROWY), Vector2(ROWX + 2.0 * PITCH, ROWY), Vector2(ROWX + PITCH, ROWY), Vector2(ROWX, ROWY)]    # x and y in metres: 0-2 left row front to rear, 3-5 right row front to rear
const NOSE := HB - PODL - 0.10              # pod nose tips when locked in
const DROP := 6.0
const UP := Vector3(0, 0, 1)
# forward body, front to rear as on the Anvil: x, half width, centre height, half height (eight-sided)
const SEC := [[2.9, 1.75, 0.78, 1.42], [3.4, 2.00, 0.68, 1.68], [6.5, 2.06, 0.58, 1.74], [7.9, 1.74, 0.38, 1.42], [9.0, 1.12, 0.16, 0.92], [9.75, 0.46, 0.02, 0.40]]
const ENG := [[5.5, 1.0], [5.5, -1.0], [-5.5, 1.0], [-5.5, -1.0]]      # a little further out fore and aft than the Anvil's: opens the belly window
const ER := 4.15
const Z1 := 1.72                     # spine: top of the side wall
const Z2 := 1.92                     # spine: roof
const W0 := 1.50
const W1 := 1.30
const W2 := 1.08
const X0 := -6.40                    # door hinge line
const X1 := -7.45                    # upper lip of the rear opening
const LEAF := 2.02                   # first leaf, Anvil units
const HOLE := Color8(6, 6, 8)
const EMB := Color8(74, 78, 87)
static var fine := true              # fine 0 leaves out rivets and scratches: they turn to speckle at the size of the game
static var RF := B.ramp([[15, 16, 18], [26, 27, 31], [38, 40, 45], [53, 56, 62], [73, 77, 85], [146, 152, 162]])   # upper skin, one step lighter than the sides
static var PX := B.ramp([[16, 17, 19], [29, 30, 34], [44, 46, 52], [62, 66, 73], [85, 90, 99], [156, 163, 174]])      # plates that stand proud
static var PY := B.ramp([[13, 13, 15], [22, 23, 26], [33, 35, 39], [47, 49, 55], [66, 69, 76], [134, 140, 150]])      # dark plates
static var PODK := B.ramp([[17, 17, 20], [31, 32, 37], [47, 49, 55], [68, 71, 79], [94, 98, 107], [168, 174, 184]])

# ---------------------------------------------------------------- places other files need
static func rack(i: int) -> Transform3D:
	var s := -1.0 if i < 6 else 1.0
	return K.at(Vector3(-3.55 - 0.90 * (i % 6), s * 1.36, FLOOR), -s * PI / 2.0)

static func door_ang(door: float, ramp: float) -> float:      # angle of the first leaf above straight aft
	return lerpf(lerpf(atan2(Z1, X0 - X1), -0.03, K.R.ss(0.0, 1.0, door)), -asin((HB - 0.03) / 7.73), K.R.ss(0.0, 1.0, ramp))

static func door_point(u: float, y := 0.0, door := 1.0, ramp := 1.0) -> Vector3:
	var a := door_ang(door, ramp)
	var l := LEAF * U * minf(u, 1.0) + 4.90 * maxf(0.0, u - 1.0)
	return Vector3(X0 * U - cos(a) * l, y, HB + 0.03 + sin(a) * l)

static func exit_point() -> Transform3D:
	return K.at(door_point(0.86, 0.0, 1.0, 0.0), PI)

static func pod_slot(i: int, drop := 0.0) -> Transform3D:
	var d := clampf((drop - 0.12) / 0.88, 0.0, 1.0)
	return K.at(Vector3(TUBE[i].x, TUBE[i].y, NOSE - DROP * d * d))

# ---------------------------------------------------------------- build
static func build(S: Array, T: Dictionary, p0 := {}) -> void:
	var p: Dictionary = p0.merged(DEF)
	var n0 := S.size()
	B.rng.seed = 91
	B.lit = float(p.lit)
	fine = float(p.fine) > 0.0
	fore(S, T)
	head(S, T)
	for s: float in [-1.0, 1.0]:
		if float(p.cut) == 0.0 or s < 0.0:      # cut 1 = roof and near wall lifted off, for the cutaway picture only
			side(S, T, s)
		launcher(S, T, s, float(p.missiles))
		fin(S, T, s)
	if float(p.cut) == 0.0:
		roof(S, T)
		roof_bay(S, T, float(p.aa), float(p.aa_yaw))
	boom(S, T)
	door(S, T, float(p.door), float(p.ramp))
	for e: Array in ENG:
		thruster(S, T, e[0], e[1], float(p.tilt), float(p.plume))
	for s: float in [-1.0, 1.0]:
		turret(S, T, s, float(p.gun))
		wing_pod(S, T, s)
	for i in 4:
		leg(S, T, i, clampf(float(p.gear), 0.0, 1.0))
	_grow(S, n0)
	cabin(S, T, float(p.grip))
	if float(p.cut) > 0.0:
		machinery(S, T)
	for i in 6:
		var dr: float = p.pod[i] if i < (p.pod as Array).size() else 0.0
		tube(S, T, i, dr)
		if dr <= 1.0:
			draw_pod(S, T, i, dr)
	K.move(S, n0, p.X)

static func _grow(S: Array, from: int) -> void:
	var o := Vector3(0, 0, HB)
	for i in range(from, S.size()):
		var pt: Dictionary = S[i]
		pt.sum = (pt.sum as Vector3) * U + o * float(pt.n)
		var X := Transform3D(Basis().scaled(Vector3.ONE * U), o)
		for f in pt.f:
			f.w = X * (f.w as PackedVector3Array)
			f.c = X * (f.c as Vector3)
		for d in pt.dec:
			for k in ["a", "b"]:
				if d.has(k):
					d[k] = X * (d[k] as Vector3)
			if d.has("r"):
				d.r = float(d.r) * U
			if d.has("w"):
				d.w = X * (d.w as PackedVector3Array)

# ---------------------------------------------------------------- small parts
## Panel line with real width and a lit lower lip.
static func sm(pt, F, a: Vector3, b: Vector3, n: Vector3, w := 0.030, col := B.SEAM) -> void:
	n = n.normalized()
	var v := (b - a).cross(n).normalized() * w * 0.5
	M.dpoly(pt, F, [a - v + n * 0.005, b - v + n * 0.005, b + v + n * 0.005, a + v + n * 0.005], col, n)
	if v.z > 0.0:
		v = -v
	M.dline(pt, F, a + v * 1.3 + n * 0.006, b + v * 1.3 + n * 0.006, EMB, n)

static func path(pt, F, p: Array, n: Vector3, closed := false, w := 0.030) -> void:
	for i in (p.size() if closed else p.size() - 1):
		sm(pt, F, p[i], p[(i + 1) % p.size()], n, w)

static func rv(pt, F, a: Vector3, b: Vector3, n: Vector3, k: int, r := 0.017) -> void:      # row of rivets
	if not fine:
		return
	n = n.normalized()
	var u := (b - a).normalized() * r
	var v := u.cross(n)
	for i in k:
		var c := a.lerp(b, (i + 0.5) / k) + n * 0.007
		M.dpoly(pt, F, [c - u - v, c + u - v, c + u + v, c - u + v], B.CHIP.darkened(0.30), n)

static func nrm(q: Array, out: Vector3) -> Vector3:
	var n: Vector3 = (q[2] - q[0]).cross(q[3] - q[1]).normalized()
	return n if n.dot(out) > 0.0 else -n

static func pn(pt, F, q: Array, n: Vector3, rp: Array, th := 0.035, bev := 0.03, riv := true, den := 0.22) -> Array:      # armour plate
	n = n.normalized()
	var t := B.plate(pt, F, q, n, th, bev, rp)
	if fine:
		K.wear(pt, F, t, n, den)
	if riv and fine:
		var c := Vector3.ZERO
		for v in t:
			c += v
		c /= float(t.size())
		for v in t:
			var d: Vector3 = v + (c - v).normalized() * minf(0.075, (c - v).length() * 0.3)
			var u: Vector3 = (c - v).normalized() * 0.018
			var w: Vector3 = u.cross(n)
			M.dpoly(pt, F, [d - u + n * 0.004, d - w + n * 0.004, d + u + n * 0.004, d + w + n * 0.004], B.CHIP.darkened(0.25), n)
	return t

static func inset(q: Array, u0: float, u1: float, v0: float, v1: float) -> Array:      # part of a quad: u along 0-1, v along 0-3
	var f := func(u: float, v: float) -> Vector3: return (q[0] as Vector3).lerp(q[1], u).lerp((q[3] as Vector3).lerp(q[2], u), v)
	return [f.call(u0, v0), f.call(u1, v0), f.call(u1, v1), f.call(u0, v1)]

static func louvre(pt, F, q: Array, n: Vector3, k: int, raised := true) -> void:      # framed grille, slats along 0-1
	n = n.normalized()
	if raised:
		B.plate(pt, F, q, n, 0.03, 0.035, PX)
		n = n
	var h := n * (0.032 if raised else 0.004)
	var i0 := inset(q, 0.08, 0.92, 0.10, 0.90)
	M.dpoly(pt, F, i0.map(func(v): return v + h), HOLE, n)
	for i in k:
		var a := inset(i0, 0.0, 1.0, (i + 0.30) / k, (i + 0.72) / k)
		M.dpoly(pt, F, a.map(func(v): return v + h * 1.25), Color8(62, 65, 73) if i % 2 == 0 else Color8(52, 55, 62), n)

static func cyl(pt, F, c: Vector3, ax: Vector3, r0: float, h0: float, r1: float, h1: float, rp: Array, n := 16, o := {}) -> void:      # c + ax*h0 (r0) to c + ax*h1 (r1)
	M.cyl(pt, F, c + ax * (h0 + h1) * 0.5, ax, r0, absf(h1 - h0) * 0.5, n, rp, o, PI / n, r1)

# ---------------------------------------------------------------- forward body (Anvil cabin pod and nose)
static func oct(x: float, deg: float, s := 1.0) -> Vector3:
	var i := 0
	while i < SEC.size() - 2 and x > float(SEC[i + 1][0]):
		i += 1
	var w := (x - float(SEC[i][0])) / (float(SEC[i + 1][0]) - float(SEC[i][0]))
	var a := deg_to_rad(deg)
	return Vector3(x, s * cos(a) * lerpf(SEC[i][1], SEC[i + 1][1], w), lerpf(SEC[i][2], SEC[i + 1][2], w) + sin(a) * lerpf(SEC[i][3], SEC[i + 1][3], w))

## Quad on facet j (0 side, 1 upper slope, 2 roof, -1 lower slope, -2 floor) between x0 and x1, v0..v1 across the facet upward.
static func fq(x0: float, x1: float, j: int, v0: float, v1: float, s: float) -> Array:
	var a := -22.5 + 45.0 * j
	return [oct(x0, a, s).lerp(oct(x0, a + 45.0, s), v0), oct(x1, a, s).lerp(oct(x1, a + 45.0, s), v0), oct(x1, a, s).lerp(oct(x1, a + 45.0, s), v1), oct(x0, a, s).lerp(oct(x0, a + 45.0, s), v1)]

static func fn(q: Array) -> Vector3:
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	return nrm(q, c - Vector3(c.x - 0.3, 0, 0.4))

static func fore(S, T) -> void:
	var pt := M.part(S, 1)
	for i in SEC.size() - 1:
		for s: float in [-1.0, 1.0]:
			for j in range(-2, 3):
				if (absi(j) == 2) and s < 0.0:
					continue
				var q := fq(SEC[i][0], SEC[i][0] + (float(SEC[i + 1][0]) - float(SEC[i][0])) * 0.99999, j, 0.0, 1.0, s)
				K.fc(pt, T, q, Vector3(q[0].x * 0.5 + q[1].x * 0.5, 0, 0.4), RF if j == 2 else (B.FR if j == -2 else K.HL))
	for x: Array in [[2.9, 1.0], [9.75, -1.0]]:
		var r: Array = []
		for k in 8:
			r.append(oct(x[0], 22.5 + 45.0 * k))
		M.face(pt, T, r, Vector3(float(x[0]) + float(x[1]), 0, 0.4), B.FR)
	var q := M.part(S, 1)
	# roof: Anvil team panel, plates round it, two hatches
	var n := UP
	var tp := fq(4.15, 6.05, 2, 0.22, 0.78, 1.0)
	B.plate(q, T, tp, n, 0.035, 0.03, RF)
	B.plate(q, T, inset(tp, 0.14, 0.86, 0.15, 0.85).map(func(v): return v + n * 0.035), n, 0.015, 0.02, B.TM, {"team": true})
	path(q, T, fq(4.02, 6.18, 2, 0.14, 0.86, 1.0), n, true)
	for e: Array in [[3.46, 3.94], [6.24, 6.46]]:
		pn(q, T, fq(e[0], e[1], 2, 0.06, 0.94, 1.0), n, RF, 0.03)
	for s: float in [-1.0, 1.0]:
		# upper slope: three long armour plates with rivet rows
		for e: Array in [[3.46, 4.55], [4.62, 5.70], [5.77, 6.45]]:
			var a := fq(e[0], e[1], 1, 0.10, 0.90, s)
			var na := fn(a)
			pn(q, T, a, na, RF, 0.035)
			rv(q, T, a[0].lerp(a[1], 0.10).lerp(a[3], 0.10) + na * 0.036, a[1].lerp(a[0], 0.10).lerp(a[2], 0.10) + na * 0.036, na, 9)
			if e[0] == 4.62:
				louvre(q, T, inset(a, 0.22, 0.78, 0.30, 0.78).map(func(v): return v + na * 0.035), na, 6, false)
		# side: where the Anvil has its sliding door this ship has the big service panel, framed, bolted, with a red strip over it
		var d := fq(4.12, 6.08, 0, 0.16, 0.80, s)
		var nd := fn(d)
		var fr := pn(q, T, d, nd, PY, 0.05, 0.04, true, 0.35)
		path(q, T, inset(fr, 0.06, 0.94, 0.08, 0.92), nd, true)
		sm(q, T, fr[0].lerp(fr[1], 0.55), fr[3].lerp(fr[2], 0.55), nd)
		louvre(q, T, inset(fr, 0.62, 0.90, 0.20, 0.52), nd, 7, false)
		pn(q, T, inset(fr, 0.10, 0.48, 0.54, 0.84), nd, PX, 0.02, 0.02)
		rv(q, T, fr[0].lerp(fr[3], 0.04), fr[1].lerp(fr[2], 0.04), nd, 14)
		rv(q, T, fr[3].lerp(fr[0], 0.04), fr[2].lerp(fr[1], 0.04), nd, 14)
		K.strip(q, T, fq(3.95, 6.25, 0, 0.90, 0.90, s)[0], fq(3.95, 6.25, 0, 0.90, 0.90, s)[1], 0.035, nd, 0.07)
		for e: Array in [[2.96, 3.36, 0.10, 0.90], [3.46, 4.02, 0.12, 0.48], [3.46, 4.02, 0.54, 0.84], [6.18, 6.46, 0.12, 0.84]]:
			var a := fq(e[0], e[1], 0, e[2], e[3], s)
			pn(q, T, a, fn(a), K.HL, 0.03)
		for x: float in [3.42, 6.50]:
			for j in [0, 1]:
				var a := fq(x, x + 0.001, j, 0.02, 0.98, s)
				rv(q, T, a[0] + Vector3(0.05, 0, 0), a[3] + Vector3(0.05, 0, 0), fn(fq(4, 5, j, 0, 1, s)), 9)
		# lower slope: chine plates (gear doors sit between them) and the step rail
		for e: Array in [[2.96, 3.36, 0.1, 0.9], [7.52, 7.86, 0.10, 0.90]]:
			var a := fq(e[0], e[1], -1, e[2], e[3], s)
			pn(q, T, a, fn(a), PY, 0.03)
		# conduit pack where the body meets the spine
		for k in 4:
			var y := s * (1.52 + 0.09 * (k % 2))
			B.cable(q, T, [Vector3(2.95, y, 0.35 + k * 0.30), Vector3(2.74, s * (1.60 + 0.05 * k), 0.38 + k * 0.30), Vector3(2.45, s * (1.50 - 0.02 * k), 0.30 + k * 0.32)], 0.045, B.CB, 3)

## Sensor head on the nose: the Anvil's glazing lines, but armoured: a brow, two raked black eye bands, one big red eye.
static func head(S, T) -> void:
	var q := M.part(S, 1)
	for s: float in [-1.0, 1.0]:
		# cheek section 6.5 .. 7.9
		var a := fq(6.58, 7.84, 0, 0.10, 0.52, s)
		pn(q, T, a, fn(a), PY, 0.04, 0.04)
		var b := fq(6.58, 7.84, 0, 0.58, 0.92, s)      # long sensor slit where the side window was
		var nb := fn(b)
		var bt := pn(q, T, b, nb, B.FR, 0.03, 0.03, false, 0.4)
		M.dpoly(q, T, inset(bt, 0.05, 0.95, 0.18, 0.82).map(func(v): return v + nb * 0.004), HOLE, nb)
		K.strip(q, T, bt[0].lerp(bt[3], 0.5).lerp(bt[1], 0.10), bt[0].lerp(bt[3], 0.5).lerp(bt[1], 0.62), 0.045, nb, 0.08)
		B.lamp(q, T, bt[0].lerp(bt[3], 0.5).lerp(bt[1], 0.82), nb, 0.055, 2.0)
		var c := fq(6.58, 7.84, 1, 0.08, 0.92, s)
		var ct := pn(q, T, c, fn(c), RF, 0.045, 0.04)
		sm(q, T, ct[0].lerp(ct[1], 0.42), ct[3].lerp(ct[2], 0.62), fn(c))
		louvre(q, T, inset(ct, 0.08, 0.34, 0.25, 0.75), fn(c), 5, false)
		# eye band 7.9 .. 9.0 on the upper slope, raked like a scowl
		var e := fq(7.94, 8.97, 1, 0.0, 1.0, s)
		var ne := fn(e)
		pn(q, T, [e[0].lerp(e[3], 0.72), e[1].lerp(e[2], 0.50), e[2].lerp(e[1], 0.04), e[3].lerp(e[0], 0.04)], ne, PX, 0.10, 0.05, true, 0.4)      # brow
		var g := [e[0].lerp(e[3], 0.10), e[1].lerp(e[2], 0.02), e[1].lerp(e[2], 0.44), e[0].lerp(e[3], 0.66)]
		var gt := B.plate(q, T, g, ne, 0.03, 0.03, B.FR)
		M.dpoly(q, T, inset(gt, 0.04, 0.96, 0.08, 0.92).map(func(v): return v + ne * 0.004), HOLE, ne)
		K.strip(q, T, gt[0].lerp(gt[3], 0.62).lerp(gt[1], 0.04), gt[1].lerp(gt[2], 0.50), 0.085, ne, 0.12)
		for k in 3:
			B.disc(q, T, gt[0].lerp(gt[3], 0.24).lerp(gt[1].lerp(gt[2], 0.2), 0.18 + 0.20 * k) + ne * 0.010, ne, 0.045, Color8(60, 64, 74), 8)
			B.disc(q, T, gt[0].lerp(gt[3], 0.24).lerp(gt[1].lerp(gt[2], 0.2), 0.18 + 0.20 * k) + ne * 0.014, ne, 0.022, B.RED if k == 1 else HOLE, 6)
		# jaw
		var j := fq(7.94, 8.97, 0, 0.08, 0.88, s)
		var jt := pn(q, T, j, fn(j), PY, 0.05, 0.05, true, 0.4)
		for k in 4:      # gill slots
			sm(q, T, jt[0].lerp(jt[1], 0.18 + 0.13 * k).lerp(jt[3], 0.20), jt[0].lerp(jt[1], 0.26 + 0.13 * k).lerp(jt[3], 0.75), fn(j), 0.05, HOLE)
		var l := fq(7.94, 8.97, -1, 0.10, 0.90, s)
		pn(q, T, l, fn(l), K.HL, 0.03, 0.04)
		for jj in [-1, 0, 1]:
			var t := fq(9.03, 9.70, jj, 0.06, 0.94, s)
			pn(q, T, t, fn(t), PX if jj >= 0 else PY, 0.03, 0.03, false, 0.45)
		B.rod(q, T, Vector3(9.05, s * 0.62, -0.10), Vector3(9.95, s * 0.60, -0.14), 0.022, B.ST, 5)      # pitot probes
		B.rod(q, T, Vector3(9.05, s * 0.62, -0.10), Vector3(9.32, s * 0.612, -0.11), 0.045, B.FR, 6)
	# crown plates and centre ridge
	var c0 := fq(6.58, 7.84, 2, 0.06, 0.94, 1.0)
	var k0 := pn(q, T, c0, fn(c0), RF, 0.045, 0.04)
	path(q, T, inset(k0, 0.10, 0.90, 0.30, 0.70), fn(c0), true)
	var c1 := fq(7.94, 8.97, 2, 0.05, 0.95, 1.0)
	pn(q, T, c1, fn(c1), PX, 0.08, 0.05, true, 0.4)
	# the eye: hooded drum in the nose tip, left of centre like the robot's own; small twin lens beside it
	B.bx(q, T, 9.30, 9.92, -0.46, 0.44, -0.24, 0.34, PY, 0.10)
	B.bx(q, T, 9.40, 10.06, -0.42, 0.42, 0.30, 0.40, PX, 0.04)
	cyl(q, T, Vector3(9.88, -0.14, 0.04), Vector3(1, 0, 0), 0.23, 0.0, 0.21, 0.13, B.FR, 14)
	B.lamp(q, T, Vector3(10.015, -0.14, 0.04), Vector3(1, 0, 0), 0.135, 2.3)
	for z: float in [0.14, -0.08]:
		cyl(q, T, Vector3(9.90, 0.24, z), Vector3(1, 0, 0), 0.085, 0.0, 0.08, 0.06, B.ST, 8)
		B.disc(q, T, Vector3(9.965, 0.24, z), Vector3(1, 0, 0), 0.055, HOLE, 8)
	# chin ball turret, as on the Anvil
	var bc := Vector3(8.75, 0, -1.10)
	cyl(q, T, bc, UP, 0.36, 0.20, 0.40, 0.44, B.FR, 14)
	ball(q, T, bc, 0.40, PY)
	var d := Vector3(1.0, 0.0, -0.16).normalized()
	B.rod(q, T, bc + Vector3(0, 0.09, 0) + d * 0.30, bc + Vector3(0, 0.09, 0) + d * 0.72, 0.085, PX, 8)
	B.rod(q, T, bc + Vector3(0, 0.09, 0) + d * 0.70, bc + Vector3(0, 0.09, 0) + d * 1.45, 0.045, B.GN, 7)
	B.rod(q, T, bc + Vector3(0, 0.09, 0) + d * 1.36, bc + Vector3(0, 0.09, 0) + d * 1.55, 0.066, B.FR, 7)
	B.lamp(q, T, bc + Vector3(0.38, -0.14, 0.04), Vector3(1, -0.25, 0).normalized(), 0.05, 1.8)

static func ball(pt, F, c: Vector3, r: float, rp: Array, n := 14) -> void:
	var h := [-0.95, -0.62, 0.0, 0.62, 0.95]
	for i in 4:
		var a: float = h[i]
		var b: float = h[i + 1]
		K.ring(pt, F, c, UP, sqrt(1.0 - a * a) * r, a * r, sqrt(1.0 - b * b) * r, b * r, rp, false, n, {"edge": true})
	B.disc(pt, F, c + UP * r * 0.95, UP, r * 0.31, (rp[4] as Color), 10)

# ---------------------------------------------------------------- spine: the main bay
static func sp(x: float, z: float, s: float, out := 0.0) -> Vector3:      # point on the side wall
	return Vector3(x, s * (lerpf(W0, W1, z / Z1) + out), z)

static func sq(x0: float, x1: float, z0: float, z1: float, s: float) -> Array:
	return [sp(x0, z0, s), sp(x1, z0, s), sp(x1, z1, s), sp(x0, z1, s)]

static func lipx(z: float) -> float:      # rear edge of the side wall at height z
	return lerpf(X0, X1, z / Z1)

static func side(S, T, s: float) -> void:
	var pt := M.part(S, 1)
	var n := Vector3(0, s, (W0 - W1) / Z1).normalized()
	var into := Vector3(0, -s * 0.07, 0)
	K.shell(pt, T, sq(X0, 3.3, 0.0, Z1, s), into, K.HL, K.IN)
	var tri := [sp(X0, 0, s), sp(X0, Z1, s), sp(X1, Z1, s) - Vector3(0, s * 0.10, 0)]
	K.shell(pt, T, tri, into, K.HL, K.IN)
	var ns := Vector3(0, s * (Z2 - Z1), W1 - W2).normalized()
	K.fc(pt, T, [Vector3(3.3, s * W1, Z1), Vector3(3.3, s * W2, Z2), Vector3(X0, s * W2, Z2), Vector3(X0, s * W1, Z1)], Vector3(0, 0, 1), RF)
	var q := M.part(S, 1)
	# door frame along the slanted rear edge
	B.rod(q, T, sp(X0, 0.02, s, 0.02), sp(X1, Z1, s, -0.08), 0.055, PX, 6)
	# frames: eight raised ribs with rivet rows, as on the Anvil's spine
	var fr := [-6.22, -4.9, -3.6, -2.4, -1.1, 0.2, 1.5, 2.62]
	for x: float in fr:
		var w := 0.055
		B.plate(q, T, sq(x - w, x + w, 0.05, Z1 - 0.03, s), n, 0.045, 0.012, PX)
		rv(q, T, sp(x, 0.10, s, 0.047), sp(x, Z1 - 0.06, s, 0.047), n, 13)
	# stringer
	B.plate(q, T, sq(-6.15, 2.6, 1.13, 1.20, s), n, 0.030, 0.010, PY)
	rv(q, T, sp(-6.1, 1.27, s), sp(2.55, 1.27, s), n, 62)
	rv(q, T, sp(-6.1, 0.09, s), sp(2.55, 0.09, s), n, 62)
	# every field between two frames has its own fittings
	var cell := func(i: int, u0: float, u1: float, z0: float, z1: float) -> Array:
		var a: float = fr[i] + 0.09
		var b: float = fr[i + 1] - 0.09
		return sq(lerpf(a, b, u0), lerpf(a, b, u1), z0, z1, s)
	for i in 7:      # upper row
		var c: Array = cell.call(i, 0.0, 1.0, 1.31, 1.66)
		match i:
			0, 4:
				pn(q, T, c, n, RF, 0.03)
				K.strip(q, T, sp(fr[i] + 0.30, 1.49, s, 0.032), sp(fr[i + 1] - 0.30, 1.49, s, 0.032), 0.04, n, 0.09)
			2, 6:
				louvre(q, T, inset(c, 0.04, 0.60, 0.05, 0.95), n, 5)
				pn(q, T, inset(c, 0.68, 0.98, 0.05, 0.95), n, PX, 0.03, 0.03)
			_:
				pn(q, T, inset(c, 0.0, 0.46, 0.0, 1.0), n, RF, 0.03)
				pn(q, T, inset(c, 0.54, 1.0, 0.0, 1.0), n, RF, 0.03)
	for i in 7:      # lower row
		var c: Array = cell.call(i, 0.0, 1.0, 0.16, 1.06)
		match i:
			0, 6:
				pn(q, T, c, n, K.HL, 0.03)
				path(q, T, inset(c, 0.12, 0.88, 0.14, 0.86).map(func(v): return v + n * 0.032), n, true)
			1:      # exhaust louvres behind the rear wing root, soot below them
				louvre(q, T, inset(c, 0.02, 0.98, 0.42, 1.0), n, 7)
				for k in 5:
					var a := inset(c, 0.10 + 0.17 * k, 0.18 + 0.17 * k, 0.02, 0.38 - 0.05 * (k % 3))
					M.dpoly(q, T, a.map(func(v): return v + n * 0.006), Color8(20, 18, 18), n)
			2:      # power cells
				for k in 3:
					var a := inset(c, 0.02 + 0.33 * k, 0.30 + 0.33 * k, 0.04, 0.96)
					var t := pn(q, T, a, n, PX, 0.055, 0.04, false, 0.35)
					K.strip(q, T, t[0].lerp(t[1], 0.5).lerp(t[3], 0.12), t[0].lerp(t[1], 0.5).lerp(t[3], 0.38), 0.035, n, 0.0)
					sm(q, T, t[0].lerp(t[3], 0.55), t[1].lerp(t[2], 0.55), n)
			3:      # service hatch with handle, and a round sensor
				var t := pn(q, T, inset(c, 0.0, 0.62, 0.0, 1.0), n, PY, 0.04)
				path(q, T, inset(t, 0.10, 0.90, 0.10, 0.90), n, true)
				B.rod(q, T, t[1].lerp(t[2], 0.35) + n * 0.03 - Vector3(0.14, 0, 0), t[1].lerp(t[2], 0.65) + n * 0.03 - Vector3(0.14, 0, 0), 0.02, B.ST, 5)
				var e := inset(c, 0.70, 1.0, 0.0, 1.0)
				pn(q, T, e, n, PX, 0.03)
				var m: Vector3 = e[0].lerp(e[2], 0.5)
				cyl(q, T, m, n, 0.13, 0.0, 0.11, 0.09, B.FR, 10)
				B.lamp(q, T, m + n * 0.092, n, 0.05, 1.9)
			4:      # number plate field: three plain bars, the Machine mark
				pn(q, T, inset(c, 0.0, 1.0, 0.52, 1.0), n, K.HL, 0.03)
				pn(q, T, inset(c, 0.0, 0.55, 0.0, 0.44), n, PY, 0.03)
				louvre(q, T, inset(c, 0.62, 1.0, 0.0, 0.44), n, 5)
				for k in 3:
					M.dpoly(q, T, inset(c, 0.12 + 0.09 * k, 0.17 + 0.09 * k, 0.62, 0.90).map(func(v): return v + n * 0.040), Color8(128, 132, 141), n)
			5:
				var t := pn(q, T, c, n, PY, 0.045, 0.04)
				sm(q, T, t[0].lerp(t[1], 0.36), t[3].lerp(t[2], 0.36), n)
				sm(q, T, t[0].lerp(t[3], 0.5).lerp(t[1], 0.36), t[1].lerp(t[2], 0.5), n)
				M.dpoly(q, T, inset(t, 0.48, 0.88, 0.62, 0.86).map(func(v): return v + n * 0.004), HOLE, n)
				rv(q, T, t[0].lerp(t[3], 0.10), t[1].lerp(t[2], 0.10), n, 12)
	# shoulder slope: long plates and grab rail
	for i in 7:
		var a: float = fr[i] + 0.05
		var b: float = fr[i + 1] - 0.05
		pn(q, T, [Vector3(a, s * lerpf(W1, W2, 0.14), lerpf(Z1, Z2, 0.14)), Vector3(b, s * lerpf(W1, W2, 0.14), lerpf(Z1, Z2, 0.14)), Vector3(b, s * lerpf(W1, W2, 0.88), lerpf(Z1, Z2, 0.88)), Vector3(a, s * lerpf(W1, W2, 0.88), lerpf(Z1, Z2, 0.88))], ns, PX, 0.02, 0.02, false, 0.35)
	# belly edge: armoured keel rail with red marker light, hydraulic runs under it
	B.bx(q, T, -6.3, 2.7, s * W0 - 0.10, s * W0 + 0.06, -0.12, 0.05, PX, 0.035)
	K.wear(q, T, [Vector3(-6.3, s * (W0 + 0.06), 0.03), Vector3(2.7, s * (W0 + 0.06), 0.03)], Vector3(0, s, 0), 0.35, false)
	K.strip(q, T, Vector3(-1.9, s * (W0 + 0.062), -0.035), Vector3(2.5, s * (W0 + 0.062), -0.035), 0.030, Vector3(0, s, 0), 0.08)
	for k in 2:
		B.rod(q, T, Vector3(-3.4, s * (1.30 - 0.12 * k), -0.10), Vector3(2.7, s * (1.30 - 0.12 * k), -0.10), 0.035, B.CB, 5)
	sponson(S, T, s)

## Gear house on the hull side under the rear wing.
static func sponson(S, T, s: float) -> void:
	var pt := M.part(S, 1)
	var sec := func(x: float, w: float, z0: float, z1: float) -> Array:
		var y0 := 1.38
		var o := PackedVector2Array([Vector2(s * y0, z0 + 0.04), Vector2(s * (w - 0.08), z0), Vector2(s * w, z0 + 0.20), Vector2(s * w, z1 - 0.16), Vector2(s * (w - 0.18), z1), Vector2(s * y0, z1 + 0.06)])
		return [x, o]
	M.loft(pt, T, [sec.call(-6.95, 1.62, 0.02, 0.36), sec.call(-6.45, 2.02, -0.30, 0.50), sec.call(-4.05, 2.06, -0.34, 0.54), sec.call(-3.55, 1.66, -0.10, 0.36)], K.HL)
	var n := Vector3(0, s, 0)
	var y := s * 2.045
	for e: Array in [[-6.36, -5.55], [-5.47, -4.75], [-4.67, -4.10]]:
		var t := pn(pt, T, [Vector3(e[0], y, -0.10), Vector3(e[1], y, -0.10), Vector3(e[1], y, 0.34), Vector3(e[0], y, 0.34)], n, PY, 0.035)
		if e[0] == -5.47:
			louvre(pt, T, inset(t, 0.12, 0.88, 0.2, 0.8), n, 4, false)
	K.strip(pt, T, Vector3(-6.3, y + s * 0.034, -0.02), Vector3(-5.62, y + s * 0.034, -0.02), 0.03, n, 0.08)

static func roof(S, T) -> void:
	var pt := M.part(S, 1)
	K.shell(pt, T, [Vector3(3.3, W2, Z2), Vector3(3.3, -W2, Z2), Vector3(X0, -W2, Z2), Vector3(X0, W2, Z2)], Vector3(0, 0, -0.07), RF, K.IN)
	# belly skin in strips, so the tubes and the gear show through nothing
	K.fc(pt, T, [Vector3(3.3, W0, 0), Vector3(3.3, -W0, 0), Vector3(X0, -W0, 0), Vector3(X0, W0, 0)], Vector3(0, 0, 1), B.FR)
	var dn := Vector3(0, 0, -1)
	for k in 8:      # belly armour strips
		var x := -6.20 + k * 1.16
		for s: float in [-1.0, 1.0]:
			if (k == 7 or k == 0) and s > 0.0:
				louvre(pt, T, [Vector3(x + 0.1, 0.12, -0.01), Vector3(x + 0.95, 0.12, -0.01), Vector3(x + 0.95, 1.20, -0.01), Vector3(x + 0.1, 1.20, -0.01)], dn, 6)
				continue
			pn(pt, T, [Vector3(x, s * 0.06, -0.005), Vector3(x + 1.06, s * 0.06, -0.005), Vector3(x + 1.06, s * 1.24, -0.005), Vector3(x, s * 1.24, -0.005)], dn, PX if k % 2 == 0 else RF, 0.04, 0.04, true, 0.35)
	K.strip(pt, T, Vector3(0.75, 0.62, -0.05), Vector3(1.55, 0.62, -0.05), 0.05, dn, 0.09)
	K.strip(pt, T, Vector3(0.75, -0.62, -0.05), Vector3(1.55, -0.62, -0.05), 0.05, dn, 0.09)
	var q := M.part(S, 1)
	# dorsal ridge (Anvil)
	var g := func(x: float, w: float, h: float) -> Array: return [x, PackedVector2Array([Vector2(-w, Z2 - 0.02), Vector2(w, Z2 - 0.02), Vector2(w * 0.99, Z2 + h * 0.55), Vector2(w * 0.80, Z2 + h), Vector2(-w * 0.80, Z2 + h), Vector2(-w * 0.99, Z2 + h * 0.55)])]
	M.loft(q, T, [g.call(-2.15, 0.58, 0.04), g.call(-1.90, 0.68, 0.34), g.call(2.60, 0.68, 0.34), g.call(2.88, 0.56, 0.06)], PY)
	var zr := Z2 + 0.34
	B.plate(q, T, [Vector3(-1.10, -0.46, zr), Vector3(1.75, -0.46, zr), Vector3(1.75, 0.46, zr), Vector3(-1.10, 0.46, zr)], UP, 0.03, 0.03, RF)
	B.plate(q, T, [Vector3(-0.45, -0.38, zr + 0.03), Vector3(1.10, -0.38, zr + 0.03), Vector3(1.10, 0.38, zr + 0.03), Vector3(-0.45, 0.38, zr + 0.03)], UP, 0.015, 0.02, B.TM, {"team": true})      # the Anvil's owner panel, small
	for x: Array in [[-1.02, -0.54], [1.19, 1.67]]:
		for sd: float in [-0.40, 0.04]:
			path(q, T, [Vector3(x[0], sd, zr + 0.032), Vector3(x[1], sd, zr + 0.032), Vector3(x[1], sd + 0.36, zr + 0.032), Vector3(x[0], sd + 0.36, zr + 0.032)], UP, true)
	path(q, T, [Vector3(-1.20, -0.52, zr), Vector3(1.85, -0.52, zr), Vector3(1.85, 0.52, zr), Vector3(-1.20, 0.52, zr)], UP, true)
	B.lamp(q, T, Vector3(2.68, 0, Z2 + 0.29), Vector3(0.5, 0, 0.8).normalized(), 0.06, 2.0)
	louvre(q, T, [Vector3(1.98, -0.44, zr), Vector3(1.98, 0.44, zr), Vector3(2.48, 0.44, zr), Vector3(2.48, -0.44, zr)], UP, 5, false)
	louvre(q, T, [Vector3(-1.86, -0.44, zr), Vector3(-1.86, 0.44, zr), Vector3(-1.32, 0.44, zr), Vector3(-1.32, -0.44, zr)], UP, 5, false)
	for s: float in [-1.0, 1.0]:
		var nr := Vector3(0, s, 0.02)
		for k in 6:
			var a := -1.80 + 0.73 * k
			var t := [Vector3(a, s * 0.682, Z2 + 0.03), Vector3(a + 0.62, s * 0.682, Z2 + 0.03), Vector3(a + 0.62, s * 0.677, Z2 + 0.17), Vector3(a, s * 0.677, Z2 + 0.17)]
			if k % 2 == 0:
				louvre(q, T, t, nr, 3, false)
			else:
				path(q, T, t, nr, true, 0.02)
		# walk lane with grip bars, plates outside the ridge
		for k in 7:
			var x: float = [-6.17, -4.85, -3.55, -2.35, -1.05, 0.25, 1.55][k]
			var x2: float = [-4.95, -3.65, -2.45, -1.15, 0.15, 1.45, 2.57][k]
			if x > -4.9 and x < -2.4:      # beside the roof launcher only a narrow plate
				pn(q, T, [Vector3(x, s * 0.80, Z2), Vector3(x2, s * 0.80, Z2), Vector3(x2, s * 1.03, Z2), Vector3(x, s * 1.03, Z2)], UP, RF, 0.02, 0.02)
			else:
				pn(q, T, [Vector3(x, s * 0.72, Z2), Vector3(x2, s * 0.72, Z2), Vector3(x2, s * 1.04, Z2), Vector3(x, s * 1.04, Z2)], UP, RF, 0.022, 0.02)
			for i in 4:
				sm(q, T, Vector3(x + 0.18 + i * 0.09, s * 0.80, Z2 + 0.022), Vector3(x + 0.18 + i * 0.09, s * 0.96, Z2 + 0.022), UP, 0.03, Color8(24, 25, 28))
		# smoke dischargers, four tubes a side (Anvil)
		B.bx(q, T, 2.62, 3.24, s * 0.90 - 0.17, s * 0.90 + 0.17, Z2, Z2 + 0.09, B.FR, 0.02)
		for i in 4:
			var b := Vector3(2.70 + i * 0.155, s * 0.90, Z2 + 0.08)
			var e := b + Vector3(0.05, s * 0.17, 0.20)
			B.rod(q, T, b, e, 0.062, PX, 7)
			B.disc(q, T, e, (e - b).normalized(), 0.044, HOLE, 7)
		B.rod(q, T, Vector3(-4.75, s * 0.86, Z2), Vector3(-5.1, s * 0.92, Z2 + 1.05), 0.016, B.CB, 4)      # whip aerials
	# aft roof ahead of the boom
	pn(q, T, [Vector3(-5.92, -0.66, Z2), Vector3(-5.92, 0.66, Z2), Vector3(-5.05, 0.66, Z2), Vector3(-5.05, -0.66, Z2)], UP, PY, 0.03)
	louvre(q, T, [Vector3(-5.80, -0.50, Z2 + 0.03), Vector3(-5.80, 0.50, Z2 + 0.03), Vector3(-5.20, 0.50, Z2 + 0.03), Vector3(-5.20, -0.50, Z2 + 0.03)], UP, 5, false)
	# blade aerials
	for x: float in [2.98, -2.36]:
		M.prism(q, T, [Vector3(x, -0.03, Z2), Vector3(x - 0.34, -0.03, Z2), Vector3(x - 0.42, -0.03, Z2 + 0.46), Vector3(x - 0.24, -0.03, Z2 + 0.46)], Vector3(0, 0.06, 0), PX)

# ---------------------------------------------------------------- tail
static func boom(S, T) -> void:
	var pt := M.part(S, 1)
	var g := func(x: float, w: float, z0: float, z1: float) -> Array:
		var h := z1 - z0
		return [x, PackedVector2Array([Vector2(-w * 0.72, z0), Vector2(w * 0.72, z0), Vector2(w, z0 + h * 0.36), Vector2(w * 0.86, z1 - h * 0.18), Vector2(w * 0.52, z1), Vector2(-w * 0.52, z1), Vector2(-w * 0.86, z1 - h * 0.18), Vector2(-w, z0 + h * 0.36)])]
	var A := [[-6.30, 1.27, 1.62, 1.95], [-7.45, 1.10, 1.70, 2.08], [-8.80, 0.76, 1.66, 2.20], [-10.45, 0.36, 1.92, 2.34]]
	M.loft(pt, T, A.map(func(a): return g.call(a[0], a[1], a[2], a[3])), K.HL)
	var q := M.part(S, 1)
	var at := func(x: float, u: float, s: float, slope: bool) -> Vector3:      # on the roof strip (u 0..1 half width) or on the shoulder
		var i := 0 if x > -7.45 else (1 if x > -8.8 else 2)
		var w := (x - float(A[i][0])) / (float(A[i + 1][0]) - float(A[i][0]))
		var a: Array = [0, lerpf(A[i][1], A[i + 1][1], w), lerpf(A[i][2], A[i + 1][2], w), lerpf(A[i][3], A[i + 1][3], w)]
		var h: float = a[3] - a[2]
		if slope:
			return Vector3(x, s * lerpf(a[1], a[1] * 0.86, u), lerpf(a[2] + h * 0.36, a[3] - h * 0.18, u))
		return Vector3(x, s * lerpf(a[1] * 0.86, a[1] * 0.52, u), lerpf(a[3] - h * 0.18, a[3], u))
	for s: float in [-1.0, 1.0]:
		for e: Array in [[-6.42, -7.38], [-7.52, -8.72], [-8.88, -10.2]]:
			for sl: bool in [true, false]:
				var a := [at.call(e[0], 0.12, s, sl), at.call(e[1], 0.12, s, sl), at.call(e[1], 0.88, s, sl), at.call(e[0], 0.88, s, sl)]
				var n := nrm(a, Vector3(0, s, 0.4))
				var t := pn(q, T, a, n, PY if sl else RF, 0.022, 0.03, true, 0.3)
				if sl and e[0] == -7.52:
					louvre(q, T, inset(t, 0.10, 0.52, 0.12, 0.88), n, 4, false)
				if sl and e[0] == -8.88:
					K.strip(q, T, t[0].lerp(t[3], 0.5).lerp(t[1], 0.10), t[0].lerp(t[3], 0.5).lerp(t[1], 0.55), 0.03, n, 0.08)
		# flare dispensers under the boom (Anvil)
		B.bx(q, T, -8.65, -7.75, s * 0.74 - 0.16, s * 0.74 + 0.16, 1.44, 1.78, PX, 0.03)
		for i in 5:
			for j in 2:
				M.dpoly(q, T, [Vector3(-8.56 + i * 0.16, s * 0.905, 1.50 + j * 0.12), Vector3(-8.46 + i * 0.16, s * 0.905, 1.50 + j * 0.12), Vector3(-8.46 + i * 0.16, s * 0.905, 1.58 + j * 0.12), Vector3(-8.56 + i * 0.16, s * 0.905, 1.58 + j * 0.12)], HOLE, Vector3(0, s, 0))
	for x: float in [-6.9, -8.0, -9.4]:
		var z: float = (at.call(x, 1.0, 1.0, false) as Vector3).z
		var w: float = (at.call(x, 1.0, 1.0, false) as Vector3).y
		sm(q, T, Vector3(x, -w, z), Vector3(x, w, z), Vector3(0.09, 0, 1))
		rv(q, T, Vector3(x - 0.06, -w, z), Vector3(x - 0.06, w, z), Vector3(0.09, 0, 1), 9)
	cyl(q, T, Vector3(-7.4, 0, 2.06), UP, 0.20, 0.0, 0.10, 0.20, PX, 12)      # satcom dome
	B.rod(q, T, Vector3(-9.2, 0, 2.2), Vector3(-9.9, 0, 3.45), 0.018, B.CB, 4)
	B.lamp(q, T, Vector3(-10.455, 0, 2.13), Vector3(-1, 0, 0), 0.09, 2.2)      # tail light

static func fin(S, T, s: float) -> void:
	var pt := M.part(S, 1)
	var r0 := Vector3(-8.45, s * 0.42, 2.02)
	var r1 := Vector3(-10.15, s * 0.32, 2.16)
	var t1 := Vector3(-11.15, s * 1.96, 4.02)
	var t0 := Vector3(-10.10, s * 1.96, 4.02)
	var n := (t0 - r0).cross(r1 - r0).normalized()
	n = n if n.z > 0.0 else -n      # the upper, inner face
	var c := (r0 + r1 + t0 + t1) * 0.25
	var out := [r0, t0, t1, r1.lerp(t1, 0.42) + Vector3(-0.16, 0, 0), r1]
	for e: float in [-1.0, 1.0]:
		var f: Array = out.map(func(v): return v + n * e * 0.07)
		M.face(pt, T, f, c - n * e, RF if e > 0.0 else K.HL)
		K.wear(pt, T, [f[0], f[1], f[2]], n * e, 0.4, false)
		var h0: Vector3 = f[0].lerp(f[4], 0.66)
		var h1: Vector3 = f[1].lerp(f[2], 0.60)
		sm(pt, T, h0, h1, n * e, 0.04)      # rudder hinge
		for k in 3:
			var a := [f[0].lerp(f[1], 0.10 + 0.29 * k), f[0].lerp(f[1], 0.36 + 0.29 * k), h0.lerp(h1, 0.36 + 0.29 * k), h0.lerp(h1, 0.10 + 0.29 * k)]
			pn(pt, T, inset(a, 0.0, 1.0, 0.10, 0.90), n * e, PY if k != 2 else PX, 0.022, 0.03, true, 0.3)
		K.strip(pt, T, f[1].lerp(f[2], 0.10) - (t0 - r0).normalized() * 0.12, f[1].lerp(f[2], 0.90) - (t0 - r0).normalized() * 0.12, 0.045, n * e, 0.10)      # where the Anvil has its white band
	for i in out.size():
		var j := (i + 1) % out.size()
		K.fc(pt, T, [out[i] + n * 0.07, out[j] + n * 0.07, out[j] - n * 0.07, out[i] - n * 0.07], c, PX)
	B.bx(pt, T, -10.0, -8.5, s * 0.40 - 0.14, s * 0.40 + 0.14, 1.98, 2.20, PX, 0.05)      # root fairing

# ---------------------------------------------------------------- rear door, two leaves
static func door(S, T, d: float, r: float) -> void:
	var a := door_ang(d, r)
	var h := Vector3(X0, 0, 0.02)
	var F := B.fx(T, h, Vector3(-cos(a), 0, sin(a)), Vector3(sin(a), 0, cos(a)))      # x out along the leaf, z = the side they walk on
	var pt := M.part(S, 1)
	var w0 := 1.36
	var w1 := 1.16
	var L1 := 2.36 if r > 0.0 or d > 0.0 else 2.36
	L1 = LEAF
	var pr := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	var top := [Vector3(0, -w0, 0), Vector3(L1, -w1, 0), Vector3(L1, w1, 0), Vector3(0, w0, 0)]
	M.prism(pt, F, top, Vector3(0, 0, -0.08), K.IN)
	var o := Vector3(0, 0, -0.08)
	M.face(pt, F, top.map(func(v): return v + o * 1.02), Vector3(1, 0, 0), K.HL)
	for s: float in [-1.0, 1.0]:      # outside: armour that carries the hull's lines across the door
		for e: Array in [[0.08, 0.62], [0.70, 1.30], [1.38, 1.94]]:
			var q := [Vector3(e[0], s * 0.06, -0.08), Vector3(e[1], s * 0.06, -0.08), Vector3(e[1], s * (lerpf(w0, w1, e[1] / L1) - 0.08), -0.08), Vector3(e[0], s * (lerpf(w0, w1, e[0] / L1) - 0.08), -0.08)]
			var t := pn(pt, F, q, Vector3(0, 0, -1), PY if e[0] != 0.70 else PX, 0.04, 0.04, true, 0.35)
			if e[0] == 0.70:
				louvre(pt, F, inset(t, 0.2, 0.8, 0.15, 0.55), Vector3(0, 0, -1), 5, false)
		K.strip(pt, F, Vector3(1.66, s * 0.20, -0.122), Vector3(1.66, s * 0.90, -0.122), 0.05, Vector3(0, 0, -1), 0.09)
		K.strip(pt, F, Vector3(0.10, s * (w0 - 0.10), 0.003), Vector3(L1 - 0.06, s * (w1 - 0.10), 0.003), 0.035, UP, 0.06)
		# door rams
		var ra := Vector3(-6.62, s * 1.30, 0.80)
		var rb := B.bp(F, Vector3(0.78, -s * 1.33, -0.03))      # leaf frame has y mirrored
		B.rod(pt, T, ra, ra.lerp(rb, 0.62), 0.062, PX, 8)
		B.rod(pt, T, ra.lerp(rb, 0.60), rb, 0.036, B.ST, 7)
		B.rod(pt, T, rb - Vector3(0, 0.06, 0), rb + Vector3(0, 0.06, 0), 0.07, B.FR, 8)
	for i in 9:
		B.bx(pt, F, 0.12 + i * 0.21, 0.155 + i * 0.21, -0.96, 0.96, 0.0, 0.016, PX)
	K.hinge(pt, T, Vector3(X0, -1.3, 0.0), Vector3(X0, 1.3, 0.0), 0.06, 11)
	# second leaf: lies folded on the first, turns over on its hinge, then a toe plate slides out
	var e := K.R.ss(0.25, 0.85, r)
	var th := PI * (1.0 - e)
	var G := M.sub(F, Vector3(L1, 0, 0.03 * (1.0 - e)), 0.0, th)
	if r > 0.0:
		var u := -1.0 if e < 0.5 else 1.0
		var L2 := 1.80
		B.bx(pt, G, 0.02, L2, -0.98, 0.98, -0.055, 0.0, K.IN, 0.01)
		for i in 8:
			B.bx(pt, G, 0.12 + i * 0.20, 0.15 + i * 0.20, -0.84, 0.84, 0.0, 0.014, PX)
		for s: float in [-1.0, 1.0]:
			K.strip(pt, G, Vector3(0.08, s * 0.90, 0.003), Vector3(L2 - 0.04, s * 0.90, 0.003), 0.032, UP, 0.05)
		var x := K.R.ss(0.70, 1.0, r) * 1.70
		B.bx(pt, G, L2 - 1.76 + x, L2 + x, -0.88, 0.88, -0.050, -0.010, PX, 0.01)
		for i in 8:
			B.bx(pt, G, L2 + x - 0.14 - i * 0.2, L2 + x - 0.11 - i * 0.2, -0.76, 0.76, -0.010, 0.002, PY)
		K.hinge(pt, F, Vector3(L1, -0.98, 0.0), Vector3(L1, 0.98, 0.0), 0.05, 9)

# ---------------------------------------------------------------- four corner thrusters (Anvil housings, tilting)
static func thruster(S, T, fe: float, s: float, tilt: float, plume: float) -> void:
	var pt := M.part(S, 1)
	var r0 := 1.62 if fe > 0.0 else 1.38
	var y1 := ER - 1.32
	# stub wing: thick tapered slab with plates above and below
	var zw := 0.95
	var top := [Vector3(fe - 0.72, s * r0, zw + 0.26), Vector3(fe + 0.72, s * r0, zw + 0.26), Vector3(fe + 0.50, s * y1, zw + 0.24), Vector3(fe - 0.50, s * y1, zw + 0.24)]
	var low := [Vector3(fe - 0.62, s * r0, zw - 0.36), Vector3(fe + 0.62, s * r0, zw - 0.36), Vector3(fe + 0.42, s * y1, zw - 0.24), Vector3(fe - 0.42, s * y1, zw - 0.24)]
	var cen := Vector3(fe, s * (r0 + y1) * 0.5, zw - 0.05)
	K.fc(pt, T, top, cen, PY)
	K.fc(pt, T, low, cen, B.FR)
	for i in 4:
		var j := (i + 1) % 4
		K.fc(pt, T, [top[i], top[j], low[j], low[i]], cen, PY)
	var nt := nrm(top, UP)
	B.plate(pt, T, inset(top, 0.26, 0.74, 0.40, 0.76), nt, 0.02, 0.02, B.TM, {"team": true})      # small owner panel, as on the Anvil
	path(pt, T, inset(top, 0.10, 0.90, 0.10, 0.92), nt, true)
	for e: float in [-1.0, 1.0]:      # leading and trailing edge fittings
		var a := [top[0], low[0], low[3], top[3]] if e < 0.0 else [top[1], low[1], low[2], top[2]]
		louvre(pt, T, [a[0].lerp(a[3], 0.15).lerp(a[1], 0.2), a[0].lerp(a[3], 0.80).lerp(a[1], 0.2), a[1].lerp(a[2], 0.80).lerp(a[0], 0.2), a[1].lerp(a[2], 0.15).lerp(a[0], 0.2)], Vector3(e, 0, 0), 3, false)
	# tilt gearbox and its two actuators
	var yg := ER - 1.52
	B.bx(pt, T, fe - 0.56, fe + 0.56, minf(s * (yg - 0.26), s * (yg + 0.20)), maxf(s * (yg - 0.26), s * (yg + 0.20)), 0.56, 1.32, PX, 0.07)
	cyl(pt, T, Vector3(fe, s * (yg - 0.1), 0.95), Vector3(0, s, 0), 0.24, 0.0, 0.24, 0.42, B.ST, 12)
	for k: float in [-0.35, 0.35]:
		B.rod(pt, T, Vector3(fe + k, s * (yg + 0.05), 0.62), Vector3(fe + k * 1.6, s * (yg + 0.32), 0.36), 0.06, B.ST, 6)
	var c := Vector3(fe, s * ER, 0.95)
	var Te := M.sub(M.sub(T, c, 0.0, -0.38 * tilt), -c)
	var o := Vector3(c.x, c.y, 0.0)
	var h := M.part(S, 1)
	# housing: lower flare, drum with 24 facets, waist band, bevelled lip, deep black well
	cyl(h, Te, o, UP, 1.28, 0.22, 1.50, 0.42, PY, 24, {"caps": false})
	cyl(h, Te, o, UP, 1.50, 0.42, 1.50, 1.40, K.HL, 24, {"caps": false})
	K.ring(h, Te, o, UP, 1.56, 0.80, 1.56, 0.92, PX, false, 24)
	K.ring(h, Te, o, UP, 1.56, 0.92, 1.50, 0.92, PX, false, 24)
	K.ring(h, Te, o, UP, 1.56, 1.36, 1.54, 1.52, PX, false, 24)
	K.ring(h, Te, o, UP, 1.54, 1.52, 1.44, 1.58, B.KN, false, 24, {"dt": -1})
	K.ring(h, Te, o, UP, 1.44, 1.58, 1.33, 1.52, PX, true, 24)
	K.ring(h, Te, o, UP, 1.33, 1.02, 1.33, 1.52, B.FR, true, 24)
	M.dpoly(h, Te, _disc(o + UP * 1.02, 1.33, 24), HOLE, UP)
	# slatted intake: nine raked blades and a cross tie, as on the Anvil
	for i in 9:
		var x := -1.12 + i * 0.28
		var hw := sqrt(maxf(0.0, 1.30 * 1.30 - x * x))
		var q := [o + Vector3(x - 0.055, -hw, 1.50), o + Vector3(x + 0.055, -hw, 1.44), o + Vector3(x + 0.055, hw, 1.44), o + Vector3(x - 0.055, hw, 1.50)]
		M.prism(h, Te, q, Vector3(-0.02, 0, -0.10), PX, {"edge": true})
	B.bx(h, Te, c.x - 1.30, c.x + 1.30, c.y - 0.05, c.y + 0.05, 1.42, 1.51, B.FR, 0.01)
	cyl(h, Te, o, UP, 0.40, 1.36, 0.30, 1.60, PX, 14)
	B.lamp(h, Te, o + UP * 1.602, UP, 0.075, 2.0)
	# ribs, rivets, access panels round the drum
	for i in 12:
		var an := TAU * (i + 0.5) / 12.0
		var n := Vector3(cos(an), sin(an), 0)
		var v := Vector3(-n.y, n.x, 0)
		var y := absf(wrapf(an - (PI / 2.0 if s > 0.0 else -PI / 2.0), -PI, PI))
		if y > 0.55:      # not under the missile pod
			B.plate(h, Te, [o + n * 1.485 - v * 0.05 + UP * 0.46, o + n * 1.485 + v * 0.05 + UP * 0.46, o + n * 1.485 + v * 0.05 + UP * 1.35, o + n * 1.485 - v * 0.05 + UP * 1.35], n, 0.06, 0.012, PX)
		if i % 3 == 1:
			var m := an + TAU / 24.0
			var n2 := Vector3(cos(m), sin(m), 0)
			var v2 := Vector3(-n2.y, n2.x, 0)
			var p := o + n2 * 1.49
			pn(h, Te, [p - v2 * 0.24 + UP * 0.98, p + v2 * 0.24 + UP * 0.98, p + v2 * 0.24 + UP * 1.30, p - v2 * 0.24 + UP * 1.30], n2, PX, 0.02, 0.02)
	for i in 24:
		var an := TAU * (i + 0.5) / 24.0
		var n := Vector3(cos(an), sin(an), 0)
		var v := Vector3(-n.y, n.x, 0) * 0.02
		var p := o + n * 1.555 + UP * 1.44
		M.dpoly(h, Te, [p - v, p - UP * 0.02, p + v, p + UP * 0.02], B.CHIP.darkened(0.2), n)
		if i % 2 == 0:
			sm(h, Te, o + n * 1.495 + UP * 0.45, o + n * 1.495 + UP * 0.78, n, 0.03)
	K.ring(h, Te, o, UP, 1.505, 0.43, 1.505, 0.52, K.SC, false, 24)      # heat-browned band
	# nozzle: stepped bell, petals, hot throat
	cyl(h, Te, o, UP, 1.06, 0.24, 0.98, -0.06, B.FR, 20, {"caps": false})
	cyl(h, Te, o, UP, 0.92, -0.04, 0.72, -0.46, K.SC, 16, {"caps": false})
	K.ring(h, Te, o, UP, 0.98, -0.06, 0.92, -0.04, B.FR, false, 16)
	K.ring(h, Te, o, UP, 0.99, -0.42, 0.99, -0.56, PX, false, 20)
	K.ring(h, Te, o, UP, 0.99, -0.42, 0.72, -0.44, PX, false, 20)
	for i in 10:
		var an := TAU * i / 10.0
		var n := Vector3(cos(an), sin(an), 0)
		B.rod(h, Te, o + n * 1.02 + UP * 0.10, o + n * 0.96 + UP * -0.44, 0.045, B.ST if i % 2 == 0 else PX, 5)
	M.dpoly(h, Te, _disc(o - UP * 0.56, 0.90, 20), HOLE.lerp(Color8(255, 120, 60), clampf(plume, 0.0, 1.0)), -UP)
	if plume > 0.0:
		var pl := M.part(S, 2)
		var n0 := o - UP * 0.56
		for q: Array in [[0.86, 3.3, 16, 1.0, 0.30, 0.10, 0.026], [0.62, 2.4, 14, 1.0, 0.50, 0.14, 0.040], [0.36, 1.6, 14, 1.0, 0.92, 0.70, 0.092]]:      # Anvil's cone, but a soft glow: red sheath, orange body, white-hot core
			var m: int = q[2]
			for k in m:
				var u := (k + 0.5) / m
				var w: float = float(q[0]) * pow(1.0 - u, 0.75) * (1.0 + 0.10 * sin(u * 21.0))      # faint shock rings
				pl.dec.append({"k": "puff", "a": M.wm(Te, n0 - UP * float(q[1]) * plume * u), "r": w, "col": Color(q[3], q[4], q[5], float(q[6]) * (1.0 - 0.55 * u)), "n": Vector3.ZERO})
		for k in 5:      # heat haze and thin smoke streaming off the tip
			pl.dec.append({"k": "puff", "a": M.wm(Te, n0 - UP * (2.6 + 0.42 * k) * plume + Vector3(-0.10 * k, 0, 0)), "r": 0.34 + 0.10 * k, "col": Color(0.52, 0.44, 0.40, 0.075 - 0.010 * k), "n": Vector3.ZERO})
	# forward missile pod on the outer rim: the Anvil's rim pod, now a six-tube launcher
	var y := c.y + s * 1.66
	var pc := Vector3(c.x, y, 1.0)
	cyl(h, Te, pc, Vector3(1, 0, 0), 0.30, -1.95, 0.45, -1.55, B.FR, 12)
	cyl(h, Te, pc, Vector3(1, 0, 0), 0.45, -1.55, 0.45, 1.25, PY, 12)
	for x: float in [-1.35, -0.35, 0.75]:
		K.ring(h, Te, pc, Vector3(1, 0, 0), 0.475, x, 0.475, x + 0.10, PX, false, 12)
		K.ring(h, Te, pc, Vector3(1, 0, 0), 0.475, x + 0.10, 0.45, x + 0.10, PX, false, 12)
	cyl(h, Te, pc, Vector3(1, 0, 0), 0.48, 1.18, 0.44, 1.46, PX, 12)
	for i in 6:
		var an := TAU * i / 6.0
		var m := pc + Vector3(1.465, cos(an) * 0.26, sin(an) * 0.26)
		B.disc(h, Te, m, Vector3(1, 0, 0), 0.105, HOLE, 9)
		B.disc(h, Te, m + Vector3(0.006, 0, 0), Vector3(1, 0, 0), 0.052, Color8(190, 44, 34), 7)
	var sd := Vector3(0, s, 0)
	pn(h, Te, [pc + Vector3(-0.18, s * 0.44, -0.12), pc + Vector3(0.68, s * 0.44, -0.12), pc + Vector3(0.68, s * 0.44, 0.12), pc + Vector3(-0.18, s * 0.44, 0.12)], sd, PX, 0.025, 0.02)
	K.strip(h, Te, pc + Vector3(-1.18, s * 0.452, 0.0), pc + Vector3(-0.48, s * 0.452, 0.0), 0.045, sd, 0.10)

static func _disc(c: Vector3, r: float, n: int) -> Array:
	var o: Array = []
	for i in n:
		o.append(c + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r)
	return o

# ---------------------------------------------------------------- weapons
## Ball turret on each rear wing, looking aft.
static func turret(S, T, s: float, turn: float) -> void:
	var pt := M.part(S, 1)
	var c := Vector3(-5.5, s * 2.12, 1.20)
	cyl(pt, T, c, UP, 0.56, 0.0, 0.50, 0.14, PX, 16)
	cyl(pt, T, c, UP, 0.42, 0.14, 0.38, 0.30, B.FR, 14)
	for i in 8:
		var an := TAU * i / 8.0
		B.disc(pt, T, c + Vector3(cos(an) * 0.50, sin(an) * 0.50, 0.145), UP, 0.022, B.CHIP, 6)
	var F := M.sub(T, c + UP * 0.62, PI + s * (0.25 + turn))
	ball(pt, F, Vector3.ZERO, 0.43, PY)
	for e: float in [-1.0, 1.0]:      # cheeks that carry the ball
		B.bx(pt, F, -0.28, 0.24, e * 0.45 - 0.07, e * 0.45 + 0.07, -0.42, 0.22, PX, 0.05)
		B.rod(pt, F, Vector3(0, e * 0.50, 0.02), Vector3(0, e * 0.57, 0.02), 0.11, B.ST, 9)
	B.bx(pt, F, 0.20, 0.62, -0.20, 0.20, -0.13, 0.16, PX, 0.05)      # mantlet
	for e: float in [-0.085, 0.085]:
		B.rod(pt, F, Vector3(0.58, e, 0.02), Vector3(0.98, e, 0.02), 0.062, B.FR, 8)
		B.rod(pt, F, Vector3(0.96, e, 0.02), Vector3(1.78, e, 0.02), 0.036, B.GN, 7)
		B.rod(pt, F, Vector3(1.66, e, 0.02), Vector3(1.90, e, 0.02), 0.055, B.FR, 7)
	B.lamp(pt, F, Vector3(0.628, 0.0, 0.115), Vector3(1, 0, 0), 0.035, 2.0)
	B.bx(pt, F, -0.46, -0.10, -0.20, 0.20, 0.24, 0.46, PX, 0.05)

## Box launcher under each front wing (Anvil): 3 x 2 tubes facing forward.
static func wing_pod(S, T, s: float) -> void:
	var pt := M.part(S, 1)
	T = M.sub(T, Vector3(0.85, 0, 0))
	var y := s * 2.36
	B.bx(pt, T, 3.66, 5.92, y - 0.31, y + 0.31, -0.30, 0.52, PY, 0.07)
	B.bx(pt, T, 4.15, 5.05, y - 0.13, y + 0.13, 0.50, 0.74, B.FR, 0.02)
	B.bx(pt, T, 5.72, 5.98, y - 0.335, y + 0.335, -0.325, 0.545, PX, 0.07)
	for i in 2:
		for j in 3:
			var c := Vector3(5.985, y - 0.145 + i * 0.29, -0.145 + j * 0.255)
			B.disc(pt, T, c, Vector3(1, 0, 0), 0.108, HOLE, 9)
			B.disc(pt, T, c + Vector3(0.006, 0, 0), Vector3(1, 0, 0), 0.050, Color8(190, 44, 34), 7)
	var n := Vector3(0, s, 0)
	for e: Array in [[3.76, 4.62], [4.72, 5.62]]:
		pn(pt, T, [Vector3(e[0], y + s * 0.31, -0.16), Vector3(e[1], y + s * 0.31, -0.16), Vector3(e[1], y + s * 0.31, 0.38), Vector3(e[0], y + s * 0.31, 0.38)], n, PX, 0.025)

## Missile launch pod on each side of the belly, ahead of the drop pods, so it hides none of them: six tubes. out 0 against the hull .. 1 swung out, covers open.
static func launcher(S, T, s: float, out: float) -> void:
	var pt := M.part(S, 1)
	var e := K.R.ss(0.0, 0.8, out)
	var c := Vector3(1.72, s * lerpf(1.94, 2.36, e), lerpf(0.02, -0.50, e))
	for x: float in [1.00, 2.40]:      # the Anvil's two clamp arms a side, now carrying the launcher
		var h := Vector3(x, s * 1.30, -0.12)
		var k := Vector3(x, s * lerpf(1.42, 1.72, e), lerpf(-0.40, -0.70, e))
		B.rod(pt, T, h - Vector3(0.12, 0, 0), h + Vector3(0.12, 0, 0), 0.11, B.ST, 9)
		_beam(pt, T, h, k, 0.20, 0.16, PX)
		_beam(pt, T, k, Vector3(x, c.y - s * 0.12, c.z - 0.32), 0.20, 0.16, PX)
		K.ram(pt, T, Vector3(x + 0.18, s * 1.05, -0.08), Vector3(x + 0.18, c.y - s * 0.20, c.z - 0.36), 0.04, 0.34)
	var F := M.sub(T, c, 0.0, -0.20 * e)
	B.bx(pt, F, -1.22, 1.10, -0.42, 0.42, -0.32, 0.32, PY, 0.10)
	B.bx(pt, F, 0.92, 1.16, -0.445, 0.445, -0.345, 0.345, PX, 0.11)
	B.bx(pt, F, -1.26, -1.04, -0.445, 0.445, -0.345, 0.345, PX, 0.11)
	var n := Vector3(0, s, 0)
	for x: Array in [[-0.96, -0.36], [-0.28, 0.26], [0.34, 0.86]]:
		var t := pn(pt, F, [Vector3(x[0], s * 0.42, -0.20), Vector3(x[1], s * 0.42, -0.20), Vector3(x[1], s * 0.42, 0.22), Vector3(x[0], s * 0.42, 0.22)], n, PX, 0.03, 0.03, true, 0.35)
		if x[0] == -0.28:
			louvre(pt, F, inset(t, 0.12, 0.88, 0.15, 0.5), n, 4, false)
	K.strip(pt, F, Vector3(-0.90, s * 0.452, 0.13), Vector3(-0.42, s * 0.452, 0.13), 0.035, n, 0.08)
	K.strip(pt, F, Vector3(0.38, s * 0.452, 0.13), Vector3(0.80, s * 0.452, 0.13), 0.035, n, 0.08)
	pn(pt, F, [Vector3(-0.9, -0.30, 0.32), Vector3(0.8, -0.30, 0.32), Vector3(0.8, 0.30, 0.32), Vector3(-0.9, 0.30, 0.32)], UP, RF, 0.02)
	for i in 6:      # tubes in both end faces: noses in front, blast ports behind
		var o := Vector2(-0.27 + 0.27 * (i % 3), -0.15 + 0.30 * int(i / 3.0))
		B.disc(pt, F, Vector3(1.166, o.x, o.y), Vector3(1, 0, 0), 0.125, HOLE, 12)
		B.disc(pt, F, Vector3(-1.266, o.x, o.y), Vector3(-1, 0, 0), 0.115, HOLE, 12)
		K.ring(pt, F, Vector3(1.10, o.x, o.y), Vector3(1, 0, 0), 0.128, 0.0, 0.128, 0.09, B.ST, false, 12)
		if out > 0.5:
			cyl(pt, F, Vector3(1.10, o.x, o.y), Vector3(1, 0, 0), 0.095, 0.02, 0.02, 0.22, B.KN, 10)
		else:
			B.disc(pt, F, Vector3(1.172, o.x, o.y), Vector3(1, 0, 0), 0.105, Color8(44, 46, 52), 12)
			B.disc(pt, F, Vector3(1.176, o.x, o.y), Vector3(1, 0, 0), 0.040, Color8(200, 44, 34), 8)

static func _beam(pt, F, a: Vector3, b: Vector3, w: float, h: float, rp: Array) -> void:      # square bar from a to b, w along x
	var d := (b - a).normalized()
	var x := Vector3(1, 0, 0) if absf(d.x) < 0.9 else UP
	var u := (x - d * x.dot(d)).normalized() * w * 0.5
	var v := d.cross(u).normalized() * h * 0.5
	var q := [a - u - v, a + u - v, a + u + v, a - u + v]
	M.prism(pt, F, q, b - a, rp)

## Roof launcher: flush doors, six tubes on a turntable (Anvil roof bay).
static func roof_bay(S, T, up: float, yaw: float) -> void:
	var pt := M.part(S, 1)
	var c := Vector3(-3.55, 0, Z2)
	var hw := 0.70
	var hx := 0.92
	B.plate(pt, T, [c + Vector3(-hx - 0.14, -hw - 0.10, 0), c + Vector3(hx + 0.14, -hw - 0.10, 0), c + Vector3(hx + 0.14, hw + 0.10, 0), c + Vector3(-hx - 0.14, hw + 0.10, 0)], UP, 0.16, 0.08, PX)
	var z := Z2 + 0.162
	c.z = z
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			K.strip(pt, T, c + Vector3(x * hx * 0.98, y * (hw + 0.012), 0), c + Vector3(x * hx * 0.66, y * (hw + 0.012), 0), 0.03, UP, 0.0)
	var a := clampf(up / 0.4, 0.0, 1.0) * 1.75
	M.dpoly(pt, T, [c + Vector3(-hx, -hw, 0.004), c + Vector3(hx, -hw, 0.004), c + Vector3(hx, hw, 0.004), c + Vector3(-hx, hw, 0.004)], HOLE, UP)
	for s: float in [-1.0, 1.0]:
		var d := Vector3(0, -s * cos(a), sin(a))
		var n := Vector3(0, s * sin(a), cos(a))
		var h0 := c + Vector3(-hx + 0.03, s * (hw - 0.02), 0.006)
		var h1 := c + Vector3(hx - 0.03, s * (hw - 0.02), 0.006)
		var q := [h0, h1, h1 + d * (hw - 0.04), h0 + d * (hw - 0.04)]
		M.prism(pt, T, q, n * 0.035, RF)
		path(pt, T, inset(q, 0.08, 0.92, 0.15, 0.85).map(func(v): return v + n * 0.035), n, true)
		rv(pt, T, q[0].lerp(q[3], 0.08) + n * 0.036, q[1].lerp(q[2], 0.08) + n * 0.036, n, 10)
		if a < 0.05:
			louvre(pt, T, inset(q, 0.60, 0.86, 0.28, 0.72).map(func(v): return v + n * 0.035), n, 3, false)
	if up <= 0.3:
		return
	var lift := 0.42 * K.R.ss(0.3, 1.0, up)
	cyl(pt, T, c, UP, 0.24, 0.0, 0.24, lift, B.ST, 12)
	var F := M.sub(T, c + UP * lift, yaw)
	cyl(pt, F, Vector3.ZERO, UP, 0.50, 0.0, 0.46, 0.12, PX, 16)
	for s: float in [-1.0, 1.0]:
		B.bx(pt, F, -0.24, 0.24, s * 0.52 - 0.06, s * 0.52 + 0.06, 0.08, 0.58, PX, 0.04)
	var G := M.sub(F, Vector3(0, 0, 0.46), 0.0, 0.45 * K.R.ss(0.6, 1.0, up))
	B.bx(pt, G, -0.76, 0.76, -0.45, 0.45, -0.25, 0.25, PY, 0.07)
	B.bx(pt, G, 0.60, 0.80, -0.475, 0.475, -0.275, 0.275, PX, 0.07)
	pn(pt, G, [Vector3(-0.6, -0.34, 0.25), Vector3(0.5, -0.34, 0.25), Vector3(0.5, 0.34, 0.25), Vector3(-0.6, 0.34, 0.25)], UP, RF, 0.02)
	for i in 6:
		var m := Vector3(0.806, -0.28 + 0.28 * (i % 3), -0.12 + 0.24 * int(i / 3.0))
		B.disc(pt, G, m, Vector3(1, 0, 0), 0.10, HOLE, 9)
		B.disc(pt, G, m + Vector3(0.005, 0, 0), Vector3(1, 0, 0), 0.05, Color8(200, 44, 34), 7)

# ---------------------------------------------------------------- landing gear (Anvil strut, brace, torque link, pad, clamshell doors)
const GEAR := [[4.75, 1.0, 1.36, -0.30], [4.75, -1.0, 1.36, -0.30], [-4.30, 1.0, 1.64, 0.0], [-4.30, -1.0, 1.64, 0.0]]
const STOW := 2.0

static func _bay(front: bool, x: float, y: float) -> Vector3:      # skin the doors lie on
	if front:
		var a := oct(x, -22.5)
		var b := oct(x, -67.5)
		return Vector3(x, y, lerpf(b.z, a.z, (absf(y) - b.y) / (a.y - b.y)) - 0.012)
	return Vector3(x, y, -0.352 if x < -4.05 else lerpf(-0.352, -0.112, (x + 4.05) / 0.5))

static func leg(S, T, i: int, gd: float) -> void:
	var e: Array = GEAR[i]
	var front := i < 2
	var fe: float = e[0]
	var s: float = e[1]
	var pt := M.part(S, 1)
	var dirx := 1.0 if front else -1.0      # front legs fold forward, rear legs fold aft into the sponson
	var x0 := fe - (0.38 if front else 0.22) * dirx
	var x1 := fe + (2.30 if front else 2.10) * dirx
	var hw := 0.31 if not front else 0.42
	var rc: float = e[2] - (0.02 if front else 0.0)
	var open := clampf(gd / 0.18, 0.0, 1.0)
	for h: float in [-1.0, 1.0]:      # doors, hinged on their outer edges
		var hy := s * (rc + h * hw)
		var a := _bay(front, x0, hy)
		var b := _bay(front, x1, hy)
		var ma := _bay(front, x0, s * rc)
		var mb := _bay(front, x1, s * rc)
		if open <= 0.0:
			var q := [a, b, mb, ma]
			var n := nrm(q, Vector3(0, s * 0.3, -1))
			var t := pn(pt, T, q, n, PY, 0.025, 0.02, true, 0.3)
			rv(pt, T, t[0].lerp(t[3], 0.12), t[1].lerp(t[2], 0.12), n, 12)
			continue
		var d := (ma - a).normalized().slerp(Vector3(0, s * h * 0.12, -1).normalized(), open)
		var u := Vector3(dirx, 0, 0).cross(d).normalized() * 0.04
		if u.y * s * h < 0.0:
			u = -u
		var q := [a, b, b + d * hw, a + d * hw]
		M.prism(pt, T, q, u, K.HL)
		path(pt, T, inset(q, 0.06, 0.94, 0.15, 0.85).map(func(v): return v + u), u, true)
		K.strip(pt, T, q[3].lerp(q[0], 0.10) - u * 0.1, q[2].lerp(q[1], 0.10) - u * 0.1, 0.025, -u, 0.0)
		B.rod(pt, T, a.lerp(b, 0.7), a.lerp(b, 0.7) + d * hw * 0.6 - u * 2.0, 0.025, B.ST, 4)
	if open > 0.0:
		var w := [_bay(front, x0, s * (rc - hw)), _bay(front, x1, s * (rc - hw)), _bay(front, x1, s * (rc + hw)), _bay(front, x0, s * (rc + hw))]
		M.dpoly(pt, T, w.map(func(v): return v - Vector3(0, 0, 0.004)), HOLE, nrm(w, Vector3(0, 0, -1)))
	var t := 1.0 - gd
	if t >= 0.97:
		return
	var ease := t * t * (3.0 - 2.0 * t)
	var zg := -HB / U
	var aft := -dirx if front else 1.0
	var top := Vector3(fe, s * rc, e[3])
	var kd := Vector3(fe - 0.22 * dirx, s * (2.52 if front else 2.62), zg + 0.50)
	var ku := top + Vector3(STOW * dirx, 0.0, 0.02)
	var dir := (kd - top).normalized().slerp((ku - top).normalized(), ease)
	var kn := top + dir * lerpf(top.distance_to(kd), STOW, ease)
	var d := kn - top
	var dn := d.normalized()
	var hb := top + d * lerpf(0.62, 0.86, ease)
	B.rod(pt, T, top - Vector3(0.34, 0, 0), top + Vector3(0.34, 0, 0), 0.24, B.FR, 12)      # trunnion
	B.rod(pt, T, top, hb, 0.27, PY, 14)
	for k: Array in [[0.16, 0.24], [0.60, 0.68]]:
		B.rod(pt, T, top.lerp(hb, k[0]), top.lerp(hb, k[1]), 0.305, PX, 14)
	B.rod(pt, T, hb - dn * 0.12, hb + dn * 0.03, 0.31, B.ST, 14)
	B.rod(pt, T, hb, kn, 0.165, B.KN, 12)
	B.cable(pt, T, [top + Vector3(-0.1 * dirx, s * 0.28, -0.1), top.lerp(hb, 0.5) + Vector3(-0.1 * dirx, s * 0.31, 0), hb + Vector3(-0.1 * dirx, s * 0.27, 0.0)], 0.025, B.CB, 3)
	var fw := Vector3(-0.29 * dirx, 0, 0)
	var el := hb.lerp(kn, 0.5) + fw * 1.8
	_beam(pt, T, hb + fw * 0.9, el, 0.09, 0.12, PX)
	_beam(pt, T, el, kn + fw * 0.7 + Vector3(0, 0, 0.06), 0.09, 0.12, PX)
	B.rod(pt, T, el - Vector3(0, 0.08, 0), el + Vector3(0, 0.08, 0), 0.065, B.ST, 7)
	var bh := Vector3(fe + 0.12 * dirx, s * (rc - 0.36), float(e[3]) - 0.02)
	var bc := top + d * 0.42
	var bk := bh.lerp(bc, 0.5) + Vector3(0.22 * ease * dirx, 0, -0.20 * (1.0 - ease))
	_beam(pt, T, bh, bk, 0.13, 0.13, PX)
	_beam(pt, T, bk, bc, 0.13, 0.13, PX)
	B.rod(pt, T, bk - Vector3(0.10, 0, 0), bk + Vector3(0.10, 0, 0), 0.08, B.ST, 8)
	K.ram(pt, T, top + Vector3(1.0 * dirx, 0, -0.02 if not front else -0.18), top + d * 0.34, 0.07, 0.6)      # drag strut and retraction jack
	var pad := kn + Vector3(0, 0, -0.50 * (1.0 - 0.6 * ease))
	B.bx(pt, T, kn.x - 0.19, kn.x + 0.19, kn.y - 0.19, kn.y + 0.19, kn.z - 0.14, kn.z + 0.12, PX, 0.05)
	cyl(pt, T, pad, UP, 0.24, 0.24, 0.13, 0.50 * (1.0 - 0.6 * ease) - 0.08, B.ST, 12)
	var sc := lerpf(1.0, 0.55, ease)      # toes fold up when stowed
	cyl(pt, T, pad, UP, 0.70 * sc, 0.09, 0.50 * sc, 0.30, PY, 14)
	cyl(pt, T, pad, UP, 0.74 * sc, 0.0, 0.74 * sc, 0.09, K.RB, 14)
	for k in 7:
		var an := TAU * k / 7.0
		var o := Vector3(cos(an), sin(an), 0)
		B.rod(pt, T, pad + o * 0.22 * sc + UP * 0.33, pad + o * 0.60 * sc + UP * 0.17, 0.045, PX, 5)
	B.lamp(pt, T, hb + Vector3(0, s * 0.30, 0.30), Vector3(0, s, 0), 0.04, 1.8)

# ================================================================ from here on real metres
static func cabin(S, T, grip: float) -> void:
	var pt := M.part(S, 0)
	var xe := X0 * U
	var y := 2.00
	var xb := -2.95      # bulkhead between the tubes and the robots
	K.fc(pt, T, [Vector3(xb, -y, FLOOR), Vector3(xb, y, FLOOR), Vector3(xe, y, FLOOR), Vector3(xe, -y, FLOOR)], Vector3(-5, 0, 0), K.IN)
	K.fc(pt, T, [Vector3(xe, -y, FLOOR), Vector3(xe, y, FLOOR), Vector3(xe, y, HB - 0.02), Vector3(xe, -y, HB - 0.02)], Vector3(-5, 0, HB), PX)
	K.fc(pt, T, [Vector3(xb, -y, FLOOR), Vector3(xb, y, FLOOR), Vector3(xb, 1.5, HB + 2.55), Vector3(xb, -1.5, HB + 2.55)], Vector3(0, 0, HB + 1), K.IN)
	for i in 9:
		K.seam(pt, T, [Vector3(xe + 0.3 + i * 0.6, -0.9, FLOOR), Vector3(xe + 0.3 + i * 0.6, 0.9, FLOOR)], UP, Color8(84, 88, 97))
	for s: float in [-1.0, 1.0]:
		K.strip(pt, T, Vector3(xb, s * 0.98, FLOOR + 0.002), Vector3(xe + 0.1, s * 0.98, FLOOR + 0.002), 0.045, UP, 0.07)
		K.strip(pt, T, Vector3(xb, s * 1.62, HB + 2.32), Vector3(xe + 0.1, s * 1.62, HB + 2.32), 0.05, Vector3(0, -s, 0), 0.0)
		for i in 6:
			B.bx(pt, T, xb - 0.18 - i * 0.98, xb - 0.10 - i * 0.98, minf(s * 1.72, s * 1.92), maxf(s * 1.72, s * 1.92), FLOOR, HB + 2.2, PX, 0.01)
	for i in 12:
		var X := rack(i)
		K.rack(S, B.fx(T, X.origin, X.basis.x, UP), grip)

## Machinery space between the robots and the forward body; drawn only in the cutaway.
static func machinery(S, T) -> void:
	var pt := M.part(S, 0)
	B.bx(pt, T, X0 * U, 4.2, -2.02, 2.02, FLOOR - 0.36, FLOOR - 0.01, PX, 0.02)      # deck edge
	K.fc(pt, T, [Vector3(-2.95, -2.0, FLOOR), Vector3(-2.95, 2.0, FLOOR), Vector3(4.2, 2.0, FLOOR), Vector3(4.2, -2.0, FLOOR)], Vector3(0, 0, 0), K.IN)
	B.bx(pt, T, -3.02, -2.90, -1.95, 1.95, FLOOR, HB + 2.30, PX, 0.02)      # bulkhead
	for i in 3:      # power cells along the far wall
		var x := -2.3 + i * 1.02
		B.bx(pt, T, x, x + 0.90, -1.75, -0.95, FLOOR, FLOOR + 1.75, PY, 0.08)
		pn(pt, T, [Vector3(x + 0.08, -0.95, FLOOR + 0.2), Vector3(x + 0.82, -0.95, FLOOR + 0.2), Vector3(x + 0.82, -0.95, FLOOR + 1.6), Vector3(x + 0.08, -0.95, FLOOR + 1.6)], Vector3(0, 1, 0), PX, 0.03, 0.04)
		K.strip(pt, T, Vector3(x + 0.45, -0.915, FLOOR + 0.45), Vector3(x + 0.45, -0.915, FLOOR + 1.35), 0.06, Vector3(0, 1, 0), 0.10)
		cyl(pt, T, Vector3(x + 0.45, 0.75, FLOOR), UP, 0.36, 0.0, 0.36, 0.95, PX, 14)      # coolant and drop-charge bottles
		cyl(pt, T, Vector3(x + 0.45, 0.75, FLOOR), UP, 0.36, 0.95, 0.16, 1.18, B.ST, 14)
		B.cable(pt, T, [Vector3(x + 0.45, 0.75, FLOOR + 1.18), Vector3(x + 0.45, 0.3, FLOOR + 1.6), Vector3(x + 0.45, -0.95, FLOOR + 1.5)], 0.05, B.FR)
	for i in 2:      # missile and shell drums for the launchers and the turrets
		var x := 1.5 + i * 1.35
		cyl(pt, T, Vector3(x, -0.9, FLOOR + 0.80), Vector3(0, 1, 0), 0.62, -0.7, 0.62, 0.9, PX, 18)
		B.disc(pt, T, Vector3(x, 0.004, FLOOR + 0.80), Vector3(0, 1, 0), 0.40, HOLE, 16)
		for k in 6:
			B.disc(pt, T, Vector3(x + 0.27 * cos(TAU * k / 6.0), 0.01, FLOOR + 0.80 + 0.27 * sin(TAU * k / 6.0)), Vector3(0, 1, 0), 0.075, Color8(150, 60, 44), 8)
		B.bx(pt, T, x - 0.5, x + 0.5, -1.5, -0.1, FLOOR, FLOOR + 0.24, B.FR, 0.04)

## Launch tube i: collar under the belly, four claws, red ring, guide rails; black mouth when the pod is gone.
static func tube(S, T, i: int, drop: float) -> void:
	var pt := M.part(S, 1)
	var c := Vector3(TUBE[i].x, TUBE[i].y, HB)
	var ro := PODR + 0.22      # collar outside, mouth, claw hinge
	var ri := PODR + 0.05
	var rh := PODR + 0.17
	var open := clampf(drop / 0.12, 0.0, 1.0)
	K.ring(pt, T, c, UP, ro - 0.05, -0.26, ro, -0.08, PX, false, 24)
	K.ring(pt, T, c, UP, ro, -0.08, ro, 0.02, PY, false, 24)
	K.ring(pt, T, c, -UP, ro - 0.05, 0.26, ri, 0.26, B.KN, false, 24, {"dt": -1})
	K.ring(pt, T, c, UP, ri, -0.26, ri, 0.0, B.FR, true, 24)
	M.dpoly(pt, T, _disc(c - UP * 0.002, ri, 24), HOLE, -UP)
	for k in 24:
		var an := TAU * (k + 0.5) / 24.0
		var n := Vector3(cos(an), sin(an), 0.24).normalized()
		if k % 6 in [1, 2, 3, 4]:
			var a0 := an - 0.085
			var a1 := an + 0.085
			K.strip(pt, T, c + Vector3(cos(a0) * (ro - 0.025), sin(a0) * (ro - 0.025), -0.16), c + Vector3(cos(a1) * (ro - 0.025), sin(a1) * (ro - 0.025), -0.16), 0.05, n, 0.10)
	if true:      # every pod hangs from a drum housing on the hull sides: breech cover on top, braced to the wall
		var s := signf(c.y)
		var up := 0.46
		K.ring(pt, T, c, UP, ro, 0.02, ro, up - 0.10, K.HL, false, 24, {"edge": true})
		K.ring(pt, T, c, UP, ro + 0.035, 0.16, ro + 0.035, 0.25, PX, false, 24)
		K.ring(pt, T, c, UP, ro + 0.035, 0.25, ro, 0.25, PX, false, 24)
		K.ring(pt, T, c, UP, ro, up - 0.10, ro - 0.14, up, RF, false, 24)
		M.face(pt, T, _disc(c + UP * up, ro - 0.14, 24), c, PY, {"edge": false})
		B.disc(pt, T, c + UP * (up + 0.004), UP, ro - 0.27, HOLE, 24)
		cyl(pt, T, c, UP, ro - 0.33, up - 0.02, ro - 0.39, up + 0.09, RF, 24)
		for k in 8:
			var an := TAU * (k + 0.5) / 8.0
			B.bx(pt, M.sub(T, c + Vector3(cos(an) * (ro - 0.26), sin(an) * (ro - 0.26), up), an), -0.08, 0.07, -0.05, 0.05, 0.0, 0.10, B.ST, 0.02)
		sm(pt, T, c + Vector3(-0.38, 0, up + 0.092), c + Vector3(0.38, 0, up + 0.092), UP, 0.05)
		sm(pt, T, c + Vector3(0, -0.38, up + 0.092), c + Vector3(0, 0.38, up + 0.092), UP, 0.05)
		B.lamp(pt, T, c + UP * (up + 0.092), UP, 0.07, 2.0)
		for k in 9:
			var an := (float(k) - 4.0) * 0.36 + s * PI / 2.0
			var n := Vector3(cos(an), sin(an), 0)
			var v := Vector3(-n.y, n.x, 0)
			var o := c + n * (ro - 0.005)
			if k % 2 == 0:
				pn(pt, T, [o - v * 0.12 + UP * 0.03, o + v * 0.12 + UP * 0.03, o + v * 0.12 + UP * 0.14, o - v * 0.12 + UP * 0.14], n, PX, 0.03, 0.02, false)
			else:
				rv(pt, T, o - v * 0.11 + UP * 0.31, o + v * 0.11 + UP * 0.31, n, 4, 0.024)
		for e: float in [-1.0, 1.0]:
			_beam(pt, T, Vector3(c.x + e * 0.55, s * 1.95, HB + 1.02), Vector3(c.x + e * 0.52, s * (ROWY + 0.5), HB + up - 0.04), 0.12, 0.10, PX)
	for k in 4:      # claws: hinge on the collar, fingers close on the pod's shoulder band
		var an := PI / 4.0 + PI / 2.0 * k
		var F := M.sub(T, c + Vector3(cos(an) * rh, sin(an) * rh, -0.16), an, open * 0.45)
		B.rod(pt, F, Vector3(0, -0.14, 0), Vector3(0, 0.14, 0), 0.065, B.ST, 9)
		B.bx(pt, F, -0.07, 0.05, -0.09, 0.09, -0.62, 0.03, PX, 0.03)
		B.bx(pt, F, -0.155, -0.02, -0.12, 0.12, -0.67, -0.50, PY, 0.03)
		K.strip(pt, F, Vector3(0.052, 0, -0.50), Vector3(0.052, 0, -0.14), 0.035, Vector3(1, 0, 0), 0.05)
		K.ram(pt, T, c + Vector3(cos(an + 0.16) * (rh + 0.02), sin(an + 0.16) * (rh + 0.02), -0.05), B.bp(F, Vector3(0.03, 0.11, -0.34)), 0.035, 0.24)

## THE POD. Swap this one function for the real two-robot pod; it must fit the frame of pod_slot().
static func draw_pod(S, T, i: int, drop: float) -> void:
	var n0: int = S.size()
	stand_in(S, T, clampf((drop - 0.12) / 0.2, 0.0, 1.0))
	K.move(S, n0, pod_slot(i, drop))

## Plain stand-in for the two-robot pod, always PODL x PODR, burnt nose, two long door leaves, folded grid fins, brake jets.
const ZS := PODL / 4.40
const RS := PODR / 0.95
static func stand_in(S, T, fire: float) -> void:
	var pt := M.part(S, 1)
	var N := 16
	var ring := func(z0: float, r0: float, z1: float, r1: float, rp: Array) -> void: cyl(pt, T, Vector3.ZERO, UP, r0 * RS, z0 * ZS, r1 * RS, z1 * ZS, rp, N, {"caps": false})
	ring.call(0.0, 0.08, 0.22, 0.40, K.SC)
	ring.call(0.22, 0.40, 0.58, 0.68, K.SC)
	ring.call(0.58, 0.68, 1.02, 0.87, K.SC)
	ring.call(1.02, 0.87, 1.10, 0.95, PX)
	ring.call(1.10, 0.95, 1.26, 0.95, PX)
	ring.call(1.26, 0.90, 3.10, 0.90, PODK)
	ring.call(3.10, 0.95, 3.24, 0.95, PX)
	ring.call(3.24, 0.90, 3.90, 0.80, PY)
	ring.call(3.90, 0.80, 4.16, 0.56, PX)
	cyl(pt, T, Vector3.ZERO, UP, 0.50 * RS, 4.16 * ZS, 0.44 * RS, 4.40 * ZS, B.FR, 12)
	var P := func(a: float, r: float, z: float) -> Vector3: return Vector3(cos(a) * r * RS, sin(a) * r * RS, z * ZS)
	for k in N:      # heat tiles on the nose
		var a := TAU * k / N
		var n := Vector3(cos(a), sin(a), -0.8).normalized()
		K.seam(pt, T, [P.call(a, 0.40, 0.22), P.call(a, 0.68, 0.58)], n, Color8(18, 14, 13))
		if k % 2 == 0:
			K.seam(pt, T, [P.call(a, 0.68, 0.58), P.call(a, 0.87, 1.02)], n, Color8(18, 14, 13))
	for k in 8:      # two door leaves of four plates each
		var a := TAU * (k + 0.5) / 8.0
		var n := Vector3(cos(a), sin(a), 0)
		var r := 0.90
		var w := 0.30
		for e: Array in [[1.34, 2.16], [2.24, 3.02]]:
			var t := pn(pt, T, [P.call(a - w, r, e[0]), P.call(a + w, r, e[0]), P.call(a + w, r, e[1]), P.call(a - w, r, e[1])], n, PX if (k + int(e[0])) % 2 == 0 else PY, 0.045, 0.03, true, 0.35)
			if e[0] == 2.24 and k % 2 == 0:
				K.strip(pt, T, t[0].lerp(t[1], 0.5).lerp(t[3], 0.15), t[0].lerp(t[1], 0.5).lerp(t[3], 0.85), 0.05, n, 0.12)
	for k in 4:      # grid fins folded against the shoulder, brake jets between them
		var a := TAU * k / 4.0
		var n := Vector3(cos(a), sin(a), 0.15).normalized()
		louvre(pt, T, [P.call(a - 0.30, 0.90, 3.30), P.call(a + 0.30, 0.90, 3.30), P.call(a + 0.30, 0.83, 3.84), P.call(a - 0.30, 0.83, 3.84)], n, 5)
		var b := a + PI / 4.0
		var m: Vector3 = P.call(b, 0.80, 3.62)
		var d := Vector3(cos(b) * 0.6, sin(b) * 0.6, -0.75)
		B.rod(pt, T, m, m + d.normalized() * 0.14, 0.065, B.ST, 9, 0.09)
		B.disc(pt, T, m + d.normalized() * 0.143, d.normalized(), 0.07, HOLE.lerp(Color8(255, 150, 90), fire), 9)
