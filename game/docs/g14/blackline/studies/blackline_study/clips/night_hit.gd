extends RefCounted
## A rocket tears its left flank open at speed: it is thrown on its right wheels, fishtails, catches itself and limps on with a bent rear wheel, a hole that burns and lights that come back.
const R = preload("../rig.gd")
const N = preload("../nightline.gd")
const V = preload("../nightmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 7.6
const HIT := 1.45
const AT := Vector3(-2.35, -1.44, 1.86)      # where, on the body
const FROM := Vector3(7.0, -15.0, 1.6)      # rocket comes from here, seen from where the van is when it is hit

static func info() -> Dictionary:
	return {"title": "Nightline: takes a rocket, limps on", "len": LEN, "loop": false, "cw": 164, "ch": 116, "px": 0.49, "py": 0.59, "K": 9, "views": [135, 95]}
static func speed(t: float) -> float:
	return V.V.path([[0.0, 8.0], [HIT, 8.0], [HIT + 0.9, 4.6], [HIT + 2.0, 3.4], [HIT + 4.0, 4.4], [LEN + 1.0, 4.8]], t)
static func steer(t: float) -> float:      # kicked round, caught, over-caught, straight
	return V.V.path([[0.0, 0.0], [HIT, 0.0], [HIT + 0.22, 0.20], [HIT + 0.62, -0.32], [HIT + 1.15, 0.24], [HIT + 1.75, -0.10], [HIT + 2.4, 0.02], [LEN, 0.02]], t)
static func tab() -> Array:
	return V.drive("hit", LEN, speed, steer)
static func skid(t: float) -> float:      # the tail steps out
	var d := t - HIT
	return 0.0 if d < 0.0 else 0.17 * sin(d * 4.6) * exp(-1.35 * d) * R.ss(0.0, 0.18, d)
static func ground(t: float) -> Vector2:
	var p := V.place(tab(), t)
	return Vector2(p.x, p.y)
static func gs(t: float) -> Array:
	var g := V.wheels(tab(), t)
	return g
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, gs(t))
	var d := t - HIT
	if d >= 0.0:
		if d < 0.075:
			o[2] -= 0.95
			o[0] += 0.22
		var s := R.ss(0.1, 0.9, d)      # spring gone at that corner
		o[2] -= 0.045 * s
		o[1] += 0.016 * s
		o[0] -= 0.035 * s
		o[2] += 0.012 * sin(float(V.at(tab(), t)[3]) / N.WR) * s      # the bent wheel makes it hobble
		o[0] += 0.010 * sin(float(V.at(tab(), t)[3]) / N.WR) * s
	return o
static func car(t: float) -> Dictionary:
	var q := V.V.spring("nhit", load_, t, 8.5, 0.34)
	var d := t - HIT
	var a := {"light": "off", "g": gs(t), "steer": steer(t), "spin": V.spin(tab(), t), "heave": q[0], "pitch": q[1], "roll": q[2]}
	if d >= 0.0:
		var s := R.ss(0.0, 0.25, d)
		var w := float(V.at(tab(), t)[3]) / N.WR
		a["camber"] = [0.0, 0.0, 0.13 * s + 0.035 * sin(w) * s, 0.0]
		a["toe"] = [0.0, 0.0, -0.09 * s + 0.05 * cos(w) * s, 0.0]
		var flick := 1.0 if FX.hs(floorf(t * 15.0), 3.0) < 0.55 else 0.0
		a["dark"] = flick if d > 0.02 and d < 1.5 else 0.0
	return V.hang(a)
static func stand(T: Dictionary, t: float) -> Dictionary:
	return M.sub(T, Vector3.ZERO, V.place(tab(), t).z + skid(t))
static func on(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return V.V.frame(N.body(stand(M.pose(Vector2.ZERO, 0.0), q), car(q))) * p
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var W := stand(T, t)
	var a := car(t)
	N.nightline(S, W, a)
	var d := t - HIT
	if d >= 0.0:
		V.wound(S, N.body(W, a), -1.0, AT.x, AT.z, 0.40, d, 2.0)
		V.wound(S, N.body(W, a), -1.0, AT.x - 0.85, AT.z - 0.30, 0.12, d, 5.0)
		V.wound(S, N.body(W, a), -1.0, AT.x + 0.80, AT.z + 0.18, 0.10, d, 7.0)
		V.scraps(S, T, on(AT).call(HIT), Vector3(0, -1, 0), d, 11, 3.0, back(HIT, t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.40)
	var pt := M.part(S, 8)
	var to: Vector3 = on(AT).call(HIT)
	var L := FROM.distance_to(to)
	var ft := L / 75.0
	var rd := t - HIT + ft
	if rd > 0.0 and rd < 1.5:      # the rocket and what hangs in the air behind it
		var ax := (to - FROM).normalized()
		var pts: Array = []
		var ra: Array = []
		var al: Array = []
		for i in 10:
			var s := minf(L, 75.0 * rd) * (1.0 - i / 9.0)
			pts.append(FROM + ax * s + back(HIT, t) + Z * 0.3 * rd * (i / 9.0))
			ra.append(0.05 + 0.13 * rd + 0.015 * i)
			al.append(Color(0.80, 0.80, 0.78, 0.34 * (1.0 - 0.08 * i) * pow(1.0 - rd / 1.5, 1.4)))
		FX.tubes(pt, pts, ra, al, 7)
		if t < HIT:
			var p := FROM + ax * 75.0 * rd + back(HIT, t)
			M.cyl(pt, T, p, ax, 0.05, 0.34, 7, V.C.rp(V.C.PODD))
			R.puff(pt, p - ax * 0.4, 0.19, Color(1.0, 0.70, 0.32, 0.8))
	var d := t - HIT
	FX.blast(S, T, to + back(HIT, t) + Vector3(0, -0.25, 0), d, 0.46, {"air": true})
	if d < 0.0:
		return
	for k in 7:      # tyres scrub while it fishtails
		var b := HIT + 0.15 + 0.17 * k
		for i in [2, 3]:
			var q := V.hub(tab(), b, i) - ground(t)
			R.dust(S, Vector3(q.x, q.y, 0.05), t - b, 0.50, Vector3(0, 0.3, 0), 1.0)
	V.V.burn(S, T, on(AT + Vector3(0, 0.12, -0.10)), t, HIT + 0.12, 0.62 * (1.0 - 0.35 * R.ss(3.0, 5.5, d)), 1.5, 4)
	var sm := M.part(S, 8)      # smoke torn out of the hole, left hanging behind it
	for k in 26:
		var b := (floorf(t / 0.085) - k) * 0.085
		var c := t - b
		if b < HIT + 0.05 or c < 0.0:
			continue
		var h := FX.hs(floorf(b / 0.085 + 0.5), 11.0)
		var thin := 1.0 - 0.45 * R.ss(2.5, 6.0, b - HIT)
		var g := 0.17 + 0.10 * h + 0.10 * c
		FX.soft(sm, (on(AT + Vector3(0.2 * (h - 0.5), -0.05, 0.15)).call(b) as Vector3) + back(b, t) + Vector3(-0.1, -0.35 * c, 0.15 + 0.85 * c + 0.2 * h), 0.13 + 0.34 * c + 0.08 * h, Color(g, g, g, 0.52 * thin * minf(1.0, c * 10.0) * pow(maxf(0.0, 1.0 - c / 2.2), 1.2)))
	for k in 2:
		var n := floorf(t * 2.7 + k * 0.5)
		var c := (t * 2.7 + k * 0.5 - n) / 2.7
		if FX.hs(n, k) > 0.4 and t - c > HIT:
			R.sparks(S, T, (on(AT).call(t - c) as Vector3) + back(t - c, t), c, 7, 2.6, Vector3(-0.3, -0.8, 0.3), 0.40, int(n) * 3 + k)
	for k in 6:      # the bent wheel grinds
		var c := fposmod(t, 0.28) + 0.05 * k
		if t - c > HIT + 0.2 and FX.hs(floorf((t - c) * 9.0), 8.0) > 0.45:
			var h := V.hub(tab(), t - c, 2) - ground(t)
			R.sparks(S, T, Vector3(h.x, h.y - 0.1, 0.12), c, 3, 2.4, Vector3(-1, -0.2, 0.4), 0.30, k + int(t * 9.0))
