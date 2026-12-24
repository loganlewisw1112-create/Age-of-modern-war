extends RefCounted
## Steel door. Closes up along the wall, takes the square charge off the back, slaps it on the hinge side: claws bite, the amber X arms. Back along the wall, flat against it,
## helmet turned away. Blast: hinges and lock go, the door is flung in and slams flat on the floor. Off the wall, round the frame rifle first, over the door, into the corner.
## Starts EXACTLY in R.combat() (outside, along the wall) and ends EXACTLY in R.combat() 3.1 m further, inside the room, turned -0.45 rad.
## Scene space: door plane y = 0, outside is +y, opening x -0.55..0.55, hinges at -0.55. Turned and moved into the picture by SC().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const G = preload("../gear.gd")
const K = preload("../terrain_kit.gd")
const V = preload("../victims.gd")
const VK = preload("../veh_kit.gd")
const M = G.M
const LEN := 6.0
const Z := Vector3(0, 0, 1)
const T_TAKE := 0.46
const T_OFF := 0.50
const T_SLAP := 1.16
const T_FREE := 1.32
const T_BOOM := 2.95
const HW := 0.55
const HH := 2.18
const DF := -0.030      # face of the door leaf
const FULL := ["frag", "thermite", "breach"]
const EMPTY := ["frag", "thermite", ""]
const OUT := Vector3(-1.62, 0.55, 0)
const END := Vector3(0.98, -1.15, 0)
const HE := -0.45

static func SC() -> Transform3D: return Transform3D(Basis(Z, -0.27), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.55, 0.25, 0))
static func info() -> Dictionary: return {"title": "Breaching charge on the door", "len": LEN, "loop": false, "cw": 62, "ch": 48, "px": 0.455, "py": 0.70}

const PEL := [[0.0, -1.675, 0.55, 0.945], [0.10, -1.675, 0.55, 0.945], [0.28, -1.55, 0.56, 0.915], [0.46, -1.33, 0.57, 0.925], [0.62, -1.13, 0.56, 0.910], [0.80, -0.96, 0.55, 0.920], [1.00, -0.95, 0.53, 0.905], [1.16, -0.92, 0.50, 0.895], [1.32, -0.92, 0.50, 0.893], [1.46, -0.96, 0.53, 0.895], [1.66, -1.14, 0.58, 0.905], [1.90, -1.48, 0.56, 0.890], [2.14, -1.72, 0.45, 0.850], [2.32, -1.76, 0.405, 0.800], [2.55, -1.765, 0.400, 0.760], [2.95, -1.765, 0.400, 0.750], [3.02, -1.785, 0.400, 0.735], [3.14, -1.760, 0.410, 0.760], [3.36, -1.44, 0.46, 0.880], [3.60, -0.95, 0.60, 0.915], [3.84, -0.50, 0.58, 0.910], [4.10, -0.16, 0.20, 0.925], [4.36, 0.06, -0.36, 0.955], [4.62, 0.33, -0.76, 0.955], [4.88, 0.70, -1.02, 0.925], [5.10, 0.955, -1.135, 0.912], [5.40, 0.93048, -1.12608, 0.945]]
const PT := [[0.0, 0.24, -0.16, 0], [0.10, 0.24, -0.16, 0], [0.50, 0.05, -0.18, 0], [0.80, -0.40, -0.12, 0], [1.16, -0.66, -0.14, 0], [1.34, -0.62, -0.12, 0], [1.60, 0.10, -0.08, 0], [1.90, 0.95, -0.06, 0], [2.20, 1.42, -0.04, 0], [2.95, 1.45, -0.06, 0], [3.12, 1.36, -0.12, 0], [3.36, 0.62, -0.20, 0], [3.60, 0.02, -0.20, 0], [3.84, -0.60, -0.18, 0], [4.10, -1.22, -0.18, 0], [4.36, -1.26, -0.18, 0], [4.62, -0.94, -0.18, 0], [4.88, -0.50, -0.18, 0], [5.16, -0.21, -0.16, 0]]
const CT := [[0.0, 0.36, -0.46, 0], [0.10, 0.36, -0.46, 0], [0.34, 0.46, -0.32, 0], [0.60, 0.20, -0.24, 0], [0.84, -0.10, -0.16, 0], [1.16, -1.02, -0.26, 0], [1.34, -0.94, -0.22, 0], [1.60, 0.0, -0.18, 0], [1.90, 1.05, -0.14, 0], [2.20, 1.56, -0.08, 0], [2.55, 1.66, -0.22, 0], [2.95, 1.66, -0.24, 0], [3.03, 1.74, -0.34, 0], [3.16, 1.50, -0.22, 0], [3.36, 0.74, -0.28, 0], [3.60, 0.02, -0.40, 0], [3.84, -0.82, -0.46, 0], [4.10, -1.36, -0.47, 0], [4.36, -1.22, -0.46, 0], [4.62, -0.78, -0.46, 0], [4.90, -0.26, -0.47, 0], [5.14, -0.07, -0.46, 0], [5.36, -0.09, -0.46, 0]]
const HT := [[0.0, 0.02, -0.20, K.HROLL], [0.10, 0.02, -0.20, K.HROLL], [0.34, -0.20, -0.08, 0], [0.66, -0.52, -0.10, 0], [1.00, -0.86, -0.12, 0], [1.38, -0.86, -0.14, 0], [1.62, -0.30, -0.10, 0], [1.90, 0.40, -0.08, 0], [2.14, 0.62, -0.06, 0], [2.34, 1.40, -0.10, 0], [2.60, 2.62, -0.28, 0], [2.95, 2.70, -0.32, 0], [3.03, 2.74, -0.42, 0], [3.12, 2.30, -0.26, 0], [3.28, 0.80, -0.12, 0], [3.44, -0.05, -0.16, 0], [3.66, -0.70, -0.20, K.HROLL], [3.84, -1.18, -0.20, K.HROLL], [4.10, -1.70, -0.20, K.HROLL], [4.36, -1.56, -0.20, K.HROLL], [4.62, -1.12, -0.20, K.HROLL], [4.90, -0.60, -0.20, K.HROLL], [5.14, -0.41, -0.20, K.HROLL], [5.36, -0.43, -0.20, K.HROLL]]
const AIM := [[0.0, 0.0], [3.30, 0.0], [3.44, -0.10], [3.66, -0.72], [3.84, -1.20], [4.10, -1.72], [4.36, -1.58], [4.62, -1.14], [4.90, -0.62], [5.14, -0.43], [5.36, -0.45]]
const GW := [[0.06, 1.0], [0.28, 0.0], [3.40, 0.0], [3.70, 1.0]]      # 1 = rifle in the shoulder, eye behind it

static func walk(d: float, u: float, x: float, y: float, yaw: float, h := 0.09, z := 0.0) -> Dictionary:
	return {"d": d, "u": u, "s": Vector3(x, y, z), "y": yaw, "p": [[d, 0.10], [d + 0.07, 0.0], [u - 0.10, 0.0], [u, -0.55]], "h": h}

static func body(t: float) -> Dictionary:
	var c := R.combat()
	var w: float = K.c1(GW, t)
	var a: float = K.c1(AIM, t)
	var br := sin(t * 3.0) * (R.ss(2.2, 2.5, t) * (1.0 - R.ss(2.8, 2.9, t)) + R.ss(5.4, 5.6, t) * (1.0 - R.ss(LEN - 0.3, LEN, t)))
	var hit := exp(-maxf(0.0, t - T_BOOM) * 14.0) * R.ss(T_BOOM, T_BOOM + 0.03, t)
	var d := {"pel": K.c3(PEL, t) + Vector3(0, 0, 0.003 * br), "pB": K.trk(PT, t), "cB": K.trk(CT, t) * Basis(Vector3(0, 1, 0), 0.05 * hit - 0.004 * br), "hB": K.trk(HT, t) * Basis(Vector3(0, 1, 0), 0.07 * hit)}
	d["hoff"] = Vector3(0.02, 0, 0).rotated(Z, K.ch(CT, t)[0]).lerp(Vector3(0.045, 0.060, -0.062).rotated(Z, a), w)
	var l0 := OUT + Vector3(0.27, -0.12, 0)
	var r0 := OUT + Vector3(-0.31, 0.15, 0)
	var l1 := END + Vector3(0.27, -0.12, 0).rotated(Z, HE)
	var r1 := END + Vector3(-0.31, 0.15, 0).rotated(Z, HE)
	K.feet(d, "l", [
		{"d": -1.0, "u": 0.50, "s": l0, "y": -0.04, "p": [[0.36, 0.0], [0.50, -0.50]], "h": 0.08},
		{"d": 0.78, "u": 1.64, "s": Vector3(-0.66, 0.36, 0), "y": -0.55, "p": [[0.78, 0.10], [0.85, 0.0], [1.48, 0.0], [1.64, 0.10]], "h": 0.08},
		{"d": 1.90, "u": 3.10, "s": Vector3(-1.53, 0.42, 0), "y": 1.15, "p": [[1.90, -0.25], [1.98, -0.02], [2.98, -0.02], [3.10, -0.50]], "h": 0.10},
		walk(3.33, 3.60, -1.10, 0.47, 0.05), walk(3.84, 4.12, -0.32, 0.46, -0.85), walk(4.36, 4.64, 0.27, -0.56, -1.20, 0.10, 0.046),
		{"d": 4.88, "u": 99.0, "s": l1, "y": -0.04 + HE, "p": [[4.88, 0.10], [4.96, 0.0]]}], t)
	K.feet(d, "r", [
		{"d": -1.0, "u": 0.14, "s": r0, "y": 0.55, "p": [[0.05, 0.0], [0.14, -0.35]], "h": 0.09},
		{"d": 0.46, "u": 1.42, "s": Vector3(-1.08, 0.76, 0), "y": -0.10, "p": [[0.46, 0.10], [0.53, 0.0], [0.90, 0.0], [1.12, -0.22], [1.30, -0.20], [1.42, -0.30]], "h": 0.08},
		{"d": 1.66, "u": 1.92, "s": Vector3(-1.52, 0.80, 0), "y": 0.85, "p": [[1.66, -0.25], [1.76, -0.02], [1.84, -0.02], [1.92, -0.25]], "h": 0.08},
		{"d": 2.14, "u": 3.34, "s": Vector3(-2.02, 0.44, 0), "y": 1.75, "p": [[2.14, -0.25], [2.22, -0.02], [3.10, -0.02], [3.34, -0.75]], "yk": [[3.02, 1.75], [3.30, 0.75]], "h": 0.12},
		walk(3.60, 3.86, -0.72, 0.72, -0.10), walk(4.10, 4.38, -0.14, 0.05, -1.35), walk(4.62, 4.90, 0.32, -0.98, -0.75, 0.09, 0.046),
		{"d": 5.12, "u": 99.0, "s": r1, "y": 0.55 + HE, "p": [[5.12, -0.20], [5.22, 0.0]], "h": 0.05}], t)
	for i in 3:
		K.fit(d, [])
	d["root"] = SC()
	return d

# ---------------------------------------------------------------- the charge
static func b_hand(d: Vector3, lid_: Vector3) -> Basis:   # fingers along d, lid toward lid_
	var z := (lid_ - d.normalized() * lid_.dot(d.normalized())).normalized()
	var x := -d.normalized()
	return Basis(x, z.cross(x), z)

static func seat() -> Dictionary: return G.on(Vector3(-0.415, DF, 1.20), Vector3(0, 1, 0), Vector3(-0.42, 0, -0.90))

static func held(t: float, d: Dictionary) -> Dictionary:
	var a := G.dock(d, 2, 0.085 * R.ss(T_OFF, T_OFF + 0.10, t))
	var ks := [
		[0.58, Vector3(-0.33, 0.27, 1.08), b_hand(Vector3(0.0, 0.10, -1), Vector3(-1, 0.6, 0.1))],
		[0.74, Vector3(0.00, 0.47, 1.02), b_hand(Vector3(0.45, 0.0, -0.8), Vector3(0.0, 1, 0.2))],
		[0.92, Vector3(0.30, 0.20, 1.16), b_hand(Vector3(0.7, -0.4, 0.45), Vector3(0.30, 1, -0.1))]]
	var q := K.frm(ks, t)
	var g: Vector3 = d.pel
	var it := {"p": (q[0] as Vector3) + Vector3(g.x, g.y, 0), "x": (q[1] as Basis).x, "z": (q[1] as Basis).z}
	it = R.mix_item(a, it, R.ss(T_OFF + 0.05, T_OFF + 0.17, t))
	if t > 0.86:
		it = R.mix_item(it, seat(), pow(R.ss(0.86, T_SLAP + 0.03, t), 1.25) if t < T_SLAP else 1.0)
	if t < T_SLAP:
		var h := G.hold(it, -(it.x as Vector3))
		var v: Vector3 = (h.p as Vector3) - (R.frames(d).shoulder_r as Vector3)
		it.p = (it.p as Vector3) + v.limit_length(0.594) - v
	return it

const LP := Vector3(0.235, 0.150, 0.100)
const LD := Vector3(0.32, -0.76, 0.56)
const LU := Vector3(-0.35, 0.30, 0.80)
static func reach(p: Dictionary) -> void:
	var v: Vector3 = (R.grip(p, "rifle", "l").p as Vector3) - (R.frames(p).shoulder_l as Vector3)
	var n := v.length()
	if n > 0.54:
		p.rp = (p.rp as Vector3) - v / n * (n - 0.54 - 0.055 * (1.0 - exp(-(n - 0.54) / 0.055)))

static func pose(t: float) -> Dictionary:
	var d := body(t)
	var w: float = K.c1(GW, t)
	var a: float = K.c1(AIM, t)
	var c := R.combat()
	var cy: float = K.ch(CT, t)[0]
	var one := R.ss(0.20, 0.44, t) * (1.0 - R.ss(1.50, 1.90, t))      # rifle in the left hand alone, muzzle up, clear of the wall
	d["lgrip"] = 0.63
	d["polel"] = Vector3(-0.2, -0.8, -0.9).rotated(Z, cy).lerp((c.polel as Vector3).rotated(Z, a), w)
	d["poler"] = Vector3(-0.6, 0.7, -0.7).rotated(Z, cy).lerp((c.poler as Vector3).rotated(Z, a), w)
	K.gun(d, w, R.fwd(a, 0.0), 0.0, LP.lerp(Vector3(0.25, 0.02, 0.06), one), LD.lerp(Vector3(0.12, -0.26, 0.96), one), LU.lerp(Vector3(-0.96, 0.0, 0.15), one))
	reach(d)
	if t > 0.08 and t < 2.05:
		var it := held(minf(t, T_FREE), d)
		var h := G.hold(it, -(it.x as Vector3), K.c1([[0.28, 0.12], [T_TAKE, 0.62], [T_SLAP - 0.03, 0.62], [T_SLAP + 0.03, 0.08], [1.6, 0.35]], t))
		if t < T_TAKE:
			h.p = (h.p as Vector3) + Vector3(0.0, 0.22, 0.0).rotated(Z, cy) * sin(PI * R.ss(0.10, T_TAKE - 0.02, t))
		elif t >= T_SLAP and t < T_FREE:
			K.pin(d, "hand r", h.p)
		if t > T_FREE:
			var f: Dictionary = R.frames(d).chest
			var b := {"p": B.bp(f, Vector3(0.40, 0.30, 0.02)), "x": B.bd(f, Vector3(0.9, -0.3, 0.3)), "z": B.bd(f, Vector3(0.1, 1, 0.2)), "curl": 0.35}
			h = R.mix_item(h, b, R.ss(T_FREE, T_FREE + 0.30, t))
		var u := R.ss(0.10, 0.36, t) * (1.0 - R.ss(1.64, 2.00, t))
		d["rh"] = ["rifle", h, u] if u < 1.0 else h
		d.poler = (d.poler as Vector3).lerp(Vector3(-0.7, 0.85, -0.15).rotated(Z, cy), R.ss(0.10, 0.36, t) * (1.0 - R.ss(1.5, 1.9, t)))
		K.clamp_hand(d, "r")
	return R.full(d)

# ---------------------------------------------------------------- wall and door, scene space
const S1 := 0.36
static func leaf(t: float) -> Transform3D:   # hinges and lock gone: flung in flat like a drawbridge, the hinge side ahead, slams on the floor, jumps once
	var d := t - T_BOOM
	if d <= 0.0:
		return Transform3D.IDENTITY
	var a := 3.0 * d + 0.5 * 7.57 * d * d
	if d >= S1:
		var e := d - S1
		a = PI / 2 - (maxf(0.0, 0.55 * e - 3.6 * e * e) if e < 0.153 else maxf(0.0, 0.16 * (e - 0.153) - 2.6 * pow(e - 0.153, 2.0)))
	var u := clampf(d / S1, 0.0, 1.0)
	var foot := Vector3(0, DF - 0.045, 0)
	var X := Transform3D(Basis(Z, -0.10 * u), Vector3(0.0, -0.22 * (1.0 - pow(1.0 - u, 1.5)), 0.05 * sin(PI * u)))
	return X * Transform3D(Basis.IDENTITY, foot) * Transform3D(Basis(Vector3(1, 0, 0), a)) * Transform3D(Basis.IDENTITY, -foot)

const DOOR := [Color8(34, 37, 38), Color8(52, 56, 57), Color8(71, 76, 76), Color8(90, 95, 94), Color8(110, 115, 113), Color8(140, 145, 142)]
static func props(S: Array, T: Dictionary, t: float) -> void:
	var first := S.size()
	B.rng.seed = 57
	V.lit = 1.0
	# wall: full height where he works, cut down past the door so the room stays in view
	for r in 5:
		var z0 := r * 0.46
		var z1 := minf(2.30, z0 + 0.46)
		var x := -2.42 - (0.31 if r % 2 else 0.0)
		while x < -HW - 0.10:
			var a := maxf(x, -2.42)
			var b := minf(x + 0.62, -HW - 0.09)
			if b - a > 0.03:
				R.block(S, T, Vector3((a + b) * 0.5, -0.10, (z0 + z1) * 0.5), Vector3((b - a) * 0.5 - 0.0015, 0.10, (z1 - z0) * 0.5 - 0.0015), R.CONCRETE, 0.006)
			x += 0.62
	for q: Array in [[0.64, 1.10, 0.84], [1.10, 1.52, 0.62], [1.52, 1.80, 0.36]]:
		R.block(S, T, Vector3((float(q[0]) + float(q[1])) * 0.5, -0.10, float(q[2]) * 0.5), Vector3((float(q[1]) - float(q[0])) * 0.5 - 0.0015, 0.10, float(q[2]) * 0.5), R.CONCRETE, 0.006)
	# frame
	for s: float in [-1.0, 1.0]:
		R.block(S, T, Vector3(s * (HW + 0.045), -0.085, 1.13), Vector3(0.045, 0.125, 1.13), DOOR, 0.010)
	R.block(S, T, Vector3(0, -0.085, 2.225), Vector3(HW + 0.09, 0.125, 0.045), DOOR, 0.010)
	var F := B.fx(T, Vector3.ZERO, Vector3(1, 0, 0), Z)
	var e := M.part(S, 3)
	V.amber(e, F, Vector3(0.0, 0.041, 2.225), Vector3(0.075, 0, 0), Vector3(0, 0, 0.012), Vector3(0, 1, 0), 0.05)
	for z: float in [0.32, 1.20, 1.94]:      # hinge halves left on the frame
		B.rod(e, F, Vector3(-HW - 0.004, 0.012, z - 0.075), Vector3(-HW - 0.004, 0.012, z - 0.005 if t > T_BOOM else z + 0.075), 0.020, VK.IN, 10)
		if t > T_BOOM:
			V._disc(e, F, Vector3(-HW - 0.045, 0.0405, z), Vector3(0, 1, 0), 0.050, Color(0.06, 0.05, 0.05, 0.7), 3)
	# the leaf
	var n := S.size()
	var p := M.part(S, 3)
	B.bx(p, F, -HW + 0.008, HW - 0.008, DF - 0.045, DF, 0.012, HH - 0.012, DOOR, 0.008)
	for z: Array in [[0.16, 0.92], [1.36, 2.02]]:      # pressed panels
		VK.pl(p, F, [Vector3(-0.40, DF, z[0]), Vector3(0.40, DF, z[0]), Vector3(0.40, DF, z[1]), Vector3(-0.40, DF, z[1])], Vector3(0, 1, 0), 0.010, 0.014, DOOR, 0.2)
	for x: float in [-0.49, 0.49]:
		for i in 9:
			VK.bolt(p, F, Vector3(x, DF, 0.12 + 0.243 * i), Vector3(0, 1, 0), 0.012)
	B.bx(p, F, 0.36, 0.47, DF, DF + 0.022, 1.00, 1.28, VK.IN, 0.006)      # lock plate and lever
	B.rod(p, F, Vector3(0.42, DF + 0.02, 1.16), Vector3(0.42, DF + 0.070, 1.16), 0.013, VK.IN, 8)
	B.rod(p, F, Vector3(0.43, DF + 0.066, 1.16), Vector3(0.29, DF + 0.066, 1.155), 0.011, VK.IN, 8)
	if t > T_BOOM:      # bitten out and burnt on the hinge side
		var c := Vector3(-0.43, DF + 0.001, 1.20)
		for i in 6:
			V._disc(p, T, c + Vector3(0, 0.0004 * i, 0), Vector3(0, 1, 0), 0.24 * (1.0 - 0.13 * i), Color(0.07, 0.06, 0.06, 0.28 + 0.12 * i), 2)
		V._disc(p, T, c + Vector3(0, 0.003, 0), Vector3(0, 1, 0), 0.085, Color8(12, 11, 11), 5)
		V._disc(p, T, Vector3(-0.43, DF - 0.047, 1.20), Vector3(0, -1, 0), 0.10, Color8(14, 13, 13), 5)
	R._move(S, n, S.size(), leaf(t))
	if t > T_BOOM:      # hinge knuckles knocked into the room
		for i in 3:
			var d := t - T_BOOM
			var c0 := Vector3(-HW + 0.02, -0.02, [0.36, 1.24, 1.98][i])
			var v := Vector3([0.8, 0.2, 0.5][i], [0.9, -2.6, 0.7][i], [0.6, 1.4, 0.8][i])
			var land: float = (v.z + sqrt(v.z * v.z + 19.62 * (c0.z - 0.02))) / 9.81
			var x := minf(d, land)
			var e2 := maxf(0.0, d - land)
			var q := c0 + v * x - Vector3(0, 0, 4.905 * x * x) + Vector3(v.x, v.y, 0) * 0.14 * (1.0 - exp(-e2 * 6.0))
			q.z = maxf(0.02, q.z) + maxf(0.0, 0.8 * e2 - 4.905 * e2 * e2)
			var ax := Vector3(0, 0, 1).rotated(Vector3(1, 0.4, 0).normalized(), 13.0 * x + (PI / 2 - fposmod(13.0 * land, PI)) * R.ss(0.0, 0.16, e2))
			B.rod(M.part(S, 3), T, q - ax * 0.040, q + ax * 0.040, 0.019, VK.IN, 8)
	R._move(S, first, S.size(), SC())

# ---------------------------------------------------------------- effects
static func h01(i: float) -> float: return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

## A 12 cm charge: two frames of flash, fragments, a pressure ring over the ground, thin smoke. n = the way it is shaped to blow.
static func blast(S: Array, T: Dictionary, c: Vector3, n: Vector3, d: float, k := 1.0) -> void:
	if d < 0.0:
		return
	var pt := M.part(S, 8)
	if d < 0.055:
		var g := d / 0.055
		R.puff(pt, c, k * (0.34 + 0.20 * g), Color(1.0, 0.55, 0.22, 0.34 * (1.0 - 0.6 * g)))
		R.puff(pt, c, k * (0.23 + 0.10 * g), Color(1.0, 0.80, 0.50, 0.55 * (1.0 - 0.6 * g)))
		R.puff(pt, c, k * 0.13, Color(1.0, 0.97, 0.90, 0.95 * (1.0 - 0.5 * g)))
	if d < 0.20:
		for i in 16:
			var v := (Vector3(h01(i) - 0.5, h01(i + 40.0) - 0.5, h01(i + 80.0) - 0.35).normalized() + n * 0.45) * (9.0 + 9.0 * h01(i + 9.0))
			if d < 0.07 + 0.13 * h01(i + 3.0):
				var q := c + v * d
				if q.z > 0.01:
					M.dline(pt, T, c + v * maxf(0.0, d - 0.018), q, Color8(255, 214, 150) if d < 0.06 else Color8(226, 120, 60))
	if d < 0.65:     # dust lifted off the ground by the pressure
		var g := d / 0.65
		var r := k * 1.25 * (1.0 - exp(-d * 7.0))
		for i in 18:
			var a := TAU * i / 18.0 + 0.3 * h01(i)
			R.puff(pt, Vector3(c.x, c.y, 0.04 + 0.12 * g) + Vector3(cos(a), sin(a), 0) * r * (0.85 + 0.25 * h01(i + 5.0)), k * (0.07 + 0.17 * sqrt(g)), Color(0.64, 0.61, 0.53, 0.15 * (1.0 - g)))
	if d > 0.02 and d < 1.9:
		var g := d / 1.9
		for i in 13:
			var a := i * 2.399
			var o := Vector3(cos(a), sin(a), 0) * (0.35 + 0.65 * h01(i + 20.0)) * k * 0.42 * (1.0 - exp(-d * 6.0))
			var up := (0.10 + 0.34 * h01(i + 31.0)) * k * (1.0 - exp(-d * 5.0)) + 0.32 * d * (0.5 + h01(i + 2.0))
			var sh := lerpf(0.26, 0.52, clampf(d * 2.2, 0.0, 1.0))
			R.puff(pt, c + o + n * 0.25 * k * (1.0 - exp(-d * 6.0)) + Vector3(0.10 * d, 0.05 * d, up - 0.10), k * (0.09 + 0.22 * sqrt(g)), Color(sh, sh, sh * 0.98, 0.30 * pow(1.0 - g, 1.5) * minf(1.0, d * 22.0)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var p := pose(t)
	G.mount(S, T, p, FULL if t < T_OFF else EMPTY)
	var n0 := S.size()
	var s := seat()
	if t >= T_OFF and t < T_BOOM:
		var it := held(t, body(t)) if t < T_SLAP else s
		var left := T_BOOM - t
		var lit := 1.0 if left > 0.9 else (1.0 if fposmod(left * (5.0 if left > 0.4 else 11.0), 1.0) < 0.55 else 0.15)
		G.charge(S, T, it, "breach", {"armed": R.ss(T_FREE - 0.06, T_FREE + 0.14, t), "stuck": R.ss(T_SLAP - 0.02, T_SLAP + 0.05, t), "t": t, "lit": lit})
		R.sparks(S, T, (s.p as Vector3), t - T_SLAP, 6, 1.3, Vector3(0, 1, 0.4), 0.20, 2)
	var c: Vector3 = (s.p as Vector3) + Vector3(-0.03, 0.03, 0)
	var d := t - T_BOOM
	blast(S, T, c, Vector3(0.1, 0.9, 0.15), d, 1.1)
	R.sparks(S, T, c + Vector3(0, -0.15, 0), d, 18, 3.2, Vector3(0.4, -1.0, 0.3), 0.45, 5)
	R.sparks(S, T, Vector3(-HW, 0.0, 0.32), d, 7, 2.6, Vector3(0.3, 0.8, 0.5), 0.35, 11)
	R.sparks(S, T, Vector3(-HW, 0.0, 1.94), d, 7, 2.6, Vector3(0.2, 0.8, 0.2), 0.35, 14)
	for z: float in [0.25, 0.85, 1.45, 2.0]:      # dust driven out round the frame
		K.dust(S, Vector3(-HW - 0.06, 0.06, z), d - 0.01, 0.17, Vector3(-0.16, 0.34, 0), 0.85, 0.13)
		K.dust(S, Vector3(HW + 0.05, 0.06, z), d - 0.03, 0.14, Vector3(0.12, 0.24, 0), 0.75, 0.10)
	for x: float in [-0.35, 0.0, 0.35]:
		K.dust(S, Vector3(x, -0.02, 2.10), d - 0.05, 0.12, Vector3(0, 0.05, -0.50), 0.9, 0.11)
	for i in 6:      # grit shaken out of the wall joints
		K.dust(S, Vector3(-0.85 - 0.25 * i, 0.03, 2.05 - 0.10 * (i % 3)), d - 0.02 - 0.012 * i, 0.07, Vector3(0, 0.04, -0.45), 0.8, 0.12)
	for i in 5:      # the slam squeezes the air out from under it on every side
		var y := -0.42 - 0.44 * i
		K.dust(S, Vector3(-HW - 0.02, y, 0.03), d - S1, 0.16, Vector3(-0.34, 0, 0.02), 0.9, 0.15)
		K.dust(S, Vector3(HW + 0.10, y, 0.03), d - S1, 0.16, Vector3(0.34, 0, 0.02), 0.9, 0.15)
	for x: float in [-0.4, 0.0, 0.4]:
		K.dust(S, Vector3(x + 0.12, -2.42, 0.03), d - S1, 0.17, Vector3(0, -0.36, 0.02), 0.9, 0.15)
	R.sparks(S, T, Vector3(-0.2, -2.35, 0.05), d - S1, 9, 2.0, Vector3(0, -0.6, 0.6), 0.3, 21)
	if d > 0.0:
		R.smoke(S, leaf(t) * Vector3(-0.43, DF + 0.03, 1.22), t, 0.045, 6.0, Color(0.36, 0.36, 0.37, 0.16), 0.5, T_BOOM + 0.25)
		R.smoke(S, Vector3(-HW - 0.03, 0.03, 1.26), t, 0.035, 6.0, Color(0.36, 0.36, 0.37, 0.14), 0.45, T_BOOM + 0.10)
	for q: Array in [[0.46, -1.08, 0.76], [0.78, -0.66, 0.36], [2.14, -2.0, 0.46], [3.33, -1.10, 0.47], [3.60, -0.72, 0.72], [3.84, -0.32, 0.46], [4.10, -0.14, 0.05], [4.88, 1.17, -1.38]]:
		K.dust(S, Vector3(q[1], q[2], 0), t - float(q[0]), 0.09, Vector3.ZERO, 0.42, 0.09)
	R._move(S, n0, S.size(), SC())
