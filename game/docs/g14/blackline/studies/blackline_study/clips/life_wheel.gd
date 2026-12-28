extends RefCounted
## A shell tears the middle left wheel off at speed: the body drops into the gap, the other five take the load, level it and it drives on.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 7.0
const HIT := 1.70
const V0 := 5.0

static func info() -> Dictionary:
	return {"title": "Lifeline: loses a wheel, keeps going", "len": LEN, "loop": false, "cw": 140, "ch": 96, "px": 0.47, "py": 0.61, "K": 9, "views": [90, 145]}
static func ground(t: float) -> Vector2:      # knocked back by the blast, then up to a steady limp
	var x := V0 * minf(t, HIT)
	x += V.ramp(V0, 2.6, 0.9, maxf(0.0, t - HIT)) if t < HIT + 0.9 else V.ramp(V0, 2.6, 0.9, 0.9) + V.ramp(2.6, 4.0, 1.8, minf(1.8, t - HIT - 0.9)) + 4.0 * maxf(0.0, t - HIT - 2.7)
	return Vector2(x, 0)
static func load_(t: float) -> Array:
	var g := V.wheels(ground(t))
	var m := 0.0
	for q: float in g:
		m += q / 6.0
	var o := [m * 0.8, V.acc(ground, t) * 0.006 + (g[0] + g[3] - g[2] - g[5]) * 0.10, (g[0] + g[1] + g[2] - g[3] - g[4] - g[5]) * 0.05]
	var d := t - HIT
	if d > 0.0:
		var sag := R.ss(0.0, 0.10, d)
		var fix := R.ss(0.75, 2.0, d)      # the five pump themselves up again
		o[0] += -0.10 * sag + 0.085 * fix
		o[2] += sag * lerpf(-0.105, -0.012, fix)
		if d < 0.07:      # the kick of the shell itself
			o[2] += 0.65
			o[0] += 0.35
	return o
static func car(t: float) -> Dictionary:
	var q := V.spring("wheel", load_, t, 9.0, 0.34)
	var a := {"fill": 0.6, "g": V.wheels(ground(t)), "spin": ground(t).x / 0.70, "heave": q[0], "pitch": q[1], "roll": q[2]}
	if t >= HIT:
		a["lost"] = 1
	return a
static func squad(_t: float) -> Array:
	return []
## The torn-off wheel: thrown out and back, bounces, rolls on its rim and falls over. World place.
static func wheel(d: float) -> Transform3D:
	var gx := ground(HIT).x
	var x := 3.4 * (1.0 - exp(-0.75 * d)) / 0.75
	var y := -D.WY - 3.3 * (1.0 - exp(-1.1 * d)) / 1.1
	var z := 0.70
	var vz := 5.2
	var t0 := d
	for k in 4:      # hops, each lower
		var f := 2.0 * vz / 9.81
		if t0 < f:
			z = 0.70 + vz * t0 - 4.905 * t0 * t0
			break
		t0 -= f
		vz *= 0.42
	var fall := R.ss(1.9, 2.9, d)      # tips over
	fall = fall * fall
	var wob := 0.35 * sin(d * 6.0) * exp(-d * 0.8) * (1.0 - fall)
	var roll := x / 0.70 + 3.0 * (1.0 - exp(-2.0 * d))
	var b := Basis(Vector3(0, 0, 1), -0.55 * R.ss(0.0, 2.2, d) + 0.25 * d * exp(-d)) * Basis(Vector3(1, 0, 0), wob + fall * PI / 2) * Basis(Vector3(0, 1, 0), roll)
	z = lerpf(z, 0.27, fall)
	return Transform3D(b, Vector3(gx + x, y, z))
static func props(S: Array, T: Dictionary, t: float) -> void:
	D.lifeline(S, T, car(t))
	var d := t - HIT
	if d >= 0.0:
		var X := wheel(d)
		X.origin.x -= ground(t).x
		if absf(X.origin.x) < 11.0:
			V.loose_wheel(S, T, X)
		for i in 7:      # torn mudguard and arm plates
			var h := FX.hs(i, 3.0)
			var h2 := FX.hs(i, 7.0)
			var v := Vector3(2.0 + 3.0 * h, -2.0 - 3.5 * h2, 3.0 + 3.5 * h)
			var c := R.bounce(Vector3(ground(HIT).x + 0.3 * (h - 0.5), -1.7, 1.1), v, d, 0.03, 0.4, 0.3, h * 6.0, 12.0)
			var p: Vector3 = c[0]
			p.x -= ground(t).x
			if absf(p.x) < 11.0:
				var u: Vector3 = (c[1] as Vector3).normalized()
				var w := u.cross(Vector3(0.3, 0.2, 1)).normalized()
				var s := 0.12 + 0.16 * h2
				M.prism(M.part(S, 1), T, [p - u * s - w * s * 0.6, p + u * s - w * s * 0.7, p + u * s * 0.8 + w * s * 0.6, p - u * s * 0.9 + w * s * 0.5], u.cross(w) * 0.035, V.C.rp([V.C.CREAM, V.C.TAN, V.C.PODD][i % 3]))
static func hub(t: float) -> Vector3:      # the smoking stub
	return V.frame(D.body(M.pose(Vector2.ZERO, 0.0), car(t))) * Vector3(-0.02, -1.80, 1.62)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.wheel_dust(S, ground, t)
	var back := func(t0: float) -> Vector3: return Vector3((ground(t0) - ground(t)).x, 0, 0)
	for v: Array in [[0.55, Vector3(2.8, -4.6, 0), 0.7], [1.15, Vector3(-1.2, -4.9, 0), 0.8]]:
		FX.strike(S, T, (v[1] as Vector3) + (back.call(v[0]) as Vector3), t - float(v[0]), int(float(v[0]) * 7), v[2])
	var d := t - HIT
	FX.blast(S, T, Vector3(0.1, -2.1, 0.25) + (back.call(HIT) as Vector3), d, 0.55)
	if d >= 0.0:
		var pt := M.part(S, 8)
		var pts: Array = []
		var ra: Array = []
		var al: Array = []
		for j in 11:
			var a := minf(0.11 * j, d)
			pts.append((hub(t - a) if j < 3 else hub(t)) + (back.call(t - a) as Vector3) + Vector3(0, -0.25 * a, 0.75 * a))
			ra.append(0.10 + 0.32 * a)
			al.append(Color(0.16, 0.15, 0.15, 0.34 * minf(1.0, d * 3.0) * pow(1.0 - j / 10.0, 0.9)))
		FX.tubes(pt, pts, ra, al, 7)
		for k in 3:      # shorting cables
			var n := floorf(t * 3.1 + k * 0.33)
			var c := (t * 3.1 + k * 0.33 - n) / 3.1
			if FX.hs(n, k) > 0.35:
				R.sparks(S, T, hub(t - c) + (back.call(t - c) as Vector3) - Vector3(0, 0, 0.2), c, 6, 2.4, Vector3(-0.6, -0.6, 0.3), 0.40, int(n) * 3 + k)
		for k in 4:      # the wheel kicks up dirt where it lands
			var ld: float = [1.06, 1.50, 1.69, 2.85][k]
			var w := wheel(ld).origin
			R.dust(S, Vector3(w.x - ground(t).x, w.y, 0.05), d - ld, [0.5, 0.34, 0.24, 0.45][k], Vector3(0.2, 0, 0), 0.9)
