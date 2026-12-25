extends RefCounted
## Comes ashore: neck deep, only head, shoulders and the shouldered rifle above the surface, stalking slowly, muzzle sweeping small sectors. The bed rises, the body comes out step by step, water streams off, and it is walking.
## Eye behind the sight from the first frame to the last. Ends exactly on phase 0 of `advance_fire` (aimed combat walk, 2.1 m/s, left heel strike). depth(t) = water above the unit's own ground: the game cuts or tints the sprite there.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const A = preload("advance_fire.gd")
const LEN := 6.0
const SL := 0.2142           # the bed rises this much per metre
const XS := 6.35             # shore line, metres from the start
const SPEED := [[0.0, 0.72], [2.0, 0.80], [3.2, 1.10], [4.2, 1.60], [5.0, 2.05], [5.3, 2.10]]
const HALF := [0.32, 0.32, 0.32, 0.35, 0.39, 0.44, 0.49, 0.54, 0.59, 0.64, 0.68, 0.70, 0.70, 0.70, 0.70]      # time between footfalls, counted back from the end
const AIM := [[0.35, 0.0], [0.95, -0.24], [1.45, -0.24], [2.20, 0.22], [2.75, 0.22], [3.15, 0.05], [3.60, 0.05], [4.00, -0.20], [4.45, -0.20], [4.95, 0.0]]
const DRIP := [["rifle", Vector3(0.45, 0.0, -0.245)], ["rifle", Vector3(0.53, 0.0, -0.245)], ["rifle", Vector3(0.25, 0.0, -0.195)], ["rifle", Vector3(0.88, 0.0, -0.028)],
	["chest", Vector3(0.09, 0.10, 0.14)], ["chest", Vector3(0.09, -0.10, 0.14)], ["chest", Vector3(-0.12, 0.08, 0.10)], ["chest", Vector3(-0.12, -0.08, 0.10)],
	["pelvis", Vector3(0.08, 0.12, 0.05)], ["pelvis", Vector3(0.08, -0.12, 0.05)], ["pelvis", Vector3(-0.10, 0.10, 0.02)], ["pelvis", Vector3(-0.10, -0.10, 0.02)],
	["thigh_l", Vector3(0.06, 0.0, 0.05)], ["thigh_r", Vector3(0.06, 0.0, 0.05)], ["thigh_l", Vector3(-0.05, -0.05, 0.20)], ["thigh_r", Vector3(-0.05, 0.05, 0.20)]]

static func info() -> Dictionary:
	return {"title": "Wading ashore", "len": LEN, "loop": false, "cw": 62, "ch": 42, "py": 0.86}

static func gone(t: float) -> float:
	var x := 0.0
	if t < 0.0:
		return float(SPEED[0][1]) * t
	for i in SPEED.size():
		var a: Array = SPEED[i]
		if i == SPEED.size() - 1:
			return x + float(a[1]) * (t - float(a[0]))
		var b: Array = SPEED[i + 1]
		var h: float = float(b[0]) - float(a[0])
		var u: float = minf(t, b[0]) - float(a[0])
		x += float(a[1]) * u + (float(b[1]) - float(a[1])) * u * u / h * 0.5
		if t <= float(b[0]):
			return x
	return x

static func ground(t: float) -> Vector2:
	return Vector2(gone(t), 0)

static func depth(t: float) -> float:
	return SL * (XS - gone(t))

## Footfall n (0 = the left heel strike at the end, odd = right).
static func fall(n: int) -> float:
	if n >= 0:
		return LEN + 0.32 * n
	var t := LEN
	for i in -n:
		t -= float(HALF[mini(i, HALF.size() - 1)])
	return t

static func phase(t: float) -> float:
	var ks := []
	for n in range(-14, 5):
		ks.append([fall(n), n * 0.5])
	return K.c1(ks, t)

## Same foot path as `advance_fire`, on a free time table: f(n) = contact times, G = way covered, deep 0..1 = drag.
static func foot(d: Dictionary, k: String, t: float, f: Callable, G: Callable, deep: float) -> void:
	var y := -0.080 if k == "l" else 0.100
	var n := -14 if k == "l" else -15
	while float(f.call(n + 2)) <= t:
		n += 2
	var plant := func(m: int) -> Array:      # [down, up, where, heel angle, push angle]
		var a: float = f.call(m)
		var u: float = a + (float(f.call(m + 2)) - a) * 0.60
		var sp := clampf((float(G.call(u)) - float(G.call(a))) / 0.8064, 0.0, 1.0)
		return [a, u, float(G.call((a + u) * 0.5)) + 0.03, lerpf(0.02, 0.22, sp), -0.50]
	var on := func(q: Array, u: float) -> Array:      # sole in the world at share u of the stance
		if u < 0.16:
			var a: float = float(q[3]) * (1.0 - R.ss(0.0, 0.16, u))
			return [Vector3(float(q[2]) - 0.11 + cos(a) * 0.11, y, sin(a) * 0.11), a]
		var b: float = float(q[4]) * R.ss(0.62, 1.0, u)
		return [Vector3(float(q[2]) + 0.135 - cos(b) * 0.135, y, -sin(b) * 0.135), b]
	var q0: Array = plant.call(n)
	var r: Array
	if t <= float(q0[1]):
		var u := (t - float(q0[0])) / (float(q0[1]) - float(q0[0]))
		r = on.call(q0, u)
		d["c" + k] = "heel" if u < 0.16 else ("flat" if u < 0.62 else "ball")
	else:
		var q1: Array = plant.call(n + 2)
		var s := (t - float(q0[1])) / (float(q1[0]) - float(q0[1]))
		var a0: Array = on.call(q0, 1.0)
		var a1: Array = on.call(q1, 0.0)
		var p: Vector3 = (a0[0] as Vector3).lerp(a1[0], s * s * (3.0 - 2.0 * s))
		p.z = lerpf((a0[0] as Vector3).z, (a1[0] as Vector3).z, R.ss(0.0, 1.0, s)) + (0.055 + 0.035 * deep) * pow(sin(PI * pow(s, 0.85)), 1.5)
		p.y += signf(y) * 0.03 * deep * sin(PI * s)
		r = [p, lerpf(a0[1], a1[1], R.ss(0.05, 0.85, s))]
		d["c" + k] = ""
	d["f" + k] = (r[0] as Vector3) - Vector3(float(G.call(t)), 0, 0)
	d["f" + k + "pitch"] = r[1]

## Body over the gait: p = phase (0 = left heel strike), deep = 0 on land .. 1 neck deep, ay = where the gun points, ay2 = the same a moment ago (hips follow).
static func body(p: float, deep: float, ay: float, ay2: float) -> Dictionary:
	var side := sin(TAU * (p - 0.06))
	var bob := cos(TAU * 2.0 * (p - 0.06))
	var push := cos(TAU * 2.0 * (p - 0.34))          # each push drives the chest into the water, then the drag eats it
	var z := Vector3(0, 0, 1)
	return {"pel": Vector3(-0.055 + 0.018 * deep * push, -(0.022 + 0.026 * deep) * side, 0.915 - 0.050 * deep - (0.007 + 0.008 * deep) * bob), "pyaw": 0.14 + 0.38 * ay2 - (0.10 + 0.07 * deep) * cos(TAU * p), "ppitch": -0.20 - 0.03 * deep * push, "proll": (0.030 + 0.045 * deep) * side,
		"cyaw": 0.34 + ay + 0.03 * deep * cos(TAU * p), "cpitch": -0.50 - 0.035 * deep * push, "croll": -(0.010 + 0.025 * deep) * side,
		"hyaw": ay + 0.02, "hpitch": -0.20, "hroll": 0.16, "hoff": Vector3(0.045, 0.060, -0.062).rotated(z, ay), "flyaw": -0.02 + 0.12 * ay, "fryaw": 0.12 + 0.12 * ay,
		"lgrip": 0.63, "polel": Vector3(0.15, -0.30, -1.0).rotated(z, ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(z, ay)}

static func pose(t: float) -> Dictionary:
	if t >= LEN:
		return A.pose(0.0)
	var deep := clampf(depth(t) / 1.30, 0.0, 1.0)
	var ay: float = K.c1(AIM, t)
	var d := body(phase(t), deep, ay, K.c1(AIM, t - 0.08))
	for k in ["l", "r"]:
		foot(d, k, t, fall, gone, deep)
		d["f" + k + "yaw"] = -0.02 if k == "l" else 0.12      # planted feet do not turn with the gun
	return R.sight(d, Vector3(cos(ay), sin(ay), 0))

## Bow wave and wake where a body (width w) cuts the surface at c; v = strength, sl = tilt of the surface against the unit's ground.
static func bow(pt: Dictionary, c: Vector3, w: float, long: float, v: float, sl: float) -> void:
	for s: float in [-1.0, 1.0]:
		var last := c
		for i in range(1, 13):
			var u := i / 12.0
			var x := -long * pow(u, 1.5)
			var q := c + Vector3(x, s * (w * R.ss(0.0, 0.25, u) + 0.30 * long * u), -sl * x)
			K.wline(pt, last, q, 0.050 * (1.0 - 0.6 * u), Color(0.80, 0.90, 0.90, v * (0.70 if i < 5 else 0.50) * (1.0 - 0.85 * u)))
			last = q

## Where a leg passes through the surface (z = water height above the unit's ground), or an empty array.
static func cut(f: Dictionary, k: String, z: float) -> Array:
	for q: Array in [[f["hip_" + k], f["knee_" + k]], [f["knee_" + k], f["ankle_" + k]]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		if (a.z - z) * (b.z - z) <= 0.0 and a.z != b.z:
			return [a.lerp(b, (a.z - z) / (a.z - b.z))]
	return []

static func props(S: Array, _T: Dictionary, t: float) -> void:
	var g := ground(t)
	var z := depth(t)
	var pt := R.M.part(S, 0)
	var xe := XS - g.x      # shore line
	if xe < 8.0:            # wet ground above it, darker near the water
		for i in 6:
			var a := Vector3(xe - 0.3, 9, 0.002)      # the spike puts it under the water in the paint order
			var w := PackedVector3Array([a, a + Vector3(0, 0, -30000), a, Vector3(xe - 0.3, -9, 0.002)])
			for j in 61:
				var y := -9.0 + 0.3 * j
				w.append(Vector3(xe + 0.35 + 0.17 * i + K.shore(y) * (1.0 + 0.4 * i), y, 0.002))
			pt.dec.append({"k": "poly", "w": w, "col": Color(0.10, 0.12, 0.09, 0.055), "n": Vector3.ZERO})
	K.water(S, z, g, t, 0.0, 4.0, 9.0, 0.55, 0.0, SL)
	if xe < 8.0:            # a thin lip of foam that breathes on the shore
		var last := Vector3.ZERO
		for i in 121:
			var y := -6.0 + i * 0.1
			var p := Vector3(xe - 0.13 + K.shore(y) + 0.035 * sin(t * 1.7 + y * 0.8), y, 0.030)
			if i > 0:
				K.wline(pt, last, p + (p - last) * 0.5, 0.045, Color(0.80, 0.88, 0.86, 0.40 + 0.25 * K.hsh(i)))
			last = p
	for n in range(-13, 3):      # every step sends one ring out; it stays behind in the world
		var tb := fall(n) - 0.10
		if t < tb or t > tb + 1.6 or depth(tb) < 0.10:
			continue
		var c := Vector3(gone(tb) - g.x, 0.0, 0.0)
		if depth(tb) < 0.80:
			c.y = -0.09 if n % 2 == 0 else 0.10
			c.x += 0.15
		if c.x < xe - 0.25:
			K.ring(S, Vector3(c.x, c.y, z - SL * c.x), t - tb, 0.18 if depth(tb) > 0.8 else 0.10, 0.42, 1.5, 0.55, 0.9, SL)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var z := depth(t)
	var pt := R.M.part(S, 8)
	var f := R.frames(pose(t))
	var v := clampf(0.45 + 0.4 * (gone(t + 0.05) - gone(t - 0.05)) / 0.1 / 2.1, 0.0, 0.9)
	var trunk := R.ss(0.72, 0.92, z)
	if trunk > 0.0:
		var c: Vector3 = (B.bp(f.chest, Vector3(0.10, 0, 0.12)) as Vector3).lerp(B.bp(f.pelvis, Vector3(0.10, 0, 0.0)), 1.0 - R.ss(0.90, 1.25, z))
		bow(pt, Vector3(c.x + 0.04, c.y, z - SL * (c.x + 0.04) + 0.008), 0.24, 1.7, v * trunk, SL)
	if z > 0.10 and trunk < 1.0:
		for k in ["l", "r"]:
			var q := cut(f, k, z)
			if q.size() > 0 and z - SL * (q[0] as Vector3).x > 0.05:
				var c: Vector3 = q[0]
				var back: bool = float((R.frames(pose(t + 0.02))["ankle_" + k] as Vector3).x) < float((f["ankle_" + k] as Vector3).x)
				bow(pt, Vector3(c.x + 0.09, c.y, z - SL * (c.x + 0.09) + 0.008), 0.09, 0.45 if back else 0.80, (0.45 if back else 0.95) * (1.0 - trunk), SL)
	K.stream(S, T, DRIP, pose, t, 0.0, depth, 1.6)
	for n in range(-6, 1):       # low splash as a foot goes in near the shore
		var tb := fall(n)
		var h := depth(tb)
		if t > tb and t < tb + 0.30 and h > 0.02 and h < 0.55:
			for j in 7:
				var a := j * 0.9
				K.drop(S, T, Vector3(0.40 - (gone(t) - gone(tb)), -0.08 if n % 2 == 0 else 0.10, maxf(h - 0.08, 0.02)), t - tb, maxf(z - 0.10, 0.0), Vector3(0.5 + 0.35 * cos(a), 0.45 * sin(a), 0.8 + 0.5 * K.hsh(j)))
