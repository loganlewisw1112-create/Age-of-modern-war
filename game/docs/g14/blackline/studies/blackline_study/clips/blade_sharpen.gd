extends RefCounted
## On one knee, rifle across its back: runs the knife along its own left forearm plate, three strokes, then lifts the edge to its eye and turns it in the light. Loop.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const LEN := 5.2
const Z := Vector3(0, 0, 1)
const LAY := 0.45
const STROKE := [[0.10, 0.50], [0.96, 1.36], [1.84, 2.44]]      # steel on steel; the last one is slow

static func info() -> Dictionary:
	return {"title": "Blade sharpen", "len": LEN, "loop": true, "cw": 44, "ch": 28, "py": 0.76}

static func lp(t: float) -> float:
	return fposmod(t, LEN)

static func bas(yaw: float, pitch: float, roll := 0.0) -> Basis:
	var d := R.fwd(yaw, pitch)
	var u := Z + Vector3(-d.y, d.x, 0) * -roll
	u = (u - d * u.dot(d)).normalized()
	return Basis(d, u.cross(d), u)

## 0..1 along the forearm (elbow to wrist), and height of the blade above the plate
static func run(t: float) -> Vector2:
	var u: float = H.trk([[0.0, 0.02], [0.10, 0.10], [0.50, 0.92, "x"], [0.60, 1.0], [0.96, 0.10], [1.36, 0.92, "x"], [1.46, 1.0], [1.84, 0.08], [2.44, 0.94], [2.60, 1.0], [LEN - 0.25, 0.0], [LEN, 0.02]], t)
	var h: float = H.trk([[0.0, 0.022], [0.10, 0.0, "x"], [0.50, 0.0], [0.72, 0.075], [0.96, 0.0, "x"], [1.36, 0.0], [1.60, 0.080], [1.84, 0.0, "x"], [2.44, 0.0], [2.70, 0.10], [LEN - 0.40, 0.10], [LEN, 0.022]], t)
	return Vector2(u, h)

static func press(t: float) -> float:
	var o := 0.0
	for q: Array in STROKE:
		o = maxf(o, R.ss(float(q[0]) - 0.02, float(q[0]) + 0.05, t) * (1.0 - R.ss(float(q[1]) - 0.04, float(q[1]) + 0.03, t)))
	return o

static func body(t: float) -> Dictionary:
	t = lp(t)
	var br := sin(TAU * t / LEN * 3.0)
	var r := run(t)
	var pr := press(t)
	var lift: float = H.trk([[0.0, 0.0], [2.55, 0.0], [3.02, 1.0], [4.42, 1.0], [LEN, 0.0]], t)
	var p := R.full({})
	p.pel = Vector3(0.036 + 0.006 * pr, 0.040, 0.515 - 0.005 * pr + 0.0015 * br)
	p.pB = bas(0.10, -0.20 - 0.03 * pr, 0.03)
	p.cB = bas(0.05 + 0.07 * (r.x - 0.5) * (1.0 - lift) + 0.03 * lift, -0.34 - 0.05 * pr + 0.10 * lift + 0.006 * br, -0.05 + 0.05 * lift)
	p.fl = Vector3(0.330, -0.150, 0)
	p.flyaw = -0.12
	p.frB = bas(0.22, -1.35)
	p.fr = Vector3(-0.392, 0.140, 0.215)
	p.kr = Vector3(1.0, 0.18, -0.75)
	p.cl = "flat"
	p.erase("cr")
	# left forearm: an anvil held across the body; it gives a little under the blade
	var sl: Vector3 = R.frames(p).shoulder_l
	var w: Vector3 = Vector3(0.310, 0.225, -0.135) + Vector3(0.004, 0.0, -0.010) * pr
	w = w.lerp(Vector3(0.270, 0.130, -0.340), lift)
	p.lh = {"p": sl + w, "x": Vector3(0.62, 0.78, 0.02).lerp(Vector3(0.75, 0.55, -0.35), lift), "z": Vector3(-0.35, 0.25, 0.9), "curl": 0.95 - 0.25 * lift}
	p.polel = Vector3(0.05, -1.0, -0.55)
	# rifle across the back
	var c: Dictionary = R.frames(p).chest
	p.rp = B.bp(c, Vector3(-0.176, 0.215, 0.440))
	p.rd = B.bd(c, Vector3(0.05, -0.52, -0.85))
	p.ru = B.bd(c, Vector3(0.0, 0.85, -0.52))
	p.lit = 1.0
	return p

## [elbow, wrist, plate normal that faces up] of the left forearm
static func anvil(p: Dictionary) -> Array:
	var f := R.frames(p)
	var s: Vector3 = f.shoulder_l
	var w: Vector3 = p.lh.p
	var e: Vector3 = B.ik(s, w, B.UA, B.FA, p.polel)[0]
	var n := (e - s).cross(w - e).normalized()
	return [e, w, n if n.z > 0.0 else -n]

static func edge(p: Dictionary, t: float) -> Array:      # contact point on the plate, normal, along
	var a := anvil(p)
	var r := run(t)
	var al := ((a[1] as Vector3) - (a[0] as Vector3)).normalized()
	var s := lerpf(0.060, 0.235, r.x)      # metres from the elbow
	var rad := lerpf(0.060, 0.047, clampf((s - 0.09) / 0.16, 0.0, 1.0))
	var n: Vector3 = a[2]
	var back := al.cross(n)
	if back.x > 0.0:
		back = -back
	var m := n * cos(LAY) + back * sin(LAY)      # it bites on the edge of the plate nearest its chest, so the hilt stays above the fist
	return [(a[0] as Vector3) + al * s + m * (rad + r.y), m, al, back * cos(LAY) - n * sin(LAY)]

static func blade(p: Dictionary, t: float) -> Dictionary:
	var e := edge(p, t)
	var r := run(t)
	var n: Vector3 = e[1]
	var al: Vector3 = e[2]
	# across the forearm, hilt high and forward, the edge laid over in the direction of the stroke
	var x: Vector3 = e[3]
	x = (x * 0.92 - al * 0.38).normalized()
	var z := (n * 0.90 - al * 0.42).normalized()
	z = (z - x * z.dot(x)).normalized()
	var on := lerpf(0.175, 0.045, r.x)      # tip to heel along the edge
	return R.item((e[0] as Vector3) - x * on + z * 0.019, x, z)

static func show(p: Dictionary, t: float) -> Dictionary:      # held up in front of the eye, turning
	var f := R.frames(p)
	var c: Vector3 = B.bp(f.chest, Vector3(0.018, 0, 0.482))
	var tw: float = H.trk([[2.9, -0.30], [3.20, -0.25], [3.72, 0.95], [3.95, 0.90], [4.35, -0.2]], t)
	var x := Vector3(0.10, -0.86, 0.50).normalized()
	var z := Vector3(0.35, 0.45, 0.80)
	z = (z - x * z.dot(x)).normalized()
	z = Basis(x, tw) * z
	return R.item(c + Vector3(0.350, 0.120, -0.030) + Vector3(0, -0.02, 0.01) * tw, x, z)

static func pose(t: float) -> Dictionary:
	t = lp(t)
	var p := body(t)
	var w: float = H.trk([[2.48, 0.0], [2.98, 1.0], [4.36, 1.0], [LEN - 0.06, 0.0]], t)
	var k := R.mix_item(blade(p, t), show(p, t), w)
	k.p = (k.p as Vector3) + Vector3(0.07, 0.03, 0.02) * sin(PI * w)
	k["hot"] = H.trk([[0.0, 0.25], [0.5, 0.45], [1.36, 0.70], [2.44, 1.0], [3.4, 0.95], [LEN, 0.25]], t)
	p.knife = k
	p.rh = "knife"
	for n in 4:      # the blade goes only as far as the arm
		var v: Vector3 = (R.frames(p).shoulder_r as Vector3) - (R.grip(p, "knife", "r").p as Vector3)
		if v.length() > 0.596:
			k.p = (k.p as Vector3) + v.normalized() * (v.length() - 0.596)
	p.poler = Vector3(-0.30, 1.0, lerpf(0.6, -0.45, w))
	# head: down along the edge, following it; then level with the blade, a small tilt while it turns
	var f := R.frames(p)
	var neck: Vector3 = B.bp(f.chest, Vector3(0.018, 0, 0.482))
	var tl := lp(t - 0.05)
	var q := body(tl)
	var a := ((edge(q, tl)[0] as Vector3) - neck).normalized()
	var b := (k.p as Vector3) + (k.x as Vector3) * 0.10 - neck
	b = b.normalized()
	var hw: float = H.trk([[2.55, 0.0], [2.86, 1.0], [4.50, 1.0], [LEN - 0.04, 0.0]], t)
	var d := a.slerp(b, hw)
	var roll: float = H.trk([[0.0, 0.10], [2.6, 0.12], [3.30, 0.05], [3.80, 0.34], [4.25, 0.30], [LEN, 0.10]], t)
	p.hB = bas(atan2(d.y, d.x) * 0.9, asin(d.z) * lerpf(0.80, 1.0, hw), roll)
	p.hoff = Vector3(0.040, 0, -0.020)
	return p

static func effects(S: Array, T: Dictionary, t: float) -> void:
	t = lp(t)
	for q: Array in STROKE:      # a rooster tail thrown off the end of the forearm, thin where the blade is slow
		var n := int((float(q[1]) - float(q[0])) / 0.035)
		for i in n:
			var t0: float = float(q[0]) + (i + 0.5) * 0.035
			var d := lp(t - t0)
			if d < 0.36:
				var p := body(t0)
				var e := edge(p, t0)
				R.sparks(S, T, e[0], d, 5, 2.3, (e[2] as Vector3) * 1.2 + (e[1] as Vector3) * 0.45, 0.36, i * 3 + int(float(q[0]) * 10.0))
	var pr := press(t)
	if pr > 0.1:
		var e := edge(body(t), t)
		var pt := R.M.part(S, 8)
		R.puff(pt, e[0], 0.050, Color(1.0, 0.45, 0.16, 0.30 * pr))
		R.puff(pt, e[0], 0.018, Color(1.0, 0.86, 0.60, 0.90 * pr))
