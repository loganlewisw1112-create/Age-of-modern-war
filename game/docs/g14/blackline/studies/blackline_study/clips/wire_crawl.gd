extends RefCounted
## On its back under barbed wire, head first: heels bite, hips lift a hand's breadth, the shoulders walk back one after the other. The rifle rides on the chest under both hands, muzzle at the feet.
## Loop of one stride (left push, right push). Travels along +x, the way the head points. Phase 0 = left heel takes the ground.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../terrain_kit.gd")
const LEN := 1.70
const STEP := 0.62            # metres per loop
const DUTY := 0.62
const WIRE := 0.60
const GAP := 0.62             # distance between wire rows = travel per loop

static func info() -> Dictionary:
	return {"title": "Under the wire", "len": LEN, "loop": true, "cw": 58, "ch": 36, "py": 0.66}

## Two surges, one per push, with a near stop between them.
static func ground(t: float) -> Vector2:
	return Vector2(STEP * (t / LEN) - 0.036 * sin(2.0 * TAU * (t / LEN - 0.02)) - 0.036 * sin(2.0 * TAU * 0.02), 0)

static func heel(t: float, off: float, s: float) -> Array:      # [heel point, foot pitch from flat, planted]
	var p := fposmod(t / LEN - off, 1.0)
	var t0 := t - p * LEN
	const X0 := -0.64          # where the heel bites: close under the hips
	if p < DUTY:
		var u := p / DUTY
		return [Vector3(X0 - (ground(t).x - ground(t0).x), s * 0.17, 0.0), 0.12 + 0.22 * R.ss(0.3, 1.0, u), true]
	var w := (p - DUTY) / (1.0 - DUTY)
	var tu := t0 + DUTY * LEN
	var x1 := X0 - (ground(tu).x - ground(t0).x)
	return [Vector3(lerpf(x1, X0, R.ss(0.0, 1.0, w)), s * (0.17 + 0.05 * sin(PI * w)), 0.075 * pow(sin(PI * w), 1.3)), lerpf(0.34, 0.12, w) + 0.15 * sin(PI * w), false]

static func pose(t: float) -> Dictionary:
	var p := t / LEN
	var a := sin(TAU * (p - 0.02))               # + left leg drives
	var a2 := sin(TAU * (p - 0.10))
	var lift := 0.5 - 0.5 * cos(2.0 * TAU * (p - 0.02))
	var z := Vector3(0, 0, 1)
	# lying on the back: pelvis up axis points along +x (head), its front points to the sky
	var lie := func(yaw: float, pitch: float, roll: float) -> Basis:      # yaw in the ground plane, pitch = head end up, roll about the spine
		return Basis(z, yaw) * Basis(Vector3(0, 1, 0), -pitch) * Basis(Vector3(1, 0, 0), roll) * Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	var up := Vector3(0, 0, 1)
	var mk := func(yaw: float, pitch: float, roll: float) -> Basis:       # columns: front, right, up(spine)
		var q := Basis(z, yaw) * Basis(Vector3(0, 1, 0), -pitch) * Basis(Vector3(1, 0, 0), roll)
		return Basis(q * up, q * Vector3(0, -1, 0), q * Vector3(1, 0, 0))
	var d := {"pel": Vector3(-0.30 + 0.010 * sin(2.0 * TAU * (p - 0.10)), 0.022 * a, 0.150 + 0.040 * lift),
		"pB": mk.call(0.11 * a, -0.03 - 0.06 * lift, 0.13 * a), "cB": mk.call(-0.14 * a2, 0.06 - 0.02 * lift, -0.17 * a2), "hB": mk.call(0.05 * a, 0.42, 0.05 * a2), "hoff": Vector3.ZERO}
	for q: Array in [["l", 0.0, 1.0], ["r", 0.5, -1.0]]:      # on its back the left side lies at +y
		var h := heel(t, q[1], q[2])
		var x := Vector3(-cos(float(h[1])), float(q[2]) * 0.20, sin(float(h[1]))).normalized()      # toes away from the head and up
		var b := K.bas(x, Vector3(sin(float(h[1])), 0, cos(float(h[1]))))
		d["f" + q[0]] = (h[0] as Vector3) + b.x * 0.11
		d["f" + q[0] + "B"] = b
		d["k" + q[0]] = Vector3(0.10, float(q[2]) * 1.05, 0.80)
		if h[2]:
			K.pin(d, "heel " + q[0], h[0])
	# rifle flat on the breast plate, clear of the mud: held off the wire, muzzle toward the feet
	var c: Dictionary = R.frames(d).chest
	var Q := K.basf(c)
	d["rd"] = Q * Vector3(0.09, -0.07, -0.99)
	d["ru"] = Q * Vector3(0.10, 0.99, -0.07)
	d["rp"] = B.bp(c, Vector3(0.185, 0.070, 0.400 + 0.008 * a2))
	d["lgrip"] = 0.58
	d["poler"] = Q * Vector3(-0.35, 1.0, -0.30)
	d["polel"] = Q * Vector3(-0.35, -1.0, -0.30)
	return R.full(d)

static func boxes(_t: float) -> Array:      # nothing may rise into the wire
	return [[Vector3(0, 0, WIRE + 1.0), Vector3(3, 3, 1.0)]]

static func props(S: Array, T: Dictionary, t: float) -> void:
	var g := ground(t).x
	for i in range(-3, 4):
		var x := i * GAP + 0.18 - fposmod(g, GAP)
		if absf(x) > 1.9:
			continue
		for s: float in [-1.0, 1.0]:
			K.rod(S, T, Vector3(x, s * 0.98, 0), Vector3(x, s * 0.98, WIRE + 0.10), 0.022, R.CONCRETE, 6)
		var pt := R.M.part(S, 0)
		var last := Vector3(x, -0.98, WIRE + 0.05)
		for j in range(1, 17):
			var u := j / 16.0
			var q := Vector3(x + 0.012 * sin(j * 2.1), lerpf(-0.98, 0.98, u), WIRE + 0.05 - 0.045 * sin(PI * u) + 0.006 * sin(j * 3.3))
			R.M.cyl(pt, T, (last + q) * 0.5, q - last, 0.0060, last.distance_to(q) * 0.5, 4, R.STEEL, {"edge": false, "caps": false})
			if j < 16:
				for k in 3:
					var a := k * 1.05 + j
					var v := Vector3(cos(a), 0.35, sin(a)) * 0.034
					R.M.dline(pt, T, q - v, q + v, Color8(176, 184, 190))
			last = q

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	for q: Array in [[0.0, 0.17], [0.5, -0.17]]:      # dirt under the biting heel, drag dust behind the shoulders
		var d := fposmod(t - (float(q[0]) + 0.10) * LEN, LEN)
		K.dust(S, Vector3(-0.56 - (ground(t).x - ground(t - d).x), q[1], 0), d, 0.10, Vector3(-0.08, 0, 0), 0.6)
