extends RefCounted
## Driving: over rubble with every wheel climbing on its own arm, then sliding sideways with all six wheels steered, then turning on the spot.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 9.6
const DT := 0.01
# lumps of concrete: x, y, half length, half width, height, turn
const ROCK := [[4.3, 2.18, 0.55, 0.36, 0.33, 0.06], [5.9, -2.05, 0.60, 0.50, 0.19, -0.05], [7.5, 2.05, 0.50, 0.50, 0.16, 0.08], [8.5, -2.18, 0.55, 0.36, 0.34, -0.07], [10.3, 2.18, 0.70, 0.36, 0.27, 0.03], [11.1, -2.05, 0.45, 0.50, 0.14, 0.10]]
const JUNK := [[5.0, 0.4, 0.16], [6.5, 1.2, 0.12], [6.9, -0.9, 0.20], [9.2, 0.7, 0.15], [9.9, -1.2, 0.13], [3.3, -3.0, 0.22], [7.9, 3.2, 0.26], [11.9, 3.3, 0.20], [5.6, 3.4, 0.17], [10.0, -3.3, 0.24], [12.6, -0.5, 0.12]]

static func info() -> Dictionary:
	return {"title": "Lifeline: rubble, sideways slide, turn on the spot", "len": LEN, "loop": false, "cw": 128, "ch": 92, "px": 0.5, "py": 0.65, "K": 9, "views": [315, 25]}
static func speed(t: float) -> float:
	return 3.35 * (1.0 - R.ss(5.75, 6.75, t))
static func slide(t: float) -> float:      # steering of all wheels
	return 0.86 * R.ss(4.45, 5.05, t) * (1.0 - R.ss(6.45, 6.95, t))
static func spot(t: float) -> float:      # how far the wheels are set for turning on the spot
	return R.ss(6.60, 7.05, t) * (1.0 - R.ss(9.05, 9.5, t))
static func yaw(t: float) -> float:
	return -2.05 * R.ss(7.0, 9.15, t)
static var tab: Array = []      # [x, y, metres rolled]
static func at(t: float) -> Array:
	if tab.is_empty():
		var p := [0.0, 0.0, 0.0]
		for i in int(LEN / DT) + 60:
			tab.append(p.duplicate())
			var q := (i + 0.5) * DT
			p[0] += speed(q) * cos(slide(q)) * DT
			p[1] += speed(q) * sin(slide(q)) * DT
			p[2] += speed(q) * DT
	var u := maxf(0.0, t / DT)
	var i := mini(int(u), tab.size() - 2)
	var o: Array = []
	for k in 3:
		o.append(lerpf(tab[i][k], tab[i + 1][k], u - i) if t >= 0.0 else float(tab[1][k]) * t / DT)
	return o
static func ground(t: float) -> Vector2:
	var p := at(t)
	return Vector2(p[0], p[1])
## How far the hub is lifted: a round wheel rolling up and over every lump under it.
static func lift(x: float, y: float) -> float:
	var g := maxf(0.0, 0.02 + 0.6 * V.rough(x, y))
	for r: Array in ROCK:
		var dy := absf(y - float(r[1])) - float(r[3])
		var dx := maxf(0.0, absf(x - float(r[0])) - float(r[2]))
		if dy < 0.24 and dx < D.WR:
			g = maxf(g, (float(r[4]) + sqrt(D.WR * D.WR - dx * dx) - D.WR) * (1.0 - R.ss(0.0, 0.24, dy)))
	return g
static func gs(t: float) -> Array:
	var p := ground(t)
	var w := yaw(t)
	var o: Array = []
	for i in 6:
		var q := Vector2(D.WX[i % 3], (-1.0 if i < 3 else 1.0) * D.WY).rotated(w) + p
		o.append(lift(q.x, q.y))
	return o
static func load_(t: float) -> Array:
	var g := gs(t)
	var m := 0.0
	for q: float in g:
		m += q / 6.0
	var h := 0.03
	var ax := (speed(t + h) * cos(slide(t + h)) - speed(t - h) * cos(slide(t - h))) / (2 * h)
	var ay := (speed(t + h) * sin(slide(t + h)) - speed(t - h) * sin(slide(t - h))) / (2 * h)
	return [m * 0.85, (g[0] + g[3] - g[2] - g[5]) * 0.045 + ax * 0.007, (g[0] + g[1] + g[2] - g[3] - g[4] - g[5]) * 0.030 - ay * 0.010]
static func car(t: float) -> Dictionary:
	var q := V.spring("drive", load_, t, 8.0, 0.5)
	var st: Array = []
	var sp: Array = []
	for i in 6:
		var y := (-1.0 if i < 3 else 1.0) * D.WY
		var x: float = D.WX[i % 3]
		st.append(slide(t) + atan(-x / y) * spot(t))
		sp.append((float(at(t)[2]) - signf(y) * yaw(t) * sqrt(x * x + y * y)) / 0.70)
	return {"fill": 0.6, "g": gs(t), "st": st, "spin": sp, "heave": q[0], "pitch": q[1], "roll": q[2]}
static func squad(_t: float) -> Array:
	return []
## A broken piece of concrete: uneven outline, chipped top, dirty.
static func lump(S: Array, F: Dictionary, a: float, b: float, h: float, seed: int) -> void:
	var p := M.part(S, 2)
	var lo: Array = []
	var hi: Array = []
	for k in 9:
		var an := TAU * k / 9.0 + 0.35 * (FX.hs(seed, k) - 0.5)
		# towards a square outline, so that a wheel finds the top where it should be
		var q := Vector2(cos(an), sin(an))
		q /= maxf(absf(q.x), absf(q.y))
		q = q.lerp(q.normalized(), 0.35) * (0.90 + 0.22 * FX.hs(seed, k + 40.0))
		lo.append(Vector3(q.x * a, q.y * b, 0.0))
		hi.append(Vector3(q.x * a * 0.90, q.y * b * 0.88, 0.0))
	var k0 := 0.30 + 0.16 * FX.hs(seed, 3.0)
	var top: Array = []
	var side: Array = []
	for c: Color in R.CONCRETE:
		top.append(c.darkened(k0).lerp(Color(0.33, 0.32, 0.27), 0.25))
		side.append(c.darkened(k0 + 0.10).lerp(Color(0.33, 0.32, 0.27), 0.25))
	M.prism(p, F, lo, Vector3(0, 0, h * 0.70), side)
	for k in hi.size():
		hi[k].z = h * 0.70
	M.prism(p, F, hi, Vector3(0, 0, h * 0.30), top)
static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	for i in ROCK.size():
		var r: Array = ROCK[i]
		var c := Vector3(float(r[0]) - g.x, float(r[1]) - g.y, 0)
		if c.length() > 9.5:
			continue
		var F := M.sub(T, c, r[5])
		lump(S, F, r[2], r[3], r[4], i)
		for k in 5:      # bits that broke off it
			var h := FX.hs(i, k + 20.0)
			var an := k * 1.26 + h
			lump(S, M.sub(F, Vector3(cos(an) * (float(r[2]) + 0.16), sin(an) * (float(r[3]) + 0.14), 0), h * 6.0), 0.05 + 0.07 * h, 0.04 + 0.05 * h, 0.04 + 0.06 * h, i * 7 + k + 30)
		for k in 3:      # bent bars out of the broken end
			var a := Vector3(float(r[2]) - 0.02, -0.18 + 0.17 * k, float(r[4]) * 0.55)
			V.L.rod(M.part(S, 1), F, a, a + Vector3(0.16 + 0.04 * k, 0.05 * (k - 1), -0.05), 0.012, V.C.rp(Color8(96, 70, 54)), 5)
	for r: Array in JUNK:
		var c := Vector3(float(r[0]) - g.x, float(r[1]) - g.y, 0)
		if c.length() < 9.5:
			lump(S, M.sub(T, c, float(r[0]) * 1.7), r[2], float(r[2]) * 0.7, float(r[2]) * 0.6, int(float(r[0]) * 10.0))
	D.lifeline(S, M.sub(T, Vector3.ZERO, yaw(t)), car(t))
static func effects(S: Array, _T: Dictionary, t: float) -> void:
	var st := 0.10
	for k in 10:
		var b := (floorf(t / st) - k) * st
		var turn := absf(yaw(b + 0.02) - yaw(b - 0.02)) / 0.04 * 2.4
		var v := speed(b) + turn
		if b < -0.8 or v < 0.8:
			continue
		var i := posmod(int(round(b / st)) * 5, 6)
		var q := Vector2(D.WX[i % 3], (-1.0 if i < 3 else 1.0) * D.WY).rotated(yaw(b)) + ground(b) - ground(t)
		R.dust(S, Vector3(q.x - 0.3, q.y, 0.06), t - b, 0.36 * clampf(v / 4.0, 0.4, 1.0), Vector3.ZERO, 0.95)
	for i in ROCK.size():      # grit off the lumps as a wheel rides up
		for w in 3:
			var r: Array = ROCK[i]
			var tt := (float(r[0]) - float(r[2]) - 0.35 - float(D.WX[w])) / 3.35
			R.dust(S, Vector3(float(r[0]) - ground(t).x, float(r[1]) - ground(t).y, float(r[4])), t - tt - 0.1, 0.26, Vector3.ZERO, 0.8)
