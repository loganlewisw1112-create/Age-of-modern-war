extends RefCounted
## Jackknife: a rocket takes out the truck's front at speed. The cab slews round, forty tonnes of trailer keep pushing and swing past it, the coupling tears, the trailer trips over its own wheels, crashes onto its side, slides, and burns.
const R = preload("../rig.gd")
const K = preload("../../atlas_blackline_trailer/boxwreck.gd")
const V = K.V
const MV = preload("../mastmove.gd")
const FX = preload("../ship_fx.gd")
const X = V.X
const Y = V.Y
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 11.5
const H := 1.30
const TEAR := 3.05      # the coupling lets go
const TIP := 2.55       # wheels on the left lift
const DOWN := 3.85      # it lies
const REST := 5.75
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: jackknife crash", "len": LEN, "loop": false, "cw": 400, "ch": 250, "px": 0.5, "py": 0.58, "K": 5, "views": [0, 225]}
static func speed(t: float) -> float:      # of the trailer's middle, along the road
	return V.path([[0.0, 10.5], [H, 10.5], [H + 0.5, 9.3], [TEAR, 6.6], [DOWN, 4.9], [REST, 0.0], [LEN + 1.0, 0.0]], t)
static func psi(t: float) -> float:      # trailer
	return V.path([[0.0, 0.0], [H + 0.20, 0.0], [H + 0.7, -0.10], [2.6, -0.68], [DOWN, -1.18], [REST - 0.3, -1.36], [LEN + 1.0, -1.36]], t)
static func the(t: float) -> float:      # tractor
	return V.path([[0.0, 0.0], [H, 0.0], [H + 0.5, -0.30], [2.5, -1.22], [TEAR, -1.72], [TEAR + 1.3, -2.42], [LEN + 1.0, -2.42]], t)
static var _g: Array = []
static func mid(t: float) -> Vector2:      # middle of the trailer in the world
	if _g.is_empty():
		var x := -14.0
		for i in int(LEN / 0.01) + 220:
			_g.append(x)
			x += speed(i * 0.01) * 0.01
	var u := clampf(t, 0.0, LEN + 1.9) / 0.01
	var i := int(u)
	return Vector2(lerpf(_g[i], _g[i + 1], u - i), 0.9 * V.ss(2.0, REST, t))
static func pin(t: float) -> Vector2:
	return mid(t) + Vector2.from_angle(psi(t)) * X.KX
static func cab_at(t: float) -> Vector3:      # tractor's origin and heading
	var f := func(q: float) -> Vector2: return pin(q) - Vector2.from_angle(the(q)) * Y.HX
	if t <= TEAR:
		var p: Vector2 = f.call(t)
		return Vector3(p.x, p.y, the(t))
	var p: Vector2 = f.call(TEAR)
	var v: Vector2 = (p - (f.call(TEAR - 0.04) as Vector2)) / 0.04
	var d := t - TEAR
	p += v * 0.62 * (1.0 - exp(-d / 0.62))
	return Vector3(p.x, p.y, the(t))
static var _t: Array = []
static func tab() -> Array:      # same rows as drive()
	if _t.is_empty():
		var roll := [0.0, 0.0, 0.0, 0.0]
		var last := cab_at(0.0)
		for i in int(LEN / 0.01) + 200:
			var t := i * 0.01
			var c := cab_at(t)
			var s := (Vector2(c.x, c.y) - Vector2(last.x, last.y)).dot(Vector2.from_angle(c.z))
			var lock := 1.0 - 0.9 * V.ss(H, H + 0.3, t)
			roll[0] += s * lock
			roll[1] += s * lock
			roll[2] += speed(t) * 0.01 * cos(psi(t)) * (1.0 - 0.7 * V.ss(H + 0.2, H + 0.8, t))
			roll[3] = roll[2]
			last = c
			_t.append([c.x + cos(c.z) * V.PX, c.y + sin(c.z) * V.PX, c.z, psi(t)] + roll)
	return _t
static func ground(t: float) -> Vector2:
	var c := cab_at(t)
	return mid(t) * 0.62 + Vector2(c.x, c.y) * 0.38 + Vector2(-1.2, 0) * V.ss(3.0, 5.5, t)
static func back(t0: float, t: float) -> Vector3:
	var g := ground(t0) - ground(t)
	return Vector3(g.x, g.y, 0)
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	if t > H and t < H + 0.07:
		o[0] += 0.30
		o[1] += 0.10
	var s := V.ss(H + 0.05, H + 0.6, t)
	o[0] -= 0.12 * s
	o[1] -= 0.040 * s
	o[2] -= 0.045 * s * (1.0 - V.ss(TEAR, TEAR + 0.8, t)) - 0.02 * s
	o[4] -= 0.045 * V.ss(H + 0.4, TIP, t)
	return o
static func springs(t: float) -> Array:
	return V.body("jack", tab(), t, more, 1.2)
static func tilt(t: float) -> float:
	var u := clampf((t - TIP) / (DOWN - TIP), 0.0, 1.0)
	var o := PI / 2 * (0.10 * u + 0.90 * pow(u, 2.7))
	var d := t - DOWN
	if d > 0.0:
		o -= 0.055 * absf(sin(8.0 * d)) * exp(-3.4 * d)
	return o
static func over(t: float) -> Transform3D:      # rolls over its lower right edge
	var e := Vector3(0, 1.93, 0.0)
	var b := Basis(Vector3(1, 0, 0), -tilt(t))
	return Transform3D(b, e - b * e)
static func gr(t: float) -> Transform3D:      # trailer's place on the ground
	var m := mid(t) - ground(t)
	return Transform3D(Basis(Z, psi(t)), Vector3(m.x, m.y, 0))
static func box_at(t: float) -> Transform3D:
	if t < TIP:
		return V.hulls(tab(), t, ground(t), springs(t))[0]
	var k := V.ss(TIP, TIP + 0.3, t)
	var F: Transform3D = V.hulls(tab(), minf(t, TIP), ground(minf(t, TIP)), springs(minf(t, TIP)))[0]
	var lean := (gr(minf(t, TIP)).affine_inverse() * F).interpolate_with(Transform3D.IDENTITY, k)
	return gr(t) * over(t) * lean
static func cab_hull(t: float) -> Transform3D:
	return V.hulls(tab(), t, ground(t), springs(t))[1]
static func onb(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return box_at(q) * p
static func onc(p: Vector3) -> Callable:
	return func(q: float) -> Vector3: return cab_hull(q) * p
static func squad(_t: float) -> Array:
	return []
static func marks(S: Array, t: float) -> void:      # rubber on the road, then a long scrape
	var g := ground(t)
	var T := M.pose(Vector2.ZERO, 0.0)
	var p := M.part(S, -6)
	var st := 0.06
	var n := int((minf(t, REST) - H - 0.1) / st)
	for i in maxi(0, n):
		var a := H + 0.1 + i * st
		var b := a + st
		var rows: Array = []
		if a < TEAR + 1.4:
			for s: float in [-1.0, 1.0]:
				rows.append([V.fr(cab_at(a)) * Vector3(-3.6, s * 1.40, 0), V.fr(cab_at(b)) * Vector3(-3.6, s * 1.40, 0), 0.24, 0.40])
				rows.append([V.fr(cab_at(a)) * Vector3(2.4, s * 1.40, 0), V.fr(cab_at(b)) * Vector3(2.4, s * 1.40, 0), 0.22, 0.34])
		var A := Transform3D(Basis(Z, psi(a)), Vector3(mid(a).x, mid(a).y, 0))
		var B := Transform3D(Basis(Z, psi(b)), Vector3(mid(b).x, mid(b).y, 0))
		if a < TIP + 0.5:
			for q: Array in [[-4.0, 1.61], [-6.6, 1.61], [-4.0, -1.61], [-6.6, -1.61]]:
				if q[1] < 0.0 and a > TIP:
					continue
				rows.append([A * Vector3(q[0], q[1], 0), B * Vector3(q[0], q[1], 0), 0.24, 0.42])
		if a > DOWN - 0.05:
			for q: Array in [[8.0, 6.2, 0.10, 0.5], [2.0, 6.2, 0.08, 0.35], [-3.0, 6.2, 0.10, 0.4], [-8.0, 6.2, 0.12, 0.5], [-8.0, 2.2, 0.10, 0.45], [8.0, 2.2, 0.08, 0.35]]:
				rows.append([A * Vector3(q[0], q[1], 0), B * Vector3(q[0], q[1], 0), q[2], q[3]])
		for r: Array in rows:
			var d: Vector3 = (r[1] as Vector3) - (r[0] as Vector3)
			if d.length() < 0.004:
				continue
			var w := d.normalized().cross(Z) * float(r[2])
			var o := Vector3(-g.x, -g.y, 0)
			var e := d.normalized() * 0.03
			M.dpoly(p, T, [(r[0] as Vector3) - w + o - e, (r[1] as Vector3) - w + o + e, (r[1] as Vector3) + w + o + e, (r[0] as Vector3) + w + o - e], Color(0.05, 0.05, 0.055, float(r[3])), Z)
static func props(S: Array, T: Dictionary, t: float) -> void:
	V.road(S, V.bend(-60.0, -1.2, 260.0, 10.0, 0.0), ground(t), 0.0, 3.9, 50.0)
	marks(S, t)
	var skip := []
	for i in 4:
		skip.append_array(["r%d-1" % i, "r%d1" % i])
	var n := S.size()
	V.wheels(S, tab(), t, ground(t), -0.34 * V.ss(H, H + 0.4, t), skip + (["t01"] if t > H else []))
	var F := [box_at(t), cab_hull(t)]
	V.cab(S, F[1], 1.0 if t < H else 0.0)
	if t < TEAR - 0.35:
		V.hoses(S, F)
	V.V.scorch(S, n, 0.35 * V.ss(H, H + 0.8, t) + 0.45 * V.ss(4.0, 9.0, t))
	n = S.size()
	var Wh := gr(t) * over(t) if t >= TIP else gr(t)
	var p := V.at(tab(), t)
	V.trailer_wheels(S, Wh, p[6], p[7])
	V.box(S, F[0], {"light": "off" if t > TEAR else "white"})
	if t > DOWN:
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(0, 0, 0), Vector3(0, 0, 1), 0.01, -1.0, 1.0)
	V.V.scorch(S, n, 0.45 * V.ss(DOWN + 0.6, 9.5, t))
	n = S.size()
	if t >= H:
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(3.3, 1.64, 1.7), Vector3(0, 1, 0), 0.42, t - H, 3.0)
		R._move(S, n, S.size(), F[1])
	if t >= DOWN + 0.4:      # roof torn open where the load broke through
		n = S.size()
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(-2.2, 0.3, X.RT + 0.02), Z, 0.62 * V.ss(DOWN + 0.4, DOWN + 0.6, t), t - DOWN - 0.4, 6.0)
		MV.wound(S, M.pose(Vector2.ZERO, 0.0), Vector3(3.0, 0.7, X.RT + 0.02), Z, 0.40 * V.ss(DOWN + 0.5, DOWN + 0.7, t), t - DOWN - 0.5, 2.0)
		R._move(S, n, S.size(), F[0])
	var g := ground(t)
	var h := cab_at(H)
	K.wheel(S, V.fr(h) * Vector3(3.55, 1.5, 0.66), Vector3(8.5, 3.6, 4.2), t - H, g, 3.0)
	V.NM.scraps(S, T, onc(Vector3(3.4, 1.7, 1.8)).call(H), Vector3(1.0, 0.7, 0.1), t - H, 16, 4.0, back(H, t), 1.3)
	V.NM.scraps(S, T, onb(Vector3(0, 1.9, 4.2)).call(DOWN), Vector3(0.9, 0.2, 0.1), t - DOWN, 20, 8.0, back(DOWN, t), 1.4)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	V.exhaust(S, tab(), ground, minf(t, H), 1.0 - V.ss(H, H + 0.04, t))
	var hp: Vector3 = onc(Vector3(3.4, 1.65, 1.7)).call(H)
	MV.rocket(S, T, t, H, Vector3(30.0, 26.0, 2.0), hp, back(H, t))
	FX.blast(S, T, hp + back(H, t), t - H, 1.10, {"air": true})
	K.fireball(S, hp + back(H, t), t - H, 1.7, 4.0)
	for k in 40:      # tyre smoke, then dust of the slide
		var st := 0.055
		var b := (floorf(t / st) - k) * st
		var d := t - b
		if b < H + 0.15 or b > REST - 0.25:
			continue
		var i := int(roundf(b / st))
		var u := FX.hs(i, 3.0)
		var v := FX.hs(i, 8.0)
		var c: Vector3
		var white := b < DOWN - 0.35
		if white:
			c = (Transform3D(Basis(Z, psi(b)), Vector3(mid(b).x, mid(b).y, 0)) * Vector3(-3.4 - 3.8 * u, 1.6 if i % 2 else -1.6 * float(b < TIP) + 1.6 * float(b >= TIP), 0.2)) if i % 3 else V.fr(cab_at(b)) * Vector3(-3.6, 1.4 if v > 0.5 else -1.4, 0.2)
		else:
			c = Transform3D(Basis(Z, psi(b)), Vector3(mid(b).x, mid(b).y, 0)) * Vector3(-8.2 + 16.4 * u, 6.0 * v + 1.0, 0.2)
		c += Vector3(0.9 * d * (0.4 + u), 0.3 * d * (v - 0.5), 0.45 * d) - Vector3(g.x, g.y, 0)
		var col := Color(0.80, 0.80, 0.79) if white else Color(0.60, 0.55, 0.45)
		FX.soft(M.part(S, 8), c, (0.35 + 0.85 * (1.0 - exp(-1.6 * d))) * (0.7 + 0.6 * v) * (1.0 if white else 1.35), Color(col.r, col.g, col.b, 0.30 * minf(1.0, d * 6.0) * maxf(0.0, 1.0 - d / 2.2)))
	for k in 12:      # the wall hits the ground along its whole length
		var c := gr(DOWN) * Vector3(-8.0 + 1.45 * k, 6.4, 0.05) + back(DOWN, t)
		R.dust(S, c, t - DOWN + 0.04 - 0.01 * (k % 3), 1.25, gr(DOWN).basis * Vector3(0, 1.0, 0.1), 1.2)
	if t > DOWN - 0.03 and t < REST:      # steel on asphalt
		var f := floorf(t / 0.05)
		for k in 5:
			var q := FX.hs(f - k, 6.0)
			var b := (f - k) * 0.05
			var c := gr(b) * Vector3(-7.8 + 15.6 * q, [6.25, 2.0, 6.25][k % 3], 0.06) + back(b, t)
			R.sparks(S, T, c, t - b, 9, 3.6 * speed(b) / 5.0, Vector3(-0.7, 0.2, 0.55), 0.42, int(f) - k)
	if t > TEAR - 0.02:
		R.sparks(S, T, onb(Vector3(X.KX, 0, 1.4)).call(TEAR) + back(TEAR, t), t - TEAR, 20, 4.2, Vector3(0.4, 0, 0.6), 0.5, 77)
	var up := V.ss(DOWN, 8.5, t)
	V.V.burn(S, T, onc(Vector3(3.3, 1.3, 2.2)), t, H + 0.12, 0.95 + 0.5 * up, 0.8, 2)
	V.V.burn(S, T, onc(Vector3(1.7, 0.2, 3.3)), t, H + 0.6, 0.85 + 0.7 * up, 0.9, 5)
	V.V.burn(S, T, onc(Vector3(-1.2, 1.2, 1.2)), t, 4.4, 0.95, 0.5, 9)
	V.V.burn(S, T, onb(Vector3(-2.2, 0.3, X.RT + 0.05)), t, DOWN + 0.7, 0.8 + 0.9 * up, 1.0, 12)
	V.V.burn(S, T, onb(Vector3(3.0, 0.7, X.RT + 0.05)), t, DOWN + 1.1, 0.6 + 0.8 * up, 0.8, 15)
	V.V.burn(S, T, onb(Vector3(5.6, -1.0, 1.0)), t, DOWN + 1.6, 0.5 + 0.8 * up, 0.6, 18)
	K.fireball(S, onb(Vector3(-2.2, 0.3, X.RT + 0.6)).call(t), t - DOWN - 0.42, 1.8, 9.0)
static func dbg() -> void:      # cab against trailer: smallest gap between the cab's outline and the trailer's (standing or lying), in metres
	if not OS.get_environment("PART").begins_with("0"):
		return
	var w := [99.0, 0.0]
	var t := 0.0
	while t < LEN:
		var G := gr(t).affine_inverse()
		var C := V.fr(cab_at(t))
		C.origin -= Vector3(ground(t).x, ground(t).y, 0)
		var a := tilt(t)
		var y0 := -1.93 if a < 0.02 else 1.93 - 3.86 * cos(a)
		var y1 := 1.93 if a < 0.02 else 1.93 + 4.4 * sin(a)
		for i in 40:
			for s: float in [-1.45, 1.45]:
				var q := G * (C * Vector3(lerpf(-0.04, 5.25, i / 39.0), s, 0))
				var d := maxf(maxf(y0 - q.y, q.y - y1), maxf(-8.3 - q.x, q.x - 8.3))
				if d < float(w[0]):
					w = [d, t]
		t += 0.02
	print("CHK %s cab to trailer %.2f m at %.2f" % ["pass" if float(w[0]) > 0.02 else "FAIL", w[0], w[1]])
