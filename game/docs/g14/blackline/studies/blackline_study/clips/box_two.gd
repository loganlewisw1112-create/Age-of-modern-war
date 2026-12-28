extends RefCounted
## Inside view, both mechanics at work: one is welding at the back, the other comes out of the wall; they tuck their fans in to pass each other in the walkway and each takes the next robot.
const N := preload("../../atlas_blackline_trailer/boxmend.gd")
const X := N.X
const V := N.V
const R := N.R
const M = R.M
const LEN := 14.6
const A := 19                      # robot the one from the wall goes to
const B0 := 21                     # the other one works here first
const B1 := 14                     # and then here
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: both mechanics at once", "len": LEN, "loop": false, "cw": 124, "ch": 62, "px": 0.5, "py": 0.93, "K": 14, "views": [135, 110]}
static func ground(t: float) -> Vector2:
	return Vector2(-0.85, 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func squad(_t: float) -> Array:
	return []
static var ma := {}
static var mb := {}
static func torch(i: int, t0: float) -> Callable:
	return func(t: float) -> Vector3: return N.seam(i) + bead(t - t0)
static func bead(d: float) -> Vector3:
	return Vector3(-0.05 + 0.10 * absf(fposmod(maxf(d, 0.0) * 0.8, 2.0) - 1.0), 0.0, 0.012 * sin(d * 5.0))
static func setup() -> void:
	if not ma.is_empty():
		return
	var p: Vector3 = N.bench(A)[0]
	var y: float = float(N.bench(A)[1]) - TAU
	ma = N.out(1.0, 0.3)
	ma.p += [[3.3, N.hover(X.MX, 0.47, N.HZ)], [4.1, N.hover(X.MX - 0.8, 0.47, N.CZ)], [6.6, N.hover(p.x + 0.8, 0.46, N.CZ + 0.05)], [7.4, N.hover(p.x, 0.40, 1.52)], [8.2, p], [LEN + 1.0, p]]
	ma.yaw += [[3.1, -PI / 2], [4.1, -PI * 0.96], [6.2, -PI * 1.03], [7.8, y], [LEN + 1.0, y]]
	ma.tuck += [[6.2, 1.0], [6.9, 0.5], [LEN + 1.0, 0.5]]
	ma.tl += [[8.6, func(_t: float) -> Vector3: return p + Vector3(0.46, 0.02, -0.02), 0.8]]
	ma.tr += [[8.6, torch(A, 8.7), 0.8]]
	var q: Vector3 = N.bench(B0)[0]
	var r: Vector3 = N.bench(B1)[0]
	var w: float = N.bench(B1)[1]
	mb = {"s": -1.0, "seed": 2.2, "open": [[0.0, 1.0], [LEN, 1.0]], "p": [[0.0, q], [3.0, q], [3.9, N.hover(q.x + 0.15, -0.25, 1.35)], [4.7, N.hover(q.x + 0.9, -0.47, N.CZ)], [7.4, N.hover(r.x - 0.7, -0.46, N.CZ)], [8.3, N.hover(r.x - 0.05, 0.10, 1.52)], [9.1, r], [LEN + 1.0, r]],
		"yaw": [[0.0, w], [3.1, w], [4.2, 0.0], [7.6, 0.0], [8.8, w], [LEN + 1.0, w]], "tuck": [[0.0, 0.5], [3.2, 0.5], [4.2, 1.0], [7.4, 1.0], [8.2, 0.5], [LEN + 1.0, 0.5]],
		"tl": [[0.0, func(_t: float) -> Vector3: return q + Vector3(0.46, 0.02, -0.02), 0.1], [3.4, "fly", 0.6], [9.5, func(_t: float) -> Vector3: return r + Vector3(0.46, 0.02, -0.02), 0.8]],
		"tr": [[0.0, torch(B0, 0.0), 0.1], [3.4, "fly", 0.6], [9.5, torch(B1, 9.6), 0.8]]}
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var F: Array = V.rig(S, tab(), 0.0, ground(t), [0.0, 0.0, 0.0, 0.0, 0.0], {"cut": {"near": -1.0}, "nodock": true})
	V.stuff(S, F[0], -1.0, 2, [])
	for i in range(12, 24):
		N.W.dock(S, i, F[0])
	var n := S.size()
	N.draw(S, T, N.state(ma, t))
	N.draw(S, T, N.state(mb, t))
	N.weld(S, T, N.seam(B0) + bead(t), t, -3.0, 2.75, Vector3(-0.2, -0.7, 0.2), 1)
	N.weld(S, T, N.seam(A) + bead(t - 8.7), t, 8.75, LEN + 1.0, Vector3(-0.2, -0.7, 0.2), 3)
	N.weld(S, T, N.seam(B1) + bead(t - 9.6), t, 9.65, LEN + 1.0, Vector3(-0.2, -0.7, 0.2), 8)
	R._move(S, n, S.size(), F[0])
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	N.gap(ma, range(12, 24), 0.3, LEN, int(q[0]), int(q[1]))
	N.gap(mb, range(12, 24), 0.0, LEN, int(q[0]), int(q[1]))
	if q[0] == "0":
		N.between(ma, mb, 3.0, 9.0)
