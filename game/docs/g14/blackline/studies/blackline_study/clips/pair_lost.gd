extends RefCounted
## Losing the heavy. Hit in the brace, it is turned to its right and goes down, its lights die, and the BG-60's stock drops to the ground with the barrel still on the plate.
## The spotter slings its rifle, gets behind the gun, lifts it level, the plate's rest runs down to its height, and it fires on alone.
const P = preload("../pairmove.gd")
const CO = preload("collapse.gd")
const R = P.R
const B = P.B
const H = P.H
const K = P.K
const M = R.M
const LEN := 12.4
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const SHOTS := [0.55, 8.55, 10.70]
const HITS := [1.30, 1.42, 1.58]
const T_LOW := 5.55      # the rest has run down
const YAW := 0.24        # the spotter's line of fire
const DOWN := 0.828      # pitch with the stock on the ground

static func info() -> Dictionary:
	return {"title": "Pair: heavy lost, spotter fights on", "len": LEN, "loop": false, "cw": 60, "ch": 58, "px": 0.44, "py": 0.62, "K": 17, "views": [0, 60]}
static func ground(_t: float) -> Vector2:
	return Vector2.ZERO
static func squad(_t: float) -> Array:
	return []
static func kick(t: float, i0 := 0, i1 := 3, tau := 0.12) -> float:
	var k := 0.0
	for i in range(i0, i1):
		var d: float = t - float(SHOTS[i])
		if d > 0.0 and d < 1.5:
			k += minf(1.0, d / 0.035) * exp(-maxf(0.0, d - 0.035) / tau)
	return k
static func recoil(t: float) -> float:
	var r := 0.0
	for i in 3:
		var d: float = t - float(SHOTS[i])
		if d >= 0.0:
			r = P.ss(0.0, 0.045, d) * (1.0 - (P.ss(0.09, 0.42, d) if i < 2 else 0.0)) * 0.20
	return r
static func rounds(t: float) -> int:
	return 3 - (1 if t > 0.6 else 0) - (1 if t > 8.6 else 0) - (1 if t > 10.75 else 0)

# ---------------------------------------------------------------- the gun, always lying on the plate's rest
static func ext(t: float) -> float:
	return (P.plate_at()[1] as float) * (1.0 - P.ss(4.75, T_LOW, t))
static func gun(t: float) -> Dictionary:
	var k0 := kick(t, 0, 1, 0.13)
	var k1 := kick(t, 1, 3, 0.17)
	var pit: float = 0.010 * k0
	if t > 1.46:      # nobody holds it: the stock falls, bounces once
		var d := t - 1.46
		pit += DOWN * minf(1.0, pow(d / 0.66, 2.0)) if d < 0.66 else DOWN - 0.05 * 4.0 * clampf((d - 0.66) / 0.20, 0.0, 1.0) * (1.0 - clampf((d - 0.66) / 0.20, 0.0, 1.0))
	pit *= 1.0 - (P.V.path([[3.55, 0.0], [3.85, 0.10], [4.60, 1.0]], t) as float)
	var yw: float = P.V.path([[1.46, 0.0], [2.12, -0.02], [3.6, -0.02], [4.7, YAW], [6.2, YAW], [6.9, YAW + 0.03], [7.6, YAW], [9.2, YAW], [9.9, YAW - 0.05], [12.4, YAW - 0.05]], t)
	yw += 0.0014 * sin(t * 1.9) * P.ss(5.6, 6.0, t)
	pit += (0.004 * sin(t * 1.3) * P.ss(5.6, 6.2, t) * (1.0 - P.ss(7.6, 8.2, t))) + 0.016 * k1
	var g := P.rest_gun(yw, pit, 0.050 * k0 + 0.075 * k1)
	g.p += Vector3(0, 0, ext(t) - (P.plate_at()[1] as float))
	return g
static func muzzle(t: float) -> Array:
	var g := gun(t)
	var F := P.fr(g)
	return [B.bp(F, Vector3(H.LEN, 0, 0)), g.x, B.bd(F, Y), B.bp(F, Vector3(0.78, 0.10, 0.02))]

# ---------------------------------------------------------------- the heavy goes down (Blackline size)
static func frame_b(F: Dictionary) -> Basis:
	return Basis(B.bd(F, X), B.bd(F, Y), B.bd(F, Z))
static var _s := {}
static func start() -> Dictionary:
	if _s.is_empty():
		var p := R.full(P.k_brace())
		p.merge({"fl": P.BL.s, "fr": Vector3(-0.66, 0.24, 0.19), "flyaw": P.BL.y, "fryaw": P.BR.y, "frpitch": -1.16}, true)
		P.eye_on(p, P.rest_gun(0.0, 0.0, 0.0))
		var f := R.frames(p)
		_s = {"p": p, "pB": frame_b(f.pelvis), "cB": frame_b(f.chest), "hB": frame_b(f.head), "flB": CO.bas(P.BL.y, 0.0), "frB": CO.bas(P.BR.y, -1.16)}
	return _s
static func hbody(t: float) -> Dictionary:
	var s := start()
	var p: Dictionary = (s.p as Dictionary).duplicate()
	if t < HITS[0]:
		var k := kick(t, 0, 1)
		p.pel += Vector3(-0.030 * k, 0.004 * k, -0.004 * k)
		p.cpitch += 0.05 * k
		p.cyaw += 0.03 * k
		return p
	var bas := CO.bas
	var a := CO.kick(t, HITS[0], 0.10)
	var b := CO.kick(t, HITS[1], 0.11)
	var c := CO.kick(t, HITS[2], 0.10)
	p.pel = R.curve([[1.30, p.pel], [1.48, Vector3(-0.100, 0.015, 0.560)], [1.72, Vector3(-0.170, 0.070, 0.525)], [2.30, Vector3(-0.560, 0.430, 0.268), "i"], [2.38, Vector3(-0.590, 0.450, 0.280), "o"], [2.50, Vector3(-0.600, 0.455, 0.262), "i"]], t)
	p.pel += Vector3(-0.018 * a - 0.014 * c, 0.008 * a + 0.014 * b, 0)
	p.pB = CO.cb([[1.30, s.pB], [1.74, bas.call(0.55, 0.02, 0.10)], [2.31, CO.lie(1.16, -0.06, 0.05), "i"], [2.50, CO.lie(1.20, 0.10, 0.0), "o"]], t)
	p.cB = CO.cb([[1.30, s.cB], [1.38, bas.call(0.62, -0.22, 0.02), "o"], [1.46, bas.call(0.58, -0.28, 0.02)], [1.54, bas.call(0.92, -0.05, 0.08), "o"], [1.76, bas.call(0.95, 0.06, 0.16)], [2.35, CO.lie(1.22, 0.02, 0.08), "i"], [2.44, CO.lie(1.24, 0.06, 0.12), "o"], [2.56, CO.lie(1.26, 0.18, 0.05), "i"]], t)
	p.hB = CO.cb([[1.30, s.hB], [1.38, bas.call(0.30, 0.18, 0.0), "o"], [1.46, bas.call(0.25, -0.05, 0.05)], [1.55, bas.call(0.75, 0.20, -0.10), "o"], [1.78, bas.call(0.80, 0.0, 0.15)], [2.36, CO.lie(1.20, 0.0, 0.30), "i"], [2.44, CO.lie(1.15, -0.10, -0.12), "i"], [2.53, CO.lie(1.18, -0.20, 0.05), "o"], [2.70, CO.lie(1.20, -0.42, -0.04), "s"]], t)
	p.hoff = R.curve([[1.30, p.hoff], [1.5, Vector3(-0.01, 0.01, 0.0)], [2.35, Vector3(0, 0, -0.02)], [2.48, Vector3(0, 0, -0.085), "i"]], t)
	# legs: the knee slides out from under it, the front foot is dragged back
	p.fr = R.curve([[1.70, Vector3(-0.66, 0.24, 0.19)], [2.32, Vector3(-0.42, -0.02, 0.085), "i"], [2.48, Vector3(-0.36, -0.06, 0.066), "o"]], t)
	p.frB = CO.cb([[1.60, s.frB], [2.34, CO.lie(0.95, 0.0, 0.0), "i"]], t)
	p.kr = R.curve(kr_keys(), t)
	p.fl = R.curve([[1.72, P.BL.s], [2.02, Vector3(0.28, -0.13, 0.05), "i"], [2.40, Vector3(0.04, 0.12, 0.10), "o"], [2.54, Vector3(0.02, 0.14, 0.075)]], t)
	p.flB = CO.cb([[1.70, s.flB], [2.40, CO.lie(0.85, 0.0, 0.10), "i"], [2.54, CO.lie(0.85, 0.0, 0.0)]], t)
	p.kl = R.curve([[1.60, p.kl], [2.40, Vector3(0.5, 0.75, 0.28), "i"]], t)
	return p
static var _kr := []
## Direction of the right knee through the fall, as smooth keys: from under the body to forward along the ground.
static func kr_keys() -> Array:
	if _kr.is_empty():
		_kr = [[1.70, (start().p.kr as Vector3).normalized()], [1.86, Vector3(0.93, -0.20, -0.30)], [1.96, Vector3(0.90, -0.35, 0.10)], [2.04, Vector3(0.85, -0.30, 0.45)], [2.12, Vector3(0.95, -0.10, 0.40)], [2.34, Vector3(0.95, 0.10, 0.12)]]
	return _kr
static func heavy(t: float) -> Dictionary:
	var p := hbody(t)
	var g := gun(t)
	p["hr"] = g
	p["railu"] = 0.0
	var f := R.frames(p)
	var hr := P.hr_r(g)
	var hl := P.hr_l(g)
	if t <= HITS[0]:
		p["rh"] = hr
		p["lh"] = hl
		return p
	# limp arms, a beat behind the body; first the left lets go, then the right
	var sr := B.bp(P.U.at(f.chest, Vector3(0, 0.062, 0.006)), Vector3(-0.005, 0.222, 0.300)) as Vector3
	var sl := B.bp(P.U.at(f.chest, Vector3(0, -0.062, 0.006)), Vector3(-0.005, -0.222, 0.300)) as Vector3
	var ro: Vector3 = R.curve([[1.50, Vector3(0.34, -0.02, -0.34)], [1.78, Vector3(0.20, 0.14, -0.50)], [2.05, Vector3(0.30, 0.16, -0.38)], [2.38, Vector3(0.26, 0.46, -0.10), "i"], [2.56, Vector3(0.22, 0.50, -0.10)]], t)
	var lo: Vector3 = R.curve([[1.34, Vector3(0.42, 0.06, -0.24)], [1.62, Vector3(0.40, -0.05, -0.36)], [1.95, Vector3(0.36, 0.10, -0.42)], [2.30, Vector3(0.24, 0.26, -0.40)], [2.52, Vector3(0.26, 0.38, -0.36), "i"], [2.62, Vector3(0.26, 0.38, -0.38), "o"]], t)
	var wr := sr + ro
	var wl := sl + lo
	wr.z = maxf(wr.z, 0.090)
	wl.z = maxf(wl.z, 0.075)
	var ir := {"p": wr, "x": R.curve([[1.50, Vector3(0.8, 0, -0.5)], [1.80, Vector3(0.4, 0.2, -0.85)], [2.40, Vector3(0.3, 0.95, -0.03)]], t), "z": R.curve([[1.80, Vector3(0.2, 1, 0.2)], [2.40, Vector3(0.7, -0.2, 0.6)]], t), "curl": 0.45}
	var il := {"p": wl, "x": R.curve([[1.34, Vector3(0.8, 0, -0.5)], [1.95, Vector3(0.6, 0.2, -0.75)], [2.52, Vector3(0.55, 0.80, -0.15)]], t), "z": R.curve([[1.34, Vector3(0.1, -1, 0)], [1.95, Vector3(0.2, -1, 0)], [2.52, Vector3(0.1, 0.1, 1)]], t), "curl": 0.45}
	p["rh"] = P.mixi(hr, ir, P.ss(1.52, 1.74, t))
	p["lh"] = P.mixi(hl, il, P.ss(1.40, 1.60, t))
	p["polel"] = R.curve([[1.35, p.polel], [1.7, Vector3(-0.4, -0.7, -0.6)], [2.5, Vector3(-0.3, -0.2, 0.8)]], t)
	p["poler"] = R.curve([[1.50, p.poler], [1.8, Vector3(-0.7, 0.6, -0.4)], [2.4, Vector3(-0.7, -0.2, 0.1)]], t)
	p["lit"] = R.curve([[1.30, 1.0], [1.32, 0.2], [1.38, 1.0], [1.42, 1.0], [1.44, 0.25], [1.50, 0.9], [1.58, 0.9], [1.60, 0.15], [1.70, 0.8], [2.30, 0.7], [2.33, 0.1], [2.42, 0.75], [2.60, 0.5], [2.64, 0.8], [3.60, 0.0]], t)
	return p
static func heavy_o(t: float) -> Dictionary:
	return {"t": t, "nogun": true, "spades": P.SPADE, "spw": 1.0 - P.ss(1.62, 2.10, t)}

# ---------------------------------------------------------------- the spotter
static func k_alone() -> Dictionary:      # low, both feet set, head in the big gun's sight
	return {"pel": Vector3(-0.11, 0, 0.700), "pyaw": 0.16, "ppitch": -0.24, "proll": 0.0, "cyaw": 0.32, "cpitch": -0.50, "croll": 0.0, "hyaw": 0.02, "hpitch": -0.16, "hroll": 0.12, "hoff": Vector3(0.045, 0.060, -0.050),
		"kr": Vector3(1.0, 0.18, -0.1), "kl": Vector3(1.0, -0.12, 0.1), "polel": Vector3(0.1, -0.45, -1.0), "poler": Vector3(-0.3, 0.8, -0.8)}
static var _a := {}
static func alone() -> Dictionary:      # where it must stand and how low, so that its eye is at the sight: {"root", "dz"}
	if _a.is_empty():
		var p := R.full(k_alone())
		var e := R.eye(p)
		var g := gun(6.0)
		var c := (B.bp(P.fr(g), H.EYE) as Vector3)
		var q := Basis(Z, YAW) * e
		_a = {"root": Vector3(c.x - q.x, c.y - q.y, 0), "dz": c.z - e.z}
	return _a
static func path(t: float) -> Array:
	var r: Vector3 = alone().root
	var p: Vector3 = P.V.path([[1.90, P.KNEEL], [2.55, Vector3(-0.10, -1.22, 0)], [3.20, r + Vector3(0.02, -0.12, 0)], [3.62, r + Vector3(0.20, 0.12, 0)], [3.92, r + Vector3(0.19, 0.11, 0)], [4.6, r]], t)
	var y: float = P.V.path([[1.35, 0.0], [1.75, 0.12], [2.45, 0.85], [3.10, 0.45], [3.60, YAW], [5.0, YAW]], t)
	return [p, y]
static func spotter(t: float) -> Dictionary:
	var pt := path(t)
	var e := P.k_kneel()
	var a := k_alone()
	a.pel.z += float(alone().dz)
	var ks := [[0.0, e], [1.34, e],
		[1.62, {"hyaw": 0.75, "hpitch": 0.06, "cyaw": 0.26, "cpitch": -0.12, "pel": Vector3(-0.05, 0, 0.555)}],
		[1.95, {"hyaw": 0.70, "hpitch": -0.10, "cyaw": 0.24, "cpitch": -0.20, "pel": Vector3(-0.02, 0, 0.620), "ppitch": -0.16, "kr": Vector3(1.0, 0.05, -0.35)}],
		[2.35, {"pel": Vector3(0.0, 0, 0.900), "ppitch": -0.18, "pyaw": 0.0, "cyaw": 0.05, "cpitch": -0.34, "hyaw": 0.05, "hpitch": -0.24, "kr": Vector3(1.0, 0.15, 0.0), "kl": Vector3(1.0, -0.12, 0.0), "polel": Vector3(-0.3, -1.0, -0.6), "poler": Vector3(-0.3, 1.0, -0.6)}],
		[3.15, {"pel": Vector3(-0.02, 0, 0.840), "ppitch": -0.24, "cyaw": 0.05, "cpitch": -0.50, "hpitch": -0.42}],
		[3.65, {"pel": Vector3(-0.05, 0, 0.590), "ppitch": -0.42, "pyaw": 0.08, "cyaw": 0.12, "cpitch": -0.86, "hyaw": 0.05, "hpitch": -0.48, "hoff": Vector3.ZERO}],
		[3.90, {"pel": Vector3(-0.06, 0, 0.580), "cpitch": -0.84}],
		[4.65, {"pel": (a.pel as Vector3) + Vector3(0.0, 0, 0.115), "ppitch": -0.18, "pyaw": 0.16, "cyaw": 0.32, "cpitch": -0.44, "croll": 0.0, "hyaw": 0.05, "hpitch": -0.10, "hroll": 0.0}],
		[5.0, {"hroll": 0.05}], [T_LOW + 0.05, a], [T_LOW + 0.30, {"pel": (a.pel as Vector3) + Vector3(0, 0, -0.004)}], [6.3, a]]
	var d := P.flow(ks, t)
	var k := kick(t, 1, 3, 0.16)
	var k2 := 0.0
	for i in [1, 2]:
		var q: float = t - float(SHOTS[i]) - 0.03
		if q > 0.0:
			k2 += minf(1.0, q / 0.07) * exp(-maxf(0.0, q - 0.07) / 0.26)
	d.pel += Vector3(-0.045 * k - 0.030 * k2, 0.006 * k, -0.012 * k2 + 0.0015 * sin(t * 2.2))
	d.cpitch += 0.085 * k + 0.04 * k2
	d.cyaw += 0.05 * k
	d.ppitch += 0.03 * k2
	# a light robot under a big gun: it breathes, resets the shoulder between shots
	d.pel += Vector3(-0.012, 0.0, 0.010) * (P.ss(9.15, 9.45, t) - P.ss(9.55, 9.95, t))
	var X0 := K.at(pt[0], pt[1])
	d["root"] = X0
	var r: Vector3 = alone().root
	var w := func(x: float, y: float) -> Vector3: return r + Basis(Z, YAW) * Vector3(x, y, 0)
	var pl := [{"d": -9.0, "u": 2.02, "s": P.SL.s, "y": P.SL.y, "p": [[1.80, 0.0], [2.02, -0.40]], "h": 0.07}, {"d": 2.36, "u": 2.76, "s": Vector3(-0.02, -1.36, 0), "y": 0.55, "p": [[2.36, 0.05], [2.44, 0.0], [2.58, 0.0], [2.76, -0.40]], "h": 0.07},
		{"d": 3.12, "u": 99.0, "s": w.call(0.28, -0.18), "y": YAW - 0.10, "p": [[3.12, 0.12], [3.24, 0.0]]}]
	var pr := [{"d": -9.0, "u": 1.98, "s": P.s_toe(), "y": P.SR.y, "L": 0.19, "p": [[1.72, -1.16], [1.98, -0.70]], "h": 0.05}, {"d": 2.02, "u": 2.40, "s": Vector3(-0.30, -1.10, 0), "y": 0.45, "p": [[2.02, -0.55], [2.12, -0.15], [2.22, -0.10], [2.40, -0.40]], "h": 0.06},
		{"d": 2.74, "u": 3.12, "s": Vector3(-0.42, -0.84, 0), "y": 0.75, "p": [[2.74, 0.0], [2.94, 0.0], [3.12, -0.35]], "h": 0.06}, {"d": 3.44, "u": 99.0, "s": w.call(-0.40, 0.15), "y": YAW + 0.45, "p": [[3.44, -0.20], [3.60, -0.32]]}]
	pr[0]["u"] = 1.80
	pr[0]["p"] = [[1.55, -1.16], [1.80, -0.80]]
	P.feet(d, X0, pt[1], pl, pr, t)
	d = R.full(d)
	var g := P.into(X0, gun(t))
	var aim := P.ss(5.10, T_LOW + 0.15, t)
	if aim > 0.0:
		d.hoff = (d.hoff as Vector3) + ((B.bp(P.fr(g), H.EYE) as Vector3) - R.eye(d)) * aim
	var f := R.frames(d)
	var rk := {"p": P.KRIFLE.p, "x": P.KRIFLE.x, "z": P.KRIFLE.z}
	P.put_rifle(d, P.seq([[0.0, rk], [2.60, P.slung(f), 0.65]], t))
	d["lgrip"] = 0.56
	# hands: right on the grip, left under the stock to lift, then on the front handle
	var gr := P.on(g, H.GR, Vector3(0.95, 0, -0.12), Vector3(0, 1, 0))
	var gl := P.on(g, H.GL, Vector3(0.95, 0, -0.12), Vector3(0, -1, 0))
	var free := P.at(f.chest, Vector3(0.30, -0.24, 0.0), Vector3(0.8, 0.1, -0.4), Vector3(0, -1, 0.2), 0.45)
	d["rh"] = P.seq([[0.0, P.rr(d)], [3.55, P.on(g, Vector3(0.480, 0.075, 0.020), Vector3(0.6, -0.5, -0.5), Vector3(0.2, 1, -0.1), 0.6), 0.60, Vector3(0, 0.03, 0.05)], [4.95, gr, 0.42, Vector3(0, 0.05, 0)]], t)
	d["lh"] = P.seq([[0.0, P.lens_hand(f)], [2.05, free, 0.45], [3.60, P.on(g, Vector3(0.800, -0.120, 0.030), Vector3(0.5, 0.4, -0.6), Vector3(0.1, -1, 0.1), 0.6), 0.60], [4.70, gl, 0.42, Vector3(0, -0.05, 0)]], t)
	return d
static func spot_o(t: float) -> Dictionary:
	return {"t": t, "plate": false, "lens": 1.0 - P.ss(1.55, 1.95, t), "radar": 1.0, "ryaw": P.V.path([[0.0, 0.1], [1.2, -0.3], [2.6, 0.2], [4.8, -0.5], [7.0, 0.5], [9.4, -0.4], [12.4, 0.3]], t)}

# ---------------------------------------------------------------- picture
static func extra(t: float) -> Dictionary:
	return {"butt": gun(t).p}
static func props(S: Array, T: Dictionary, t: float) -> void:
	P.heavy(S, T, heavy(t), heavy_o(t))
	B.lit = 1.0
	B.rng.seed = 52
	H.rifle(S, P.fr(gun(t), T), {"recoil": recoil(t), "handle": 0.0, "side": 1.0, "rounds": rounds(t)})
	var g: Array = P.plate_at()
	B.rng.seed = 60
	P.plate(S, P.fr(g[0], T), 1.0, ext(t))
	P.spotter(S, T, spotter(t), spot_o(t))
static func on(t: float, k: String, q: Vector3) -> Vector3:
	return B.bp(R.frames(heavy(t))[k], q) * P.KH
static func effects(S: Array, T: Dictionary, t: float) -> void:
	for i in 3:
		P.shot(S, T, t - float(SHOTS[i]), muzzle(float(SHOTS[i]) - 0.001), i)
	P.cases(S, T, t, SHOTS, muzzle)
	if t < HITS[0]:
		return
	var at := [on(HITS[0], "chest", Vector3(0.15, 0.10, 0.36)), on(HITS[1], "chest", Vector3(0.13, 0.17, 0.26)), on(HITS[2], "chest", Vector3(0.15, 0.02, 0.30))]
	for i in 3:
		R.sparks(S, T, at[i], t - float(HITS[i]), 16, 3.2, [Vector3(1, 0.1, 0.5), Vector3(0.7, 0.8, 0.5), Vector3(0.9, -0.3, 0.5)][i], 0.42, i + 1)
		R.flash(S, at[i], t - float(HITS[i]), 0.13, 0.07)
	if t > 2.3:
		R.sparks(S, T, on(2.42, "chest", Vector3(0.12, 0, 0.42)), t - 2.38, 10, 1.6, Vector3(0.2, 0.8, 0.8), 0.35, 6)
		CO.dust(S, Vector3(-0.72, 0.62, 0.02), t - 2.30, 0.32, Vector3(0, 0.1, 0), 0.8)
		CO.dust(S, Vector3(-1.35, 0.85, 0.02), t - 2.37, 0.28, Vector3(-0.1, 0.1, 0), 0.8)
	var b := gun(2.13)
	CO.dust(S, Vector3((b.p as Vector3).x, (b.p as Vector3).y, 0.02), t - 2.12, 0.14, Vector3(-0.05, 0, 0), 0.6)
	if t > 1.6:
		R.smoke(S, on(t, "chest", Vector3(0.12, 0.08, 0.30)), t, 0.065, 6.0, Color(0.30, 0.30, 0.32, 0.26 * R.ss(1.6, 2.4, t) * (1.0 - 0.6 * R.ss(6.0, 11.0, t))), 0.5, 1.6)
