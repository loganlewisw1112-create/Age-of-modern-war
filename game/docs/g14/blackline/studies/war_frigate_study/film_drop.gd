extends RefCounted
## Story "drop": high over a planet the belly opens, the overhead arms lower six Anvils with their tanks and push them off pair by pair, the doors fold shut again.
const V = preload("film.gd")
const BE = preload("belly.gd")
const FX = preload("../blackline_study/ship_fx.gd")
const R = preload("../blackline_study/rig.gd")
const H = BE.H
const F = BE.F
const I = BE.I
const M = BE.M
const UP := Vector3(0, 0, 1)
const N := Vector3(0, 1, 0)
const FA := Color(0.30, 0.55, 1.0)
const FB := Color(0.78, 0.92, 1.0)
const XS := [38.6, 12.0, -14.7]      # the three pairs, bow first
const VV := 11.4
const Z0 := -33.4                    # ground line of an Anvil while it is stowed
const Z1 := -37.4                    # let down, ready to go
const T0 := 1.4                      # the first doors move
const SUN := [38.0, -66.0]
static var shot := {}

static func shots() -> Array: return [
	{"name": "a_belly", "t0": 0.0, "t1": 7.0, "shadow": [Vector3(12, 0, -34), 90.0, 7000], "sun": SUN, "amb": 0.40, "drift": Vector2(1.0, 0.3)},
	{"name": "b_bay", "t0": 3.4, "t1": 10.2, "shadow": [Vector3(12, 0, -32), 56.0, 7000], "sun": SUN, "amb": 0.40, "drift": Vector2(1.6, 0)},
	{"name": "c_arms", "t0": 10.0, "t1": 16.9, "shadow": [Vector3(34, 5, -34), 42.0, 7000], "sun": SUN, "amb": 0.40, "drift": Vector2(1.6, 0)},
	{"name": "d_fall", "t0": 15.0, "t1": 24.4, "shadow": [Vector3(12, 0, -50), 95.0, 7000], "sun": SUN, "amb": 0.40, "drift": Vector2(1.0, 0.3)},
	{"name": "e_away", "t0": 22.0, "t1": 29.6, "shadow": [Vector3(60, 0, -60), 250.0, 7000], "sun": SUN, "amb": 0.40, "drift": Vector2(1.2, 0)},
	{"name": "f_shut", "t0": 25.4, "t1": 31.6, "shadow": [Vector3(12, 0, -34), 90.0, 7000], "sun": SUN, "amb": 0.40, "drift": Vector2(1.0, 0.3)},
	{"name": "chk", "t0": 0.0, "t1": 34.0, "shadow": [Vector3.ZERO, 10.0]},
]
static func camera(sh: Dictionary, t: float) -> Dictionary:
	var u: float = (t - sh.t0) / (sh.t1 - sh.t0)
	var e := smoothstep(0.0, 1.0, u)
	match String(sh.name):
		"a_belly": return {"eye": Vector3(110, 72, -108).lerp(Vector3(94, 58, -101), e), "at": Vector3(18, 0, -36), "fov": 58.0, "roll": -5.0}
		"b_bay": return {"eye": Vector3(-26.0, 1.0, -23.4).lerp(Vector3(-24.6, 0.6, -24.0), e), "at": Vector3(18, 0, -37), "fov": 78.0}
		"c_arms": return {"eye": Vector3(51.0, -9.6, -31.0).lerp(Vector3(50.6, -9.0, -34.0), e), "at": Vector3(36.5, 8.6, -30.5).lerp(Vector3(35.0, 8.0, -38.5), smoothstep(0.35, 1.0, u)), "fov": 72.0}
		"d_fall": return {"eye": Vector3(112, 54, -92).lerp(Vector3(118, 70, -118), e), "at": Vector3(24, 0, -42).lerp(Vector3(66, 0, -82), e), "fov": 62.0, "roll": -4.0}
		"e_away": return {"eye": Vector3(20, 165, -122).lerp(Vector3(10, 172, -112), e), "at": Vector3(95, 0, -72).lerp(Vector3(215, 0, -106), u), "fov": 64.0, "roll": 3.0}
		"f_shut": return {"eye": Vector3(-78, 70, -104).lerp(Vector3(-92, 78, -112), e), "at": Vector3(14, 0, -36), "fov": 58.0, "roll": 5.0}
	return {"eye": Vector3(300, 0, 100), "at": Vector3.ZERO, "fov": 50.0}
static func q(x: float, v: float, z: float) -> Vector3: return Vector3(x, -v, z)

# ------------------------------------------------------------ what never moves
static func scenery(_kind: String) -> Array:
	var S: Array = []
	BE.start(V.T)
	BE.TAN = false
	F.build(S, V.T, {"door": 0.0, "thrust": 0.5, "tower": "", "ships": false})
	BE.hole(S, S.size(), BE.D0, BE.D1, BE.DW + 0.9, -33.0)
	BE.drop(S, true)
	return S

# ------------------------------------------------------------ the clock
static func open(i: int, t: float) -> float:      # one of three pairs of doors, bow first; shut again stern first
	return V.glide((t - T0 - (2 - i) * 0.75) / 4.6, 0.2) - V.glide((t - 24.4 - i * 0.5) / 4.6, 0.2)
static func go(i: int, s: float) -> float: return 14.6 + i * 1.9 + (0.45 if s > 0.0 else 0.0)      # hooks open
static func low(i: int, s: float, t: float) -> float: return lerpf(Z0, Z1, V.glide((t - (go(i, s) - 5.2)) / 3.4, 0.2))
static func way(s: float) -> Dictionary:      # pushed clear, falls, catches itself on its engines, then noses over and goes
	return FX.path("drop%d" % int(s), [[0, 0, 0, 0, 0], [0.8, 0, 0, -1.9, 0], [2.0, 0, 0, -8.5, 0], [3.6, 0.5, 0, -23, 0], [5.4, 7, 0, -40, 0], [7.4, 34, s * 1.5, -57, s * 2], [10.0, 105, s * 8, -82, s * 5], [14.0, 270, s * 26, -132, s * 7], [20.0, 590, s * 70, -235, s * 8]], 24.0, {"out": true, "nose": 0.6, "bob": 0.25, "mass": 0.45})

# ------------------------------------------------------------ one Anvil
static func anvil(i: int, s: float, t: float) -> void:
	var a := t - go(i, s)
	var X := Transform3D(Basis.IDENTITY, q(XS[i], s * VV, low(i, s, t)))
	if a > 0.0:
		var st: Dictionary = FX.fly(way(-s), a)
		var k := smoothstep(0.6, 2.4, a)      # the arms hold it level until it is clear of them
		var f := (st.X as Transform3D)
		var p := Vector3(FX._v(way(-s), "x", a), FX._v(way(-s), "y", a), FX._v(way(-s), "z", a))
		X = Transform3D(Basis.IDENTITY.slerp(f.basis.orthonormalized(), k), X.origin + p.lerp(f.origin, k))
	if X.origin.x > 700.0: return
	V.tag = "anvil %d %d" % [i, int(s)]
	var load_ := "ifv" if i == 2 else "hunter_tank"
	var tz := 2.25 if i == 2 else 2.45
	V.put(V.piece("anvil " + load_, func(S: Array) -> void: BE.anvil(S, 0.0, 0.0, 0.0, {"cargo": "tank", "hide_cargo": 1.0, "plume": 0.0, "tz": tz}, load_)), FX.shake(X, t, 0.6 * R.ss(-1.6, -0.6, a) * (1.0 - R.ss(2.0, 3.6, a))))
	var su := 0.0
	for k in 4:
		var e: Array = BE.A.ENG[k]
		var b: float = a + 1.9 - [0.45, 0.15, 0.0, 0.30][k]
		var p: float = (0.34 * FX.light_up(b) if b > 0.0 else 0.0) * (1.0 - 0.55 * R.ss(0.0, 0.5, a) * (1.0 - R.ss(1.6, 2.4, a)))      # idling while it falls free
		p += 0.62 * R.ss(1.7, 3.0, a) + 0.02 * sin(a * 9.0 + k)
		if p > 0.03: V.flame(X * Vector3(e[0], float(e[1]) * BE.A.ER, 5.7 - 0.45), -X.basis.z, 1.05, minf(p, 1.0), t, 60 + i * 10 + k, FA, FB)
		if a < 0.0: V.vapour(X * Vector3(e[0], float(e[1]) * BE.A.ER, 4.6), Vector3(0, 0, -1), a + 2.3 - 0.1 * k, 0.9, k + i * 5, 0.7, 0.5)
		su += p * 0.25
	V.lamp(X * Vector3(0, 0, 1.0), 6.0, Color(0.42, 0.66, 1.0), su)
	if a > -4.0:
		var w := fposmod(t + i * 0.13, 1.0)
		V.beacon(X * Vector3(0, 0, 5.7 + 2.2) if a > 2.0 else X * Vector3(-5.0, 0, 5.7 + 1.6), Color(1.0, 0.12, 0.08), exp(-pow((w - 0.10) / 0.055, 2.0)) * smoothstep(1.5, 2.5, a))

# ------------------------------------------------------------ the arms over it
static func arms(i: int, s: float, t: float) -> void:
	var a := t - go(i, s)
	var z := low(i, s, t)
	var up := V.glide((a - 1.5) / 4.0, 0.2)
	z = lerpf(z, Z0, up)
	var push := 1.25 * clampf(1.9 / 0.8 * a / 1.25, 0.0, 1.0) * (1.0 - smoothstep(1.0, 1.7, a)) if a > 0.0 else 0.0
	if a > 0.0: push = minf(push, maxf(0.0, -FX._v(way(-s), "z", a)) - 0.02 if a < 0.9 else push)      # the pistons never run ahead of what they push
	V.tag = "arms %d %d" % [i, int(s)]
	var zz := snappedf(z, 0.02)
	var hk := snappedf(R.ss(-0.40, -0.02, a) * (1.0 - up), 0.05)
	var ps := snappedf(maxf(push, 0.0), 0.02)
	V.put(V.piece("arms %.2f %.2f %.2f" % [zz, hk, ps], func(S: Array) -> void: BE.grab(S, 0.0, 0.0, zz, hk, ps)), V.at(q(XS[i], s * VV, 0.0)))
	for e: float in [-3.4, 0.2]:
		for o: float in [-1.0, 1.0]: V.vapour(q(XS[i] + e, s * VV + o * 1.9, low(i, s, go(i, s)) + 5.6), Vector3(0, -o, 0.1), a + 0.2, 0.7, i * 9 + e + o, 0.45, 0.6)
# ------------------------------------------------------------ doors and lamps
static func doors(t: float) -> void:
	for i in 3:
		V.tag = "doors %d" % i
		var u := snappedf(open(i, t), 0.004)
		V.put(V.piece("belly %d %.3f" % [i, u], func(S: Array) -> void: BE.doors(S, i, u)), Transform3D.IDENTITY)
		var w := (BE.D1 - BE.D0) / 3.0
		for k in 7:      # the seal lets go
			V.vapour(q(BE.D0 + (i + (k + 0.5) / 7.0) * w, 0.0, BE.FD - 1.6), Vector3(0, 0.7 if k % 2 else -0.7, -1.0), t - T0 - (2 - i) * 0.75 + 0.35 - 0.04 * k, 1.4, i * 7 + k, 1.2, 1.5)
		var moving := absf(open(i, t + 0.05) - open(i, t - 0.05)) > 0.0002
		for s: float in [-1.0, 1.0]:
			if moving:
				var ph := fposmod(t * 1.3 + i * 0.31 + s * 0.2, 1.0)
				var k := 0.25 + 0.75 * pow(maxf(0.0, cos(TAU * ph)), 3.0)
				V.beacon(q(BE.D0 + (i + 0.5) * w, s * 23.3, BE.FD - 5.9), Color(1.0, 0.58, 0.12), k, 1.1)
				V.lamp(q(BE.D0 + (i + 0.5) * w, s * 22.0, BE.FD - 5.0), 4.0, Color(1.0, 0.55, 0.14), 0.6 * k)
	for i in 3:      # red until the hooks may open, then green
		for s: float in [-1.0, 1.0]:
			var a := t - go(i, s)
			var c := Color(0.15, 1.0, 0.35) if a > -1.0 and a < 6.0 else Color(1.0, 0.12, 0.07)
			var p := q(XS[i] + 6.5, s * 22.9, -25.2)
			V.beacon(p, c, 0.9, 1.0)
			V.lamp(p + Vector3(0, s * 0.8, -0.4), 3.2, c, 0.7)

static func frame(sh: Dictionary, t: float) -> void:
	doors(t)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			arms(i, s, t)
			anvil(i, s, t)
	for x: float in [-14.0, 12.0, 38.0]: V.lamp(Vector3(x, 0, -23.4), 13.0, Color(1.0, 0.92, 0.80), 0.40)
