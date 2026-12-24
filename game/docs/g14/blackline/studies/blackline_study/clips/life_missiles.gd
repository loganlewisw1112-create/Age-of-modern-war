extends RefCounted
## On the move: both lids snap open, the pods rise, six missiles are kicked out cold one after the other, light their motors and are gone; the pods fold away again.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 7.0
const SPEED := 2.6
const OUT := 0.55           # pods start to rise
const IN := 5.05
# [time, tube]: tubes 0-2 left pod, 3-5 right pod
const SHOT := [[1.70, 0], [1.98, 5], [2.26, 1], [2.54, 4], [2.82, 2], [3.10, 3]]
const LIT := 0.20           # motor lights this long after the kick
const KICK := 13.0

static func info() -> Dictionary:
	return {"title": "Lifeline: missile pods", "len": LEN, "loop": false, "cw": 134, "ch": 94, "px": 0.38, "py": 0.62, "K": 12, "views": [0, 335]}
static func ground(t: float) -> Vector2:
	return Vector2(SPEED * t, 0)
static func pod(i: int, t: float) -> float:
	var a := t - 0.10 * i
	# up with a hard stop, down more slowly
	var u := clampf((a - OUT) / 0.62, 0.0, 1.0)
	var d := clampf((a - IN) / 0.85, 0.0, 1.0)
	return clampf(u * u * (3.0 - 2.0 * u), 0.0, 1.0) * (1.0 - d * d * (3.0 - 2.0 * d))
static func load_(t: float) -> Array:
	var g := V.wheels(ground(t), 0.8)
	var m := 0.0
	for q: float in g:
		m += q / 6.0
	var o := [m * 0.8, (g[0] + g[3] - g[2] - g[5]) * 0.10, (g[0] + g[1] + g[2] - g[3] - g[4] - g[5]) * 0.05]
	for s: Array in SHOT:      # each kick rocks the nose a little
		var d := t - float(s[0])
		if d >= 0.0 and d < 0.06:
			o[1] += 0.035
			o[2] += 0.020 * (1.0 if int(s[1]) < 3 else -1.0)
	return o
static func car(t: float) -> Dictionary:
	var q := V.spring("mis", load_, t)
	var shot: Array = []
	for s: Array in SHOT:
		if t >= float(s[0]):
			shot.append(int(s[1]))
	return {"fill": 0.6, "g": V.wheels(ground(t), 0.8), "spin": ground(t).x / 0.70, "heave": q[0], "pitch": q[1], "roll": q[2], "pods": [pod(0, t), pod(1, t)], "shot": shot}
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	D.lifeline(S, T, car(t))
static func far(d: float) -> float:
	var e := maxf(0.0, d - LIT)
	return KICK * d - 6.0 * minf(d, LIT) * minf(d, LIT) + 95.0 * e * e
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.wheel_dust(S, ground, t, 1.0, 0.30)
	for s: Array in SHOT:
		var t0 := float(s[0])
		var d := t - t0
		if d < 0.0 or d > 3.0:
			continue
		var i := int(s[1]) / 3
		var y := (int(s[1]) % 3 - 1) * 0.103
		var F := D.pod_frame(D.body(T, car(t0 - 0.02)), -1.0 if i == 0 else 1.0, 1.0)      # as it stood when it left
		var back := Vector3((ground(t0) - ground(t)).x, 0, 0)
		var o := M.wm(F, Vector3(0.0, y, -0.004))
		var x := (M.wm(F, Vector3(1, y, -0.004)) - o).normalized()
		var fwd := Vector3(SPEED, 0, 0)
		var at := func(q: float) -> Vector3: return o + back + x * far(q) + fwd * minf(q, LIT + 0.3) - Vector3(0, 0, 1) * (0.9 * minf(q, LIT) * minf(q, LIT) * 5.0 if q < LIT else 0.18) + Vector3(0, 0, 1) * 1.2 * maxf(0.0, q - LIT) * maxf(0.0, q - LIT)
		var pt := M.part(S, 8)
		if far(d) < 16.0:
			var p: Vector3 = at.call(d)
			var dr := ((at.call(d + 0.01) as Vector3) - p).normalized() if d > LIT else x
			var G := M.sub(T, p, atan2(dr.y, dr.x), asin(dr.z))
			D.missile(M.part(S, 7), G, Vector3.ZERO, d > 0.05)
			if d > LIT - 0.01:
				for w: Array in [[0.05, 0.150, Color(1.0, 0.50, 0.16, 0.35)], [0.12, 0.110, Color(1.0, 0.66, 0.26, 0.55)], [0.05, 0.065, Color(1.0, 0.94, 0.76, 0.85)], [0.28, 0.085, Color(1.0, 0.58, 0.20, 0.42)], [0.46, 0.055, Color(1.0, 0.46, 0.16, 0.28)]]:
					R.puff(pt, p - dr * float(w[0]), float(w[1]) * (0.9 + 0.2 * sin(t * 190.0)), w[2])
		if d > LIT and d < LIT + 0.10:      # the motor catches
			R.flash(S, at.call(LIT), d - LIT, 0.34, 0.10)
		# cold gas that kicked it out, both ways
		if d < 0.75:
			var g := d / 0.75
			for k in 10:
				var h := FX.hs(k, t0)
				R.puff(pt, o + back + x * (0.32 + (0.2 + 1.1 * h) * sqrt(g)) + Vector3(0, (h - 0.5) * 0.35 * g, 0.30 * g * h), 0.05 + 0.20 * sqrt(g), Color(0.82, 0.84, 0.86, 0.13 * (1.0 - g)))
		# smoke stays in the air where the motor burned, swells and thins out
		if d > LIT:
			var pts: Array = []
			var ra: Array = []
			var al: Array = []
			var n := 15
			var last := minf(d, LIT + 0.36)
			for k in n:
				var q := lerpf(last, LIT, k / float(n - 1))
				var age := d - q
				pts.append((at.call(q) as Vector3) + Vector3(FX.hs(k, t0 + 2.0) - 0.5, FX.hs(k, t0 + 3.0) - 0.5, 0.35 * FX.hs(k, t0 + 4.0)) * 0.55 * age)
				ra.append(0.045 + 0.17 * sqrt(age) * (0.8 + 0.4 * FX.hs(k, 8.0)))
				al.append(Color(0.80, 0.80, 0.79, 0.30 * clampf(1.0 - age / 2.4, 0.0, 1.0)))
			FX.tubes(pt, pts, ra, al, 7)
