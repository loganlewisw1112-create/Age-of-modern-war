extends RefCounted
## Parked: the truck stops on the verge, the landing legs come down, the hoses let go and swing back to the cab, the truck sinks out from under the coupling and drives off. What is left looks like a trailer somebody forgot.
const R = preload("../rig.gd")
const V = preload("../../atlas_blackline_trailer/boxmove.gd")
const X = V.X
const Y = V.Y
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 15.0
const STOP := 1.9
const LEG := 2.5       # legs start down
const LAND := 4.2      # they stand
const OFF := 4.75      # hoses let go
const SINK := 5.5      # the truck lowers itself
const GO := 6.5
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: unhitched and left behind", "len": LEN, "loop": false, "cw": 330, "ch": 164, "px": 0.5, "py": 0.62, "K": 6, "views": [315, 345]}
static func speed(t: float) -> float:
	return V.path([[0.0, 4.6], [1.5, 0.8], [STOP, 0.0], [GO, 0.0], [GO + 1.4, 1.3], [GO + 4.0, 5.2], [LEN + 1.0, 9.5]], t)
static func curve(t: float) -> float:      # back onto the road
	return -0.045 * V.ss(GO + 1.6, GO + 2.8, t) * (1.0 - V.ss(GO + 3.2, GO + 4.0, t)) + 0.045 * V.ss(GO + 4.0, GO + 4.6, t) * (1.0 - V.ss(GO + 5.0, GO + 5.5, t))
static func tab() -> Array:
	return V.drive("unhitch", LEN, speed, curve, STOP + 0.5)
static func ground(t: float) -> Vector2:
	return V.mid(tab(), minf(t, GO)).lerp(Vector2(0.9, -0.6), V.ss(GO - 0.4, GO + 4.0, t))
static func more(t: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]
	var d := V.ss(SINK, SINK + 0.8, t) * (1.0 - V.ss(GO + 2.0, GO + 3.0, t))
	o[0] -= 0.085 * d
	o[1] += 0.010 * d
	return o
static func springs(t: float) -> Array:
	return V.body("unhitch", tab(), t, more)
static func parts(t: float) -> Array:      # [trailer, tractor] in the picture
	var g := ground(t)
	var b := springs(t)
	var F := V.hulls(tab(), t, g, b)
	var own := V.ss(LAND - 0.25, LAND + 0.1, t)
	if own > 0.0:      # the legs carry the front end now
		var q := minf(t, GO)
		var c := [lerpf(b[0], 0.012, own), lerpf(b[1], 0.0, own), 0.0, b[3] if t < GO else springs(GO)[3], b[4] if t < GO else springs(GO)[4]]
		F[0] = V.hulls(tab(), q, g, c)[0]
	return F
static func squad(_t: float) -> Array:
	return []
static func props(S: Array, _T: Dictionary, t: float) -> void:
	var g := ground(t)
	V.road(S, V.bend(0.0, -7.2, 90.0, 10.0, 0.0), g, 0.0, 3.9, 46.0)
	var F := parts(t)
	var skip := []
	for i in 4:
		skip.append_array(["r%d-1" % i, "r%d1" % i])
	V.wheels(S, tab(), t, g, V.steer(curve(t)), skip)
	var p := V.at(tab(), minf(t, GO))
	V.trailer_wheels(S, Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * V.fr(V.van(tab(), minf(t, GO))), p[6], p[7])
	V.cab(S, F[1])
	hoses(S, F, t)
	V.box(S, F[0], {"legs": V.ss(LEG, LAND, t), "light": "white" if t < OFF else "off"})
static func hoses(S: Array, F: Array, t: float) -> void:
	var on: Vector3 = (F[1] as Transform3D).affine_inverse() * ((F[0] as Transform3D) * Vector3(X.XF + 0.12, 0, 2.15))
	if t < OFF:
		V.hoses(S, F)
		return
	var d := t - OFF
	if t > GO:
		on = V.hulls(tab(), GO, Vector2.ZERO, springs(GO))[1].affine_inverse() * (V.hulls(tab(), GO, Vector2.ZERO, springs(GO))[0] * Vector3(X.XF + 0.12, 0, 2.15))
	var home := Vector3(-0.42, 0, 1.92)
	var w := 1.0 - exp(-3.6 * d) * cos(5.2 * d)      # swings back past the cab and settles
	var q := on.lerp(home, w) - Z * 0.22 * exp(-3.0 * d) * sin(minf(d * 5.0, PI))
	q.x += 0.035 * sin(t * 6.1) * V.ss(GO, GO + 2.0, t)
	q.x = minf(q.x, -0.30)
	var P: Array = []
	Y.hoses(P, M.pose(Vector2.ZERO, 0.0), q)
	V.put(S, P, F[1])
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.dust(S, tab(), ground, t, 0.40)
	V.exhaust(S, tab(), ground, t)
	var F := parts(t)
	var d := t - OFF
	if d > 0.0 and d < 0.7:      # air out of the couplings
		for k in 12:
			var h := V.FX.hs(k, 3.0)
			var h2 := V.FX.hs(k, 8.0)
			var u := maxf(0.0, d - 0.18 * h)
			R.puff(M.part(S, 8), (F[0] as Transform3D) * Vector3(X.XF + 0.16 + 1.5 * u * (0.5 + h), (h2 - 0.5) * (0.5 + 1.2 * u), 2.15 + 0.3 * u * (h - 0.3)), 0.05 + 0.34 * u, Color(0.88, 0.90, 0.92, 0.34 * maxf(0.0, 1.0 - u / 0.5)))
	for s: float in [-1.0, 1.0]:
		var c := (F[0] as Transform3D) * Vector3(3.42, s * 1.39, 0.03)
		R.dust(S, Vector3(c.x, c.y, 0.04), t - LAND, 0.34, Vector3(0, s * 0.2, 0.05), 0.9)
	var g := ground(t)
	for k in 9:      # dry leaves cross the empty yard
		var h := V.FX.hs(k, 21.0)
		var u := t - GO - 1.8 - 0.55 * k
		if u < 0.0 or u > 6.5:
			continue
		var x := -17.0 + 5.4 * u + 1.2 * sin(u * 1.7 + k)
		var c := Vector3(x - g.x, 3.4 + 6.0 * h + 0.5 * sin(u * 2.3 + k * 2.0) - g.y, 0.05 + 0.32 * absf(sin(u * 3.1 + k)))
		var a := u * 5.0 + k
		var q := Vector3(cos(a), sin(a), 0.5 * sin(a * 1.7)) * 0.11
		M.dpoly(M.part(S, 8), T, [c - q, c + q.cross(Z) * 0.45, c + q, c - q.cross(Z) * 0.45], [Color(0.42, 0.30, 0.14, 0.9), Color(0.33, 0.27, 0.13, 0.9)][k % 2], Z)
