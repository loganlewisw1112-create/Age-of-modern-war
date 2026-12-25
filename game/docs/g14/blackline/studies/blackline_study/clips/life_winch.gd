extends RefCounted
## Under fire: it backs up, the tail doors swing out as shield walls, a magnet line shoots out to the sled and the winch hauls a crippled Blackline up the ramp; then it closes up.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const KN = preload("crouch_fire.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const LEN := 9.0
const BACK := 3.4                  # it reverses this far
const HOOK := [2.10, 2.55]         # line flies out
const PULL := [2.75, 6.25]
const XS := -6.45                  # where the sled waits
const SIN := -1.95                 # its place in the bay
const UPAT := 6.35                 # the two guards stop firing and rise
const G := [[Vector3(-8.75, -1.35, 0), 3.27, 0.0], [Vector3(-8.35, 1.75, 0), 2.92, 0.55]]

static func info() -> Dictionary:
	return {"title": "Lifeline: sled and winch under fire", "len": LEN, "loop": false, "cw": 150, "ch": 94, "px": 0.36, "py": 0.41, "K": 9, "views": [180, 232]}
static func ground(t: float) -> Vector2:
	if t < 0.0:
		return Vector2(BACK - BACK * 2.0 / 1.7 * t, 0)
	var s := clampf(t / 1.7, 0.0, 1.0)      # brakes to a stop, going backward
	return Vector2(BACK * 2.0 * (0.5 - (s - s * s * s + 0.5 * s * s * s * s)), 0)
static func load_(t: float) -> Array:
	var k := R.ss(1.45, 2.1, t) * (1.0 - R.ss(7.1, 8.0, t))
	var on := R.ss(4.6, 5.6, t)
	return [-0.07 * k - 0.008 * on, 0.035 * k + V.acc(ground, t) * 0.006 + 0.004 * on, 0.0]
static func car(t: float) -> Dictionary:
	var q := V.spring("winch", load_, t, 8.0, 0.55)
	return {"fill": 0.45, "spin": ground(t).x / 0.70, "heave": q[0], "pitch": q[1], "roll": q[2], "sled_in": false,
		"walls": R.ss(0.75, 1.95, t) * (1.0 - R.ss(6.95, 8.25, t)), "ramp": R.ss(1.05, 2.05, t) * (1.0 - R.ss(6.75, 7.85, t)), "cover": R.ss(0.95, 2.15, t) * (1.0 - R.ss(6.95, 8.35, t))}
## The way the runners slide: ground, ramp, bay floor. Returns height at x.
static func track(x: float, H: Vector3, I: Vector3, tip: float) -> float:
	if x <= tip:
		return 0.0
	if x <= H.x:
		return lerpf(0.0, H.z, (x - tip) / (H.x - tip))
	return lerpf(H.z, I.z, (x - H.x) / (I.x - H.x))
static func sled_at(xc: float, B: Dictionary) -> Transform3D:
	var H := M.wm(B, Vector3(D.XT, 0, D.FLOOR + 0.03))
	var I := M.wm(B, Vector3(0.4, 0, D.FLOOR + 0.012))
	var dn := asin(clampf((H.z + 0.02) / (D.RL + 0.10), 0.02, 0.95))
	var tip := H.x - cos(dn) * (D.RL + 0.10)
	var flat_ := atan2(I.z - H.z, I.x - H.x)
	var up := atan2(H.z, H.x - tip)
	var th := lerpf(up * R.ss(tip - 1.0, tip + 0.95, xc), flat_, R.ss(H.x - 0.35, H.x + 0.55, xc))
	var z := -9.0
	for i in 24:      # lowest it can lie at this tilt
		var u := lerpf(-1.0, 1.0, i / 23.0)
		z = maxf(z, track(xc + u * cos(th), H, I, tip) - u * sin(th))
	return Transform3D(Basis(Vector3(0, 1, 0), -th), Vector3(xc, 0, z))
static func xc(t: float) -> float:
	var s := clampf((t - float(PULL[0])) / (float(PULL[1]) - float(PULL[0])), 0.0, 1.0)
	# takes up the slack, steady pull, eases in
	var a := 0.12
	var b := 0.20
	var v := 1.0 / (1.0 - a * 0.5 - b * 0.5)
	var q := 0.0
	if s < a:
		q = 0.5 * v * s * s / a
	elif s < 1.0 - b:
		q = v * (s - a * 0.5)
	else:
		q = 1.0 - 0.5 * v * (1.0 - s) * (1.0 - s) / b
	return lerpf(XS, SIN, q)
static func crip(t: float) -> Dictionary:      # on its back on the sled, awake, holding the rims
	var p := V.lying("strap")
	var up := R.ss(1.2, 1.9, t) * (1.0 - R.ss(4.4, 5.2, t))
	var look := 0.5 * sin(t * 1.3)
	var j := 0.010 * sin(t * 23.0) * R.ss(2.75, 2.9, t) * (1.0 - R.ss(5.9, 6.2, t))
	p.hB = V.lb(Vector3(0.15 + 0.75 * up, 0.25 * look, 1.0 - 0.35 * up), Vector3(-1, 0, 0.1 + 0.8 * up))
	p.lit = 0.9
	p.hide = ["shinl", "rifle"]
	p.lh = {"p": Vector3(0.02, -0.33, 0.02 + j), "x": Vector3(0.55, 0.1, -0.8), "z": Vector3(0.2, -1, 0.1), "curl": 0.95}
	p.rh = {"p": Vector3(-0.04, 0.33, 0.02 - j), "x": Vector3(0.55, -0.1, -0.8), "z": Vector3(0.2, 1, 0.1), "curl": 0.95}
	p.polel = Vector3(-0.3, -1.0, 0.4)
	p.poler = Vector3(-0.3, 1.0, 0.4)
	p.fr = Vector3(0.90, 0.13, -0.09)
	p.kr = Vector3(0, 0.2, 1)
	return p
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var a := car(t)
	D.lifeline(S, T, a)
	V.inside(S, T, a, t, [[1, ["shinr"], 1.0, "strap", 1.0], [2, ["arml"], -1.0, "strap", 1.0]])
	var g := ground(t).x
	var B := D.bayf(T, a)
	var x := xc(t)
	var X := sled_at(x, B)
	if t < float(PULL[0]):
		X.origin.x -= g
	var n: int = S.size()
	D.sled(S, T)
	var p := crip(t)
	p["root"] = V.K.at(Vector3(0.03, 0, 0.085 + V.REST), PI)
	R.build(S, T, p)
	R._move(S, n, S.size(), X)
	# magnet line
	var bar := X * Vector3(1.16, 0, 0.12)
	var drum := M.wm(B, D.DRUM + Vector3(-0.02, 0.0, 0.09))
	var lip := M.wm(B, Vector3(D.XT + 0.02, 0.0, D.FLOOR + 0.06))
	var pt := M.part(S, 1)
	var I := D.flat(T)
	var rp = V.C.rp(V.C.STEEL.lightened(0.15))
	if t >= float(HOOK[0]):
		var u := clampf((t - float(HOOK[0])) / (float(HOOK[1]) - float(HOOK[0])), 0.0, 1.0)
		var e := drum.lerp(lip, minf(1.0, u * 3.0)) if u < 0.333 else lip.lerp(bar, (u - 0.333) / 0.667) + Vector3(0, 0, 0.55 * sin(PI * (u - 0.333) / 0.667))
		if u >= 1.0:
			e = bar
		var sag := 0.10 * (1.0 - R.ss(float(HOOK[1]), float(PULL[0]), t)) if u >= 1.0 else 0.05
		if e.x < lip.x:
			V.L.rod(pt, I, drum, lip, 0.011, rp, 6)
			var q := lip
			for k in 6:
				var w := (k + 1) / 6.0
				var r := lip.lerp(e, w) - Vector3(0, 0, sag * sin(PI * w))
				V.L.rod(pt, I, q, r, 0.011, rp, 6)
				q = r
		else:
			V.L.rod(pt, I, drum, e, 0.011, rp, 6)
		var hd := (e - lip).normalized() if e.x < lip.x else (e - drum).normalized()
		V.L.rod(pt, I, e - hd * 0.10, e, 0.050, V.C.rp(V.C.PODD), 12)
		V.L.rod(pt, I, e - hd * 0.02, e + hd * 0.02, 0.062, V.C.rp(V.C.STEEL.darkened(0.2)), 12)
	for k in 2:
		var q: Array = V.covering(KN, t + 0.0, UPAT + float(G[k][2]))
		var w: Dictionary = R.full(q[0])
		w.erase("pins")
		w["root"] = V.K.at((G[k][0] as Vector3) - Vector3(g, 0, 0), G[k][1])
		R.build(S, T, w)
static func fire_times(k: int) -> Array:      # when guard k fires, clip time -> the approved bursts, round after round
	var o: Array = []
	var stop: float = UPAT + float(G[k][2])
	for r in range(1, 6):
		for s: float in KN.SHOTS:
			var c := stop - 1.64 * r + 0.20 + s - 0.60
			if c > 0.0:
				o.append(c)
	o.sort()
	return o
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.wheel_dust(S, ground, t, 0.8, 0.30)
	for k in 2:
		var stop: float = UPAT + float(G[k][2])
		var ti := fire_times(k)
		var tr: Array = []
		for i in ti.size():
			if i % 3 == 0:
				tr.append(i)
		R.shots(S, T, t, 0.0, ti, tr, func(t0):
			var q: Dictionary = R.full(V.covering(KN, t0, stop)[0])
			q["root"] = V.K.at((G[k][0] as Vector3) - Vector3(ground(t0).x, 0, 0), G[k][1])
			return R.rifle_muzzle(q), ground)
	R.sparks(S, T, Vector3(XS + 1.16, 0, 0.13), t - float(HOOK[1]), 7, 1.8, Vector3(0.4, 0, 1), 0.35, 3)
	var x := xc(t)      # dust under the runners
	if t > float(PULL[0]) and x < -4.6:
		for i in 5:
			var b := (floorf(t / 0.12) - i) * 0.12
			if b > float(PULL[0]) + 0.1:
				R.dust(S, Vector3(xc(b) - 1.0, 0.24 * (1 if int(b / 0.12) % 2 == 0 else -1), 0.02), t - b, 0.16, Vector3(-0.2, 0, 0), 0.6)
	# incoming fire that the shield walls and the ground take
	for v: Array in [[2.95, Vector3(-4.9, -1.42, 1.15), 0.24], [3.10, Vector3(-4.8, -1.40, 0.90), 0.2], [3.90, Vector3(-4.7, 1.40, 1.30), 0.2], [4.60, Vector3(-4.9, -1.42, 1.35), 0.2], [4.72, Vector3(-4.6, -1.38, 1.05), 0.2]]:
		R.sparks(S, T, v[1], t - float(v[0]), 9, 3.2, Vector3(-1, 0.3 * signf(-(v[1] as Vector3).y), 0.5), 0.35, int(float(v[0]) * 10))
		R.flash(S, v[1], t - float(v[0]), 0.16, 0.06)
	for v: Array in [[1.2, Vector3(-9.6, 0.6, 0)], [3.4, Vector3(-7.2, 3.3, 0)], [5.2, Vector3(-9.9, -2.6, 0)]]:
		FX.strike(S, T, (v[1] as Vector3) - Vector3(ground(t).x, 0, 0), t - float(v[0]), int(float(v[0]) * 3), 0.45)
