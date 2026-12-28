extends RefCounted
## Three Atlas box trailers on one curved street (box_raid): the way they drive, where they stand, and how they are drawn as ready-made meshes for scene3.gd. Looks come from trailer.gd, ht90.gd and boxmove.gd.
const V = preload("boxmove.gd")
const X = preload("trailer.gd")
const Y = preload("ht90.gd")
const W = preload("boxwalk.gd")
const A = preload("atlas_kit.gd")
const M = V.M
const Z := Vector3(0, 0, 1)
const R0 := 28.0                         # the tractors' circle about 0, -4
const C0 := Vector2(0, -4)
const S0 := 62.0                         # metres of straight street before it
const STAND := [-62.0, 6.6, 75.0]        # degrees on the circle where each tractor stops: left, middle, right
static func arc(d: float) -> float:
	return S0 + R0 * deg_to_rad(d + 90.0)
static func bend(s: float) -> float:      # turn per metre, eased in and out
	return -(1.0 / R0) * V.ss(S0 - 3.0, S0 + 3.0, s) * (1.0 - V.ss(S0 + PI * R0 - 3.0, S0 + PI * R0 + 3.0, s))
static func ring() -> Array:      # the whole way, one metre a second
	return V.drive("ring", 230.0, func(_t: float) -> float: return 1.0, bend, 0.0)
static func world0() -> Transform3D:
	return Transform3D(Basis(Z, PI / 2.0), Vector3(C0.x - R0, C0.y - S0 - (X.KX - (Y.HX - V.PX)), 0))
static var speed: Callable
static var stop := 8.0
static var len := 90.0
static var _s := PackedFloat32Array()
static func rolled(t: float) -> float:      # metres since the standstill (less than 0 before it)
	if _s.is_empty():
		var x := 0.0
		for i in int(len * 100.0) + 300:
			_s.append(x)
			x += float(speed.call((i + 0.5) * 0.01)) * 0.01
		var k := _s[int(stop * 100.0) + 40]
		for i in _s.size():
			_s[i] -= k
	var u := clampf(t * 100.0, 0.0, _s.size() - 1.001)
	return lerpf(_s[int(u)], _s[int(u) + 1], u - int(u))
static var _tab := [null, null, null]
static var _at := [null, null, null]
static func parked(i: int) -> Transform3D:      # trailer frame (boxwalk.gd) -> world
	if _at[i] == null:
		_at[i] = world0() * V.fr(V.van(ring(), arc(STAND[i])))
	return _at[i]
static func tab(i: int) -> Array:
	if _tab[i] == null:
		var a := arc(STAND[i])
		var s := a + rolled(0.0)
		_tab[i] = V.drive("convoy%d" % i, len, speed, func(t: float) -> float: return bend(a + rolled(t)), stop + 0.4, V.van(ring(), s).z - V.truck(ring(), s).z)
	return _tab[i]
static func hulls(i: int, t: float) -> Array:      # [trailer, tractor] in the world
	var q := V.hulls(tab(i), t, Vector2.ZERO, V.body("convoy%d" % i, tab(i), t, Callable(), 0.8))
	return [parked(i) * (q[0] as Transform3D), parked(i) * (q[1] as Transform3D)]
## a = {"ramp", "door", "in": docks taken (24 numbers 0/1), "lamp"}
static func draw(D, i: int, t: float, a: Dictionary, near := true) -> void:
	V.dull = true
	var F := hulls(i, t)
	var p := V.at(tab(i), t)
	var P := parked(i)
	var F1 := P * V.fr(V.truck(tab(i), t))
	var F0 := P * V.fr(V.van(tab(i), t))
	var st := V.steer(bend(arc(STAND[i]) + rolled(t)))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var e: float = st * [1.0, 0.6, 0.0, 0.0, -0.25][k]
			D.mesh("tyreT%d" % int(s), func(Q: Array) -> void: A.tyre(Q, D.T, s, Y.WR, 0.52), F1 * Transform3D(Basis(Z, e) * Basis(Vector3(0, 1, 0), float(p[4 if s < 0.0 else 5]) / Y.WR), Vector3(Y.AX[k], s * 1.40, Y.WR)))
		for x: float in X.AX:
			D.mesh("tyreV%d" % int(s), func(Q: Array) -> void: A.tyre(Q, D.T, s, X.WR, 0.50), F0 * Transform3D(Basis(Vector3(0, 1, 0), float(p[6 if s < 0.0 else 7]) / X.WR), Vector3(x, s * 1.61, X.WR)))
	D.mesh("cab", func(Q: Array) -> void: V.cab(Q, Transform3D.IDENTITY, 1.0), F[1])
	var k := {}
	if float(a.get("ramp", 0.0)) > 0.004 or float(a.get("door", 0.0)) > 0.004:
		k = {"ramp": snappedf(a.ramp, 0.05), "door": snappedf(a.door, 0.05), "light": "off"}
		if a.has("clamp"):
			k["clamp"] = a.clamp
	D.mesh("van" + str(k), func(Q: Array) -> void: V.box(Q, Transform3D.IDENTITY, k), F[0])
	if near:
		V.hoses(D.S, F)
## Pools of light on the street: headlamps ahead, red behind.
static func pools(i: int, t: float) -> Array:
	var F := hulls(i, t)
	var o: Array = []
	for q: Array in [[8.4, 4.6, 0.80, [1.0, 0.96, 0.86]], [14.0, 7.0, 0.55, [1.0, 0.95, 0.84]]]:
		var c: Vector3 = (F[1] as Transform3D) * Vector3(q[0], 0, 0)
		o.append([c.x, c.y, q[1], q[2], q[3]])
	var b: Vector3 = (F[0] as Transform3D) * Vector3(-10.0, 0, 0)
	o.append([b.x, b.y, 3.0, 0.30, [1.0, 0.42, 0.34]])
	return o
