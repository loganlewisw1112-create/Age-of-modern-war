extends RefCounted
## Inside view, a full repair run: a flat black slab is pushed out of the wall, its fans swing open, it flies down the bay past the docked Blacklines, welds a shoulder, flies back and folds itself into the wall again.
const N := preload("../../atlas_blackline_trailer/boxmend.gd")
const X := N.X
const V := N.V
const R := N.R
const M = R.M
const LEN := 19.4
const I := 17                      # the robot that gets repaired
const W0 := 8.0
const W1 := 11.6
static func info() -> Dictionary:
	return {"title": "Atlas box trailer: mechanic, full repair run", "len": LEN, "loop": false, "cw": 124, "ch": 62, "px": 0.5, "py": 0.93, "K": 14, "views": [135, 110]}
static func ground(t: float) -> Vector2:
	return Vector2(N.P.V.path([[0.0, 2.6], [3.2, 2.4], [6.4, -0.6], [12.4, -0.6], [15.6, 2.4], [19.4, 2.6]], t), 0.0)
static func tab() -> Array:
	return V.drive("still", 1.0, func(_q): return 0.0, func(_q): return 0.0)
static func squad(_t: float) -> Array:
	return []
static var m := {}
static func setup() -> void:
	if not m.is_empty():
		return
	m = N.out(1.0, 0.6)
	var b: Vector3 = N.bench(I)[0]
	var by: float = float(N.bench(I)[1]) - TAU
	var o := N.pocket(1.0) - Vector3(0, N.REACH, 0)
	m.p += [[3.7, N.hover(X.MX, 0.42, N.HZ)], [4.5, N.hover(X.MX - 0.6, 0.26, N.CZ)], [6.3, N.hover(b.x + 0.5, 0.22, N.CZ + 0.1)], [6.9, N.hover(b.x, 0.26, 1.50)], [7.7, b], [W1 + 0.2, b], [12.6, N.hover(b.x + 0.1, 0.24, 1.40)], [13.4, N.hover(b.x + 0.9, 0.22, N.CZ)], [15.0, N.hover(X.MX - 0.4, 0.26, N.CZ)], [15.8, N.hover(X.MX, 0.42, N.HZ)], [16.7, o], [17.7, o], [18.9, N.pocket(1.0)]]
	m.yaw += [[3.6, -PI / 2], [4.6, -PI * 0.92], [5.9, -PI * 1.05], [7.4, by], [W1 + 0.4, by], [13.0, -PI * 2.0], [14.6, -PI * 2.05], [15.9, -PI * 2.5], [19.0, -PI * 2.5]]
	m.tuck += [[4.4, 0.0], [6.6, 0.0], [7.4, 0.5], [12.0, 0.5], [12.8, 0.0], [15.2, 0.0], [15.9, 1.0]]
	m.open += [[16.85, 1.0], [17.6, 0.0]]
	m.free += [[16.4, 1.0], [16.8, 0.0]]
	m.arm += [[15.0, 0.0], [16.2, N.REACH], [17.7, N.REACH], [18.9, 0.0]]
	var h := hit()
	m.tl += [[W0 - 0.1, func(_t: float) -> Vector3: return b + Vector3(0.46, 0.02, -0.02), 0.8], [W1 + 0.6, "fly", 0.6], [16.8, "up", 0.8]]
	m.tr += [[W0, func(t: float) -> Vector3: return h + bead(t), 0.8], [W1 + 0.6, "fly", 0.6], [16.8, "up", 0.8]]
static func bead(t: float) -> Vector3:      # the torch runs along a seam and comes back
	var u := clampf((t - W0) / (W1 - W0), 0.0, 1.0)
	return Vector3(-0.05 + 0.10 * absf(fposmod(u * 3.0, 2.0) - 1.0), 0.0, 0.012 * sin(u * 20.0))
static func hit() -> Vector3:
	return N.seam(I)
static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	var F: Array = V.rig(S, tab(), 0.0, g, [0.0, 0.0, 0.0, 0.0, 0.0], {"cut": {"near": -1.0}, "nodock": true})
	V.stuff(S, F[0], -1.0, 2, [])
	for i in range(12, 24):
		N.W.dock(S, i, F[0])
	var n := S.size()
	N.draw(S, T, N.state(m, t))
	N.weld(S, T, hit() + bead(t), t, W0 + 0.15, W1, Vector3(-0.2, -0.7, 0.2), 3)
	R._move(S, n, S.size(), F[0])
static func dbg() -> void:
	setup()
	var q := OS.get_environment("PART").split(",")
	N.gap(m, range(12, 24), 0.6, 18.9, int(q[0]), int(q[1]))
