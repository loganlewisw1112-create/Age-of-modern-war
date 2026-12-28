extends RefCounted
## THE FINALE. One assault, one plan, 24 robots. The ship comes in low under fire, throws flares, breaks the front of a defended position with missiles and its nose gun, passes the south side and fires its six pods
## off that side, hooks round behind the position, stands on its thrusters with its tail to the enemy and drops the twelve from the bay by jetpack under its own rear guns. South group holds the enemy down,
## east group goes in by bounds, the ship lifts over them and keeps watch while they close the ring.
## World metres, x forward, y RIGHT (south, toward the viewer), z up; ground() is the camera. Solid things are drawn in effects(), their shadows in props().
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const M = R.M
const KV = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const P2 = preload("../pod2.gd")
const FX = preload("../ship_fx.gd")
const K = preload("../gunship_kit.gd")
const DK = preload("../drop_kit.gd")
const V = preload("../victims.gd")
const Q = K.Q
const Z := Vector3(0, 0, 1)
const LEN := 29.6
const CAM := [[0.0, -31.0, 3.4], [1.8, -42.0, 3.0], [2.3, -42.0, 2.8], [3.6, -28.5, 2.4], [4.3, -22.0, 2.4], [5.6, -9.5, 2.6], [7.2, 2.0, 0.8], [9.2, 6.7, 0.9], [14.8, 5.7, 0.3], [18.5, 1.2, -2.6], [22.0, -3.6, -3.2], [25.0, -4.4, -3.7], [29.6, -4.6, -3.9]]

static func info() -> Dictionary:
	return {"title": "Dropship: the assault", "len": LEN, "loop": false, "cw": 460, "ch": 300, "px": 0.5, "py": 0.70, "views": [315, 0], "K": 4}

static func ground(t: float) -> Vector2:
	var c := Q.ch(CAM, t)
	var o := Vector2(c[0], c[1])
	for q: Dictionary in PODS:      # the pods shake the picture
		var d := t - float(q.rel) - FALL
		if d > 0.0 and d < 0.5:
			o += Vector2(sin(d * 71.0 + q.i), cos(d * 63.0 + 2.0 * q.i)) * 0.06 * exp(-d * 9.0)
	return o

# ================================================================ the ship
static func P() -> Dictionary:
	return FX.path("assault", [[0.0, -70, 17.5, 9.4, -4], [1.0, -54.5, 15.5, 8.6, -3], [1.9, -45.5, 16.8, 9.0, -8], [2.8, -39.8, 14.0, 10.0, -13], [3.8, -33.4, 11.8, 10.2, -9], [4.4, -28.8, 11.3, 9.6, -4], [5.0, -20.8, 11.2, 8.4, 0], [5.9, -7.0, 11.0, 7.4, -4], [6.9, 7.2, 7.4, 7.6, -26], [7.9, 15.8, 0.6, 6.6, -33], [8.7, 19.4, -4.4, 5.6, -24],
		[9.5, 20.2, -5.95, 5.2, -17], [16.4, 20.2, -5.95, 5.2, -17], [18.3, 17.8, -10.4, 7.0, -58], [20.3, 9.4, -15.0, 7.0, -120], [22.8, 1.4, -15.6, 6.3, -178], [25.2, -4.4, -14.3, 5.2, -192], [27.0, -5.4, -13.9, 4.9, -196], [LEN + 1.0, -5.6, -13.9, 4.9, -198]], LEN, {"in": true, "mass": 0.34, "nose": 0.9})

const SALVO := [[2.95, "belly_l", 1, Vector3(-11.20, -3.00, 0.70)], [3.13, "belly_r", 1, Vector3(-14.15, 2.60, 0.45)], [3.31, "belly_l", 0, Vector3(-14.15, -0.80, 0.50)], [3.49, "belly_r", 0, Vector3(-13.30, 1.20, 0.20)],
	[3.67, "belly_l", 2, Vector3(-14.15, -4.70, 0.45)], [3.85, "belly_r", 2, Vector3(-12.90, -2.00, 0.10)],
	[13.05, "roof", 1, Vector3(-8.30, -8.50, 0.50)], [13.33, "roof", 0, Vector3(-8.90, -9.40, 0.20)]]
const G_CHIN := [[2.35, 5, Vector3(-17.5, 3.6, 0.1), Vector3(-14.4, 3.2, 0.6)], [4.15, 6, Vector3(-15.0, 4.6, 0.1), Vector3(-9.0, 3.4, 0.6)]]
const G_LEFT := [[5.12, 4, Vector3(-9.2, 0.6, 0.05), Vector3(-7.4, -0.4, 0.3)], [10.05, 5, Vector3(-6.4, -3.6, 0.1), Vector3(-4.6, -2.6, 0.5)], [11.15, 5, Vector3(-7.2, -3.0, 0.1), Vector3(-4.7, -3.0, 0.5)], [12.55, 6, Vector3(-6.4, -9.8, 0.1), Vector3(-7.9, -8.4, 0.5)], [14.35, 5, Vector3(-4.2, -3.8, 0.1), Vector3(-4.6, -2.4, 0.5)], [16.10, 5, Vector3(-19.0, -7.0, 0.05), Vector3(-20.5, -3.0, 0.05)]]
const G_RIGHT := [[10.50, 5, Vector3(-3.4, 3.4, 0.1), Vector3(-4.6, 3.0, 0.5)], [11.75, 5, Vector3(-3.6, 3.6, 0.1), Vector3(-4.7, 2.9, 0.5)], [13.75, 5, Vector3(-3.6, 3.2, 0.1), Vector3(-4.6, 3.3, 0.5)], [15.10, 5, Vector3(-3.6, 3.7, 0.1), Vector3(-4.6, 3.0, 0.5)]]

static func pods(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for q: Dictionary in PODS:
		o[q.i] = 0.0 if t < float(q.rel) - 0.12 else (0.06 if t < float(q.rel) else 1.5)
	return o

static var _bs := {}
static func base(t: float) -> Dictionary:      # without the turning guns
	var key := int(round(t * 10000.0))
	if _bs.has(key):
		return (_bs[key] as Dictionary).duplicate()
	var st := FX.fly(P(), t)
	var dip: float = R.curve([[2.1, 0.0], [2.75, 0.12], [4.0, 0.12], [4.7, 0.0]], t)      # nose down on the target
	var kr := 0.0
	var kn := 0.0
	for q: Array in SALVO:      # every launch pushes back at its own corner
		var d := t - float(q[0])
		if d > 0.0 and d < 1.6:
			var w := exp(-3.2 * d) * sin(d * 7.0)
			kn += 0.0075 * w
			kr += (0.006 if q[1] == "belly_l" else (-0.006 if q[1] == "belly_r" else 0.0)) * w
	for q: Dictionary in PODS:      # and every pod that goes makes that side lighter
		var d := t - float(q.rel)
		if d > 0.0 and d < 1.6:
			kr += (-0.010 if int(q.i) < 3 else 0.010) * exp(-3.0 * d) * sin(d * 6.0)
	st["X"] = (st.X as Transform3D) * Transform3D(Basis(Vector3(0, 1, 0), dip - kn) * Basis(Vector3(1, 0, 0), kr), Vector3.ZERO)
	var tl: Array = []
	for i in 4:
		tl.append(clampf(float(st.tilts[i]) - dip / 0.38, -0.85, 1.2))
	st["tilts"] = tl
	st["dim"] = 1.0 - 0.35 * R.ss(1.3, 1.7, t) * (1.0 - R.ss(2.2, 2.6, t))      # steep bank: two flames lie over each other
	st["gear"] = 0.0
	st["pod"] = pods(t)
	st["missiles"] = snappedf(R.ss(1.7, 2.7, t) * (1.0 - R.ss(4.15, 4.85, t)), 0.01)
	st["aa"] = snappedf(R.ss(11.6, 12.4, t) * (1.0 - R.ss(14.4, 15.4, t)), 0.01)
	st["aa_yaw"] = snappedf(R.curve([[12.1, 0.0], [12.9, -2.42], [13.9, -2.42], [14.5, 0.0]], t), 0.01)
	var d := R.ss(7.05, 8.05, t)
	d += 0.018 * exp(-5.0 * (t - 8.05)) * sin(30.0 * (t - 8.05)) if t > 8.05 else 0.0
	st["door"] = d * (1.0 - R.ss(15.0, 16.2, t))
	st["grip"] = 1.0 - R.ss(7.15, 7.55, t)
	if _bs.size() > 4000:
		_bs.clear()
	_bs[key] = st
	return st.duplicate()

static var arms := {}
static func state(t: float) -> Dictionary:
	setup()
	var st := base(t)
	st["guns"] = {"chin": K.look(arms.chin, t), "rear_l": K.look(arms.rear_l, t), "rear_r": K.look(arms.rear_r, t)}
	return st

static func seen(t: float) -> Dictionary:      # as the picture sees it
	var st := state(t)
	var g := ground(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (st.X as Transform3D)
	return st

static func seed_tubes(st: Dictionary) -> void:      # the cradle pieces are cached by name: put the real pod in first
	for i in 6:
		var dr: float = st.pod[i]
		if dr <= 1.0:
			FX._piece("tube%d" % i, [0.0, dr], false, func(S: Array) -> void:
				var T := M.pose(Vector2.ZERO, 0.0)
				D.tube(S, T, i, dr)
				P2.build(S, T, P2.CARRIED.merged({"X": D.pod_slot(i, 0.0) * P2.HANG})))

# ================================================================ the south group: six pods. Robot 1 of each pod (odd) opens onto the enemy, robot 0 (even) onto the ground behind
const FALL := 0.92
const PODS := [
	{"i": 0, "rel": 5.00, "at": Vector2(-9.6, 10.0), "open": 7.35, "to": [Vector2(-9.0, 3.8), Vector2(-9.4, 17.0)]},
	{"i": 3, "rel": 5.20, "at": Vector2(-6.6, 13.0), "open": 7.58, "to": [Vector2(-6.8, 3.8), Vector2(-6.2, 20.0)]},
	{"i": 1, "rel": 5.42, "at": Vector2(-3.4, 9.6), "open": 7.46, "to": [Vector2(-6.8, 3.8), Vector2(-0.6, 16.0)]},
	{"i": 4, "rel": 5.64, "at": Vector2(-0.4, 12.9), "open": 7.84, "to": [Vector2(-5.3, 2.2), Vector2(4.6, 17.0)]},
	{"i": 2, "rel": 5.88, "at": Vector2(3.0, 9.4), "open": 7.68, "to": [Vector2(-5.3, 2.2), Vector2(8.4, 16.0)]},
	{"i": 5, "rel": 6.12, "at": Vector2(8.0, 10.6), "open": 8.02, "to": [Vector2(-5.4, -2.6), Vector2(16.0, 23.0)]}]

static var land: Array = []
static func pod_yaw(k: int) -> float:
	var q: Dictionary = PODS[k]
	var a := ((q.to[0] as Vector2) - (q.at as Vector2)).angle()
	var b := ((q.to[1] as Vector2) - (q.at as Vector2)).angle() - PI
	return a + 0.5 * wrapf(b - a, -PI, PI) - P2.SPLAY

static func flight(k: int, t: float) -> Transform3D:
	var q: Dictionary = PODS[k]
	var u := clampf((t - float(q.rel)) / FALL, 0.0, 1.0)
	var X0: Transform3D = (base(q.rel).X as Transform3D) * D.pod_slot(q.i, 0.0) * P2.HANG
	var L: Transform3D = land[k]
	var d := L.origin - X0.origin
	var m0 := Vector3(13.0, d.y * 1.5, -5.5) * FALL
	var m1 := Vector3(d.x * 0.35, d.y * 0.35, -13.5) * FALL
	var pos := X0.origin.cubic_interpolate(L.origin, L.origin - m0 * 2.0, X0.origin + m1 * 2.0, u)
	var u1 := minf(1.0, u + 0.02)
	var v := (X0.origin.cubic_interpolate(L.origin, L.origin - m0 * 2.0, X0.origin + m1 * 2.0, u1) - pos) / maxf(1e-4, (u1 - u) * FALL)
	var lean := R.ss(0.0, 0.25, u) * (1.0 - R.ss(0.62, 0.97, u))
	var ax := Vector3(-v.y, v.x, 0)
	var an := -clampf(Vector2(v.x, v.y).length() / maxf(4.0, -v.z) * 0.42, 0.0, 0.50) * lean
	var bs := X0.basis.orthonormalized().slerp(Basis(Z, L.basis.get_euler().z), R.ss(0.0, 0.8, u))
	if ax.length() > 0.01:
		bs = Basis(ax.normalized(), an) * bs
	return Transform3D(bs, pos)

static func pod_state(k: int, t: float) -> Dictionary:
	var q: Dictionary = PODS[k]
	var hit: float = float(q.rel) + FALL
	if t < hit:
		var u := t - float(q.rel)
		return {"X": flight(k, t), "fall": R.ss(0.04, 0.16, u), "burn": R.ss(0.22, 0.34, u), "open": 0.0, "u": 0.0, "crater": 0.0, "scorch": 0.35 + 0.65 * R.ss(0.1, 0.7, u)}
	var s := P2.drop(t - hit)
	var w := P2.drop(t - float(q.open) + float(P2.T_OPEN[0]))      # the petals wait
	return {"X": (land[k] as Transform3D) * (s.X as Transform3D), "fall": s.fall, "burn": s.burn, "crater": s.crater, "open": w.open, "u": w.u, "scorch": 1.0}

static func still(name: String, st: Dictionary) -> Array:
	return FX._piece("assault_" + name, [0.0], false, func(S: Array) -> void:
		var T := M.pose(Vector2.ZERO, 0.0)
		if name == "shut":
			P2.build(S, T, st)
			return
		var skin := P2.hot(B.PL, KV.SC, 0.08)
		P2.base(S, T, 1.0, 0.0)
		for a: float in [90.0, -90.0, 180.0, 0.0]:
			P2.petal(S, T, a, 1.0, 1.0, skin)
			if absf(a) == 90.0:
				P2.tail(S, T, a, 1.0, 0.0, 1.0, 0.0)
				P2.clip(S, T, a, 1.0)
		P2.earth(S, T, 1.0)
		KV.clip_ground(S, 0))

static func draw_pods(S: Array, T: Dictionary, t: float) -> void:      # world metres
	for k in 6:
		if t < float(PODS[k].rel):
			continue
		var st := pod_state(k, t)
		var d := t - float(PODS[k].rel) - FALL
		if float(st.open) >= 1.0 and float(st.u) > 0.08:
			FX._put(S, still("open", {}), land[k], 1.0)
			var n0 := S.size()
			for i in 2:
				P2.shoes(S, T, i, st.u)
			KV.move(S, n0, land[k])
		elif d > 0.40 and float(st.open) <= 0.0:
			FX._put(S, still("shut", {"crater": 1.0}), land[k], 1.0)
		else:
			P2.build(S, T, st)

static func home(i: int) -> Dictionary:      # last pose of the unfold, in the world
	var p := P2.fold_pose(i % 2, 1.0)
	p["root"] = (land[i / 2] as Transform3D) * (p.root as Transform3D)
	return p

static func aimed(i: int) -> float: return float(PODS[i / 2].open) - float(P2.T_OPEN[0]) + P2.T_OUT + P2.T_FOLD

const C1 := Vector3(-5.4, 2.2, 1.0)
const C0 := Vector3(-5.4, -2.6, 1.0)
const C2 := Vector3(-9.0, 3.8, 1.0)
const C3 := Vector3(-6.8, 3.8, 1.0)
const C4 := Vector3(-8.6, -3.4, 1.0)
const N0 := Vector3(-8.9, -8.6, 1.0)
const S0 := Vector3(-9.6, 16.2, 1.18)
const S1 := Vector3(3.4, 17.0, 1.18)
const S2 := Vector3(8.4, 16.0, 1.18)
## fire: [t, rounds, point]   mv as in K.make
static func south() -> Array:
	return [
		{"nm": "P0a", "fire": [[9.40, 3, S0], [9.98, 2, S0]], "mv": [[17.7, 20.0, [Vector2(-9.5, 13.0), Vector2(-12.8, 11.8), Vector2(-15.0, 5.3)], 1.0, {"th": 150}]]},
		{"nm": "P0b", "fire": [[9.32, 3, C2], [9.86, 3, C2], [10.75, 3, Vector3(-9.6, 4.6, 0.7)], [11.7, 3, C4], [12.9, 2, C4], [13.8, 3, C4], [14.7, 2, C4]], "mv": [[15.5, 17.5, [Vector2(-12.6, 7.4), Vector2(-14.0, 5.2)], 1.0, {"th": -62}], [18.6, 20.6, [Vector2(-15.9, 4.2), Vector2(-16.3, 1.2)], 0.0, {"th": 178}]]},
		{"nm": "P1a", "fire": [], "mv": [[18.1, 20.3, [Vector2(-8.0, 15.4), Vector2(-11.9, 13.6), Vector2(-12.7, 6.9)], 0.0, {"th": 130}]]},
		{"nm": "P1b", "fire": [[9.62, 3, C3], [10.35, 3, C3], [11.2, 3, C4], [12.3, 2, C4], [13.3, 3, C4], [14.3, 3, C4]], "mv": [[15.8, 17.9, [Vector2(-6.7, 9.6), Vector2(-7.9, 5.9)], 1.0, {"th": -98}], [20.3, 21.5, [Vector2(-10.1, 6.5)], 1.0, {"th": 112}]]},
		{"nm": "P2a", "fire": [], "mv": [[18.0, 19.9, [Vector2(-0.7, 9.0), Vector2(-1.4, 6.9), Vector2(-4.9, 7.0)], 0.0, {"th": 90}]]},
		{"nm": "P2b", "fire": [[9.44, 3, C3], [10.05, 3, C3], [11.35, 3, C1], [12.55, 3, C1], [13.6, 2, C1], [14.6, 3, C1]], "mv": [[15.6, 17.1, [Vector2(-5.2, 6.0)], 0.0, {"th": -100}], [20.6, 21.6, [Vector2(-7.5, 6.7)], 1.0, {"th": 100}]]},
		{"nm": "P3a", "fire": [[10.02, 3, S1], [10.62, 3, S1]], "mv": [[18.4, 20.7, [Vector2(1.2, 11.2), Vector2(0.0, 9.0), Vector2(0.0, 6.9)], 1.0, {"th": 68}]]},
		{"nm": "P3b", "fire": [[9.86, 3, C1], [10.7, 3, C1], [11.9, 3, C1], [13.0, 3, C1], [14.1, 3, C1], [15.0, 2, C1]], "mv": [[16.0, 18.1, [Vector2(-0.6, 8.4), Vector2(-1.8, 6.1)], 1.0, {"th": -140}], [20.9, 22.2, [Vector2(-2.4, 6.8)], 0.0, {"th": 80}]]},
		{"nm": "P4a", "fire": [[9.68, 3, S2], [10.24, 2, S2]], "mv": [[17.9, 19.8, [Vector2(6.2, 7.4), Vector2(6.6, 4.4), Vector2(7.3, 1.5)], 1.0, {"th": 12}]]},
		{"nm": "P4b", "fire": [[9.70, 3, C1], [10.5, 3, C1], [11.6, 3, C1], [12.75, 2, C1], [13.9, 3, C1], [14.85, 3, C1]], "mv": [[15.7, 17.4, [Vector2(1.6, 6.6)], 1.0, {"th": -155}], [20.4, 21.7, [Vector2(2.4, 6.0)], 0.0, {"th": 54}]]},
		{"nm": "P5a", "fire": [], "mv": [[18.3, 20.4, [Vector2(10.4, 9.2), Vector2(8.4, 6.6), Vector2(6.4, 3.9)], 0.0, {"th": 28}]]},
		{"nm": "P5b", "fire": [[10.02, 3, C0], [10.95, 3, C0], [12.1, 3, C0], [13.45, 3, C0], [14.45, 2, C0]], "mv": [[16.1, 18.2, [Vector2(5.8, 7.8), Vector2(4.1, 6.2)], 0.0, {"th": 172}], [20.8, 22.2, [Vector2(4.4, 5.3)], 1.0, {"th": 42}]]}]

static func tread(w: Vector2) -> float:      # height of whatever a foot stands on
	var o := 0.0
	for k in 6:
		if w.distance_to(PODS[k].at) > 2.0:
			continue
		var q: Vector3 = (land[k] as Transform3D).affine_inverse() * Vector3(w.x, w.y, 0)
		var x := maxf(absf(q.x), absf(q.y)) if minf(absf(q.x), absf(q.y)) < 0.36 else 9.0
		if Vector2(q.x, q.y).length() < 0.55:
			o = maxf(o, P2.FLOOR)
		elif x < 1.70:
			o = maxf(o, float(P2.petal_z(x)[0]) * (1.0 - R.ss(1.60, 1.70, x)))
	return o

static func podman(i: int, t: float) -> Dictionary:
	var ta := aimed(i)
	var k := i / 2
	if t < ta - 0.24:
		var st := pod_state(k, t)
		var f := P2.fold_pose(i % 2, st.u)
		f["root"] = (st.X as Transform3D) * (f.root as Transform3D)
		return f
	var p := K.rob(acts[i], t)
	var X: Transform3D = p.root
	var hs := {}
	for s: String in ["l", "r"]:
		var w: Vector3 = X * (p["f" + s] as Vector3)
		hs[s] = tread(Vector2(w.x, w.y))
	X.origin.z = 0.5 * (float(hs.l) + float(hs.r))
	p["root"] = X
	for s: String in ["l", "r"]:
		p["f" + s] = (p["f" + s] as Vector3) + Vector3(0, 0, float(hs[s]) - X.origin.z)
	p.erase("pins")
	var w := R.ss(ta - 0.24, ta, t)
	if w < 1.0:
		var f := P2.fold_pose(i % 2, pod_state(k, t).u)
		f["root"] = (land[k] as Transform3D) * (f.root as Transform3D)
		var o := R.mix(K.parts(f), K.parts(p), w)
		o.erase("pins")
		o["root"] = (f.root as Transform3D).interpolate_with(p.root, w)
		return o
	return p

# ================================================================ the east group: twelve jetpacks out of the bay. Times here are clip times; setup() turns them into seconds after touch-down
## mv: [from, to, [points], heading (degrees), knee, {options}]   fire: [t, rounds, point]   low: [from, to] rifle down for a hard run
static func east() -> Array:      # times under 5 count from the touch-down of that robot
	return [
		{"rack": 11, "y": 0.62, "off": 9.55, "land": Vector2(6, -0.2), "H": 175.0, "hop": 0.75, "fist": 0.0, "pop": 1.6, "side": 0.54, "mv": [[0.45, 2, [Vector2(2.0, 0.4)], 175.0, 1.0], [17.1, 18.85, [Vector2(-1.4, 0.1), Vector2(-4.6, 0), Vector2(-7.4, -0.3)], 250.0, 0.0], [22.6, 23.4, [Vector2(-7, -0.8)], 150.0, 0.0]], "fire": [[13.46, 3, C1], [14.2, 3, C1], [14.8, 2, C1], [19.50, 3, C4]], "low": [[17.1, 18.85]]},
		{"rack": 5, "y": -0.6, "off": 9.91, "land": Vector2(6.8, -2.2), "H": 178.0, "hop": 0.55, "fist": 1.0, "pop": 1.75, "side": -1.08, "mv": [[0.45, 2.05, [Vector2(2.6, -2.0)], 180.0, 1.0], [17.55, 19, [Vector2(-1.4, 0.32), Vector2(-4.4, -0.05), Vector2(-6, 0.9)], 190.0, 1.0], [20.6, 21.9, [Vector2(-7.8, 1.4), Vector2(-9.8, 0.3)], 180.0, 1.0]], "fire": [[13.75, 3, C0], [14.5, 3, C0], [15.3, 3, C0], [16, 2, C0]], "low": [[17.55, 19], [20.6, 21.9]]},
		{"rack": 10, "y": 0.55, "off": 10.27, "land": Vector2(6.8, 1.6), "H": 175.0, "hop": 0.85, "fist": 1.0, "pop": 1.45, "side": -0.72, "mv": [[0.45, 2.05, [Vector2(2.6, 2.7)], 178.0, 0.0], [19, 20.3, [Vector2(0.2, 0.6)], 4.0, 1.0]], "fire": [[14.1, 3, C1], [14.85, 3, C1], [15.6, 3, C1]], "low": []},
		{"rack": 4, "y": -0.66, "off": 10.63, "land": Vector2(5.8, -3.6), "H": 180.0, "hop": 0.6, "fist": 0.0, "pop": 0.95, "side": 0.9, "mv": [[0.42, 2.02, [Vector2(3.4, -4.6)], 172.0, 1.0], [17.4, 21.4, [Vector2(-2.4, -5.8), Vector2(-7.6, -6.2), Vector2(-13.4, -8.1), Vector2(-15.8, -5)], 204.0, 0.0]], "fire": [[14.35, 3, C0], [15.05, 3, C0], [15.8, 3, C0], [16.5, 2, C0]], "low": [[17.4, 21.4]]},
		{"rack": 9, "y": 0.58, "off": 10.99, "land": Vector2(5.4, 3.4), "H": 175.0, "hop": 0.5, "fist": 0.0, "pop": 0.8, "side": -0.9, "mv": [[0.42, 2.12, [Vector2(3.4, 5.0)], 186.0, 1.0], [18.3, 20, [Vector2(0.2, 4.8), Vector2(-3.3, 4.2)], 180.0, 1.0], [22.5, 23.2, [Vector2(-3.2, 4)], 42.0, 1.0]], "fire": [[14.8, 3, C1], [15.45, 3, C1]], "low": [[18.3, 20]]},
		{"rack": 3, "y": -0.56, "off": 11.35, "land": Vector2(6.6, -3), "H": 180.0, "hop": 0.9, "fist": 1.0, "pop": 1.2, "side": 1.08, "mv": [[0.48, 2.23, [Vector2(4.0, -6.9)], 170.0, 1.0], [17.8, 21, [Vector2(-2.2, -7), Vector2(-7, -6.7), Vector2(-11.7, -7.3)], 240.0, 1.0]], "fire": [[15.45, 3, C0], [16.15, 3, C0], [16.75, 2, C0]], "low": [[17.8, 21]]},
		{"rack": 8, "y": 0.64, "off": 11.71, "land": Vector2(6.4, 0.4), "H": 175.0, "hop": 0.7, "fist": 0.0, "pop": 0.72, "side": 0.9, "mv": [[0.42, 2.72, [Vector2(2.6, 1.6), Vector2(-1.6, 1.5)], 180.0, 1.0], [20.0, 22.3, [Vector2(-0.9, -1.4), Vector2(-2.6, -5.4), Vector2(-4.9, -7.5)], 270.0, 0.0]], "fire": [[16.4, 3, C1], [17, 2, C1]], "low": [[0.54, 2.72], [20, 22.3]]},
		{"rack": 2, "y": -0.62, "off": 12.07, "land": Vector2(5.6, -1.2), "H": 180.0, "hop": 0.65, "fist": 1.0, "pop": 0.8, "side": -0.54, "mv": [[0.46, 2.76, [Vector2(2.4, -0.85), Vector2(-1.3, -0.9)], 184.0, 0.0], [19.6, 21.6, [Vector2(0.5, -2.6), Vector2(-0.3, -5.5), Vector2(-1.7, -7.3)], 285.0, 1.0]], "fire": [[16.85, 3, C0], [17.5, 2, C0]], "low": [[0.58, 2.76], [19.6, 21.6]]},
		{"rack": 7, "y": 0.56, "off": 12.43, "land": Vector2(7, 1.4), "H": 178.0, "hop": 0.8, "fist": 1.0, "pop": 0.95, "side": 0.9, "mv": [[0.46, 2.86, [Vector2(3.0, 3.85), Vector2(-0.7, 3.7)], 186.0, 1.0], [19.3, 20.4, [Vector2(-3.3, 2.1)], 8.0, 1.0]], "fire": [[17.35, 3, C1]], "low": [[0.58, 2.86]]},
		{"rack": 1, "y": -0.6, "off": 12.79, "land": Vector2(6.4, -2.6), "H": 182.0, "hop": 0.55, "fist": 0.0, "pop": 0.78, "side": 0.36, "mv": [[0.42, 2.62, [Vector2(2.6, -3.3), Vector2(-0.6, -3.1)], 180.0, 1.0], [18.9, 20.4, [Vector2(0.2, -4.8), Vector2(1.5, -6.5)], 302.0, 0.0]], "fire": [[17.6, 3, C0]], "low": [[0.54, 2.62], [18.9, 20.4]]},
		{"rack": 6, "y": 0.6, "off": 13.15, "land": Vector2(5.6, 0.6), "H": 160.0, "hop": 0.7, "fist": 0.0, "pop": 0.88, "side": 0.72, "mv": [[0.42, 1.82, [Vector2(3.9, 0.7)], 180.0, 1.0], [18.9, 20.3, [Vector2(6.9, -1.1)], 354.0, 1.0]], "fire": [], "low": []},
		{"rack": 0, "y": -0.58, "off": 13.51, "land": Vector2(6.6, -1.8), "H": 200.0, "hop": 0.6, "fist": 1.0, "pop": 0.84, "side": -0.9, "mv": [[0.48, 1.98, [Vector2(4, -3.6)], 185.0, 0.0], [19.2, 20.3, [Vector2(5, -4.6)], 325.0, 0.0]], "fire": [], "low": []}]

const STRIDE := [      # steps and first foot of every run, picked so that nobody lunges into his stop
	[[11, "r"]], [[8, "r"], [8, "r"]], [[11, "r"]], [[6, "r"], [4, "r"]], [[7, "r"]], [[4, "r"], [4, "r"]], [[8, "l"]], [[6, "r"], [6, "r"]], [[10, "r"]], [[5, "r"], [4, "r"]], [[9, "r"]], [[8, "l"], [5, "r"]],
	[[4, "r"], [10, "l"], [2, "r"]], [[4, "r"], [8, "r"], [4, "r"]], [[4, "r"], [4, "l"]], [[4, "r"], [16, "r"]], [[6, "l"], [6, "r"], [2, "r"]], [[5, "r"], [12, "r"]], [[8, "r"], [11, "r"]], [[6, "r"], [9, "r"]], [[8, "r"], [3, "r"]], [[6, "r"], [5, "l"]], [[4, "r"], [3, "l"]], [[4, "r"], [4, "l"]]]
const RUN := 5.0      # m/s at full stride, the pace of the storm clip
## Rounds the corners of every way and gives each run the time it needs. mv rows [from, to, [points], ..], times all on one clock.
static func pace(at: Vector2, mv: Array) -> void:
	var last := -9.0
	for m: Array in mv:
		var w: Array = [at] + (m[2] as Array)
		for n in 3:
			if w.size() < 3:
				break
			var o: Array = [w[0]]
			for i in w.size() - 1:
				var a: Vector2 = w[i]
				var b: Vector2 = w[i + 1]
				if i > 0:
					o.append(a.lerp(b, 0.25))
				if i < w.size() - 2:
					o.append(a.lerp(b, 0.75))
			o.append(w[-1])
			w = o
		var L := 0.0
		for i in w.size() - 1:
			L += (w[i] as Vector2).distance_to(w[i + 1])
		var d := maxf(float(m[1]) - float(m[0]), L / RUN + 0.45)
		m[0] = maxf(float(m[0]), last + 0.35)
		m[1] = float(m[0]) + d
		m[2] = w.slice(1)
		last = m[1]
		at = w[-1]

static func bay() -> Array:
	DK.ship = base
	var o: Array = []
	var fr := [0.86, 0.92, 0.90, 0.84, 0.95, 0.88, 0.86, 0.93, 0.90, 0.85, 0.92, 0.90]
	for i in 12:
		var q: Dictionary = east()[i]
		q["H"] = deg_to_rad(q.H)
		q["free"] = fr[i]
		q["v2"] = 2.0 + 0.1 * ((i * 3) % 5)
		q["h3"] = 0.86 + 0.03 * ((i * 2) % 5)
		q["up"] = 0.80 + 0.05 * (i % 4)
		var c := q.duplicate(true)
		c["mv"] = [[0.5, 1.0, [(q.land as Vector2) + Vector2(-1, 0)], q.H, 0.0]]
		c["fire"] = []
		c.erase("low")
		var T: float = DK._make(c).T
		var mv: Array = []
		if (q.low as Array).size() > 0 and typeof(q.low[0]) == TYPE_ARRAY and float(q.low[0][0]) < 5.0:
			q.low.pop_front()
			q["run"] = true      # straight off the landing into a run: the rifle comes up when he stops
		for m: Array in q.mv:
			if float(m[0]) > 5.0:
				m[0] = float(m[0]) - T
				m[1] = float(m[1]) - T
		pace(q.land, q.mv)
		if q.has("run"):
			q["up"] = q.mv[0][1]
		for g: Array in q.low:      # low rows follow the runs they belong to
			for m: Array in q.mv:
				if absf(float(g[0]) - T - float(m[0])) < 0.8:
					g[0] = float(m[0]) + T
					g[1] = float(m[1]) + T
					break
		for m: Array in q.mv:
			var n := [float(m[0]), float(m[1]) - float(m[0]), m[2], deg_to_rad(m[3]), m[4]]
			var st: Array = STRIDE[12 + i][mv.size()]
			n.append({"n": st[0], "ft": st[1]})
			mv.append(n)
		q["mv"] = mv
		var still_ := float(mv[0][0]) + float(mv[0][1]) + 0.10      # nobody shoots before he has stopped
		q["fire"] = (q.fire as Array).filter(func(f): return float(f[0]) - T > still_).map(func(f): return [float(f[0]) - T, f[1], f[2]])
		q["low"] = q.get("low", []).map(func(f): return [float(f[0]) - (T if float(f[0]) > 5.0 else 0.0), float(f[1]) - (T if float(f[0]) > 5.0 else 0.0)])
		q["sweep"] = [[24.0 + 0.1 * i, 0.0], [25.0 + 0.13 * i, 0.22 * (1 if i % 2 == 0 else -1)], [27.0 + 0.1 * i, -0.18 * (1 if i % 2 == 0 else -1)], [29.4, 0.0]]
		q["T0"] = T
		o.append(q)
	return o

# ================================================================ the enemy. by = killed by the first round aimed at him after this time; end = by a blast
static func enemies() -> Array:
	var bm: Array = arms.boom
	var hull := func(t: float, p: Vector3) -> Vector3: return (base(t).X as Transform3D) * p
	var pod := func(k: int) -> Vector3: return Vector3(PODS[k].at.x, PODS[k].at.y, 0.9)
	return [
		# front line, looks west
		{"at": Vector2(-13.15, -0.90), "hmg": 1, "gap": 0.085, "b": [[0.45, 12, hull.call(0.9, Vector3(9.0, -2.0, 3.4))], [1.75, 10, hull.call(2.0, Vector3(8.0, 1.0, 3.4))], [2.80, 9, hull.call(3.0, Vector3(9.0, 0.0, 3.4))]], "end": bm[2], "vel": Vector3(4.0, -1.0, 2.6)},
		{"at": Vector2(-13.20, 1.60), "b": [[0.70, 4, hull.call(0.8, Vector3(5, 1, 3.4))], [1.90, 4, hull.call(2.0, Vector3(5, -1, 3.4))], [2.95, 3, hull.call(3.0, Vector3(5, 1, 3.4))]], "end": bm[1], "vel": Vector3(3.2, 1.6, 2.4)},
		{"at": Vector2(-13.25, 3.30), "b": [[0.95, 4, hull.call(1.0, Vector3(8, 1, 3.4))], [2.15, 4, hull.call(2.2, Vector3(8, -1, 3.4))]], "duck": [[2.42, 3.4]], "end": float(bm[1]) + 0.02, "vel": Vector3(2.8, 0.8, 2.0)},
		{"at": Vector2(-13.20, -3.70), "b": [[0.60, 4, hull.call(0.7, Vector3(2, 0, 3.4))], [1.55, 4, hull.call(1.7, Vector3(8, 0, 3.4))], [2.60, 4, hull.call(2.7, Vector3(8, 0, 3.4))], [3.45, 3, hull.call(3.5, Vector3(8, 0, 3.4))]], "end": bm[4], "vel": Vector3(3.4, 1.2, 2.7)},
		{"at": Vector2(-13.25, -5.50), "b": [[1.10, 4, hull.call(1.2, Vector3(4, 0, 3.4))], [2.35, 4, hull.call(2.4, Vector3(6, 0, 3.4))], [3.20, 4, hull.call(3.3, Vector3(6, 0, 3.4))]], "end": float(bm[4]) + 0.02, "vel": Vector3(2.8, -2.2, 2.3)},
		# the missile man
		{"at": Vector2(-10.35, -3.55), "face": PI, "b": [], "duck": [[0.0, 1.0], [2.3, 9.0]], "end": bm[0], "vel": Vector3(4.0, -1.2, 2.2)},
		# inside, looks south at the pods
		{"at": Vector2(-9.0, 3.8), "face": 2.6, "b": [[4.75, 4, hull.call(4.8, Vector3(2, -2, 3.4))], [6.75, 4, pod.call(0)], [7.55, 3, pod.call(0)], [8.55, 3, pod.call(0)]], "duck": [[4.15, 4.7], [5.3, 6.6], [7.95, 8.45]], "by": 9.84},
		{"at": Vector2(-6.8, 3.8), "face": 2.2, "b": [[4.95, 4, hull.call(5.0, Vector3(2, -2, 3.4))], [6.95, 4, pod.call(1)], [7.85, 4, pod.call(2)], [8.75, 3, pod.call(2)], [9.85, 2, pod.call(2)]], "duck": [[4.2, 4.9], [5.5, 6.8], [9.2, 9.75]], "by": 10.0},
		# inside, east side
		{"at": Vector2(-5.4, 2.2), "face": 0.9, "b": [[5.55, 4, hull.call(5.6, Vector3(0, -2, 3.4))], [7.10, 4, pod.call(3)], [8.35, 3, pod.call(4)], [10.25, 3, pod.call(4)], [12.20, 3, Vector3(4.2, 0.4, 1.2)], [13.25, 2, Vector3(3.0, 2.6, 0.6)], [14.95, 2, Vector3(2.0, 2.0, 0.3)], [16.20, 3, Vector3(-0.9, 1.6, 0.2)]], "duck": [[5.0, 5.45], [6.0, 7.0], [9.0, 10.1], [10.6, 12.1], [12.55, 13.15], [13.5, 14.85], [15.2, 16.12]], "by": 16.38},
		{"at": Vector2(-5.4, -2.6), "face": 0.2, "b": [[6.05, 4, hull.call(6.1, Vector3(-6, -2, 3.4))], [7.75, 4, hull.call(7.8, Vector3(-8, 0, 3.4))], [9.35, 4, hull.call(9.4, Vector3(-10, 0, 3.4))], [11.75, 3, Vector3(5.0, -1.2, 2.2)], [13.05, 3, Vector3(4.4, -2.8, 0.8)], [14.10, 2, Vector3(2.0, -2.8, 0.4)], [16.80, 3, Vector3(-0.8, -1.6, 0.3)]], "duck": [[5.35, 5.95], [6.6, 7.6], [10.0, 11.65], [12.15, 12.95], [13.4, 14.0], [14.35, 16.7]], "by": 16.84},
		{"at": Vector2(-8.6, -3.4), "face": 0.4, "b": [[7.95, 4, hull.call(8.0, Vector3(-8, 0, 3.4))], [9.75, 4, hull.call(9.8, Vector3(-10, 0, 3.4))], [11.35, 3, Vector3(6.0, 0.4, 3.0)], [18.45, 3, Vector3(-3.4, -0.4, 0.4)]], "duck": [[3.6, 7.8], [8.5, 9.6], [10.2, 11.25], [11.7, 18.35]], "by": 18.85},
		# second machine gun, hidden in the north corner until the jumpers are in the air
		{"at": Vector2(-8.95, -8.60), "hmg": 1, "gap": 0.085, "face": 0.2, "up": 11.2, "b": [[11.95, 10, Vector3(6.4, -1.4, 4.0)], [13.05, 9, Vector3(5.2, -2.0, 0.9)]], "end": bm[6], "vel": Vector3(-3.0, 1.0, 2.8)},
		{"at": Vector2(-8.95, -10.0), "face": 0.2, "up": 11.5, "b": [[12.15, 4, Vector3(6.4, -2.0, 3.2)], [13.35, 4, Vector3(4.6, -2.6, 0.8)]], "end": bm[7], "vel": Vector3(-2.6, -2.4, 2.4)},
		# pickets on the south side
		{"at": Vector2(S0.x, S0.y), "stand": 1, "face": -1.2, "b": [[6.65, 3, pod.call(0)], [7.65, 3, pod.call(0)], [8.70, 3, pod.call(0)]], "by": 9.38},
		{"at": Vector2(S1.x, S1.y), "stand": 1, "face": -1.9, "b": [[7.05, 3, pod.call(3)], [8.15, 3, pod.call(3)], [9.25, 3, pod.call(3)]], "by": 10.0},
		{"at": Vector2(S2.x, S2.y), "stand": 1, "face": 2.6, "b": [[7.35, 3, pod.call(5)], [8.45, 3, pod.call(5)], [9.15, 3, pod.call(4)]], "by": 9.66}]

static func foe_up(f: Dictionary, t: float) -> Dictionary:
	if not f.has("stand"):
		return K.foe_up(f, t)
	var yaw: float = f.face
	var k := 0.0
	for b: Array in f.b:
		var a: Vector3 = b[2]
		yaw = lerp_angle(yaw, Vector2(a.x - f.at.x, a.y - f.at.y).angle(), R.ss(float(b[0]) - 0.55, float(b[0]) - 0.1, t))
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.1 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	var a := V.stand()
	var up := R.ss(3.0, 3.6, t) * (1.0 - R.ss(5.8, 6.1, t))      # follows the ship with his eyes
	a["hpitch"] = 0.5 * up
	var b := V.aim()
	b["cpitch"] = float(b.get("cpitch", 0.0)) + 0.03 * k
	var p := R.mix(a, b, R.ss(6.1, 6.5, t))
	var fl := R.ss(5.85, 5.98, t) * (1.0 - R.ss(6.2, 6.6, t))
	p["pel"] = (p.pel as Vector3) + Vector3(-0.05, 0, -0.17) * fl
	p["cpitch"] = float(p.get("cpitch", 0.0)) - 0.35 * fl
	p["root"] = V.place(yaw, Vector3(f.at.x, f.at.y, 0))
	return p

static func foe(f: Dictionary, t: float) -> Dictionary:
	var d := t - float(f.end)
	if d < 0.0:
		return foe_up(f, t)
	var p := V.at(f.fall, d)
	V.put_gun(p, V.at_x(f.gun, d))
	if f.has("hmg"):
		p["rifle"] = false
	return p

static func fall(f: Dictionary) -> void:
	var p := foe_up(f, f.end)
	var v: Vector3 = f.vel
	f["fall"] = V.ragdoll(p, {"all": v * 0.35, "chest": v * 0.8, "sh_l": v * 0.8, "neck": v * 0.7, "crown": v * 0.45}, 2.4, {"tone": 0.4, "fade": 0.2})
	f["gun"] = V.toss(V.gun_x(p), v * 0.45 + Z * 0.9, Vector3(1.5, 3.0 - fposmod(f.at.y, 3.0), 1.0), 2.4)

# ================================================================ building it once
static var acts: Array = []
static var rounds: Array = []
static var foes: Array = []
static var walls: Array = []
static var shots := {}
static var hmgs := {}

const FLARES := [1.35, 1.43, 1.51, 1.59, 1.67, 1.75, 2.00, 2.08, 2.16, 2.24, 2.32, 2.40]
const SAMS := [[2.10, 2, 0.6], [2.78, 9, 0.6]]      # bursts at, on flare number, that old
const TUBE := Vector3(-11.2, -3.0, 1.25)

static func setup() -> void:
	if arms.has("ok") or arms.has("busy"):
		return
	arms["busy"] = 1
	var bm: Array = []
	var fly: Array = []
	for q: Array in SALVO:
		var m := FX.tube(base(q[0]), q[1], q[2])
		var opt := {"v0": 16.0, "acc": 95.0, "speed": 62.0, "bow": 0.36, "size": 1.0, "smoke": 0.42, "dive": Vector3(0.80, -0.15, -0.50)}
		if q[1] == "roof":
			opt.merge({"bow": 0.50, "dive": Vector3(-0.70, 0.0, -0.75), "speed": 50.0}, true)
		var tf := FX.missile_time(m.p, m.x, q[3], opt)
		opt["t0"] = q[0]
		fly.append([q[0], m.p, m.x, q[3], opt])
		bm.append(float(q[0]) + tf)
	arms["boom"] = bm
	arms["fly"] = fly
	var sm: Array = []
	for q: Array in SAMS:
		var i: int = q[1]
		var to := FX.flare_at(FX.flare_port(base(FLARES[i]), i), float(q[0]) - float(FLARES[i]))
		var dir := (Vector3(-0.80, 0.30, 0.52)).normalized()
		var opt := {"v0": 14.0, "acc": 60.0, "speed": 55.0, "size": 0.85, "smoke": 0.8, "enemy": true, "bow": 0.35}
		var tf := FX.missile_time(TUBE, dir, to, opt)
		sm.append([float(q[0]) - tf, TUBE + Vector3(0, 0.16 * (sm.size() * 2 - 1), 0), dir, to, opt, q[0]])
	arms["sams"] = sm
	arms["chin"] = K.swing("chin", [[0.3, Vector2(0.25, -0.2)]] + K.walk_rows(G_CHIN, 0.1, 0.95) + [[5.0, Vector2(-0.5, -0.30)], [8.6, Vector2(0.6, -0.30)], [10.5, Vector2(-0.6, -0.28)], [13.0, Vector2(0.5, -0.3)], [16.0, Vector2(-0.9, -0.3)], [19.0, Vector2(-1.2, -0.36)], [22.5, Vector2(-0.6, -0.34)], [25.5, Vector2(0.45, -0.32)], [28.0, Vector2(-0.15, -0.34)]], base, LEN, Vector2(2.9, 2.2))
	arms["rear_l"] = K.swing("rear_l", [[1.0, Vector2(-1.9, 0.05)]] + K.walk_rows(G_LEFT, 0.1, 1.1) + [[17.0, Vector2(-2.7, -0.15)], [19.5, Vector2(-1.8, 0.0)], [23.0, Vector2(-2.6, -0.1)], [26.0, Vector2(-2.0, 0.02)]], base, LEN)
	arms["rear_r"] = K.swing("rear_r", [[1.2, Vector2(1.8, 0.05)], [6.4, Vector2(2.6, 0.0)]] + K.walk_rows(G_RIGHT, 0.1, 1.1) + [[16.2, Vector2(2.7, -0.15)], [19.0, Vector2(2.0, 0.0)], [22.0, Vector2(1.5, 0.0)], [25.0, Vector2(2.3, -0.05)]], base, LEN)
	arms["ok"] = 1
	for k: Array in [["chin", G_CHIN], ["rear_l", G_LEFT], ["rear_r", G_RIGHT]]:      # a shell lands where the barrel really points
		var o: Array = []
		for s: Dictionary in K.walk(k[1]):
			var m := FX.muzzle(state(s.t), k[0], o.size())
			var p: Vector3 = m.p
			var hit: Vector3 = p + (m.x as Vector3) * p.distance_to(s.at)
			if hit.z < 0.05 and (m.x as Vector3).z < 0.0:
				hit = p + (m.x as Vector3) * ((p.z - 0.05) / -(m.x as Vector3).z)
			o.append({"t": s.t, "m": m, "hit": hit, "at": s.at})
		shots[k[0]] = o
	for k in 6:
		land.append(Transform3D(Basis(Z, pod_yaw(k)), Vector3(PODS[k].at.x, PODS[k].at.y, 0)))
	var so := south()
	for i in 12:
		var q: Dictionary = so[i]
		var X: Transform3D = home(i).root
		q["at"] = Vector2(X.origin.x, X.origin.y)
		q["h0"] = atan2(X.basis.x.y, X.basis.x.x)
		q["k0"] = 0.0
		q["w0"] = true
		q["o"] = 0.13 * i + 0.05
		var way: Vector3 = (land[i / 2].basis * Vector3(1.0 if i % 2 == 1 else -1.0, 0, 0))
		(q.mv[0][2] as Array).push_front((PODS[i / 2].at as Vector2) + Vector2(way.x, way.y) * 1.95)
		pace(q.at, q.mv)
		var e: float = q.mv[-1][1]
		var sg := 1.0 if i % 2 == 0 else -1.0
		q["ay1"] = [[e + 1.4, 0.0], [e + 2.4, 0.24 * sg], [e + 4.6, -0.20 * sg], [e + 6.8, 0.10 * sg]]
		if i % 2 == 0 and (q.fire as Array).is_empty():
			q["ay0"] = [[0.0, 0.0], [aimed(i) + 0.3, 0.0], [aimed(i) + 1.2, 0.35], [aimed(i) + 3.0, -0.30], [aimed(i) + 5.0, 0.2], [17.5, 0.0]]
		for j in q.mv.size():
			q.mv[j][4]["n"] = STRIDE[i][j][0]
			q.mv[j][4]["ft"] = STRIDE[i][j][1]
		acts.append(K.make(q))
	K.settle(acts)
	rounds = K.rounds(acts)
	DK.bay_open = 7.0
	DK.setup(bay(), base)
	foes = enemies()
	for f: Dictionary in foes:
		if f.has("by"):
			f["end"] = 99.0
			for r: Dictionary in rounds + DK.rounds:
				var e: Vector3 = (r.p as Vector3) + (r.d as Vector3) * float(r.L)
				var t1 := float(r.t) + float(r.L) / 95.0
				if Vector2(e.x, e.y).distance_to(f.at) < 0.45 and float(r.t) >= float(f.by) and t1 < float(f.end):
					f["end"] = t1
					f["vel"] = Vector3(r.d.x, r.d.y, 0).normalized() * 1.35 + Z * 0.2
			if float(f.end) > 90.0:
				print("DBG nobody kills ", f.at)
				f["vel"] = Vector3(0.1, 0, 0)
		fall(f)
		if f.has("hmg"):
			hmgs[f.at] = V.toss(V.gun_x(foe_up(f, f.end)), Vector3(2.6 if f.at.y > -5.0 else -2.4, -1.4, 3.4), Vector3(2.0, 5.0, 3.0), 3.0)
	var mid := func(y: float) -> float: return 0.84 + 0.10 * sin(y * 3.0)
	var line: Array = K.bags(-14.0, -6.3, -4.0) + K.bags(-14.0, -2.6, 0.2) + K.bags(-14.0, 0.8, 4.2)
	var nest: Array = K.bags(-8.0, -10.8, -7.7, 5, false)
	var bl: Array = []
	for i in SALVO.size():
		bl.append({"t": bm[i], "p": (SALVO[i][3] as Vector3) + Vector3(0.15 if i > 5 else -0.15, 0, -0.1), "size": 0.95})
	var spots: Array = []
	for c: Dictionary in acts + DK.bots.map(func(b): return b.gnd):
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				spots.append(q.s)
	var keep := func(e: Vector3) -> bool:
		for s: Vector3 in spots:
			if absf(s.x - e.x) < 0.62 and absf(s.y - e.y) < 0.58:
				return true
		return false
	K.burst_apart(line, bl, keep)
	K.burst_apart(nest, bl, keep)
	walls.append(line)
	walls.append(nest)
	walls.append(turned(K.bags(0.0, -1.25, 1.25, 5, true), Vector3(-4.55, 2.35, 0), PI))      # east side, two halves with the way in between them
	walls.append(turned(K.bags(0.0, -1.25, 1.25, 5, true), Vector3(-4.55, -2.75, 0), PI))
	walls.append(turned(K.bricks(0.0, -2.3, 2.3, mid), Vector3(-7.9, 4.65, 0), PI / 2.0))      # south side
	walls.append(turned(K.bricks(0.0, -0.9, 0.9, mid), Vector3(-7.8, -3.1, 0), 0.0))

static func turned(bs: Array, o: Vector3, a: float) -> Array:
	var X := Transform3D(Basis(Z, a), o)
	for b: Dictionary in bs:
		b["p"] = X * (b.p as Vector3)
		b["x"] = X.basis * (b.x as Vector3)
	return bs

# ================================================================ the picture
static func bot(n: int, t: float) -> Dictionary:      # 0-11 south, 12-23 east; world
	return podman(n, t) if n < 12 else DK.rob(n - 12, t)

static func out_(n: int, t: float) -> bool:      # in the open?
	return t > float(PODS[n / 2].open) - 0.02 if n < 12 else t > float(DK.bots[n - 12].off) + 0.35

static func squad(t: float) -> Array:
	setup()
	var o: Array = []
	var g := ground(t)
	for n in 24:
		if out_(n, t):
			var p := bot(n, t)
			p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
			o.append(p)
	return o

static var _st: Array = [-1.0, []]
static func stage(T: Dictionary, t: float) -> Array:      # walls, sandbags, men, pods, launcher; scene space
	if float(_st[0]) != t:
		var S: Array = []
		var g := ground(t)
		var o := Vector3(-g.x, -g.y, 0)
		for i in walls.size():
			K.draw_wall(S, T, "aw%d" % i, walls[i], t, o)
		for i in foes.size():
			var f: Dictionary = foes[i]
			if t > float(f.end) + 2.4:
				K.still(S, "af%d" % i, o, func(X: Array) -> void: V.build(X, T, foe(f, t)))
			else:
				var p := foe(f, t)
				p["root"] = Transform3D(Basis.IDENTITY, o) * (p.get("root", Transform3D.IDENTITY) as Transform3D)
				V.build(S, T, p)
		var first := S.size()
		for f: Dictionary in foes:
			if f.has("hmg"):
				var d := t - float(f.end)
				var X := V.gun_x(foe_up(f, t)) if d < 0.0 else V.at_x(hmgs[f.at], d)
				if d >= 0.0 or not f.has("up") or t > float(f.up) - 0.1:
					K.hmg(S, B.fx(T, X.origin, X.basis.x, X.basis.z))
				if d < 0.0 and (not f.has("up") or t > float(f.up)):
					K.tripod(S, T, X * Vector3(0.42, 0, -0.06), X.basis.get_euler().z)
		tube(S, T, t)
		draw_pods(S, T, t)
		R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, o))
		_st = [t, S]
	return _st[1]

static func tube(S: Array, T: Dictionary, t: float) -> void:      # twin missile tube on a stand; the first missile of the ship finds it
	var d := t - float(arms.boom[0])
	var X := Transform3D(Basis(Vector3(-0.80, 0.30, 0.52).normalized(), Vector3(-0.35, -0.94, 0.0).normalized(), Vector3(-0.80, 0.30, 0.52).cross(Vector3(-0.35, -0.94, 0.0)).normalized()).orthonormalized(), TUBE)
	if d > 0.0:
		var q := R.bounce(TUBE, Vector3(2.8, -1.8, 5.2), d, 0.17, 1.1, 0.12, 1.0)
		var x: Vector3 = (q[1] as Vector3).normalized()
		var y := x.cross(Z if absf(x.z) < 0.9 else Vector3(1, 0, 0)).normalized()
		X = Transform3D(Basis(x, y, x.cross(y)), q[0])
	var F := B.fx(T, X.origin, X.basis.x, X.basis.z)
	var pt := M.part(S, 1)
	var rp := [Color8(38, 42, 28), Color8(58, 63, 43), Color8(78, 84, 58), Color8(98, 104, 74), Color8(116, 122, 88), Color8(144, 150, 112)]
	for y: float in [-0.16, 0.16]:
		B.rod(pt, F, Vector3(-0.75, y, 0), Vector3(0.80, y, 0), 0.125, rp, 10)
		B.rod(pt, F, Vector3(0.70, y, 0), Vector3(0.805, y, 0), 0.090, V.GU, 10)
	B.bx(pt, F, -0.25, 0.20, -0.30, 0.30, -0.19, 0.17, rp, 0.02)
	if d < 0.0:
		for a: float in [0.4, 2.5, 4.6]:
			B.rod(pt, T, TUBE - Z * 0.15, Vector3(TUBE.x + 0.6 * cos(a), TUBE.y + 0.6 * sin(a), 0.02), 0.035, V.GU, 6)

static func scorch(S: Array, i: int, g: Vector2, d: float) -> void:      # burnt ground: its shape belongs to the hit, not to the camera; thin enough that two hits side by side stay a stain
	if d < 0.03:
		return
	var p: Vector3 = SALVO[i][3]
	var pt := M.part(S, 0)
	pt["bias"] = -50.0
	for e in 2:
		var w := PackedVector3Array()
		for n in 14:
			var a := TAU * n / 14.0
			var q := 1.25 * (1.0 - 0.36 * e) * (0.74 + 0.5 * K.hs(n + p.y * 3.0, e + p.x)) * minf(1.0, 0.5 + d * 6.0)
			w.append(Vector3(p.x - g.x + cos(a) * q, p.y - g.y + sin(a) * q, 0.004 + 0.002 * e + 0.0003 * i))
		pt.dec.append({"k": "poly", "w": w, "col": Color(0.13, 0.11, 0.08, (0.17 if e == 0 else 0.13) * (0.62 if i > 5 else 1.0)), "team": false, "n": Vector3.ZERO})

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	for i in SALVO.size():
		scorch(S, i, g, t - float(arms.boom[i]))
	for p in stage(T, t):
		var q := M.part(S, p.layer)
		for f in p.f:
			q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n
	var st := seen(t)
	seed_tubes(st)
	FX.shadow(S, st)
	var n := S.size()
	DK.packs(S, T, t, true)
	R._move(S, n, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	S.append_array(stage(T, t))
	var st := seen(t)
	seed_tubes(st)
	FX.ship(S, T, st)
	var first := S.size()
	DK.aboard(S, T, t)
	DK.packs(S, T, t)
	DK.fx(S, T, t)
	for i in SALVO.size():
		var q: Array = arms.fly[i]
		var d := t - float(q[0])
		if d >= 0.0 and d < 4.0:
			FX.missile(S, T, d, q[1], q[2], q[3], q[4])
		FX.blast(S, T, q[3], t - float(arms.boom[i]), 0.78)
	for q: Array in arms.sams:
		var d := t - float(q[0])
		if d >= 0.0 and d < 4.0:
			FX.missile(S, T, d, q[1], q[2], q[3], q[4])
		FX.blast(S, T, q[3], t - float(q[5]), 0.62, {"air": true})
	FX.flares(S, T, t, FLARES, func(t0, i): return FX.flare_port(base(t0), i))
	for k: String in shots:
		var o: Array = shots[k]
		FX.cannon(S, T, t, o.map(func(s): return s.t), func(_t0, i): return o[i].m, func(_t0, i): return o[i].hit)
	K.draw_rounds(S, T, t, rounds)
	K.steps(S, t, acts)
	for k in 6:
		pod_fx(S, T, k, t)
	for i in foes.size():
		var f: Dictionary = foes[i]
		foe_shots(S, T, t, f, i)
		var d := t - float(f.end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, V.pt(f.fall[0], "chest", V.STERNUM), (f.vel as Vector3).normalized() * -0.4 + Z * 0.3, d, 0.6, i + 2)
			V.thud(S, (V.at(f.fall, 0.8).pel as Vector3) * Vector3(1, 1, 0), d - 0.6, 0.30, 0.8)
	FX.downwash(S, T, t, base, Callable(), 0.8)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

static func foe_shots(S: Array, T: Dictionary, t: float, f: Dictionary, seed: int) -> void:
	if not f.has("stand"):
		K.foe_shots(S, T, t, f, seed)
		return
	var pt := M.part(S, 8)
	for b: Array in f.b:
		for j in int(b[1]):
			var t0 := float(b[0]) + 0.1 * j
			var d := t - t0
			if d < 0.0 or d > 0.5 or t0 > float(f.end):
				continue
			var p := V.gun_x(foe_up(f, t0)) * Vector3(0.86, 0, 0)
			var x := ((b[2] as Vector3) - p).normalized()
			var L := p.distance_to(b[2]) - 0.62
			if d < 0.045:
				R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
			var a := 109.0 * d
			if a < L:
				var q1 := minf(L, a + 1.7)
				M.cyl(pt, T, p + x * (a + q1) * 0.5, x, 0.012, (q1 - a) * 0.5, 4, R.flat(Color8(214, 240, 120)), {"edge": false})
			else:
				R.sparks(S, T, p + x * L, d - L / 109.0, 7, 3.0, -x + Vector3(0, 0, 0.5), 0.30, j + seed)

static func pod_fx(S: Array, T: Dictionary, k: int, t: float) -> void:
	var q: Dictionary = PODS[k]
	var c := Vector3(q.at.x, q.at.y, 0)
	var d := t - float(q.rel) - FALL
	var pt := M.part(S, 8)
	if d > 0.0 and d < 2.6:
		var rp := B.ramp([[38, 34, 28], [56, 50, 41], [76, 68, 56], [94, 85, 70], [110, 100, 84], [132, 122, 104]])
		if d < 1.6:
			for j in 26:      # earth
				var h := K.hs(j, k * 7.1)
				var h2 := K.hs(j * 3.1, k * 3.3)
				var a := j * 2.399 + k
				var v := Vector3(cos(a), sin(a), 0) * (1.6 + 3.2 * h) + Z * (3.4 + 3.6 * h2)
				var o := R.bounce(c + Vector3(cos(a), sin(a), 0) * 0.62, v, d, 0.02, 0.9, 0.18, h * 6.0)
				var z := 0.035 + 0.055 * h2
				M.cyl(pt, T, o[0], o[1], z, z * 0.8, 5, rp, {"edge": false})
		for j in 16:      # ring of dust
			var life := 1.5 + 0.9 * fposmod(j * 0.618, 1.0)
			if d < life:
				var u := d / life
				var a := j * TAU / 16.0 + 0.4 * sin(j * 3.1 + k)
				var r := 0.7 + (1.7 + 0.5 * sin(j * 5.0)) * (1.0 - pow(1.0 - u, 3.0))
				R.puff(pt, c + Vector3(cos(a) * r, sin(a) * r, 0.12 + 0.55 * sqrt(u)), 0.22 + 0.62 * sqrt(u), Color(0.55, 0.49, 0.39, 0.30 * (1.0 - u) * (1.0 - 0.6 * u)))
	var o := t - float(q.open)
	if o > -0.02 and o < 0.5:      # bolts blow
		for a: float in [52.0, 128.0, 232.0, 308.0]:
			var e: Vector3 = (land[k] as Transform3D) * P2.pt3(a, 0.63, 0.8)
			R.flash(S, e, o, 0.22, 0.07)
			R.sparks(S, T, e, o, 7, 3.4, (e - c - Vector3(0, 0, 0.6)).normalized(), 0.35, int(a) + k)
	if o > 0.22 and o < 1.0:      # petals slap the ground
		for a in 4:
			var e: Vector3 = (land[k] as Transform3D) * P2.pt3(90.0 * a, 1.5, 0.02)
			K.soft(pt, e, o - 0.22, 0.26, (e - c).normalized() * 0.4, 0.7, 0.16)
	if o > 0.3:      # hot jets keep smoking for a while
		var fade := 1.0 - R.ss(16.0, 22.0, t)
		if fade > 0.0:
			for s: float in [90.0, -90.0]:
				var e: Vector3 = (land[k] as Transform3D) * P2.pt3(s, 2.02, 0.42)
				R.smoke(S, e, t + 0.13 * k, 0.19, 3.2, Color(0.4, 0.4, 0.41, 0.26 * fade), 0.85, float(q.open) + 0.3)
