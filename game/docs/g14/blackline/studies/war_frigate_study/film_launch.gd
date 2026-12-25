extends RefCounted
## Story "launch": the spine opens, the floors carry the dropships out, fourteen lift off in pairs, the Anvil with a Juggernaut follows, the spine shuts. One clock for all shots.
const V = preload("film.gd")
const W = preload("whole.gd")
const FX = preload("../blackline_study/ship_fx.gd")
const R = preload("../blackline_study/rig.gd")
const FA = Color(0.30, 0.55, 1.0)
const FB = Color(0.78, 0.92, 1.0)
const UP := Vector3(0, 0, 1)
const TOPZ := 18.15                  # treads of the sliding floors
const PADZ := 18.6                   # heavy pad
const TA := 34.6                     # the Anvil lets go
const TC := 41.6                     # the spine starts to shut
static var shot := {}
static var HOME := false      # film_home.gd: the same ship and the same moves, coming back
const HC := 22.8                     # there the spine starts to shut

static func shots() -> Array: return [
	{"name": "a_open", "t0": 0.0, "t1": 6.6, "shadow": [Vector3(0, 0, 10), 262.0, 7000], "drift": Vector2(-1.5, 0.5)},
	{"name": "b_aisle", "t0": 6.6, "t1": 12.0, "shadow": [Vector3(20, 0, 28), 120.0, 7000]},
	{"name": "c_floor", "t0": 8.2, "t1": 13.5, "set": "close", "shadow": [Vector3(30, -14, 26), 46.0, 6000]},
	{"name": "d_lift", "t0": 15.7, "t1": 24.3, "set": "close", "shadow": [Vector3(36, -4, 34), 58.0, 7000], "amb": 0.34},
	{"name": "e_wave", "t0": 23.4, "t1": 32.6, "shadow": [Vector3(0, 0, 40), 175.0, 7000], "amb": 0.34},
	{"name": "f_heavy", "t0": 31.6, "t1": 41.0, "shadow": [Vector3(-125, 0, 45), 62.0, 7000], "amb": 0.34},
	{"name": "g_away", "t0": 40.6, "t1": 50.8, "shadow": [Vector3(0, 0, 10), 262.0, 7000], "drift": Vector2(1.2, 0)},
	{"name": "chk", "t0": 0.0, "t1": 52.0, "set": "close", "shadow": [Vector3.ZERO, 10.0]},      # only for film_check.py
]
static func camera(sh: Dictionary, t: float) -> Dictionary:
	var u: float = (t - sh.t0) / (sh.t1 - sh.t0)
	var e := smoothstep(0.0, 1.0, u)
	match String(sh.name):
		"a_open": return {"eye": Vector3(480, 365, 285).lerp(Vector3(420, 345, 262), e), "at": Vector3(16, 0, 6), "fov": 46.0, "roll": 6.0}
		"b_aisle": return {"eye": Vector3(lerpf(119.0, 112.0, e), 0, lerpf(33.2, 32.0, e)), "at": Vector3(0, 0, 26.0), "fov": 74.0}
		"c_floor": return {"eye": Vector3(54.5, 1.6, 23.8).lerp(Vector3(53.6, 0.8, 22.4), e), "at": Vector3(33.0, -27.0, 21.5).lerp(Vector3(35.0, -18.0, 21.8), e), "fov": 72.0}
		"d_lift": return {"eye": Vector3(57.0, 1.2, 20.6).lerp(Vector3(56.2, 0.8, 20.2), e), "at": Vector3(37.0, -11.0, 22.4) + pos(2, t) * Vector3(0.8, 1, 0.92), "fov": 70.0}
		"e_wave": return {"eye": Vector3(-149.0, 19.0, 63.0).lerp(Vector3(-146.0, 15.0, 66.0), e), "at": Vector3(40, 0, 38).lerp(Vector3(60, 0, 54), e), "fov": 62.0}
		"f_heavy":
			var p := heavy(t).origin - Vector3(-135, 0, PADZ)
			return {"eye": Vector3(-101, 15.0, 23.5).lerp(Vector3(-100, 13.5, 23.0), e), "at": Vector3(-135, 0, 23.5) + p * Vector3(0.8, 1, 0.92), "fov": 64.0}
	if sh.name == "chk": return {"eye": Vector3(300, 0, 100), "at": Vector3.ZERO, "fov": 50.0}
	return {"eye": Vector3(-430, 235, 215).lerp(Vector3(-470, 225, 200), e), "at": Vector3(130, 0, 88), "fov": 54.0, "roll": -4.0}

# ------------------------------------------------------------ what never moves
static func scenery(kind: String) -> Array:
	var S: Array = []
	var st := {"door": 0.0, "thrust": 0.6, "fine": 0.0, "film": 1, "ships": false}
	if kind == "close": st["nohang"] = [[1, -1.0], [2, -1.0], [3, -1.0]]
	W.outside(S, V.T, st)
	W.F._ribs([], V.T)
	var pr: Array = []
	W.F._doors(pr, V.T, {"door": 0.0})
	S.append(pr[16])      # tracks on the shoulders
	if kind == "close":
		for i in [1, 2, 3]:
			var n0: int = S.size()
			W.H.NO = 2 * i + 1
			W.H.MARK = [["room", 0]]
			W.H.rng.seed = 7
			W.H.room(S, 14.3, 24.0, true, 1)
			W.H.backwall(S, [5.9, 0.0])
			W.H.sidewall(S, 4)
			W.H.lift(S, [18.1, -5.0], 14.3)
			W.H.hall(S)
			W.K.fc(W.M.part(S), V.T, [Vector3(17, -24, 32), Vector3(-17, -24, 32), Vector3(-17, -45.5, 32), Vector3(17, -45.5, 32)], Vector3(0, -35, 40), W.F.BK)
			W.K.move(S, n0, V.at(Vector3(bx(i), 0, 0)))
	return S

# ------------------------------------------------------------ the clock
static func bx(i: int) -> float: return W.F.bx(i)
static func down(i: int, s: float) -> float: return 7.0 + i * 1.5 + (0.4 if s > 0.0 else 0.0)      # feet on the floor
static func slide0(i: int, s: float) -> float:
	if HOME: return down(i, s) + 2.6
	return 6.4 + i * 0.75 + (0.28 if s > 0.0 else 0.0)
const SL := 5.0
static func out(i: int, s: float, t: float) -> float: return absf((1.0 if HOME else 0.0) - V.glide((t - slide0(i, s)) / SL))
static func go_(i: int, s: float) -> float: return 16.6 + i * 1.35 + (0.35 if s > 0.0 else 0.0)      # weight off the legs
static func door(i: int, t: float) -> Array:      # [lifted out of its seat, slid aside]; stern first, shut again bow first
	var a := t - 0.7 - (7 - i) * 0.42
	var c := t - (HC if HOME else TC) - i * 0.35
	if HOME and c < 0.0: return [1.0, 1.0]
	if c < 0.0: return [smoothstep(0.0, 0.55, a), V.glide((a - 0.65) / 4.6)]
	return [1.0 - smoothstep(4.75, 5.3, c), 1.0 - V.glide(c / 4.6)]

# ------------------------------------------------------------ one dropship
static func way(s: float) -> Dictionary:
	return FX.path("launch%d" % int(s), [[0, 0, 0, 0, 0], [0.7, 0, 0, 0.22, 0], [2.6, 0, 0, 5.2, 0], [5.4, 0, 0, 25, 0], [6.5, 3.5, 0, 31, 0], [8.0, 24, s * 0.5, 39, 0], [10.3, 82, s * 5, 55, s * 4], [13.3, 190, s * 19, 84, s * 7], [17.0, 350, s * 42, 122, s * 8], [24.0, 680, s * 92, 195, s * 8]], 27.0, {"out": true, "nose": 0.55, "bob": 0.55, "mass": 0.34})
static func pos(i: int, t: float) -> Vector3:
	var a := t - go_(i, -1.0)
	return Vector3(FX._v(way(-1.0), "x", a), FX._v(way(-1.0), "y", a), FX._v(way(-1.0), "z", a))
static func craft(i: int, s: float, t: float, fine := 0.0) -> void:
	var a := t - go_(i, s)
	var g := out(i, s, t)
	var base := V.at(Vector3(bx(i) + 0.6, s * lerpf(34.8, 12.2, g), TOPZ))
	var st: Dictionary = FX.fly(way(s), a, {"fine": fine, "seed": i * 2 + int(s > 0.0), "base": base})
	if (st.X as Transform3D).origin.x > 900.0: return
	var X: Transform3D = st.X
	var e := t - slide0(i, s)      # the floor starts and stops: the hull leans on its legs
	var ac := (out(i, s, t + 0.12) - 2.0 * g + out(i, s, t - 0.12)) / 0.0144 * 22.6
	var ro := s * (0.010 * ac + 0.014 * V.ring(e - SL, 1.5, 2.6))
	var sag := -0.05 * V.ring(e - SL, 2.0, 3.0)
	var li := [0.45, 0.15, 0.0, 0.30]      # order in which the four are lit
	var pl: Array = []
	var tl: Array = []
	var off := R.ss(-0.9, 0.35, a)
	ro += (0.016 * sin(a * 7.0) * off * (1.0 - R.ss(0.3, 1.6, a)))
	for k in 4:
		var b: float = a + 3.4 - li[k]
		var idle := FX.light_up(b) if b > 0.0 else 0.0
		pl.append(lerpf(idle + 0.45 * R.ss(-1.2, 0.0, a) + 0.03 * sin(a * 9.0 + k * 1.7) * float(b > 0.6), st.plumes[k], R.ss(-0.1, 0.7, a)))
		var q: float = (a + 4.7 - 0.12 * [2, 0, 3, 1][k]) / 0.8      # each nozzle runs through its travel before it is lit
		tl.append(0.5 * sin(clampf(q, 0.0, 1.0) * TAU) + float(st.tilts[k]) * R.ss(0.3, 1.2, a))
	X = Transform3D(Basis(Vector3(1, 0, 0), ro) * X.basis, X.origin + Vector3(0, 0, sag - 0.04 * R.ss(-3.0, -2.0, a) * (1.0 - off)))
	st["X"] = FX.shake(X, t, 0.9 * R.ss(-3.0, -1.6, a) * (1.0 - R.ss(1.0, 2.2, a)))
	st["plumes"] = pl
	st["tilts"] = tl
	st["gear"] = 1.0 - clampf((a - 2.3) / 1.9, 0.0, 1.0)
	st["glow"] = a < 6.0
	st["t"] = t
	V.ship(st)
	for k in 4: V.vapour(base * FX.engine(k) + Vector3(0, 0, -2.6), Vector3(0.0, 0.2 * s, -1.0), a + 3.75 - li[k], 1.0, k + i * 5.0, 0.8, 0.5)      # cold gas blown through before the fire

static func home_way(s: float) -> Dictionary:      # over the stern, down past the bridge, a hard flare over the floor; feet down at 18
	return FX.path("home%d" % int(s), [[0, -900, s * 105, 420, -s * 6], [3, -620, s * 68, 330, -s * 6], [7, -290, s * 20, 215, -s * 4], [10, -118, s * 3, 135, 0], [11.7, -55, 0, 92, 0], [13.4, -16, 0, 50, 0], [14.8, -2.5, 0, 24, 0], [16.2, 0, 0, 8.5, 0], [18, 0, 0, 0, 0], [22, 0, 0, 0, 0]], 24.0, {"in": true, "nose": 0.55, "bob": 0.5, "mass": 0.34, "touch": [18.0, 1.3]})
static func home_craft(i: int, s: float, t: float, fine := 0.0) -> void:
	var a := t - down(i, s)
	if a < -17.5: return
	var g := out(i, s, t)
	var base := V.at(Vector3(bx(i) + 0.6, s * lerpf(34.8, 12.2, g), TOPZ))
	var st: Dictionary = FX.fly(home_way(s), minf(a, 3.8) + 18.0, {"fine": fine, "seed": i * 2 + int(s > 0.0), "base": base})
	var X: Transform3D = st.X
	var e := t - slide0(i, s)
	var ac := (out(i, s, t + 0.12) - 2.0 * g + out(i, s, t - 0.12)) / 0.0144 * 22.6
	X = Transform3D(Basis(Vector3(1, 0, 0), s * (0.010 * ac - 0.014 * V.ring(e - SL, 1.5, 2.6))) * X.basis, X.origin + Vector3(0, 0, -0.04 * V.ring(e - SL, 2.0, 3.0) - 0.05 * R.ss(0.5, 1.6, a)))
	var pl: Array = []
	var tl: Array = []
	for k in 4:
		var off: float = 1.25 + [0.45, 0.15, 0.0, 0.30][k]      # weight on the legs, then shut down one after another
		pl.append(lerpf(float(st.plumes[k]), 0.32, R.ss(-0.1, 0.9, a)) * (1.0 - R.ss(off, off + 0.45, a)))
		tl.append(float(st.tilts[k]) * (1.0 - R.ss(-0.6, 0.4, a)))
	st["X"] = FX.shake(X, t, 0.7 * R.ss(-3.0, -1.0, a) * (1.0 - R.ss(0.2, 1.6, a)))
	st["plumes"] = pl
	st["tilts"] = tl
	st["gear"] = R.ss(-5.6, -3.7, a)
	st["glow"] = a > -5.0
	st["t"] = t
	V.ship(st)
	for k in 4: V.vapour(base * FX.engine(k) + Vector3(0, 0, -2.4), Vector3(0.0, 0.2 * s, -1.0), a - 1.75 - [0.45, 0.15, 0.0, 0.30][k], 1.0, k + i * 5.0, 0.7, 0.45)      # the lines are blown clear

# ------------------------------------------------------------ the Anvil on the heavy pad, a Juggernaut in its arms
static func heavy(t: float) -> Transform3D:
	var P := FX.path("heavy", [[0, 0, 0, 0, 0], [1.1, 0, 0, 0.25, 0], [3.6, 0, 0, 5.0, 0], [7.2, 0.5, 0, 24, 0], [9.0, 5, 0, 33, 0], [11.5, 32, 0, 45, 0], [15.0, 110, 0, 66, 0], [20.0, 270, 0, 100, 0]], 24.0, {"out": true, "nose": 0.4, "bob": 0.4, "mass": 0.55})
	var X: Transform3D = FX.fly(P, t - TA).X
	return Transform3D(X.basis, X.origin + Vector3(-135.0, 0, PADZ))
static func anvil(t: float) -> void:
	var a := t - TA
	var zs := snappedf(lerpf(5.95, 5.60, R.ss(-4.2, -2.4, a)), 0.05)      # it kneels on its legs until the arms can close round the mech
	var gd := snappedf(1.0 - clampf((a - 3.0) / 2.4, 0.0, 1.0), 1.0 / 24.0)
	var id := V.piece("anvil %.2f %.3f" % [zs, gd], func(S: Array) -> void: W.A.anvil(S, V.T, {"cargo": "mech", "legs": 0.001, "gear": gd, "zs": zs, "tz": 0.0}))
	var X := heavy(t)
	X = FX.shake(X, t, 1.0 * R.ss(-2.0, -0.6, a) * (1.0 - R.ss(1.5, 3.0, a)))
	V.put(id, X)
	var su := 0.0
	for k in 4:
		var e: Array = W.A.ENG[k]
		var b: float = a + 3.2 - [0.45, 0.15, 0.0, 0.30][k]
		var p: float = (FX.light_up(b) if b > 0.0 else 0.0) + 0.55 * R.ss(-1.3, 0.2, a)
		p = minf(p, 0.95) * (1.0 - 0.25 * R.ss(4.0, 8.0, a)) + 0.02 * sin(a * 9.0 + k)
		if p > 0.02: V.flame(X * Vector3(e[0], float(e[1]) * W.A.ER, zs - 0.35), -X.basis.z, 1.05, p, t, 90 + k, FA, FB)
		su += p * 0.25
	V.lamp(X * Vector3(0, 0, 1.2), 6.0, Color(0.42, 0.66, 1.0), su)
	var u := fposmod(t, 1.0)
	V.beacon(X * Vector3(0, 0, zs + 2.2), Color(1.0, 0.12, 0.08), exp(-pow((u - 0.10) / 0.055, 2.0)))

# ------------------------------------------------------------ doors, floors, lights
static func doors(t: float) -> void:
	for lit in 2:
		if V.ids.has("leaf0 0 %d" % lit): continue
		var S: Array = []
		W.F.rng.seed = 5
		W.F._doors(S, V.T, {"door": 0.0})
		if lit: for p in S.slice(0, 16): for d in p.dec: if d.col.r > 0.4 and d.col.g < 0.2: d.col = W.F.REDL
		for k in 16: V.given("leaf%d %d %d" % [k / 2, k % 2, lit], [S[k]])
	for i in 8:
		var o := door(i, t)
		var m := 3.2 if i % 2 == 0 else -3.2
		for j in 2:
			var s := -1.0 if j == 0 else 1.0
			var a := m * 0.999 + s * 0.18
			var on := 1 if (o[0] > 0.0 or not HOME and t > 0.35 and t < TC) else 0
			V.put(V.ids["leaf%d %d %d" % [i, j, on]], V.at(Vector3(0, s * o[1] * (24.8 - s * a), 0.32 * o[0])))
		var age := t - 0.7 - (7 - i) * 0.42 if not HOME else -1.0
		for k in 5:      # the seal lets go: gas escapes along the seam
			V.vapour(Vector3(bx(i) - 14.0 + k * 7.0, m, 38.6), Vector3(0, 0.8 if k % 2 else -0.8, 1.0), age - 0.05 - 0.04 * k, 1.5, i * 7.0 + k, 1.0, 1.5)
static func floors(t: float, real: Array, near := false) -> void:
	for i in 7:
		for s: float in [-1.0, 1.0]:
			var g := out(i, s, t)
			var y := s * lerpf(34.8, 12.2, g)
			var is_real: bool = [i, s] in real
			if is_real: V.put(V.piece("tray real", func(S: Array) -> void: W.H.tray(S, 0.0)), V.at(Vector3(bx(i), y, 0)))
			else: V.put(V.piece("tray", func(S: Array) -> void: _tray(S)), V.at(Vector3(bx(i), y, 0)))
			var ext := 22.6 * g
			for k in 3:      # three-part arms, folded inside the floor until it moves
				var id := V.piece("arm%d" % k, func(S: Array) -> void:
					var h := 0.34 - k * 0.07
					W.H.b(W.M.part(S), -h, h, -4.1, 4.1, 17.5 - h, 17.5 + h, [W.F.N2, W.I.STL, W.H.SHUT][k], 0.04))
				for x: float in ([-9.0, 13.2] if is_real else [-9.0, 9.0]): if ext > 0.05: V.put(id, V.at(Vector3(bx(i) + x, s * (45.2 - 4.1 - ext * (k + 0.5) / 3.0), 0)))
			if is_real:
				var vc := snappedf(absf(y), 0.05)
				V.put(V.piece("chain %.2f" % vc, func(S: Array) -> void: W.H.chain(S, vc)), V.at(Vector3(bx(i), 0, 0)))
			var e := t - slide0(i, s)      # amber lamp over the opening turns while its floor moves
			if e > -1.2 and e < SL + 0.6:
				var ph := fposmod(e * 1.3 + i * 0.21, 1.0)
				var k := 0.25 + 0.75 * pow(maxf(0.0, cos(TAU * ph)), 3.0)
				for x: float in [-14.5, 14.5]: V.beacon(Vector3(bx(i) + x, s * 23.4, 33.6), Color(1.0, 0.58, 0.12), k, 1.15)
				if near: V.lamp(Vector3(bx(i) + 14.5, s * 22.6, 33.0), 4.0, Color(1.0, 0.55, 0.14), 0.8 * k)
			if absf(e - SL) < 1.0: for x: float in [-13.0, 13.0]: V.vapour(Vector3(bx(i) + x, y - s * 10.3, 17.4), Vector3(0, -s, 0.35), e - SL, 0.9, i * 3.0 + x, 0.9, 0.7)      # locks go home
static func _tray(S: Array) -> void:      # the floor from frigate_model.gd, middle at y = 0
	var f0: int = S.size()
	W.F._tray(S, V.T, 0.0, 1.0, 0.0)
	W.K.move(S, f0, V.at(Vector3(0, -34.8, 0)))

static func frame(sh: Dictionary, t: float) -> void:
	var close: bool = sh.get("set", "") == "close"
	var real: Array = [[1, -1.0], [2, -1.0], [3, -1.0]] if close else []
	if not (close and t < 14.0): doors(t)
	else: doors(maxf(t, 9.5))
	floors(t, real, close or sh.name == "b_aisle")
	for i in 7:
		for s: float in [-1.0, 1.0]:
			if sh.name == "chk" or t > 4.0 or t > 0.7 + (7 - i) * 0.42: craft(i, s, t, 1.0 if close and absf(i - 2.0) < 1.5 else 0.0)
	if close: for i in [1, 2, 3]: for x: float in [-8.0, 8.0]: V.lamp(Vector3(bx(i) + x, -37.0, 30.6), 9.0, Color(1.0, 0.90, 0.74), 0.50)      # the hangar lights
	if t > 1.0: anvil(t)
