extends RefCounted
## Rolling: the twin 30 mm swings out and works over a dug-in position on the right in aimed bursts, then goes across the nose to one on the left. The sensor mast comes up and watches.
const R = preload("../rig.gd")
const C = preload("../mastodon.gd")
const V = preload("../mastmove.gd")
const G8 = preload("battle_18.gd")      # sandbags
const M = R.M
const LEN := 9.0
const TA := Vector3(20.0, 8.6, 0.7)
const TB := Vector3(33.0, -8.6, 0.7)
const BA := [[1.75, 5], [2.65, 6], [3.55, 5]]
const BB := [[5.35, 6], [6.25, 6], [7.15, 7]]

static func info() -> Dictionary:
	return {"title": "Mastodon: twin 30 mm on the move", "len": LEN, "loop": false, "cw": 270, "ch": 190, "px": 0.5, "py": 0.55, "K": 6, "views": [315, 25]}
static func speed(_t: float) -> float:
	return 3.4
static func way(t: float) -> Array:
	return [Vector3(1, 0, 0.010 * sin(t * 0.9)), Vector3.ZERO, 0.0]
static func tab() -> Dictionary:
	return V.drive("gun", LEN, speed, way)
static func ground(t: float) -> Vector2:      # the camera leads it a little, and leans to the side it fires at
	return V.mid(tab(), t) + Vector2(4.2, lerpf(1.6, -1.6, R.ss(3.8, 5.6, t)))
static func shots() -> Array:
	return V.bursts(BA) + V.bursts(BB)
static func yaw0(t: float) -> float:      # roughly where the guns point, for the push on the springs
	return lerpf(0.45, -0.5, R.ss(4.2, 5.2, t))
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	for s: float in shots():
		if t >= s and t < s + 0.035:
			o[1] += 0.050 * cos(yaw0(t))
			o[2] += -0.055 * sin(yaw0(t))
	return o
static func base(t: float) -> Dictionary:
	return V.base(tab(), "mgun", load_, t)
static func spot(p: Vector3, t: float) -> Vector3:
	var g := ground(t)
	return p - Vector3(g.x, g.y, 0)
static func aimpt(t: float) -> Array:
	return [TA + Vector3(1.0 * sin(t * 1.6), 0, 0), TB + Vector3(1.0 * sin(t * 1.5), 0, 0)]
static func car(t: float) -> Dictionary:
	var a := base(t)
	var X := V.hull(tab(), t, ground(t), a)
	var A := V.lay(X, spot(aimpt(t)[0], t))
	var B := V.lay(X, spot(aimpt(t)[1], t))
	var w1 := R.ss(0.55, 1.45, t)
	var w2 := R.ss(4.15, 5.15, t)
	a["tyaw"] = lerpf(lerpf(0.0, A.x, w1), B.x, w2)
	a["elev"] = lerpf(lerpf(0.05, A.y, w1), B.y, w2) + 0.07 * sin(PI * w2)
	a["syaw"] = 0.25 * (R.ss(3.7, 4.1, t) * -1.0) * (1.0 - R.ss(4.6, 5.2, t))      # the sight looks ahead of the guns
	a["kick"] = V.kicks(shots(), t)
	a["mast"] = V.rise(t, 0.2, 99.0, 1.6)
	return a
static func muz(t0: float, i: int) -> Dictionary:
	var a := car(t0)
	return V.muzzle(V.hull(tab(), t0, ground(t0), a), a.tyaw, a.elev, i)
static func hit(t0: float, i: int):
	var P: Vector3 = aimpt(t0)[0 if t0 < 4.4 else 1]
	return spot(Vector3(P.x + 1.3 * (V.FX.hs(i, 2.0) - 0.5), P.y - 0.55 * signf(P.y), 0.15 + 0.7 * V.FX.hs(i, 6.0)), t0)
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	for P: Vector3 in [TA, TB]:
		var c := spot(P, t)
		if c.length() > 22.0:
			continue
		var s := signf(P.y)
		var first := 1.75 if P == TA else 5.35
		for r in 5:
			for k in 8 - r % 2:
				var h := V.FX.hs(r * 9 + k, 3.0)
				var gone := first + 0.5 + 2.2 * h      # the cannon takes the top rows apart
				if r > 2 and t > gone:
					continue
				var x := (k - 3.5 + 0.5 * (r % 2)) * 0.62
				G8.bag(S, T, Vector3(c.x + x, c.y + 0.09 * x * x * s, 0.10 + 0.19 * r), [Color8(58, 54, 42), Color8(84, 78, 60), Color8(110, 102, 80), Color8(132, 124, 98), Color8(150, 141, 113), Color8(170, 160, 130)], true)
	C.mastodon(S, V.stand(T, tab(), t, ground(t)), car(t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.55)
	V.FX.cannon(S, T, t, shots(), muz, hit, ground, 1.25)
	for P: Vector3 in [TA, TB]:      # sand out of burst bags
		var first := 1.75 if P == TA else 5.35
		for r in [3, 4]:
			for k in 8 - r % 2:
				var h := V.FX.hs(r * 9 + k, 3.0)
				var c := spot(P, t)
				if c.length() < 24.0:
					R.dust(S, Vector3(c.x + (k - 3.5) * 0.62, c.y, 0.7), t - first - 0.5 - 2.2 * h, 0.55, Vector3(0.2, 0.3 * signf(P.y), 0.2), 1.1)
static func dbg() -> void:
	for t: float in [1.8, 3.6, 5.4, 7.2]:
		var m := muz(t, 0)
		var h: Vector3 = hit(t, 0)
		print("CHK t %.2f aim error %.3f rad, distance %.1f, gun %s" % [t, (m.x as Vector3).angle_to(h - (m.p as Vector3)), h.distance_to(m.p), [car(t).tyaw, car(t).elev]])
