extends RefCounted
## Under fire from both flanks: the two silenced door guns answer, the cannon joins in, sixteen smoke tubes at the four corners fire in a ripple, and it drives off inside its own cloud, still shooting.
const R = preload("../rig.gd")
const C = preload("../mastodon.gd")
const V = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 10.4
const POP := 3.05
const GO := 4.55
const FLY := 1.30
# enemies, out of the picture: side, x, y
const E1 := [[-1.0, Vector3(6.0, -19.0, 1.1)], [-1.0, Vector3(-7.0, -20.0, 1.1)], [1.0, Vector3(4.0, 19.0, 1.1)], [1.0, Vector3(-9.0, 20.0, 1.1)]]
const BL := [[0.75, 7, 0], [1.75, 8, 1], [2.85, 7, 0], [4.10, 7, 1], [5.45, 7, 0], [6.70, 6, 0]]      # start, rounds, which of the two
const BR := [[1.05, 7, 0], [2.15, 8, 1], [3.45, 7, 0], [4.80, 8, 1], [6.05, 7, 0]]
const BT := [[1.45, 5], [2.45, 5]]

static func info() -> Dictionary:
	return {"title": "Mastodon: door guns and smoke, drives off", "len": LEN, "loop": false, "cw": 292, "ch": 206, "px": 0.5, "py": 0.56, "K": 6, "views": [315, 40]}
static func speed(t: float) -> float:
	return V.path([[0.0, 0.0], [GO, 0.0], [GO + 1.6, 1.9], [GO + 4.4, 5.2], [LEN + 1.0, 6.6]], t)
static func way(_t: float) -> Array:
	return [Vector3(1, 0, 0), Vector3.ZERO, 0.0]
static func tab() -> Dictionary:
	return V.drive("cover", LEN, speed, way)
static func ground(t: float) -> Vector2:      # holds the smoke, then follows
	return Vector2(C.RX * 0.0 - 1.2, 0).lerp(V.mid(tab(), t) + Vector2(-1.5, 0), R.ss(GO + 0.3, LEN + 1.0, t))
static func shots(b: Array) -> Array:
	return V.NM.bursts(b)
static func when(b: int, i: int) -> float:
	return POP + 0.085 * i + 0.05 * b
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	for b in 4:
		for i in 4:
			var d := t - when(b, i)
			if d >= 0.0 and d < 0.04:
				o[0] -= 0.05
				o[2] += 0.02 * float(V.BANK[b][1])
	for s: float in V.bursts(BT):
		if t >= s and t < s + 0.035:
			o[2] -= 0.05
	return o
static func base(t: float) -> Dictionary:
	return V.base(tab(), "mcov", load_, t)
static func spot(p: Vector3, t: float) -> Vector3:
	var g := ground(t)
	return p - Vector3(g.x, g.y, 0)
static func mark(s: float, t: float) -> Array:      # [index of the enemy a gun is on, blend from the one before]
	var b := BL if s < 0.0 else BR
	var a := Vector3.ZERO
	var c := Vector3.ZERO
	var w := 1.0
	var P: Array = [E1[0][1], E1[1][1]] if s < 0.0 else [E1[2][1], E1[3][1]]
	c = P[int(b[0][2])]
	a = c
	for i in range(1, b.size()):
		if t > float(b[i][0]) - 0.45:
			a = P[int(b[i - 1][2])]
			c = P[int(b[i][2])]
			w = R.ss(float(b[i][0]) - 0.45, float(b[i][0]) - 0.08, t)
	return [a, c, w]
static func dl(X: Transform3D, s: float, t: float) -> Vector2:
	var m := mark(s, t)
	return V.dlay(X, s, spot(m[0], t)).lerp(V.dlay(X, s, spot(m[1], t)), m[2])
static func car(t: float) -> Dictionary:
	var a := base(t)
	var X := V.hull(tab(), t, ground(t), a)
	var l := V.lay(X, spot(E1[2][1], t))
	var w := R.ss(0.45, 1.35, t) * (1.0 - R.ss(3.3, 5.2, t))
	a["tyaw"] = lerpf(0.0, l.x, w)
	a["elev"] = lerpf(0.05, l.y, w)
	a["kick"] = V.kicks(V.bursts(BT), t)
	a["dg"] = [dl(X, -1.0, t), dl(X, 1.0, t)]
	return a
static func dmuz(s: float) -> Callable:
	return func(q: float) -> Array:
		var a := car(q)
		return V.dmuzzle(V.hull(tab(), q, ground(q), a), s, a.dg[0 if s < 0.0 else 1])
static func dhit(s: float) -> Callable:
	return func(q: float, i: int) -> Vector3:
		return spot((mark(s, q)[1] as Vector3) + Vector3(1.4 * (FX.hs(i, 2.0) - 0.5), 0.8 * (FX.hs(i, 3.0) - 0.5), -0.5 + 0.9 * FX.hs(i, 6.0)), q)
static func muz(t0: float, i: int) -> Dictionary:
	var a := car(t0)
	return V.muzzle(V.hull(tab(), t0, ground(t0), a), a.tyaw, a.elev, i)
static func thit(t0: float, i: int):
	return spot((E1[2][1] as Vector3) + Vector3(1.2 * (FX.hs(i, 2.0) - 0.5), 0, -0.6), t0)
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	C.mastodon(S, V.stand(T, tab(), t, ground(t)), car(t))
static func rows() -> Array:      # [time, from, to (body point if it strikes), strikes]
	var o: Array = []
	for b: Array in [[0.10, 4, 0], [0.45, 4, 2], [1.20, 4, 1], [1.65, 4, 3], [2.40, 5, 0], [2.75, 4, 2], [3.75, 4, 1], [4.35, 4, 3], [5.30, 4, 0], [5.95, 4, 2], [7.05, 4, 1], [7.80, 3, 3]]:
		var s: float = E1[b[2]][0]
		for k in int(b[1]):
			var h := FX.hs(k, float(b[0]) * 7.0)
			var h2 := FX.hs(k, float(b[0]) * 11.0)
			var on := float(b[0]) < 4.6
			var x := lerpf(-6.6, 2.4, h)
			o.append([float(b[0]) + 0.10 * k, E1[b[2]][1], C.hp(s, x, 1, 0.2 + 0.7 * h2, 0.06) if on else Vector3(-4.0 + 6.0 * h, -s * (4.0 + 3.0 * h2), 1.0 + 2.6 * h2), on])
	return o
static func gren(b: int, i: int) -> Array:
	var X := V.hull(tab(), POP - 0.02, Vector2.ZERO, base(POP - 0.02))
	var q := V.smoke_tube(b, i)
	return [X * (q[0] as Vector3), X.basis * (q[1] as Vector3) * [6.6, 7.4, 7.6, 6.8][i]]
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	var W := Vector3(-g.x, -g.y, 0)
	V.dust(S, tab(), ground, t, 0.55)
	V.NM.fire(S, T, t, shots(BL), dmuz(-1.0), dhit(-1.0), ground)
	V.NM.fire(S, T, t, shots(BR), dmuz(1.0), dhit(1.0), ground)
	FX.cannon(S, T, t, V.bursts(BT), muz, thit, ground, 1.2)
	for b in 4:
		for i in 4:
			var q := gren(b, i)
			V.grenade(S, T, q[0], q[1], t - when(b, i), W, FLY, [1.7, 1.7, 2.0, 2.5][i], b * 4.3 + i * 1.7)
	var n := 0
	for r: Array in rows():
		n += 1
		var d := t - float(r[0])
		if d < 0.0 or d > 1.0:
			continue
		var from: Vector3 = r[1]
		var to: Vector3 = r[2]
		var ft := FX.fly_time(from, to)
		if r[3]:
			var q := float(r[0]) + ft
			to = V.hull(tab(), q, Vector2.ZERO, base(q)) * to
			FX.ricochet(S, T, to + W, Vector3(0.2, signf(from.y), 0.35).normalized(), d - ft, n)
		FX.incoming(S, T, t, [[r[0], from + W, to + W, r[3]]])
static func dbg() -> void:
	for t: float in [0.8, 1.8, 2.9, 5.5]:
		var m: Array = dmuz(-1.0).call(t)
		var h: Vector3 = dhit(-1.0).call(t, 3)
		print("CHK door gun t %.2f off target %.3f rad" % [t, (m[1] as Vector3).angle_to(h - (m[0] as Vector3))])
