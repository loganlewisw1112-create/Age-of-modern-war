extends RefCounted
## The eye in the sky. A lid on the spotter's pack turns open, a Wisp is thrown out, unfolds, hovers, flies out over the enemy and comes back into its tube.
## While it is away the spotter reads its picture in the lens and points; the heavy brings the carbine up on what it sees. Seamless.
const P = preload("../pairmove.gd")
const R = P.R
const B = P.B
const U = P.U
const K = P.K
const M = R.M
const LEN := 8.0
const Z := Vector3(0, 0, 1)
const T_POP := 0.95
const T_IN := 6.95
const TB := 2      # the tube
const AT := Vector3(0.42, -1.30, 0)

static func info() -> Dictionary:
	return {"title": "Pair: drone out and back", "len": LEN, "loop": false, "cyc": 1, "cw": 56, "ch": 56, "px": 0.47, "py": 0.77, "K": 20, "views": [15, 200]}
static func ground(_t: float) -> Vector2:
	return Vector2.ZERO
static func squad(_t: float) -> Array:
	return []

static func heavy(t: float) -> Dictionary:
	var w := P.ss(4.95, 5.55, t) * (1.0 - P.ss(6.75, 7.45, t))
	var u := TAU * t / LEN
	var d := P.flow([[0.0, P.k_cqb(1.0)], [4.95, P.k_cqb(1.0)], [5.55, P.k_cqb(0.0)], [6.75, P.k_cqb(0.0)], [7.45, P.k_cqb(1.0)], [LEN, P.k_cqb(1.0)]], t)
	var look := 0.16 * sin(u - 0.6) * (1.0 - w) + 0.10 * w
	d.pel += Vector3(0.004 * sin(u), 0.012 * sin(u - 0.3), 0.004 * sin(3.0 * u))
	d.cyaw += look * 0.8
	d.hyaw += look * 0.6
	d.merge({"fl": P.CL.s, "fr": P.CR.s, "flyaw": P.CL.y, "fryaw": P.CR.y}, true)
	d = P.R.full(d)
	d["hr"] = P.rail(d, 1.0)
	d["railu"] = 1.0
	var rd := P.LOW.lerp(Vector3(1, 0, 0), w).rotated(Z, look)
	d = P.carbine(d, rd, w)
	d["rh"] = P.sg_r(d.sg)
	d["lh"] = P.sg_l(d.sg)
	d["gun"] = {"recoil": 0.20, "handle": 0.0, "side": 0.0, "rounds": 3}
	return d

static func spotter(t: float) -> Dictionary:
	var e := P.k_kneel()
	var d := P.flow([[0.0, e], [0.75, {"hpitch": -0.03, "hyaw": 0.0, "cpitch": -0.10, "cyaw": 0.08}], [T_POP + 0.06, {"pel": (e.pel as Vector3) + Vector3(0, 0, -0.008), "cpitch": -0.12}], [1.45, {"pel": e.pel, "hpitch": 0.34, "hyaw": 0.10, "cpitch": -0.06}], [2.0, {"hpitch": 0.36, "hyaw": 0.12}], [2.8, {"hpitch": 0.02, "hyaw": 0.16, "cpitch": -0.10}],
		[4.30, {"hyaw": 0.06, "hpitch": -0.02, "cyaw": 0.08}], [4.65, {"cyaw": 0.24, "hyaw": 0.30, "cpitch": -0.12}], [5.25, {"cyaw": 0.24, "hyaw": 0.10}], [5.80, {"cyaw": 0.08, "hyaw": 0.05, "hpitch": 0.22, "cpitch": -0.08}], [6.30, {"hpitch": 0.26}], [T_IN + 0.03, {"pel": e.pel, "hpitch": 0.05, "cpitch": -0.10}], [T_IN + 0.10, {"pel": (e.pel as Vector3) + Vector3(0, 0, -0.006)}], [7.5, {"pel": e.pel, "hpitch": -0.03, "hyaw": 0.0}], [LEN, e]], t)
	d.pel += Vector3(0, 0, 0.002 * sin(TAU * 2.0 * t / LEN))
	d["root"] = K.at(AT, 0.0)
	d.merge({"fl": Vector3(0.30, -0.14, 0), "flyaw": -0.10, "fr": Vector3(-0.66, 0.17, 0.19), "fryaw": 0.10, "frpitch": -1.16}, true)
	P.put_rifle(d, P.KRIFLE)
	d["lgrip"] = 0.56
	var f := R.frames(d)
	d["rh"] = P.rr(d)
	var pnt := P.at(f.chest, Vector3(0.50, -0.10, 0.36), Vector3(1, 0.10, 0.06), Vector3(0, -1, 0.15), 0.05)
	var up := P.at(f.chest, Vector3(0.30, -0.24, 0.44), Vector3(0.5, -0.05, 0.8), Vector3(-0.2, -1, 0), 0.2)
	d["lh"] = P.seq([[0.0, P.lens_hand(f)], [4.42, up, 0.36, Vector3(0.04, -0.05, 0)], [4.72, pnt, 0.26], [5.80, P.lens_hand(f), 0.60, Vector3(0.0, -0.05, -0.04)]], t)
	return d
static func lid(t: float) -> float:
	return P.ss(0.45, 0.72, t) * (1.0 - P.ss(1.55, 1.85, t)) + P.ss(5.35, 5.65, t) * (1.0 - P.ss(7.10, 7.42, t))
static func away(t: float) -> bool:
	return t >= T_POP and t < T_IN + 0.02
static func spot_o(t: float) -> Dictionary:
	var l := [0.0, 0.0, 0.0, 0.0]
	l[TB] = lid(t)
	var u := TAU * t / LEN
	return {"t": t, "plate": false, "lens": 1.0, "radar": 1.0, "ryaw": 0.7 * sin(u) + 0.2 * sin(2.0 * u), "lids": l, "full": [true, true, not away(t), true]}

# ---------------------------------------------------------------- the Wisp
static func tube_at(z: float) -> Vector3:
	var L := U.launch_frame(R.frames(spotter(0.0)).chest)
	return AT + (B.bp(L, P.tube(TB) + Vector3(0, 0, z)) as Vector3)
static func place(t: float) -> Vector3:
	var a := tube_at(0.09)
	var ax := (tube_at(1.0) - tube_at(0.0))
	var hv := a + Vector3(-0.05, 0.02, 0.92)
	return P.V.path([[T_POP, a], [T_POP + 0.16, a + ax * 0.42], [1.60, hv], [1.95, hv + Vector3(0.02, 0, 0.02)], [2.55, hv + Vector3(1.10, 0.25, 0.30)], [3.25, hv + Vector3(5.2, 1.3, 0.9)], [3.9, hv + Vector3(7.5, 2.4, 1.0)],
		[4.55, hv + Vector3(5.4, 0.3, 0.9)], [5.25, hv + Vector3(1.2, 0.05, 0.32)], [5.85, hv], [6.20, hv + Vector3(0, 0, -0.03)], [6.76, a + ax * 0.16], [T_IN, a]], t)
static func wisp_at(t: float) -> Array:      # [item, how far unfolded]
	var h := 0.09
	var acc := (place(t + h) - 2.0 * place(t) + place(t - h)) / (h * h)
	var up := (acc.limit_length(9.0) * 0.9 + Z * 9.81).normalized()      # it leans the way it speeds up
	var yw: float = P.V.path([[1.6, 0.12], [2.4, 0.22], [3.3, 0.3], [4.4, 3.2], [5.6, 3.14], [6.4, 3.14]], t)
	var fl := P.basis(Vector3(cos(yw), sin(yw), 0) - up * Vector3(cos(yw), sin(yw), 0).dot(up), up)
	var ax := (tube_at(1.0) - tube_at(0.0)).normalized()
	var st0 := P.basis(ax, Vector3(-1, 0, 0))
	var st1 := P.basis(ax, Vector3(1, 0, 0))
	var b := st0.slerp(fl, P.ss(T_POP + 0.10, T_POP + 0.42, t)) if t < 4.0 else fl.slerp(st1, P.ss(6.50, 6.80, t))
	return [{"p": place(t), "x": b.x, "z": b.z}, P.ss(T_POP + 0.12, T_POP + 0.28, t) * (1.0 - P.ss(6.66, 6.82, t))]
static func wisp(S: Array, F: Dictionary, k: float, w: float) -> void:
	if w >= 1.0:
		U.wisp(S, F, k)
		return
	var pt := M.part(S, 7)      # same parts, arms and rotors laid back along the body
	B.bx(pt, F, -0.034 * k, 0.040 * k, -0.018 * k, 0.018 * k, -0.012 * k, 0.012 * k, B.PH, 0.005 * k)
	B.disc(pt, F, Vector3(0.0412 * k, 0, 0), Vector3(1, 0, 0), 0.008 * k, B.RED, 10)
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		var o := Vector3(cos(a), sin(a), 0.05) * 0.066
		var s := signf(sin(a))
		var g := Vector3(-0.012 if cos(a) > 0.0 else -0.050, s * 0.011, 0.006 if cos(a) > 0.0 else -0.006)
		var c := g.lerp(o, w) * k
		B.rod(pt, F, Vector3.ZERO, c, 0.005 * k, B.GN, 6)
		M.cyl(pt, F, c, Z, lerpf(0.011, 0.031, w) * k, 0.005 * k, 14, B.FR)
		B.disc(pt, F, c + Vector3(0, 0, 0.0062 * k), Z, lerpf(0.009, 0.026, w) * k, Color8(96, 100, 108), 14)

# ---------------------------------------------------------------- picture
static func extra(t: float) -> Dictionary:
	return {"wisp": wisp_at(t)[0].p} if away(t) else {}
static func props(S: Array, T: Dictionary, t: float) -> void:
	P.heavy(S, T, heavy(t), {"t": t, "out": 1.0, "jaw": 1.0})
	P.spotter(S, T, spotter(t), spot_o(t))
	if away(t):
		var w := wisp_at(t)
		wisp(S, P.fr(w[0], T), 1.3, w[1])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var d := t - T_POP
	if d > 0.0 and d < 0.5:      # cold gas from the tube
		var pt := M.part(S, 8)
		for i in 5:
			R.puff(pt, tube_at(0.15 + (0.10 + 0.07 * i) * sqrt(d / 0.5)) + Vector3(0.02 * (i % 3 - 1), 0.02 * (i % 2), 0), 0.025 + 0.07 * d, Color(0.78, 0.80, 0.82, 0.30 * (1.0 - d / 0.5)))
