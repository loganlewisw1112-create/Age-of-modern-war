extends RefCounted
## A rocket tears open its right front wheel pod at speed: it is slammed over on its springs, slews, catches itself, swings the cannon round and answers, and limps on with a bent, burning wheel.
const R = preload("../rig.gd")
const C = preload("../mastodon.gd")
const V = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 9.4
const HIT := 1.40
const PO := Vector3(0.10, 0.82, 0.55)      # where, on the pod (from its hub)
const FROM := Vector3(15.0, 21.0, 1.5)      # from here, seen from where it is when it is hit
const BT := [[4.05, 6], [5.05, 6], [6.05, 7]]

static func info() -> Dictionary:
	return {"title": "Mastodon: takes a rocket, answers, drives on", "len": LEN, "loop": false, "cw": 262, "ch": 186, "px": 0.47, "py": 0.55, "K": 7, "views": [315, 25]}
static func speed(t: float) -> float:
	return V.path([[0.0, 6.2], [HIT, 6.2], [HIT + 0.9, 3.4], [HIT + 1.9, 2.2], [HIT + 4.0, 2.9], [LEN + 1.0, 3.1]], t)
static func way(t: float) -> Array:      # thrown to the right, caught, over-caught, straight
	return [Vector3(1, 0, V.path([[0.0, 0.0], [HIT, 0.0], [HIT + 0.30, 0.060], [HIT + 0.85, -0.075], [HIT + 1.5, 0.045], [HIT + 2.3, -0.012], [HIT + 3.1, 0.0], [LEN + 1.0, 0.0]], t)), Vector3.ZERO, 0.0]
static func tab() -> Dictionary:
	return V.drive("hit", LEN, speed, way)
static func skid(t: float) -> float:
	var d := t - HIT
	return 0.0 if d < 0.0 else 0.10 * sin(d * 3.9) * exp(-1.3 * d) * R.ss(0.0, 0.2, d)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), t) + Vector2(2.4, 1.8)
static func bent(t: float) -> float:      # the bent wheel lifts the corner once a turn
	return sin(float(V.at(tab(), t)[4]) / C.WR)
static func load_(t: float) -> Array:
	var o := V.want(tab(), t, V.wheels(tab(), t))
	var d := t - HIT
	if d >= 0.0:
		if d < 0.08:
			o[2] += 0.85
			o[0] += 0.35
			o[1] += 0.45
		var s := R.ss(0.1, 1.0, d)
		o[2] += (0.030 + 0.011 * bent(t)) * s
		o[1] -= (0.020 + 0.006 * bent(t)) * s
		o[0] -= 0.07 * s
	for q: float in V.bursts(BT):
		if t >= q and t < q + 0.035:
			o[2] -= 0.055
	return o
static func spot(p: Vector3, t: float) -> Vector3:      # the shooter, fixed in the world
	var g0 := V.mid(tab(), HIT)
	var g := ground(t)
	return p + Vector3(g0.x - g.x, g0.y - g.y, 0)
static func car(t: float) -> Dictionary:
	var a := V.base(tab(), "mhit", load_, t, 6.4, 0.34)
	var d := t - HIT
	if d >= 0.0:
		var s := R.ss(0.0, 0.25, d)
		a["lean"] = [0.0, (0.15 + 0.035 * bent(t)) * s, 0.0, 0.0]
		a.steers[1] += (0.10 + 0.05 * cos(float(V.at(tab(), t)[4]) / C.WR)) * s
	var X := V.hull(tab(), t, ground(t), a, skid(t))
	var l := V.lay(X, spot(FROM, t))
	var w := R.ss(2.35, 3.75, t)
	a["tyaw"] = lerpf(0.0, l.x, w)
	a["elev"] = lerpf(0.05, l.y, w)
	a["syaw"] = 0.6 * R.ss(1.9, 2.3, t) * (1.0 - R.ss(2.7, 3.7, t))
	a["kick"] = V.kicks(V.bursts(BT), t)
	return a
static func muz(t0: float, i: int) -> Dictionary:
	var a := car(t0)
	return V.muzzle(V.hull(tab(), t0, ground(t0), a, skid(t0)), a.tyaw, a.elev, i)
static func hit(t0: float, i: int):
	return spot(FROM + Vector3(1.6 * (FX.hs(i, 2.0) - 0.5), -0.4, -1.3 + 0.8 * FX.hs(i, 6.0)), t0)
static func podf(T: Dictionary, t: float) -> Dictionary:      # frame of the hit pod
	var a := car(t)
	return M.sub(V.stand(T, tab(), t, ground(t), skid(t)), Vector3(C.FX, C.WY, C.WR) + C.lift(a, C.FX, 1.0), a.steers[1], 0.0, -float((a.get("lean", [0, 0, 0, 0]) as Array)[1]))
static func on(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return M.wm(podf(M.pose(Vector2.ZERO, 0.0), q), p)
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	C.mastodon(S, V.stand(T, tab(), t, ground(t), skid(t)), car(t))
	var d := t - HIT
	if d >= 0.0:
		var F := podf(T, t)
		V.wound(S, F, Vector3(0.28, 0.80, 0.86), Vector3(0, 1, 0), 0.34, d, 2.0)
		V.wound(S, F, Vector3(-0.42, 0.80, 0.98), Vector3(0, 1, 0), 0.16, d, 5.0)
		V.wound(S, F, Vector3(-0.98, 0.80, 0.35), Vector3(0, 1, 0), 0.12, d, 7.0)
		var X := C.body(V.stand(T, tab(), t, ground(t), skid(t)), car(t))
		V.wound(S, X, C.hp(1.0, 1.75, 1, 0.45, 0.10), C.hn(1.0, 1.75, 1), 0.20, d, 11.0)
		V.NM.scraps(S, T, on(PO).call(HIT), Vector3(0.1, 1, 0), d, 14, 3.0, back(HIT, t), 1.5)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.60)
	var d := t - HIT
	var to: Vector3 = on(PO).call(HIT)
	V.rocket(S, T, t, HIT, spot(FROM, HIT), to, back(HIT, t))
	FX.blast(S, T, to + back(HIT, t) + Vector3(0, 0.4, 0), d, 0.62, {"air": true})
	FX.cannon(S, T, t, V.bursts(BT), muz, hit, ground, 1.25)
	if d < 0.0:
		return
	for k in 9:      # tyres scrub while it slews
		var b := HIT + 0.10 + 0.17 * k
		for i in [1, 2, 3]:
			var q := V.hub(tab(), b, i) - ground(t)
			R.dust(S, Vector3(q.x, q.y, 0.06), t - b, 0.70, Vector3(0.2, 0.3, 0), 1.0)
	V.V.burn(S, T, on(Vector3(0.10, 0.62, 0.90)), t, HIT + 0.12, 0.72 * (1.0 - 0.45 * R.ss(4.0, 7.0, d)), 0.6, 4)
	var sm := M.part(S, 8)      # smoke torn out of the pod, left hanging behind it
	for k in 30:
		var b := (floorf(t / 0.085) - k) * 0.085
		var c := t - b
		if b < HIT + 0.05 or c < 0.0:
			continue
		var h := FX.hs(floorf(b / 0.085 + 0.5), 11.0)
		var g := 0.17 + 0.10 * h + 0.09 * c
		FX.soft(sm, (on(Vector3(0.0, 0.7, 0.95)).call(b) as Vector3) + back(b, t) + Vector3(-0.1 - 0.2 * c, 0.25 * c, 0.2 + 1.0 * c + 0.25 * h), 0.20 + 0.42 * c + 0.10 * h, Color(g, g, g, 0.50 * (1.0 - 0.45 * R.ss(3.0, 7.0, b - HIT)) * minf(1.0, c * 10.0) * pow(maxf(0.0, 1.0 - c / 2.5), 1.3)))
	for k in 2:
		var n := floorf(t * 2.7 + k * 0.5)
		var c := (t * 2.7 + k * 0.5 - n) / 2.7
		if FX.hs(n, k) > 0.4 and t - c > HIT:
			R.sparks(S, T, (on(PO).call(t - c) as Vector3) + back(t - c, t), c, 8, 3.0, Vector3(-0.3, 0.8, 0.3), 0.45, int(n) * 3 + k)
	for k in 6:      # bent rim grinding on the shell
		var c := fposmod(t, 0.28) + 0.05 * k
		if t - c > HIT + 0.2 and FX.hs(floorf((t - c) * 9.0), 8.0) > 0.5:
			R.sparks(S, T, (on(Vector3(-0.5, 0.45, -1.0)).call(t - c) as Vector3) + back(t - c, t), c, 3, 2.8, Vector3(-1, 0.3, 0.4), 0.32, k + int(t * 9.0))
