extends RefCounted
## Setting up and firing. The spotter runs its guard plate forward, plants and opens it; meanwhile the heavy clips its carbine to the waist and the BG-60 rides round the waist rail from the back
## into its hands. It kneels, lays the gun on the plate, the spades bite. The spotter kneels beside it, lens and radar up, and calls each of three shots. Ends in the braced pose, magazine empty.
const P = preload("../pairmove.gd")
const R = P.R
const B = P.B
const H = P.H
const U = P.U
const K = P.K
const M = R.M
const LEN := 11.6
const Z := Vector3(0, 0, 1)
const SHOTS := [6.70, 8.45, 10.10]
const START := Vector3(-0.62, -1.42, 0)      # the spotter at first
const PLANT := Vector3(0.86, -0.36, 0)       # where it stands to plant the plate

static func info() -> Dictionary:
	return {"title": "Pair: set up and fire", "len": LEN, "loop": false, "cw": 56, "ch": 57, "px": 0.31, "py": 0.66, "K": 17, "views": [0, 50]}
static func ground(_t: float) -> Vector2:
	return Vector2.ZERO
static func squad(_t: float) -> Array:
	return []

# ---------------------------------------------------------------- heavy
const T_STOW := 1.20      # carbine on its clip
const T_RAIL := [1.25, 3.05]      # gun rides round
const T_LAY := 4.55       # gun on the plate
const T_BITE := 4.80
static func kick(t: float, tau := 0.10) -> float:      # sharp back, slower return
	var k := 0.0
	for q: float in SHOTS:
		var d := t - q
		if d > 0.0 and d < 1.2:
			k += minf(1.0, d / 0.035) * exp(-maxf(0.0, d - 0.035) / tau)
	return k
static func recoil(t: float) -> float:      # the barrel slides 20 cm back and runs out again; after the last round it stays back
	var r := 0.0
	for i in 3:
		var d: float = t - float(SHOTS[i])
		if d >= 0.0:
			r = P.ss(0.0, 0.045, d) * (1.0 - (P.ss(0.09, 0.42, d) if i < 2 else 0.0)) * 0.20
	return r
static func rounds(t: float) -> int:
	var n := 3
	for q: float in SHOTS:
		if t >= q + 0.05:
			n -= 1
	return n
const AIMY := [[4.55, 0.030], [5.1, 0.034], [5.75, 0.030], [6.15, 0.0], [7.35, 0.0], [7.95, -0.022], [9.05, -0.022], [9.60, 0.016], [11.6, 0.016]]
const AIMP := [[4.55, -0.012], [5.1, 0.004], [6.15, 0.0], [7.35, 0.002], [7.95, 0.006], [9.60, -0.004], [11.6, -0.004]]
static func laid(t: float) -> Dictionary:
	var k := kick(t, 0.13)
	return P.rest_gun(P.V.path(AIMY, t) + 0.0012 * sin(t * 1.9), P.V.path(AIMP, t) + 0.010 * k + 0.0010 * sin(t * 2.6), 0.050 * k)

static func heavy(t: float) -> Dictionary:
	var a := P.k_cqb(1.0)
	a["cyaw"] = 0.20
	var ks := [[0.0, a],
		[0.45, {"pel": Vector3(-0.030, -0.006, 1.034), "cyaw": 0.22, "cpitch": -0.19, "hyaw": 0.10, "hpitch": -0.06}],
		[1.15, {"pel": Vector3(-0.020, 0.012, 1.050), "ppitch": -0.10, "cyaw": 0.40, "cpitch": -0.16, "croll": 0.0, "hyaw": -0.24, "hpitch": -0.26, "proll": 0.0, "polel": Vector3(-0.2, -0.8, -0.8), "poler": Vector3(-0.3, 0.7, -0.8)}],
		[1.75, {"pel": Vector3(0.0, -0.020, 1.070), "ppitch": -0.05, "proll": 0.030, "cyaw": 0.02, "cpitch": -0.10, "croll": -0.035, "hyaw": 0.05, "hpitch": -0.06}],
		[2.45, {"pel": Vector3(0.0, 0.026, 1.075), "ppitch": -0.04, "proll": -0.035, "pyaw": 0.12, "cyaw": 0.34, "cpitch": -0.13, "croll": 0.040, "hyaw": 0.30, "hpitch": -0.20, "poler": Vector3(-1.0, 0.6, -0.3)}],
		[3.05, {"pel": Vector3(-0.010, 0.0, 1.062), "ppitch": -0.06, "proll": 0.0, "cyaw": 0.50, "cpitch": -0.20, "croll": 0.0, "hyaw": 0.02, "hpitch": -0.08, "polel": Vector3(-0.1, -0.8, -0.8), "poler": Vector3(-1.0, 0.5, -0.3)}],
		[3.45, {"pel": Vector3(-0.020, -0.012, 1.000), "ppitch": -0.12, "cyaw": 0.48, "cpitch": -0.24, "kr": Vector3(1.0, 0.18, -0.10)}]]
	var e := P.k_brace()
	ks.append([4.30, e])
	ks.append([4.55, {"pel": (e.pel as Vector3) + Vector3(0.0, 0.0, -0.014)}])
	ks.append([4.80, {"pel": e.pel}])
	var d := P.flow(ks, t)
	var k := kick(t, 0.12)
	var k2 := kick(t - 0.025, 0.20)
	d.pel += Vector3(-0.030 * k - 0.012 * k2, 0.004 * k, -0.006 * k2)
	d.cpitch += 0.045 * k + 0.02 * k2
	d.cyaw += 0.030 * k + 0.35 * P.V.path(AIMY, t) * P.ss(4.3, 4.6, t)
	d.ppitch += 0.02 * k2
	d.hpitch += 0.012 * k
	# feet: the left steps forward, the right knee goes down behind it
	var fl := [{"d": -9.0, "u": 3.10, "s": P.CL.s, "y": P.CL.y, "p": [[2.9, 0.0], [3.10, -0.30]], "h": 0.07}, {"d": 3.50, "u": 99.0, "s": P.BL.s, "y": P.BL.y, "p": [[3.50, 0.16], [3.62, 0.0]]}]
	var fr := [{"d": -9.0, "u": 3.55, "s": P.CR.s, "y": P.CR.y, "p": [[3.35, 0.0], [3.55, -0.60]], "h": 0.05}, {"d": 3.95, "u": 99.0, "s": P.h_toe(), "y": P.BR.y, "L": 0.19, "p": [[3.95, -0.85], [4.28, -1.16]]}]
	P.C.step(d, "l", fl, t)
	P.C.step(d, "r", fr, t)
	d.erase("pins")
	var f := R.frames(d)
	# ---- carbine: low ready, then folded onto the waist clip
	var sgw := P.waist(d)
	if t < T_STOW:
		var q := P.carbine(d, P.LOW, 0.0)
		var mid := {"p": B.bp(f.chest, Vector3(0.300, -0.02, 0.05)) * P.KH, "x": B.bd(f.chest, Vector3(0.75, -0.62, -0.20)), "z": B.bd(f.chest, Vector3(0.2, 0.0, 1.0)), "fold": 0.35}
		d["sg"] = P.seq([[0.0, q.sg], [0.78, mid, 0.62, Vector3(0.04, 0, 0.0)], [T_STOW, sgw, 0.52, Vector3(0.05, -0.10, 0.0)]], t)
	# ---- the big gun
	var u: float = 1.0 - P.V.path([[T_RAIL[0], 0.0], [1.55, 0.10], [2.55, 0.86], [T_RAIL[1], 1.0]], t)
	d["railu"] = u if t < 3.40 else 0.0
	var gr := P.rail(d, u)
	var lay := laid(t)
	var off := {"p": (lay.p as Vector3) + Vector3(-0.02, 0.0, 0.085), "x": Vector3(1, 0.02, 0.035), "z": Z}
	var mid2 := {"p": B.bp(f.chest, Vector3(-0.12, 0.13, 0.20)) * P.KH, "x": Vector3(1, -0.03, 0.03), "z": Vector3(0, -0.05, 1)}
	d["hr"] = P.seq([[0.0, gr], [3.80, mid2, 0.65], [4.32, off, 0.70], [T_LAY, lay, 0.26]], t)
	var aim := P.ss(3.75, 4.45, t)
	if aim > 0.0:
		P.eye_on(d, d.hr, aim)
	# ---- hands
	var pf: Dictionary = f.pelvis
	var lr := P.hang(d, f, 1.0)
	var ll := P.hang(d, f, -1.0)
	var sr: Dictionary = P.sg_r(d.sg) if d.has("sg") else P.sg_r(sgw)
	var sl: Dictionary = P.sg_l(d.sg) if d.has("sg") else P.sg_l(sgw)
	var hr := P.hr_r(d.hr)
	d["rh"] = P.seq([[0.0, sr], [1.15, lr, 0.50, Vector3(0.10, 0.02, 0.04)], [2.90, hr, 0.55, Vector3(0.06, 0.10, 0.0)]], t)
	d["lh"] = P.seq([[0.0, sl], [1.80, ll, 0.55, Vector3(0.05, -0.03, 0.0)], [3.02, P.hr_t(d.hr), 0.55, Vector3(0.04, -0.04, 0.06)], [3.80, P.hr_l(d.hr), 0.45, Vector3(0.0, -0.05, 0.02)]], t)
	d["gun"] = {"recoil": recoil(t) if t > 5.0 else 0.20 * P.ss(0.0, 0.3, u), "handle": 1.0 - P.ss(0.0, 0.30, u) if t < 3.2 else 1.0 - P.ss(3.72, 4.05, t), "side": P.ss(3.35, 3.75, t), "rounds": rounds(t)}
	return d
static func heavy_o(t: float) -> Dictionary:
	return {"t": t, "out": 1.0 - P.ss(1.85, 2.35, t), "jaw": 1.0 - P.ss(1.02, 1.24, t) + P.ss(1.95, 2.3, t), "spades": P.SPADE, "spw": P.ss(3.75, T_BITE, t)}

# ---------------------------------------------------------------- spotter
static func path(t: float) -> Array:      # [place, yaw]
	var p: Vector3 = P.V.path([[0.25, START], [0.95, Vector3(0.02, -1.22, 0)], [1.70, PLANT], [2.55, PLANT + Vector3(0.02, 0.0, 0)], [3.15, Vector3(0.58, -0.86, 0)], [3.75, P.KNEEL]], t)
	var y: float = P.V.path([[0.25, 0.05], [0.80, 0.42], [1.50, 0.12], [2.60, 0.10], [3.10, 0.02], [3.75, 0.0]], t)
	return [p, y]
const T_GRAB := 0.80
const T_FREE := 1.02
const T_DOWN := 1.78
const T_OPEN := 2.62
static func spotter(t: float) -> Dictionary:
	var pt := path(t)
	var a := P.k_stand()
	var ks := [[0.0, a], [0.30, {"pel": Vector3(0.02, 0, 1.055), "ppitch": -0.14, "cpitch": -0.22, "hpitch": -0.10}],
		[0.85, {"pel": Vector3(0.02, 0, 1.035), "ppitch": -0.20, "cyaw": -0.10, "cpitch": -0.30, "hyaw": 0.0, "hpitch": -0.12, "polel": Vector3(-0.6, -1.0, 0.1)}],
		[1.30, {"pel": Vector3(0.0, 0, 1.030), "ppitch": -0.16, "cyaw": 0.20, "cpitch": -0.24, "polel": Vector3(-0.2, -1.0, -0.2)}],
		[1.78, {"pel": Vector3(-0.10, 0, 0.690), "ppitch": -0.40, "pyaw": 0.12, "cyaw": 0.40, "cpitch": -0.85, "hyaw": 0.10, "hpitch": -0.50, "polel": Vector3(-0.2, -1.0, -0.3), "poler": Vector3(-0.3, 0.9, -0.6)}],
		[2.40, {"pel": Vector3(-0.03, 0, 0.870), "ppitch": -0.24, "cyaw": 0.36, "cpitch": -0.50, "hpitch": -0.30}],
		[2.75, {"pel": Vector3(-0.02, 0, 0.980), "ppitch": -0.16, "pyaw": 0.0, "cyaw": 0.05, "cpitch": -0.24, "hyaw": 0.0, "hpitch": -0.12, "poler": Vector3(-0.6, 0.9, -0.5)}],
		[3.25, {"pel": Vector3(0.0, 0, 0.90), "ppitch": -0.10, "cpitch": -0.20, "kr": Vector3(1.0, 0.10, -0.1), "polel": Vector3(-0.35, -1, -0.5)}]]
	var e := P.k_kneel()
	ks.append([3.95, e])
	ks.append([4.12, {"pel": (e.pel as Vector3) + Vector3(0, 0, -0.014)}])
	ks.append([4.35, {"pel": e.pel}])
	var d := P.flow(ks, t)
	var walk := P.ss(0.2, 0.5, t) * (1.0 - P.ss(1.35, 1.65, t))
	d.pel += Vector3(0, 0.02 * sin(TAU * t / 0.74), 0.016 * cos(TAU * t / 0.37 + 0.6)) * walk
	# calls: lean in, look, chop
	var look := P.V.path([[4.5, 0.0], [5.0, 0.10], [5.7, 0.06], [6.1, 0.0], [7.1, 0.0], [7.6, -0.05], [9.0, -0.05], [9.4, 0.04], [11.6, 0.04]], t) as float
	var kk := kick(t, 0.16)
	d.hyaw += look
	d.cyaw += look * 0.5
	d.cpitch += 0.022 * kk
	d.pel += Vector3(-0.010 * kk, 0, 0.0015 * sin(t * 2.2))
	d["root"] = K.at(pt[0], pt[1])
	# feet
	var pl := P.plants(path, -1.0, [0.82, 1.52, 2.98], 0.36, {"s": START + Vector3(0.09, -0.175, 0), "y": -0.17}, {}, 0.14)
	pl[2]["s"] = PLANT + Vector3(0.25, -0.17, 0)
	pl[3] = {"d": 3.50, "u": 99.0, "s": P.SL.s, "y": P.SL.y, "p": [[3.50, 0.14], [3.62, 0.0]]}
	pl.insert(3, {"d": 2.98, "u": 3.16, "s": Vector3(0.66, -1.10, 0), "y": -0.05, "p": [[2.98, 0.0], [3.16, -0.25]], "h": 0.05})
	pl[2]["u"] = 2.66
	pl[2]["p"] = [[1.52, 0.18], [1.62, 0.0], [2.5, 0.0], [2.66, -0.35]]
	var pr := P.plants(path, 1.0, [1.18, 1.76], 0.36, {"s": START + Vector3(-0.09, 0.175, 0), "y": 0.35}, {}, 0.14)
	pr[2] = {"d": 1.76, "u": 2.84, "s": PLANT + Vector3(-0.22, 0.17, 0), "y": 0.30, "p": [[1.76, 0.0], [2.65, 0.0], [2.84, -0.45]], "h": 0.07}
	pr.append({"d": 3.24, "u": 3.42, "s": Vector3(0.12, -0.86, 0), "y": 0.18, "p": [[3.24, -0.30], [3.42, -0.50]], "h": 0.05})
	pr.append({"d": 3.72, "u": 99.0, "s": P.s_toe(), "y": P.SR.y, "L": 0.19, "p": [[3.72, -0.80], [4.0, -1.16]]})
	P.feet(d, d.root, pt[1], pl, pr, t)
	var f := R.frames(d)
	# rifle: low ready, hangs from the chest while both hands work, then across the knee
	var rk := {"p": P.KRIFLE.p, "x": P.KRIFLE.x, "z": P.KRIFLE.z}
	P.put_rifle(d, P.seq([[0.0, P.ready_rifle(d)], [0.95, P.slung(f), 0.52], [2.85, P.ready_rifle(d), 0.55], [4.15, rk, 0.65]], t))
	d["lgrip"] = 0.56
	# hands on the plate
	var sl := plate_item(t, d)
	var X0: Transform3D = d.root
	var ps := P.into(X0, sl)
	var hl := P.on(ps, Vector3(-0.190, -0.34, 0.655), Vector3(0.88, 0.1, -0.30), Vector3(-0.25, 0.1, 1), 0.8)      # over the top edge of the slab
	var top := P.V.path([[1.95, 0.0], [2.45, 0.50]], t) as float
	hl.p += X0.basis.inverse() * Vector3(-0.055 * top, 0, top)
	var back := P.at(f.chest, Vector3(-0.17, -0.27, 0.42), Vector3(-0.75, 0.35, 0.1), Vector3(0, -0.4, 1), 0.7)
	d["lh"] = P.seq([[0.0, P.rl(d)], [T_GRAB, back, 0.46, Vector3(0.10, -0.12, 0.0)], [T_FREE + 0.10, hl, 0.30], [2.92, P.rl(d), 0.52, Vector3(0, -0.05, 0.0)], [4.15, P.lens_hand(f), 0.62, Vector3(0.04, -0.06, 0)]], t)
	d["rh"] = P.seq([[0.0, P.rr(d)], [99.0, P.rr(d), 0.1]], t)
	# the call: left arm up beside the head, open hand, then forward
	for i in 3:
		var q: float = SHOTS[i]
		var up := P.at(f.chest, Vector3(0.22, -0.30, 0.62), Vector3(0.10, -0.05, 1), Vector3(-0.2, -1, 0), 0.05)
		var fw := P.at(f.chest, Vector3(0.50, -0.20, 0.36), Vector3(1, 0.02, 0.10), Vector3(0, -1, 0.15), 0.05)
		if t > q - 0.95 and t < q + 1.0:
			d.lh = P.seq([[0.0, d.lh], [q - 0.52, up, 0.40, Vector3(0.05, -0.05, 0)], [q - 0.10, fw, 0.18, Vector3(0.06, 0, 0.05)], [q + 0.75, P.lens_hand(f), 0.50, Vector3(0, -0.05, -0.05)]], t)
	return d
static func spot_o(t: float) -> Dictionary:
	return {"t": t, "plate": t < T_FREE, "lens": P.ss(4.05, 4.5, t), "radar": P.ss(4.15, 5.2, t), "ryaw": P.V.path([[5.1, 0.0], [5.8, 0.5], [6.7, -0.45], [8.0, 0.35], [9.4, -0.4], [11.0, 0.2]], t)}
## The plate from the back to the ground, world place.
static func plate_item(t: float, d: Dictionary) -> Dictionary:
	var X0: Transform3D = d.root
	var c: Dictionary = R.frames(d).chest
	var g: Array = P.plate_at()
	var gb := P.plate_back(c)
	var side := P.slab(B.bp(c, Vector3(-0.02, -0.47, 0.30)), B.bd(c, Vector3(-0.25, -1.0, 0.0)), B.bd(c, Vector3(0.1, 0, 1)))
	var front := P.slab(B.bp(c, Vector3(0.44, -0.16, 0.02)), B.bd(c, Vector3(0.96, -0.30, 0.1)), Vector3(0, 0, 1))
	var o := P.seq([[0.0, gb], [1.28, side, 0.27], [1.56, front, 0.34]], t)
	var w := {"p": X0 * (o.p as Vector3), "x": X0.basis * (o.x as Vector3), "z": X0.basis * (o.z as Vector3)}
	return P.seq([[0.0, w], [T_DOWN, g[0], 0.30]], t)

# ---------------------------------------------------------------- picture
static func muzzle(t: float) -> Array:
	var g := laid(t)
	var F := P.fr(g)
	return [B.bp(F, Vector3(H.LEN, 0, 0)), g.x, B.bd(F, Vector3(0, 1, 0)), B.bp(F, Vector3(0.78, 0.10, 0.02))]
static func props(S: Array, T: Dictionary, t: float) -> void:
	P.heavy(S, T, heavy(t), heavy_o(t))
	var s := spotter(t)
	P.spotter(S, T, s, spot_o(t))
	if t >= T_FREE:
		B.rng.seed = 60
		var it := plate_item(t, s)
		var open := P.ss(T_DOWN - 0.10, T_OPEN, t)
		P.plate(S, P.fr(it, T), open, (P.plate_at()[1] as float) * P.ss(2.45, 2.95, t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g: Array = P.plate_at()
	R.dust(S, Vector3((g[0].p as Vector3).x - 0.1, -0.2, 0.02), t - T_DOWN, 0.22, Vector3.ZERO, 0.7)
	for q: Vector3 in P.SPADE:
		R.dust(S, q * P.KH, t - T_BITE + 0.03, 0.14, Vector3(-0.08, 0, 0), 0.6)
	R.dust(S, Vector3(-0.35, 0.28, 0), t - 4.2, 0.13, Vector3.ZERO, 0.5)
	for i in 3:
		P.shot(S, T, t - float(SHOTS[i]), muzzle(float(SHOTS[i]) - 0.001), i)
	P.cases(S, T, t, SHOTS, muzzle)
