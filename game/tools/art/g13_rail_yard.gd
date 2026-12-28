extends RefCounted
## G13 slice 4 LOG-04-R: the hub's repair and stores yard, floor tiles (x, y), metres up. Drawn with g13_rail_rooms.gd; cut by g13_rail_export.gd.
## Behind the tracks: a wagon on four screw jacks over a pit, a travelling gantry that carries wheel sets, a wheel-set and bogie rack, a siding with a
## road-rail shunter, slabs, a rail saw. In front: tool and oil store, reels, slabs, rails. Free: x 5..7 beside the lift, the lane y 5..6, the stairs.
const K = preload("res://tools/art/g13_floor_kit.gd")
const R = preload("res://tools/art/g13_rail_rooms.gd")
const M = preload("res://tools/art/g7_cn_mesh.gd")
const L = preload("res://tools/art/g12_lib.gd")
const C = preload("res://tools/art/g13_rail_model.gd")

const BLOCKS := [[7, 0, 9, 5], [16, 4, 4, 1], [0, 12, 6, 2], [4, 11, 2, 1]]      # besides the tracks [6,6,14,8] and the cabin [16,0,4,3]
const CAR := Vector2(9.0, 2.45)
const SIDE_Y := 4.5
const GZ := 5.6              # underside of the gantry's bridge
const OLIVE := Color8(92, 98, 80)
const OLIVE_D := Color8(62, 66, 54)
const YEL := Color8(214, 168, 58)
const STEEL := Color8(120, 124, 122)
const STEEL_D := Color8(70, 74, 72)
const DARK := Color8(32, 32, 30)
const RUST := Color8(126, 82, 52)
const TYRE := Color8(44, 44, 42)
const BLUE := Color8(72, 92, 108)
const UP := Vector3(0, 0, 1)


static func v(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


static func at(x: float, y: float, z := 0.0, yaw := 0.0) -> Dictionary:
	return M.sub(K._T, Vector3(x * 4.0, y * 4.0, z), yaw)


static func disc(pt: Dictionary, c: Vector3, axis: Vector3, r: float, half: float, col: Color, n := 14) -> void:
	M.cyl(pt, K._T, Vector3(c.x * 4.0, c.y * 4.0, c.z), axis, r, half, n, L.rp(col), {"cap_t": 2, "edge": false})


static func floor_marks(S: Array) -> void:
	var pt := M.part(S, -1)
	R.track(pt, Vector2(7.3, SIDE_Y), Vector2(15.6, SIDE_Y))
	K.pg(pt, [v(7.3, 2.05, 0.012), v(12.0, 2.05, 0.012), v(12.0, 2.85, 0.012), v(7.3, 2.85, 0.012)], R.SLAB)
	K.pg(pt, [v(7.6, 2.3, 0.016), v(10.5, 2.3, 0.016), v(10.5, 2.6, 0.016), v(7.6, 2.6, 0.016)], Color8(22, 22, 20))            # the pit under the wagon
	for i in 5:
		K.pg(pt, [v(7.8 + i * 0.6, 2.32, 0.018), v(7.95 + i * 0.6, 2.32, 0.018), v(7.95 + i * 0.6, 2.36, 0.018), v(7.8 + i * 0.6, 2.36, 0.018)], R.LAMP)
	for y: float in [2.2, 2.7]:
		K.ln(pt, v(7.3, y, 0.02), v(12.0, y, 0.02), R.RAIL, UP)
	for y: float in [0.75, 3.8]:                                 # the gantry's floor rails
		K.pg(pt, [v(7.1, y - 0.04, 0.014), v(14.8, y - 0.04, 0.014), v(14.8, y + 0.04, 0.014), v(7.1, y + 0.04, 0.014)], R.GROOVE)
		K.ln(pt, v(7.1, y, 0.02), v(14.8, y, 0.02), R.RAIL, UP)
	for q in [[8.3, 3.2, 0.3], [11.4, 3.3, 0.22], [2.9, 13.3, 0.22], [17.9, 4.75, 0.25]]:      # oil
		var ps: Array = []
		for i in 10:
			var t := TAU * i / 10.0
			var r: float = q[2] * (0.75 + 0.25 * sin(i * 2.1 + q[0]))
			ps.append(v(q[0] + cos(t) * r, q[1] + sin(t) * r, 0.013))
		K.pg(pt, ps, Color(0.12, 0.12, 0.11, 0.55))
	# walkway along the free lane, and the crossing over the four tracks
	var pale := Color(0.84, 0.84, 0.76, 0.8)
	for y: float in [5.2, 5.8]:
		for i in 25:
			K.pg(pt, [v(7.2 + i * 0.5, y - 0.02, 0.016), v(7.5 + i * 0.5, y - 0.02, 0.016), v(7.5 + i * 0.5, y + 0.02, 0.016), v(7.2 + i * 0.5, y + 0.02, 0.016)], pale)
	for i in 30:
		var y := 5.85 + i * 0.24
		K.pg(pt, [v(13.95, y, 0.03), v(14.4, y, 0.03), v(14.4, y + 0.12, 0.03), v(13.95, y + 0.12, 0.03)], pale if i % 2 == 0 else Color(0.84, 0.66, 0.23, 0.85))
	for q in [[16.1, 4.05, 19.8, 4.95], [0.2, 12.2, 5.8, 13.9]]:
		for e in [[q[0], q[1], q[2], q[1]], [q[2], q[1], q[2], q[3]], [q[2], q[3], q[0], q[3]], [q[0], q[3], q[0], q[1]]]:
			K.ln(pt, v(e[0], e[1], 0.015), v(e[2], e[3], 0.015), Color(0.86, 0.68, 0.24, 0.7), UP)


## Hand rails with a gap at the crossing.
static func rails(S: Array, y: float, spans: Array) -> void:
	var pt := M.part(S, 1)
	for sp: Array in spans:
		var n := maxi(1, int((sp[1] - sp[0]) / 0.5))
		for i in n + 1:
			var x := lerpf(sp[0], sp[1], float(i) / n)
			K.rod(pt, v(x, y, 0.0), v(x, y, 1.05), 0.05, YEL)
		for z: float in [0.55, 1.05]:
			K.rod(pt, v(sp[0], y, z), v(sp[1], y, z), 0.045, YEL)


## The wagon under repair, its body z metres above its place on the bogies, on four screw jacks. One bogie is out; the other stands under it.
static func jacks(S: Array, k: float) -> void:
	var z := 0.25 + 1.15 * k
	var T := at(CAR.x, CAR.y, z)
	C._freight(S, T, {"sides": 0.0}, 0)
	C._couplers(S, T, "freight", {})
	C.bogie(S, at(CAR.x - 4.5 / 4.0, CAR.y), 0.42, C.AXLES.freight, 0.4, 0.0)
	for x: float in [CAR.x - 0.62, CAR.x + 0.95]:
		for s: float in [-1.0, 1.0]:
			var y := CAR.y + s * 0.56
			var pt := M.part(S, 1)
			K.bx(pt, x - 0.16, x + 0.16, y - 0.12, y + 0.12, 0.0, 0.22, STEEL_D)
			K.bx(pt, x - 0.07, x + 0.07, y - 0.05, y + 0.05, 0.22, 3.0, YEL)
			for i in 12:                                          # the screw's thread
				K.ln(pt, v(x - 0.03, y + 0.052, 0.4 + i * 0.21), v(x + 0.03, y + 0.052, 0.48 + i * 0.21), DARK, Vector3(0, 1, 0))
			K.bx(pt, x - 0.1, x + 0.1, y - 0.08, y + 0.08, 3.0, 3.35, STEEL_D)
			var h := 0.72 + z
			K.bx(pt, x - 0.1, x + 0.1, minf(y, y - s * 0.2), maxf(y, y - s * 0.2), h - 0.22, h, Color8(196, 72, 48))


# ------------------------------------------------------------------ the travelling gantry: frame at x, trolley at y, hook with its load
static func gantry(S: Array, x: float) -> void:
	var pt := M.part(S, 1)
	for y: float in [0.75, 3.8]:
		K.bx(pt, x - 0.55, x + 0.55, y - 0.07, y + 0.07, 0.18, 0.55, YEL)
		for e: float in [-0.42, 0.42]:
			disc(pt, v(x + e, y, 0.2), Vector3(0, 1, 0), 0.2, 0.2, STEEL_D, 10)
			K.beam(pt, v(x + e, y, 0.55), v(x + e * 0.35, y, GZ), 0.24, 0.24, YEL)
		K.beam(pt, v(x - 0.3, y, 2.6), v(x + 0.3, y, 2.6), 0.16, 0.16, YEL)
		K.haz(pt, v(x - 0.55, y + 0.075, 0.2), v(x + 0.55, y + 0.075, 0.2), 9, Vector3(0, 1, 0))
	for e: float in [-0.15, 0.15]:
		K.bx(pt, x + e - 0.04, x + e + 0.04, 0.5, 4.05, GZ, GZ + 0.55, YEL)
		K.ln(pt, v(x + e, 0.5, GZ + 0.56), v(x + e, 4.05, GZ + 0.56), R.RAIL, UP)


static func trolley(S: Array, x: float, y: float) -> void:
	var pt := M.part(S, 1.1)
	K.bx(pt, x - 0.22, x + 0.22, y - 0.16, y + 0.16, GZ + 0.58, GZ + 0.8, OLIVE_D)
	disc(pt, v(x, y, GZ + 1.0), Vector3(0, 1, 0), 0.24, 0.45, STEEL, 10)
	K.bx(pt, x + 0.1, x + 0.24, y - 0.1, y + 0.1, GZ + 0.8, GZ + 1.15, OLIVE)


## The hook's sprite: its eye at z; load 0 empty, 1 a wheel set hanging by two slings, axle along y.
static func hook(S: Array, x: float, y: float, z: float, load: int) -> void:
	var pt := M.part(S, 1.2)
	K.bx(pt, x - 0.06, x + 0.06, y - 0.05, y + 0.05, z - 0.35, z, YEL)
	K.bx(pt, x - 0.03, x + 0.03, y - 0.26, y + 0.26, z - 0.5, z - 0.38, STEEL_D)
	if load == 1:
		for s: float in [-0.2, 0.2]:
			K.rod(pt, v(x, y + s, z - 0.5), v(x, y + s, z - 1.35), 0.05, DARK)
		wheelset(S, x, y, z - 1.4 - 0.42)


## A wheel set, its lowest point at z.
static func wheelset(S: Array, x: float, y: float, z: float) -> void:
	var pt := M.part(S, 1)
	disc(pt, v(x, y, z + 0.42), Vector3(0, 1, 0), 0.09, 1.15, STEEL, 8)
	for s: float in [-1.0, 1.0]:
		disc(pt, v(x, y + s * 0.255, z + 0.42), Vector3(0, 1, 0), 0.42, 0.08, Color8(104, 100, 94))
		var c := v(x, y + s * 0.255 + 0.022, z + 0.42)
		var ring: Array = []
		for i in 10:
			ring.append(c + v(cos(TAU * i / 10.0) * 0.07, 0.0, sin(TAU * i / 10.0) * 0.28))
		K.pg(pt, ring, Color8(58, 54, 50), Vector3(0, 1, 0))


static func rack(S: Array) -> void:                               # wheel sets on a stand, two bogies on the floor beside it
	var pt := M.part(S, 0.9)
	for y: float in [1.32, 1.88]:
		K.bx(pt, 12.45, 14.55, y - 0.04, y + 0.04, 0.0, 0.5, OLIVE)
	for i in 5:
		if i != 2:                                                # the empty place belongs to the set on the hook
			wheelset(S, 12.65 + i * 0.42, 1.6, 0.42)
	C.bogie(S, at(12.95, 2.95), 0.42, C.AXLES.freight, 0.2, 0.0)
	C.bogie(S, at(14.1, 2.95), 0.42, C.AXLES.freight, 0.9, 0.0)


static func shelves(S: Array) -> void:                            # parts against the north wall
	K.rack(M.part(S, 0.5), 7.2, 9.0, 0.12, 0.45, 2.5, [Color8(120, 98, 70), BLUE, RUST, OLIVE], 3)
	K.rack(M.part(S, 0.5), 9.3, 11.1, 0.12, 0.45, 2.5, [STEEL, Color8(130, 108, 76), OLIVE, RUST], 3)
	var pt := M.part(S, 0.6)
	K.bx(pt, 11.5, 12.3, 0.12, 0.5, 0.0, 0.95, OLIVE)              # bench with a vice
	K.bx(pt, 11.85, 11.98, 0.35, 0.5, 0.95, 1.25, BLUE)


## The shunter on the siding: a tractor with road tyres and small rail wheels, 4.8 m; spin 0..1 one lug pitch of the tyres.
static func shunter(S: Array, x: float, spin: float, lit := true) -> void:
	var pt := M.part(S, 1)
	var y := SIDE_Y
	K.bx(pt, x - 0.58, x + 0.58, y - 0.24, y + 0.24, 0.5, 0.95, STEEL_D)
	K.bx(pt, x + 0.02, x + 0.55, y - 0.2, y + 0.2, 0.95, 1.75, YEL)
	for i in 4:
		K.ln(pt, v(x + 0.12 + i * 0.1, y + 0.205, 1.1), v(x + 0.12 + i * 0.1, y + 0.205, 1.55), DARK, Vector3(0, 1, 0))
	K.bx(pt, x - 0.45, x - 0.02, y - 0.22, y + 0.22, 0.95, 1.6, YEL)
	K.bx(pt, x - 0.43, x - 0.04, y - 0.2, y + 0.2, 1.6, 2.4, Color8(66, 104, 112))
	for q: float in [-0.43, -0.06]:
		K.bx(pt, x + q - 0.01, x + q + 0.03, y + 0.18, y + 0.215, 1.6, 2.4, DARK)
	K.bx(pt, x - 0.47, x, y - 0.24, y + 0.24, 2.4, 2.52, OLIVE_D)
	K.pg(pt, [v(x - 0.34, y - 0.1, 2.53), v(x - 0.14, y - 0.1, 2.53), v(x - 0.14, y + 0.1, 2.53), v(x - 0.34, y + 0.1, 2.53)], Color8(79, 125, 176))
	K.cz(pt, x - 0.4, y - 0.12, 2.52, 2.75, 0.1, R.AMB if lit else RUST, 6)
	for e: float in [-0.33, 0.33]:
		for s: float in [-1.0, 1.0]:
			disc(pt, v(x + e, y + s * 0.25, 0.5), Vector3(0, 1, 0), 0.5, 0.14, TYRE)
			for i in 7:                                           # lugs run round with the way travelled
				var t := TAU * (i + spin) / 7.0
				var c := v(x + e, y + s * 0.25 + 0.04, 0.5)
				K.ln(pt, c + v(cos(t) * 0.075, 0.0, -sin(t) * 0.3), c + v(cos(t) * 0.115, 0.0, -sin(t) * 0.46), Color8(112, 110, 102), Vector3(0, 1, 0))
			disc(pt, v(x + e, y + s * 0.29, 0.5), Vector3(0, 1, 0), 0.2, 0.03, YEL, 8)
	for e: float in [-0.66, 0.66]:
		K.bx(pt, x + e - 0.09, x + e + 0.09, y - 0.27, y + 0.27, 0.3, 0.62, DARK)
		disc(pt, v(x + e, y + 0.25, 0.2), Vector3(0, 1, 0), 0.2, 0.05, STEEL, 8)


static func stop(S: Array, x: float) -> void:                      # buffer stop at an end of the siding
	var pt := M.part(S, 1)
	for s: float in [-0.22, 0.22]:
		K.beam(pt, v(x - 0.2, SIDE_Y + s, 0.0), v(x, SIDE_Y + s, 1.1), 0.16, 0.16, OLIVE)
		K.beam(pt, v(x + 0.2, SIDE_Y + s, 0.0), v(x, SIDE_Y + s, 1.1), 0.16, 0.16, OLIVE)
	K.bx(pt, x - 0.05, x + 0.05, SIDE_Y - 0.42, SIDE_Y + 0.42, 0.9, 1.25, Color8(196, 72, 48))
	K.haz(pt, v(x + 0.055, SIDE_Y - 0.42, 1.0), v(x + 0.055, SIDE_Y + 0.42, 1.0), 8, Vector3(1, 0, 0))


static func slabs(S: Array, x: float, y: float, n: int) -> void:   # cast track slabs with their rail seats, on timbers
	var pt := M.part(S, 1)
	for i in n:
		var z := i * 0.42
		for q: float in [-0.25, 0.25]:
			K.bx(pt, x + q - 0.04, x + q + 0.04, y - 0.48, y + 0.48, z, z + 0.12, Color8(120, 98, 70))
		K.bx(pt, x - 0.4, x + 0.4, y - 0.46, y + 0.46, z + 0.12, z + 0.4, R.SLAB_N.darkened(0.06 * (i % 2)))
	for q: float in [-0.25, 0.25]:
		for i in 4:
			K.pg(pt, [v(x - 0.3 + i * 0.18, y + q - 0.07, n * 0.42), v(x - 0.22 + i * 0.18, y + q - 0.07, n * 0.42), v(x - 0.22 + i * 0.18, y + q + 0.07, n * 0.42), v(x - 0.3 + i * 0.18, y + q + 0.07, n * 0.42)], R.SLAB_D)


static func rail_stack(S: Array, x0: float, x1: float, y: float, rows: int, col := Color8(150, 150, 144)) -> void:
	var pt := M.part(S, 1)
	for x: float in [x0 + 0.3, (x0 + x1) * 0.5, x1 - 0.3]:
		K.bx(pt, x - 0.05, x + 0.05, y - 0.34, y + 0.34, 0.0, 0.16, Color8(120, 98, 70))
		for s: float in [-0.35, 0.35]:
			K.rod(pt, v(x, y + s, 0.0), v(x, y + s, 0.35 + rows * 0.2), 0.05, OLIVE)
	for r in rows:
		for i in 6:
			K.beam(pt, v(x0, y - 0.27 + i * 0.105, 0.26 + r * 0.2), v(x1, y - 0.27 + i * 0.105, 0.26 + r * 0.2), 0.13, 0.17, col.darkened(0.14 * ((i + r) % 2)))


## Rail saw: a rail on rollers under a disc; ph 0..1 the disc's turn and its sparks.
static func saw(S: Array, ph: float, on := true) -> void:
	var pt := M.part(S, 1)
	for x: float in [16.5, 17.2, 18.7, 19.4]:
		K.bx(pt, x - 0.06, x + 0.06, 4.32, 4.68, 0.0, 0.6, OLIVE)
		disc(pt, v(x, 4.5, 0.7), Vector3(0, 1, 0), 0.12, 0.6, STEEL, 8)
	K.beam(pt, v(16.35, 4.5, 0.9), v(19.55, 4.5, 0.9), 0.13, 0.18, Color8(150, 150, 144))
	K.bx(pt, 17.75, 18.2, 4.25, 4.42, 0.0, 1.5, BLUE)
	K.beam(pt, v(17.95, 4.4, 1.5), v(18.0, 4.62, 1.3), 0.2, 0.2, YEL)
	disc(pt, v(18.0, 4.62, 1.25), Vector3(0, 1, 0), 0.38, 0.03, STEEL)
	for i in 3:
		var t := TAU * (i + ph) / 3.0
		K.ln(pt, v(18.0, 4.632, 1.25), v(18.0 + cos(t) * 0.085, 4.632, 1.25 + sin(t) * 0.34), DARK, Vector3(0, 1, 0))
	if on:
		for i in 7:
			var f := fposmod(ph + i * 0.37, 1.0)
			K.pg(pt, [v(18.05 + f * 0.35, 4.64 + 0.05 * (i % 3), 0.95 - f * f * 0.8), v(18.09 + f * 0.35, 4.64 + 0.05 * (i % 3), 0.95 - f * f * 0.8), v(18.08 + f * 0.35, 4.64 + 0.05 * (i % 3), 1.1 - f * f * 0.8)], R.AMB if i % 2 else R.LAMP, Vector3.ZERO)


static func store(S: Array, lit := true) -> void:                  # tool and oil store: a shed with its shutter up, drums on a tray outside
	var pt := M.part(S, 1)
	K.bx(pt, 0.35, 2.15, 12.45, 13.35, 0.0, 2.9, OLIVE)
	K.bx(pt, 0.28, 2.22, 12.38, 13.45, 2.9, 3.08, OLIVE_D)
	K.pg(pt, [v(0.6, 13.36, 0.05), v(1.9, 13.36, 0.05), v(1.9, 13.36, 2.35), v(0.6, 13.36, 2.35)], Color8(46, 40, 32) if lit else DARK, Vector3(0, 1, 0))
	K.bx(pt, 0.55, 1.95, 13.35, 13.42, 2.3, 2.6, STEEL)            # the rolled-up shutter
	for r in 3:
		K.ln(pt, v(0.65, 13.37, 0.6 + r * 0.6), v(1.85, 13.37, 0.6 + r * 0.6), STEEL, Vector3(0, 1, 0))
		for i in 7:
			var c: Color = [YEL, BLUE, Color8(196, 72, 48), STEEL, RUST][(i * 2 + r) % 5]
			K.pg(pt, [v(0.7 + i * 0.16, 13.372, 0.63 + r * 0.6), v(0.8 + i * 0.16, 13.372, 0.63 + r * 0.6), v(0.8 + i * 0.16, 13.372, 0.9 + r * 0.6), v(0.7 + i * 0.16, 13.372, 0.9 + r * 0.6)], c, Vector3(0, 1, 0))
	if lit:
		K.pg(pt, [v(1.0, 13.375, 2.1), v(1.5, 13.375, 2.1), v(1.5, 13.375, 2.2), v(1.0, 13.375, 2.2)], R.LAMP, Vector3(0, 1, 0))
	K.pg(pt, [v(0.9, 12.7, 3.09), v(1.6, 12.7, 3.09), v(1.6, 13.1, 3.09), v(0.9, 13.1, 3.09)], Color8(79, 125, 176))
	K.bx(pt, 2.4, 3.2, 12.5, 13.3, 0.0, 0.16, YEL)                 # drip tray
	for i in 6:
		K.cz(pt, 2.55 + (i % 3) * 0.24, 12.72 + (i / 3) * 0.34, 0.16, 1.05, 0.34, [BLUE, RUST, OLIVE][i % 3], 10)


static func reels(S: Array) -> void:                               # hose and cable reels on their stands
	for q in [[3.75, 12.8, 0.75, Color8(38, 38, 36)], [4.4, 12.85, 0.6, Color8(150, 74, 46)], [3.95, 13.5, 0.5, Color8(196, 158, 72)]]:
		var pt := M.part(S, 1)
		var c := v(q[0], q[1], q[2] + 0.08)
		disc(pt, c, Vector3(0, 1, 0), q[2] * 0.72, 0.5, q[3])
		for s: float in [-0.14, 0.14]:
			disc(pt, c + v(0.0, s), Vector3(0, 1, 0), q[2], 0.05, Color8(130, 108, 76))
		for i in 4:
			var t := PI * i / 4.0
			K.ln(pt, c + v(-cos(t) * q[2] * 0.22, 0.155, -sin(t) * q[2] * 0.85), c + v(cos(t) * q[2] * 0.22, 0.155, sin(t) * q[2] * 0.85), Color8(92, 74, 50), Vector3(0, 1, 0))


static func ruin(S: Array) -> void:                                # the gantry down across the wagon
	C._freight(S, M.sub(at(CAR.x, CAR.y, 0.3), Vector3.ZERO, 0.0, 0.05, -0.16), {"sides": 1.0}, 3)
	var pt := M.part(S, 1.3)
	for e: float in [-0.15, 0.15]:
		K.beam(pt, v(9.6 + e, 0.8, 5.2), v(10.6 + e, 3.9, 0.4), 0.3, 0.5, YEL.darkened(0.4))
	for x: float in [9.2, 10.0]:
		K.beam(pt, v(x, 0.75, 0.2), v(9.6, 0.8, 5.2), 0.24, 0.24, YEL.darkened(0.45))
	K.beam(pt, v(11.0, 3.9, 0.2), v(12.2, 4.3, 0.2), 0.24, 0.24, YEL.darkened(0.45))
	rack(S)
