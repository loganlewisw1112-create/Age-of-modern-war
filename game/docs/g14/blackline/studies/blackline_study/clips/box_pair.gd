extends RefCounted
## The heavy pair gets out: the spotter leads down the ramp, the heavy follows with half of its 60 mm gun in each hand, joins the halves, the spotter plants the shield plate, the heavy kneels behind it and fires one round.
const N := preload("../../atlas_blackline_trailer/boxpair.gd")
const V := N.V
const W := N.W
const P := N.P
const R := N.R
const K := N.K
const M = R.M
const KH := N.KH
const Z := Vector3(0, 0, 1)
const LEN := 15.4
const FP := Vector3(-17.2, 0, 0)      # where the heavy fires from, facing back
const HIPT := 9.10                     # the joined gun is on the hip rail
const TP := HIPT - 7.05                # clip time minus joining time
const T0 := HIPT - 3.05                # clip time minus firing time
const SHOT := T0 + 6.70
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: heavy pair gets out and fires", "len": LEN, "loop": false, "cw": 236, "ch": 150, "px": 0.5, "py": 0.66, "K": 8, "views": [315, 160]}
static func ground(t: float) -> Vector2:
	return Vector2(lerpf(-10.6, -14.8, V.ss(1.0, 6.5, t)), 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func squad(_t: float) -> Array:
	return []
const HW := [[-4.0, Vector3(-0.3, -0.15, 0)], [0.0, Vector3(-6.4, -0.15, 0)], [1.15, Vector3(-8.2, -0.12, 0)], [4.10, Vector3(-12.8, -0.05, 0)], [6.45, Vector3(-17.0, 0, 0)], [6.90, Vector3(-17.2, 0, 0)]]
const SW := [[-4.0, Vector3(-2.6, 0.35, 0)], [0.0, Vector3(-8.6, 0.35, 0)], [2.75, Vector3(-12.9, 0.55, 0)], [5.3, Vector3(-16.45, 1.42, 0)], [5.7, Vector3(-16.58, 1.42, 0)]]
static func hway(t: float) -> Array:
	return [P.V.path(HW, t), PI]
static func sway(t: float) -> Array:
	return [P.V.path(SW, t), PI]
static var hs: Dictionary = {}
static var ss_: Dictionary = {}
static func setup() -> void:
	if not hs.is_empty():
		return
	var a := hway(-3.0)[0] as Vector3
	a.z = N.floor_at(a.x, a.y)
	hs = N.steps(hway, -2.8, 6.25, 0.47, -1.0, N.stood(a, PI, Vector3(0.2, -0.17, 0), Vector3(-0.3, 0.17, 0), -0.05, 0.1), 0.18)
	N.finish(hs, N.stood(FP, PI, P.CL.s * KH, P.CR.s * KH, P.CL.y, P.CR.y))
	var b := sway(-3.0)[0] as Vector3
	b.z = N.floor_at(b.x, b.y)
	ss_ = N.steps(sway, -2.8, 5.2, 0.40, 1.0, N.stood(b, PI, Vector3(0.2, -0.12, 0), Vector3(-0.3, 0.12, 0), -0.05, 0.1), 0.115)
	N.finish(ss_, N.stood(FP, PI, N.START + Vector3(0.09, -0.175, 0), N.START + Vector3(-0.09, 0.175, 0), -0.17, 0.35))
static func hkeys(t: float) -> Dictionary:      # joining: approved keys
	var J := N.T_JOIN
	return P.flow([[0.0, N.STAND_H], [4.40, N.STAND_H], [4.95, {"pel": Vector3(-0.02, 0, 1.01), "ppitch": -0.14, "cpitch": -0.26, "cyaw": 0.0, "hyaw": 0.0, "hpitch": -0.30}],
		[5.35, {"pel": Vector3(-0.05, 0.01, 0.985), "ppitch": -0.18, "cpitch": -0.34, "cyaw": 0.06, "hpitch": -0.34}],
		[J - 0.28, {"pel": Vector3(-0.03, 0, 1.03), "cpitch": -0.18, "cyaw": 0.12, "hpitch": -0.06}],
		[J, {"pel": Vector3(-0.03, 0, 1.00), "cpitch": -0.28, "hpitch": -0.22}],
		[J + 0.45, {"cyaw": 0.36, "cpitch": -0.24}],
		[N.T_HIP, {"pel": Vector3(-0.03, 0, 1.02), "ppitch": -0.10, "cyaw": 0.56, "cpitch": -0.16, "hyaw": -0.10, "hpitch": -0.10}]], t)
static func carry(t: float) -> Dictionary:      # walking down with both halves, then joining them
	var tp := minf(t - TP, N.T_HIP)
	var x: Vector3 = hway(t)[0]
	var w := 1.0 - P.ss(6.2, 6.8, t)
	var sl := N.W.ride(Vector2(x.x, x.y), {}).y
	var d := hkeys(tp)
	d["hyaw"] = float(d.hyaw) + w * 0.30 * sin(t * 1.3)
	N.add_gait(d, hs, t, w, -sl)
	d.pel.z -= 0.030 * w + 0.05 * absf(sl)
	var X0 := K.at(Vector3(x.x, x.y, N.ride(x.x, x.y)), PI)
	d["root"] = X0
	N.put_feet(d, X0, PI, hs, t, KH)
	W.Q.legs(d, 1.005)
	d.erase("pins")
	d["rifle"] = false
	d["railu"] = 0.0
	d = R.full(d)
	var f := R.frames(d)
	var c := N.carried(d, f)
	c[1].p.z += 0.045
	var up := {"p": Vector3(0.46, 0.05, 0.02), "x": Vector3(0, 0, 1), "z": Vector3(-1, 0, 0)}
	var over_ := {"p": Vector3(0.46, 0.05, 0.36), "x": Vector3(0, 0, 1), "z": Vector3(-1, 0, 0)}
	var J := N.T_JOIN
	var gun := N.swing(P.seq([[0.0, c[0]], [5.30, up, 0.60, Vector3(0.10, 0, 0.10)]], tp), P.rail(d, 0.0), P.ss(J + 0.12, N.T_HIP, tp))
	var bar := P.seq([[0.0, c[1]], [5.84, over_, 0.80, Vector3(0.0, -0.10, 0.05)], [J, up, 0.24]], tp)
	d["hr"] = gun
	d["_bar"] = bar
	d["gun"] = {"recoil": 0.0, "handle": 1.0, "only": "body" if tp < J else ""}
	if tp >= J:
		bar = gun
	var k := 1.0 / KH
	var hb := P.on(bar, Vector3(1.52, -0.070, 0.02), Vector3(0.0, 0.15, -0.95), Vector3(0, -1, 0), 1.0, k)
	var side := P.on(gun, Vector3(1.38, 0.085, 0.02), Vector3(0.0, -0.15, -0.95), Vector3(0, 1, 0), 1.0, k)
	d["rh"] = P.seq([[0.0, N.top_hold(gun, 1.185, 1.0, 0.262)], [5.45, side, 0.45], [6.66, P.on(gun, Vector3(0.95, 0.085, 0.0), Vector3(0.35, -0.10, -0.90), Vector3(0, 1, 0), 1.0, k), 0.34], [N.T_HIP + 0.04, P.hr_r(gun), 0.34, Vector3(0, 0.05, 0)]], t - TP)
	d["lh"] = P.seq([[0.0, N.top_hold(bar, 1.72, -1.0, 0.085)], [5.60, hb, 0.55], [6.62, P.on(bar, Vector3(1.05, -0.085, 0.0), Vector3(0.3, 0.10, -0.90), Vector3(0, -1, 0), 1.0, k), 0.34], [N.T_HIP, P.hr_l(gun), 0.36, Vector3(0, -0.05, 0)]], t - TP)
	return d
static func heavy(t: float) -> Array:      # [pose, options]
	setup()
	var tau := t - T0
	if t < HIPT:
		return [carry(t), {"t": t, "out": 0.0, "jaw": 0.0}]
	var b := N.fire_heavy(tau)
	b["root"] = K.at(FP, PI)
	var o := N.fire_heavy_o(tau)
	var w := P.ss(HIPT, HIPT + 0.40, t)
	if w < 1.0:
		var own := b
		b = N.mix(carry(t), b, w)
		for k: String in ["fl", "fr", "flyaw", "fryaw", "flpitch", "frpitch", "cl", "cr", "pins"]:      # the feet are already its own
			b.erase(k)
			if own.has(k):
				b[k] = own[k]
		b.erase("_bar")
		o["jaw"] = w
	return [b, o]
static func spotter(t: float) -> Array:
	setup()
	var tau := t - T0
	if tau >= 0.0:
		var s := N.fire_spotter(tau)
		s["root"] = K.at(FP, PI) * (s.root as Transform3D)
		return [s, N.fire_spot_o(tau)]
	var x: Vector3 = sway(t)[0]
	var w := 1.0 - P.ss(4.9, 5.6, t)
	var sl := N.W.ride(Vector2(x.x, x.y), {}).y
	var look := 0.40 * sin(t * 1.55 + 0.4) * w
	var d := N.spot_walk(ss_, t, w, P.k_stand(), look, -sl)
	d.pel.z -= 0.05 * absf(sl)
	var X0 := K.at(Vector3(x.x, x.y, N.ride(x.x, x.y)), PI + 0.05 * (1.0 - w))
	d["root"] = X0
	N.put_feet(d, X0, PI + 0.05 * (1.0 - w), ss_, t, 1.0)
	W.Q.legs(d, 1.005)
	d.erase("pins")
	P.put_rifle(d, P.ready_rifle(d))
	d["lgrip"] = 0.56 - 0.045 * w
	d["lh"] = P.rl(d)
	d["rh"] = P.rr(d)
	return [d, {"t": t, "plate": true, "lens": 0.0, "radar": 0.0}]
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func props(S: Array, T: Dictionary, t: float) -> void:
	V.rig(S, tab(), 0.0, ground(t), [0.0, 0.0, 0.0, 0.0, 0.0], {"ramp": 1.0, "light": "off", "clamp": 0.0, "clamp2": 0.0})
	var n := S.size()
	var h := heavy(t)
	P.heavy(S, T, h[0], h[1])
	if h[0].has("_bar") and t - TP < N.T_JOIN:
		N.half(S, T, h[0]._bar, "barrel", h[0].root)
	var s := spotter(t)
	P.spotter(S, T, s[0], s[1])
	var tau := t - T0
	if tau >= N.T_FREE:
		var a := S.size()
		N.B.rng.seed = 60
		P.plate(S, P.fr(N.plate_item(tau, N.fire_spotter(tau)), T), P.ss(N.T_DOWN - 0.10, N.T_OPEN, tau), (P.plate_at()[1] as float) * P.ss(2.45, 2.95, tau))
		R._move(S, a, S.size(), K.at(FP, PI))
	R._move(S, n, S.size(), shift(t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var tau := t - T0
	var n := S.size()
	if tau > 1.0:
		R.dust(S, Vector3((P.plate_at()[0].p as Vector3).x - 0.1, -0.2, 0.02), tau - N.T_DOWN, 0.22, Vector3.ZERO, 0.7)
		R.dust(S, Vector3(-0.35, 0.28, 0), tau - 4.2, 0.13, Vector3.ZERO, 0.5)
		P.shot(S, T, tau - float(N.SHOTS[0]), N.muzzle(float(N.SHOTS[0]) - 0.001), 0)
		P.cases(S, T, tau, N.SHOTS, N.muzzle)
	R._move(S, n, S.size(), K.at(FP, PI))
	setup()
	for k: String in ["l", "r"]:
		for q: Dictionary in hs[k]:
			if float(q.d) > 0.0 and (q.s as Vector3).x < W.XT:
				R.dust(S, q.s, t - float(q.d), 0.16, Vector3(0, 0, 0.02), 0.6)
	R._move(S, n, S.size(), shift(t))
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	N.check(func(t: float) -> Array: return heavy(t), func(t: float) -> Array: return spotter(t), LEN, int(q[0]), int(q[1]))
