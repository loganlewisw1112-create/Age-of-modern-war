extends RefCounted
## The heavy and its spotter around the Atlas box trailer: out of their docks, along the walkway, gun halves off the walls, down the ramp, gun joined, one shot. The trailer stands at 0, 0.
## Joining is the approved motion from the Mastodon's unloading, firing the approved pair clip with one round. The models are only called.
const P = preload("../blackline_study/pairmove.gd")
const X = preload("trailer.gd")
const W = preload("boxwalk.gd")
const V = preload("boxmove.gd")
const R = P.R
const B = P.B
const H = P.H
const U = P.U
const K = P.K
const M = R.M
const KH := P.KH
const Z := Vector3(0, 0, 1)

# ================================================================ walking on the trailer's floor, ramp and the ground
static func floor_at(x: float, y: float) -> float:
	return W.surf(x, y, {}).x
static func lean_at(x: float, y: float) -> float:
	return atan(W.surf(x, y, {}).y)
## Steps along way(t) -> [ground point, yaw]: from t0, one touchdown every dt, side by side at the end. first = -1 the left foot goes first. a0 = {"l": spell, "r": spell} it starts from. Returns {"l": [...], "r": [...], "end": t}.
static func steps(way: Callable, t0: float, t1: float, dt: float, first: float, a0: Dictionary, half: float, duty := 0.60) -> Dictionary:
	var n := maxi(2, int(round((t1 - t0) / dt)))
	dt = (t1 - t0) / n
	var sw := 2.0 * dt * (1.0 - duty)
	var td := {"l": [], "r": []}
	var s := first
	for i in n + 1:
		(td["l" if s < 0.0 else "r"] as Array).append(t0 + dt * (i + 0.75))
		s = -s
	var o := {"end": t0 + dt * (n + 0.75)}
	for k: String in ["l", "r"]:
		var e := -1.0 if k == "l" else 1.0
		var L: Array = []
		var q: Dictionary = (a0[k] as Dictionary).duplicate()
		q["d"] = -9.0
		for i in (td[k] as Array).size():
			var h: float = td[k][i]
			var u: float = h - sw
			var a: float = q.get("a", 0.0)
			q["u"] = u
			if float(q.d) < -5.0:
				q["p"] = [[-9.0, a], [u - 0.14, a], [u, minf(a, -0.35) - 0.10 if a > -0.8 else a + 0.12]]
			else:
				q["p"] = [[float(q.d), a + 0.17], [float(q.d) + 0.10, a], [maxf(u - 0.20, float(q.d) + 0.12), a], [u, a - 0.48]]
			L.append(q)
			var last := i == (td[k] as Array).size() - 1
			var mid := h + (0.0 if last else dt * duty)
			var w: Array = way.call(minf(mid, t1 + dt * 2.0))
			var yw: float = w[1]
			var c: Vector3 = (w[0] as Vector3) + Vector3(-sin(yw), cos(yw), 0) * e * half
			for edge: float in [W.XE, W.XT]:      # the sole never lies across the hinge or the ramp's tip
				if absf(c.y) < W.YR and absf(c.x - edge) < 0.17:
					c.x = edge + (0.18 if c.x > edge else -0.18)
			var up := float(q.s.z)
			c.z = floor_at(c.x, c.y)
			(L[-1] as Dictionary)["h"] = 0.075 + (0.05 if absf(c.z - up) > 0.05 else 0.0)
			q = {"d": h, "s": c, "y": yw + e * 0.09, "a": lean_at(c.x, c.y) * cos(yw)}
		q["u"] = 99.0
		q["p"] = [[float(q.d), float(q.a) + 0.15], [float(q.d) + 0.12, float(q.a)]]
		L.append(q)
		o[k] = L
	return o
## Height the hips ride at.
static func ride(x: float, y: float) -> float:
	return W.ride(Vector2(x, y), {}).x
static func phase(st: Dictionary, t: float) -> float:      # 0 = the left heel comes down, runs on evenly between touchdowns
	var L: Array = st.l
	for i in range(1, L.size()):
		if t < float(L[i].d):
			var a: float = L[i - 1].d if i > 1 else float(L[i].d) - (float(L[mini(i + 1, L.size() - 1)].d) - float(L[i].d) if L.size() > 2 else 1.0)
			return clampf((t - a) / (float(L[i].d) - a), 0.0, 1.0)
	return 0.0
## Way through points at given times: [[t, Vector2], ...]; it looks where it goes, y0 / y1 = heading at both ends.
static func way(ks: Array, y0: float, y1: float, t: float) -> Array:
	var q: Vector3 = P.V.path(ks, t)
	var a: float = ks[0][0]
	var b: float = ks[-1][0]
	return [q, lerp_angle(y0, y1, P.ss(a, b, t)) if absf(y0 - y1) > 0.001 else y0]
static func gait_body(p: float, w: float, z: float, slope: float) -> Dictionary:      # hips and chest of a walking heavy; w = how much of a stride it takes
	var side := sin(TAU * (p - 0.07))
	var up := cos(2.0 * TAU * (p - 0.31))
	return {"pel": Vector3(0.0, -0.030 * side * w, z + 0.013 * up * w), "pyaw": 0.085 * cos(TAU * (p - 0.02)) * w, "ppitch": -0.13 * w - 0.02 + 0.10 * slope, "proll": 0.040 * sin(TAU * (p - 0.02)) * w,
		"cyaw": -0.045 * cos(TAU * (p - 0.07)) * w, "cpitch": -0.10 - 0.10 * w + 0.20 * slope, "croll": -0.020 * sin(TAU * (p - 0.10)) * w}

# ================================================================ joining the gun: approved keys, from the moment it stands with a half in each hand
const T_JOIN := 6.15
const T_HIP := 7.05
const T_BACK := 8.05
static func top_hold(g: Dictionary, x: float, s: float, up: float) -> Dictionary:      # palm over the top, carried like a case
	return P.on(g, Vector3(x, 0.0, up), Vector3(0.05, -0.93 * s, -0.35), Vector3(0, -0.35 * s, 0.93), 1.0, 1.0 / KH)
static func swing(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0 or w >= 1.0:
		return a if w <= 0.0 else b
	var c := Vector3(0.86, 0, 0)
	var o := P.mixi(a, b, w)
	var m := B.bp(P.fr(a), c).lerp(B.bp(P.fr(b), c), w) + Vector3(0.02, 0.03, 0.30) * sin(PI * pow(w, 0.75))
	o.p = Vector3.ZERO
	o.p = m - B.bp(P.fr(o), c)
	return o

# ================================================================ approved firing clip, one round, heavy at the origin facing x
const SHOTS := [6.70]
const START := Vector3(-0.62, -1.42, 0)      # the spotter at first
const PLANT := Vector3(0.86, -0.36, 0)       # where it stands to plant the plate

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
	for i in SHOTS.size():
		var d: float = t - float(SHOTS[i])
		if d >= 0.0:
			r = P.ss(0.0, 0.045, d) * (1.0 - (P.ss(0.09, 0.42, d) if i < 9 else 0.0)) * 0.20
	return r
static func rounds(t: float) -> int:
	var n := 3
	for q: float in SHOTS:
		if t >= q + 0.05:
			n -= 1
	return n
const AIMY := [[4.55, 0.030], [5.1, 0.034], [5.75, 0.030], [6.15, 0.0], [7.35, 0.0], [14.0, 0.0]]
const AIMP := [[4.55, -0.012], [5.1, 0.004], [6.15, 0.0], [7.35, 0.002], [14.0, 0.002]]
static func laid(t: float) -> Dictionary:
	var k := kick(t, 0.13)
	return P.rest_gun(P.V.path(AIMY, t) + 0.0012 * sin(t * 1.9), P.V.path(AIMP, t) + 0.010 * k + 0.0010 * sin(t * 2.6), 0.050 * k)

static func fire_heavy(t: float) -> Dictionary:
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
static func fire_heavy_o(t: float) -> Dictionary:
	return {"t": t, "out": 1.0 - P.ss(1.85, 2.35, t), "jaw": 1.0 - P.ss(1.02, 1.24, t) + P.ss(1.95, 2.3, t), "spades": P.SPADE, "spw": P.ss(3.75, T_BITE, t)}

# ---------------------------------------------------------------- spotter
static func fpath(t: float) -> Array:      # [place, yaw]
	var p: Vector3 = P.V.path([[0.25, START], [0.95, Vector3(0.02, -1.22, 0)], [1.70, PLANT], [2.55, PLANT + Vector3(0.02, 0.0, 0)], [3.15, Vector3(0.58, -0.86, 0)], [3.75, P.KNEEL]], t)
	var y: float = P.V.path([[0.25, 0.05], [0.80, 0.42], [1.50, 0.12], [2.60, 0.10], [3.10, 0.02], [3.75, 0.0]], t)
	return [p, y]
const T_GRAB := 0.80
const T_FREE := 1.02
const T_DOWN := 1.78
const T_OPEN := 2.62
static func fire_spotter(t: float) -> Dictionary:
	var pt := fpath(t)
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
	var look := P.V.path([[4.5, 0.0], [5.0, 0.10], [5.7, 0.06], [6.1, 0.0], [14.0, 0.0]], t) as float
	var kk := kick(t, 0.16)
	d.hyaw += look
	d.cyaw += look * 0.5
	d.cpitch += 0.022 * kk
	d.pel += Vector3(-0.010 * kk, 0, 0.0015 * sin(t * 2.2))
	d["root"] = K.at(pt[0], pt[1])
	# feet
	var pl := P.plants(fpath, -1.0, [0.82, 1.52, 2.98], 0.36, {"s": START + Vector3(0.09, -0.175, 0), "y": -0.17}, {}, 0.14)
	pl[2]["s"] = PLANT + Vector3(0.25, -0.17, 0)
	pl[3] = {"d": 3.50, "u": 99.0, "s": P.SL.s, "y": P.SL.y, "p": [[3.50, 0.14], [3.62, 0.0]]}
	pl.insert(3, {"d": 2.98, "u": 3.16, "s": Vector3(0.66, -1.10, 0), "y": -0.05, "p": [[2.98, 0.0], [3.16, -0.25]], "h": 0.05})
	pl[2]["u"] = 2.66
	pl[2]["p"] = [[1.52, 0.18], [1.62, 0.0], [2.5, 0.0], [2.66, -0.35]]
	var pr := P.plants(fpath, 1.0, [1.18, 1.76], 0.36, {"s": START + Vector3(-0.09, 0.175, 0), "y": 0.35}, {}, 0.14)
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
	for i in SHOTS.size():
		var q: float = SHOTS[i]
		var up := P.at(f.chest, Vector3(0.22, -0.30, 0.62), Vector3(0.10, -0.05, 1), Vector3(-0.2, -1, 0), 0.05)
		var fw := P.at(f.chest, Vector3(0.50, -0.20, 0.36), Vector3(1, 0.02, 0.10), Vector3(0, -1, 0.15), 0.05)
		if t > q - 0.95 and t < q + 1.0:
			d.lh = P.seq([[0.0, d.lh], [q - 0.52, up, 0.40, Vector3(0.05, -0.05, 0)], [q - 0.10, fw, 0.18, Vector3(0.06, 0, 0.05)], [q + 0.75, P.lens_hand(f), 0.50, Vector3(0, -0.05, -0.05)]], t)
	return d
static func fire_spot_o(t: float) -> Dictionary:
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

static func muzzle(t: float) -> Array:
	var g := laid(t)
	var F := P.fr(g)
	return [B.bp(F, Vector3(H.LEN, 0, 0)), g.x, B.bd(F, Vector3(0, 1, 0)), B.bp(F, Vector3(0.78, 0.10, 0.02))]

# ================================================================ poses put together
static func mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0:
		return a
	if w >= 1.0:
		return b
	var o := b.duplicate()
	for k in a:
		if not b.has(k):
			o[k] = a[k]
		elif a[k] is Dictionary and (a[k] as Dictionary).has("p") and (a[k] as Dictionary).has("x"):
			o[k] = P.mixi(a[k], b[k], w)
		elif (a[k] is float or a[k] is Vector3) and typeof(a[k]) == typeof(b[k]):
			o[k] = lerp(a[k], b[k], w)
	return o
const HDOWN := {"d": -9.0, "u": 0.0}
static func kneel_h() -> Dictionary:      # exactly as it sits in its dock
	var p := E.Q.heavy_kneel()
	p["fl"] = Vector3(0.24, -0.17, 0)
	p["lh"].p = Vector3(0.21, -0.23, 0.70)
	return p
static func kneel_s() -> Dictionary:
	var s := E.Q.spot_kneel()
	s["rd"] = Vector3(0.24, -0.42, -0.86)
	s["fl"] = Vector3(0.25, -0.14, 0)
	return s
const E := preload("../blackline_study/clips/zz_boxtrailer.gd")
const KEYS := ["pel", "ppitch", "pyaw", "proll", "cyaw", "cpitch", "croll", "hyaw", "hpitch", "hroll", "hoff", "kr", "kl", "polel", "poler"]
static func keys_of(p: Dictionary) -> Dictionary:
	var q := R.full(p)
	var o := {}
	for k: String in KEYS:
		if q.has(k):
			o[k] = q[k]
	return o
## Feet of a robot kneeling in a dock at X0, as the spells steps() starts from. k = size.
static func knelt(p: Dictionary, X0: Transform3D, yaw: float, k: float) -> Dictionary:
	var toe: Vector3 = P.toe(p.fr, 0.10)
	return {"l": {"s": X0 * ((p.fl as Vector3) * k), "y": yaw + float(p.flyaw), "a": 0.0}, "r": {"s": X0 * (toe * k), "y": yaw + 0.10, "a": -1.16, "L": 0.19}}
static func stood(at: Vector3, yaw: float, l: Vector3, r: Vector3, ly: float, ry: float) -> Dictionary:
	var F := K.at(at, yaw)
	return {"l": {"s": F * l, "y": yaw + ly}, "r": {"s": F * r, "y": yaw + ry}}
## Set the last spell of each foot to a given stand.
static func finish(st: Dictionary, a1: Dictionary) -> Dictionary:
	for k: String in ["l", "r"]:
		var q: Dictionary = (st[k] as Array)[-1]
		q["s"] = a1[k].s
		q["y"] = a1[k].y
	return st
## Feet of pose d (root X0, heading yaw) from the world spells; k = size.
static func put_feet(d: Dictionary, X0: Transform3D, yaw: float, st: Dictionary, t: float, k: float) -> void:
	P.feet(d, X0, yaw, st.l, st.r, t, k)
## What it carries by its sides: [body, barrel] seen from the robot.
static func carried(d: Dictionary, f: Dictionary, fw := 0.16) -> Array:
	var hr := P.hang(d, f, 1.0, fw)
	var hl := P.hang(d, f, -1.0, fw)
	return [{"p": (hr.p as Vector3) * KH + Vector3(-1.185, 0.02, -0.225), "x": Vector3(1, 0, 0.02), "z": Z}, {"p": (hl.p as Vector3) * KH + Vector3(-1.72, -0.02, -0.050), "x": Vector3(1, 0, 0.0), "z": Z}]
static func wall_items() -> Array:      # where the two halves stand in the trailer
	return [P.item(X.GB, Z, Vector3(1, 0, 0)), P.item(X.GF - Vector3(0, 0, 1.04), Z, Vector3(-1, 0, 0))]
static func half(S: Array, T: Dictionary, i: Dictionary, which: String, G := Transform3D.IDENTITY) -> void:      # one half, i in the frame G
	var n := S.size()
	H.rifle(S, B.fx(T, i.p, i.x, i.z), {"only": which, "mag": false} if which == "body" else {"only": which})
	if G != Transform3D.IDENTITY:
		R._move(S, n, S.size(), G)
const STAND_H := {"pel": Vector3(-0.02, 0, 1.005), "ppitch": -0.10, "pyaw": 0.0, "proll": 0.0, "cyaw": 0.0, "cpitch": -0.16, "croll": 0.0, "hyaw": 0.0, "hpitch": -0.06, "hroll": 0.0, "hoff": Vector3.ZERO,
	"kr": Vector3(1.0, 0.18, 0.0), "kl": Vector3(1.0, -0.08, 0.0), "polel": Vector3(-0.5, -0.9, -0.3), "poler": Vector3(-0.5, 0.9, -0.3)}
## Walking body of the heavy, on top of base keys: w = stride 0..1.
static func add_gait(d: Dictionary, st: Dictionary, t: float, w: float, slope: float) -> void:
	var g := gait_body(phase(st, t), w, 0.0, slope)
	for k: String in g:
		d[k] = d[k] + g[k]
## Walking spotter, rifle low and ready.
static func spot_walk(st: Dictionary, t: float, w: float, base: Dictionary, look: float, slope: float) -> Dictionary:
	var p := phase(st, t)
	var side := sin(TAU * (p - 0.06))
	var up := cos(2.0 * TAU * (p - 0.30))
	var d := base.duplicate()
	d.pel += Vector3(0.0, -0.026 * side, 0.014 * up - 0.045) * w
	d.pyaw += 0.10 * cos(TAU * (p - 0.02)) * w
	d.ppitch += -0.06 * w + 0.10 * slope
	d.proll += 0.045 * sin(TAU * (p - 0.02)) * w
	d.cyaw += (-0.075 * cos(TAU * (p - 0.07))) * w + 0.26 * look
	d.cpitch += (-0.10 + 0.012 * cos(2.0 * TAU * (p - 0.14))) * w + 0.20 * slope
	d.hyaw += look
	return d

## Reach of legs, planted feet that slide, and every fourth moment the drawn robots, whose own checks watch the arms. One share of the time per process.
static func check(hv: Callable, sp: Callable, len: float, part: int, parts: int) -> void:
	var w := {}
	var worse := func(k: String, v: float, t: float) -> void:
		if not w.has(k) or v > float(w[k][0]):
			w[k] = [v, t]
	var t := len * part / parts
	var n := 0
	var old := {}
	var T := M.pose(Vector2.ZERO, 0.0)
	while t < len * (part + 1) / parts:
		for who: Array in [["heavy", hv, KH], ["spotter", sp, 1.0]]:
			var a: Array = who[1].call(t)
			var p: Dictionary = R.full(a[0])
			var f := R.frames(p)
			var X0: Transform3D = p.get("root", Transform3D.IDENTITY)
			for k: String in ["l", "r"]:
				worse.call(who[0] + " leg", (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k]) / 1.03, t)
				var ft: Array = R._foot(p, k)
				var con: String = p.get("c" + k, "")
				for e: float in [0.135, -0.11]:
					var c: Vector3 = X0 * (((ft[0] as Vector3) + (ft[1] as Vector3) * e) * float(who[2]))
					worse.call(who[0] + " foot under", floor_at(c.x, c.y) - c.z, t)
				if con != "":
					var c: Vector3 = X0 * (((ft[0] as Vector3) + (ft[1] as Vector3) * (-0.11 if con == "heel" else 0.135)) * float(who[2]))
					var key: String = who[0] + k + ("h" if con == "heel" else "b")
					if old.has(key) and int(old[key][1]) == n - 1:
						worse.call(who[0] + " slip", c.distance_to(old[key][0]), t)
					old[key] = [c, n]
			if n % 4 == 0:
				var S: Array = []
				if who[0] == "heavy":
					P.heavy(S, T, a[0], a[1])
				else:
					P.spotter(S, T, a[0], a[1])
		n += 1
		t += 0.02
	for k: String in w:
		var lim: float = 0.996 if k.ends_with("leg") else (0.004 if k.ends_with("slip") else 0.03)
		print("CHK %s %s %.3f at %.2f" % ["pass" if float(w[k][0]) <= lim else "FAIL", k, w[k][0], w[k][1]])
