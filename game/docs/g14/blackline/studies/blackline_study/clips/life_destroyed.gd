extends RefCounted
## Three hits: the first staggers it, the second kills the drive, the third sets off what it carries. The roof is thrown off, the arms drop, it sinks on its belly and burns.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 9.0
const H1 := 0.90
const H2 := 1.75
const H3 := 3.05
const V0 := 4.2
const Z := Vector3(0, 0, 1)

static func info() -> Dictionary:
	return {"title": "Lifeline: destroyed", "len": LEN, "loop": false, "cw": 164, "ch": 112, "px": 0.5, "py": 0.64, "K": 9, "views": [0, 180]}
static func ground(t: float) -> Vector2:
	if t < H1:
		return Vector2(V0 * t, 0)
	return Vector2(V0 * H1 + V.ramp(V0, 3.4, H2 - H1, minf(t, H2) - H1) + V.ramp(3.4, 0.0, 1.5, maxf(0.0, t - H2)), 0)
static func load_(t: float) -> Array:
	var g := V.wheels(ground(t))
	var m := 0.0
	for q: float in g:
		m += q / 6.0
	var o := [m * 0.8, V.acc(ground, t) * 0.007 + (g[0] + g[3] - g[2] - g[5]) * 0.10, (g[0] + g[1] + g[2] - g[3] - g[4] - g[5]) * 0.05]
	if t > H1 and t < H1 + 0.07:
		o[2] -= 0.55
		o[1] += 0.12
	if t > H2 and t < H2 + 0.07:
		o[1] += 0.42
		o[0] += 0.25
	if t > H3 and t < H3 + 0.08:
		o[0] += 1.10
		o[1] -= 0.20
	var s := R.ss(H3 + 0.15, H3 + 1.0, t)      # springs gone: belly down, leaning on the right rear
	o[0] -= 0.30 * s + 0.05 * R.ss(H2, H2 + 0.8, t)
	o[2] += 0.055 * s + 0.02 * R.ss(H2, H2 + 0.8, t)
	o[1] += 0.030 * s
	return o
## Limp arms: they fall like weights and bounce once on what stops them.
static func drop(t0: float, T: float, t: float) -> float:
	var s := clampf((t - t0) / T, 0.0, 1.0)
	var o := s * s * s
	var d := t - t0 - T
	if d > 0.0 and d < 0.42:
		o = 1.0 - 0.055 * sin(PI * d / 0.42)
	return o
static func car(t: float) -> Dictionary:
	var q := V.spring("dead", load_, t, 9.0, lerpf(0.36, 0.7, R.ss(H3, H3 + 0.6, t)))
	var flick := 1.0
	if t > H2 and t < H3:
		flick = 0.0 if FX.hs(floorf(t * 14.0), 5.0) < 0.45 else 1.0
	var a := {"fill": 0.6, "g": V.wheels(ground(t)), "spin": ground(t).x / 0.70, "heave": q[0], "pitch": q[1], "roll": q[2], "dark": 1.0 - flick * (1.0 - R.ss(H3, H3 + 0.05, t)), "light": t < H3}
	var st := R.ss(H3 + 0.1, H3 + 0.9, t)
	a["st"] = [0.10 * R.ss(H1, H1 + 0.3, t) + 0.30 * st, 0.0, -0.22 * st, 0.34 * st, 0.06 * st, 0.28 * st]
	if t >= H3:
		a["roofless"] = true
		a["cover"] = 1.0
	return a
static func squad(_t: float) -> Array:
	return []
## The roof in one piece, thrown up and over to the right side; world place of its middle.
const LAND := 1.72
static func roof(d: float) -> Transform3D:
	var s := clampf(d / LAND, 0.0, 1.0)
	var c0 := Vector3(-1.10, 0, 1.95)
	var p := c0 + Vector3(-1.0, 5.1, 0) * s + Z * (7.9 * minf(d, LAND) - 4.905 * minf(d, LAND) * minf(d, LAND) - (c0.z + 7.9 * LAND - 4.905 * LAND * LAND - 0.22) * s * s * s)
	var ang := (PI + 0.05) * s
	var d2 := d - LAND
	if d2 > 0.0:      # rocks to rest upside down
		ang += 0.16 * exp(-3.5 * d2) * sin(11.0 * d2)
	return Transform3D(Basis(Z, 0.55 * s) * Basis(Vector3(1, 0, 0), -ang) * Basis(Vector3(0, 1, 0), 0.10 * sin(PI * s)), p) * Transform3D(Basis.IDENTITY, -c0)
static func props(S: Array, T: Dictionary, t: float) -> void:
	var a := car(t)
	var Bd := D.body(T, a)
	var n: int = S.size()
	if t > H3:
		var l := drop(H3 + 0.20, 0.75, t)
		var r := drop(H3 + 0.42, 0.85, t)
		var sw := Vector3(0.10 * exp(-(t - H3)) * sin(t * 5.0), 0, 0)
		a["arms"] = [V.arm(Bd, -1.0, Vector3(-1.75, -3.05, lerpf(2.7, 0.98, l)), 1.0 - l, 1.0 - l, 0.27, Vector3(1, 0.2, 0), Vector3(0.2, -0.35, -1)),
			V.arm(Bd, 1.0, Vector3(-2.75, 2.55, lerpf(2.7, 1.02, r)) + sw, 1.0 - r, 1.0 - r, 0.22, Vector3(1, -0.5, 0), Vector3(-0.3, 0.2, -1))]
	D.lifeline(S, T, a)
	if t >= H3:
		V.inside(S, T, a, t, [[0, ["shinr"], 0.0, "strap", 1.0], [1, ["head"], 0.0, "rack", 0.0], [2, ["arml"], -1.0, "strap", 1.0], [3, ["shinl"], 0.5, "rack", 0.0]], false)
		var k: int = S.size()
		D.C.shade = D.OUT
		D.C.rng.state = D.seq[17]
		D._cover(S, T, 0.0)
		var X := roof(t - H3)
		X.origin.x += (ground(H3) - ground(t)).x
		R._move(S, k, S.size(), X)
	V.scorch(S, n, 0.25 * R.ss(H2, H2 + 0.6, t) + 0.55 * R.ss(H3, H3 + 0.25, t) + 0.15 * R.ss(H3 + 1.0, LEN, t))
	if t >= H3:
		for i in 9:      # plates thrown out of the bay
			var h := FX.hs(i, 13.0)
			var h2 := FX.hs(i, 17.0)
			var an := i * 0.698 + h
			var c := R.bounce(Vector3(-1.2, 0, 1.9), Vector3(cos(an) * (2.0 + 3.0 * h2), sin(an) * (2.0 + 3.0 * h2), 5.0 + 4.0 * h), t - H3, 0.03, 0.35, 0.25, h * 6.0, 11.0)
			var p: Vector3 = c[0]
			var hull := absf(p.x - 0.2) < 3.7 and absf(p.y) < 2.2
			if hull and p.z < 1.7:
				continue
			p.x += (ground(H3) - ground(t)).x
			var u: Vector3 = (c[1] as Vector3).normalized()
			var w := u.cross(Vector3(0.3, 0.2, 1)).normalized()
			var s := 0.10 + 0.15 * h2
			M.prism(M.part(S, 1), T, [p - u * s - w * s * 0.6, p + u * s - w * s * 0.7, p + u * s * 0.8 + w * s * 0.6, p - u * s * 0.9 + w * s * 0.5], u.cross(w) * 0.03, V.C.rp([V.C.PODD, V.C.TAN, V.C.DARK][i % 3]))
static func on(p: Vector3) -> Callable:      # a point fixed to the body
	return func(q: float) -> Vector3: return V.frame(D.body(M.pose(Vector2.ZERO, 0.0), car(q))) * p
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.wheel_dust(S, ground, t)
	var back := func(t0: float) -> Vector3: return Vector3((ground(t0) - ground(t)).x, 0, 0)
	FX.blast(S, T, Vector3(-0.6, 2.7, 0.2) + (back.call(H1) as Vector3), t - H1, 0.45)
	FX.blast(S, T, Vector3(2.9, 0.3, 1.7) + (back.call(H2) as Vector3), t - H2, 0.42, {"air": true})
	FX.blast(S, T, Vector3(-1.2, 0.0, 1.8) + (back.call(H3) as Vector3), t - H3, 0.95, {"air": true})
	var d := t - H3 - LAND
	for k in 4:
		R.dust(S, Vector3(-3.2 + 1.3 * k, 5.1 + 0.6 * (k % 2), 0.05), d - 0.03 * k, 0.65, Vector3(0, 0.4, 0), 1.1)
	R.dust(S, Vector3(-1.75, -3.1, 0.05), t - H3 - 0.95, 0.45, Vector3.ZERO, 0.9)
	R.dust(S, Vector3(-2.75, 2.6, 0.05), t - H3 - 1.27, 0.45, Vector3.ZERO, 0.9)
	V.burn(S, T, on(Vector3(2.75, 0.25, 1.55)), t, H2 + 0.10, 0.75, 0.8, 2)
	V.burn(S, T, on(Vector3(-0.7, -0.15, 1.35)), t, H3 + 0.25, 1.35, 1.0, 5)
	V.burn(S, T, on(Vector3(-2.3, 0.3, 1.35)), t, H3 + 0.45, 1.05, 0.8, 9)
	V.burn(S, T, on(Vector3(0.3, 1.75, 1.45)), t, H3 + 0.9, 0.55, 0.5, 12)
