extends RefCounted
## Rolling: two flush lids drop, the silenced roof gun comes up, works over a position on the right, swings across the nose to one on the left, then folds away under the lids.
const R = preload("../rig.gd")
const N = preload("../nightline.gd")
const V = preload("../nightmove.gd")
const G8 = preload("battle_18.gd")      # sandbags
const M = R.M
const LEN := 7.8
const UP := 0.45
const DOWN := 6.35
const TA := Vector3(17.0, 7.6, 0.55)      # what it shoots at, in the world
const TB := Vector3(25.5, -7.4, 0.55)
const BA := [[1.72, 5], [2.42, 6]]
const BB := [[3.85, 5], [4.50, 6], [5.25, 4]]
const YS := -PI / 2      # how it lies stowed

static func info() -> Dictionary:
	return {"title": "Nightline: hidden roof gun", "len": LEN, "loop": false, "cw": 176, "ch": 124, "px": 0.46, "py": 0.58, "K": 8, "views": [315, 25]}
static func speed(_t: float) -> float:
	return 3.6
static func steer(t: float) -> float:
	return 0.035 * sin(t * 1.1) * R.ss(0.0, 1.0, t)
static func tab() -> Array:
	return V.drive("gun", LEN, speed, steer)
static func ground(t: float) -> Vector2:
	var p := V.place(tab(), t)
	return Vector2(p.x, p.y)
static func shots() -> Array:
	return V.bursts(BA) + V.bursts(BB)
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	for s: float in shots():
		if t >= s and t < s + 0.03:
			o[2] += 0.022 * (1.0 if s > 3.0 else -1.0) * -1.0
	return o
static func base(t: float) -> Dictionary:
	var q := V.V.spring("ngun", load_, t, 9.0, 0.42)
	return {"light": "off", "g": V.wheels(tab(), t), "steer": steer(t), "spin": V.spin(tab(), t), "heave": q[0], "pitch": q[1], "roll": q[2]}
static func frame(t: float) -> Dictionary:
	return N.body(M.sub(M.pose(Vector2.ZERO, 0.0), Vector3.ZERO, V.place(tab(), t).z), base(t))
static func spot(p: Vector3, t: float) -> Vector3:
	var g := ground(t)
	return p - Vector3(g.x, g.y, 0)
static func car(t: float) -> Dictionary:
	var a := base(t)
	var Bd := N.body(M.sub(M.pose(Vector2.ZERO, 0.0), Vector3.ZERO, V.place(tab(), t).z), a)
	var A := V.aim(Bd, spot(TA + Vector3(0.5 * sin(t * 1.7), 0, 0), t))
	var B := V.aim(Bd, spot(TB + Vector3(0.5 * sin(t * 1.9), 0, 0), t))
	var w1 := V.R.ss(UP + 0.58, UP + 1.12, t)
	var w2 := R.ss(3.02, 3.72, t)
	var w3 := R.ss(5.70, 6.32, t)
	var e := lerpf(lerpf(YS, A.x, w1), B.x, w2)
	a["gyaw"] = lerpf(e, YS, w3)
	a["gel"] = lerpf(lerpf(lerpf(0.0, A.y, w1), B.y, w2), 0.0, w3) + 0.10 * sin(PI * w2)
	a["gun"] = V.rise(t, UP, DOWN)
	a["kick"] = V.kick(shots(), t)
	return a
static func muz(t: float) -> Array:
	var a := car(t)
	return N.muzzle(N.body(M.sub(M.pose(Vector2.ZERO, 0.0), Vector3.ZERO, V.place(tab(), t).z), a), a)
static func hit(t0: float, i: int) -> Vector3:
	var p: Vector3 = TA if t0 < 3.4 else TB
	return spot(Vector3(p.x + 0.5 * sin(t0 * 1.8) + 0.5 * (V.FX.hs(i, 2.0) - 0.5), p.y - 0.42 * signf(p.y), 0.12 + 0.5 * V.FX.hs(i, 6.0)), t0)
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	for P: Vector3 in [TA, TB]:      # sandbag nests
		var c := spot(P, t)
		if c.length() > 13.5:
			continue
		var s := signf(P.y)
		for r in 4:
			for k in 5 - r % 2:
				var x := (k - 2.0 + 0.5 * (r % 2)) * 0.62
				var y := 0.16 * x * x * s
				G8.bag(S, T, Vector3(c.x + x, c.y + y, 0.10 + 0.19 * r), [Color8(58, 54, 42), Color8(84, 78, 60), Color8(110, 102, 80), Color8(132, 124, 98), Color8(150, 141, 113), Color8(170, 160, 130)], true)
	N.nightline(S, M.sub(T, Vector3.ZERO, V.place(tab(), t).z), car(t))
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.32)
	V.fire(S, T, t, shots(), muz, hit, ground)
static func dbg() -> void:
	for t: float in [1.7, 2.5, 3.85, 5.0]:
		var m := muz(t)
		var h := hit(t, 0)
		print("CHK t %.2f muzzle %s aims %s target dir %s dist %.1f  gun %s" % [t, m[0], m[1], (h - (m[0] as Vector3)).normalized(), h.distance_to(m[0]), [car(t).gyaw, car(t).gel]])
