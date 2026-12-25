extends RefCounted
## Packing up. The spotter lifts the BG-60 off the plate and carries it muzzle-up round behind the heavy; the heavy pulls its spades, stands and draws the carbine, and covers the front.
## The spotter pushes the gun into the jaws on the heavy's back, then folds the guard plate onto its own back. Starts from the braced pose after the reload.
const P = preload("../pairmove.gd")
const F = preload("pair_fire.gd")
const R = P.R
const B = P.B
const K = P.K
const LEN := 11.6
const Z := Vector3(0, 0, 1)
const T0 := 21.2
const T_LIFT := 1.75
const T_LOCK := 6.40
const T_DRAW := 2.35
const T_FOLD := [9.20, 9.90]
const T_BACK := 10.75
const LOADAT := Vector3(-1.02, 0.10, 0)

static func info() -> Dictionary:
	return {"title": "Pair: pack up, carbine out", "len": LEN, "loop": false, "cw": 70, "ch": 57, "px": 0.485, "py": 0.70, "K": 17, "views": [0, 130]}
static func ground(_t: float) -> Vector2:
	return Vector2.ZERO
static func squad(_t: float) -> Array:
	return []

# ---------------------------------------------------------------- heavy
static func hbody(t: float) -> Dictionary:
	var e := P.k_brace()
	var a := P.k_cqb(1.0)
	var c := P.k_cqb(0.0)
	var ks := [[0.0, e], [1.70, e],
		[2.30, {"pel": Vector3(-0.04, 0.004, 0.690), "ppitch": -0.24, "pyaw": 0.14, "cyaw": 0.42, "cpitch": -0.34, "hyaw": -0.12, "hpitch": -0.12, "hroll": 0.0, "hoff": Vector3.ZERO, "kr": Vector3(0.95, 0.10, -0.35), "polel": Vector3(-0.2, -0.8, -0.8), "poler": Vector3(-0.3, 0.7, -0.8)}],
		[2.95, {"pel": Vector3(0.03, -0.020, 0.945), "ppitch": -0.22, "cyaw": 0.30, "cpitch": -0.24, "hyaw": -0.04, "hpitch": -0.08}],
		[3.45, a], [3.75, a], [4.30, c], [T_LOCK - 0.12, c],
		[T_LOCK + 0.05, {"pel": (c.pel as Vector3) + Vector3(0.016, 0, -0.016), "cpitch": float(c.cpitch) - 0.03}], [T_LOCK + 0.42, c], [7.2, c], [7.9, a]]
	var d := P.flow(ks, t)
	d.pel += Vector3(0, 0.004 * sin(t * 1.3), 0.0025 * sin(t * 2.1)) * P.ss(3.6, 4.4, t)
	var fr := [{"d": -9.0, "u": 2.42, "s": P.h_toe(), "y": P.BR.y, "L": 0.19, "p": [[1.95, -1.16], [2.42, -0.75]], "h": 0.06}, {"d": 2.80, "u": 99.0, "s": P.CR.s, "y": P.CR.y, "p": [[2.80, -0.12], [2.92, 0.0]]}]
	var fl := [{"d": -9.0, "u": 3.02, "s": P.BL.s, "y": P.BL.y, "p": [[2.86, 0.0], [3.02, -0.22]], "h": 0.05}, {"d": 3.34, "u": 99.0, "s": P.CL.s, "y": P.CL.y, "p": [[3.34, 0.06], [3.44, 0.0]]}]
	P.C.step(d, "l", fl, t)
	P.C.step(d, "r", fr, t)
	d.erase("pins")
	return d
static func laid(t: float) -> Dictionary:
	return P.rest_gun(0.016, -0.004)
## The BG-60: on the plate, lifted off, upright in the spotter's hands, in the jaws.
static func gun(t: float, hb: Dictionary) -> Dictionary:
	var g := laid(t)
	var up := {"p": (g.p as Vector3) + Vector3(0.03, -0.06, 0.13), "x": Vector3(1, 0.02, 0.07), "z": Z}
	var mid := {"p": Vector3(0.34, -0.47, 1.05), "x": Vector3(0.70, 0.04, 0.70), "z": Vector3(-0.05, 1.0, 0.0)}
	var pt := path(t)
	var c := carry_i()
	c.p += Vector3(-0.03, 0, 0.0) * (1.0 - P.ss(5.5, 6.1, t)) + Vector3(0, 0, 0.012 * bob(t))
	var w := out_w(K.at(pt[0], pt[1]), c)
	return P.seq([[0.0, g], [2.22, up, 0.47], [2.74, mid, 0.50], [3.30, w, 0.60], [T_LOCK, P.rail(hb, 1.0), 0.34]], t)
static var _ci := {}
static func carry_i() -> Dictionary:      # the upright gun in the spotter's own space, so that it stands before the jaws when the spotter is at LOADAT
	if _ci.is_empty():
		var g := P.rail(hbody(6.0), 1.0)
		_ci = P.into(K.at(LOADAT, 0.0), {"p": (g.p as Vector3) + Vector3(-0.17, 0, 0.02), "x": g.x, "z": g.z})
	return _ci.duplicate()
static func out_w(X0: Transform3D, i: Dictionary) -> Dictionary:
	return {"p": X0 * (i.p as Vector3), "x": X0.basis * (i.x as Vector3), "z": X0.basis * (i.z as Vector3)}
static func heavy(t: float) -> Dictionary:
	var d := hbody(t)
	d["hr"] = gun(t, d)
	d["railu"] = P.ss(3.4, 4.3, t)
	var aim := 1.0 - P.ss(1.45, 1.95, t)
	if aim > 0.0:
		P.eye_on(d, laid(t), aim)
	var f := R.frames(d)
	var sgw := P.waist(d)
	if t > T_DRAW:
		var yw: float = P.V.path([[4.3, 0.0], [5.0, -0.12], [5.9, 0.10], [6.6, 0.02], [7.4, 0.0]], t)
		var w := P.ss(3.70, 4.30, t) * (1.0 - P.ss(7.3, 7.9, t))
		var q := P.carbine(d, P.LOW.lerp(Vector3(cos(yw), sin(yw), 0), w), w)
		var mid := {"p": B.bp(f.chest, Vector3(0.300, -0.02, 0.05)) * P.KH, "x": B.bd(f.chest, Vector3(0.75, -0.62, -0.20)), "z": B.bd(f.chest, Vector3(0.2, 0.0, 1.0)), "fold": 0.35}
		q["sg"] = P.seq([[0.0, sgw], [2.88, mid, 0.53, Vector3(0.05, -0.10, 0.0)], [3.45, q.sg, 0.55, Vector3(0.04, 0, 0)]], t)
		d = q
	var on_g: Dictionary = d.hr
	var sl: Dictionary = P.sg_l(d.sg) if d.has("sg") else P.sg_l(sgw)
	var sr: Dictionary = P.sg_r(d.sg) if d.has("sg") else P.sg_r(sgw)
	var hold := laid(t)
	d["rh"] = P.seq([[0.0, P.hr_r(hold)], [2.30, P.hang(d, f, 1.0, 0.20), 0.50, Vector3(-0.02, 0.05, -0.05)], [2.98, sr, 0.50, Vector3(0.05, 0.0, 0.0)]], t)
	d["lh"] = P.seq([[0.0, P.hr_l(hold)], [T_DRAW - 0.04, sl, 0.55, Vector3(-0.02, -0.08, 0.0)]], t)
	d["gun"] = {"recoil": 0.20 * P.ss(2.45, 2.85, t), "handle": 0.0, "side": 1.0 - P.ss(2.5, 2.95, t), "rounds": 3}
	return d
static func heavy_o(t: float) -> Dictionary:
	return {"t": t, "out": P.ss(4.6, 5.2, t), "jaw": P.ss(T_LOCK - 0.14, T_LOCK + 0.08, t), "spades": P.SPADE, "spw": 1.0 - P.ss(1.60, 2.45, t)}

# ---------------------------------------------------------------- spotter
static func path(t: float) -> Array:
	var p: Vector3 = P.V.path([[0.20, P.KNEEL], [0.95, Vector3(0.58, -0.80, 0)], [1.45, Vector3(0.88, -0.42, 0)], [2.20, Vector3(0.88, -0.42, 0)], [2.95, Vector3(0.70, -1.04, 0)], [3.85, Vector3(-0.35, -1.36, 0)],
		[4.60, Vector3(-1.22, -0.95, 0)], [5.25, Vector3(-1.34, -0.12, 0)], [5.85, LOADAT], [6.60, LOADAT], [7.10, Vector3(-1.02, -0.45, 0)], [7.65, Vector3(-0.48, -1.02, 0)], [8.25, Vector3(0.32, -1.02, 0)], [8.95, F.PLANT], [11.5, F.PLANT]], t)
	var y: float = P.V.path([[0.15, 0.0], [0.90, 0.95], [1.45, 1.50], [2.20, 1.50], [2.95, 2.25], [3.85, 3.02], [4.60, 2.05], [5.25, 0.80], [5.80, 0.0], [6.60, 0.0], [7.10, -1.15], [7.65, -0.45], [8.25, 0.12], [8.90, 0.12]], t)
	return [p, y]
static func bob(t: float) -> float:
	return cos(TAU * (t - 2.55) / 0.35) * (P.ss(2.4, 2.8, t) * (1.0 - P.ss(5.6, 5.9, t)) + P.ss(6.9, 7.2, t) * (1.0 - P.ss(8.6, 8.9, t)))
static func spotter(t: float) -> Dictionary:
	var pt := path(t)
	var e := P.k_kneel()
	var a := P.k_stand()
	var ks := [[0.0, e], [0.45, {"pel": Vector3(0.05, 0, 0.74), "ppitch": -0.22, "cpitch": -0.28, "kr": Vector3(1.0, 0.05, -0.35)}],
		[0.95, {"pel": Vector3(0.0, 0, 0.98), "ppitch": -0.14, "pyaw": 0.0, "cyaw": -0.05, "cpitch": -0.26, "hpitch": -0.20, "kr": Vector3(1.0, 0.15, 0.0), "kl": Vector3(1.0, -0.15, 0.0), "polel": Vector3(-0.3, -1.0, -0.6), "poler": Vector3(-0.3, 1.0, -0.6)}],
		[1.55, {"pel": Vector3(-0.02, 0, 0.930), "ppitch": -0.22, "cyaw": 0.0, "cpitch": -0.42, "hpitch": -0.26}],
		[1.85, {"pel": Vector3(-0.03, 0, 0.900), "ppitch": -0.22, "cpitch": -0.42}],
		[2.30, {"pel": Vector3(-0.03, 0, 1.000), "ppitch": -0.12, "cpitch": -0.24, "hpitch": -0.10}],
		[3.10, {"pel": Vector3(-0.02, 0, 1.050), "ppitch": -0.03, "cyaw": 0.05, "cpitch": -0.06, "hpitch": -0.06}],
		[5.20, {"pel": Vector3(-0.01, 0, 1.050), "cpitch": -0.06}],
		[5.95, {"pel": Vector3(-0.01, 0, 1.070), "ppitch": -0.03, "cpitch": -0.12}],
		[T_LOCK, {"pel": Vector3(0.05, 0, 1.055), "ppitch": -0.10, "cpitch": -0.18, "cyaw": 0.05}],
		[7.00, {"pel": Vector3(0.0, 0, 1.050), "ppitch": -0.08, "cyaw": 0.12, "cpitch": -0.14, "hyaw": -0.05, "hpitch": -0.08}],
		[8.40, {"pel": Vector3(0.0, 0, 1.030), "ppitch": -0.14, "cyaw": 0.12, "cpitch": -0.22, "polel": Vector3(-0.2, -1.0, -0.2)}],
		[8.80, {"cyaw": 0.34, "cpitch": -0.40}],
		[9.10, {"pel": Vector3(0.03, 0, 0.840), "ppitch": -0.28, "pyaw": 0.12, "cyaw": 0.36, "cpitch": -0.50, "hyaw": 0.10, "hpitch": -0.30, "poler": Vector3(-0.3, 0.9, -0.6)}],
		[9.88, {"pel": Vector3(-0.10, 0, 0.690), "ppitch": -0.40, "cyaw": 0.40, "cpitch": -0.85, "hpitch": -0.50, "polel": Vector3(-0.2, -1.0, -0.3)}],
		[10.35, {"pel": Vector3(-0.01, 0, 1.000), "ppitch": -0.16, "cyaw": 0.20, "cpitch": -0.24, "hpitch": -0.12, "polel": Vector3(-0.3, -1.0, -0.1)}],
		[T_BACK, {"pel": Vector3(0.0, 0, 1.050), "ppitch": -0.10, "pyaw": 0.0, "cyaw": -0.10, "cpitch": -0.16, "hyaw": 0.05, "hpitch": -0.10, "polel": Vector3(-0.6, -1.0, 0.1)}],
		[11.35, a]]
	var d := P.flow(ks, t)
	d.pel += Vector3(0, 0, 0.014 * bob(t))
	var X0 := K.at(pt[0], pt[1])
	d["root"] = X0
	var pl := P.plants(path, -1.0, [1.18, 2.85, 3.55, 4.25, 4.95, 5.65, 6.95, 7.65, 8.35, 9.02], 0.32, {"s": P.SL.s, "y": P.SL.y}, {"s": F.PLANT + Vector3(0.25, -0.17, 0), "y": -0.04}, 0.14, -0.40)
	var pr := P.plants(path, 1.0, [0.82, 1.48, 2.52, 3.20, 3.90, 4.60, 5.30, 5.96, 7.30, 8.00, 8.70], 0.32, {"s": P.s_toe(), "y": P.SR.y, "a": -1.16, "L": 0.19}, {"s": F.PLANT + Vector3(-0.22, 0.17, 0), "y": 0.30}, 0.14, -0.40)
	P.feet(d, X0, pt[1], pl, pr, t)
	var f := R.frames(d)
	var rk := {"p": P.KRIFLE.p, "x": P.KRIFLE.x, "z": P.KRIFLE.z}
	P.put_rifle(d, P.seq([[0.0, rk], [0.95, P.slung(f), 0.70], [7.10, P.ready_rifle(d), 0.55], [9.05, P.slung(f), 0.50], [11.20, P.ready_rifle(d), 0.60]], t))
	d["lgrip"] = 0.56
	# ---- hands on the big gun: first from the side, then as in the approved loading picture
	var g := P.into(X0, gun(t, hbody(t)))
	var ci := P.fr(carry_i())
	var lo := func(v: Vector3) -> Vector3: return Vector3(v.dot(B.bd(ci, Vector3(1, 0, 0))), v.dot(B.bd(ci, Vector3(0, 1, 0))), v.dot(B.bd(ci, Z)))
	var rg := P.mixi(P.on(g, Vector3(0.420, -0.120, -0.110), Vector3(0.10, 0.95, -0.25), Vector3(0.1, -0.3, -1), 0.7), P.on(g, Vector3(0.330, 0.050, -0.185), lo.call(Vector3(0.95, -0.20, 0.15)), lo.call(Vector3(0.1, 1, -0.2)), 0.8), P.ss(2.35, 3.15, t))
	var lg := P.mixi(P.on(g, Vector3(1.150, -0.120, 0.060), Vector3(-0.10, 0.95, -0.10), Vector3(0, 0.15, 1), 0.7), P.on(g, Vector3(1.170, 0.070, 0.165), lo.call(Vector3(0.95, 0.20, 0.10)), lo.call(Vector3(0.1, -1, 0.2)), 0.8), P.ss(2.35, 3.15, t))
	var ps := P.into(X0, plate_item(t, d))
	var hl := P.on(ps, Vector3(-0.190, -0.34, 0.655), Vector3(0.88, 0.1, -0.30), Vector3(-0.25, 0.1, 1), 0.8)
	var top := 0.50 * (1.0 - P.ss(9.30, 9.85, t))
	hl.p += X0.basis.inverse() * Vector3(-0.055 * top, 0, top)
	var bk := P.at(f.chest, Vector3(-0.17, -0.27, 0.42), Vector3(-0.75, 0.35, 0.1), Vector3(0, -0.4, 1), 0.7)
	var free := P.at(f.chest, Vector3(0.30, -0.24, 0.0), Vector3(0.8, 0.1, -0.4), Vector3(0, -1, 0.2), 0.45)
	d["lh"] = P.seq([[0.0, P.lens_hand(f)], [0.80, free, 0.55], [1.62, lg, 0.55], [7.05, P.rl(d), 0.50, Vector3(0, -0.05, 0)], [8.82, free, 0.35], [9.24, hl, 0.38], [10.62, bk, 0.28], [11.25, P.rl(d), 0.46, Vector3(0.06, -0.10, 0)]], t)
	d["rh"] = P.seq([[0.0, P.rr(d)], [1.62, rg, 0.55], [7.00, P.rr(d), 0.45]], t)
	return d
static func spot_o(t: float) -> Dictionary:
	return {"t": t, "plate": t >= T_BACK, "lens": 1.0 - P.ss(0.05, 0.45, t), "radar": 1.0 - P.ss(0.15, 1.10, t), "ryaw": 0.2 * (1.0 - P.ss(0.0, 0.5, t)), "gone": [[1.0, 3], [1.0, 4], [1.0, 0]]}
static func plate_item(t: float, d: Dictionary) -> Dictionary:
	var X0: Transform3D = d.root
	var c: Dictionary = R.frames(d).chest
	var g: Array = P.plate_at()
	var side := out_w(X0, P.slab(B.bp(c, Vector3(-0.02, -0.47, 0.30)), B.bd(c, Vector3(-0.25, -1.0, 0.0)), B.bd(c, Vector3(0.1, 0, 1))))
	var front := out_w(X0, P.slab(B.bp(c, Vector3(0.44, -0.16, 0.02)), B.bd(c, Vector3(0.96, -0.30, 0.1)), Z))
	return P.seq([[0.0, g[0]], [10.22, front, 0.30], [10.48, side, 0.30], [T_BACK, out_w(X0, P.plate_back(c)), 0.27]], t)

# ---------------------------------------------------------------- picture
static func props(S: Array, T: Dictionary, t: float) -> void:
	P.heavy(S, T, heavy(t), heavy_o(t))
	var s := spotter(t)
	P.spotter(S, T, s, spot_o(t))
	if t < T_BACK:
		B.rng.seed = 60
		P.plate(S, P.fr(plate_item(t, s), T), 1.0 - P.ss(T_FOLD[0], T_FOLD[1], t), (P.plate_at()[1] as float) * (1.0 - P.ss(8.7, 9.1, t)))
	P.cases(S, T, t + T0, F.SHOTS, F.muzzle)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	for q: Vector3 in P.SPADE:
		R.dust(S, q * P.KH, t - 1.68, 0.12, Vector3(-0.05, 0, 0), 0.5)
	var c: Vector3 = B.bp(P.fr(P.rail(hbody(t), 1.0)), P.H.CK)
	R.sparks(S, T, c, t - T_LOCK, 4, 0.8, Vector3(-1, 0.2, 0.3), 0.20, 5)
