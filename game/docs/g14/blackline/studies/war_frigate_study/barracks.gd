extends RefCounted
## The barracks block of the war frigate, in full detail: four decks between the vault and the outer hull, one block beside every hangar (14). Same metres and heights as the ship;
## x = 0 is the middle of one 34 m bay, v = metres out from the centre line (port, y = -v). Top deck mess, two decks of bunks (a company each), bottom deck armoury, gear and gym.
## Scenes: "barracks" (all four decks, cut along the corridor), "mess" (inside the mess hall), "bunks" (one bunk room), "gearup" (gear room and armoury), "stairs" (the way up to the hangar).
const V = preload("vault.gd")
const H = V.H
const M = H.M
const F = H.F
const I = H.I
const K = H.K
const B = H.B
const R = H.R
const VI = H.VI
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)      # toward the middle of the ship
const X := Vector3(1, 0, 0)
const D := [8.2, 4.0, -0.2, -4.4]      # deck floors
const ROOF := 14.4
const VB := 45.5      # back wall of the block
const XA := -16.1
const XB := 16.9
const LAMP := Color(1.0, 0.94, 0.84, 0.985)
static var TILE := B.ramp([[40, 46, 50], [72, 80, 86], [108, 118, 124], [142, 152, 158], [170, 180, 186], [208, 216, 220]])
static var TILQ := B.ramp([[26, 38, 48], [46, 66, 82], [70, 98, 118], [94, 126, 148], [120, 152, 174], [166, 194, 212]])
static var CREAM := B.ramp([[82, 78, 68], [126, 120, 106], [168, 161, 144], [198, 191, 174], [218, 212, 196], [240, 236, 224]])
static var CURT := B.ramp([[14, 24, 46], [24, 42, 78], [36, 62, 112], [50, 82, 140], [70, 104, 164], [112, 144, 196]])
static var BLKT := B.ramp([[40, 44, 34], [66, 72, 54], [94, 101, 76], [120, 128, 98], [144, 152, 120], [180, 187, 156]])
static var LINEN := B.ramp([[96, 98, 100], [140, 143, 146], [180, 183, 186], [206, 209, 211], [224, 226, 228], [244, 245, 246]])
static var RED := B.ramp([[60, 14, 12], [104, 26, 22], [146, 40, 34], [178, 58, 50], [200, 84, 74], [226, 130, 120]])
static var TEE := B.ramp([[38, 42, 34], [60, 66, 52], [84, 92, 72], [106, 115, 92], [128, 137, 112], [164, 172, 148]])
static var TEEW := B.ramp([[96, 98, 98], [138, 140, 140], [178, 180, 180], [204, 206, 206], [222, 224, 224], [244, 245, 245]])
static var SKIN: Array = [
	B.ramp([[92, 64, 50], [126, 90, 70], [158, 116, 92], [184, 140, 112], [204, 162, 134], [226, 190, 164]]),
	B.ramp([[42, 27, 20], [66, 43, 32], [92, 61, 45], [114, 78, 58], [136, 97, 74], [168, 128, 104]]),
	B.ramp([[74, 48, 34], [106, 72, 52], [138, 98, 72], [164, 120, 90], [186, 142, 110], [212, 174, 142]])]
static var HAIR: Array = [B.ramp([[14, 12, 11], [24, 21, 19], [36, 32, 29], [50, 45, 41], [66, 60, 55], [92, 85, 79]]), B.ramp([[44, 28, 16], [68, 45, 27], [94, 64, 40], [116, 82, 54], [138, 102, 70], [172, 136, 102]]), B.ramp([[86, 66, 38], [122, 97, 58], [156, 128, 82], [182, 153, 104], [202, 175, 128], [226, 204, 164]])]
static var T: Dictionary
static var MARK: Array = []
static var who := 0

static func mark(n: String, S) -> void: MARK.append([n, S.size()])
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)
static func b(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array, c := 0.02) -> void: H.b(pt, x0, x1, v0, v1, z0, z1, rp, c)
static func rod(pt, a: Vector3, c: Vector3, r: float, rp: Array, n := 8) -> void: B.rod(pt, T, a, c, r, rp, n)
static func strip(pt, a: Vector3, c: Vector3, w: float, n: Vector3, col: Color) -> void: H.strip(pt, a, c, w, n, col)
static func face(pt, p: Array, n: Vector3, rp: Array) -> void: H.face(pt, p, n, rp)
static func top(d: int) -> float: return ROOF if d == 0 else D[d - 1] - 0.45

# ------------------------------------------------------------ people off duty: T-shirt, no helmet, no vest
static func off(S, root: Transform3D, o: Dictionary, shirt: Array = TEE, cap: Array = [], legs: Array = []) -> void:
	who += 1
	var sk: Array = SKIN[(who * 7 + who / 5) % 3]
	var hr: Array = HAIR[(who * 5 + who / 7) % 3] if sk == SKIN[0] else HAIR[0]
	var p0 := o.duplicate()
	p0["rifle"] = false
	p0["root"] = root
	var f := VI._frames(VI.bake(p0), T)
	B.rng.seed = 77
	var keep := [VI.UN, VI.CR, VI.GV]
	if legs.size(): VI.UN = legs
	VI.CR = VI.UN
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		VI._boot(S, f["foot_" + k])
		VI._leg1(S, f["thigh_" + k], f["shin_" + k], s)
	var pt := M.part(S, 2)
	B.lz(pt, f.pelvis, [[-0.085, 0.0, 0, 0.075, 0.095, 0.04], [-0.02, -0.005, 0, 0.105, 0.158, 0.055], [0.06, 0.0, 0, 0.100, 0.150, 0.055], [0.115, 0.0, 0, 0.092, 0.138, 0.05]], VI.UN)
	B.lz(pt, f.pelvis, [[0.078, 0.0, 0, 0.104, 0.153, 0.055], [0.108, 0.0, 0, 0.103, 0.150, 0.055]], VI.GU)
	var a := B.bp(f.pelvis, Vector3(0, 0, 0.10))
	var c := B.bp(f.chest, Vector3(0, 0, 0.07))
	var Fa := B.fz(T, a, c - a, B.bd(f.pelvis, X) + B.bd(f.chest, X))
	var h := a.distance_to(c)
	B.lz(pt, Fa, [[0.0, 0.0, 0, 0.096, 0.142, 0.05], [h, 0.0, 0, 0.102, 0.147, 0.05]], shirt)
	pt = M.part(S, 3)
	B.lz(pt, f.chest, [[0.03, 0.0, 0, 0.102, 0.147, 0.05], [0.14, 0.004, 0, 0.114, 0.164, 0.055], [0.25, 0.0, 0, 0.108, 0.176, 0.055], [0.315, -0.008, 0, 0.082, 0.150, 0.05], [0.350, -0.010, 0, 0.054, 0.076, 0.033]], shirt)
	pt = M.part(S, 4)
	B.rod(pt, T, B.bp(f.chest, Vector3(-0.012, 0, 0.325)), B.bp(f.head, Vector3(-0.010, 0, 0.050)), 0.055, sk, 10)
	B.lz(pt, f.head, [[-0.005, 0.048, 0, 0.034, 0.030, 0.016], [0.030, 0.032, 0, 0.066, 0.055, 0.028], [0.085, 0.022, 0, 0.082, 0.068, 0.032], [0.160, 0.012, 0, 0.088, 0.073, 0.035], [0.215, 0.0, 0, 0.074, 0.062, 0.032]], sk)
	B.bx(pt, f.head, 0.098, 0.122, -0.011, 0.011, 0.066, 0.098, sk, 0.005)
	for s: float in [-1.0, 1.0]:
		B.bx(pt, f.head, 0.092, 0.104, s * 0.030 - 0.012, s * 0.030 + 0.012, 0.106, 0.116, HAIR[0], 0.002)
		B.bx(pt, f.head, -0.012, 0.018, s * 0.080 - 0.008, s * 0.080 + 0.008, 0.075, 0.125, sk, 0.004)
	if cap.size():
		B.lz(pt, f.head, [[0.150, -0.004, 0, 0.100, 0.086, 0.040], [0.200, -0.004, 0, 0.102, 0.088, 0.042], [0.255, -0.008, 0, 0.092, 0.080, 0.040]], cap)
	else:
		B.lz(pt, f.head, [[0.085, -0.050, 0, 0.046, 0.066, 0.030], [0.155, -0.026, 0, 0.074, 0.079, 0.036], [0.180, -0.012, 0, 0.090, 0.081, 0.038], [0.220, -0.012, 0, 0.082, 0.072, 0.036], [0.243, -0.014, 0, 0.052, 0.046, 0.024]], hr)
	VI.UN = sk
	VI.CR = sk
	VI.GV = sk
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		VI._arm1(S, f, k, s)
		B.lz(M.part(S, 4), f["uarm_" + k], [[0.13, 0, 0, 0.062, 0.060, 0.026], [0.24, 0, 0, 0.069, 0.067, 0.030], [0.300, 0, 0, 0.070, 0.068, 0.032], [0.338, 0, -s * 0.004, 0.046, 0.044, 0.022]], shirt)
	VI.UN = keep[0]
	VI.CR = keep[1]
	VI.GV = keep[2]

static func dn(s: float, x := 0.04) -> Dictionary: return {"p": Vector3(x, s * 0.27, 0.86), "x": Vector3(0.12, 0, -1), "z": Vector3(0, s, 0), "curl": 0.5}
static func hd(x: float, y: float, z: float, d := Vector3(1, 0, 0), n := Vector3(0, 0, 1), c := 0.7) -> Dictionary: return {"p": Vector3(x, y, z), "x": d, "z": n, "curl": c}
static func pose(k: String) -> Dictionary:
	match k:
		"stand": return {"rh": dn(1.0), "lh": dn(-1.0)}
		"walk": return {"fl": Vector3(0.26, -0.10, 0), "fr": Vector3(-0.28, 0.10, 0.03), "frpitch": -0.4, "pel": Vector3(0, 0, 0.885), "rh": dn(1.0, 0.20), "lh": dn(-1.0, -0.14)}
		"walk2": return {"fr": Vector3(0.26, 0.10, 0), "fl": Vector3(-0.28, -0.10, 0.03), "flpitch": -0.4, "pel": Vector3(0, 0, 0.885), "rh": dn(1.0, -0.14), "lh": dn(-1.0, 0.20)}
		"tray": return {"rh": hd(0.36, 0.17, 1.08, Vector3(1, -0.2, 0), Vector3(0, 0, -1), 0.5), "lh": hd(0.36, -0.17, 1.08, Vector3(1, 0.2, 0), Vector3(0, 0, -1), 0.5)}
		"sit": return {"pel": Vector3(0, 0, 0.545), "fl": Vector3(0.42, -0.13, 0), "fr": Vector3(0.40, 0.13, 0), "rh": hd(0.30, 0.13, 0.70), "lh": hd(0.30, -0.13, 0.70)}
		"eat": return {"pel": Vector3(0, 0, 0.545), "cpitch": -0.22, "hpitch": -0.12, "fl": Vector3(0.40, -0.13, 0), "fr": Vector3(0.34, 0.13, 0), "rh": hd(0.34, 0.10, 0.98, Vector3(0.7, -0.5, 0.4)), "lh": hd(0.36, -0.20, 0.86)}
		"talk": return {"pel": Vector3(0, 0, 0.545), "cyaw": 0.35, "hyaw": 0.45, "fl": Vector3(0.40, -0.13, 0), "fr": Vector3(0.36, 0.15, 0), "rh": hd(0.38, 0.22, 0.86), "lh": hd(0.36, -0.12, 0.86)}
		"read": return {"pel": Vector3(0, 0, 0.545), "cpitch": -0.10, "hpitch": -0.35, "fl": Vector3(0.42, -0.12, 0), "fr": Vector3(0.40, 0.12, 0), "rh": hd(0.30, 0.10, 0.98, Vector3(0.6, -0.3, 0.8), Vector3(-0.8, 0, 0.6)), "lh": hd(0.30, -0.10, 0.98, Vector3(0.6, 0.3, 0.8), Vector3(-0.8, 0, 0.6))}
		"tie": return {"pel": Vector3(0, 0, 0.545), "cpitch": -0.85, "hpitch": -0.35, "fl": Vector3(0.44, -0.13, 0), "fr": Vector3(0.36, 0.13, 0), "rh": hd(0.46, -0.05, 0.30, Vector3(0.5, 0, -1)), "lh": hd(0.46, -0.19, 0.30, Vector3(0.5, 0, -1))}
		"reach": return {"hpitch": 0.15, "rh": hd(0.36, 0.16, 1.62, Vector3(0.8, 0, 0.6)), "lh": hd(0.34, -0.16, 1.30)}
		"work": return {"hpitch": -0.25, "cpitch": -0.10, "rh": hd(0.40, 0.13, 1.08), "lh": hd(0.40, -0.13, 1.04)}
		"wash": return {"cpitch": -0.30, "hpitch": 0.05, "rh": hd(0.26, 0.10, 1.36, Vector3(0.2, -0.4, 1)), "lh": hd(0.34, -0.10, 0.98)}
		"curl": return {"rh": hd(0.28, 0.24, 1.22, Vector3(0.4, 0, 1), Vector3(-1, 0, 0.4), 1.0), "lh": dn(-1.0)}
		"press": return {"rh": hd(0.10, 0.30, 1.84, Vector3(0, 0, 1), Vector3(-1, 0, 0), 1.0), "lh": hd(0.10, -0.30, 1.84, Vector3(0, 0, 1), Vector3(-1, 0, 0), 1.0), "fl": Vector3(0.05, -0.20, 0), "fr": Vector3(-0.05, 0.20, 0)}
		"box": return {"cyaw": -0.3, "cpitch": -0.12, "pel": Vector3(0, 0, 0.87), "fl": Vector3(0.24, -0.14, 0), "fr": Vector3(-0.22, 0.14, 0), "rh": hd(0.52, 0.05, 1.42, Vector3(1, 0, 0), Vector3(0, 0, 1), 1.2), "lh": hd(0.24, -0.12, 1.42, Vector3(0.8, 0.2, 0.6), Vector3(0, 0, 1), 1.2)}
		"run": return {"cpitch": -0.16, "pel": Vector3(0, 0, 0.90), "fl": Vector3(0.32, -0.10, 0.03), "fr": Vector3(-0.36, 0.10, 0.20), "frpitch": -0.9, "rh": hd(0.26, 0.24, 1.16), "lh": hd(-0.12, -0.28, 1.06)}
	return {}
static func man(S, x: float, v: float, z: float, yaw: float, k: String, shirt: Array = TEE, cap: Array = [], legs: Array = []) -> void:
	mark("person %d %s" % [who, k], S)
	off(S, VI.place(yaw, q(x, v, z)), pose(k), shirt, cap, legs)
	mark("things", S)
static func trooper(S, x: float, v: float, z: float, yaw: float, step := 0.0) -> void:      # full kit, rifle in hand, walking when step is not 0
	var o := {"root": VI.place(yaw, q(x, v, z))}
	if step != 0.0: o.merge({"pel": Vector3(0, 0, 0.89), "fl": Vector3(0.25 * step, -0.11, 0.02 if step < 0.0 else 0.0), "fr": Vector3(-0.25 * step, 0.11, 0.0 if step < 0.0 else 0.02), ("frpitch" if step > 0.0 else "flpitch"): -0.35})
	VI.build(S, T, VI.full(o))

# ------------------------------------------------------------ the shell: floors, back wall, end wall, lamps
static func slab(pt, x0: float, x1: float, v0: float, v1: float, z0: float, z1: float, rp: Array) -> void:      # floor with pale cut edges
	b(pt, x0, x1, v0, v1, z0, z1, rp, 0.0)
	face(pt, [q(x0, v0 - 0.01, z0), q(x1, v0 - 0.01, z0), q(x1, v0 - 0.01, z1), q(x0, v0 - 0.01, z1)], N, I.SEC)
	face(pt, [q(x1 + 0.01, v0, z0), q(x1 + 0.01, v1, z0), q(x1 + 0.01, v1, z1), q(x1 + 0.01, v0, z1)], X, I.SEC)
static func tiles(pt, x0: float, x1: float, v0: float, v1: float, z: float, w: float, a: Array, c: Array, every := 2) -> void:
	var n := int(round((x1 - x0) / w))
	var m := int(round((v1 - v0) / w))
	for i in n:
		for j in m:
			var e := (x1 - x0) / n
			var g := (v1 - v0) / m
			face(pt, [q(x0 + i * e + 0.015, v0 + j * g + 0.015, z), q(x0 + (i + 1) * e - 0.015, v0 + j * g + 0.015, z), q(x0 + (i + 1) * e - 0.015, v0 + (j + 1) * g - 0.015, z), q(x0 + i * e + 0.015, v0 + (j + 1) * g - 0.015, z)], UP, a if (i + j) % every else c)
static func lamps(pt, x0: float, x1: float, v: float, z: float) -> void:      # hung strip lights along x
	var x := x0
	while x < x1 - 1.0:
		b(pt, x, minf(x + 2.4, x1), v - 0.16, v + 0.16, z, z + 0.10, H.SHUT, 0.02)
		strip(pt, q(x + 0.05, v, z), q(minf(x + 2.4, x1) - 0.05, v, z), 0.22, -UP, LAMP)
		strip(pt, q(x + 0.05, v - 0.16, z + 0.05), q(minf(x + 2.4, x1) - 0.05, v - 0.16, z + 0.05), 0.08, N, LAMP)
		x += 3.0
static func pipes(pt, x0: float, x1: float, v: float, z: float) -> void:
	rod(pt, q(x0, v, z), q(x1, v, z), 0.16, I.STL, 12)
	for k in int((x1 - x0) / 2.2): rod(pt, q(x0 + 1.0 + k * 2.2, v, z), q(x0 + 1.12 + k * 2.2, v, z), 0.185, H.WL, 12)
	for k in 3: rod(pt, q(x0, v + 0.34 + k * 0.15, z + 0.06), q(x1, v + 0.34 + k * 0.15, z + 0.06), 0.05, [H.COP, I.STL, RED][k], 6)
static func door(pt, x: float, v: float, z: float, w: float, h: float) -> void:      # doorway in the back wall, open, with lit frame
	face(pt, [q(x - w * 0.5, v - 0.012, z), q(x + w * 0.5, v - 0.012, z), q(x + w * 0.5, v - 0.012, z + h), q(x - w * 0.5, v - 0.012, z + h)], N, F.BK)
	for e: float in [-1.0, 1.0]: b(pt, x + e * (w * 0.5 + 0.08) - 0.08, x + e * (w * 0.5 + 0.08) + 0.08, v - 0.14, v, z, z + h + 0.16, I.YEL, 0.02)
	b(pt, x - w * 0.5 - 0.16, x + w * 0.5 + 0.16, v - 0.14, v, z + h, z + h + 0.18, I.YEL, 0.02)
	strip(pt, q(x - w * 0.4, v - 0.14, z + h + 0.09), q(x + w * 0.4, v - 0.14, z + h + 0.09), 0.08, N, V.GO)
static func shell(S, v0: float, x0: float, x1: float, ds: Array) -> void:
	var pt := M.part(S)
	for d: int in ds:
		var z: float = D[d]
		var h := top(d)
		slab(pt, x0 - 0.3, x1, v0, VB, z - 0.45 if d < 3 else z - 0.6, z - 0.02, H.WD)
		b(pt, x0 - 0.3, x1, VB, 46.3, z - 0.45, h, H.WL, 0.0)      # back wall
		face(pt, [q(x1 + 0.01, VB, z - 0.45), q(x1 + 0.01, 46.3, z - 0.45), q(x1 + 0.01, 46.3, h), q(x1 + 0.01, VB, h)], X, I.SEC)
		b(pt, x0 - 0.3, x0, v0, VB, z, h, H.WL, 0.0)      # aft end wall
		face(pt, [q(x0 - 0.3, v0 - 0.01, z - 0.02), q(x0, v0 - 0.01, z - 0.02), q(x0, v0 - 0.01, h), q(x0 - 0.3, v0 - 0.01, h)], N, I.SEC)
		b(pt, x0, x1, VB - 0.03, VB, z, z + 1.15, H.WD, 0.0)      # dark lower band on the wall
		strip(pt, q(x0, VB - 0.035, z + 1.18), q(x1, VB - 0.035, z + 1.18), 0.05, N, Color8(196, 150, 44))
	if 0 in ds:
		slab(pt, x0 - 0.3, x1, v0, 46.3, ROOF, 15.96, H.WD)
static func part_wall(pt, x: float, v0: float, z: float, h: float) -> void:      # wall between two rooms, with a cut end
	b(pt, x - 0.09, x + 0.09, v0, VB, z, h, CREAM, 0.0)
	b(pt, x - 0.10, x + 0.10, v0, VB, z, z + 0.14, F.BK, 0.0)
	b(pt, x - 0.13, x + 0.13, v0 - 0.12, v0, z, h, I.STL, 0.02)

static func lobby(S, d: int, v0: float) -> void:      # stair lobby on every deck
	var pt := M.part(S)
	var z: float = D[d]
	tiles(pt, XA, -11.8, v0, VB, z, 1.07, TILE, H.DKP, 3)
	door(pt, -14.0, VB, z, 2.0, 2.6)
	b(pt, XA, XA + 0.06, 40.4, 43.4, z + 0.9, z + 2.5, F.BK, 0.02)      # notice board on the end wall: duty screen
	M.dpoly(pt, T, [q(XA + 0.07, 40.5, z + 1.0), q(XA + 0.07, 43.3, z + 1.0), q(XA + 0.07, 43.3, z + 2.4), q(XA + 0.07, 40.5, z + 2.4)], Color(0.20, 0.44, 0.66, 0.985), X)
	for k in 6: strip(pt, q(XA + 0.08, 40.8, z + 1.2 + k * 0.19), q(XA + 0.08, 41.5 + 0.35 * ((k * 5 + d) % 4), z + 1.2 + k * 0.19), 0.07, X, Color(0.80, 0.92, 1.0, 0.985))
	strip(pt, q(-14.0, v0 + 0.3, z + 0.004), q(-14.0, 45.2, z + 0.004), 0.14, UP, F.REDL)
	b(pt, -16.0, -15.55, 44.3, 45.4, z, z + 1.9, RED, 0.04)      # fire locker
	strip(pt, q(-15.54, 44.5, z + 1.5), q(-15.54, 45.2, z + 1.5), 0.18, X, F.WHT)
	lamps(pt, XA + 0.6, -12.2, 41.5, top(d) - (0.35 if d else 1.6))

# ------------------------------------------------------------ bunks
static func stack(S, c: Vector3, along: Vector3, out: Vector3, st: Array) -> void:      # three bunks in one moulded frame. c = middle of the back foot, along = head end, out = open side. st per bunk: 0 made, 1 asleep, 2 curtain shut, 3 half drawn and asleep
	var pt := M.part(S)
	var E := B.fx(T, c, along, UP)      # x along the bunk, y = up x along
	var g := signf(B.bd(E, Vector3(0, 1, 0)).dot(out))
	var bx := func(a: float, e: float, o0: float, o1: float, z0: float, z1: float, rp: Array, r := 0.02) -> void: B.bx(pt, E, a, e, minf(g * o0, g * o1), maxf(g * o0, g * o1), z0, z1, rp, r)
	var w := func(a: float, o: float, z: float) -> Vector3: return Vector3(a, g * o, z)
	var n := Vector3(0, g, 0)
	bx.call(-1.03, 1.03, 0.0, 0.04, 0.0, 3.42, CREAM, 0.0)
	for e: float in [-1.0, 1.0]: bx.call(e * 1.0 - 0.03, e * 1.0 + 0.03, 0.0, 0.94, 0.0, 3.42, CREAM, 0.01)
	bx.call(-1.03, 1.03, 0.0, 0.94, 3.36, 3.42, CREAM, 0.01)
	for k in 3:
		var z := 0.10 + k * 1.10
		var s: int = st[k]
		bx.call(-0.92, 0.92, 0.06, 0.93, z, z + 0.26, H.SHUT, 0.02)      # locker under the mattress
		for e in 2:
			M.dline(pt, E, w.call(-0.02 + e * 0.04, 0.935, z + 0.03), w.call(-0.02 + e * 0.04, 0.935, z + 0.23), Color8(60, 64, 70), n)
			bx.call(-0.56 + e * 1.0, -0.42 + e * 1.0, 0.93, 0.95, z + 0.12, z + 0.16, F.BK, 0.005)
		bx.call(-0.91, 0.91, 0.08, 0.90, z + 0.26, z + 0.38, LINEN, 0.04)
		bx.call(0.52, 0.90, 0.16, 0.80, z + 0.38, z + 0.48, LINEN, 0.04)      # pillow
		M.dpoly(pt, E, [w.call(0.30, 0.045, z + 0.88), w.call(0.72, 0.045, z + 0.88), w.call(0.72, 0.045, z + 0.96), w.call(0.30, 0.045, z + 0.96)], LAMP if s != 2 else Color8(90, 90, 90), n)      # reading lamp
		if s == 1 or s == 3:      # sleeper on their back under the blanket
			B.lz(pt, B.fx(T, B.bp(E, w.call(0, 0.46, z + 0.38)), B.bd(E, Vector3(0, 0, 1)), B.bd(E, Vector3(1, 0, 0))), [[-0.93, 0.09, 0, 0.10, 0.16, 0.05], [-0.80, 0.13, 0, 0.13, 0.17, 0.06], [-0.30, 0.10, 0, 0.11, 0.20, 0.06], [0.05, 0.13, 0, 0.14, 0.24, 0.07], [0.36, 0.13, 0, 0.13, 0.25, 0.07]], BLKT)
			who += 1
			var Fh := B.fx(T, B.bp(E, w.call(0.50, 0.46, z + 0.56)), B.bd(E, Vector3(0, 0, 1)), B.bd(E, Vector3(1, 0, 0)))
			var sk: Array = SKIN[(who * 7) % 3]
			B.lz(pt, Fh, [[-0.005, 0.048, 0, 0.034, 0.030, 0.016], [0.030, 0.032, 0, 0.066, 0.055, 0.028], [0.085, 0.022, 0, 0.082, 0.068, 0.032], [0.160, 0.012, 0, 0.088, 0.073, 0.035], [0.215, 0.0, 0, 0.074, 0.062, 0.032]], sk)
			B.bx(pt, Fh, 0.098, 0.122, -0.011, 0.011, 0.066, 0.098, sk, 0.005)
			B.lz(pt, Fh, [[0.085, -0.050, 0, 0.046, 0.066, 0.030], [0.155, -0.026, 0, 0.074, 0.079, 0.036], [0.220, -0.012, 0, 0.082, 0.072, 0.036], [0.243, -0.014, 0, 0.052, 0.046, 0.024]], HAIR[who % 3])
			B.lz(pt, Fh, [[-0.20, -0.03, 0, 0.09, 0.19, 0.05], [-0.06, -0.03, 0, 0.09, 0.19, 0.05], [0.0, -0.02, 0, 0.05, 0.07, 0.03]], TEE)
		elif s == 0:
			bx.call(-0.90, 0.44, 0.09, 0.91, z + 0.37, z + 0.415, BLKT, 0.03)
			bx.call(0.30, 0.46, 0.09, 0.915, z + 0.40, z + 0.43, LINEN, 0.01)
		B.rod(pt, E, w.call(-0.95, 0.90, z + 1.02), w.call(0.95, 0.90, z + 1.02), 0.012, I.STL, 6)      # curtain on its rail, in soft folds
		var a0 := -0.93
		var a1: float = [-0.72, -0.72, 0.93, -0.05][s]
		var m := int((a1 - a0) / 0.08)
		for j in m:
			var u0 := a0 + (a1 - a0) * j / m
			var u1 := a0 + (a1 - a0) * (j + 1) / m
			var o0 := 0.89 + (0.03 if j % 2 else -0.02)
			var o1 := 0.89 + (-0.02 if j % 2 else 0.03)
			M.face(pt, E, [w.call(u0, o0, z + 0.33), w.call(u1, o1, z + 0.33), w.call(u1, o1, z + 1.01), w.call(u0, o0, z + 1.01)], w.call((u0 + u1) * 0.5, 0.0, z + 0.66), CURT)
	for z in 9: B.rod(pt, E, w.call(-0.98, 0.98, 0.30 + z * 0.34), w.call(-0.70, 0.98, 0.30 + z * 0.34), 0.014, I.STL, 5)      # ladder at the foot
	for e: float in [-0.98, -0.70]: B.rod(pt, E, w.call(e, 0.98, 0.0), w.call(e, 0.98, 3.2), 0.018, I.STL, 6)

static func duffel(pt, x: float, v: float, z: float, a: Vector3) -> void:
	rod(pt, q(x, v, z + 0.17) - a * 0.36, q(x, v, z + 0.17) + a * 0.36, 0.17, BLKT, 12)
	for e: float in [-0.2, 0.2]: rod(pt, q(x, v, z + 0.17) + a * (e - 0.02), q(x, v, z + 0.17) + a * (e + 0.02), 0.178, F.BK, 12)

static func bunkroom(S, x0: float, x1: float, z: float, seed: int, front := 38.7, open := false) -> void:      # 24 bunks: 3 stacks down either side, 2 across the back
	var pt := M.part(S)
	tiles(pt, x0, x1, front, VB, z, 0.92, TILE, H.DKP, 5)
	var st := func(i: int) -> Array: return [[2, 1, 0], [0, 2, 1], [1, 3, 2], [3, 0, 2], [0, 1, 3], [2, 3, 1], [1, 2, 0], [0, 0, 2]][(i * 3 + seed) % 8]
	for k in 3:
		stack(S, q(x0 + 0.10, 44.45 - k * 2.10, z), Vector3(0, -1, 0) if k % 2 else Vector3(0, 1, 0), X, st.call(k))
		if not open: stack(S, q(x1 - 0.10, 44.45 - k * 2.10, z), Vector3(0, 1, 0), -X, st.call(k + 3))
		else: b(pt, x1 - 1.04, x1 - 0.10, 43.42 - k * 2.10, 45.48 - k * 2.10, z, z + 0.30, H.SHUT, 0.0)      # the near stacks are cut away
		if open: face(pt, [q(x1 - 1.04, 43.42 - k * 2.10, z + 0.31), q(x1 - 0.10, 43.42 - k * 2.10, z + 0.31), q(x1 - 0.10, 45.48 - k * 2.10, z + 0.31), q(x1 - 1.04, 45.48 - k * 2.10, z + 0.31)], UP, I.SEC)
	var m := (x0 + x1) * 0.5
	for e: float in [-1.05, 1.05]: stack(S, q(m + e, VB - 0.04, z), X * (1.0 if e < 0 else -1.0), N, st.call(6 if e < 0 else 7))
	pt = M.part(S)
	lamps(pt, x0 + 1.4, x1 - 1.2, 41.8, z + 3.55)
	b(pt, m - 0.8, m + 0.8, 41.5, 42.3, z + 0.70, z + 0.76, CREAM, 0.03)      # table with stools, cards on it
	rod(pt, q(m, 41.9, z), q(m, 41.9, z + 0.7), 0.06, I.STL, 8)
	for k in 5: M.dpoly(pt, T, [q(m - 0.5 + k * 0.2, 41.8, z + 0.765), q(m - 0.38 + k * 0.2, 41.75, z + 0.765), q(m - 0.36 + k * 0.2, 41.92, z + 0.765), q(m - 0.48 + k * 0.2, 41.97, z + 0.765)], F.WHT, UP)
	for e: Array in [[-0.5, 41.0], [0.5, 41.0], [-0.4, 42.8], [0.5, 42.8]]:
		rod(pt, q(m + e[0], e[1], z), q(m + e[0], e[1], z + 0.42), 0.05, I.STL, 8)
		rod(pt, q(m + e[0], e[1], z + 0.40), q(m + e[0], e[1], z + 0.46), 0.18, F.BK, 14)
	man(S, m - 0.5, 40.94, z, -PI * 0.5, "talk")
	if seed % 2: man(S, m + 0.5, 40.94, z, -PI * 0.5, "read", TEEW)
	man(S, m + 0.5, 42.86, z, PI * 0.5, "eat")
	if seed % 3 != 1: man(S, x0 + 1.75, 40.2, z, PI, "reach")
	pt = M.part(S)
	duffel(pt, x0 + 1.45, 43.6, z, N)
	duffel(pt, x1 - 1.55, 39.6, z, X)
	for e in 3: b(pt, x1 - 1.55 - 0.3 * e, x1 - 1.35 - 0.3 * e, 44.2, 44.5, z, z + 0.26, VI.BT, 0.05)      # boots in a row

static func washroom(S, x0: float, x1: float, z: float, seed: int) -> void:
	var pt := M.part(S)
	tiles(pt, x0, x1, 38.7, VB, z, 0.5, LINEN, TILQ, 4)
	b(pt, x0, x1, VB - 0.06, VB - 0.03, z, z + 3.6, LINEN, 0.0)
	b(pt, x0 + 1.9, x1 - 0.2, 44.75, VB - 0.05, z + 0.78, z + 0.92, H.SHUT, 0.03)      # basins under one long mirror
	b(pt, x0 + 1.9, x1 - 0.2, 45.36, VB - 0.05, z + 1.25, z + 2.25, B.ramp([[60, 78, 90], [92, 114, 128], [126, 150, 164], [156, 180, 193], [184, 205, 216], [222, 234, 240]]), 0.02)
	strip(pt, q(x0 + 2.0, 45.35, z + 2.40), q(x1 - 0.3, 45.35, z + 2.40), 0.14, N, LAMP)
	for k in 5:
		var x := x0 + 2.4 + k * 0.92
		K.ring(pt, T, q(x, 45.05, z + 0.922), UP, 0.26, 0.0, 0.20, 0.03, LINEN, false, 14)
		B.disc(pt, T, q(x, 45.05, z + 0.928), UP, 0.20, Color8(120, 132, 140), 14)
		rod(pt, q(x, 45.32, z + 0.92), q(x, 45.32, z + 1.10), 0.018, I.STL, 6)
		rod(pt, q(x, 45.32, z + 1.10), q(x, 45.14, z + 1.07), 0.016, I.STL, 6)
	for k in 5:      # shower stalls down the left wall
		var v := 39.3 + k * 1.22
		b(pt, x0 + 0.1, x0 + 1.55, v - 0.03, v + 0.03, z, z + 2.3, CREAM, 0.01)
		if k == 4: break
		b(pt, x0 + 1.48, x0 + 1.53, v + 0.06, v + 1.16, z + 0.25, z + 2.05, B.ramp([[80, 104, 114], [116, 142, 152], [150, 176, 185], [176, 200, 208], [198, 218, 224], [226, 238, 242]]), 0.01)
		b(pt, x0 + 1.53, x0 + 1.56, v + 1.0, v + 1.06, z + 1.0, z + 1.25, F.BK, 0.005)
		strip(pt, q(x0 + 1.54, v + 0.2, z + 2.18), q(x0 + 1.54, v + 1.0, z + 2.18), 0.06, X, F.BLUE if (k + seed) % 2 else V.GO)
		for j in 3: K.ring(pt, T, q(x0 + 0.75, v + 0.6, z + 2.5 + j * 0.0), UP, 0.0, 0.0, 0.15, -0.03, I.STL, false, 10) if j == 0 else null
	rod(pt, q(x0 + 0.3, 39.3, z + 2.75), q(x0 + 0.3, 44.2, z + 2.75), 0.06, H.COP, 8)
	rod(pt, q(x0 + 0.5, 39.3, z + 2.75), q(x0 + 0.5, 44.2, z + 2.75), 0.06, I.STL, 8)
	b(pt, x0 + 2.7, x1 - 1.0, 41.6, 42.0, z + 0.40, z + 0.46, CREAM, 0.02)      # bench, towels on hooks
	for e: float in [x0 + 3.0, x1 - 1.3]: b(pt, e - 0.04, e + 0.04, 41.65, 41.95, z, z + 0.4, I.STL)
	for k in 3: b(pt, x0 + 3.0 + k * 0.42, x0 + 3.32 + k * 0.42, 41.66, 41.94, z + 0.46, z + 0.54, [LINEN, CURT, LINEN][k], 0.03)
	lamps(pt, x0 + 0.8, x1 - 0.4, 42.6, z + 3.55)
	man(S, x0 + 2.4, 44.42, z, -PI * 0.5, "wash", TEEW)
	man(S, x0 + 4.24, 44.42, z, -PI * 0.5, "wash")
	man(S, x1 - 1.6, 42.9, z, 2.4, "walk", TEEW)

# ------------------------------------------------------------ mess hall
static func meal(pt, x: float, v: float, z: float, k: int, d: float) -> void:      # tray: plate, cup, bread
	b(pt, x - 0.20, x + 0.20, v - 0.14, v + 0.14, z, z + 0.02, H.SHUT, 0.005)
	B.disc(pt, T, q(x - 0.05, v, z + 0.026), UP, 0.10, F.WHT, 12)
	B.disc(pt, T, q(x - 0.05, v, z + 0.032), UP, 0.065, [Color8(172, 104, 48), Color8(110, 128, 58), Color8(188, 150, 80)][k % 3], 8)
	rod(pt, q(x + 0.13, v + d * 0.06, z + 0.02), q(x + 0.13, v + d * 0.06, z + 0.12), 0.034, [RED, CURT, LINEN][k % 3], 8)
static func table(S, x: float, v: float, z: float, k: int, full := 8) -> void:      # eight places, benches fixed to the table
	var pt := M.part(S)
	b(pt, x - 1.55, x + 1.55, v - 0.42, v + 0.42, z + 0.72, z + 0.78, LINEN, 0.03)
	for e: float in [-1.0, 1.0]:
		rod(pt, q(x + e, v, z), q(x + e, v, z + 0.72), 0.06, I.STL, 8)
		rod(pt, q(x + e, v - 0.75, z + 0.22), q(x + e, v + 0.75, z + 0.22), 0.04, I.STL, 6)
		b(pt, x - 1.5, x + 1.5, v + e * 0.80 - 0.15, v + e * 0.80 + 0.15, z + 0.40, z + 0.46, CURT, 0.03)
		for g: float in [-1.0, 1.0]: rod(pt, q(x + g, v + e * 0.75, z + 0.22), q(x + g, v + e * 0.75, z + 0.42), 0.04, I.STL, 6)
	var n := 0
	for e: float in [-1.0, 1.0]:
		for i in 4:
			if (i * 3 + k * 5 + int(e > 0.0) * 2) % 8 >= full: continue
			var px := x - 1.14 + i * 0.76
			man(S, px, v + e * 0.80, z, PI * 0.5 * e, ["eat", "talk", "eat", "read", "eat"][(k + i * 2 + int(e > 0.0)) % 5] if full > 0 else "eat", TEE if (k + i) % 4 else TEEW)
			meal(M.part(S), px, v + e * 0.24, z + 0.78, k + i, e)
			n += 1
static func tray(S, x: float, v: float, z: float, yaw: float, k: int, wk := false) -> void:
	var o := pose("tray")
	if wk: o.merge({"fl": Vector3(0.24, -0.10, 0), "fr": Vector3(-0.26, 0.10, 0.03), "pel": Vector3(0, 0, 0.89)})
	off(S, VI.place(yaw, q(x, v, z)), o, TEE if k % 3 else TEEW)
	var pt := M.part(S)
	var c: Vector3 = VI.place(yaw, q(x, v, z)) * Vector3(0.46, 0, 1.10)
	b(pt, c.x - 0.18, c.x + 0.18, -c.y - 0.18, -c.y + 0.18, c.z, c.z + 0.025, H.SHUT, 0.005)
	B.disc(pt, T, c + Vector3(-0.03, 0, 0.032), UP, 0.10, F.WHT, 12)
	B.disc(pt, T, c + Vector3(-0.03, 0, 0.038), UP, 0.065, [Color8(172, 104, 48), Color8(110, 128, 58), Color8(188, 150, 80)][k % 3], 8)
static func galley(S, x0: float, x1: float, z: float) -> void:      # serving line, cooks and ovens along the outer wall
	var pt := M.part(S)
	b(pt, x0, x1, 43.0, 43.7, z, z + 0.92, H.SHUT, 0.03)
	b(pt, x0, x1, 42.62, 42.92, z + 0.84, z + 0.88, I.STL, 0.01)      # rail to slide a tray along
	for k in int((x1 - x0) / 1.6): rod(pt, q(x0 + 0.5 + k * 1.6, 42.98, z + 0.5), q(x0 + 0.5 + k * 1.6, 42.66, z + 0.84), 0.03, I.STL, 6)
	for k in int((x1 - x0) / 0.8):
		var x := x0 + 0.42 + k * 0.8
		b(pt, x - 0.33, x + 0.33, 43.10, 43.58, z + 0.90, z + 0.95, I.STL, 0.01)
		M.dpoly(pt, T, [q(x - 0.28, 43.15, z + 0.955), q(x + 0.28, 43.15, z + 0.955), q(x + 0.28, 43.53, z + 0.955), q(x - 0.28, 43.53, z + 0.955)], [Color8(170, 96, 44), Color8(96, 124, 52), Color8(214, 178, 96), Color8(160, 58, 40), Color8(226, 214, 184)][k % 5], UP)
	for k in int((x1 - x0) / 2.4) + 1: rod(pt, q(minf(x0 + 0.05 + k * 2.4, x1 - 0.05), 43.35, z + 0.9), q(minf(x0 + 0.05 + k * 2.4, x1 - 0.05), 43.35, z + 1.62), 0.025, I.STL, 6)
	b(pt, x0, x1, 43.05, 43.65, z + 1.60, z + 1.66, H.SHUT, 0.02)      # lit shelf over the food
	strip(pt, q(x0 + 0.1, 43.05, z + 1.63), q(x1 - 0.1, 43.05, z + 1.63), 0.05, N, Color(1.0, 0.72, 0.36, 0.985))
	for k in int((x1 - x0) / 1.5):      # ovens and fridges on the wall, hood over them
		var x := x0 + 0.1 + k * 1.5
		var tall := k % 3 == 2
		b(pt, x, x + 1.4, 44.7, 45.42, z, z + (2.1 if tall else 0.95), H.SHUT, 0.03)
		if tall:
			strip(pt, q(x + 0.7, 44.7, z + 0.1), q(x + 0.7, 44.7, z + 2.0), 0.03, N, Color8(70, 74, 80))
			for e: float in [0.6, 0.8]: b(pt, x + e - 0.02, x + e + 0.02, 44.62, 44.7, z + 0.9, z + 1.4, F.BK, 0.005)
		else:
			b(pt, x + 0.15, x + 1.25, 44.68, 44.7, z + 0.25, z + 0.75, F.BK, 0.01)
			strip(pt, q(x + 0.3, 44.67, z + 0.45), q(x + 1.1, 44.67, z + 0.45), 0.20, N, Color(1.0, 0.55, 0.18, 0.985))
			for e: float in [0.4, 1.0]: rod(pt, q(x + e, 45.05, z + 0.95), q(x + e, 45.05, z + 1.22), 0.17, I.STL, 14)
	b(pt, x0, x1, 44.6, 45.45, z + 2.5, z + 3.1, I.STL, 0.12)
	strip(pt, q(x0 + 0.1, 44.6, z + 2.62), q(x1 - 0.1, 44.6, z + 2.62), 0.12, N, LAMP)
	for k in 3: rod(pt, q(lerpf(x0, x1, 0.2 + 0.3 * k), 45.0, z + 3.1), q(lerpf(x0, x1, 0.2 + 0.3 * k), 45.0, z + 6.1), 0.28, I.STL, 14)
	var white := [TEEW, LINEN, LINEN]
	for k in int((x1 - x0) / 2.6): man(S, x0 + 1.3 + k * 2.6, 44.1, z, PI * 0.5, "work", white[0], white[1], white[2])
static func mess(S, v0: float, rows: Array, full: int) -> void:
	var z: float = D[0]
	var pt := M.part(S)
	tiles(pt, XA if v0 < 30.0 else -11.8, XB, v0, VB, z, 1.1, TILE, TILQ, 2)
	galley(S, -1.0, 16.2, z)
	for r in rows.size():
		for k in 7:
			var x := -9.6 + k * 4.0
			table(S, x, rows[r], z, k + r * 3, full)
	for k in 9: tray(S, 13.6 - k * 1.5 - 0.2 * (k % 2), 42.25, z, PI if k < 0 else -PI * 0.5 if k in [2, 4, 7] else 0.0, k)      # queue slides along the rail toward the bow
	pt = M.part(S)
	b(pt, -10.8, -2.2, 45.30, 45.46, z + 1.5, z + 5.3, F.BK, 0.06)      # big screen: the world below
	M.dpoly(pt, T, [q(-10.6, 45.28, z + 1.7), q(-2.4, 45.28, z + 1.7), q(-2.4, 45.28, z + 5.1), q(-10.6, 45.28, z + 5.1)], Color8(14, 24, 40), N)
	B.disc(pt, T, q(-6.5, 45.27, z + 3.4), N, 1.45, Color8(38, 78, 118), 40)
	for e: Array in [[-6.9, 3.9, 0.52], [-6.2, 3.1, 0.62], [-7.1, 2.8, 0.34], [-5.9, 4.1, 0.30]]: B.disc(pt, T, q(e[0], 45.262, z + e[1]), N, e[2], Color8(96, 122, 84), 14)
	K.ring(pt, T, q(-6.5, 45.25, z + 3.4), N, 1.72, 0.0, 1.76, 0.0, I.YEL, false, 40)
	for k in 5: strip(pt, q(-4.3, 45.27, z + 4.5 - k * 0.3), q(-3.5 + 0.2 * (k % 3), 45.27, z + 4.5 - k * 0.3), 0.10, N, Color(0.80, 0.92, 1.0, 0.985))
	for v in [40.0] if v0 > 30.0 else [27.0, 31.4, 35.8, 40.2]:
		lamps(pt, -11.2 if v0 > 30.0 else XA + 0.6, XB - 0.4 if v0 > 30.0 else 9.0, v, z + 4.4)
		var x := -11.0
		while x < (XB - 2.0 if v0 > 30.0 else 7.0):
			for e: float in [0.4, 2.0]: rod(pt, q(x + e, v, z + 4.5), q(x + e, v, z + 6.2), 0.006, I.STL, 4)
			x += 3.0
	pipes(pt, XA if v0 < 30.0 else -11.8, XB, 38.4, z + 5.6)

# ------------------------------------------------------------ gear room, armoury, gym
static func vest(pt, o: Vector3, n: Vector3) -> void:      # armour vest on a hanger, front along n
	var E := B.fz(T, o, UP, n)
	B.lz(pt, E, [[0.03, 0.0, 0, 0.09, 0.16, 0.05], [0.24, 0.0, 0, 0.10, 0.19, 0.05], [0.40, 0.0, 0, 0.07, 0.15, 0.04], [0.47, 0.0, 0, 0.04, 0.12, 0.02]], VI.CR)
	for i in 3: B.bx(pt, E, 0.09, 0.135, -0.13 + i * 0.09, -0.05 + i * 0.09, 0.05, 0.17, VI.UN, 0.008)
static func helmet(pt, o: Vector3, n: Vector3) -> void:
	var E := B.fz(T, o, UP, n)
	B.lz(pt, E, [[0.0, 0.0, 0, 0.128, 0.110, 0.050], [0.05, 0.0, 0, 0.133, 0.114, 0.054], [0.10, 0.0, 0, 0.124, 0.106, 0.056], [0.14, -0.004, 0, 0.092, 0.080, 0.044], [0.16, -0.006, 0, 0.046, 0.042, 0.022]], VI.HM)
	B.bx(pt, E, 0.118, 0.142, -0.022, 0.022, 0.03, 0.08, VI.GU, 0.005)
static func locker(pt, x: float, z: float, full: bool, no: int) -> void:      # open locker 1.0 m wide: helmet shelf, vest, pouch belt, boots
	b(pt, x - 0.5, x + 0.5, 45.30, 45.44, z, z + 2.5, H.WD, 0.0)
	for e: float in [-0.5, 0.5]: b(pt, x + e - 0.025, x + e + 0.025, 44.72, 45.4, z, z + 2.5, RED, 0.01)
	for h: float in [0.42, 1.92, 2.47]: b(pt, x - 0.48, x + 0.48, 44.72, 45.4, z + h, z + h + 0.04, RED, 0.01)
	strip(pt, q(x - 0.3, 44.71, z + 2.40), q(x + 0.3, 44.71, z + 2.40), 0.06, N, V.GO if full else F.REDL)
	rod(pt, q(x - 0.46, 45.1, z + 1.78), q(x + 0.46, 45.1, z + 1.78), 0.015, I.STL, 6)
	b(pt, x - 0.40, x + 0.40, 44.85, 45.25, z + 0.46, z + 0.72, BLKT, 0.08)      # pack
	if full:
		helmet(pt, q(x - 0.18, 45.02, z + 1.97), N)
		vest(pt, q(x - 0.02, 45.06, z + 1.22), N)
	else: rod(pt, q(x, 45.1, z + 1.78), q(x, 45.1, z + 1.62), 0.01, I.STL, 5)
	for e: float in [-0.22, -0.05] if full else []: b(pt, x + e - 0.05, x + e + 0.05, 44.8, 45.08, z + 0.03, z + 0.26, VI.BT, 0.03)
static func gear(S, x0: float, x1: float, z: float) -> void:
	var pt := M.part(S)
	tiles(pt, x0, x1, 38.7, VB, z, 1.05, H.DKP, H.DKQ, 3)
	var n := int((x1 - x0 - 0.3) / 1.02)
	var out := [1, 2, 5, 6, 8, 11]
	for k in n: locker(pt, x0 + 0.66 + k * 1.02, z, not (k in out), k)
	strip(pt, q(x0 + 0.2, 44.70, z + 2.62), q(x1 - 0.2, 44.70, z + 2.62), 0.10, N, LAMP)
	for v: float in [43.0, 40.6]:
		for x: float in [x0 + 2.4, x0 + 7.0, x0 + 11.6]:      # benches
			b(pt, x - 1.6, x + 1.6, v - 0.19, v + 0.19, z + 0.40, z + 0.46, CREAM, 0.03)
			for e: float in [-1.2, 1.2]: b(pt, x + e - 0.04, x + e + 0.04, v - 0.15, v + 0.15, z, z + 0.4, I.STL)
	lamps(pt, x0 + 0.6, x1 - 0.4, 41.8, z + 3.55)
	pipes(pt, x0, x1, 44.4, z + 3.5)
	var f := {"rifle": false}
	man(S, x0 + 1.7, 43.94, z, -PI * 0.5, "reach")
	man(S, x0 + 5.8, 43.98, z, -PI * 0.5, "reach")
	man(S, x0 + 1.6, 42.94, z, PI * 0.5, "tie")
	man(S, x0 + 6.4, 42.94, z, PI * 0.5, "tie")
	man(S, x0 + 7.7, 42.94, z, PI * 0.5, "sit")
	pt = M.part(S)
	vest(pt, q(x0 + 3.0, 43.0, z + 0.48), N)
	helmet(pt, q(x0 + 3.55, 43.0, z + 0.47), N)
	vest(pt, q(x0 + 8.4, 40.6, z + 0.48), N)
	helmet(pt, q(x0 + 6.0, 40.6, z + 0.47), N)
	H.crew(S, q(x0 + 11.0, 43.05 + 0.75, z), -PI * 0.5, "field", "work")      # dressed, checking each other's kit
	H.crew(S, q(x0 + 9.6, 41.9, z), 0.1, "field", "work")
	H.crew(S, q(x0 + 10.45, 41.85, z), 0.1, "field", "stand")
	man(S, x0 + 12.5, 40.66, z, PI * 0.5, "tie")
	trooper(S, x0 + 4.4, 41.7, z, PI * 0.8, 1.0)
static func armoury(S, x0: float, x1: float, z: float) -> void:
	var pt := M.part(S)
	tiles(pt, x0, x1, 38.7, VB, z, 1.05, H.DKQ, H.DKP, 4)
	b(pt, x0 + 0.1, x1 - 0.1, 45.30, 45.46, z, z + 3.3, F.BK, 0.0)
	for r in 2:      # wall of carbines, butts down
		var w := z + 0.95 + r * 1.12
		b(pt, x0 + 0.2, x1 - 0.2, 44.95, 45.3, w - 0.10, w - 0.03, H.WD)
		b(pt, x0 + 0.2, x1 - 0.2, 45.15, 45.3, w + 0.50, w + 0.56, H.WD)
		for k in int((x1 - x0 - 0.7) / 0.27): if (k * 7 + r * 3) % 11: VI.gun1(S, B.fx(T, q(x0 + 0.42 + k * 0.27, 45.12, w), UP, N))
	pt = M.part(S)
	strip(pt, q(x0 + 0.3, 45.0, z + 3.2), q(x1 - 0.3, 45.0, z + 3.2), 0.12, N, LAMP)
	for k in 7: b(pt, x0 + 0.25 + k * 0.98, x0 + 1.13 + k * 0.98, 44.75, 45.28, z + 0.03, z + 0.55, H.ORD, 0.03)
	for k in 7: strip(pt, q(x0 + 0.4 + k * 0.98, 44.74, z + 0.40), q(x0 + 0.8 + k * 0.98, 44.74, z + 0.40), 0.10, N, F.HAZ)
	b(pt, x0 + 0.1, x1 - 1.9, 41.9, 42.6, z, z + 0.98, H.WD, 0.03)      # issue counter, mesh above it
	b(pt, x0 + 0.05, x1 - 1.85, 41.85, 42.65, z + 0.96, z + 1.02, I.STL, 0.02)
	H.hazard(pt, q(x0 + 0.15, 41.9, z + 0.14), q(x1 - 1.95, 41.9, z + 0.14), 0.14, N)
	for e: float in [x0 + 0.15, x0 + 2.0, x0 + 3.8, x1 - 1.95]: b(pt, e - 0.04, e + 0.04, 42.22, 42.30, z + 1.0, z + 3.72, I.STL)
	b(pt, x0 + 0.1, x1 - 1.9, 42.22, 42.30, z + 2.25, z + 2.31, I.STL)
	for k in int((x1 - x0 - 2.1) / 0.16): rod(pt, q(x0 + 0.2 + k * 0.16, 42.26, z + 2.3), q(x0 + 0.2 + k * 0.16, 42.26, z + 3.7), 0.008, I.STL, 4)
	for k in 8: rod(pt, q(x0 + 0.1, 42.26, z + 2.45 + k * 0.17), q(x1 - 1.9, 42.26, z + 2.45 + k * 0.17), 0.008, I.STL, 4)
	b(pt, x1 - 0.75, x1 - 0.12, 42.9, 44.5, z, z + 0.35, H.ORD, 0.03)      # rocket tubes in a side rack
	for k in 6: rod(pt, q(x1 - 0.45, 43.1 + k * 0.24, z + 0.3), q(x1 - 0.45, 43.1 + k * 0.24, z + 1.45), 0.075, VI.HM, 10)
	for k in 2: VI.gun1(S, B.fx(T, q(x0 + 0.5 + k * 1.7, 42.1, z + 1.10), X, N))
	for k in 6: b(M.part(S), x0 + 3.5 + k * 0.14, x0 + 3.6 + k * 0.14, 42.05, 42.3, z + 1.02, z + 1.22, VI.GU, 0.01)      # magazines
	lamps(M.part(S), x0 + 0.5, x1 - 0.5, 41.0, z + 3.55)
	H.crew(S, q(x0 + 1.4, 43.15, z), PI * 0.5, "red", "work")
	H.crew(S, q(x0 + 3.6, 43.2, z), PI * 0.5, "red", "work")
	H.crew(S, q(x0 + 1.4, 41.35, z), -PI * 0.5, "field", "work")
	trooper(S, x0 + 3.4, 40.9, z, -PI * 0.5)
	trooper(S, x0 + 4.6, 40.3, z, -PI * 0.55)
static func gym(S, x0: float, x1: float, z: float) -> void:
	var pt := M.part(S)
	tiles(pt, x0, x1, 38.7, VB, z, 1.05, F.BK, I.DK, 2)
	b(pt, x0 + 2.0, x1 - 0.1, 45.38, 45.46, z + 0.3, z + 2.4, B.ramp([[60, 78, 90], [92, 114, 128], [126, 150, 164], [156, 180, 193], [184, 205, 216], [222, 234, 240]]), 0.02)      # mirror
	for k in 2:      # dumb-bell rack
		b(pt, x0 + 2.4, x1 - 0.4, 44.9, 45.25, z + 0.35 + k * 0.45, z + 0.41 + k * 0.45, I.STL)
		for i in 7:
			var x := x0 + 2.7 + i * 0.52
			for e: float in [-0.13, 0.13]: rod(pt, q(x + e - 0.05, 45.05, z + 0.52 + k * 0.45), q(x + e + 0.05, 45.05, z + 0.52 + k * 0.45), 0.09 - 0.008 * (i % 4), F.BK, 10)
			rod(pt, q(x - 0.1, 45.05, z + 0.52 + k * 0.45), q(x + 0.1, 45.05, z + 0.52 + k * 0.45), 0.018, I.STL, 6)
	for e: float in [x0 + 2.4, x1 - 0.4]: b(pt, e - 0.04, e + 0.04, 44.95, 45.25, z, z + 0.95, I.STL)
	for k in 2:      # running machines
		var x := x0 + 0.95 + 0.0
		var v := 44.1 - k * 1.5
		b(pt, x - 0.75, x + 0.95, v - 0.42, v + 0.42, z, z + 0.18, H.WD, 0.04)
		b(pt, x - 0.65, x + 0.85, v - 0.30, v + 0.30, z + 0.18, z + 0.20, VI.GU, 0.0)
		for e: float in [-0.38, 0.38]: rod(pt, q(x - 0.62, v + e, z + 0.18), q(x - 0.55, v + e, z + 1.25), 0.03, I.STL, 6)
		b(pt, x - 0.72, x - 0.60, v - 0.36, v + 0.36, z + 1.15, z + 1.45, F.BK, 0.03)
		strip(pt, q(x - 0.60, v - 0.22, z + 1.30), q(x - 0.60, v + 0.22, z + 1.30), 0.16, X, F.BLUE)
		man(S, x + 0.05, v, z + 0.20, PI, "run", TEEW)
	pt = M.part(S)
	for e: float in [-1.0, 1.0]:      # punch bag on a frame
		rod(pt, q(x1 - 1.6 + e * 0.9, 41.0, z), q(x1 - 1.6 + e * 0.9, 41.0, z + 2.9), 0.05, I.YEL, 8)
		b(pt, x1 - 1.6 + e * 0.9 - 0.05, x1 - 1.6 + e * 0.9 + 0.05, 40.5, 41.5, z, z + 0.08, I.YEL)
	rod(pt, q(x1 - 2.5, 41.0, z + 2.9), q(x1 - 0.7, 41.0, z + 2.9), 0.05, I.YEL, 8)
	rod(pt, q(x1 - 1.6, 41.0, z + 2.9), q(x1 - 1.6, 41.0, z + 2.0), 0.012, I.STL, 5)
	rod(pt, q(x1 - 1.6, 41.0, z + 0.9), q(x1 - 1.6, 41.0, z + 2.0), 0.19, RED, 16)
	man(S, x1 - 1.55, 40.28, z, -PI * 0.5, "box")
	man(S, x0 + 3.2, 43.9, z, -PI * 0.5, "press")
	pt = M.part(S)
	var c := q(x0 + 3.2, 43.9, z)      # bar held overhead: he faces the mirror, so it runs along x
	rod(pt, c + Vector3(-0.9, -0.17, 1.90), c + Vector3(0.9, -0.17, 1.90), 0.018, I.STL, 6)
	for e: float in [-0.8, 0.8]: rod(pt, c + Vector3(e - 0.05, -0.17, 1.90), c + Vector3(e + 0.05, -0.17, 1.90), 0.21, F.BK, 16)
	lamps(pt, x0 + 0.6, x1 - 0.4, 42.4, z + 3.55)

# ------------------------------------------------------------ stairs up to the hangar
const SV := 46.3
static func stair(S, z0: float, z1: float, near: bool) -> void:      # one flight along v; near = the half next to the camera, which runs back toward the ship's middle
	var pt := M.part(S)
	var x0 := -14.0 if near else -16.75
	var x1 := -11.6 if near else -14.35
	var n := int(round((z1 - z0) / 0.19))
	var a := 51.2 if near else 47.9
	var e := 47.9 if near else 51.2
	for k in n:
		var v0 := lerpf(a, e, float(k) / n)
		var v1 := lerpf(a, e, float(k + 1) / n)
		var z := lerpf(z0, z1, float(k + 1) / n)
		b(pt, x0 + 0.1, x1 - 0.1, minf(v0, v1), maxf(v0, v1) + 0.03, z - 0.05, z, H.DKP, 0.0)
		strip(pt, q(x0 + 0.15, v0 + (0.03 if e > a else -0.03), z + 0.002), q(x1 - 0.15, v0 + (0.03 if e > a else -0.03), z + 0.002), 0.05, UP, F.HAZ)
	for x: float in [x0 + 0.05, x1 - 0.05]:      # stringers and rails
		F.blk(pt, T, q(x, (a + e) * 0.5, (z0 + z1) * 0.5 - 0.22), Vector3(0.045, 0, 0), q(0, (e - a) * 0.5, (z1 - z0) * 0.5) , Vector3(0, 0, 0.26), I.YEL, 1.0)
		for k in 4: rod(pt, q(x, lerpf(a, e, k / 3.0), lerpf(z0, z1, k / 3.0)), q(x, lerpf(a, e, k / 3.0), lerpf(z0, z1, k / 3.0) + 1.0), 0.022, I.YEL, 6)
		for h: float in [0.52, 1.0]: rod(pt, q(x, a, z0 + h), q(x, e, z1 + h), 0.025, I.YEL, 6)
static func climb(S, z0: float, z1: float, near: bool, k: float, lane: float, st: float) -> void:      # a soldier on that flight, k = how far up
	var n := int(round((z1 - z0) / 0.19))
	var j := clampi(int(k * n), 0, n - 3)
	var a := 51.2 if near else 47.9
	var e := 47.9 if near else 51.2
	var run := absf(e - a) / n
	var rise := (z1 - z0) / n
	var v := lerpf(a, e, (j + 0.5) / n)
	var z := z0 + rise * (j + 1)
	var yaw := PI * 0.5 if near else -PI * 0.5
	var fw := Vector3(run * 2.0, 0, rise * 2.0)
	var o := {"root": VI.place(yaw, q((-12.8 if near else -15.55) + lane, v, z)), "cpitch": -0.16, "pel": Vector3(run * 0.75, 0, rise * 1.0 + 0.83)}
	o.merge({"fl": fw + Vector3(0, -0.11, 0), "fr": Vector3(0, 0.11, 0), "frpitch": 0.0} if st > 0.0 else {"fr": fw + Vector3(0, 0.11, 0), "fl": Vector3(0, -0.11, 0)})
	VI.build(S, T, VI.full(o))
static func landing(pt, v0: float, v1: float, z: float) -> void:
	b(pt, -16.8, -11.55, v0, v1, z - 0.16, z, H.DKP, 0.0)
	face(pt, [q(-11.54, v0, z - 0.16), q(-11.54, v1, z - 0.16), q(-11.54, v1, z), q(-11.54, v0, z)], X, I.SEC)
static func levels() -> Array: return [[D[3], D[2]], [D[2], D[1]], [D[1], D[0]], [D[0], 13.15], [13.15, 18.1]]
static func tower(S) -> void:
	var pt := M.part(S)
	var zt := 21.6
	b(pt, -17.0, -16.86, SV, 52.8, -5.0, zt, H.WD, 0.0)      # wall behind
	for j in 11: for i in 2: H.panel(pt, q(-16.86, SV + 0.05 + i * 3.2, -4.4 + j * 2.34), Vector3(0, -3.15, 0), 2.3, X, 1)
	b(pt, -17.0, -11.5, 52.6, 52.9, -5.0, zt, H.WL, 0.0)
	face(pt, [q(-11.49, 52.6, -5.0), q(-11.49, 52.9, -5.0), q(-11.49, 52.9, zt), q(-11.49, 52.6, zt)], X, I.SEC)
	b(pt, -17.0, -11.5, SV, 52.9, zt, zt + 0.5, H.WD, 0.0)
	face(pt, [q(-11.49, SV, zt), q(-11.49, 52.9, zt), q(-11.49, 52.9, zt + 0.5), q(-11.49, SV, zt + 0.5)], X, I.SEC)
	landing(pt, SV, 52.6, D[3])
	for L: Array in levels():
		var m: float = (L[0] + L[1]) * 0.5
		landing(pt, 51.2, 52.6, m)
		landing(pt, SV, 47.9, L[1])
		H.rail(pt, q(-16.7, 52.5, m), q(-11.7, 52.5, m), 1.0)
		strip(pt, q(-16.8, 49.2, m + 1.6), q(-16.8, 50.2, m + 1.6), 0.18, X, LAMP)
		strip(pt, q(-16.6, 52.59, m + 2.0), q(-12.0, 52.59, m + 2.0), 0.12, N, LAMP)
		strip(pt, q(-14.0, 52.59, m + 0.35), q(-14.0, 52.59, m + 1.35), 0.24, N, F.REDL)
	for L: Array in levels():
		var m: float = (L[0] + L[1]) * 0.5
		stair(S, L[0], m, false)
		stair(S, m, L[1], true)
static func column(S) -> void:      # one platoon on the stairs, two abreast
	var i := 0
	for L: Array in levels():
		var m: float = (L[0] + L[1]) * 0.5
		for near: bool in [false, true]:
			var a: float = m if near else L[0]
			var c: float = L[1] if near else m
			for k in 2:
				for lane: float in [-0.52, 0.52]:
					climb(S, a, c, near, 0.18 + k * 0.42 + (0.06 if lane > 0.0 else 0.0), lane, 1.0 if (i + int(lane > 0.0)) % 2 else -1.0)
				i += 1
static func beside(S) -> void:      # cut through the lobbies and the hangar, level with the doors
	var pt := M.part(S)
	var xf := -14.0
	var cut := func(v0: float, v1: float, z0: float, z1: float, rp: Array) -> void:
		b(pt, -17.0, xf, v0, v1, z0, z1, rp, 0.0)
		face(pt, [q(xf + 0.01, v0, z0), q(xf + 0.01, v1, z0), q(xf + 0.01, v1, z1), q(xf + 0.01, v0, z1)], X, I.SEC)
	var v0 := 36.0
	cut.call(v0, SV, -5.0, D[3] - 0.02, H.WD)
	for d in 3: cut.call(v0, SV, D[d] - 0.45, D[d] - 0.02, H.WD)
	cut.call(v0, SV, ROOF, 15.96, H.WD)
	b(pt, -17.0, -16.4, v0, VB, -4.4, ROOF, H.WL, 0.0)
	for d in 4: cut.call(VB, SV, D[d] + 2.6, top(d), H.WL)      # wall over every door
	cut.call(VB, SV, 15.96, 18.1, H.WL)
	cut.call(VB, SV, 21.0, 25.0, H.WL)
	b(pt, -17.0, -16.4, VB, SV, -5.0, 25.0, H.WL, 0.0)
	b(pt, -17.0, -16.1, v0, VB, 15.96, 25.0, H.WD, 0.0)
	for j in 3: for i in 4: H.panel(pt, q(-16.1, v0 + 0.05 + i * 2.36, 18.3 + j * 2.2), Vector3(0, -2.32, 0), 2.16, X, i + j * 5 + 2)
	cut.call(v0, 45.3, 17.05, 18.0, F.N1)
	for j in 4: face(pt, [q(-16.0, v0 + 0.05 + j * 2.3, 18.12), q(xf - 0.05, v0 + 0.05 + j * 2.3, 18.12), q(xf - 0.05, v0 + 2.3 + j * 2.3, 18.12), q(-16.0, v0 + 2.3 + j * 2.3, 18.12)], UP, H.DKP if j % 3 else H.DKQ)
	for d in 4:
		var z: float = D[d]
		tiles(pt, -16.4, xf, v0, SV, z, 1.03, TILE, H.DKP, 3)
		H.num(pt, str(d + 1), q(-16.39, 43.9, z + 1.4), Vector3(0, -1, 0), 1.0, X, F.WHT)
		strip(pt, q(-16.39, 36.6, top(d) - 0.35), q(-16.39, 45.0, top(d) - 0.35), 0.16, X, LAMP)
		strip(pt, q(-16.39, 36.2, z + 1.18), q(-16.39, 45.4, z + 1.18), 0.05, X, Color8(196, 150, 44))
		b(pt, -16.4, -16.3, 38.0, 41.6, z + 0.95, z + 2.5, F.BK, 0.02)
		M.dpoly(pt, T, [q(-16.29, 38.1, z + 1.05), q(-16.29, 41.5, z + 1.05), q(-16.29, 41.5, z + 2.4), q(-16.29, 38.1, z + 2.4)], Color(0.20, 0.44, 0.66, 0.985), X)
		for k in 5: strip(pt, q(-16.28, 38.4, z + 1.25 + k * 0.21), q(-16.28, 39.3 + 0.5 * ((k * 5 + d) % 4), z + 1.25 + k * 0.21), 0.08, X, Color(0.80, 0.92, 1.0, 0.985))
		for v: float in [VB, SV]: b(pt, -15.2, xf, v - 0.06, v + 0.06, z + 2.55, z + 2.7, I.YEL, 0.0)

static func done(S) -> void:
	for p in S:
		for f in p.f: f.glass = true

const WX := [-11.8, -4.4, 3.0, 10.4, 16.9]      # room walls
static func build(S: Array, T0: Dictionary, st: Dictionary) -> void:
	T = T0
	H.T = T0
	V.T = T0
	B.lit = 1.0
	who = 0
	MARK = [["shell", 0]]
	F.rng.seed = 7
	R.B.rng.seed = 7
	I.CUT = []
	match String(st.scene):
		"barracks":
			var v0 := 36.4
			shell(S, v0, XA, XB, [0, 1, 2, 3])
			for d in 4: lobby(S, d, v0)
			var pt := M.part(S)
			for d in [1, 2, 3]:
				tiles(pt, -11.8, XB, v0, 38.7, D[d], 1.15, TILE, H.DKP, 3)
				strip(pt, q(-13.9, 37.5, D[d] + 0.004), q(XB - 0.1, 37.5, D[d] + 0.004), 0.12, UP, F.REDL)
				for x: float in WX.slice(0, 2 if d == 3 else 4): if not (d == 3 and x == -4.4): part_wall(pt, x, 38.7, D[d], top(d))
			for x: float in [3.0, 10.4]: part_wall(pt, x, 38.7, D[3], top(3))
			mark("mess", S)
			mess(S, v0, [38.0, 40.6], 6)
			mark("bunks 1", S)
			for r in 3: bunkroom(S, WX[r], WX[r + 1], D[1], r)
			washroom(S, 10.4, XB, D[1], 0)
			mark("bunks 2", S)
			for r in 3: bunkroom(S, WX[r], WX[r + 1], D[2], r + 4)
			washroom(S, 10.4, XB, D[2], 1)
			mark("gear", S)
			gear(S, -11.8, 3.0, D[3])
			mark("armoury", S)
			armoury(S, 3.0, 10.4, D[3])
			mark("gym", S)
			gym(S, 10.4, XB, D[3])
			mark("corridor", S)
			for w: Array in [[-9.0, 1, 0.0, "walk"], [6.6, 1, PI, "walk2"], [8.0, 2, PI, "walk"], [-12.9, 1, PI * 0.7, "stand"], [-1.0, 2, 0.0, "walk2"]]: man(S, w[0], 37.3, D[w[1]], w[2], w[3], TEE if w[0] < 5.0 else TEEW)
			for k in 4: trooper(S, -8.6 - k * 1.5, 37.4 + 0.1 * (k % 2), D[3], PI, 1.0 if k % 2 else -1.0)
			for k in 2: trooper(S, -14.0, 40.0 + k * 2.2, D[3], -PI * 0.5, 1.0 if k % 2 else -1.0)
		"mess":
			var v0 := 23.3
			shell(S, v0, XA, XB + 8.0, [0])
			for i in S[0].f.size(): S[0].f[i]["nocast"] = true
			var pt := M.part(S)
			b(pt, XA, XB + 8.0, 23.0, 23.3, D[0], ROOF, CREAM, 0.0)
			b(pt, XA, XB + 8.0, 23.3, 23.33, D[0], D[0] + 1.15, H.WD, 0.0)
			strip(pt, q(XA, 23.34, D[0] + 1.18), q(XB, 23.34, D[0] + 1.18), 0.05, -N, Color8(196, 150, 44))
			for k in 6: H.b(pt, XA + 2.0 + k * 5.6, XA + 2.3 + k * 5.6, 23.3, 23.5, D[0], ROOF, I.STL, 0.02)
			for k in 5:      # platoon shields on the inner wall
				var x := XA + 5.0 + k * 5.6
				var c: Color = [Color8(150, 44, 38), Color8(40, 74, 128), Color8(170, 132, 36), Color8(74, 96, 58), Color8(92, 98, 108)][k]
				M.dpoly(pt, T, [q(x - 1.0, 23.34, D[0] + 4.4), q(x + 1.0, 23.34, D[0] + 4.4), q(x + 1.0, 23.34, D[0] + 3.0), q(x, 23.34, D[0] + 2.0), q(x - 1.0, 23.34, D[0] + 3.0)], F.BK[2], -N)
				M.dpoly(pt, T, [q(x - 0.88, 23.36, D[0] + 4.3), q(x + 0.88, 23.36, D[0] + 4.3), q(x + 0.88, 23.36, D[0] + 3.05), q(x, 23.36, D[0] + 2.16), q(x - 0.88, 23.36, D[0] + 3.05)], c, -N)
				for j in k + 1: strip(pt, q(x - 0.5, 23.38, D[0] + 4.0 - j * 0.24), q(x + 0.5, 23.38, D[0] + 4.0 - j * 0.24), 0.11, -N, F.WHT)
			for k in 8: b(pt, XA + 0.2 + k * 4.4, XA + 0.5 + k * 4.4, 23.3, VB, ROOF - 0.45, ROOF, H.WL, 0.0)      # beams
			door(pt, -14.0, VB, D[0], 2.0, 2.6)
			lobbyless(pt)
			for i in S.size():
				for f in S[i].f: f["nocast"] = true
			mess(S, v0, [25.4, 28.2, 31.0, 33.8, 36.6, 39.4], 7)
			for k in 3: tray(S, 1.0 - k * 5.0, 32.4 if k % 2 else 38.0, D[0], PI if k % 2 else 0.4, k + 1, true)
		"bunks":
			shell(S, 38.2, -4.4, 3.2, [1])
			mark("room", S)
			part_wall(M.part(S), -4.31, 38.7, D[1], top(1))
			mark("bunks", S)
			bunkroom(S, -4.2, 3.2, D[1], 1, 38.2, true)
			mark("people", S)
			man(S, 1.7, 39.0, D[1], 2.2, "walk", TEEW)
		"wash": washroom(S, 10.4, XB, D[1], 0)      # these three only for the collision check
		"gym": gym(S, 10.4, XB, D[3])
		"table":
			galley(S, -1.0, 4.0, D[0])
			table(S, -9.6, 38.0, D[0], 0, 8)
			table(S, -5.6, 38.0, D[0], 1, 8)
			table(S, -9.6, 40.6, D[0], 3, 8)
		"gearup":
			shell(S, 38.7, -11.8, 10.4, [3])
			mark("walls", S)
			part_wall(M.part(S), 3.0, 40.8, D[3], top(3) - 0.4)
			mark("gear", S)
			gear(S, -11.8, 3.0, D[3])
			mark("armoury", S)
			armoury(S, 3.0, 10.4, D[3])
		"stairs":
			beside(S)
			mark("tower", S)
			var tw := S.size() + 1      # walls, roof and landings throw no shadow: the stairs keep an even light
			tower(S)
			mark("platoon", S)
			column(S)
			for i in tw:
				for f in S[i].f: f["nocast"] = true
			mark("others", S)
			for k in 4: trooper(S, -14.7 - 0.7 * (k % 2), 44.4 - k * 1.7, 18.12, PI * 0.5, 1.0 if k % 2 else -1.0)
			H.crew(S, q(-15.2, 36.7, 18.12), -PI * 0.5, "yellow", "wave")
			for k in 3: trooper(S, -15.0, 44.8 - k * 1.7, D[3], -PI * 0.5, 1.0 if k % 2 else -1.0)
			man(S, -15.4, 42.6, D[0], 2.0, "stand")
			man(S, -15.2, 40.2, D[1], -0.5, "stand", TEEW)
			man(S, -15.2, 39.0, D[1], -2.4, "stand")
			man(S, -15.3, 43.4, D[2], PI * 0.5, "walk")
	done(S)

static func lobbyless(pt) -> void:      # end wall of the mess, seen from inside: a long stripe and the deck number
	strip(pt, q(XA + 0.02, 24.0, D[0] + 2.0), q(XA + 0.02, 45.0, D[0] + 2.0), 0.35, X, Color8(178, 138, 34))
	strip(pt, q(XA + 0.02, 24.0, D[0] + 1.6), q(XA + 0.02, 45.0, D[0] + 1.6), 0.12, X, F.WHT)
