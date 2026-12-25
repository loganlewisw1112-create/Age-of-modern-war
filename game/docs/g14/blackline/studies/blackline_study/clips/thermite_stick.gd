extends RefCounted
## Runs in at a rival field gun, takes the thermite charge off the back in stride, arms it, slaps it on the breech: claws bite. Pushes off, three strides away, down with
## its back to the glare. The charge burns through, metal runs, the elevation gear lets go and the barrel drops dead. Blackline turns and aims.
## Starts running (left foot contact, rifle at port, like wall_run); ends EXACTLY in R.combat(). Body space = the end stance; the gun stands 2.6 m ahead of it.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const G = preload("../gear.gd")
const K = preload("../terrain_kit.gd")
const V = preload("../victims.gd")
const VK = preload("../veh_kit.gd")
const M = G.M
const LEN := 5.9
const Z := Vector3(0, 0, 1)
const T_TAKE := 0.30
const T_OFF := 0.34
const T_SLAP := 1.02
const T_FREE := 1.12
const T_FIRE := 1.98
const T_DROP := 3.18      # the gear is through
const T_OUT := 4.05
const FULL := ["emp", "frag", "thermite"]
const EMPTY := ["emp", "frag", ""]

static func RT() -> Transform3D: return Transform3D(Basis(Z, -0.24), Vector3(-1.35, 0.42, 0))
static func info() -> Dictionary: return {"title": "Thermite on the breech", "len": LEN, "loop": false, "cw": 78, "ch": 44, "px": 0.50, "py": 0.70}

const PEL := [[0.0, -1.55, -0.30, 0.955], [0.09, -1.16, -0.28, 0.925], [0.19, -0.75, -0.25, 0.965], [0.28, -0.35, -0.21, 0.950], [0.37, 0.04, -0.17, 0.922], [0.47, 0.46, -0.12, 0.962], [0.56, 0.83, -0.08, 0.945], [0.66, 1.20, -0.05, 0.915], [0.76, 1.50, -0.02, 0.930], [0.84, 1.70, 0.0, 0.920], [0.94, 1.90, 0.010, 0.900], [1.02, 2.00, 0.015, 0.892], [1.10, 2.00, 0.02, 0.885], [1.20, 1.90, 0.04, 0.880], [1.34, 1.64, 0.12, 0.895], [1.46, 1.32, 0.20, 0.905], [1.58, 0.98, 0.25, 0.935], [1.72, 0.60, 0.27, 0.905], [1.86, 0.28, 0.27, 0.880], [1.98, 0.10, 0.26, 0.820], [2.12, 0.02, 0.25, 0.700], [2.28, 0.0, 0.24, 0.625], [2.42, 0.0, 0.24, 0.640], [3.90, 0.0, 0.24, 0.636], [4.10, 0.0, 0.20, 0.700], [4.30, -0.01, 0.13, 0.800], [4.50, -0.04, 0.04, 0.900], [4.70, -0.055, 0.0, 0.940], [4.90, -0.055, 0.0, 0.945]]
const PT := [[0.0, 0.12, -0.24, 0], [0.28, -0.12, -0.22, 0], [0.56, 0.12, -0.20, 0], [0.80, 0.08, -0.05, 0], [1.02, -0.10, -0.17, 0], [1.14, 0.12, -0.10, 0], [1.30, 1.00, -0.10, 0], [1.46, 2.10, -0.16, 0], [1.60, 2.75, -0.20, 0], [1.85, 2.85, -0.12, 0], [2.05, 2.75, -0.06, 0], [2.30, 2.60, -0.20, 0], [3.92, 2.60, -0.20, 0], [4.10, 2.10, -0.20, 0], [4.30, 1.20, -0.20, 0], [4.50, 0.50, -0.17, 0], [4.74, 0.24, -0.16, 0]]
const CT := [[0.0, -0.10, -0.36, 0], [0.24, 0.24, -0.34, 0], [0.50, 0.34, -0.32, 0], [0.70, 0.30, -0.26, 0], [0.86, 0.44, -0.20, 0], [1.02, -0.30, -0.36, 0], [1.12, -0.24, -0.30, 0], [1.28, 0.90, -0.22, 0], [1.46, 2.20, -0.34, 0], [1.62, 2.90, -0.42, 0], [1.90, 2.95, -0.34, 0], [2.10, 2.80, -0.42, 0], [2.30, 2.65, -0.74, 0], [2.42, 2.65, -0.70, 0], [3.90, 2.65, -0.70, 0], [4.05, 2.20, -0.60, 0], [4.24, 1.30, -0.50, 0], [4.44, 0.55, -0.48, 0], [4.66, 0.36, -0.46, 0]]
const HT := [[0.0, 0.0, -0.08, 0], [0.60, 0.04, -0.10, 0], [1.06, 0.10, -0.18, 0], [1.22, 1.10, -0.10, 0], [1.40, 2.30, -0.10, 0], [1.60, 2.85, -0.08, 0], [1.95, 2.85, -0.06, 0], [2.20, 2.80, -0.52, 0], [3.84, 2.80, -0.50, 0], [3.98, 1.80, -0.28, 0], [4.16, 0.70, -0.20, 0], [4.32, 0.08, -0.20, 0], [4.58, 0.02, -0.20, K.HROLL]]
const HO := [[0.0, 0.02, 0.0, 0.0], [4.24, 0.02, 0.0, 0.0], [4.58, 0.045, 0.060, -0.062]]
const LP := Vector3(0.235, 0.150, 0.100)
const LD := Vector3(0.32, -0.76, 0.56)
const LU := Vector3(-0.35, 0.30, 0.80)

static func body(t: float) -> Dictionary:
	var br := sin(t * 2.9) * (R.ss(2.4, 2.8, t) * (1.0 - R.ss(3.7, 3.9, t)) + R.ss(4.9, 5.2, t) * (1.0 - R.ss(LEN - 0.4, LEN, t)))
	var jolt := exp(-maxf(0.0, t - T_DROP - 0.24) * 9.0) * R.ss(T_DROP + 0.22, T_DROP + 0.27, t)      # the barrel hits its stop behind him
	var d := {"pel": K.c3(PEL, t) + Vector3(0, 0, 0.003 * br - 0.014 * jolt), "pB": K.trk(PT, t), "cB": K.trk(CT, t) * Basis(Vector3(0, 1, 0), 0.05 * jolt - 0.004 * br), "hB": K.trk(HT, t) * Basis(Vector3(0, 1, 0), 0.08 * jolt), "hoff": K.c3(HO, t)}
	var brake: Dictionary = {"d": 0.82, "u": 1.41, "s": Vector3(2.02, 0.15, 0), "y": 0.10, "p": [[0.82, 0.22], [0.89, 0.0], [1.12, 0.0], [1.24, -0.30], [1.41, -0.85]], "yk": [[1.12, 0.10], [1.40, 1.7]], "h": 0.17, "tk": 0.5}
	K.feet(d, "r", [K.strike(-0.28, 0.18, -2.40, -0.24), K.strike(0.28, 0.18, 0.02, -0.11), brake,
		{"d": 1.72, "u": 1.94, "s": Vector3(0.52, 0.19, 0), "y": 2.90, "p": [[1.72, 0.12], [1.77, 0.0], [1.84, 0.0], [1.94, -0.55]], "h": 0.07},
		{"d": 2.16, "u": 3.98, "s": Vector3(0.23, 0.03, 0), "y": 2.45, "p": [[2.16, -0.50], [2.24, -0.42], [3.90, -0.42], [3.98, -0.60]], "h": Vector3(0, -0.10, 0.08)},
		{"d": 4.24, "u": 99.0, "s": Vector3(-0.31, 0.15, 0), "y": 0.55, "p": [[4.24, -0.25], [4.38, -0.02], [4.60, -0.02], [4.66, 0.0]], "yk": [[4.26, 1.15], [4.58, 0.55]]}], t)
	K.feet(d, "l", [K.strike(0.0, 0.18, -1.19, -0.385), K.strike(0.56, 0.18, 1.20, -0.165, 0.0, 0.16),
		{"d": 0.98, "u": 1.24, "s": Vector3(2.24, -0.17, 0), "y": -0.02, "p": [[0.98, 0.10], [1.03, 0.0], [1.12, 0.0], [1.24, -0.55]], "h": 0.12},
		{"d": 1.48, "u": 1.70, "s": Vector3(1.38, 0.37, 0), "y": 2.60, "p": [[1.48, 0.12], [1.53, 0.0], [1.58, 0.0], [1.70, -0.75]], "h": 0.20, "tk": 0.5},
		{"d": 1.97, "u": 4.27, "s": Vector3(-0.20, 0.47, 0), "y": 2.72, "p": [[1.97, 0.12], [2.07, 0.0], [4.12, 0.0], [4.27, -0.50]], "yk": [[4.13, 2.72], [4.27, 2.2]], "h": Vector3(0.12, 0.10, 0.09)},
		{"d": 4.54, "u": 99.0, "s": Vector3(0.27, -0.12, 0), "y": -0.04, "p": [[4.54, 0.14], [4.62, 0.0]]}], t)
	var ka: float = K.c1([[1.10, 0.10], [1.30, 1.0], [1.46, 2.1], [1.60, 2.75], [1.90, 2.85]], t)
	if t > 1.10 and t < 1.94:      # the knee turns with the hips, not with the foot it leaves behind
		d["kr"] = (R.fwd(0.10 if t < 1.5 else 2.90, 0.0) * 0.65 + (d.pB as Basis).x * 0.35).lerp(Vector3(cos(ka), sin(ka), 0), R.ss(1.10, 1.25, t) * (1.0 - R.ss(1.80, 1.94, t)))
	for i in 3:
		K.fit(d, [])
	d["root"] = RT()
	return d

# ---------------------------------------------------------------- the charge
static func b_hand(d: Vector3, lid_: Vector3) -> Basis:   # fingers along d, lid toward lid_
	var z := (lid_ - d.normalized() * lid_.dot(d.normalized())).normalized()
	var x := -d.normalized()
	return Basis(x, z.cross(x), z)

static func seat(t: float) -> Dictionary:   # where it sits on the breech, body space
	var it := G.on(Vector3(-0.52, 0.145, -0.03), Vector3(0, 1, 0), Vector3(-0.94, 0, -0.34))
	return G.to_item(tube(t) * G.X(it))

static func held(t: float, d: Dictionary) -> Dictionary:
	var a := G.dock(d, 2, 0.085 * R.ss(T_OFF, T_OFF + 0.10, t))
	var ks := [
		[0.40, Vector3(-0.32, 0.30, 1.08), b_hand(Vector3(0.0, 0.10, -1), Vector3(-1, 0.6, 0.1))],
		[0.52, Vector3(-0.02, 0.50, 1.02), b_hand(Vector3(0.35, 0.0, -0.9), Vector3(0.0, 1, 0.2))],
		[0.68, Vector3(0.30, 0.40, 1.17), b_hand(Vector3(0.9, -0.1, 0.1), Vector3(0.05, 1, 0.35))],
		[0.84, Vector3(0.08, 0.50, 1.16), b_hand(Vector3(0.95, 0.1, 0.25), Vector3(-0.1, 1, 0.1))],
		[0.96, Vector3(0.45, 0.30, 1.08), b_hand(Vector3(0.95, 0.0, 0.30), Vector3(0.05, 1, 0.0))]]
	var q := K.frm(ks, t)
	var g: Vector3 = d.pel
	var it := {"p": (q[0] as Vector3) + Vector3(g.x, g.y, 0), "x": (q[1] as Basis).x, "z": (q[1] as Basis).z}
	it = R.mix_item(a, it, R.ss(T_OFF + 0.05, T_OFF + 0.16, t))
	if t > 0.78:
		it = R.mix_item(it, seat(t), pow(R.ss(0.78, T_SLAP + 0.03, t), 1.2) if t < T_SLAP else 1.0)
	if t < T_SLAP:
		var h := G.hold(it, -(it.x as Vector3))
		var v: Vector3 = (h.p as Vector3) - (R.frames(d).shoulder_r as Vector3)
		it.p = (it.p as Vector3) + v.limit_length(0.594) - v
	return it

static func reach(p: Dictionary) -> void:
	var v: Vector3 = (R.grip(p, "rifle", "l").p as Vector3) - (R.frames(p).shoulder_l as Vector3)
	var n := v.length()
	if n > 0.54:
		p.rp = (p.rp as Vector3) - v / n * (n - 0.54 - 0.055 * (1.0 - exp(-(n - 0.54) / 0.055)))

static func pose(t: float) -> Dictionary:
	var d := body(t)
	var w := R.ss(4.22, 4.60, t)
	var c := R.combat()
	var one := R.ss(0.06, 0.24, t) * (1.0 - R.ss(1.30, 1.66, t))      # rifle in the left hand alone
	var cy: float = K.ch(CT, t)[0]
	d["lgrip"] = lerpf(0.60, 0.63, w)
	d["polel"] = Vector3(-0.2, -0.8, -0.9).rotated(Z, cy).lerp(c.polel, w)
	d["poler"] = Vector3(-0.6, 0.7, -0.7).rotated(Z, cy).lerp(c.poler, w)
	var squat := R.ss(2.0, 2.3, t) * (1.0 - R.ss(3.9, 4.2, t))
	var dip: float = K.c1([[4.40, 0.0], [4.58, -0.03], [4.76, 0.0]], t)
	K.gun(d, w, R.fwd(0.0, dip), 0.0, LP + Vector3(0.02, -0.01, 0.05) * one + Vector3(0.0, 0.05, 0.10) * squat, LD.lerp(Vector3(0.30, -0.80, 0.50), one), LU)
	reach(d)
	if t < 1.80:
		var it := held(minf(t, T_FREE), d)
		var h := G.hold(it, -(it.x as Vector3), K.c1([[0.18, 0.12], [T_TAKE, 0.62], [T_SLAP - 0.03, 0.62], [T_SLAP + 0.03, 0.08], [1.4, 0.35]], t))
		if t < T_TAKE:
			h.p = (h.p as Vector3) + Vector3(0.0, 0.23, 0.0) * sin(PI * R.ss(0.02, T_TAKE - 0.02, t))
		elif t >= T_SLAP and t < T_FREE:
			K.pin(d, "hand r", h.p)
		h.p = (h.p as Vector3) + Vector3(0.0, 0.10, 0.02) * R.ss(T_FREE, T_FREE + 0.14, t)
		if t > T_FREE:      # the hand leaves the breech with the body, not with the charge
			var f: Dictionary = R.frames(d).chest
			var b := {"p": B.bp(f, Vector3(0.42, 0.33, 0.05)), "x": B.bd(f, Vector3(0.9, -0.2, 0.3)), "z": B.bd(f, Vector3(0.1, 1, 0.2)), "curl": 0.35}
			h = R.mix_item(h, b, R.ss(T_FREE, T_FREE + 0.27, t))
		var u := R.ss(0.0, 0.22, t) * (1.0 - R.ss(1.36, 1.70, t))
		d["rh"] = ["rifle", h, u] if u < 1.0 else h
		d.poler = (d.poler as Vector3).lerp(Vector3(-0.7, 0.85, -0.15).rotated(Z, cy), R.ss(0.0, 0.25, t) * (1.0 - R.ss(1.1, 1.4, t)))
		K.clamp_hand(d, "r")
	return R.full(d)

# ---------------------------------------------------------------- the rival's field gun, body space. Trunnion at TR.
const TR := Vector3(3.16, 0.0, 1.10)
static func lay(t: float) -> float:   # elevation: hunts up slowly, then the gear lets go
	var a := 0.31 + 0.05 * R.ss(0.0, 2.6, t)
	var d := t - T_DROP
	if d <= 0.0:
		return a - 0.010 * R.ss(2.75, T_DROP, t)
	var f := 0.24      # falls onto its stop, bounces, settles
	if d < f:
		return a - 0.010 - (a + 0.14) * pow(d / f, 2.0)
	var e := d - f
	return -0.15 + 0.085 * exp(-e * 5.5) * absf(sin(e * 12.0))

static func tube(t: float) -> Transform3D:   # cradle, breech and barrel: x along the bore, origin on the trunnion
	return Transform3D(Basis(Vector3(0, 1, 0), -lay(t)), TR)

static func field_gun(S: Array, T: Dictionary, t: float) -> void:
	B.rng.seed = 23
	V.lit = 1.0 if t < 2.85 else (0.8 if fposmod(t * 8.0, 1.0) < 0.35 and t < T_DROP + 0.3 else 0.0)
	var n0 := S.size()
	var F := B.fx(T, Vector3.ZERO, Vector3(1, 0, 0), Z)
	var TA: Array = V.TA
	var TB: Array = V.TB
	var pt := M.part(S, 2)
	for s: float in [-1.0, 1.0]:      # split trails with spades
		var a := Vector3(3.10, s * 0.20, 0.52)
		var b := Vector3(1.80, s * 0.82, 0.13)
		var u := (b - a).normalized()
		var k := u.cross(Z).normalized() * 0.055
		var up := k.cross(u).normalized() * 0.065
		if up.z < 0.0:
			up = -up
		M.prism(pt, F, [a - k - up, a + k - up, a + k + up, a - k + up], b - a, TB)
		VK.fc(pt, F, [b + k * 3.4 + Vector3(0.02, 0, 0.12), b - k * 3.4 + Vector3(0.02, 0, 0.12), b - k * 3.4 + Vector3(-0.05, 0, -0.14), b + k * 3.4 + Vector3(-0.05, 0, -0.14)], b + Vector3(1, 0, 0), V.GU)
		B.rod(pt, F, b + u * -0.25 + up, b + u * -0.10 + up * 2.0, 0.014, V.GU, 6)
		VK.pl(pt, F, [a.lerp(b, 0.25) + k * signf(k.y) * s + Vector3(0, s * 0.004, -0.045), a.lerp(b, 0.62) + k * signf(k.y) * s + Vector3(0, s * 0.004, -0.045), a.lerp(b, 0.62) + k * signf(k.y) * s + Vector3(0, s * 0.004, 0.045), a.lerp(b, 0.25) + k * signf(k.y) * s + Vector3(0, s * 0.004, 0.045)], Vector3(0.43, s, 0), 0.008, 0.006, TA, 0.2)
		# wheel
		var w := M.part(S, 2)
		var c := Vector3(3.28, s * 0.62, 0.42)
		M.cyl(w, F, c, Vector3(0, s, 0), 0.42, 0.085, 26, V.GU, {"edge": false})
		M.cyl(w, F, c + Vector3(0, s * 0.075, 0), Vector3(0, s, 0), 0.27, 0.018, 20, TB, {"edge": false})
		M.cyl(w, F, c + Vector3(0, s * 0.10, 0), Vector3(0, s, 0), 0.090, 0.022, 12, TA, {"edge": false})
		for i in 6:
			VK.bolt(w, F, c + Vector3(cos(TAU * i / 6.0) * 0.18, s * 0.094, sin(TAU * i / 6.0) * 0.18), Vector3(0, s, 0), 0.020)
		# trunnion cheek and shield
		var h := M.part(S, 3)
		M.prism(h, F, [Vector3(2.96, s * 0.185, 0.50), Vector3(3.36, s * 0.185, 0.50), Vector3(3.30, s * 0.185, 1.18), Vector3(3.06, s * 0.185, 1.18)], Vector3(0, s * 0.045, 0), TB)
		VK.bolt(h, F, Vector3(TR.x, s * 0.232, TR.z), Vector3(0, s, 0), 0.050)
		VK.shell(h, F, [Vector3(3.40, s * 0.17, 0.62), Vector3(3.40, s * 0.52, 0.86), Vector3(3.40, s * 0.74, 0.90), Vector3(3.26, s * 0.74, 1.36), Vector3(3.22, s * 0.58, 1.48), Vector3(3.22, s * 0.17, 1.48)], Vector3(0.030, 0, 0.010), TA, TA)
	B.bx(pt, F, 3.02, 3.40, -0.52, 0.52, 0.38, 0.54, TB, 0.02)
	# elevation gear: a toothed arc and its box on the near cheek
	B.bx(pt, F, 2.90, 3.10, 0.20, 0.33, 0.60, 0.82, TA, 0.02)
	B.rod(pt, F, Vector3(3.0, 0.33, 0.71), Vector3(3.0, 0.39, 0.71), 0.022, V.GU, 10)
	M.cyl(pt, F, Vector3(3.0, 0.40, 0.71), Vector3(0, 1, 0), 0.085, 0.010, 16, V.GU, {"edge": false})
	V.amber(pt, F, Vector3(2.898, 0.265, 0.74), Vector3(0, 0.035, 0), Vector3(0, 0, 0.012), Vector3(-1, 0, 0))
	# everything that swings on the trunnion
	var n1 := S.size()
	var q := M.part(S, 4)
	B.bx(q, F, -0.40, 0.62, -0.115, 0.115, -0.165, -0.050, TB, 0.02)            # cradle
	B.bx(q, F, -0.72, -0.34, -0.145, 0.145, -0.170, 0.150, TA, 0.03)            # breech block
	VK.seam(q, F, [Vector3(-0.60, 0.145, 0.13), Vector3(-0.60, 0.145, -0.15)], Vector3(0, 1, 0))
	VK.seam(q, F, [Vector3(-0.40, 0.145, 0.13), Vector3(-0.40, 0.145, -0.15)], Vector3(0, 1, 0))
	B.bx(q, F, -0.80, -0.70, -0.085, 0.085, -0.100, 0.085, V.GU, 0.02)
	B.rod(q, F, Vector3(-0.62, -0.15, 0.10), Vector3(-0.72, -0.26, 0.20), 0.013, V.GU, 6)
	B.rod(q, F, Vector3(-0.36, 0.0, 0.0), Vector3(0.50, 0, 0.0), 0.088, TB, 16)
	B.rod(q, F, Vector3(-0.34, 0.0, 0.135), Vector3(0.60, 0, 0.135), 0.046, V.GU, 12)       # recoil cylinder
	B.rod(q, F, Vector3(0.48, 0.0, 0.0), Vector3(1.52, 0, 0.0), 0.060, V.GU, 14)
	B.rod(q, F, Vector3(1.50, 0.0, 0.0), Vector3(1.72, 0, 0.0), 0.088, TB, 12)
	B.disc(q, F, Vector3(1.722, 0, 0), Vector3(1, 0, 0), 0.046, B.SEAM, 12)
	for s: float in [-1.0, 1.0]:
		for x: float in [1.56, 1.64]:
			VK.mark(q, F, [Vector3(x - 0.018, s * 0.086, -0.045), Vector3(x + 0.018, s * 0.086, -0.045), Vector3(x + 0.018, s * 0.086, 0.045), Vector3(x - 0.018, s * 0.086, 0.045)], Vector3(0, s, 0), B.SEAM)
	B.bx(q, F, -0.16, 0.08, -0.30, -0.17, 0.05, 0.27, TB, 0.02)               # sight
	V.amber(q, F, Vector3(-0.161, -0.235, 0.18), Vector3(0, 0.040, 0), Vector3(0, 0, 0.022), Vector3(-1, 0, 0), 0.05)
	scar(S, T, t)
	R._move(S, n1, S.size(), tube(t))
	R._move(S, n0, S.size(), RT())

## What the fire does to the breech, in its own frame: a glow that spreads, a hole, runs of metal that cool from white to black.
static func scar(S: Array, T: Dictionary, t: float) -> void:
	var a := R.ss(T_FIRE + 0.05, T_FIRE + 1.2, t)
	if a <= 0.0:
		return
	var cool := R.ss(T_OUT - 0.2, T_OUT + 1.7, t)
	var pt := M.part(S, 5)
	var c := Vector3(-0.52, 0.146, -0.03)
	var n := Vector3(0, 1, 0)
	for i in 8:      # heat spreading through the block
		B.disc(pt, T, c + n * (0.0006 + 0.0002 * i), n, (0.075 + 0.075 * a) * (1.0 - 0.085 * i), Color(1.0, 0.36 + 0.035 * i, 0.06 + 0.02 * i, (0.05 + 0.022 * i) * a * (1.0 - cool)), 24)
	V._disc(pt, T, c + n * 0.0030, n, 0.085 * a, Color(0.10, 0.08, 0.07, 0.75), 4)
	V._disc(pt, T, c + n * 0.0034 + Vector3(0, 0, -0.01), n, 0.055 * a, Color8(255, 190, 90).lerp(Color8(34, 20, 16), clampf(cool * 1.5, 0.0, 1.0)), 6)
	var dn := (tube(t).basis.inverse() * Vector3(0, 0, -1)) * Vector3(1, 0, 1)
	dn = dn.normalized()
	var sd := Vector3(-dn.z, 0, dn.x)
	for i in 5:      # runs of melt
		var g := R.ss(T_FIRE + 0.25 + 0.16 * i, T_FIRE + 1.5 + 0.10 * i, t)
		if g <= 0.0:
			continue
		var s := c + sd * (i - 2.0) * 0.020 + dn * 0.045 + n * 0.0040
		var l := g * (0.070 + 0.055 * h01(i + 2.0))
		var hot := Color8(255, 226, 150).lerp(Color8(255, 116, 30), clampf(cool * 2.2, 0.0, 1.0)).lerp(Color8(46, 30, 25), clampf(cool * 1.7 - 0.6, 0.0, 1.0))
		var w := sd * 0.0085
		M.dpoly(pt, T, [s - w, s + w, s + w * 0.7 + dn * l, s + dn * (l + 0.012), s - w * 0.7 + dn * l], hot)

# ---------------------------------------------------------------- effects
static func h01(i: float) -> float: return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

static func shadow(S: Array, p: Vector3, n: Vector3, r: float, a := 0.30) -> void:   # contact shadow on any surface
	var pt := M.part(S, 0)
	for i in 12:
		B.disc(pt, R._T(), p + n * (0.0015 + 0.0001 * i), n, r * (1.0 - 0.07 * i), Color(0.03, 0.04, 0.03, a / 8.0), 22)

static func burning(t: float) -> float:
	return R.ss(T_FIRE, T_FIRE + 0.14, t) * (1.0 - R.ss(T_OUT - 0.45, T_OUT, t))

static func drops(S: Array, T: Dictionary, t: float) -> void:   # gobs of iron that fall off the breech, burst on the ground and cool there
	var pt := M.part(S, 8)
	for i in 16:
		var t0 := T_FIRE + 0.45 + i * 0.098
		var d := t - t0
		if d < 0.0 or d > 2.2:
			continue
		var c := (seat(t0).p as Vector3) + Vector3(0.05 * (h01(i) - 0.5), 0.005, -0.15)
		var v := Vector3(0.35 * (h01(i + 7.0) - 0.5), 0.10 + 0.30 * h01(i + 3.0), -0.1)
		var land := (v.z + sqrt(v.z * v.z + 19.62 * (c.z - 0.01))) / 9.81
		var r := 0.007 + 0.006 * h01(i + 11.0)
		if d < land:
			var q := c + v * d - Vector3(0, 0, 4.905 * d * d)
			M.cyl(pt, T, q, v - Vector3(0, 0, 9.81 * d), r, r + 0.010 + 0.012 * d, 6, R.flat(Color8(255, 214, 130)), {"edge": false})
		else:
			var q := c + v * land
			q.z = 0.004
			var e := d - land
			var k := clampf(e / 1.5, 0.0, 1.0)
			B.disc(pt, T, q, Z, r * 2.3, Color8(255, 190, 90).lerp(Color8(190, 60, 20), clampf(k * 2.0, 0.0, 1.0)).lerp(Color8(30, 26, 24), clampf(k * 2.0 - 1.0, 0.0, 1.0)), 8)
			if e < 0.22:      # splash
				for j in 5:
					var a := TAU * h01(i * 5.0 + j)
					var u := Vector3(cos(a) * 0.9, sin(a) * 0.9, 1.1 + h01(j + i * 3.0)) * 0.8
					var p1 := q + u * e - Vector3(0, 0, 4.905 * e * e)
					if p1.z > 0.0:
						M.dline(pt, T, q + u * maxf(0.0, e - 0.02) - Vector3(0, 0, 4.905 * pow(maxf(0.0, e - 0.02), 2.0)), p1, Color8(255, 200, 100) if e < 0.1 else Color8(255, 120, 40))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := pose(t)
	G.mount(S, T, d, FULL if t < T_OFF else EMPTY)
	var n0 := S.size()
	if t >= T_OFF:
		var it := held(t, body(t)) if t < T_SLAP else seat(t)
		var b := burning(t)
		var down: Vector3 = Vector3(0, 0, -1)
		G.charge(S, T, it, "thermite", {"armed": R.ss(0.56, 0.72, t), "stuck": R.ss(T_SLAP - 0.02, T_SLAP + 0.05, t), "burn": b, "t": t, "drip": down, "lit": 1.0 if t < T_FIRE - 0.42 else (1.0 if t > T_OUT else (0.2 + 0.8 * float(fposmod((t - T_FIRE) * 9.0, 1.0) < 0.5) if t < T_FIRE else 1.0)) * (1.0 - R.ss(T_OUT - 0.2, T_OUT, t))})
		var c: Vector3 = it.p
		R.sparks(S, T, c + Vector3(0, -0.01, 0), t - T_SLAP, 6, 1.3, Vector3(0, 1, 0.4), 0.20, 2)
		if b > 0.02:
			var pt := M.part(S, 8)
			var fl := b * (0.88 + 0.12 * sin(t * 53.0) * sin(t * 31.0))
			for i in 8:      # glare in the air round it, and its light on the ground
				R.puff(pt, c + Vector3(0, 0.05, 0), (0.34 - 0.037 * i) * fl, Color(1.0, 0.66 + 0.035 * i, 0.30 + 0.07 * i, 0.055))
			for i in 7:
				B.disc(pt, R._T(), Vector3(c.x - 0.05, 0.45, 0.003 + 0.0002 * i), Z, (0.85 - 0.10 * i) * fl, Color(1.0, 0.62, 0.24, 0.035), 26)
			for i in 26:      # long sparks that arc out and bounce
				var per := 0.62
				var age := t - T_FIRE - h01(i * 1.7) * per
				if age < 0.0:
					continue
				var u := fposmod(age, per)
				var s := floorf(age / per) * 17.0 + i
				if t - u > T_OUT - 0.25:
					continue
				var v := Vector3((h01(s) - 0.5) * 2.6, 0.5 + 1.5 * h01(s + 2.0), 0.2 + 2.0 * h01(s + 5.0))
				var pp := func(x: float) -> Vector3:
					var o: Vector3 = c + v * x - Vector3(0, 0, 4.905 * x * x)
					if o.z > 0.01:
						return o
					var l := (v.z + sqrt(v.z * v.z + 19.62 * c.z)) / 9.81
					var y := x - l
					return Vector3(c.x + v.x * l + v.x * 0.5 * y, c.y + v.y * l + v.y * 0.5 * y, maxf(0.006, 1.15 * y - 4.905 * y * y))
				M.dline(pt, T, pp.call(maxf(0.0, u - 0.022)), pp.call(u), Color8(255, 240, 200) if u < 0.16 else (Color8(255, 186, 84) if u < 0.36 else Color8(240, 110, 36)))
			R.smoke(S, c + Vector3(0, 0.02, 0.08), t, 0.055, 9.0, Color(0.78, 0.76, 0.72, 0.15), 1.05, T_FIRE + 0.05)
		elif t > T_OUT - 0.1:
			R.smoke(S, c + Vector3(0, 0.02, 0.05), t, 0.040, 6.0, Color(0.50, 0.50, 0.50, 0.16), 0.55, T_OUT - 0.1)
		drops(S, T, t)
	# the barrel hits its stop
	R.sparks(S, T, Vector3(3.30, 0.10, 0.95), t - T_DROP - 0.24, 10, 2.2, Vector3(0.3, 0.6, 0.6), 0.35, 8)
	for s: float in [-1.0, 1.0]:
		K.dust(S, Vector3(3.30, s * 0.72, 0.02), t - T_DROP - 0.25, 0.16, Vector3(0, 0.10 * s, 0), 0.7, 0.11)
	for q: Array in [[0.15, -1.10, -0.38], [0.43, 0.10, -0.11], [0.71, 1.28, -0.16], [0.86, 2.10, 0.15], [1.24, 2.20, -0.16], [1.68, 1.30, 0.36], [2.0, -0.24, 0.47]]:
		K.dust(S, Vector3(q[1], q[2], 0), t - float(q[0]), 0.12, Vector3(-0.10, 0, 0) if float(q[0]) < 0.8 else Vector3(0.10, 0, 0), 0.42, 0.10)
	R._move(S, n0, S.size(), RT())

static func props(S: Array, T: Dictionary, t: float) -> void:
	field_gun(S, T, t)
