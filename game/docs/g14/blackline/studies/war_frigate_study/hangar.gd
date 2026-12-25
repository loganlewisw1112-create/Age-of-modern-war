extends RefCounted
## One port hangar of the war frigate and its double vehicle lift, in full detail. Same metres and heights as the ship; x = 0 is the middle of the hangar,
## v = metres out from the ship's centre line (port, so y = -v). Scenes: "ready" (Blackline dropship loading), "anvil" (tank off the lift), "shaft" (lift seen from outside), "floor" (sliding out).
const M = preload("res://tools/art/g7_cn_mesh.gd")
const F = preload("frigate_model.gd")
const I = preload("inside_model.gd")
const K = preload("../blackline_study/veh_kit.gd")
const B = preload("../blackline_study/blackline_model.gd")
const D = preload("../blackline_study/dropship2.gd")
const R = preload("../blackline_study/rig.gd")
const VI = preload("../blackline_study/victims.gd")
const A = preload("craft/g13_anvil_dropship_model.gd")
const UP := Vector3(0, 0, 1)
const FL := 18.12      # walking level on the sliding floor
const HX := 15.7      # half length of the sliding floor
static var WL := B.ramp([[30, 34, 40], [54, 61, 70], [82, 91, 102], [110, 121, 133], [138, 149, 161], [184, 194, 204]])
static var WD := B.ramp([[22, 25, 30], [40, 45, 53], [62, 69, 79], [86, 94, 105], [110, 119, 131], [154, 163, 174]])
static var DKP := B.ramp([[24, 27, 31], [44, 48, 55], [66, 72, 80], [90, 97, 106], [114, 121, 131], [156, 163, 172]])
static var DKQ := B.ramp([[21, 23, 27], [39, 43, 49], [59, 64, 72], [81, 87, 96], [104, 111, 120], [146, 152, 161]])
static var SHUT := B.ramp([[44, 46, 48], [78, 82, 86], [112, 117, 122], [144, 150, 155], [172, 178, 183], [212, 217, 221]])
static var RUB := B.ramp([[9, 9, 10], [17, 17, 19], [27, 27, 30], [38, 39, 42], [52, 54, 58], [84, 87, 93]])
static var COP := B.ramp([[60, 32, 20], [104, 58, 34], [146, 86, 50], [182, 114, 70], [206, 140, 94], [232, 180, 136]])
static var ORD := B.ramp([[40, 44, 34], [70, 76, 58], [102, 110, 84], [130, 138, 108], [154, 162, 130], [194, 200, 170]])
const WARM := Color(1.0, 0.86, 0.62, 0.985)
const CLOTH := {"yellow": [178, 138, 34], "red": [150, 46, 38], "green": [58, 104, 62], "purple": [98, 66, 128], "white": [176, 178, 176], "field": [98, 106, 82]}
static var T: Dictionary
static var MARK: Array = []
static var NO := 3      # hangar number: odd to port, even to starboard, 1 nearest the bow
static var COLS: Array = [3.2, 2.2, 3.6, 2.6, 3.2]
static var rng := RandomNumberGenerator.new()

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: B.bx(pt, T, x0, x1, -v1, -v0, z0, z1, rp, minf(c, minf(v1 - v0, z1 - z0) * 0.4))
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func face(pt, p: Array, n: Vector3, rp: Array) -> void:
	var c := Vector3.ZERO
	for w: Vector3 in p: c += w / p.size()
	K.fc(pt, T, p, c - n, rp)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void:
	var s := (c - a).cross(n).normalized() * w * 0.5
	M.dpoly(pt, T, [a - s + n * 0.012, c - s + n * 0.012, c + s + n * 0.012, a + s + n * 0.012], col, n)
static func num(pt, tx: String, o: Vector3, u: Vector3, h: float, n: Vector3, col: Color) -> void:
	var L := {"a": [[0, 1], [1, 1]], "b": [[1, 1], [1, .5]], "c": [[1, .5], [1, 0]], "d": [[0, 0], [1, 0]], "e": [[0, .5], [0, 0]], "f": [[0, 1], [0, .5]], "g": [[0, .5], [1, .5]]}
	for i in tx.length():
		for k in {"5": "afgcd", "6": "afgecd", "8": "abcdefg", "9": "abcdfg"}.get(tx[i], F.SEG.get(tx[i], "")):
			var a: Vector3 = o + u * h * (0.5 * L[k][0][0] + 0.78 * i) + UP * h * L[k][0][1]
			var c: Vector3 = o + u * h * (0.5 * L[k][1][0] + 0.78 * i) + UP * h * L[k][1][1]
			var d := (c - a).normalized() * h * 0.07
			strip(pt, a - d, c + d, h * 0.15, n, col)
static func hazard(pt, a: Vector3, c: Vector3, w: float, n: Vector3) -> void:      # yellow and black bar
	strip(pt, a, c, w, n, F.HAZ)
	var L := a.distance_to(c)
	var d := (c - a) / L
	var s := d.cross(n) * w * 0.5
	var k := int(L / (w * 1.6))
	for i in k:
		var p := a + d * (i + 0.25) * L / k
		M.dpoly(pt, T, [p - s + n * 0.02, p + d * w * 0.7 - s + n * 0.02, p + d * w * 1.3 + s + n * 0.02, p + d * w * 0.6 + s + n * 0.02], Color8(24, 24, 27), n)
static func rail(pt, a: Vector3, c: Vector3, h := 1.1) -> void:      # yellow hand rail
	var k := maxi(1, int(a.distance_to(c) / 1.8))
	for i in k + 1: rod(pt, a.lerp(c, float(i) / k), a.lerp(c, float(i) / k) + UP * h, 0.03, I.YEL, 6)
	for z: float in [h, h * 0.52]: rod(pt, a + UP * z, c + UP * z, 0.03, I.YEL, 6)
static func ladder(pt, a: Vector3, h: float, u: Vector3) -> void:
	for s: float in [-0.25, 0.25]: rod(pt, a + u * s, a + u * s + UP * h, 0.035, I.STL, 6)
	for i in int(h / 0.32): rod(pt, a - u * 0.25 + UP * (0.2 + i * 0.32), a + u * 0.25 + UP * (0.2 + i * 0.32), 0.018, I.STL, 5)
static func plates(pt, x0: float, x1: float, z0: float, z1: float, v: float, out: float, du: float, dz: float) -> void:      # wall armour in straight columns, facing the strip (out = -1) or the hull (+1)
	var n := maxi(1, int(round((x1 - x0) / du)))
	var w := (x1 - x0) / n
	var m := maxi(1, int(round((z1 - z0) / dz)))
	var h := (z1 - z0) / m
	for i in n:
		for j in m: panel(pt, q(x0 + i * w, v, z0 + j * h), Vector3(w, 0, 0), h, Vector3(0, -out, 0), i + j * 5)
static func panel(pt, o: Vector3, u: Vector3, h: float, n: Vector3, k: int) -> void:
	var L := u.length()
	var e := u / L
	var c := 0.22
	var g := 0.04
	var P := [[g + c, g], [L - g - c, g], [L - g, g + c], [L - g, h - g - c], [L - g - c, h - g], [g + c, h - g], [g, h - g - c], [g, g + c]].map(func(a): return o + e * a[0] + UP * a[1])
	K.pl(pt, T, P, n, 0.06, 0.04, WL, 0.02)
	match k % 7:
		2: for j in 5: strip(pt, o + e * L * 0.3 + UP * (h * 0.35 + j * 0.13) + n * 0.06, o + e * L * 0.7 + UP * (h * 0.35 + j * 0.13) + n * 0.06, 0.06, n, Color8(26, 29, 34))      # vent
		4: strip(pt, o + e * 0.45 + UP * (h - 0.35) + n * 0.06, o + e * 1.0 + UP * (h - 0.35) + n * 0.06, 0.14, n, Color8(196, 150, 44))
		5: K.pl(pt, T, [o + e * L * 0.3 + UP * h * 0.3 + n * 0.06, o + e * L * 0.7 + UP * h * 0.3 + n * 0.06, o + e * L * 0.7 + UP * h * 0.7 + n * 0.06, o + e * L * 0.3 + UP * h * 0.7 + n * 0.06], n, 0.05, 0.03, WD, 0.03)
static func crew(S, p: Vector3, yaw: float, col: String, pose := "stand") -> void:      # deck crew wear their job's colour, as on a carrier
	var keep := [VI.UN, VI.HM]
	var c: Array = CLOTH[col]
	var rp: Array = [0.26, 0.46, 0.70, 0.92, 1.12, 1.45].map(func(k): return Color8(int(minf(c[0] * k, 255)), int(minf(c[1] * k, 255)), int(minf(c[2] * k, 255))))
	if col != "field":
		VI.UN = rp
		VI.HM = rp
	var o := {"rifle": false, "root": VI.place(yaw, p)}
	var dn := func(s: float) -> Dictionary: return {"p": Vector3(0.04, s * 0.27, 0.86), "x": Vector3(0.12, 0, -1), "z": Vector3(0, s, 0), "curl": 0.5}
	match pose:
		"stand": o.merge({"rh": dn.call(1.0), "lh": dn.call(-1.0)})
		"guard": o.erase("rifle")
		"push": o.merge({"cpitch": -0.22, "fl": Vector3(0.26, -0.12, 0), "fr": Vector3(-0.26, 0.12, 0), "pel": Vector3(-0.04, 0, 0.87), "rh": {"p": Vector3(0.44, 0.19, 1.06), "x": Vector3(1, 0, 0.3), "z": Vector3(0, 0.3, 1), "curl": 0.8}, "lh": {"p": Vector3(0.44, -0.19, 1.06), "x": Vector3(1, 0, 0.3), "z": Vector3(0, -0.3, 1), "curl": 0.8}})
		"wave": o.merge({"rh": {"p": Vector3(0.22, 0.34, 1.80), "x": Vector3(0, 0, 1), "z": Vector3(-1, 0, 0), "curl": 0.7}, "lh": {"p": Vector3(0.22, -0.34, 1.80), "x": Vector3(0, 0, 1), "z": Vector3(-1, 0, 0), "curl": 0.7}})
		"point": o.merge({"rh": {"p": Vector3(0.50, 0.26, 1.42), "x": Vector3(1, 0, 0.05), "z": Vector3(0, 0, 1), "curl": 0.2}, "lh": dn.call(-1.0)})
		"work": o.merge({"hpitch": -0.25, "rh": {"p": Vector3(0.40, 0.12, 1.34), "x": Vector3(1, -0.2, 0.2), "z": Vector3(0, 0, 1), "curl": 0.9}, "lh": {"p": Vector3(0.38, -0.14, 1.24), "x": Vector3(1, 0.2, 0.1), "z": Vector3(0, 0, 1), "curl": 0.9}})
		"kneel": o.merge({"pel": Vector3(-0.05, 0, 0.50), "cpitch": -0.35, "hpitch": -0.3, "fl": Vector3(0.32, -0.13, 0), "fr": Vector3(-0.42, 0.13, 0.04), "frpitch": -1.1, "rh": {"p": Vector3(0.44, 0.10, 0.52), "x": Vector3(1, 0, -0.6), "z": Vector3(0, 0, 1), "curl": 0.9}, "lh": {"p": Vector3(0.40, -0.12, 0.44), "x": Vector3(1, 0, -0.6), "z": Vector3(0, 0, 1), "curl": 0.9}})
	VI.build(S, T, VI.full(o))
	if pose == "wave":
		var X: Transform3D = o.root
		for s: float in [-1.0, 1.0]: B.rod(M.part(S, 6), T, X * Vector3(0.22, s * 0.34, 1.86), X * Vector3(0.22, s * 0.40, 2.24), 0.028, [Color(1.0, 0.45, 0.12), Color(1.0, 0.45, 0.12), Color(1.0, 0.5, 0.15), Color(1.0, 0.55, 0.2), Color(1.0, 0.6, 0.25), Color(1.0, 0.7, 0.35)], 6)
	VI.UN = keep[0]
	VI.HM = keep[1]
static func bot(S, p: Vector3, yaw: float, step := 0.0, slope := 0.0) -> void:
	var o: Dictionary = B.low_ready()
	if step != 0.0:
		var f := 0.30 * step
		o.merge({"pel": Vector3(0, 0, 1.09), "fl": Vector3(f, -0.13, f * slope), "fr": Vector3(-f, 0.13, -f * slope + 0.02)}, true)
	o["root"] = VI.place(yaw, p)
	R.build(S, T, o)

# ------------------------------------------------------------ the room
static func room(S, zb: float, near := 14.0, side := true, lift := 0) -> void:
	var pt := M.part(S)
	b(pt, -17.0, 17.0, 45.5, 46.3, 16.0, 18.0, WL, 0.0)
	for w: Array in [[-17.0, -15.1, 18.0, 24.6], [-12.9, -11.0, 18.0, 24.6], [-0.4, 0.4, 18.0, 24.6], [11.0, 17.0, 18.0, 24.6], [-15.1, -12.9, 21.0, 24.6], [-17.0, 17.0, 24.6, 32.0]]: b(pt, w[0], w[1], 45.56, 46.24, w[2], w[3], WD, 0.0)
	face(pt, [q(-17, 45.5, 32.02), q(17, 45.5, 32.02), q(17, 46.3, 32.02), q(-17, 46.3, 32.02)], UP, I.SEC)
	for o: float in [-1.0, 1.0]:
		var v := 45.56 if o < 0.0 else 46.24
		for w: Array in [[-16.1, -15.2, 18.1, 24.6], [-12.8, -11.4, 18.1, 24.6], [11.4, 16.1, 18.1, 24.6], [-16.1, 16.1, 26.2, 32.0]]: plates(pt, w[0], w[1], w[2], w[3], v, o, 2.6, 1.9)
	if side: _aft(pt, lift)
	_floor(pt, zb, near)

static func _aft(pt, lift := 1) -> void:      # aft wall. The squad lift from the robot vault runs inside it: 0 = its door shut, 1 = open, 2 = that part left out
	var v0 := 24.0 if lift == 0 else 29.7
	b(pt, -17.0, -16.1, v0, 45.5, 16.0, 32.0, WD, 0.0)
	if lift: b(pt, -17.0, -16.1, 24.0, 29.7, 25.6 if lift == 2 else 20.75, 32.0, WD, 0.0)
	if lift == 1: b(pt, -17.0, -16.1, 24.0, 29.7, 16.0, 18.1, WD, 0.0)
	face(pt, [q(-17, 24, 32.02), q(-16.1, 24, 32.02), q(-16.1, 45.5, 32.02), q(-17, 45.5, 32.02)], UP, I.SEC)
	for j in 6:
		for i in 8:
			if i < 2 and j < (4 if lift == 2 else 1): continue
			panel(pt, q(-16.1, 24.1 + i * 2.65 + (0.1 if i == 2 else 0.0), 18.3 + j * 2.27 + (0.25 if j == 1 and i < 2 else 0.0)), Vector3(0, -2.65 + (0.1 if i == 2 else 0.0), 0), 2.27 - (0.25 if j == 1 and i < 2 else 0.0), Vector3(1, 0, 0), i + j * 5)
	if lift < 2:
		for v: float in [24.12, 29.62]: b(pt, -16.12, -15.96, v - 0.10, v + 0.10, 18.1, 20.85, I.YEL, 0.03)
		b(pt, -16.12, -15.96, 24.02, 29.72, 20.72, 20.95, I.YEL, 0.03)
		strip(pt, q(-15.96, 24.6, 20.83), q(-15.96, 29.1, 20.83), 0.10, Vector3(1, 0, 0), Color(0.35, 1.0, 0.5, 0.985) if lift else F.REDL)
	if lift == 0:
		for k in 2: b(pt, -16.12, -16.02, 24.24 + k * 2.64, 26.86 + k * 2.64, 18.12, 20.72, WL, 0.05)
	if lift == 1:      # the lift car behind the door
		b(pt, -17.72, -17.64, 24.0, 29.62, 18.1, 20.7, SHUT, 0.0)
		b(pt, -17.68, -16.1, 24.0, 29.62, 17.95, 18.11, DKP, 0.0)
		b(pt, -17.72, -16.1, 23.96, 24.04, 16.0, 20.95, WD, 0.0)
		b(pt, -17.72, -16.12, 29.60, 29.70, 18.1, 20.75, WL, 0.0)
		b(pt, -17.72, -16.95, 23.96, 29.7, 20.7, 20.95, WD, 0.0)
		strip(pt, q(-17.63, 24.3, 20.4), q(-17.63, 29.4, 20.4), 0.12, Vector3(1, 0, 0), WARM)
	for v: float in [29.86, 35.1, 40.4]:      # ribs
		b(pt, -16.05, -15.80, v - 0.12, v + 0.16, 18.3, 32.0, I.STL)
		face(pt, [q(-16.05, v - 0.12, 32.03), q(-15.8, v - 0.12, 32.03), q(-15.8, v + 0.16, 32.03), q(-16.05, v + 0.16, 32.03)], UP, I.SEC)
	hazard(pt, q(-16.55, 23.99, 26.0 if lift == 2 else 21.0), q(-16.55, 23.99, 31.8), 0.7, Vector3(0, 1, 0))
	num(pt, "%02d" % NO, q(-15.99, 30.5, 22.8), Vector3(0, -1, 0), 3.0, Vector3(1, 0, 0), F.WHT)

static func slice(S) -> void:      # a strip of the hangar next to its aft wall, for the cut through the squad lift
	var pt := M.part(S)
	_aft(pt, 2)
	b(pt, -16.05, -13.4, 24.4, 45.2, 17.05, 18.0, F.N1, 0.05)
	face(pt, [q(-13.39, 24.45, 17.1), q(-13.39, 45.15, 17.1), q(-13.39, 45.15, 17.95), q(-13.39, 24.45, 17.95)], Vector3(1, 0, 0), I.SEC)
	for j in 7: face(pt, [q(-16.0, 24.45 + j * 2.96, 18.12), q(-13.45, 24.45 + j * 2.96, 18.12), q(-13.45, 27.36 + j * 2.96, 18.12), q(-16.0, 27.36 + j * 2.96, 18.12)], UP, DKP if j % 3 else DKQ)
	hazard(pt, q(-16.0, 24.62, 18.13), q(-13.45, 24.62, 18.13), 0.40, UP)
	b(pt, -17.0, -13.4, 45.5, 46.3, 16.0, 32.0, WD, 0.0)
	face(pt, [q(-13.39, 45.5, 16.0), q(-13.39, 46.3, 16.0), q(-13.39, 46.3, 32.0), q(-13.39, 45.5, 32.0)], Vector3(1, 0, 0), I.SEC)
	racks4(S, 3)
	crew(S, q(-14.7, 37.4, FL), 2.6, "yellow", "wave")

static func _floor(pt, zb: float, near: float) -> void:      # floor of the hangar and the strip in front of it
	b(pt, -17.0, 17.0, near, 46.2, 14.4, 15.96, I.SEC, 0.0)
	face(pt, [q(-17, near, 15.97), q(17, near, 15.97), q(17, 45.5, 15.97), q(-17, 45.5, 15.97)], UP, WD)
	for i in 9:
		for j in 11:
			var x := -17.0 + i * 3.78
			var v := 4.0 + j * 3.8
			if v + 3.8 <= near + 0.1: continue
			v = maxf(v, near)
			var w := minf(v + 3.8, 45.5)
			face(pt, [q(x + 0.04, v + 0.04, 16.0), q(x + 3.72, v + 0.04, 16.0), q(x + 3.72, w - 0.04, 16.0), q(x + 0.04, w - 0.04, 16.0)], UP, DKQ if (i * 7 + j * 5) % 3 else DKP)
	for x: float in [-11.5, 0.0, 11.5]:      # three crane rails on sleepers
		b(pt, x - 0.45, x + 0.45, near + 0.2, 45.3, 16.0, 16.14, I.DK)
		b(pt, x - 0.09, x + 0.09, near + 0.2, 45.3, 16.14, 16.44, I.STL)
		b(pt, x - 0.17, x + 0.17, near + 0.2, 45.3, 16.44, 16.56, I.STL)
		for k in 27: if 4.6 + k * 1.52 > near: b(pt, x - 0.62, x + 0.62, 4.6 + k * 1.52, 4.85 + k * 1.52, 16.0, 16.18, I.STL)
	for x: float in [-5.75, 5.75]:      # toothed racks the floor climbs along
		b(pt, x - 0.2, x + 0.2, near + 0.2, 45.3, 16.0, 16.30, I.STL)
		for k in 150: if 4.3 + k * 0.272 > near + 0.2: face(pt, [q(x - 0.2, 4.3 + k * 0.272, 16.30), q(x + 0.2, 4.3 + k * 0.272, 16.30), q(x + 0.2, 4.40 + k * 0.272, 16.42), q(x - 0.2, 4.40 + k * 0.272, 16.42)], q(0, -1, 0.8).normalized(), I.STL)
	strip(pt, q(-16.6, 23.4, 16.0), q(16.6, 23.4, 16.0), 0.5, UP, F.HAZ)

static func backwall(S, open: Array) -> void:      # everything hung on the back wall: it stays put when the floor slides
	var pt := M.part(S)
	var N := Vector3(0, 1, 0)      # toward the strip
	for k in 2:
		var x := -5.7 if k == 0 else 5.7
		b(pt, x - 5.5, x + 5.5, 44.95, 45.5, 24.7, 25.75, SHUT, 0.18)      # shutter drum housing
		b(pt, x + 5.35, x + 5.75, 44.8, 45.5, 24.75, 25.5, DKP, 0.06)      # its motor
		hazard(pt, q(x - 5.3, 44.95, 25.0), q(x + 5.1, 44.95, 25.0), 0.3, N)
		num(pt, str(2 * NO - 1 + k), q(x - 0.4, 44.95, 25.26), Vector3(1, 0, 0), 0.40, N, F.WHT)
		for e: float in [-5.42, 5.42]: b(pt, x + e - 0.12, x + e + 0.12, 45.1, 45.56, 18.05, 24.7, I.STL)      # tracks
		var h: float = open[k]      # height of the bottom of the shutter above the sill
		var z := 24.7
		while z > 18.1 + h + 0.05:
			var z0 := maxf(z - 0.34, 18.1 + h)
			b(pt, x - 5.32, x + 5.32, 45.20, 45.34, z0 + 0.015, z, SHUT, 0.05)
			z -= 0.34
		b(pt, x - 5.32, x + 5.32, 45.16, 45.38, 18.1 + h - 0.02, 18.1 + h + 0.24, I.YEL)
		if h < 3.0: num(pt, str(2 * NO - 1 + k), q(x - 0.8, 45.18, 20.6), Vector3(1, 0, 0), 2.2, N, F.WHT)
		var g := Color(0.35, 1.0, 0.5, 0.985) if h > 3.0 else F.REDL      # lamp: green = platform here, red = keep clear
		for e: float in [-5.75, 5.75]:
			b(pt, x + e - 0.10, x + e + 0.10, 45.2, 45.5, 21.6, 22.3, I.DK)
			strip(pt, q(x + e, 45.2, 21.7), q(x + e, 45.2, 22.2), 0.13, N, g)
	b(pt, -15.2, -12.8, 45.3, 45.55, 18.1, 21.1, I.STL)      # crew door
	b(pt, -15.0, -13.0, 45.2, 45.4, 18.15, 20.95, WD, 0.04)
	b(pt, -14.55, -13.45, 45.12, 45.25, 19.8, 20.4, I.DK)
	for z: float in [18.7, 20.6]: rod(pt, q(-14.8, 45.16, z), q(-13.2, 45.16, z), 0.035, I.STL)
	strip(pt, q(-15.0, 45.28, 21.35), q(-13.0, 45.28, 21.35), 0.16, N, WARM)
	# catwalk with rails, under it duct, pipes and cable trays
	b(pt, -12.0, 16.1, 43.9, 45.5, 27.50, 27.62, DKP)
	for k in 48: strip(pt, q(-11.8 + k * 0.58, 44.0, 27.62), q(-11.8 + k * 0.58, 45.4, 27.62), 0.09, UP, Color8(34, 37, 43))
	rail(pt, q(-11.9, 43.95, 27.62), q(16.0, 43.95, 27.62))
	for k in 6: rod(pt, q(-11.0 + k * 5.2, 45.5, 26.3), q(-11.0 + k * 5.2, 44.1, 27.5), 0.06, I.STL)
	ladder(pt, q(11.9, 45.2, 18.1), 9.5, Vector3(1, 0, 0))
	rod(pt, q(-12.4, 45.0, 26.45), q(16.0, 45.0, 26.45), 0.36, I.STL, 14)
	for k in 9: rod(pt, q(-11.6 + k * 3.3, 45.0, 26.45), q(-11.4 + k * 3.3, 45.0, 26.45), 0.40, WD, 14)
	for k in 3: rod(pt, q(-16.0, 45.30, 28.9 + k * 0.24), q(16.0, 45.30, 28.9 + k * 0.24), 0.07, [COP, I.STL, I.YEL][k], 7)
	strip(pt, q(-11.0, 45.42, 30.6), q(15.5, 45.42, 30.6), 0.34, N, WARM)
	strip(pt, q(-11.0, 44.1, 27.45), q(15.5, 44.1, 27.45), 0.14, N, F.REDL)
	# fuel, power and coolant post
	b(pt, 12.6, 15.9, 45.0, 45.5, 18.4, 23.2, WD, 0.06)
	for k in 2:
		var c := q(13.45 + k * 1.65, 44.85, 21.9)
		K.ring(pt, T, c, N, 0.66, -0.16, 0.66, -0.12, I.STL, false, 20)
		K.ring(pt, T, c, N, 0.0, -0.12, 0.66, -0.12, I.STL, false, 20)
		K.ring(pt, T, c, N, 0.52, -0.12, 0.52, 0.18, RUB if k == 0 else COP, false, 20)
		K.ring(pt, T, c, N, 0.0, 0.18, 0.66, 0.18, I.STL, false, 20)
		K.ring(pt, T, c, N, 0.0, 0.24, 0.14, 0.24, I.YEL, false, 10)
		b(pt, 13.05 + k * 1.65, 13.85 + k * 1.65, 44.86, 45.02, 19.0, 20.5, DKP)
		strip(pt, q(13.2 + k * 1.65, 44.86, 20.1), q(13.7 + k * 1.65, 44.86, 20.1), 0.4, N, F.BLUE)
		for e in 3: B.disc(pt, T, q(13.2 + k * 1.65 + e * 0.25, 44.85, 19.4), N, 0.08, [Color8(210, 60, 44), Color8(220, 170, 50), Color8(80, 180, 90)][e], 10)
	for k in 3: rod(pt, q(12.8 + k * 0.5, 45.2, 23.2), q(12.8 + k * 0.5, 45.2, 26.2), 0.08, [RUB, COP, I.STL][k], 8)

static func racks4(S, n: int) -> void:      # charging racks, between the squad lift and the next rib
	var pt := M.part(S)
	var N := Vector3(1, 0, 0)
	for k in n:
		var v := 30.72 + k * 1.15
		K.rack(S, M.sub(T, q(-15.62, v, 18.34), 0.0), 1.0)
		b(pt, -16.1, -15.35, v - 0.42, v + 0.42, 18.26, 18.34, I.STL)
		strip(pt, q(-16.03, v, 20.9), q(-16.03, v, 21.5), 0.5, N, F.REDL)
		var o: Dictionary = K.rack_pose()
		o["root"] = VI.place(0.0, q(-15.62, v, 18.34))
		R.build(S, T, o)

static func sidewall(S, racks: int) -> void:      # aft wall: robot racks below, control room above
	var pt := M.part(S)
	var N := Vector3(1, 0, 0)
	racks4(S, racks)
	b(pt, -16.1, -12.2, 38.6, 45.5, 27.40, 27.62, DKP)      # control room
	b(pt, -16.1, -12.2, 38.6, 38.8, 27.62, 28.55, WL)
	b(pt, -12.4, -12.2, 38.6, 43.8, 27.62, 28.55, WL)
	for w: Array in [[-16.1, -12.2, 38.6, 38.8], [-12.4, -12.2, 38.6, 45.5]]: b(pt, w[0], w[1], w[2], w[3], 30.5, 30.95, WL)
	for x: float in [-16.0, -14.15, -12.3]: b(pt, x - 0.09, x + 0.09, 38.62, 38.8, 28.5, 30.55, I.STL)
	for v: float in [40.4, 42.1, 43.7]: b(pt, -12.4, -12.22, v - 0.09, v + 0.09, 28.5, 30.55, I.STL)
	for k in 3: rod(pt, q(-16.0, 39.4 + k * 2.6, 25.4), q(-12.6, 39.4 + k * 2.6, 27.4), 0.10, I.STL)
	b(pt, -13.3, -12.5, 39.1, 43.4, 27.62, 28.45, I.DK)      # desks along the window
	for k in 3: M.dpoly(pt, T, [q(-13.25, 39.3 + k * 1.4, 28.5), q(-13.25, 40.5 + k * 1.4, 28.5), q(-12.75, 40.5 + k * 1.4, 28.95), q(-12.75, 39.3 + k * 1.4, 28.95)], F.BLUE, Vector3(-0.7, 0, 0.7))
	strip(pt, q(-15.95, 39.5, 30.0), q(-15.95, 45, 30.0), 0.25, N, WARM)
	crew(S, q(-13.8, 40.2, 27.62), 0.1, "yellow", "work")
	crew(S, q(-13.8, 42.4, 27.62), 0.0, "white", "work")
	strip(pt, q(-12.19, 38.8, 27.5), q(-12.19, 45.0, 27.5), 0.16, N, F.REDL)

static func crane(S, x: float, v: float, drop: float) -> void:
	var pt := M.part(S)
	for r: Array in [[25.4, -16.1], [43.2, -11.9]]:
		b(pt, r[1], 16.1, r[0] - 0.24, r[0] + 0.24, 30.75, 30.85, I.YEL)
		b(pt, r[1], 16.1, r[0] - 0.06, r[0] + 0.06, 30.25, 30.75, I.YEL)
		b(pt, r[1], 16.1, r[0] - 0.24, r[0] + 0.24, 30.15, 30.25, I.YEL)
		for k in 6:
			b(pt, -10.9 + k * 5.2, -10.6 + k * 5.2, r[0] - 0.12, r[0] + 0.12, 30.85, 32.0, I.STL)
			face(pt, [q(-10.9 + k * 5.2, r[0] - 0.12, 32.03), q(-10.6 + k * 5.2, r[0] - 0.12, 32.03), q(-10.6 + k * 5.2, r[0] + 0.12, 32.03), q(-10.9 + k * 5.2, r[0] + 0.12, 32.03)], UP, I.SEC)
	for e: float in [-0.75, 0.75]:
		b(pt, x + e - 0.14, x + e + 0.14, 25.1, 43.5, 29.45, 30.12, I.YEL)
		strip(pt, q(x + e, 25.09, 29.5), q(x + e, 25.09, 30.1), 0.24, Vector3(0, 1, 0), Color8(24, 24, 27))
	for r: float in [25.4, 43.2]: b(pt, x - 1.1, x + 1.1, r - 0.3, r + 0.3, 30.0, 30.24, I.DK)
	b(pt, x - 1.0, x + 1.0, v - 0.75, v + 0.75, 30.13, 30.42, DKP)      # trolley: drum, motor
	rod(pt, q(x - 0.7, v, 30.72), q(x + 0.35, v, 30.72), 0.30, I.STL, 14)
	rod(pt, q(x + 0.35, v, 30.72), q(x + 0.95, v, 30.72), 0.22, DKP, 12)
	for e: float in [-0.18, 0.18]: rod(pt, q(x + e, v, 30.4), q(x + e, v, drop + 1.15), 0.022, RUB, 5)
	b(pt, x - 0.28, x + 0.28, v - 0.12, v + 0.12, drop + 0.85, drop + 1.2, I.YEL, 0.05)
	for e: Array in [[-0.8, -0.35], [0.8, -0.35], [0.8, 0.35], [-0.8, 0.35]]: rod(pt, q(x, v, drop + 0.85), q(x + e[0], v + e[1], drop + 0.02), 0.018, RUB, 5)
	b(pt, x - 0.92, x + 0.92, v - 0.46, v + 0.46, drop - 0.5, drop, ORD, 0.06)      # roof launcher reload: a box of six missiles
	for k in 6: B.disc(pt, T, q(x + 0.93, v - 0.28 + 0.28 * (k % 3), drop - 0.37 + 0.24 * int(k / 3.0)), Vector3(1, 0, 0), 0.10, Color8(170, 52, 40), 9)
	hazard(pt, q(x - 0.85, v - 0.465, drop - 0.25), q(x + 0.85, v - 0.465, drop - 0.25), 0.14, Vector3(0, 1, 0))

## The sliding floor, middle at v = vc, with wheels, drives and tie-down points.
static func tray(S, vc: float) -> void:
	var pt := M.part(S, 0.0, 0.2)
	var a := vc - 10.4
	var c := vc + 10.4
	b(pt, -HX, HX, a, c, 17.05, 18.0, F.N1, 0.05)
	for i in 10:
		for j in 7:
			var x := -HX + 0.55 + i * 1.46 * 1.0 * (2.0 * HX - 1.1) / 14.6
			var w := (2.0 * HX - 1.1) / 10.0
			x = -HX + 0.55 + i * w
			var v := a + 0.55 + j * 2.815
			var p := [q(x + 0.03, v + 0.03, 18.0), q(x + w - 0.03, v + 0.03, 18.0), q(x + w - 0.03, v + 2.785, 18.0), q(x + 0.03, v + 2.785, 18.0)]
			K.pl(pt, T, p, UP, 0.12, 0.03, DKP if (i * 5 + j * 3) % 4 else DKQ, 0.02, false)
			for e: Array in [[0.25, 0.25], [0.75, 0.75]]:      # tie-down cups
				var o := q(x + w * e[0], v + 2.8 * e[1], 18.125)
				B.disc(pt, T, o, UP, 0.13, Color8(20, 21, 24), 10)
				M.dline(pt, T, o + Vector3(-0.11, 0, 0.006), o + Vector3(0.11, 0, 0.006), Color8(170, 176, 184), UP)
				M.dline(pt, T, o + Vector3(0, -0.11, 0.006), o + Vector3(0, 0.11, 0.006), Color8(170, 176, 184), UP)
	for e: float in [-1.0, 1.0]:
		hazard(pt, q(-HX + 0.1, vc + e * 10.12, 18.02), q(HX - 0.1, vc + e * 10.12, 18.02), 0.40, UP)
		hazard(pt, q(e * (HX - 0.28), a + 0.5, 18.02), q(e * (HX - 0.28), c - 0.5, 18.02), 0.40, UP)
	for x: float in [-13.6, 13.6]:
		for v: float in [a + 1.6, c - 1.6]: strip(pt, q(x - 0.2, v, 18.13), q(x + 0.2, v, 18.13), 0.4, UP, F.REDL)
	strip(pt, q(-13.0, vc, 18.125), q(14.6, vc, 18.125), 0.16, UP, Color8(206, 208, 210))      # nose wheel line
	hazard(pt, q(-HX + 0.2, a, 17.52), q(HX - 0.2, a, 17.52), 0.42, Vector3(0, 1, 0))
	for x: float in [-11.5, 0.0, 11.5]:      # bogies: four pairs of steel wheels on every rail
		b(pt, x - 0.42, x - 0.24, a + 0.3, c - 0.3, 16.72, 17.06, I.DK)
		b(pt, x + 0.24, x + 0.42, a + 0.3, c - 0.3, 16.72, 17.06, I.DK)
		for k in 8:
			var v := a + 0.75 + k * 2.75
			rod(pt, q(x - 0.15, v, 16.81), q(x + 0.15, v, 16.81), 0.25, I.STL, 14)
			rod(pt, q(x - 0.50, v, 16.81), q(x + 0.50, v, 16.81), 0.07, I.STL, 8)
	for x: float in [-5.75, 5.75]:      # drives: motor, gearbox, pinion on the rack
		for v: float in [a + 0.9, c - 1.6]:
			b(pt, x + 0.28, x + 0.85, v - 0.42, v + 0.42, 16.42, 17.06, I.YEL, 0.06)
			rod(pt, q(x + 0.85, v, 16.76), q(x + 1.95, v, 16.76), 0.27, F.N2, 14)
			for k in 6: rod(pt, q(x + 1.0 + k * 0.15, v, 16.76), q(x + 1.05 + k * 0.15, v, 16.76), 0.31, F.N1, 14)
			rod(pt, q(x - 0.18, v, 16.64), q(x + 0.28, v, 16.64), 0.24, I.STL, 12)

static func chain(S, vc: float) -> void:      # power and fuel follow the floor in a folding chain
	var pt := M.part(S)
	var c := vc + 10.0      # where it joins the floor
	var m := (45.0 + c) * 0.5 - 4.6      # bend
	var P: Array = []
	var v := 45.0
	while v > m: P.append(q(8.4, v, 16.16)); v -= 0.30
	for k in 9: P.append(q(8.4, m - sin(PI * k / 8.0) * 0.30, 16.46 - cos(PI * k / 8.0) * 0.30))
	v = m
	while v < c: P.append(q(8.4, v, 16.76)); v += 0.30
	for i in P.size() - 1:
		var d: Vector3 = (P[i + 1] - P[i]) * 0.44
		if d.length() < 0.01: continue
		var o: Vector3 = (P[i] + P[i + 1]) * 0.5
		var n := d.normalized().cross(Vector3(1, 0, 0))
		F.blk(pt, T, o - n * 0.09, Vector3(0.34, 0, 0), d, n * 0.18, RUB if i % 2 else I.DK, 0.95)

static func arms(S, vc: float) -> void:      # telescoping arms that hold the floor square to the wall
	var pt := M.part(S)
	if vc > 34.0: return
	for x: float in [-9.0, 13.2]:
		var a := vc + 10.4
		var L := 45.4 - a
		for k in 3:
			var h := 0.30 - k * 0.07
			b(pt, x - h, x + h, a + L * (2 - k) / 3.0 - 0.2 * float(k < 2), a + L * (3 - k) / 3.0, 17.52 - h, 17.52 + h, [F.N2, I.STL, SHUT][k], 0.04)

# ------------------------------------------------------------ things that roll
static func loader(S, x: float, v: float, h: float, i := -1) -> void:      # pod loader: flat robot cart, scissor table, ring that grips the pod. h = pod nose above the floor
	var pt := M.part(S)
	var z := FL
	b(pt, x - 0.92, x + 0.92, v - 0.82, v + 0.82, z + 0.12, z + 0.36, I.YEL, 0.05)
	hazard(pt, q(x - 0.88, v - 0.825, z + 0.24), q(x + 0.88, v - 0.825, z + 0.24), 0.16, Vector3(0, 1, 0))
	hazard(pt, q(x + 0.925, v - 0.78, z + 0.24), q(x + 0.925, v + 0.78, z + 0.24), 0.16, Vector3(1, 0, 0))
	for e: Array in [[-0.66, -0.86], [0.66, -0.86], [-0.66, 0.86], [0.66, 0.86]]: rod(pt, q(x + e[0], v + e[1] - 0.09, z + 0.17), q(x + e[0], v + e[1] + 0.09, z + 0.17), 0.17, RUB, 12)
	var t := z + maxf(h + 0.10, 0.46)      # table top
	for s: float in [-0.7, 0.7]:
		rod(pt, q(x - 0.7, v + s, z + 0.38), q(x + 0.7, v + s, t - 0.04), 0.04, I.STL, 6)
		rod(pt, q(x + 0.7, v + s, z + 0.38), q(x - 0.7, v + s, t - 0.04), 0.04, I.STL, 6)
	b(pt, x - 0.80, x + 0.80, v - 0.78, v + 0.78, t - 0.05, t + 0.03, DKP, 0.02)
	for a in 4:
		var d := Vector3(cos(TAU * (a + 0.5) / 4.0), sin(TAU * (a + 0.5) / 4.0), 0)
		rod(pt, q(x, v, t) + d * 0.80, q(x, v, t + 0.95) + d * 0.76, 0.045, I.STL, 6)
	K.ring(pt, T, q(x, v, t + 0.92), UP, 0.74, -0.05, 0.74, 0.05, I.YEL, false, 20)
	K.ring(pt, T, q(x, v, t + 0.92), UP, 0.66, 0.05, 0.74, 0.05, I.YEL, false, 20)
	if i < 0:
		var n0: int = S.size()
		D.stand_in(S, T, 0.0)
		K.move(S, n0, K.at(q(x, v, z + maxf(h, 0.36))))

static func stand(S, x0: float, x1: float, v0: float, v1: float, h: float) -> void:      # yellow maintenance stand
	var pt := M.part(S)
	var z := FL
	b(pt, x0, x1, v0, v1, z + h - 0.12, z + h, DKP)
	for x: float in [x0 + 0.06, x1 - 0.06]:
		for v: float in [v0 + 0.06, v1 - 0.06]:
			b(pt, x - 0.05, x + 0.05, v - 0.05, v + 0.05, z + 0.18, z + h, I.YEL)
			rod(pt, q(x - 0.05, v, z + 0.11), q(x + 0.05, v, z + 0.11), 0.11, RUB, 10)
	for v: float in [v0 + 0.06, v1 - 0.06]:
		rod(pt, q(x0, v, z + 0.4), q(x1, v, z + h - 0.3), 0.03, I.YEL, 5)
		rod(pt, q(x1, v, z + 0.4), q(x0, v, z + h - 0.3), 0.03, I.YEL, 5)
	rail(pt, q(x0, v0 + 0.04, z + h), q(x1, v0 + 0.04, z + h))
	rail(pt, q(x0 + 0.04, v0, z + h), q(x0 + 0.04, v1, z + h))
	var n := int(h / 0.30)      # steps on the forward side
	for k in n:
		var f := float(k + 1) / (n + 1)
		b(pt, x1 + 0.12 + (1.0 - f) * h * 0.8 - 0.14, x1 + 0.12 + (1.0 - f) * h * 0.8 + 0.14, v0 + 0.2, v0 + 1.1, z + h * f - 0.04, z + h * f, DKP)
	for v: float in [v0 + 0.16, v0 + 1.14]:
		rod(pt, q(x1 + 0.1 + h * 0.8, v, z + 0.05), q(x1, v, z + h), 0.05, I.YEL, 6)
		rod(pt, q(x1 + 0.1 + h * 0.8, v, z + 1.05), q(x1, v, z + h + 1.05), 0.03, I.YEL, 6)

static func cart(S, x: float, v: float, col: Array) -> void:      # tool cart
	var pt := M.part(S)
	b(pt, x - 0.45, x + 0.45, v - 0.28, v + 0.28, FL + 0.16, FL + 0.95, col, 0.03)
	for k in 4: strip(pt, q(x - 0.38, v - 0.285, FL + 0.28 + k * 0.19), q(x + 0.38, v - 0.285, FL + 0.28 + k * 0.19), 0.025, Vector3(0, 1, 0), Color8(26, 26, 28))
	for e: float in [-0.34, 0.34]: rod(pt, q(x + e, v - 0.3, FL + 0.09), q(x + e, v + 0.3, FL + 0.09), 0.09, RUB, 8)
	b(pt, x - 0.3, x + 0.05, v - 0.15, v + 0.1, FL + 0.95, FL + 1.08, I.STL)

static func chock(S, x: float, v: float) -> void: b(M.part(S), x - 0.16, x + 0.16, v - 0.10, v + 0.10, FL, FL + 0.16, I.YEL, 0.05)

# ------------------------------------------------------------ the double lift
static func lift(S, zs: Array, zb: float) -> void:
	var pt := M.part(S)
	var low := maxf(I.GAL, zb)
	for k in 2:
		var x := -5.7 if k == 0 else 5.7
		var z: float = zs[k]
		for e: float in [-1.0, 1.0]:
			for v: float in [I.LY0 + 1.6, I.LY1 - 1.6]:      # T rails on brackets
				var rx := x + e * 5.42
				b(pt, rx - 0.05, rx + 0.05, v - 0.16, v + 0.16, low, 24.9, I.STL)
				b(pt, rx - e * 0.13 - 0.05, rx - e * 0.13 + 0.05, v - 0.05, v + 0.05, low, 24.9, SHUT)
				for j in int((24.9 - low) / 2.6): b(pt, minf(rx, rx + e * 0.24), maxf(rx, rx + e * 0.24), v - 0.3, v + 0.3, low + 1.2 + j * 2.6, low + 1.4 + j * 2.6, I.DK)
		if z > zb: platform(S, x, z)
		for e: float in [-1.0, 1.0]:      # four falls of twin rope at each end
			for v: float in [I.LY0 + 1.05, I.LY1 - 1.05]:
				for d: float in [-0.07, 0.07]: rod(pt, q(x + e * 4.95, v + d, maxf(z + 0.35, zb)), q(x + e * 4.95, v + d, 25.7), 0.022, RUB, 5)
	b(pt, -0.09, 0.09, 46.5, 47.0, low, 24.9, WL)      # posts between the platforms
	b(pt, -0.09, 0.09, 55.2, 55.7, low, 24.9, WL)
	for j in int((24.9 - low) / 5.2):
		rod(pt, q(0, 46.8, low + j * 5.2), q(0, 55.4, low + 5.2 + j * 5.2), 0.06, WL, 6)
		rod(pt, q(0, 55.4, low + j * 5.2), q(0, 46.8, low + 5.2 + j * 5.2), 0.06, WL, 6)

static func platform(S, x: float, z: float) -> void:
	var pt := M.part(S)
	var a := I.LY0
	var c := I.LY1
	b(pt, x - 5.25, x + 5.25, a, c, z - 0.16, z, DKP, 0.02)
	for i in 6: strip(pt, q(x - 5.1, a + 0.8 + i * 1.5, z), q(x + 5.1, a + 0.8 + i * 1.5, z), 0.05, UP, Color8(30, 32, 37))
	for e: float in [-1.75, 0.0, 1.75]: strip(pt, q(x + e, a + 0.6, z), q(x + e, c - 0.6, z), 0.10, UP, Color8(200, 202, 204))
	for v: float in [a, c - 0.22, (a + c) * 0.5]:      # girders with the holes real ones have
		b(pt, x - 5.25, x + 5.25, v, v + 0.22, z - 0.95, z - 0.78, F.N2)
		b(pt, x - 5.25, x + 5.25, v + 0.06, v + 0.16, z - 0.95, z - 0.16, F.N1)
		for i in 9: b(pt, x - 4.9 + i * 1.2, x - 4.78 + i * 1.2, v - 0.01, v + 0.23, z - 0.95, z - 0.16, F.N2)
	hazard(pt, q(x - 5.2, c, z - 0.08), q(x + 5.2, c, z - 0.08), 0.15, Vector3(0, -1, 0))
	hazard(pt, q(x - 5.2, a, z - 0.08), q(x + 5.2, a, z - 0.08), 0.15, Vector3(0, 1, 0))
	hazard(pt, q(x - 5.1, a + 0.2, z), q(x + 5.1, a + 0.2, z), 0.3, UP)
	hazard(pt, q(x - 5.1, c - 0.2, z), q(x + 5.1, c - 0.2, z), 0.3, UP)
	b(pt, x - 5.2, x + 5.2, c - 0.10, c, z, z + 0.32, I.YEL)      # wheel stop on the far side
	for e: float in [-1.0, 1.0]:
		for v: float in [a + 1.6, c - 1.6]:      # guide shoes: three rollers round every rail, above and below
			for h: float in [-0.75, 0.55]:
				b(pt, x + e * 4.98 - 0.12, x + e * 4.98 + 0.12, v - 0.34, v + 0.34, z + h - 0.24, z + h + 0.24, F.BK)
				for d: float in [-0.13, 0.13]: rod(pt, q(x + e * 5.24, v + d - 0.05, z + h), q(x + e * 5.24, v + d + 0.05, z + h), 0.11, I.YEL, 10)
			b(pt, x + e * 5.0 - 0.10, x + e * 5.0 + 0.10, v - 0.14, v + 0.14, z - 0.7, z + 0.6, F.BK)
		for v: float in [a + 1.05, c - 1.05]:      # rope sockets
			b(pt, x + e * 4.95 - 0.13, x + e * 4.95 + 0.13, v - 0.16, v + 0.16, z - 0.1, z + 0.16, I.YEL)
			rod(pt, q(x + e * 4.95, v, z + 0.16), q(x + e * 4.95, v, z + 0.5), 0.055, I.STL, 8)
	if z > 17.5:      # locking pins out of the door sill carry the weight at the top
		for e: float in [-4.0, 0.0, 4.0]:
			rod(pt, q(x + e, 45.9, z - 0.55), q(x + e, a + 0.45, z - 0.55), 0.13, SHUT, 10)

static func shaft(S, zs: Array) -> void:      # walls, winches, weights and the garage end: only for the view from outside
	var pt := M.part(S)
	var N := Vector3(0, -1, 0)
	b(pt, -17.0, 17.0, 45.9, 46.3, -5.0, 16.0, WD, 0.0)
	plates(pt, -11.2, 11.2, -4.9, 15.9, 46.3, 1.0, 3.4, 2.6)
	for e: float in [-1.0, 1.0]:
		var x0 := minf(e * 11.2, e * 11.5)
		b(pt, x0, x0 + 0.3, 46.3, 56.2, I.GAL, 30.4, WD, 0.0)
		face(pt, [q(x0, 56.21, I.GAL), q(x0 + 0.3, 56.21, I.GAL), q(x0 + 0.3, 56.21, 30.4), q(x0, 56.21, 30.4)], N, I.SEC)
		for j in 14:
			for i in 3: panel(pt, q(e * 11.2, 46.4 + i * 3.2, I.GAL + 0.1 + j * 2.62), Vector3(0, -3.2, 0), 2.62, Vector3(-e, 0, 0), 1 if i != 1 else i + j * 3)
		for j in 6: strip(pt, q(e * 11.15, 47.3, -10.5 + j * 6.0), q(e * 11.15, 47.3, -7.5 + j * 6.0), 0.22, Vector3(-e, 0, 0), WARM)
		var k := 0 if e < 0.0 else 1      # counterweight: rises as its platform sinks
		var cz: float = lerpf(17.0, I.GAL + 1.0, (zs[k] - I.GAL) / (18.1 - I.GAL))
		for v: float in [49.0, 53.5]: b(pt, minf(e * 11.02, e * 11.2), maxf(e * 11.02, e * 11.2), v - 0.08, v + 0.08, I.GAL, 24.9, I.STL)
		for j in 9: b(pt, minf(e * 10.99, e * 11.17), maxf(e * 10.99, e * 11.17), 49.15, 53.35, cz + j * 0.36, cz + 0.33 + j * 0.36, I.YEL if j in [0, 8] else F.BK)
		for v: float in [50.2, 52.3]: rod(pt, q(e * 11.08, v, cz + 3.2), q(e * 11.08, v, 25.7), 0.03, RUB, 5)
		# barracks beside the shaft
		for j in 4:
			var h: float = (14.4 if j == 0 else I.BD[j - 1] - 0.45) - I.BD[j]
			var xa := minf(e * 11.5, e * 17.0)
			b(pt, xa, xa + 5.5, 46.3, 56.2, I.BD[j] - 0.45, I.BD[j], I.FLR, 0.0)
			face(pt, [q(xa, 56.21, I.BD[j] - 0.45), q(xa + 5.5, 56.21, I.BD[j] - 0.45), q(xa + 5.5, 56.21, I.BD[j]), q(xa, 56.21, I.BD[j])], N, I.SEC)
			b(pt, xa, xa + 5.5, 50.9, 51.1, I.BD[j], I.BD[j] + h, WL, 0.0)
			var pr := M.part(S)
			for w in 2:
				for u in 3:
					b(pr, xa + 0.5 + w * 2.5, xa + 2.4 + w * 2.5, 51.2, 52.1, I.BD[j] + 0.35 + u * 1.05, I.BD[j] + 0.45 + u * 1.05, F.BK)
					b(pr, xa + 0.55 + w * 2.5, xa + 2.35 + w * 2.5, 51.22, 52.08, I.BD[j] + 0.45 + u * 1.05, I.BD[j] + 0.60 + u * 1.05, I.BED, 0.05)
					b(pr, xa + 0.6 + w * 2.5, xa + 0.95 + w * 2.5, 51.3, 52.0, I.BD[j] + 0.60 + u * 1.05, I.BD[j] + 0.70 + u * 1.05, SHUT, 0.04)
				for g: Array in [[0.45, 51.2], [2.45, 51.2], [0.45, 52.1], [2.45, 52.1]]: rod(pr, q(xa + g[0] + w * 2.5, g[1], I.BD[j]), q(xa + g[0] + w * 2.5, g[1], I.BD[j] + 3.0), 0.035, I.STL, 6)
			strip(pr, q(xa + 0.6, 51.12, I.BD[j] + h - 0.35), q(xa + 4.9, 51.12, I.BD[j] + h - 0.35), 0.18, N, WARM)
		b(pt, minf(e * 11.5, e * 17.0), maxf(e * 11.5, e * 17.0), 46.3, 56.2, 14.4, 16.0, I.SEC, 0.0)
	crew(S, q(-14.4, 53.6, I.BD[1]), -1.2, "field", "stand")
	crew(S, q(13.6, 54.0, I.BD[2]), -2.2, "field", "stand")
	for z: float in [16.0, 8.2, 4.0, -0.2, -4.4]: strip(pt, q(-11.1, 46.36, z), q(11.1, 46.36, z), 0.10, N, Color8(208, 160, 50))
	ladder(pt, q(-0.75, 46.55, I.GAL), 28.4, Vector3(1, 0, 0))
	for k in 3: rod(pt, q(0.7 + k * 0.2, 46.5, -5.0), q(0.7 + k * 0.2, 46.5, 24.6), 0.06, [COP, RUB, I.STL][k], 7)
	# winch room
	b(pt, -11.5, 11.5, 46.3, 56.0, 25.3, 25.7, DKP, 0.0)
	b(pt, -11.5, 11.5, 55.98, 56.2, 24.9, 25.7, I.SEC, 0.0)
	b(pt, -11.5, 11.5, 46.3, 55.0, 30.1, 30.5, WD, 0.0)
	b(pt, -11.5, 11.5, 54.98, 55.2, 30.1, 30.5, I.SEC, 0.0)
	for k in 2:
		var x := -5.7 if k == 0 else 5.7
		b(pt, x - 2.6, x + 3.6, 50.0, 52.4, 25.7, 25.95, I.DK)
		for e: float in [-2.2, 1.6]: b(pt, x + e - 0.14, x + e + 0.14, 50.4, 52.0, 25.95, 27.3, F.N2, 0.1)
		rod(pt, q(x - 2.0, 51.2, 27.1), q(x + 1.45, 51.2, 27.1), 0.72, I.STL, 22)      # grooved drum, rope half paid out
		for j in 22: rod(pt, q(x - 1.9 + j * 0.15, 51.2, 27.1), q(x - 1.80 + j * 0.15, 51.2, 27.1), 0.77, RUB, 18)
		for e: float in [-2.06, 1.42]: rod(pt, q(x + e, 51.2, 27.1), q(x + e + 0.08, 51.2, 27.1), 1.0, I.YEL, 24)
		b(pt, x + 1.75, x + 2.65, 50.5, 51.9, 25.95, 28.0, F.N1, 0.12)      # gearbox
		rod(pt, q(x + 2.65, 51.2, 27.1), q(x + 2.8, 51.2, 27.1), 0.62, SHUT, 20)      # brake disc
		rod(pt, q(x + 2.8, 51.2, 27.1), q(x + 4.3, 51.2, 27.1), 0.48, F.N2, 18)      # motor
		for j in 8: rod(pt, q(x + 2.95 + j * 0.16, 51.2, 27.1), q(x + 3.02 + j * 0.16, 51.2, 27.1), 0.53, F.N1, 18)
		for e: float in [-1.0, 1.0]:
			for v: float in [I.LY0 + 1.05, I.LY1 - 1.05]:      # rope wheels over each corner
				var c := q(x + e * 4.95 - e * 0.42, v, 26.25)
				for d: float in [-0.07, 0.07]: K.ring(pt, T, c, Vector3(0, 1, 0), 0.42, d - 0.05, 0.42, d + 0.05, I.STL, false, 18)
				K.ring(pt, T, c, Vector3(0, -1, 0), 0.10, 0.12, 0.42, 0.12, I.YEL, false, 18)
				b(pt, c.x - 0.12, c.x + 0.12, v - 0.2, v + 0.2, 25.7, 26.3, F.BK)
				rod(pt, c + Vector3(0, 0, 0.42), q(x + clampf(e * 1.4, -1.8, 1.3), 51.2 + signf(v - 51.2) * 0.2, 27.85), 0.025, RUB, 5)
		strip(pt, q(x - 4.4, 46.32, 29.6), q(x + 4.4, 46.32, 29.6), 0.24, N, WARM)
	crew(S, q(0.2, 53.2, 25.7), 2.4, "green", "work")
	# garage gallery: safety arms, waiting tanks
	b(pt, -17.0, 17.0, 36.0, 57.0, I.GAL - 0.8, I.GAL, I.GAR, 0.0)
	b(pt, -17.0, 17.0, 56.98, 57.1, I.GAL - 0.8, I.GAL, I.SEC, 0.0)
	for k in 2:
		var x := -5.7 if k == 0 else 5.7
		var up: bool = zs[k] < I.GAL + 1.5
		for e: float in [-1.0, 1.0]:
			b(pt, x + e * 5.2 - 0.16, x + e * 5.2 + 0.16, 45.7, 46.1, I.GAL, I.GAL + 1.25, I.YEL, 0.05)
			var o := q(x + e * 5.0, 45.9, I.GAL + 1.05)
			rod(pt, o, o + (UP * 4.6 if up else Vector3(-e * 4.8, 0, 0)), 0.07, I.YEL, 8)
			B.disc(pt, T, q(x + e * 5.2, 46.11, I.GAL + 1.1), N, 0.12, Color(0.35, 1.0, 0.5, 0.985) if up else F.REDL, 12)
		for v: float in [47.2, 55.2]: strip(pt, q(x - 5.0, v, I.GAL), q(x + 5.0, v, I.GAL), 0.3, UP, F.HAZ)
		for e: float in [-3.6, 3.6]:      # buffers under the platforms
			for v: float in [48.2, 54.0]:
				rod(pt, q(x + e, v, I.GAL), q(x + e, v, I.GAL + 0.25), 0.34, F.BK, 14)
				rod(pt, q(x + e, v, I.GAL + 0.25), q(x + e, v, I.GAL + 0.62), 0.22, I.YEL, 12)
	for x: float in [-15.6, 15.6]: b(pt, x - 0.5, x + 0.5, 37.0, 38.0, I.GAL, -5.0, I.STL)
	b(pt, -17.0, 17.0, 35.4, 35.8, I.GAL - 0.8, I.GAL + 1.1, I.YEL, 0.02)
	b(pt, -17.0, 17.0, 34.0, 46.3, -5.4, -5.0, WD, 0.0)      # its ceiling, with lights
	for v: float in [36.5, 40.0, 43.5]: strip(pt, q(-16.0, v, -5.4), q(16.0, v, -5.4), 0.4, Vector3(0, 0, -1), WARM)
	b(pt, -17.0, 17.0, 33.6, 34.0, -8.2, -5.0, I.GAR, 0.0)

# ------------------------------------------------------------ scenes
static func ship(S, vc: float, o: Dictionary) -> Transform3D:
	var X := Transform3D(Basis.IDENTITY, q(1.0, vc, 18.15))
	D.build(S, T, o.merged({"gear": 1.0, "fine": 1.0, "X": X}))
	return X

static func loading(S) -> void:      # Blackline dropship taking on its robots, pods and missiles
	mark("ship", S)
	var X := ship(S, 34.8, {"door": 1.0, "ramp": 1.0, "aa": 1.0, "pod": [0.0, 0.0, 0.0, 0.0, 0.375, 2.0]})
	mark("pod loader at the tube", S)
	loader(S, X.origin.x + D.TUBE[4].x, 34.8 - D.TUBE[4].y, D.NOSE - D.DROP * pow((0.375 - 0.12) / 0.88, 2.0), 4)      # pushing a pod up into its tube
	mark("pod loader waiting", S)
	loader(S, -3.8, 29.0, 0.36)
	mark("pod loader on the lift", S)
	loader(S, -5.7, 50.6, 0.36)
	mark("stand", S)
	stand(S, 2.2, 4.7, 27.2, 29.0, 2.4)
	mark("crew", S)
	crew(S, q(-0.6, 30.0, FL), -PI * 0.5, "red", "work")
	crew(S, q(-5.6, 28.2, FL), 0.4, "red", "point")
	crew(S, q(3.6, 28.4, FL + 2.4), -PI * 0.5, "green", "work")
	crew(S, q(7.6, 25.9, FL), PI, "green", "kneel")
	crew(S, q(12.2, 30.2, FL), 2.7, "yellow", "point")
	crew(S, q(13.0, 41.9, FL), 2.0, "purple", "work")
	mark("cart", S)
	cart(S, 6.4, 25.7, B.ramp([[60, 14, 12], [104, 26, 22], [146, 40, 34], [178, 58, 50], [200, 84, 74], [226, 130, 120]]))
	mark("hose", S)
	B.cable(M.part(S), T, [q(13.45, 44.6, 21.4), q(13.4, 43.6, 18.35), q(12.2, 41.4, 18.22), q(10.6, 39.4, 18.3), X * Vector3(8.2, 1.2, 3.4) if false else q(9.4, 37.2, 21.2)], 0.085, RUB, 8)
	mark("robots on the ramp", S)
	for k in 5:
		var u := 0.45 + k * 0.36
		bot(S, X * D.door_point(u, 0.0) + Vector3(0, 0, 0.05), 0.0, 1.0 if k % 2 else -1.0, 0.42)

static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	T = T0
	MARK = [["room", 0]]
	rng.seed = 7
	F.rng.seed = 7
	var kind: String = st.scene
	match kind:
		"ready":
			room(S, 14.3, 14.0, true, 1)
			tray(S, 34.8)
			backwall(S, [5.9, 0.0])
			sidewall(S, 4)
			lift(S, [18.1, -5.0], 14.3)
			hall(S)
			loading(S)
			mark("crane", S)
			crane(S, -4.0, 34.8, 27.95)
			mark("robots", S)
			for k in 5: bot(S, q(-14.6 if k > 2 else -14.4, 25.1 + k * 0.98, FL), -PI * 0.5, 1.0 if k % 2 else -1.0)
		"board":
			room(S, 14.3, 22.8, false)
			tray(S, 34.8)
			backwall(S, [5.9, 0.0])
			lift(S, [18.1, -5.0], 14.3)
			hall(S)
			loading(S)
			mark("robots", S)
			for k in 5: bot(S, q(-14.3 + 0.12 * k, 32.0 - k * 1.15, FL), -PI * 0.5 - 0.3 * float(k == 0), 1.0 if k % 2 else -1.0)
			crew(S, q(-13.2, 37.6, FL), 1.9, "yellow", "wave")
		"anvil":
			room(S, 14.3)
			tray(S, 34.8)
			backwall(S, [5.9, 5.9])
			sidewall(S, 4)
			lift(S, [18.1, 18.1], 14.3)
			hall(S)
			mark("anvil", S)
			var f0: int = S.size()
			A.anvil(S, T, {"cargo": "tank", "legs": 1.0, "zs": 5.95, "tz": 0.0})
			K.move(S, f0, Transform3D(Basis.IDENTITY, q(0.6, 34.8, FL)))
			mark("tanks", S)
			I.CUT = []
			I.veh(S, T, "tank", q(-7.7, 50.9, 18.1), PI * 0.5)      # its turn comes next
			I.veh(S, T, "tank", q(5.7, 49.4, 18.1), PI * 0.5)
			mark("crew", S)
			crew(S, q(5.7, 42.6, FL), -PI * 0.5, "yellow", "wave")
			crew(S, q(-3.2, 32.2, FL), -0.9, "green", "kneel")
			crew(S, q(4.6, 32.3, FL), -2.2, "green", "work")
			crew(S, q(-0.2, 29.0, FL), -PI * 0.5, "yellow", "point")
			crew(S, q(9.6, 29.3, FL), 2.9, "white", "stand")
			crew(S, q(12.3, 41.2, FL), 2.0, "purple", "work")
			B.cable(M.part(S), T, [q(13.45, 44.6, 21.4), q(13.0, 43.4, 18.35), q(11.4, 40.6, 18.22), q(9.2, 37.6, 18.4), q(7.2, 35.9, 22.6)], 0.085, RUB, 8)
			cart(S, 11.2, 26.2, F.N2)
			for k in 8: crew(S, q(-13.6 + (k % 4) * 1.05, 26.4 + int(k / 4.0) * 1.2, FL), 0.3 - 0.1 * (k % 3), "field", "guard")
		"floor":
			room(S, 14.3, 4.0)
			tray(S, 23.5)
			backwall(S, [0.0, 0.0])
			sidewall(S, 4)
			chain(S, 23.5)
			arms(S, 23.5)
			mark("ship", S)
			ship(S, 23.5, {"door": 0.0, "ramp": 0.0})
			mark("crew", S)
			crew(S, q(14.2, 9.6, 16.02), 2.6, "yellow", "wave")
			crew(S, q(3.0, 44.9, 27.62), PI * 0.5, "green", "stand")
			crew(S, q(9.0, 44.9, 27.62), 1.9, "white", "point")
		"shaft":
			var zs := [18.1, 1.6]
			room(S, 14.4, 23.0)
			tray(S, 34.8)
			backwall(S, [5.9, 0.0])
			lift(S, zs, -99.0)
			shaft(S, zs)
			I.CUT = []
			var f0: int = S.size()
			mark("anvil", S)
			A.anvil(S, T, {"cargo": "", "legs": 1.0, "zs": 5.95})
			K.move(S, f0, Transform3D(Basis.IDENTITY, q(0.6, 34.8, FL)))
			mark("top tank", S)
			I.veh(S, T, "tank", q(-5.7, 47.9, 18.1), PI * 0.5)
			mark("crew and tanks on the way up", S)
			crew(S, q(-9.2, 53.6, 18.1), 0.5, "yellow", "point")
			for e: float in [-2.0, 2.0]: I.veh(S, T, "tank", q(5.7 + e, 51.0, 1.6), PI * 0.5)
			crew(S, q(9.9, 54.4, 1.6), 2.6, "yellow", "stand")
			for x: float in [-7.7, -3.7]: I.veh(S, T, "tank", q(x, 41.4, I.GAL), -PI * 0.5)
			I.veh(S, T, "ifv", q(5.7, 41.4, I.GAL), -PI * 0.5)
			crew(S, q(-5.7, 45.2, I.GAL), PI * 0.5, "yellow", "wave")
			crew(S, q(13.6, 51.5, I.GAL), 2.6, "white", "point")
	for p in S:
		for f in p.f: f.glass = true

static func hall(S) -> void:      # what shows through the doorways: end of the shaft against the hull
	var pt := M.part(S)
	b(pt, -11.5, 11.5, 56.2, 56.5, 14.3, 24.9, WD, 0.0)
	plates(pt, -11.2, 11.2, 14.4, 24.8, 56.2, -1.0, 3.4, 2.2)
	for e: float in [-1.0, 1.0]: b(pt, minf(e * 11.2, e * 11.5), maxf(e * 11.2, e * 11.5), 46.3, 56.2, 14.3, 24.9, WL, 0.0)
	for e: float in [-5.7, 5.7]: strip(pt, q(e - 3.5, 56.1, 23.6), q(e + 3.5, 56.1, 23.6), 0.3, Vector3(0, 1, 0), WARM)
