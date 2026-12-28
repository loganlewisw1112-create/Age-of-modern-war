extends RefCounted
## Inside view of the heavy pair: both kneel in their docks up front, the clamps let go, they stand up, walk down the empty bay, the heavy takes one half of its gun off each wall, and they go out over the ramp.
const N := preload("../../atlas_blackline_trailer/boxpair.gd")
const X := N.X
const V := N.V
const W := N.W
const P := N.P
const R := N.R
const K := N.K
const M = R.M
const KH := N.KH
const Z := Vector3(0, 0, 1)
const LEN := 17.0
const T0 := 1.5                        # clamps are open
const LG := 0.24
const G1 := 9.55                       # right hand on the body half
const G2 := 11.75                      # left hand on the barrel
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: heavy pair leaves its docks", "len": LEN, "loop": false, "cw": 216, "ch": 140, "px": 0.5, "py": 0.72, "K": 8, "views": [315, 340]}
static func ground(t: float) -> Vector2:
	return Vector2(P.V.path([[0.0, 3.6], [2.6, 3.4], [8.6, -4.9], [13.0, -6.2], [17.0, -9.6]], t), 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func squad(_t: float) -> Array:
	return []
static func hway(t: float) -> Array:
	return [P.V.path([[T0 + 0.35, Vector3(X.HD.x, X.HD.y, 0)], [2.75, Vector3(5.35, -0.72, 0)], [3.6, Vector3(4.1, -0.32, 0)], [5.0, Vector3(1.9, -0.20, 0)], [7.8, Vector3(-4.6, -0.25, 0)], [9.15, Vector3(-7.38, -0.70, 0)], [9.45, Vector3(-7.50, -0.95, 0)],
		[10.25, Vector3(-7.50, -0.95, 0)], [11.35, Vector3(-7.52, 0.97, 0)], [12.55, Vector3(-7.52, 0.97, 0)], [13.7, Vector3(-8.5, 0.15, 0)], [16.0, Vector3(-11.7, 0.0, 0)], [18.0, Vector3(-14.7, 0, 0)]], t), PI]
static func sway(t: float) -> Array:
	return [P.V.path([[T0 + 0.05, Vector3(X.SD.x, X.SD.y, 0)], [2.3, Vector3(5.2, 0.75, 0)], [3.1, Vector3(3.9, 0.36, 0)], [4.6, Vector3(1.0, 0.25, 0)], [6.9, Vector3(-4.4, 0.20, 0)], [8.6, Vector3(-8.0, -0.02, 0)], [10.6, Vector3(-12.2, -0.3, 0)], [12.0, Vector3(-15.0, -0.9, 0)], [13.0, Vector3(-16.4, -1.3, 0)], [18.0, Vector3(-16.4, -1.3, 0)]], t), PI]
static var hs: Dictionary = {}
static var ss_: Dictionary = {}
static func setup() -> void:
	if hs.is_empty():
		hs = legs_h()
		ss_ = N.steps(sway, T0 + 0.30, 12.8, 0.40, 1.0, N.knelt(N.kneel_s(), K.at(X.SD, PI), PI, 1.0), 0.115)
## The heavy walks in three stretches: to the left wall, across to the right wall, out.
static func legs_h() -> Dictionary:
	var a := N.steps(hway, T0 + 0.50, 9.05, 0.50, 1.0, N.knelt(N.kneel_h(), K.at(X.HD, PI), PI, KH), 0.18)
	var b := N.steps(hway, 10.20, 11.10, 0.42, 1.0, tail(a), 0.18, 0.55)
	var c := N.steps(hway, 12.30, 16.6, 0.48, -1.0, tail(b), 0.18)
	return {"l": join(join(a.l, b.l), c.l), "r": join(join(a.r, b.r), c.r)}
static func tail(a: Dictionary) -> Dictionary:
	var o := {}
	for k: String in ["l", "r"]:
		var q: Dictionary = a[k][-1]
		o[k] = {"s": q.s, "y": q.y, "a": q.a}
	return o
static func join(a: Array, b: Array) -> Array:      # last spell of a is the first of b
	var q: Dictionary = (a[-1] as Dictionary).duplicate()
	q["u"] = b[0].u
	q["h"] = b[0].get("h", 0.075)
	q["p"] = (q.p as Array) + (b[0].p as Array).slice(1)
	return a.slice(0, -1) + [q] + b.slice(1)
static func walking(ks: Array, t: float) -> float:
	return P.V.path(ks, t)
static func heavy(t: float) -> Array:
	setup()
	var kn := N.kneel_h()
	var o := {"t": t, "out": 0.0, "jaw": 0.0}
	var x: Vector3 = hway(t)[0]
	var kk := N.keys_of(kn)
	var d := P.flow([[0.0, kk], [T0, kk], [T0 + 0.48, {"pel": Vector3(0.04, 0.0, 0.70), "ppitch": -0.42, "cpitch": -0.72, "hpitch": -0.02, "kr": Vector3(1.0, 0.12, -0.1)}], [T0 + 1.15, N.STAND_H],
		[G1 - 0.75, N.STAND_H], [G1, {"cyaw": -0.28, "hyaw": -0.75, "hpitch": -0.05, "croll": -0.08}], [G1 + 0.55, {"cyaw": -0.20, "hyaw": -0.35}], [10.75, {"cyaw": 0.05, "hyaw": 0.35, "croll": 0.0}],
		[G2 - 0.55, {"pel": N.STAND_H.pel}], [G2, {"pel": Vector3(-0.04, -0.03, 0.80), "ppitch": -0.24, "cyaw": 0.30, "hyaw": 0.60, "cpitch": -0.42, "hpitch": -0.20, "croll": 0.03}], [G2 + 0.30, {"pel": Vector3(-0.04, -0.03, 0.80)}], [G2 + 0.75, {"pel": Vector3(-0.03, 0, 0.99), "ppitch": -0.12, "cyaw": 0.15, "hyaw": 0.20, "cpitch": -0.18}], [13.0, N.STAND_H]], t)
	var w := walking([[T0 + 0.7, 0.0], [T0 + 1.4, 1.0], [8.7, 1.0], [9.35, 0.0], [10.2, 0.0], [10.5, 0.5], [10.9, 0.5], [11.3, 0.0], [12.3, 0.0], [12.9, 1.0]], t)
	var sl := W.ride(Vector2(x.x, x.y), {}).y
	N.add_gait(d, hs, t, w, -sl)
	d.pel.z -= 0.030 * w + 0.05 * absf(sl)
	d.hyaw += 0.22 * sin(t * 1.2) * w
	var X0 := K.at(Vector3(x.x, x.y, N.ride(x.x, x.y)), PI)
	d["root"] = X0
	N.put_feet(d, X0, PI, hs, t, KH)
	d.erase("pins")
	W.Q.legs(d, 1.005)
	d["rifle"] = false
	d["railu"] = 0.0
	d = R.full(d)
	d["hr"] = P.rail(d, 0.0)
	var f := R.frames(d)
	var c := N.carried(d, f)
	c[1].p.z += 0.045
	var wall := N.wall_items()
	var body := P.seq([[0.0, P.into(X0, wall[0])], [G1 + 0.28, P.into(X0, (wall[0] as Dictionary).merged({"p": X.GB + Vector3(0.10, 0.10, 0.10)}, true)), 0.24]], t)
	body = turn_in(body, c[0], P.ss(G1 + 0.30, G1 + 1.15, t), Vector3(1.185, 0, 0.262), Vector3(1.185, 0, 0.262))
	var bar := P.seq([[0.0, P.into(X0, wall[1])], [G2 + 0.28, P.into(X0, (wall[1] as Dictionary).merged({"p": (wall[1].p as Vector3) + Vector3(0.10, -0.10, 0.10)}, true)), 0.24]], t)
	bar = turn_in(bar, c[1], P.ss(G2 + 0.30, G2 + 1.15, t), Vector3(2.02, 0, -0.085), Vector3(1.72, 0, 0.085))
	d["_body"] = body
	d["_bar"] = bar
	var k := 1.0 / KH
	var fold: Dictionary = kn.rh
	var lo_r := P.hang(d, f, 1.0, 0.10 + 0.10 * w * sin(TAU * (N.phase(hs, t) + 0.5)))
	var lo_l := P.hang(d, f, -1.0, 0.10 + 0.10 * w * sin(TAU * N.phase(hs, t)))
	var ris := 0.045 * P.ss(T0, T0 + 0.6, t) * (1.0 - P.ss(T0 + 1.2, T0 + 2.0, t))      # elbows bent while it gets up
	lo_r.p.z += ris
	lo_l.p.z += ris
	var on_wall := P.on(bar, Vector3(2.02, 0.0, -0.085), Vector3(0.05, 0.93, 0.35), Vector3(0, 0.35, -0.93), 1.0, k)
	d["rh"] = P.seq([[0.0, fold], [T0 + 1.2, lo_r, 0.8], [G1, P.on(body, Vector3(1.185, 0.0, 0.262), Vector3(0.05, 0.93, -0.35), Vector3(0, 0.35, 0.93), 1.0, k), 0.70, Vector3(0.08, 0, 0.05)], [G1 + 1.05, N.top_hold(body, 1.185, 1.0, 0.262), 0.70]], t)
	d["lh"] = P.seq([[0.0, kn.lh], [T0 + 1.2, lo_l, 0.8], [G2, on_wall, 0.70, Vector3(0.08, 0, 0.05)], [G2 + 1.05, N.top_hold(bar, 1.72, -1.0, 0.085), 0.70]], t)
	o["nogun"] = true
	return [d, o]
## From the wall into the hang: turns about the place where the hand holds it (ca on the wall, cb at its side).
static func turn_in(a: Dictionary, b: Dictionary, w: float, ca: Vector3, cb: Vector3) -> Dictionary:
	if w <= 0.0 or w >= 1.0:
		return a if w <= 0.0 else b
	var o := P.mixi(a, b, w)
	var m := (N.B.bp(P.fr(a), ca) as Vector3).lerp(N.B.bp(P.fr(b), cb), w) + Vector3(0.12, 0, 0.0) * sin(PI * w)
	o.p = Vector3.ZERO
	o.p = m - (N.B.bp(P.fr(o), ca.lerp(cb, w)) as Vector3)
	return o
static func spotter(t: float) -> Array:
	setup()
	var kn := N.kneel_s()
	var x: Vector3 = sway(t)[0]
	var kk := N.keys_of(kn)
	var base := P.flow([[0.0, kk], [T0 - 0.2, kk], [T0 + 0.25, {"pel": Vector3(0.03, 0.0, 0.70), "ppitch": -0.36, "cpitch": -0.60, "kr": Vector3(1.0, 0.10, -0.1)}], [T0 + 0.90, P.k_stand()]], t)
	var w := walking([[T0 + 0.4, 0.0], [T0 + 1.0, 1.0], [12.0, 1.0], [12.9, 0.0]], t)
	var sl := W.ride(Vector2(x.x, x.y), {}).y
	var d := N.spot_walk(ss_, t, w, base, 0.36 * sin(t * 1.55 + 0.4) * w, -sl)
	d.pel.z -= 0.05 * absf(sl)
	var X0 := K.at(Vector3(x.x, x.y, N.ride(x.x, x.y)), PI)
	d["root"] = X0
	N.put_feet(d, X0, PI, ss_, t, 1.0)
	d.erase("pins")
	W.Q.legs(d, 1.005)
	P.put_rifle(d, P.seq([[0.0, P.item(kn.rp, kn.rd, kn.ru)], [T0 + 0.9, P.ready_rifle(d), 0.9]], t))
	d["lgrip"] = lerpf(LG, 0.56 - 0.045 * w, P.ss(T0 + 0.2, T0 + 0.9, t))
	d["lh"] = P.rl(d)
	d["rh"] = P.rr(d)
	return [d, {"t": t, "plate": true}]
static func shift(t: float) -> Transform3D:
	var g := ground(t)
	return Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
static func props(S: Array, T: Dictionary, t: float) -> void:
	var F: Array = V.rig(S, tab(), 0.0, ground(t), [0.0, 0.0, 0.0, 0.0, 0.0], {"cut": {"near": 1.0}, "ramp": 1.0, "light": "off", "clamp": 0.0, "clamp2": 1.0 - V.ss(T0 - 0.65, T0 - 0.15, t)})
	V.stuff(S, F[0], 1.0, 0, [-1.0], false)
	var n := S.size()
	var h := heavy(t)
	P.heavy(S, T, h[0], h[1])
	N.half(S, T, h[0]._body, "body", h[0].root)
	N.half(S, T, h[0]._bar, "barrel", h[0].root)
	var s := spotter(t)
	P.spotter(S, T, s[0], s[1])
	R._move(S, n, S.size(), shift(t))
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	N.check(func(t: float) -> Array: return heavy(t), func(t: float) -> Array: return spotter(t), LEN, int(q[0]), int(q[1]))
