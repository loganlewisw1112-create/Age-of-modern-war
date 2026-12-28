extends RefCounted
## Blackline ground assault transport: low, wide six-wheeler, unmanned, six robots seated in two files that all face the ramp.
## Wheels, not tracks: hub motors on airless tyres are far quieter than track links, keep rolling with tyres shot through, and leave the
## middle of the hull free for two side doors. Trailing arms with gas struts give each wheel its own visible travel.
## V.build(S, T, {ramp, side, turret_up, turret_yaw, turret_pitch, recoil, roll, steer, bump, heave, pitch, lean, lit, grip, X}); all optional.
##   roll   wheel angle in rad (distance / WR)      bump   ground height under each wheel, m: [L1, L2, L3, R1, R2, R3] (1 = front)
##   steer  up to 0.26 rad; the rear axle counter-steers    bump works from -0.20 to 0.20
##   heave / pitch / lean   hull movement; wheels stay on the ground     recoil 0..1 barrel pushed back
##   V.seat(i)  Transform3D for robot i (0-2 left file rear to front, 3-5 right); pose V.seat_pose()
##   V.muzzle(p)  {"p","x"} of the gun for shots and flashes      V.ramp_point(u, y)
const K = preload("veh_kit.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")
const R = preload("rig.gd")

const DEF := {"ramp": 0.0, "side": 0.0, "turret_up": 1.0, "turret_yaw": 0.0, "turret_pitch": 0.0, "recoil": 0.0, "roll": 0.0, "steer": 0.0,
	"bump": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "heave": 0.0, "pitch": 0.0, "lean": 0.0, "lit": 1.0, "grip": 1.0, "X": Transform3D.IDENTITY}
const WR := 0.62                             # wheel radius
const WX := [2.30, -0.95, -2.42]             # axles
const WY := 1.38
const FLOOR := 0.55
const HINGE := Vector3(-3.30, 0, 0.55)
const RL := 1.58
const SHUT := 1.484                          # rad above "forward" when closed: leans in a little
const TUR := Vector3(1.38, 0, 2.18)
const DROP := 0.50                           # turret travel
const AY := 1.02                             # hull wall behind the wheels
# upper body profile (y, z)
const LO := Vector2(1.02, 0.60)
const CH := Vector2(1.62, 1.50)
const RF := Vector2(1.18, 2.18)

static func p3(x: float, s: float, q: Vector2) -> Vector3:
	return Vector3(x, s * q.x, q.y)

static func seat(i: int) -> Transform3D:
	return K.at(Vector3(-2.42 + 0.84 * (i % 3), (-1.0 if i < 3 else 1.0) * 0.46, FLOOR), PI)

## Seated in the rack, bent low, rifle upright between the knees.
static func seat_pose(sway := 0.0) -> Dictionary:
	return R.full({"pel": Vector3(-0.10, 0, 0.44), "ppitch": 0.05, "cpitch": -0.10, "hpitch": -0.04 + sway, "fl": Vector3(0.32, -0.17, 0.02), "fr": Vector3(0.32, 0.17, 0.02),
		"flyaw": -0.10, "fryaw": 0.10, "kl": Vector3(0.7, -0.15, 0.7), "kr": Vector3(0.7, 0.15, 0.7), "rp": Vector3(0.335, 0.11, 0.40), "rd": Vector3(-0.09, -0.06, 1.0), "ru": Vector3(0.85, 0.5, 0.08), "lgrip": 0.62,
		"polel": Vector3(-0.3, -0.9, -0.4), "poler": Vector3(-0.4, 0.9, -0.4), "cl": "flat", "cr": "flat"})

static func ramp_dir(ramp: float) -> Vector3:
	var a := lerpf(SHUT, PI + asin(FLOOR / RL), ramp)
	return Vector3(cos(a), 0, sin(a))

static func ramp_point(u: float, y := 0.0, ramp := 1.0) -> Vector3:
	return HINGE + ramp_dir(ramp) * RL * u + Vector3(0, y, 0)

static func body(p: Dictionary) -> Transform3D:      # hull movement about its centre at wheel height
	var b := Basis(Vector3(0, 1, 0), -float(p.pitch)) * Basis(Vector3(1, 0, 0), float(p.lean))
	var c := Vector3(-0.4, 0, WR)
	return (p.X as Transform3D) * Transform3D(b, c - b * c + Vector3(0, 0, float(p.heave)))

static func muzzle(p0 := {}) -> Dictionary:
	var p: Dictionary = p0.merged(DEF)
	var X := body(p) * _gun_x(p)
	return {"p": X * Vector3(2.27 - 0.16 * float(p.recoil), 0, 0.0), "x": X.basis * Vector3(1, 0, 0), "port": X * Vector3(-0.05, 0.36, 0.0), "y": X.basis * Vector3(0, 1, 0)}

static func _gun_x(p: Dictionary) -> Transform3D:
	var o := TUR + Vector3(0, 0, -DROP * (1.0 - float(p.turret_up)))
	return Transform3D(Basis(K.Z, float(p.turret_yaw)), o) * Transform3D(Basis(Vector3(0, 1, 0), -float(p.turret_pitch)), Vector3(0.06, 0, 0.32))

static func build(S: Array, T: Dictionary, p0 := {}) -> void:
	var p: Dictionary = p0.merged(DEF)
	var n0 := S.size()
	B.rng.seed = 91
	B.lit = float(p.lit)
	inside(S, T, float(p.grip))
	nose(S, T)
	for s: float in [-1.0, 1.0]:
		flank(S, T, s)
		blades(S, T, s)
		pod(S, T, s)
		side_door(S, T, s, float(p.side))
	rear(S, T, float(p.ramp))
	top(S, T)
	turret(S, T, p)
	for i in 6:
		wheel(S, T, i, p)
	K.move(S, n0, body(p))

# ---------------------------------------------------------------- hull
static func nose(S, T) -> void:
	var pt := M.part(S, 1)
	var ref := Vector3(1.6, 0, 1.3)
	var r := func(s: float) -> Vector3: return p3(1.95, s, RF)
	var n := func(s: float) -> Vector3: return Vector3(3.46, s * 0.60, 1.30)
	var l := func(s: float) -> Vector3: return Vector3(3.02, s * 0.60, 0.60)
	var c := func(s: float) -> Vector3: return Vector3(2.66, s * 1.50, 1.44)
	K.fc(pt, T, [r.call(-1), r.call(1), n.call(1), n.call(-1)], ref, K.HL)
	K.fc(pt, T, [n.call(-1), n.call(1), l.call(1), l.call(-1)], ref, B.PL)
	K.fc(pt, T, [l.call(-1), l.call(1), Vector3(2.6, 0.7, 0.48), Vector3(2.6, -0.7, 0.48)], ref, B.FR)
	var ng := Vector3(0.90, 0, 1.57).normalized()
	for s: float in [-1.0, 1.0]:
		K.fc(pt, T, [r.call(s), p3(1.95, s, CH), c.call(s)], ref, K.HL)
		K.fc(pt, T, [r.call(s), c.call(s), n.call(s)], ref, K.HL)
		K.fc(pt, T, [n.call(s), c.call(s), Vector3(2.66, s * AY, 1.42), l.call(s)], ref, B.PL)
		K.fc(pt, T, [p3(1.95, s, CH), c.call(s), c.call(s) - Vector3(0, s * 0.02, 0.07), p3(1.95, s, CH) - Vector3(0, s * 0.02, 0.07)], ref, B.PH)      # fender lip
		# glacis armour with the barrel trough between the plates
		var g := func(u: float, y: float) -> Vector3: return Vector3(lerpf(1.95, 3.52, u), s * y * lerpf(1.18, 0.98, u), lerpf(2.18, 1.27, u))
		var t := K.pl(pt, T, [g.call(0.05, 0.15), g.call(0.03, 0.92), g.call(0.26, 0.93), g.call(0.44, 0.52), g.call(0.44, 0.15)], ng, 0.055, 0.04, B.PH, 0.35)
		K.seam(pt, T, [t[0].lerp(t[4], 0.55), t[1].lerp(t[2], 0.62)], ng)
		K.vent(pt, T, g.call(0.18, 0.52) + ng * 0.055, Vector3(0, s * 0.22, 0), Vector3(0.10, 0, -0.058), ng, 5)
		jaw(S, T, s)
		K.pl(pt, T, [Vector3(2.76, s * 0.03, 1.710) , Vector3(2.76, s * 0.42, 1.710), Vector3(3.22, s * 0.46, 1.443), Vector3(3.36, s * 0.34, 1.362), Vector3(3.36, s * 0.03, 1.362)].map(func(v): return Vector3(v.x, v.y, 2.18 - (v.x - 1.95) * 0.88 / 1.51)), Vector3(0.503, 0, 0.864), 0.045, 0.035, B.PL, 0.4)
		# cheek plate
		var nc: Vector3 = (p3(1.95, s, CH) - r.call(s)).cross(c.call(s) - r.call(s)).normalized()
		nc = nc if nc.y * s > 0.0 else -nc
		var q := func(u: float, v: float) -> Vector3: return p3(1.95, s, CH).lerp(r.call(s), v).lerp(c.call(s), u)
		K.pl(pt, T, [q.call(0.06, 0.16), q.call(0.06, 0.86), q.call(0.46, 0.86), q.call(0.56, 0.18)], nc, 0.035, 0.03, B.PL, 0.35)
	K.vent(pt, T, Vector3(3.28, 0, 0.945), Vector3(0, 0.40, 0), Vector3(0.12, 0, 0.165), Vector3(0.67, 0, -0.5).normalized(), 5)
	# the eye, left of centre in a hooded housing on the nose edge
	B.bx(pt, T, 3.24, 3.66, -0.36, -0.08, 1.08, 1.38, B.PH, 0.05)
	B.bx(pt, T, 3.20, 3.74, -0.38, -0.06, 1.37, 1.42, B.PL, 0.02)
	B.lamp(pt, T, Vector3(3.66, -0.22, 1.23), Vector3(1, 0, 0), 0.078, 2.4)

## Armoured jaw: a long blade each side of the recessed snout, slanted light slit on top. The pair ram and shield the front wheels.
static func jaw(S, T, s: float) -> void:
	var pt := M.part(S, 2)
	var a := Vector3(2.50, s * 0.60, 1.98)        # inner top, on the glacis
	var b := Vector3(2.56, s * 1.68, 1.57)        # outer shoulder
	var t := Vector3(4.05, s * 0.84, 0.96)        # tip
	var t2 := Vector3(3.92, s * 0.98, 0.94)
	var i := Vector3(3.44, s * 0.52, 0.80)
	var i2 := Vector3(2.92, s * 0.52, 1.48)
	var o := Vector3(3.04, s * 1.12, 0.62)
	var h := Vector3(2.98, s * 1.52, 1.24)
	var ref := Vector3(2.95, s * 0.95, 1.20)
	K.fc(pt, T, [a, b, t2], ref, K.HL)
	K.fc(pt, T, [a, t2, t], ref, K.HL)
	K.fc(pt, T, [a, t, i, i2], ref, B.PL)
	K.fc(pt, T, [b, t2, h], ref, B.PL)
	K.fc(pt, T, [h, t2, o], ref, B.PL)
	K.fc(pt, T, [t, t2, o, i], ref, B.PH)
	var n := (b - a).cross(t2 - a).normalized()
	n = n if n.z > 0.0 else -n
	var g := func(u: float, v: float) -> Vector3: return a.lerp(b, v).lerp(t2, u)
	var e := K.pl(pt, T, [g.call(0.05, 0.10), g.call(0.05, 0.92), g.call(0.34, 0.92), g.call(0.42, 0.12)], n, 0.04, 0.035, B.PL, 0.35)
	K.bolt(pt, T, e[1].lerp(e[3], 0.5), n, 0.022)
	var c := K.pl(pt, T, [g.call(0.45, 0.06), g.call(0.37, 0.96), g.call(0.70, 0.96), g.call(0.74, 0.06)], n, 0.05, 0.03, B.FR, 0.4, false)
	var m: Vector3 = (c[0] + c[1] + c[2] + c[3]) * 0.25
	K.mark(pt, T, c.map(func(v): return m + (v - m) * 0.88), n, Color8(8, 8, 11))
	K.strip(pt, T, c[0].lerp(c[3], 0.52).lerp(m, 0.12) + n * 0.008, c[1].lerp(c[2], 0.42).lerp(m, 0.14) + n * 0.008, 0.045, n)
	K.pl(pt, T, [g.call(0.77, 0.10), g.call(0.77, 0.90), g.call(0.97, 0.90), g.call(0.97, 0.10)], n, 0.03, 0.02, B.PH, 0.5, false)
	K.wear(pt, T, [a, t, t2, b], n, 0.35, false)
	B.rod(pt, T, i + Vector3(0.02, s * 0.10, -0.02), i + Vector3(0.02, s * 0.24, -0.02), 0.045, B.ST, 8)      # tow shackle

## Fender blades: armour wings over the wheels, sawtooth behind, same edge language as the dropship's lift units.
static func blades(S, T, s: float) -> void:
	for q: Array in [[[2.75, 1.52, 1.62], [2.45, 1.60, 1.74], [1.66, 1.62, 1.86], [1.30, 1.62, 1.82], [1.50, 1.62, 1.66]], [[0.02, 1.62, 1.64], [-0.42, 1.62, 1.84], [-2.95, 1.62, 1.86], [-3.62, 1.52, 1.72], [-3.22, 1.50, 1.56]]]:
		var pt := M.part(S, 2)
		for i in q.size() - 1:
			var a: Array = q[i]
			var b: Array = q[i + 1]
			var o := [Vector3(a[0], s * a[1], 1.515), Vector3(b[0], s * b[1], 1.515), Vector3(b[0], s * b[2], 1.44), Vector3(a[0], s * a[2], 1.44)]
			var d := Vector3(0, 0, -0.05)
			var mid: Vector3 = (o[0] + o[1] + o[2] + o[3]) * 0.25 + d * 0.5
			K.fc(pt, T, o, mid - Vector3(0, 0, 1), B.PL)
			K.fc(pt, T, o.map(func(v): return v + d), mid + Vector3(0, 0, 1), B.FR)
			K.fc(pt, T, [o[2], o[3], o[3] + d, o[2] + d], mid, B.PH)
			K.wear(pt, T, [o[3], o[2]], K.Z, 0.45, false)
			if a[0] - b[0] > 0.8:
				for w: float in [0.12, 0.5, 0.88]:
					K.bolt(pt, T, o[0].lerp(o[1], w).lerp(o[3].lerp(o[2], w), 0.5), Vector3(0, s * 0.3, 1).normalized())
		var z: Array = q[-1]
		var y: Array = q[-2]
		K.fc(pt, T, [Vector3(z[0], s * z[1], 1.515), Vector3(z[0], s * z[2], 1.44), Vector3(z[0], s * z[2], 1.39), Vector3(z[0], s * z[1], 1.465)], Vector3(z[0] + 0.5, s * z[1], 1.45), B.PH)
		if y[0] < -3.0:
			K.strip(pt, T, Vector3(-3.05, s * 1.76, 1.452), Vector3(-3.46, s * 1.68, 1.462), 0.022, Vector3(0, s * 0.3, 1).normalized(), 0.08)

## Power pods along the rear roof edges: cooler intakes in front, slatted outlets behind.
static func pod(S, T, s: float) -> void:
	var pt := M.part(S, 2)
	var z := RF.y
	var y0 := s * 0.92
	var y1 := s * 1.20
	var h := 0.27
	var fr := [Vector3(-0.42, y0, z), Vector3(-0.60, y1, z), Vector3(-0.98, s * 1.12, z + h), Vector3(-0.84, s * 0.95, z + h)]
	var bk := [Vector3(-3.10, y0, z), Vector3(-3.10, y1, z), Vector3(-3.30, s * 1.12, z + h * 0.92), Vector3(-3.30, s * 0.95, z + h * 0.92)]
	var c := Vector3(-2.0, s * 1.05, z + 0.1)
	for k in 4:
		K.fc(pt, T, [fr[k], fr[(k + 1) % 4], bk[(k + 1) % 4], bk[k]], c, B.PL)
	K.fc(pt, T, fr, c, B.PH)
	K.fc(pt, T, bk, c, B.PH)
	for e: Array in [[fr, 1.0], [bk, -1.0]]:
		var q: Array = e[0]
		var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
		n = n if n.x * float(e[1]) > 0.0 else -n
		var m: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		var i: Array = q.map(func(v): return m + (v - m) * 0.78)
		K.mark(pt, T, i, n, Color8(6, 6, 8))
		for k in 3:
			K.seam(pt, T, [i[0].lerp(i[3], 0.25 * (k + 1)) + n * 0.01, i[1].lerp(i[2], 0.25 * (k + 1)) + n * 0.01], n, Color8(72, 76, 84))
	var no := Vector3(0, s * h, (1.20 - 1.12)).normalized()
	for x: float in [-1.35, -2.25]:
		K.vent(pt, T, Vector3(x, s * 1.165, z + h * 0.45), Vector3(0.28, 0, 0), Vector3(0, -s * 0.022, 0.075), no, 4)
	K.pl(pt, T, [Vector3(-1.10, s * 0.965, z + h), Vector3(-1.10, s * 1.105, z + h), Vector3(-2.60, s * 1.105, z + h * 0.94), Vector3(-2.60, s * 0.965, z + h * 0.94)], K.Z, 0.02, 0.02, B.PH, 0.4, false)
	K.wear(pt, T, [fr[2], bk[2]], K.Z, 0.4, false)

static func _nm(a: Vector2, b: Vector2, s: float) -> Vector3:      # outward normal of the facet a (low) -> b (high)
	return Vector3(0, s * (b.y - a.y), a.x - b.x).normalized()

const D0 := 0.02                             # side door from x D0 to D1
const D1 := 1.12

static func flank(S, T, s: float) -> void:
	var pt := M.part(S, 1)
	var ref := Vector3(-0.6, 0, 1.4)
	var into := Vector3(0, -s * 0.06, 0)
	var back := func(q: Vector2) -> Vector3: return p3(HINGE.x + (q.y - 0.55) * 0.087, s, q)
	# upper facet, split by the door
	K.shell(pt, T, [p3(1.95, s, CH), p3(1.95, s, RF), p3(D1, s, RF), p3(D1, s, CH)], into, K.HL, K.IN)
	K.shell(pt, T, [p3(D0, s, CH), p3(D0, s, RF), back.call(RF), back.call(CH)], into, K.HL, K.IN)
	# lower facet between the wheel arches, split by the door
	K.shell(pt, T, [p3(1.52, s, LO), p3(1.66, s, CH), p3(D1, s, CH), p3(D1, s, LO)], into, B.PL, K.IN)
	K.shell(pt, T, [p3(D0, s, LO), p3(D0, s, CH), p3(-0.20, s, CH), p3(-0.12, s, LO)], into, B.PL, K.IN)
	K.fc(pt, T, [p3(1.52, s, LO), p3(-0.12, s, LO), Vector3(-0.12, s * 0.62, 0.46), Vector3(1.52, s * 0.62, 0.46)], ref, B.FR)
	B.rod(pt, T, p3(1.50, s, LO), p3(-0.12, s, LO), 0.035, B.PH, 6)
	# arches: inner wall, end walls, fender lip
	for a: Array in [[2.98, 1.55], [-0.15, -3.28]]:
		M.face(pt, T, [Vector3(a[0], s * AY, 0.46), Vector3(a[0], s * AY, 1.44), Vector3(a[1], s * AY, 1.44), Vector3(a[1], s * AY, 0.46)], ref, B.FR)
		M.face(pt, T, [Vector3(a[0], s * AY, 1.44), Vector3(a[0], s * 1.60, 1.44), Vector3(a[1], s * 1.60, 1.44), Vector3(a[1], s * AY, 1.44)], Vector3(0, 0, 3), B.CB)
	K.fc(pt, T, [p3(1.52, s, LO), p3(1.66, s, CH), Vector3(1.60, s * AY, 1.44), Vector3(1.52, s * AY, 0.60)], Vector3(0.7, s * 1.2, 1.2), B.PL)
	K.fc(pt, T, [p3(-0.12, s, LO), p3(-0.20, s, CH), Vector3(-0.16, s * AY, 1.44), Vector3(-0.12, s * AY, 0.60)], Vector3(0.7, s * 1.2, 1.2), B.PL)
	K.fc(pt, T, [p3(-0.20, s, CH), back.call(CH), back.call(CH) - Vector3(0, s * 0.02, 0.07), p3(-0.20, s, CH) - Vector3(0, s * 0.02, 0.07)], ref, B.PH)
	K.wear(pt, T, [p3(-0.2, s, CH), back.call(CH)], Vector3(0, s, 0), 0.35, false)
	# stepped armour tiles on the upper facet
	var n := _nm(CH, RF, s)
	var f := func(x: float, w: float) -> Vector3: return p3(x, s, CH.lerp(RF, w))
	for q: Array in [[1.88, 1.20, 0.0], [-0.08, -1.02, 0.12], [-1.10, -2.06, 0.12], [-2.14, -3.02, 0.12]]:
		var t := K.pl(pt, T, [f.call(q[0], 0.08), f.call(q[0], 0.90), f.call(q[1] + q[2], 0.90), f.call(q[1], 0.56), f.call(q[1], 0.08)], n, 0.045, 0.035, B.PL, 0.35)
		K.seam(pt, T, [t[0].lerp(t[1], 0.42), t[4].lerp(t[3], 0.72)], n)
	K.strip(pt, T, f.call(-1.20, 0.24) + n * 0.045, f.call(-1.85, 0.24) + n * 0.045, 0.020, n, 0.07)
	K.vent(pt, T, f.call(-2.52, 0.62) + n * 0.045, Vector3(0.24, 0, 0), Vector3(0, -s * 0.045, 0.07), n, 4)
	# door frame lip
	for x: float in [D0, D1]:
		var e := signf(x - 0.5) * 0.05
		for q: Array in [[LO, CH], [CH, RF]]:
			K.fc(pt, T, [p3(x, s, q[0]) + Vector3(0, s * 0.004, 0), p3(x, s, q[1]) + Vector3(0, s * 0.004, 0), p3(x + e, s, q[1]) + Vector3(0, s * 0.004, 0), p3(x + e, s, q[0]) + Vector3(0, s * 0.004, 0)], ref, B.PH)

## Side exit: the upper leaf swings up like a wing on the roof edge, the lower one drops and becomes the step.
static func side_door(S, T, s: float, side: float) -> void:
	var pt := M.part(S, 2)
	var x0 := D0 + 0.012
	var x1 := D1 - 0.012
	# upper leaf about the roof edge
	var a := smoothstep(0.0, 0.75, side) * 2.35
	var F := M.sub(T, Vector3(0, s * RF.x, RF.y + 0.02), 0.0, 0.0, s * a)
	var u := func(x: float, w: float, h := 0.0) -> Vector3:
		var q := CH.lerp(RF, w)
		return Vector3(x, s * (q.x - RF.x), q.y - RF.y - 0.02) + _nm(CH, RF, s) * h
	var n := _nm(CH, RF, s)
	K.shell(pt, F, [u.call(x0, 0.0), u.call(x0, 0.97), u.call(x1, 0.97), u.call(x1, 0.0)], n * -0.06, K.HL, B.FR)
	var t := K.pl(pt, F, [u.call(x0 + 0.08, 0.10), u.call(x0 + 0.08, 0.60), u.call(x0 + 0.24, 0.88), u.call(x1 - 0.08, 0.88), u.call(x1 - 0.08, 0.10)], n, 0.045, 0.035, B.PL, 0.35)
	K.seam(pt, F, [t[0].lerp(t[1], 0.7), t[4].lerp(t[3], 0.44)], n)
	K.pl(pt, F, [u.call(x0 + 0.10, 0.14, -0.06), u.call(x0 + 0.10, 0.84, -0.06), u.call(x1 - 0.10, 0.84, -0.06), u.call(x1 - 0.10, 0.14, -0.06)], -n, 0.02, 0.03, B.PL, 0.2)
	K.hinge(pt, T, Vector3(x0 + 0.04, s * RF.x, RF.y + 0.02), Vector3(x1 - 0.04, s * RF.x, RF.y + 0.02), 0.035, 7)
	if side > 0.02:
		for x: float in [x0 + 0.05, x1 - 0.05]:
			K.ram(pt, T, Vector3(x, s * (RF.x - 0.06), RF.y - 0.30), B.bp(F, u.call(x, 0.45, -0.06)), 0.022, 0.22)
	# lower leaf about the sill
	var b := smoothstep(0.15, 1.0, side) * 1.55
	var G := M.sub(T, p3(0, s, LO), 0.0, 0.0, -s * b)
	var m := _nm(LO, CH, s)
	var l := func(x: float, w: float, h := 0.0) -> Vector3: return p3(x, s, LO.lerp(CH, w) - LO) + m * h
	K.shell(pt, G, [l.call(x0, 0.03), l.call(x0, 0.99), l.call(x1, 0.99), l.call(x1, 0.03)], m * -0.06, B.PL, K.IN)
	K.pl(pt, G, [l.call(x0 + 0.08, 0.14), l.call(x0 + 0.08, 0.88), l.call(x1 - 0.20, 0.88), l.call(x1 - 0.08, 0.70), l.call(x1 - 0.08, 0.14)], m, 0.04, 0.03, B.PL, 0.35)
	K.strip(pt, G, l.call(x0 + 0.20, 0.72, 0.04), l.call(x0 + 0.44, 0.72, 0.04), 0.020, m, 0.07)
	for i in 5:      # tread bars on the step side
		B.rod(pt, G, l.call(x0 + 0.10, 0.18 + 0.17 * i, -0.065), l.call(x1 - 0.10, 0.18 + 0.17 * i, -0.065), 0.014, B.PH, 5)
	K.hinge(pt, T, p3(x0 + 0.04, s, LO), p3(x1 - 0.04, s, LO), 0.045, 7)

static func top(S, T) -> void:
	var pt := M.part(S, 1)
	var z := RF.y
	var d := Vector3(0, 0, -0.06)
	var bx := HINGE.x + (z - 0.55) * 0.087
	# roof in strips, open over the seats behind x -2.2
	K.shell(pt, T, [Vector3(1.95, -RF.x, z), Vector3(1.95, RF.x, z), Vector3(-2.18, RF.x, z), Vector3(-2.18, -RF.x, z)], d, K.HL, K.IN)
	for s: float in [-1.0, 1.0]:
		K.shell(pt, T, [Vector3(-2.18, s * 0.88, z), Vector3(-2.18, s * RF.x, z), Vector3(bx, s * RF.x, z), Vector3(bx, s * 0.88, z)], d, K.HL, K.IN)
		K.pl(pt, T, [Vector3(0.70, s * 0.60, z), Vector3(0.70, s * 1.06, z), Vector3(-0.28, s * 1.06, z), Vector3(-0.62, s * 0.84, z), Vector3(-1.02, s * 0.84, z), Vector3(-1.02, s * 0.60, z)], K.Z, 0.04, 0.035, B.PL, 0.3)
		K.pl(pt, T, [Vector3(-1.20, s * 0.12, z), Vector3(-1.12, s * 0.84, z), Vector3(-2.06, s * 0.84, z), Vector3(-2.06, s * 0.12, z)], K.Z, 0.04, 0.035, B.PL, 0.3)
		K.vent(pt, T, Vector3(-1.62, s * 0.48, z + 0.04), Vector3(0, 0.26, 0), Vector3(0.26, 0, 0), K.Z, 7)
		B.rod(pt, T, Vector3(-3.02, s * 1.04, z + 0.22), Vector3(-3.12, s * 1.06, z + 0.92), 0.010, B.CB, 5)       # whip aerial
		B.rod(pt, T, Vector3(-3.02, s * 1.04, z + 0.22), Vector3(-3.03, s * 1.04, z + 0.33), 0.030, B.PH, 8)
		# smoke launchers: four tubes fanned forward and out, four more facing back
		for q: Array in [[Vector3(1.82, s * 0.98, z), 1.0], [Vector3(-0.12, s * 0.98, z), -1.0]]:
			var o: Vector3 = q[0]
			var e: float = q[1]
			B.lz(pt, T, [[z, o.x, o.y, 0.15, 0.14, 0.03], [z + 0.09, o.x, o.y, 0.12, 0.12, 0.03]], B.PH)
			for i in 4:
				var a := (0.10 + 0.34 * i) * s
				var v := Vector3(e * cos(a), sin(a), 0.62).normalized()
				var c := o + Vector3(e * (0.05 - 0.035 * i), s * (-0.09 + 0.055 * i), 0.08)
				B.rod(pt, T, c - v * 0.04, c + v * 0.13, 0.040, B.PL, 8)
				B.disc(pt, T, c + v * 0.133, v, 0.029, B.SEAM, 8)
	# centre plate, team plate, turret well with its lip
	K.pl(pt, T, [Vector3(0.66, -0.48, z), Vector3(0.66, 0.48, z), Vector3(-0.94, 0.48, z), Vector3(-0.94, -0.48, z)], K.Z, 0.03, 0.03, B.PL, 0.3)
	B.plate(pt, T, [Vector3(0.02, -0.14, z + 0.03), Vector3(0.02, 0.14, z + 0.03), Vector3(-0.56, 0.14, z + 0.03), Vector3(-0.56, -0.14, z + 0.03)], K.Z, 0.02, 0.02, B.TM, {"team": true})
	var w := func(e: float) -> Array: return [TUR + Vector3(0.50, -0.30, 0) * e, TUR + Vector3(0.50, 0.30, 0) * e, TUR + Vector3(0.30, 0.50, 0) * e, TUR + Vector3(-0.42, 0.50, 0) * e, TUR + Vector3(-0.54, 0.34, 0) * e, TUR + Vector3(-0.54, -0.34, 0) * e, TUR + Vector3(-0.42, -0.50, 0) * e, TUR + Vector3(0.30, -0.50, 0) * e]
	var o0: Array = w.call(1.12)
	var o1: Array = w.call(1.0)
	for i in 8:
		var j := (i + 1) % 8
		K.fc(pt, T, [o0[i], o0[j], o1[j] + Vector3(0, 0, 0.035), o1[i] + Vector3(0, 0, 0.035)], TUR - Vector3(0, 0, 1), B.PH)
	K.mark(pt, T, o1, K.Z, Color8(7, 7, 9))
	K.mark(pt, T, [Vector3(1.84, -0.12, z), Vector3(1.84, 0.12, z), Vector3(1.95, 0.12, z), Vector3(1.95, -0.12, z)], K.Z, Color8(7, 7, 9))      # notch the barrel lies in

## Rear end: posts round the opening, fast-drop ramp, and a roof flap that lifts with it so the robots can stand up as they leave.
static func rear(S, T, ramp: float) -> void:
	var pt := M.part(S, 1)
	var X := func(q: Vector2, s: float) -> Vector3: return Vector3(HINGE.x + (q.y - 0.55) * 0.087, s * q.x, q.y)
	for s: float in [-1.0, 1.0]:
		var o: Array = [Vector2(0.88, 0.46), Vector2(AY, 0.46), Vector2(AY, 1.42), Vector2(0.88, 1.42)].map(func(q): return X.call(q, s))
		var u: Array = [Vector2(0.88, 1.42), Vector2(1.60, 1.42), CH, RF, Vector2(0.88, RF.y)].map(func(q): return X.call(q, s))
		M.face(pt, T, o, Vector3(0, 0, 1.2), B.PL)
		M.face(pt, T, u, Vector3(0, 0, 1.2), B.PL)
		M.face(pt, T, [X.call(Vector2(0.88, 0.55), s), X.call(Vector2(0.88, 2.12), s), X.call(Vector2(0.88, 2.12), s) + Vector3(0.16, 0, 0), X.call(Vector2(0.88, 0.55), s) + Vector3(0.16, 0, 0)], Vector3(-3.2, s * 2.0, 1.2), B.PH)
		var n := Vector3(-1, 0, 0.087).normalized()
		K.pl(pt, T, [X.call(Vector2(0.96, 1.52), s), X.call(Vector2(1.50, 1.54), s), X.call(Vector2(1.18, 2.06), s), X.call(Vector2(0.96, 2.06), s)], n, 0.03, 0.03, B.PH, 0.35)
		K.strip(pt, T, X.call(Vector2(1.05, 1.62), s) + n * 0.03, X.call(Vector2(1.05, 1.96), s) + n * 0.03, 0.030, n, 0.09)
		B.rod(pt, T, X.call(Vector2(0.95, 0.74), s) - Vector3(0.05, 0.05, 0), X.call(Vector2(0.95, 0.74), s) + Vector3(-0.05, 0.05, 0), 0.04, B.ST, 8)
	K.fc(pt, T, [Vector3(-3.30, -0.88, 0.55), Vector3(-3.30, 0.88, 0.55), Vector3(-3.27, 0.88, 0.44), Vector3(-3.27, -0.88, 0.44)], Vector3(0, 0, 0.6), B.PH)
	# ramp
	var F := B.fx(T, HINGE, ramp_dir(ramp), Vector3(-ramp_dir(ramp).z, 0, ramp_dir(ramp).x) * -1.0)
	var q := M.part(S, 2)
	B.bx(q, F, 0.0, RL, -0.86, 0.86, -0.08, 0.0, K.IN, 0.012)
	for i in 6:
		B.bx(q, F, 0.16 + i * 0.24, 0.20 + i * 0.24, -0.66, 0.66, 0.0, 0.018, B.PH)
	var m := Vector3(0, 0, -1)
	for s: float in [-1.0, 1.0]:
		B.bx(q, F, 0.04, RL - 0.03, s * 0.80 - 0.05, s * 0.80 + 0.05, 0.0, 0.05, B.PL, 0.01)
		K.strip(q, F, Vector3(0.1, s * 0.72, 0.002), Vector3(RL - 0.1, s * 0.72, 0.002), 0.024, K.Z, 0.05)
		K.pl(q, F, [Vector3(0.10, s * 0.05, -0.08), Vector3(0.10, s * 0.78, -0.08), Vector3(0.62, s * 0.78, -0.08), Vector3(0.80, s * 0.05, -0.08)], m, 0.04, 0.03, B.PL, 0.4)
		K.pl(q, F, [Vector3(0.88, s * 0.05, -0.08), Vector3(0.70, s * 0.78, -0.08), Vector3(1.48, s * 0.78, -0.08), Vector3(1.48, s * 0.05, -0.08)], m, 0.04, 0.03, B.PL, 0.4)
		K.ram(q, T, Vector3(-3.10, s * 0.82, 1.78), B.bp(F, Vector3(0.80, -s * 0.80, 0.04)), 0.032, 0.55)
	K.strip(q, F, Vector3(1.30, -0.30, -0.12), Vector3(1.30, 0.30, -0.12), 0.026, m, 0.08)
	K.hinge(q, T, HINGE + Vector3(0, -0.84, -0.03), HINGE + Vector3(0, 0.84, -0.03), 0.050, 9)
	# roof flap about its front edge
	var a := smoothstep(0.0, 0.6, ramp) * 1.15
	var G := M.sub(T, Vector3(-2.18, 0, RF.y), 0.0, -a)        # local -x runs back over the seats
	var f := M.part(S, 2)
	var ln := 2.18 - 3.158
	K.shell(f, G, [Vector3(-0.015, -0.87, 0), Vector3(-0.015, 0.87, 0), Vector3(ln, 0.87, 0), Vector3(ln, -0.87, 0)], Vector3(0, 0, -0.06), K.HL, K.IN)
	K.pl(f, G, [Vector3(-0.08, -0.78, 0), Vector3(-0.08, 0.78, 0), Vector3(ln + 0.20, 0.78, 0), Vector3(ln + 0.06, 0.55, 0), Vector3(ln + 0.06, -0.55, 0), Vector3(ln + 0.20, -0.78, 0)], K.Z, 0.045, 0.035, B.PL, 0.35)
	K.seam(f, G, [Vector3(-0.08, 0, 0.045), Vector3(ln + 0.08, 0, 0.045)], K.Z)
	K.strip(f, G, Vector3(ln + 0.10, -0.4, -0.06), Vector3(ln + 0.10, 0.4, -0.06), 0.03, -K.Z, 0.08)
	K.hinge(f, T, Vector3(-2.18, -0.84, RF.y + 0.02), Vector3(-2.18, 0.84, RF.y + 0.02), 0.036, 9)
	if a > 0.03:
		for s: float in [-1.0, 1.0]:
			K.ram(f, T, Vector3(-2.95, s * 0.93, RF.y - 0.06), B.bp(G, Vector3(-0.55, s * 0.84, -0.05)), 0.024, 0.34)

static func inside(S, T, grip: float) -> void:
	var pt := M.part(S, 0)
	M.face(pt, T, [Vector3(1.2, -1.0, FLOOR), Vector3(1.2, 1.0, FLOOR), Vector3(-3.3, 1.0, FLOOR), Vector3(-3.3, -1.0, FLOOR)], Vector3.ZERO, K.IN)
	for i in 10:
		K.seam(pt, T, [Vector3(1.0 - i * 0.44, -0.95, FLOOR), Vector3(1.0 - i * 0.44, 0.95, FLOOR)], K.Z, Color8(74, 78, 86))
	for s: float in [-1.0, 1.0]:
		for q: Array in [[1.2, D1], [D0, -3.28]]:
			M.face(pt, T, [Vector3(q[0], s * 1.0, FLOOR), Vector3(q[0], s * 1.0, 1.46), Vector3(q[1], s * 1.0, 1.46), Vector3(q[1], s * 1.0, FLOOR)], Vector3(0, s * 3.0, 1), K.IN)
			M.face(pt, T, [Vector3(q[0], s * 1.0, 1.46), Vector3(q[0], s * 1.56, 1.50), Vector3(q[1], s * 1.56, 1.50), Vector3(q[1], s * 1.0, 1.46)], Vector3(0, 0, -3), K.IN)
		K.strip(pt, T, Vector3(D0, s * 0.94, FLOOR + 0.002), Vector3(-3.2, s * 0.94, FLOOR + 0.002), 0.026, K.Z, 0.05)
		K.strip(pt, T, Vector3(-0.2, s * 0.995, 1.36), Vector3(-3.1, s * 0.995, 1.36), 0.022, Vector3(0, -s, 0), 0.0)
	M.face(pt, T, [Vector3(1.2, -1.0, FLOOR), Vector3(1.2, 1.0, FLOOR), Vector3(1.2, 1.5, 1.5), Vector3(1.2, 1.15, 2.15), Vector3(1.2, -1.15, 2.15), Vector3(1.2, -1.5, 1.5)], Vector3(3, 0, 1), K.IN)
	for i in 6:
		var X := seat(i)
		var F := B.fx(T, X.origin, X.basis.x, K.Z)
		var q := M.part(S, 1)
		B.bx(q, F, -0.33, -0.26, -0.15, 0.15, 0.0, 1.22, B.PH, 0.02)            # back plate on the floor rail
		B.bx(q, F, -0.28, -0.24, -0.09, 0.09, 0.52, 0.66, B.FR, 0.01)
		B.bx(q, F, -0.28, 0.06, -0.14, 0.14, 0.20, 0.29, B.PL, 0.02)            # saddle
		B.rod(q, F, Vector3(-0.10, 0, 0.0), Vector3(-0.10, 0, 0.22), 0.05, B.ST, 8)
		for s: float in [-1.0, 1.0]:      # bars come down over the shoulders and lift clear to let go
			var a := lerpf(1.9, 0.15, grip)
			var h := Vector3(-0.27, s * 0.13, 1.16)
			var e := h + Vector3(cos(a), 0, sin(a)) * 0.34
			B.rod(q, F, h, e, 0.024, B.PH, 6)
			B.rod(q, F, e, e + Vector3(sin(a) * 0.5 + 0.1, 0, -cos(a)).normalized() * 0.22, 0.022, B.ST, 6)
		K.strip(q, F, Vector3(-0.258, -0.08, 1.19), Vector3(-0.258, 0.08, 1.19), 0.02, Vector3(1, 0, 0), 0.0)

# ---------------------------------------------------------------- turret
## Disappearing gun: the turret rides up out of its well on four guide columns; shut, its own roof is the lid. Belt runs from the left
## armoured box through a curved chute into the receiver; empties leave on the right.
static func turret(S, T, p: Dictionary) -> void:
	var up := float(p.turret_up)
	var o := TUR + Vector3(0, 0, -DROP * (1.0 - up))
	var F := M.sub(T, o, float(p.turret_yaw))
	var pt := M.part(S, 3)
	for a: Vector2 in [Vector2(0.30, 0.30), Vector2(0.30, -0.30), Vector2(-0.34, 0.30), Vector2(-0.34, -0.30)]:
		B.rod(pt, T, TUR + Vector3(a.x, a.y, -0.5), TUR + Vector3(a.x, a.y, -DROP * (1.0 - up) + 0.03), 0.032, B.ST, 8)
	M.cyl(pt, F, Vector3(-0.02, 0, 0.05), K.Z, 0.44, 0.035, 20, B.PH)
	M.cyl(pt, F, Vector3(-0.02, 0, 0.09), K.Z, 0.40, 0.02, 20, B.FR)
	# faceted body, open slot in front for the cradle
	var lo := [Vector3(0.42, -0.22, 0.10), Vector3(0.42, 0.22, 0.10), Vector3(0.26, 0.40, 0.10), Vector3(-0.38, 0.40, 0.10), Vector3(-0.48, 0.28, 0.10), Vector3(-0.48, -0.28, 0.10), Vector3(-0.38, -0.40, 0.10), Vector3(0.26, -0.40, 0.10)]
	var hi := [Vector3(0.24, -0.17, 0.50), Vector3(0.24, 0.17, 0.50), Vector3(0.14, 0.28, 0.50), Vector3(-0.36, 0.28, 0.50), Vector3(-0.44, 0.20, 0.50), Vector3(-0.44, -0.20, 0.50), Vector3(-0.36, -0.28, 0.50), Vector3(0.14, -0.28, 0.50)]
	var c := Vector3(-0.05, 0, 0.3)
	for i in 8:
		K.fc(pt, F, [lo[i], lo[(i + 1) % 8], hi[(i + 1) % 8], hi[i]], c, B.PL)
	# lid plate = roof when lowered
	K.pl(pt, F, [Vector3(0.52, -0.16, 0.50), Vector3(0.52, 0.16, 0.50), Vector3(0.24, 0.46, 0.50), Vector3(-0.40, 0.46, 0.50), Vector3(-0.50, 0.32, 0.50), Vector3(-0.50, -0.32, 0.50), Vector3(-0.40, -0.46, 0.50), Vector3(0.24, -0.46, 0.50)], K.Z, 0.045, 0.035, B.PH, 0.4)
	K.seam(pt, F, [Vector3(-0.44, 0.10, 0.546), Vector3(0.40, 0.10, 0.546)], K.Z)
	K.vent(pt, F, Vector3(-0.28, -0.12, 0.546), Vector3(0, 0.12, 0), Vector3(0.09, 0, 0), K.Z, 4)
	# left: ammunition box and feed chute; right: sensor head with the eye
	B.bx(pt, F, -0.36, 0.10, -0.52, -0.36, 0.12, 0.44, B.PH, 0.025)
	K.seam(pt, F, [Vector3(-0.32, -0.523, 0.33), Vector3(0.06, -0.523, 0.33)], Vector3(0, -1, 0))
	K.bolt(pt, F, Vector3(-0.30, -0.522, 0.20), Vector3(0, -1, 0))
	K.bolt(pt, F, Vector3(0.04, -0.522, 0.20), Vector3(0, -1, 0))
	K.strip(pt, F, Vector3(-0.20, -0.523, 0.38), Vector3(-0.04, -0.523, 0.38), 0.016, Vector3(0, -1, 0), 0.0)
	var ch := [Vector3(0.08, -0.44, 0.34), Vector3(0.22, -0.44, 0.38), Vector3(0.33, -0.36, 0.39), Vector3(0.40, -0.22, 0.36), Vector3(0.42, -0.10, 0.33)]
	for i in ch.size() - 1:      # chute of overlapping links
		for k in 3:
			var a: Vector3 = ch[i].lerp(ch[i + 1], k / 3.0)
			var b: Vector3 = ch[i].lerp(ch[i + 1], (k + 0.82) / 3.0)
			B.rod(pt, F, a, b, 0.052, B.ST if k == 1 else B.FR, 6)
	B.bx(pt, F, -0.06, 0.30, 0.37, 0.53, 0.18, 0.44, B.PH, 0.03)
	B.bx(pt, F, 0.26, 0.36, 0.36, 0.54, 0.41, 0.45, B.PL, 0.01)
	B.lamp(pt, F, Vector3(0.30, 0.45, 0.32), Vector3(1, 0, 0), 0.040, 2.4)
	B.disc(pt, F, Vector3(0.305, 0.405, 0.23), Vector3(1, 0, 0), 0.020, Color8(120, 22, 18), 8)
	# gun, pitching about the trunnion
	var G := M.sub(F, Vector3(0.06, 0, 0.32), 0.0, float(p.turret_pitch))
	var g := M.part(S, 4)
	var rc := -0.16 * float(p.recoil)
	B.rod(g, G, Vector3(0.12, -0.20, 0), Vector3(0.12, 0.20, 0), 0.085, B.ST, 10)
	B.bx(g, G, -0.10, 0.60, -0.105, 0.105, -0.11, 0.105, B.GN, 0.03)                    # armoured cradle
	B.bx(g, G, 0.56, 0.86, -0.080, 0.080, -0.085, 0.080, B.PL, 0.025)
	for e: float in [-1.0, 1.0]:
		K.ram(g, G, Vector3(0.52, e * 0.125, -0.03), Vector3(0.98 + rc, e * 0.075, -0.02), 0.022, 0.30)      # recoil buffers
		K.wear(g, G, [Vector3(-0.08, e * 0.106, 0.08), Vector3(0.58, e * 0.106, 0.08)], Vector3(0, e, 0), 0.5, false)
	B.rod(g, G, Vector3(0.80 + rc, 0, 0), Vector3(2.02 + rc, 0, 0), 0.036, B.GN, 10, 0.031)
	B.rod(g, G, Vector3(0.94 + rc, 0, 0), Vector3(1.02 + rc, 0, 0), 0.060, B.PH, 10)
	for i in 5:      # cooling flutes
		B.rod(g, G, Vector3(1.08 + rc + i * 0.09, 0, 0), Vector3(1.12 + rc + i * 0.09, 0, 0), 0.047, B.PL, 10)
	M.cyl(g, G, Vector3(2.13 + rc, 0, 0), Vector3(1, 0, 0), 0.058, 0.14, 10, B.GN)      # muzzle can, same family as the robot's rifle
	M.cyl(g, G, Vector3(2.00 + rc, 0, 0), Vector3(1, 0, 0), 0.064, 0.014, 10, B.PH)
	B.disc(g, G, Vector3(2.271 + rc, 0, 0), Vector3(1, 0, 0), 0.024, B.SEAM, 8)
	for i in 6:
		var a := TAU * i / 6.0
		var n := Vector3(0, cos(a), sin(a))
		K.seam(g, G, [Vector3(2.06 + rc, 0, 0) + n * 0.058, Vector3(2.22 + rc, 0, 0) + n * 0.058], n)

# ---------------------------------------------------------------- wheels
static func wheel(S, T, i: int, p: Dictionary) -> void:
	var s := -1.0 if i < 3 else 1.0
	var x: float = WX[i % 3]
	var Xb := body(p.merged({"X": Transform3D.IDENTITY}, true))
	var want := WR + float(p.bump[i])
	var hz := WR + want - (Xb * Vector3(x, s * WY, WR)).z            # where the hub must sit in hull space
	hz = clampf(hz, WR - 0.20, WR + 0.20)
	# trailing arm: pivot ahead of the hub on the hull wall
	var dirn := -1.0 if i % 3 == 0 else 1.0                          # front wheels lead, the others trail
	var pv := Vector3(x + 0.60 * dirn, s * (AY + 0.06), 0.80)
	var L := sqrt(0.36 + 0.18 * 0.18)
	var hx := pv.x - dirn * sqrt(maxf(0.0, L * L - (hz - pv.z) * (hz - pv.z)))
	var hub := Vector3(hx, s * (AY + 0.06), hz)
	var q := M.part(S, 1)
	B.rod(q, T, pv - Vector3(0, s * 0.10, 0), pv + Vector3(0, s * 0.05, 0), 0.115, B.PH, 12)
	B.disc(q, T, pv + Vector3(0, s * 0.054, 0), Vector3(0, s, 0), 0.05, B.SEAM, 8)
	var F := B.fx(T, pv, hub - pv, K.Z)
	M.loft(q, F, [[0.02, PackedVector2Array([Vector2(-0.05, -0.095), Vector2(0.05, -0.095), Vector2(0.05, 0.095), Vector2(-0.05, 0.095)])], [L, PackedVector2Array([Vector2(-0.05, -0.065), Vector2(0.05, -0.065), Vector2(0.05, 0.065), Vector2(-0.05, 0.065)])]], B.PL)
	K.ram(q, T, Vector3(x + 0.10 * dirn, s * (AY + 0.05), 1.40), B.bp(F, Vector3(L * 0.72, 0, 0.05)), 0.050, 0.30)
	# wheel frame: y out, turned by the steering at the front axle
	var sr := clampf(float(p.steer), -0.26, 0.26)      # further and the tyre would meet the hull wall
	var st := sr if i % 3 == 0 else (-0.45 * sr if i % 3 == 2 else 0.0)
	var W := M.sub(T, Vector3(hx, s * WY, hz), st)
	B.rod(q, W, Vector3(0, -s * 0.34, 0), Vector3(0, -s * 0.10, 0), 0.13, B.FR, 12)
	draw_wheel(S, W, s, -float(p.roll))

static func draw_wheel(S, W, s: float, a0: float) -> void:
	var pt := M.part(S, 2)
	var ax := Vector3(0, s, 0)
	var n := 30
	var hw := 0.21
	var c := func(a: float, r: float, y: float) -> Vector3: return Vector3(cos(a) * r, s * y, -sin(a) * r)
	# carcass
	for k: Array in [[0.575, hw, 0.605, hw - 0.04], [0.605, hw - 0.04, 0.605, -hw + 0.04], [0.605, -hw + 0.04, 0.575, -hw]]:
		K.ring(pt, W, Vector3.ZERO, ax, k[0], k[1], k[2], k[3], K.RB, false, n)
	K.ring(pt, W, Vector3.ZERO, ax, 0.575, hw, 0.485, hw, K.RB, false, n)
	K.ring(pt, W, Vector3.ZERO, ax, 0.485, hw, 0.47, hw - 0.10, B.CB, true, n)
	K.ring(pt, W, Vector3.ZERO, ax, 0.575, -hw, 0.20, -hw, B.CB, false, n)
	B.disc(pt, W, ax * (hw - 0.13), ax, 0.49, Color8(8, 8, 9), 24)
	# lugs: staggered blocks that wrap over the shoulder
	var N := 20
	for i in N:
		for e: float in [-1.0, 1.0]:
			var a := a0 + TAU * (i + (0.25 if e > 0.0 else -0.25)) / N
			var w := TAU / N * 0.30
			var y0 := e * 0.012
			var y1 := e * hw
			var sk := 0.10 * e
			var o := [c.call(a - w, 0.632, y0), c.call(a + w, 0.632, y0), c.call(a + w + sk, 0.632, y1 * 0.84), c.call(a - w + sk, 0.632, y1 * 0.84)]
			var b := [c.call(a - w, 0.60, y0), c.call(a + w, 0.60, y0), c.call(a + w + sk, 0.60, y1 * 0.84), c.call(a - w + sk, 0.60, y1 * 0.84)]
			var ref: Vector3 = c.call(a + sk * 0.5, 0.58, y1 * 0.4)
			K.fc(pt, W, o, ref, K.RB, {"dt": 1, "edge": false})
			for j in 4:
				K.fc(pt, W, [o[j], o[(j + 1) % 4], b[(j + 1) % 4], b[j]], ref, K.RB, {"dt": -1, "edge": false})
			K.fc(pt, W, [o[2], o[3], c.call(a - w + sk, 0.555, y1 * 1.02), c.call(a + w + sk, 0.555, y1 * 1.02)], ref, K.RB, {"dt": 1, "edge": false})
	# airless spokes: folded plates between tyre and rim
	for i in 16:
		var a := a0 + TAU * i / 16.0
		var d := TAU / 16.0
		for e: float in [0.0, 1.0]:
			var r0 := 0.485 if e == 0.0 else 0.285
			var r1 := 0.285 if e == 0.0 else 0.485
			var u := [c.call(a + d * 0.5 * e, r0, hw - 0.015), c.call(a + d * 0.5 * e + 0.055 * 0.485 / r0, r0, hw - 0.015), c.call(a + d * 0.5 * (e + 1.0) + 0.055 * 0.485 / r1, r1, hw - 0.015), c.call(a + d * 0.5 * (e + 1.0), r1, hw - 0.015)]
			M.face(pt, W, u, -ax, B.FR, {"edge": false, "t": 3})
	# rim, hub motor, bolts
	K.ring(pt, W, Vector3.ZERO, ax, 0.30, hw - 0.02, 0.285, hw + 0.02, B.PH, false, 24)
	K.ring(pt, W, Vector3.ZERO, ax, 0.285, hw + 0.02, 0.235, hw + 0.02, B.PH, false, 24)
	K.ring(pt, W, Vector3.ZERO, ax, 0.235, hw + 0.02, 0.215, hw - 0.03, B.FR, true, 24)
	B.disc(pt, W, ax * (hw - 0.035), ax, 0.22, Color8(20, 21, 24), 20)
	for i in 8:
		var a := a0 + TAU * i / 8.0
		K.bolt(pt, W, c.call(a, 0.26, hw + 0.02), ax, 0.020)
	M.cyl(pt, W, ax * (hw - 0.01), ax, 0.165, 0.045, 8, B.PL, {}, -a0 * s, 0.135)
	for i in 4:
		var a := a0 + TAU * i / 4.0
		K.seam(pt, W, [c.call(a, 0.05, hw + 0.036), c.call(a, 0.125, hw + 0.036)], ax)
	var a1 := a0 + 0.4
	K.strip(pt, W, c.call(a1, 0.195, hw - 0.028), c.call(a1 + 0.5, 0.195, hw - 0.028), 0.014, ax, 0.0)
