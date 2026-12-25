extends RefCounted
## Two sentries run in, hop on the tail step, ride holding the rail with the rifle ready, hop off as it stops and kneel to defend it.
const R = preload("../rig.gd")
const D = preload("../lifeline.gd")
const V = preload("../lifemove.gd")
const RUN = preload("run.gd")
const KN = preload("crouch_fire.gd")
const M = R.M
const LEN := 10.0
const GO := 1.95          # vehicle pulls away
const CR := 5.4           # cruise, m/s
const BR := 5.10          # brakes on
const BT := 1.75
const LAG := 0.30         # the left sentry is this much behind
const TK := 7.62          # combat stance reached: from here the approved kneel-and-fire
const SW := 0.62          # running until here
const TRACER := KN.TRACER

static func info() -> Dictionary:
	return {"title": "Lifeline: sentries hop on, ride, hop off and defend", "len": LEN, "loop": false, "cw": 150, "ch": 88, "px": 0.42, "py": 0.52, "K": 9, "views": [180, 262]}
static func ground(t: float) -> Vector2:
	return Vector2(V.ramp(0.0, CR, 1.7, maxf(0.0, t - GO)) + CR * clampf(t - GO - 1.7, 0.0, BR - GO - 1.7) + V.ramp(CR, 0.0, BT, maxf(0.0, t - BR)), 0)
static func load_(t: float) -> Array:
	var g := V.wheels(ground(t), 1.0)
	var m := 0.0
	for q: float in g:
		m += q / 6.0
	return [m * 0.8, V.acc(ground, t) * 0.0070 + (g[0] + g[3] - g[2] - g[5]) * 0.10, (g[0] + g[1] + g[2] - g[3] - g[4] - g[5]) * 0.06, V.acc(ground, t)]
static func car(t: float) -> Dictionary:
	var q := V.spring("sentry", load_, t)
	return {"fill": 0.6, "g": V.wheels(ground(t)), "spin": ground(t).x / 0.70, "heave": q[0], "pitch": q[1], "roll": q[2]}

# Right-hand sentry, in the vehicle's frame, for a clock of its own: hips x y z, heading, then angles, then the rifle butt from the hips and its direction.
#    t      x      y      z     head   pyaw  ppitch proll  cyaw  cpitch croll  hyaw  hpitch  butt x y z            aim x y z
const H := [
	[0.62, -4.96, 0.700, 1.00, 0.00, 0.05, -0.28, 0.00, 0.05, -0.42, 0.00, 0.00, -0.10, 0.12, 0.30, 0.34, 0.35, -0.85, 0.05],
	[0.80, -4.36, 0.690, 1.09, 0.10, 0.00, -0.24, 0.02, 0.10, -0.38, 0.00, 0.05, 0.02, 0.02, 0.34, 0.30, 0.70, -0.45, -0.20],
	[0.93, -4.08, 0.660, 1.20, 0.25, 0.00, -0.28, 0.04, 0.15, -0.40, 0.00, 0.10, 0.02, -0.06, 0.39, 0.24, 0.85, 0.05, -0.42],
	[1.18, -3.90, 0.560, 1.44, 0.75, 0.05, -0.16, 0.00, 0.15, -0.26, 0.04, 0.20, -0.02, -0.08, 0.40, 0.22, 0.80, 0.30, -0.52],
	[1.42, -3.83, 0.490, 1.40, 1.30, 0.10, -0.12, -0.06, 0.28, -0.18, -0.10, 0.20, -0.08, -0.02, 0.41, 0.25, 0.86, 0.28, -0.42],
	[1.66, -3.84, 0.465, 1.27, 1.62, 0.15, -0.14, -0.12, 0.36, -0.20, -0.20, 0.35, -0.08, 0.02, 0.41, 0.24, 0.90, 0.25, -0.40],
	[2.00, -3.85, 0.465, 1.38, 1.67, 0.15, -0.08, -0.14, 0.38, -0.12, -0.24, 0.60, -0.06, 0.02, 0.41, 0.27, 0.90, 0.25, -0.34],
	[3.00, -3.85, 0.465, 1.38, 1.67, 0.15, -0.08, -0.14, 0.38, -0.12, -0.24, 0.85, -0.05, 0.02, 0.41, 0.27, 0.90, 0.25, -0.34],
	[3.90, -3.85, 0.465, 1.37, 1.67, 0.15, -0.08, -0.14, 0.30, -0.12, -0.22, 0.05, -0.05, 0.02, 0.41, 0.28, 0.93, 0.10, -0.28],
	[5.00, -3.85, 0.465, 1.37, 1.67, 0.15, -0.08, -0.14, 0.42, -0.12, -0.24, 0.90, -0.08, 0.02, 0.41, 0.27, 0.88, 0.30, -0.34],
	[6.20, -3.85, 0.470, 1.36, 1.67, 0.18, -0.10, -0.12, 0.45, -0.14, -0.20, 0.95, -0.10, 0.02, 0.41, 0.27, 0.88, 0.30, -0.34],
	[6.50, -3.88, 0.540, 1.22, 1.85, 0.20, -0.24, -0.06, 0.40, -0.30, -0.12, 0.70, -0.14, 0.02, 0.38, 0.28, 0.90, 0.20, -0.34],
	[6.74, -4.15, 0.840, 1.38, 2.25, 0.15, -0.22, 0.00, 0.30, -0.32, 0.00, 0.20, -0.14, 0.05, 0.24, 0.32, 0.90, 0.00, -0.32],
	[6.93, -4.46, 1.130, 1.02, 2.50, 0.15, -0.22, 0.00, 0.30, -0.36, 0.00, 0.06, -0.12, 0.06, 0.15, 0.40, 0.92, -0.05, -0.28],
	[7.06, -4.62, 1.290, 0.88, 2.58, 0.18, -0.30, 0.02, 0.32, -0.48, 0.00, 0.04, -0.10, 0.08, 0.15, 0.44, 0.96, -0.02, -0.18],
	[7.28, -4.82, 1.520, 0.92, 2.60, 0.22, -0.22, 0.00, 0.34, -0.48, 0.00, 0.03, -0.16, 0.10, 0.16, 0.47, 0.99, 0.00, -0.06],
	[7.62, -4.953, 1.671, 0.945, 2.592, 0.24, -0.16, 0.00, 0.36, -0.46, 0.00, 0.02, -0.20, 0.12, 0.16, 0.48, 1.00, 0.00, 0.00]]
const HB := 2.592
# feet: [from, to, x, y, heading, frame]  frame 0 = ground before it leaves, 1 = the step, 2 = ground where it stops
const FL := [[0.88, 6.60, -3.645, 0.700, 1.62, 1], [7.22, 99.0, -5.168, 1.943, 2.552, 2]]
const FR := [[0.0, 0.64, -5.10, 0.77, 0.0, 0], [1.30, 6.66, -3.723, 0.2765, 1.77, 1], [6.95, 7.30, -4.60, 1.20, 2.9, 2], [7.56, 99.0, -4.814, 1.412, 3.142, 2]]

static func row(t: float) -> Array:
	var o: Array = []
	for c in range(1, 19):
		o.append(V.path(H.map(func(k): return [k[0], k[c]]), t))
	return o
## Where a planted foot is, in the vehicle's frame. X = how the body moves on its springs.
static func spot(p: Array, t: float, X: Transform3D, late: float) -> Vector3:
	match int(p[5]):
		1: return X * Vector3(p[2], p[3], D.STEP)
		2: return Vector3(float(p[2]) + ground(99.0).x - ground(t + late).x, p[3], 0)
	return Vector3(float(p[2]) - ground(t + late).x, p[3], 0)
static func foot(ps: Array, t: float, X: Transform3D, late: float) -> Array:      # [place, heading, pitch, planted]
	for i in ps.size():
		if t >= float(ps[i][0]) and t <= float(ps[i][1]):
			return [spot(ps[i], t, X, late), float(ps[i][4]), 0.0, true]
		if t < float(ps[i][0]):
			if i == 0:
				return [spot(ps[0], t, X, late), float(ps[0][4]), 0.0, false]
			var a: Array = ps[i - 1]
			var b: Array = ps[i]
			var s := (t - float(a[1])) / (float(b[0]) - float(a[1]))
			var e := s * s * (3.0 - 2.0 * s)
			var p := spot(a, t, X, late).lerp(spot(b, t, X, late), e)
			p.z += (0.20 if absf(spot(a, t, X, late).z - spot(b, t, X, late).z) > 0.2 else 0.13) * sin(PI * s) + 0.0
			return [p, lerpf(float(a[4]), float(b[4]), e), -0.75 * sin(PI * minf(1.0, s * 1.25)) * (1.0 - s * 0.6), false]
	return [Vector3.ZERO, 0.0, 0.0, false]

## The right-hand sentry at clip time t; late = its delay.
static func sentry(t: float, late: float, X: Transform3D, sway: float) -> Dictionary:
	var c := t - late
	if c >= TK:
		var q: Dictionary = R.full(KN.pose(minf(c - TK, 2.05)))
		q.erase("pins")
		q["root"] = V.K.at(Vector3(-5.0 + ground(99.0).x - ground(t).x, 1.70, 0), HB)
		return q
	var run := {}
	if c < SW + 0.12:
		run = R.full(RUN.pose(c + RUNT))
		run["root"] = V.K.at(Vector3(-4.96 + (c - SW) * RUN.V, 0.70, 0), 0.0)
		if c < SW:
			return run
	var r := row(c)
	var on := R.ss(0.95, 1.4, c) * (1.0 - R.ss(6.5, 6.8, c))      # how much it moves with the vehicle's body
	var hip := Vector3(r[0], r[1], r[2])
	hip = hip.lerp(X * hip, on)
	hip.x -= on * sway * 0.012
	hip.z -= on * absf(sway) * 0.006
	if c > 6.74:
		hip.x += ground(99.0).x - ground(t).x
	var y: float = r[3]
	var W := V.K.at(Vector3(hip.x, hip.y, 0), y)
	var I := W.affine_inverse()
	var br := sin(t * 4.1) * 0.5 + sin(t * 2.3)
	var p := {"pel": Vector3(0, 0, hip.z), "pyaw": r[4], "ppitch": r[5], "proll": r[6] - on * sway * 0.010, "cyaw": r[7] + 0.010 * br * on, "cpitch": r[8], "croll": r[9] - on * sway * 0.022 + 0.008 * br * on,
		"hyaw": r[10], "hpitch": r[11], "hroll": 0.0, "kl": Vector3(1, -0.10, 0.20), "kr": Vector3(1, 0.30, 0.10), "hoff": Vector3(0.045, 0.060, -0.062) * R.ss(7.1, 7.55, c),
		"polel": Vector3(-0.7, 0.1, -0.7).lerp(Vector3(0.15, -0.30, -1.0), R.ss(6.6, 7.2, c)), "poler": Vector3(-0.8, 0.75, -0.6).lerp(Vector3(-0.25, 0.42, -1.0), R.ss(6.8, 7.4, c)), "lgrip": 0.60 + 0.03 * R.ss(7.0, 7.5, c)}
	p["rp"] = Vector3(r[12], r[13], r[14] + hip.z + 0.006 * br * on)
	p["rd"] = Vector3(r[15], r[16], r[17]).normalized()
	p["ru"] = Vector3(0, 0, 1)
	for k: Array in [["l", FL], ["r", FR]]:
		var f := foot(k[1], c, X, late)
		p["f" + k[0]] = I * (f[0] as Vector3)
		p["f" + k[0] + "yaw"] = wrapf(float(f[1]) - y, -PI, PI)
		p["f" + k[0] + "pitch"] = f[2]
	# left hand: from the rifle to the rail and back
	var b := X * D.door_pt(1.0, 0.42, D.RAIL.y, D.RAIL.z)
	var hx := Vector3(0.90, 0.0, -0.36).normalized()
	var hz := Vector3(0.36, 0.0, 0.90).normalized()
	var rail := {"p": I * (b - hx * 0.082 + hz * 0.036), "x": I.basis * hx, "z": I.basis * hz, "curl": lerpf(0.25, 0.95, R.ss(0.92, 1.02, c) * (1.0 - R.ss(6.50, 6.58, c)))}
	var w := R.ss(0.76, 0.97, c) * (1.0 - R.ss(6.54, 6.88, c))
	p["lh"] = "rifle" if w <= 0.0 else (rail if w >= 1.0 else ["rifle", rail, w])
	p = R.full(p)
	p["root"] = W
	if not run.is_empty():
		p = R.mix(run, p, R.ss(SW, SW + 0.12, c))
	elif c > TK - 0.22:
		var q: Dictionary = R.combat()
		q["root"] = V.K.at(Vector3(-5.0 + ground(99.0).x - ground(t).x, 1.70, 0), HB)
		p = R.mix(p, q, R.ss(TK - 0.22, TK, c))
	return p
const RUNT := 0.25      # so that the right foot has just pushed off at SW

static func squad(_t: float) -> Array:
	return []
static func props(S: Array, T: Dictionary, t: float) -> void:
	var a := car(t)
	D.lifeline(S, T, a)
	var X := V.frame(D.body(T, a))
	var sw: float = V.spring("sentry", load_, t)[3]
	for s: float in [1.0, -1.0]:
		var n: int = S.size()
		var Y := X
		if s < 0.0:      # the mirrored one stands on a mirrored vehicle
			var F := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
			Y = Transform3D(F * X.basis * F, F * X.origin)
		var late := 0.0 if s > 0.0 else LAG
		var p := sentry(t, late, Y, sw)
		R.build(S, T, p)
		if t > 0.5:
			var f := R.frames(R.full(p))
			for k in ["l", "r"]:
				var d := (f["hip_" + k] as Vector3).distance_to(f["ankle_goal_" + k])
				if d > 1.035:
					print("CHK leg %s of side %.0f stretched %.2f at %.2f" % [k, s, d, t])
			var h: Dictionary = R.grip(R.full(p), R.full(p).lh, "l")
			if (f.shoulder_l as Vector3).distance_to(h.p) > 0.615:
				print("CHK left arm of side %.0f needs %.2f at %.2f" % [s, (f.shoulder_l as Vector3).distance_to(h.p), t])
		if s < 0.0:
			V.mirror(S, n)
static func effects(S: Array, T: Dictionary, t: float) -> void:
	V.wheel_dust(S, ground, t)
	for s: float in [1.0, -1.0]:
		var n: int = S.size()
		var late := 0.0 if s > 0.0 else LAG
		var c := t - late
		R.shots(S, T, c - TK, 0.0, KN.SHOTS, TRACER, func(t0): 
			var q: Dictionary = R.full(KN.pose(t0))
			q["root"] = V.K.at(Vector3(-5.0, 1.70, 0), HB)
			return R.rifle_muzzle(q))
		for v: Array in [[0.64, -5.0, 0.77, 0.14], [6.95, -4.60, 1.20, 0.24], [7.22, -5.17, 1.94, 0.16]]:
			R.dust(S, Vector3(float(v[1]) + (ground(99.0).x if v[0] > 3.0 else 0.0) - ground(t).x, v[2], 0.02), c - float(v[0]), v[3], Vector3.ZERO, 0.6)
		if s < 0.0:
			V.mirror(S, n)
