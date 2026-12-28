extends RefCounted
## The reload. The heavy never leaves its sight: the spotter takes the spare magazine from the heavy's thigh, pulls the empty one, rocks the full one in and the breech slams shut.
## Then it fills the empty magazine with three shells from its pack, clips it back on the thigh and returns to its place. Starts where "set up and fire" ends.
const P = preload("../pairmove.gd")
const F = preload("pair_fire.gd")
const R = P.R
const B = P.B
const K = P.K
const LEN := 9.6
const Z := Vector3(0, 0, 1)
const T0 := 11.6
const T_TAKE := 1.10      # spare magazine off the thigh
const T_PULL := 1.95      # empty one unlatched
const T_IN := 2.95        # full one locked in
const T_SLAM := 3.25
const T_LOAD := [4.30, 5.25, 6.20]      # each shell pressed home
const T_CLIP := 7.50      # refilled magazine back on the thigh

static func info() -> Dictionary:
	return {"title": "Pair: reload", "len": LEN, "loop": false, "cw": 54, "ch": 46, "px": 0.65, "py": 0.68, "K": 20, "views": [95, 150]}
static func ground(_t: float) -> Vector2:
	return Vector2.ZERO
static func squad(_t: float) -> Array:
	return []
static func bump(t: float, at: float, tau := 0.09) -> float:
	var d := t - at
	return 0.0 if d < 0.0 else minf(1.0, d / 0.03) * exp(-maxf(0.0, d - 0.03) / tau)

static func heavy(t: float) -> Dictionary:
	var d := F.heavy(T0 + t)
	var g: Dictionary = d.hr
	var k := bump(t, T_IN) * 0.016 - bump(t, T_PULL, 0.12) * 0.008
	var s := bump(t, T_SLAM, 0.07) * 0.014
	g.p += Vector3(s, 0, k)
	d.pel += Vector3(s * 0.4, 0, 0)
	d["hr"] = g
	d["rh"] = P.hr_r(g)
	d["lh"] = P.hr_l(g)
	d["gun"] = {"recoil": 0.20 * (1.0 - P.ss(T_SLAM - 0.07, T_SLAM, t)), "handle": 0.0, "side": 1.0, "rounds": 3 if t >= T_IN else 0, "mag": t < T_PULL or t >= T_IN}
	return d

static func path(t: float) -> Array:
	var p: Vector3 = P.V.path([[0.20, P.KNEEL], [1.05, Vector3(0.40, -0.93, 0)], [1.90, Vector3(0.78, -0.58, 0)], [3.05, Vector3(0.78, -0.58, 0)], [3.85, Vector3(0.74, -1.00, 0)], [6.40, Vector3(0.74, -1.00, 0)], [7.20, Vector3(0.44, -0.90, 0)], [7.62, Vector3(0.42, -0.90, 0)], [8.35, P.KNEEL]], t)
	var y: float = P.V.path([[0.15, 0.0], [0.95, 1.10], [1.80, 1.50], [3.05, 1.50], [3.90, -0.15], [6.30, -0.15], [7.15, 1.10], [7.55, 1.15], [8.30, 0.0]], t)
	return [p, y]
static func body(t: float) -> Dictionary:
	var e := P.k_kneel()
	var ks := [[0.0, e], [0.45, {"pel": Vector3(0.05, 0, 0.72), "ppitch": -0.22, "cpitch": -0.30, "kr": Vector3(1.0, 0.05, -0.35)}],
		[1.05, {"pel": Vector3(-0.05, 0, 0.760), "ppitch": -0.38, "pyaw": 0.0, "cyaw": -0.35, "cpitch": -0.80, "hyaw": 0.05, "hpitch": -0.60, "kr": Vector3(1.0, 0.20, 0.0), "kl": Vector3(1.0, -0.25, 0.0), "poler": Vector3(-0.4, 0.9, -0.5)}],
		[1.90, {"pel": Vector3(-0.06, 0, 0.735), "ppitch": -0.30, "cyaw": 0.05, "cpitch": -0.62, "hyaw": 0.0, "hpitch": -0.45, "polel": Vector3(-0.3, -0.9, -0.6)}],
		[2.70, {"pel": Vector3(-0.03, 0, 0.735), "ppitch": -0.32, "cyaw": -0.10, "cpitch": -0.66, "hpitch": -0.42}],
		[2.95, {"pel": Vector3(-0.02, 0, 0.780), "cyaw": -0.16, "cpitch": -0.60}],
		[3.70, {"pel": Vector3(0.0, 0, 0.930), "ppitch": -0.12, "cyaw": 0.10, "cpitch": -0.24, "hyaw": -0.10, "hpitch": -0.55, "polel": Vector3(-0.3, -0.8, -0.8), "poler": Vector3(-0.8, 0.9, -0.2)}]]
	for i in 3:      # turns a little to the pack for each shell, presses down with weight; between shells it looks up at the target
		var q: float = T_LOAD[i]
		ks.append([q - 0.48, {"cyaw": 0.24, "croll": 0.05, "hyaw": 0.10 if i != 1 else -0.95, "hpitch": -0.42 if i != 1 else -0.10, "pel": Vector3(0.0, 0.010, 0.934)}])
		ks.append([q, {"cyaw": 0.02, "croll": -0.02, "hyaw": -0.10, "hpitch": -0.62, "pel": Vector3(0.0, -0.006, 0.918)}])
	ks.append_array([[6.60, {"pel": Vector3(0.0, 0, 0.930), "cpitch": -0.30, "cyaw": 0.05, "ppitch": -0.14, "croll": 0.0}],
		[7.40, {"pel": Vector3(-0.05, 0, 0.750), "ppitch": -0.38, "cyaw": -0.35, "cpitch": -0.82, "hyaw": 0.0, "hpitch": -0.60, "poler": Vector3(-0.4, 0.9, -0.5)}],
		[7.95, {"pel": Vector3(-0.02, 0, 0.800), "ppitch": -0.20, "cyaw": 0.0, "cpitch": -0.34, "hpitch": -0.15}]])
	ks.append([8.60, e])
	ks.append([8.78, {"pel": (e.pel as Vector3) + Vector3(0, 0, -0.012)}])
	ks.append([9.05, {"pel": e.pel}])
	var d := P.flow(ks, t)
	for i in 3:
		d.pel += Vector3(0, 0, -0.012) * bump(t, T_LOAD[i])
	return d
static func spotter(t: float) -> Dictionary:
	var pt := path(t)
	var d := body(t)
	var look := 0.04 * (1.0 - P.ss(0.1, 0.5, t)) + 0.04 * P.ss(8.6, 9.0, t)
	d.hyaw += look
	d.cyaw += look * 0.5
	d.pel += Vector3(0, 0, 0.0015 * sin((t + T0) * 2.2))
	var X0 := K.at(pt[0], pt[1])
	d["root"] = X0
	var N := func(x: float, y: float, yw: float) -> Dictionary: return {"s": Vector3(x, y, 0), "y": yw}
	var sl := [{"d": -9.0, "u": 0.62, "s": P.SL.s, "y": P.SL.y, "p": [[0.45, 0.0], [0.62, -0.35]], "h": 0.06},
		{"d": 0.96, "u": 1.40, "s": Vector3(0.62, -0.92, 0), "y": 0.95, "p": [[0.96, 0.10], [1.05, 0.0], [1.22, 0.0], [1.40, -0.40]], "h": 0.06},
		{"d": 1.76, "u": 3.50, "s": Vector3(1.00, -0.68, 0), "y": 1.30, "p": [[1.76, 0.12], [1.86, 0.0], [3.32, 0.0], [3.50, -0.35]], "h": 0.06},
		{"d": 3.86, "u": 6.50, "s": Vector3(0.84, -1.18, 0), "y": -0.35, "p": [[3.86, 0.10], [3.96, 0.0], [6.32, 0.0], [6.50, -0.35]], "h": 0.06},
		{"d": 6.84, "u": 7.86, "s": Vector3(0.64, -0.96, 0), "y": 0.95, "p": [[6.84, -0.10], [6.96, 0.0], [7.70, 0.0], [7.86, -0.40]], "h": 0.07},
		{"d": 8.24, "u": 99.0, "s": P.SL.s, "y": P.SL.y, "p": [[8.24, 0.14], [8.36, 0.0]]}]
	var sr := [{"d": -9.0, "u": 0.24, "s": P.s_toe(), "y": P.SR.y, "L": 0.19, "p": [[0.05, -1.16], [0.24, -0.85]], "h": 0.05},
		{"d": 0.60, "u": 1.00, "s": Vector3(0.20, -1.02, 0), "y": 0.95, "p": [[0.60, 0.0], [0.80, 0.0], [1.00, -0.35]], "h": 0.05},
		{"d": 1.32, "u": 3.10, "s": Vector3(0.60, -0.72, 0), "y": 1.62, "p": [[1.32, 0.05], [1.42, 0.0], [2.94, 0.0], [3.10, -0.35]], "h": 0.06},
		{"d": 3.44, "u": 6.88, "s": Vector3(0.62, -0.84, 0), "y": 0.10, "p": [[3.44, -0.10], [3.55, 0.0], [6.72, 0.0], [6.88, -0.35]], "h": 0.06},
		{"d": 7.24, "u": 8.00, "s": Vector3(0.22, -1.04, 0), "y": 0.95, "p": [[7.24, -0.05], [7.32, 0.0], [7.84, 0.0], [8.00, -0.45]], "h": 0.05},
		{"d": 8.38, "u": 99.0, "s": P.s_toe(), "y": P.SR.y, "L": 0.19, "p": [[8.38, -0.80], [8.66, -1.16]]}]
	P.feet(d, X0, pt[1], sl, sr, t)
	var f := R.frames(d)
	var rk := {"p": P.KRIFLE.p, "x": P.KRIFLE.x, "z": P.KRIFLE.z}
	P.put_rifle(d, P.seq([[0.0, rk], [0.85, P.slung(f), 0.65], [8.70, rk, 0.85]], t))
	d["lgrip"] = 0.56
	# hands: worked out from where the magazines and the shell are now
	var a := P.into(X0, mag_a(t, d, f))
	var b := P.into(X0, mag_b(t, d, f))
	d["lh"] = P.seq([[0.0, P.lens_hand(f)], [0.75, P.at(f.chest, Vector3(0.30, -0.26, -0.02), Vector3(0.8, 0.1, -0.4), Vector3(0, -1, 0.2), 0.45), 0.55],
		[1.85, P.under(a, -1.0, 0.10), 0.62], 
		[6.98, P.at(f.chest, Vector3(0.32, -0.22, 0.02), Vector3(0.8, 0.1, -0.3), Vector3(0, -1, 0.2), 0.45), 0.40], [8.85, P.lens_hand(f), 0.75]], t)
	var hb := P.under(b, -1.0, -0.10)
	var rs := [[0.0, P.rr(d)], [T_TAKE - 0.08, hb, 0.72, Vector3(0.0, 0.03, 0.05)]]
	rs.append([3.42, P.at(f.chest, Vector3(0.24, 0.24, 0.02), Vector3(0.8, -0.3, -0.2), Vector3(0, 1, 0.2), 0.5), 0.42])
	for i in 3:
		var q: float = T_LOAD[i]
		var sh := P.into(X0, shell(t, i, d, f))
		var h := P.on(sh, Vector3(0.130, -0.062, -0.050), Vector3(0, 0.12, 1), Vector3(0, -1, 0.12), 0.75)
		rs.append([q - 0.52, h, 0.38, Vector3(0.02, 0.10, 0.02)])
	rs.append([6.56, P.under(a, -1.0, -0.02), 0.32])
	rs.append([8.10, P.rr(d), 0.52, Vector3(0.03, 0.02, 0.0)])
	d["rh"] = P.seq(rs, t)
	return d
static func spot_o(t: float) -> Dictionary:
	var g := []
	for i in 3:
		if t >= float(T_LOAD[i]) - 0.50:
			g.append([1.0, [3, 4, 0][i]])
	var y: float = P.V.path([[0.0, 0.05], [1.4, -0.7], [3.2, -1.6], [5.0, -1.0], [6.8, -1.5], [8.6, 0.0], [9.6, 0.2]], t)
	return {"t": t, "plate": false, "lens": 1.0 - P.ss(0.10, 0.50, t) + P.ss(8.75, 9.2, t), "radar": 1.0, "ryaw": y, "gone": g}

static func out_w(X0: Transform3D, i: Dictionary) -> Dictionary:
	return {"p": X0 * (i.p as Vector3), "x": X0.basis * (i.x as Vector3), "z": X0.basis * (i.z as Vector3)}
## In front of the chest, top open upward, noses to the left.
static func lap(f: Dictionary) -> Dictionary:
	var c: Dictionary = f.chest
	return {"p": B.bp(c, Vector3(0.375, -0.015, 0.180)), "x": B.bd(c, Vector3(0.10, -1, 0)), "z": Vector3(0.05, 0, 1)}
## Magazine A: empty in the gun, pulled, refilled in front of the chest, clipped to the thigh. World place.
static func mag_a(t: float, d: Dictionary, f: Dictionary) -> Dictionary:
	var h := heavy(t)
	var w := P.well(h.hr)
	var dn := w.duplicate()
	dn.p += Vector3(0.02, -0.03, -0.12)
	var lp := out_w(d.root, lap(f))
	for i in 3:
		lp.p += Vector3(0, 0, -0.020) * bump(t, T_LOAD[i], 0.08)
	var th := P.thigh_mag(h)
	var side := {"p": (w.p as Vector3) + Vector3(0.22, -0.34, -0.10), "x": Vector3(1, -0.2, 0.0), "z": Vector3(0, -0.15, 1)}
	var mid := {"p": (th.p as Vector3) + Vector3(0.22, -0.26, 0.20), "x": Vector3(0.2, 0, -1), "z": Vector3(1, 0, 0.2)}
	var pre := th.duplicate()
	pre.p += Vector3(0.03, -0.17, 0.10)
	return P.seq([[0.0, w], [T_PULL + 0.24, dn, 0.24], [2.70, side, 0.55], [3.60, lp, 0.80], [7.10, mid, 0.55], [T_CLIP - 0.14, pre, 0.36], [T_CLIP, th, 0.17]], t)
## Magazine B: the full spare from the thigh into the gun.
static func mag_b(t: float, _d: Dictionary, _f: Dictionary) -> Dictionary:
	var h := heavy(t)
	var th := P.thigh_mag(h)
	var off := th.duplicate()
	off.p += Vector3(0.05, -0.18, 0.06)
	var w := P.well(h.hr)
	var mid := {"p": (th.p as Vector3) + Vector3(0.20, -0.24, 0.16), "x": Vector3(0.2, 0, -1), "z": Vector3(1, 0, 0.2)}
	var ready := {"p": (w.p as Vector3) + Vector3(-0.10, -0.25, -0.09), "x": Vector3(1, -0.15, 0.10), "z": Vector3(0, -0.1, 1)}
	var low := {"p": (w.p as Vector3) + Vector3(0.0, 0.0, -0.10), "x": w.x, "z": w.z}
	return P.seq([[0.0, th], [T_TAKE + 0.24, off, 0.24], [1.62, mid, 0.42], [2.15, ready, 0.50], [2.78, low, 0.46], [T_IN, w, 0.20]], t)
static func shell(t: float, i: int, d: Dictionary, f: Dictionary) -> Dictionary:      # world place of shell i on its way from the rack into magazine A
	var q: float = T_LOAD[i]
	var c: Dictionary = f.chest
	var r := P.rack(c, 1.0, [3, 4, 0][i])
	var o := r.duplicate()
	o.p += B.bd(c, Vector3(0.06, 0.16, -0.06))
	var a := P.into(d.root, mag_a(t, d, f))
	var g := P.fr(a)
	var over := {"p": B.bp(g, Vector3(-0.205, 0, 0.065)), "x": a.x, "z": -(a.z as Vector3).cross(a.x)}
	var inn := {"p": B.bp(g, Vector3(-0.205, 0, -0.040)), "x": a.x, "z": over.z}
	return out_w(d.root, P.seq([[0.0, r], [q - 0.30, o, 0.20], [q - 0.10, over, 0.24], [q, inn, 0.10]], t))

static func props(S: Array, T: Dictionary, t: float) -> void:
	P.heavy(S, T, heavy(t), {"t": t, "spades": P.SPADE, "spw": 1.0, "mag": t < T_TAKE or t >= T_CLIP})
	var g := P.plate_at()
	B.rng.seed = 60
	P.plate(S, P.fr(g[0], T), 1.0, g[1])
	var s := spotter(t)
	P.spotter(S, T, s, spot_o(t))
	var f := R.frames(s)
	var n := 0
	for q: float in T_LOAD:
		n += 1 if t >= q else 0
	if t >= T_PULL and t < T_CLIP:
		P.magazine(S, T, mag_a(t, s, f), n)
	if t >= T_TAKE and t < T_IN:
		P.magazine(S, T, mag_b(t, s, f), 3)
	for i in 3:
		var q: float = T_LOAD[i]
		if t >= q - 0.50 and t < q:
			B.rng.seed = 72
			P.H.shell(P.M.part(S, 6), P.fr(shell(t, i, s, f), T))
	P.cases(S, T, t + T0, F.SHOTS, F.muzzle)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var w: Dictionary = P.well(heavy(t).hr)
	R.sparks(S, T, (w.p as Vector3) + Vector3(0.1, 0.06, 0.12), t - T_SLAM, 5, 1.0, Vector3(0.2, 1, 0.3), 0.22, 3)
