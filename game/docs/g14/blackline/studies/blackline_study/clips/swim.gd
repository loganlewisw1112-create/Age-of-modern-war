extends RefCounted
## Low combat side-stroke, on the right side, face up to the enemy side, one arm always leading. Rifle locked on the back, under water. Only the crown, the eye and a shoulder show. Loop.
## Body space: water surface at z = WATER (deep water, no bed needed: the unit's ground point is WATER below the surface). Moves along +x by ground(t).
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 2.20
const V := 0.85
const WATER := 0.87
const PULL := 0.10            # leading arm starts to pull
const KICK := 0.36            # scissor kick fires
# leading (right) hand and trailing (left) hand, soles: body space, before the glide surge is taken out
const RH := [[0.00, 0.70, -0.02, 0.72], [0.12, 0.68, -0.02, 0.67], [0.30, 0.52, -0.06, 0.45], [0.46, 0.30, -0.16, 0.48], [0.60, 0.36, -0.16, 0.66], [0.78, 0.57, -0.06, 0.74], [0.90, 0.69, -0.02, 0.74], [1.00, 0.70, -0.02, 0.72]]
const LH := [[0.00, -0.38, -0.13, 0.84], [0.10, -0.38, -0.13, 0.84], [0.28, 0.02, -0.34, 0.76], [0.42, 0.36, -0.28, 0.76], [0.52, 0.32, -0.26, 0.64], [0.68, -0.06, -0.28, 0.62], [0.84, -0.34, -0.16, 0.80], [1.00, -0.38, -0.13, 0.84]]
const RF := [[0.00, -1.33, 0.00, 0.62], [0.10, -1.33, 0.00, 0.62], [0.26, -1.10, 0.10, 0.54], [0.36, -1.16, 0.14, 0.50], [0.50, -1.33, 0.02, 0.60], [0.62, -1.34, 0.00, 0.62], [1.00, -1.33, 0.00, 0.62]]
const LF := [[0.00, -1.33, -0.02, 0.79], [0.10, -1.33, -0.02, 0.79], [0.26, -0.98, -0.16, 0.76], [0.36, -0.86, -0.30, 0.72], [0.50, -1.29, -0.06, 0.78], [0.62, -1.34, -0.02, 0.79], [1.00, -1.33, -0.02, 0.79]]

static func info() -> Dictionary:
	return {"title": "Silent swim", "len": LEN, "loop": true, "cw": 66, "ch": 36, "py": 0.72}

## The kick and the pull shoot it forward, then it glides and slows.
static func ground(t: float) -> Vector2:
	return Vector2(V * t + 0.10 * (sin(TAU * (t / LEN - 0.42)) - sin(TAU * -0.42)), 0)

## Closed smooth loop through rows (Catmull-Rom in time), so nothing stops at a key.
static func lp(ks: Array, p: float) -> Vector3:
	p = fposmod(p, 1.0)
	var n := ks.size() - 1           # last row repeats the first
	var i := 0
	while i < n - 1 and p > float(ks[i + 1][0]):
		i += 1
	var g := func(j: int) -> Array:
		var w := floori(float(j) / n)
		var q: Array = ks[j - w * n]
		return [float(q[0]) + w, Vector3(q[1], q[2], q[3])]
	var a: Array = g.call(i - 1)
	var b: Array = g.call(i)
	var c: Array = g.call(i + 1)
	var e: Array = g.call(i + 2)
	var h: float = c[0] - b[0]
	var s: float = (p - b[0]) / h
	var m0: Vector3 = ((c[1] as Vector3) - a[1]) / (c[0] - a[0]) * h
	var m1: Vector3 = ((e[1] as Vector3) - b[1]) / (e[0] - b[0]) * h
	return (2*s*s*s - 3*s*s + 1) * (b[1] as Vector3) + (s*s*s - 2*s*s + s) * m0 + (3*s*s - 2*s*s*s) * (c[1] as Vector3) + (s*s*s - s*s) * m1

static func pose(t: float) -> Dictionary:
	var p := t / LEN
	var kick := sin(TAU * (p - 0.30))               # rises through pull and kick
	var roll := 0.74 + 0.24 * cos(TAU * (p - 0.02)) # lies on its right side, rolls down a little into the glide
	var bob := 0.014 * sin(TAU * (p - 0.30))
	# spine along +x: columns front, right, up. roll 0 = face down, +PI/2 = right side down
	var mk := func(yaw: float, pitch: float, r: float) -> Basis:
		var q := Basis(Vector3(0, 0, 1), yaw) * Basis(Vector3(0, 1, 0), -pitch) * Basis(Vector3(1, 0, 0), -r)
		return Basis(q * Vector3(0, 0, -1), q * Vector3(0, 1, 0), q * Vector3(1, 0, 0))
	var d := {"pel": Vector3(-0.42, -0.01, 0.800 + bob), "pB": mk.call(0.05 * kick, 0.10, roll * 0.92), "cB": mk.call(-0.06 * kick, 0.15 + 0.03 * kick, roll)}
	# the head stays level and dead calm, eye just clear of the water, looking along the course
	d["hB"] = K.trn(-0.10 + 0.05 * sin(TAU * (p - 0.7)), 0.02, -0.12)
	d["hoff"] = Vector3(-0.06, -0.02, 0.03)
	for q: Array in [["r", RF, 1.0], ["l", LF, -1.0]]:
		var f := lp(q[1], p)
		var v := (lp(q[1], p + 0.02) - lp(q[1], p - 0.02))
		var back := clampf(-v.x * 6.0, -0.5, 1.0)       # toes point on the way back, foot flexes on the way in
		var toe := Vector3(-1.0, 0.05 * float(q[2]), -0.30 - 0.5 * maxf(0.0, -back)).normalized()
		K.sole(d, q[0], f, toe, Vector3(-toe.z, 0.35 * float(q[2]), toe.x) * -1.0)
		d["k" + q[0]] = Vector3(0.35, -0.75, -0.25) if q[0] == "l" else Vector3(0.35, -0.55, -0.70)
	var rx := lp(RH, p + 0.02) - lp(RH, p - 0.02)
	d["rh"] = K.off_hand(lp(RH, p), Vector3(1.0, -0.12, -0.10 + 2.0 * minf(0.0, rx.x) * 2.0), Vector3(0.25, 0.10, 1.0), 0.18)
	d["lh"] = K.off_hand(lp(LH, p), Vector3(0.9, 0.05, -0.25 - 1.6 * R.ss(0.38, 0.50, p) * (1.0 - R.ss(0.62, 0.80, p))) if p > 0.12 and p < 0.80 else Vector3(-0.2, 0.0, -0.25), Vector3(0.2, -0.6, 0.8), 0.18)
	d["poler"] = Vector3(-0.2, 0.7, -0.8)
	d["polel"] = Vector3(-0.2, -0.65, -0.60)
	K.on_back(d)
	return R.full(d)

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t)
	K.water(S, WATER, g, t, LEN, V * LEN, 9.0, 1.2, 0.0, 0.0, true)
	for i in 3:          # rings from the kick, the reach and the shoulder, left behind in the world
		var n := floorf(t / LEN) - i
		for q: Array in [[0.38, -1.05, 0.95], [0.46, -1.15, 0.80], [0.88, 0.62, 0.70], [0.55, 0.15, 0.70], [0.05, 0.15, 0.70]]:
			var tb := (n + float(q[0])) * LEN
			K.ring(S, Vector3(float(q[1]) - (g.x - ground(tb).x), 0.0, WATER), t - tb, 0.10, 0.30, 2.0, q[2], 0.8)

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	var pt := R.M.part(S, 8)
	var d := pose(t)
	var h: Vector3 = B.bp(R.frames(d).head, Vector3(0.05, 0, 0.06))
	var v := (ground(t + 0.01).x - ground(t - 0.01).x) / 0.02 / V
	for s: float in [-1.0, 1.0]:      # a thin V behind the head, no splash
		var last := Vector3(h.x + 0.13, h.y, WATER + 0.008)
		for i in range(1, 15):
			var u := i / 14.0
			var q := Vector3(h.x + 0.13 - 2.3 * pow(u, 1.4), h.y + s * (0.13 * R.ss(0.0, 0.2, u) + 0.46 * u), WATER + 0.008)
			K.wline(pt, last, q, 0.085 * (1.0 - 0.6 * u), Color(0.86, 0.95, 0.94, clampf(0.85 * v, 0.4, 0.95) * (1.0 - 0.8 * u)))
			last = q
	var f := R.frames(d)
	for k in ["l", "r"]:      # the scissor kick churns the water white behind the boots
		for i in 5:
			var tb := (0.33 + 0.035 * i) * LEN
			var u := fposmod(t - tb, LEN)
			if u < 0.75:
				var a: Vector3 = R.frames(pose(t - u))["ankle_" + k]
				var c := Vector3(a.x - 0.10 - (ground(t).x - ground(t - u).x), a.y + 0.05 * sin(i * 2.4), WATER + 0.01)
				var w := 1.0 - u / 0.75
				for j in 3:
					var o := Vector3(cos(j * 2.1 + i), sin(j * 2.1 + i), 0) * (0.05 + 0.16 * u)
					K.wline(pt, c + o - Vector3(0.05, 0.02, 0), c + o + Vector3(0.05, 0.02, 0), 0.05, Color(0.88, 0.96, 0.95, 0.65 * w))
	var e: Vector3 = R.eye(d)      # its light on the water
	R.puff(pt, e + Vector3(0.03, 0, 0), 0.055, Color(1.0, 0.18, 0.10, 0.50))
	for i in 5:
		var x := 0.09 + 0.09 * i
		var m := Vector3(e.x + x, e.y + 0.01 * sin(t * 4.0 + i), WATER + 0.012)
		K.wline(pt, m - Vector3(0, 0.055, 0), m + Vector3(0, 0.055, 0), 0.040, Color(1.0, 0.22, 0.14, 0.70 * (1.0 - i * 0.17)))
