extends RefCounted
## Field service on itself. The left forearm is finished: it lays the rifle down, twists the wreck off at the elbow, throws it away without a glance, takes the new one from the stand, drives it home, locks it, and tests every finger before it picks the rifle up again. R.ready() to R.ready().
## The loose forearm is cut out of the model's own arm: "part" draws the piece below the elbow anywhere, "stump" the arm without it.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const H = preload("power_up.gd")
const C = preload("collapse.gd")
const E = preload("emp_reboot.gd")
const LEN := 8.2
const Z := Vector3(0, 0, 1)
const PUT := 1.02           # rifle down
const GRAB := 1.86          # right hand closes on the wreck
const TEAR := 2.34          # it comes off
const TOSS := 2.80
const PICK := 3.46          # new one in the hand
const CLICK := 4.30
const LOCK := 4.62
const LIVE := 4.98
const TAKE := 6.98
const TOP := 1.15           # stand height
static var path: Array = []

static func info() -> Dictionary:
	return {"title": "Arm swap", "len": LEN, "loop": false, "cw": 54, "ch": 40, "px": 0.44, "py": 0.72}

static func body(t: float) -> Dictionary:      # stance and the left arm; the right hand and the rifle come after
	var r := R.ready()
	var p := r.duplicate()
	var jolt := exp(-(t - TEAR) / 0.10) if t > TEAR else 0.0
	var hit := exp(-(t - CLICK) / 0.09) if t > CLICK else 0.0
	var a: Vector3 = H.trk([[0.10, Vector3.ZERO], [0.86, Vector3(0.0, -0.17, 0.0)], [1.10, Vector3(0.0, -0.17, 0.0)], [1.62, Vector3(0.0, -0.03, 0.0)], [2.90, Vector3(0.0, -0.03, 0.0)], [3.36, Vector3(0.0, -0.215, 0.0)], [3.56, Vector3(0.0, -0.215, 0.0)], [4.02, Vector3(0.0, -0.03, 0.0)], [6.44, Vector3(0.0, -0.02, 0.0)], [6.90, Vector3(0.0, -0.17, 0.0)], [7.08, Vector3(0.0, -0.17, 0.0)], [7.75, Vector3.ZERO]], t)
	var lean: float = -a.y / 0.17
	p.pel = (r.pel as Vector3) + Vector3(-0.070 * lean, 0.0, -0.020 * lean - 0.008 * hit)
	p.ppitch = a.y
	p.cpitch = float(r.cpitch) - 0.52 * lean - 0.05 * R.ss(1.2, 1.7, t) * (1.0 - R.ss(6.3, 6.8, t)) + 0.05 * jolt - 0.04 * hit
	p.cyaw = H.trk([[0.10, 0.12], [0.86, 0.22], [1.10, 0.22], [1.70, -0.10], [GRAB + 0.1, -0.12], [TEAR, 0.05], [TEAR + 0.12, 0.26], [TOSS - 0.12, 0.30], [TOSS + 0.05, 0.10], [3.36, 0.62], [3.56, 0.62], [4.10, -0.08], [6.44, 0.0], [6.90, 0.22], [7.08, 0.22], [7.75, 0.12]], t)
	p.croll = 0.03 * sin(PI * clampf((t - GRAB) / (TEAR - GRAB), 0.0, 1.0))
	p.hyaw = H.trk([[0.10, -0.10], [0.40, 0.30], [1.05, 0.30], [1.40, -0.30], [2.74, -0.34], [3.05, -0.30], [3.30, 0.75], [3.50, 0.75], [3.90, -0.30], [6.30, -0.32], [6.62, 0.30], [7.10, 0.25], [7.70, -0.10]], t)
	p.hpitch = H.trk([[0.10, -0.10], [0.44, -0.62], [1.05, -0.62], [1.42, -0.58], [2.74, -0.56], [3.30, -0.72], [3.55, -0.72], [3.92, -0.58], [5.40, -0.50], [6.30, -0.46], [6.66, -0.62], [7.10, -0.55], [7.70, -0.10]], t)
	p.hroll = H.trk([[1.40, 0.0], [1.70, 0.10], [LIVE, 0.10], [5.30, -0.12], [6.10, -0.12], [6.50, 0.0]], t)
	p.hoff = Vector3(0.020, 0, -0.008) * R.ss(0.1, 0.5, t) * (1.0 - R.ss(7.2, 7.75, t))
	return p

static func left(t: float) -> Dictionary:      # held up across the chest; dead until the lock, then tested
	var f := R.frames(body(t))
	var live := R.ss(LIVE, LIVE + 0.05, t)
	var wob := (0.006 * E.jit(t * 1.2, 2.0) if t < TEAR else 0.0) - 0.030 * (exp(-(t - TEAR) / 0.10) * minf(1.0, (t - TEAR) / 0.02) if t > TEAR else 0.0) + 0.026 * (exp(-(t - CLICK) / 0.07) * minf(1.0, (t - CLICK) / 0.015) if t > CLICK else 0.0)
	var up: float = H.trk([[LIVE + 0.10, 0.0], [LIVE + 0.42, 1.0], [6.44, 1.0], [6.80, 0.35]], t)
	var o := Vector3(0.330, 0.085, -0.205).lerp(Vector3(0.345, 0.030, -0.055), up)
	var b := H.bas(f.chest)
	b = Basis(Z, atan2(b.x.y, b.x.x))      # turns with the chest, stays level
	var tw: float = H.trk([[LIVE + 1.00, 0.0], [LIVE + 1.14, 0.85], [LIVE + 1.20, 0.85], [LIVE + 1.40, -0.80], [LIVE + 1.46, -0.80], [LIVE + 1.58, 0.0]], t)
	var x := (b * Vector3(0.80, 0.60, 0.05 + 0.35 * up)).normalized()
	var curl: float = 0.62 if t < TEAR else H.trk([[LIVE, 0.62], [LIVE + 0.05, 0.40], [LIVE + 0.12, 0.55], [LIVE + 0.30, 0.55], [LIVE + 0.42, 0.0], [LIVE + 0.52, 0.0], [LIVE + 0.64, 1.0], [LIVE + 0.74, 1.0], [LIVE + 0.84, 0.05], [LIVE + 0.90, 0.55], [LIVE + 0.96, 0.05], [LIVE + 1.02, 0.55], [LIVE + 1.08, 0.05], [LIVE + 1.46, 0.10], [LIVE + 1.60, 1.0], [6.60, 0.6]], t)
	return {"p": (f.shoulder_l as Vector3) + b * (o + Vector3(wob, wob * 0.6, wob)), "x": x, "z": Basis(x, tw) * (b * Vector3(-0.35, 0.35, 0.90)), "curl": curl, "live": live}

const POLE := Vector3(-0.25, -1.0, -0.55)

static func bone(t: float) -> Array:      # [elbow, wrist] of the left forearm while it is held up
	var f := R.frames(body(t))
	var j: Array = B.ik(f.shoulder_l, left(t).p, B.UA, B.FA, POLE)
	return [j[0], j[1]]

static func seat(t: float) -> Transform3D:      # frame of the forearm where it belongs: origin elbow, x toward the hand
	var b := bone(t)
	var x: Vector3 = ((b[1] as Vector3) - (b[0] as Vector3)).normalized()
	var z := (Z - x * x.z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), b[0])

static func rest() -> Transform3D:      # the new one, on the stand
	var x := Vector3(0.94, -0.34, 0.0).normalized()
	return Transform3D(Basis(x, Z.cross(x), Z), Vector3(0.195, 0.640, TOP + 0.072))

static func old_at(t: float) -> Transform3D:
	var S0 := seat(minf(t, TOSS))
	var tw: float = H.trk([[GRAB + 0.10, 0.0], [GRAB + 0.22, 0.30], [GRAB + 0.28, 0.26], [TEAR - 0.04, 1.05]], t)
	var o: Vector3 = H.trk([[TEAR - 0.04, Vector3.ZERO], [TEAR + 0.10, Vector3(0.17, 0.03, 0.02)], [TEAR + 0.24, Vector3(0.20, 0.12, 0.0)], [TOSS - 0.13, Vector3(0.10, 0.22, -0.03)], [TOSS, Vector3(0.26, 0.05, 0.05)]], t)
	var y: float = H.trk([[TEAR + 0.05, 0.0], [TOSS - 0.13, 0.30], [TOSS, -0.25]], t)
	return near(Transform3D(Basis(Z, y) * S0.basis * Basis(Vector3(1, 0, 0), tw), S0.origin + o), t)

static func near(X: Transform3D, t: float) -> Transform3D:      # what it carries stays within the reach of the arm that carries it
	var sh: Vector3 = R.frames(body(t)).shoulder_r
	var v: Vector3 = (clasp(X, 0.8).p as Vector3) - sh
	if v.length() > 0.592:
		X.origin -= v.normalized() * (v.length() - 0.592)
	return X

static func thrown(d: float) -> Transform3D:
	if path.is_empty():
		var a := old_at(TOSS - 0.02)
		var b := old_at(TOSS)
		var m := Vector3(0.20, 0, 0)
		var G := Transform3D(b.basis, b * m)
		var pts: Array = []
		for q: Array in [[-0.17, 0.045], [0.08, 0.045], [0.22, 0.040]]:
			for e: Vector3 in [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				pts.append(Vector3(q[0], 0, 0) + e * float(q[1]))
		path = C.sim(G, (b * m - a * m) / 0.02 * 0.5 + Vector3(1.35, -0.55, 0.75), Vector3(-1.5, 6.0, -3.5), pts, Vector3(0.20, 0.05, 0.05), LEN - TOSS + 0.1, 0.24, 0.6)
	var X := C.at(path, d)
	return Transform3D(X.basis, X * Vector3(-0.20, 0, 0))

static func new_at(t: float) -> Transform3D:
	var A := rest()
	if t <= PICK:
		return A
	var S1 := seat(t)
	var w: float = H.trk([[PICK + 0.02, 0.0], [4.02, 1.0]], t)
	var gap: float = H.trk([[4.02, 0.135], [4.14, 0.125], [CLICK, 0.0, "x"]], t)
	var tw: float = H.trk([[CLICK + 0.08, -0.80], [LOCK, 0.0, "x"]], t)
	var G := Transform3D(S1.basis * Basis(Vector3(1, 0, 0), tw), S1 * Vector3(gap, 0, 0))
	return near(Transform3D(Basis(A.basis.get_rotation_quaternion().slerp(G.basis.get_rotation_quaternion(), w)), A.origin.lerp(G.origin, w) + Vector3(0.0, 0.02, 0.10) * sin(PI * w)), t)

static func clasp(X: Transform3D, curl: float) -> Dictionary:      # right hand over the forearm, from above
	var b := X.basis
	return {"p": X * Vector3(0.165, 0.080, 0.062), "x": b * Vector3(0.10, -0.92, -0.38), "z": b * Vector3(0.0, -0.36, 0.93), "curl": curl}

static func flat_gun() -> Array:
	return [Vector3(0.300, 0.310, TOP + 0.040), Vector3(1.0, 0.05, 0.0).normalized(), Vector3(0.05, -1.0, 0.0)]

static func pose(t: float) -> Dictionary:
	var r := R.ready()
	if t <= 0.02 or t >= 8.0:
		return r
	var p := body(t)
	var L := left(t)
	var f := R.frames(p)
	var g := flat_gun()
	# rifle: down onto the stand, and back
	var w: float = H.trk([[0.16, 0.0], [PUT, 1.0]], t) if t < 4.0 else H.trk([[TAKE + 0.02, 1.0], [7.86, 0.0]], t)
	var q0 := Basis(r.rd, (r.ru as Vector3).cross(r.rd), r.ru).orthonormalized().get_rotation_quaternion()
	var q1 := Basis(g[1], (g[2] as Vector3).cross(g[1]), g[2]).orthonormalized().get_rotation_quaternion()
	var q := Basis(q0.slerp(q1, w))
	p.rp = (r.rp as Vector3).lerp(g[0], w) + Vector3(0.02, 0.05, 0.075) * sin(PI * w)
	p.rd = q.x
	p.ru = q.z
	# left hand leaves the rifle first, takes it last
	var a: float = H.trk([[0.12, 0.0], [0.42, 0.75], [1.10, 1.0]], t) if t < 4.0 else H.trk([[7.36, 1.0], [7.98, 0.0]], t)
	p.polel = (r.polel as Vector3).lerp(POLE, a)
	# right hand: rifle, wreck, throw, new arm, away, rifle
	var up := {"p": (f.shoulder_r as Vector3) + Vector3(0.25, 0.10, -0.40), "x": Vector3(0.9, -0.1, -0.4), "z": Vector3(0.1, 0.8, 0.6), "curl": 0.35}
	if t < PUT + 0.10:
		p.rh = "rifle"
	elif t < GRAB:
		p.rh = ["rifle", clasp(old_at(t), H.trk([[PUT, 0.3], [GRAB - 0.14, 0.12], [GRAB, 0.85]], t)), H.trk([[PUT + 0.10, 0.0], [GRAB - 0.05, 1.0]], t)]
	elif t < TOSS:
		p.rh = clasp(old_at(t), 0.85)
	elif t < PICK:
		var v: float = H.trk([[TOSS, 0.0], [PICK - 0.05, 1.0]], t)
		var fl := old_at(TOSS)
		var hh := R.mix_item(clasp(fl, lerpf(0.85, 0.10, R.ss(TOSS, TOSS + 0.08, t))), clasp(rest(), H.trk([[3.2, 0.10], [PICK, 0.85]], t)), v)
		hh.p = (hh.p as Vector3) + Vector3(0.02, 0.03, 0.13) * sin(PI * v) + Vector3(0.10, -0.04, 0.02) * sin(PI * clampf((t - TOSS) / 0.36, 0.0, 1.0)) * (1.0 - v)
		p.rh = hh
	elif t < LOCK + 0.10:
		p.rh = clasp(new_at(t), 0.85)
	elif t < 6.3:
		p.rh = R.mix_item(clasp(new_at(t), lerpf(0.85, 0.15, R.ss(LOCK + 0.10, LOCK + 0.20, t))), up, H.trk([[LOCK + 0.14, 0.0], [LOCK + 0.62, 1.0]], t))
	elif t < TAKE:
		p.rh = [R.mix_item(up, up, 0.0), "rifle", H.trk([[6.36, 0.0], [TAKE, 1.0]], t)]
	else:
		p.rh = "rifle"
	p.poler = (r.poler as Vector3).lerp(Vector3(-0.15, 1.0, 0.10), R.ss(0.3, 1.2, t) * (1.0 - R.ss(7.0, 7.7, t)))
	p.lh = "rifle" if a <= 0.0 else L
	if t < PUT or t > TAKE:      # the rifle never outruns the hands
		H.reach(p)
	p.lh = "rifle" if a <= 0.0 else (L if a >= 1.0 else R.mix_item(R.grip(p, "rifle", "l"), L, a))
	for s in ["l", "r"]:
		if p[s + "h"] is Dictionary:
			var v: Vector3 = (p[s + "h"].p as Vector3) - (f["shoulder_" + s] as Vector3)
			p[s + "h"].p = (f["shoulder_" + s] as Vector3) + v.limit_length(0.597)
	if t >= GRAB + 0.10 and t < LOCK:
		p.hide = ["arml"]
	return p

# ------------------------------------------------ the cut arm
static func arm(T: Dictionary, t: float, lower: bool, keep_hand := true) -> Array:
	var p := pose(t)
	var L := left(t)
	var f := R.frames(p, T)
	var o: Array = []
	B.rng.seed = 77
	B.arm(o, T, f.chest, L.p, POLE, -1.0, true)
	if keep_hand:
		var j := bone(t)
		B.hand(o, B.fx(T, j[1], L.x, L.z), 1.0, float(L.curl))
	var b := bone(t)
	var el: Vector3 = b[0]
	var x: Vector3 = ((b[1] as Vector3) - el).normalized()
	var sh: Vector3 = f.shoulder_l
	var ua := (sh - el).normalized()
	var low := func(c: Vector3) -> bool:
		var v := c - el
		return v.dot(x) > 0.052 and v.dot(x) > v.dot(ua)
	for pt: Dictionary in o:
		pt.f = pt.f.filter(func(q): return low.call(q.c) == lower)
		pt.dec = pt.dec.filter(func(q): return low.call(q.a if q.has("a") else q.w[0]) == lower)
	return o

static func part(S: Array, T: Dictionary, X: Transform3D, t: float, lit: float) -> void:      # the forearm and hand, moved from its seat to X
	B.lit = lit
	var o := arm(T, t, true)
	R._move(o, 0, o.size(), X * seat(t).affine_inverse())
	S.append_array(o)
	B.lit = 1.0
	B.rod(R.M.part(S, 5), T, X * Vector3(0.066, 0, 0), X * Vector3(0.030, 0, 0), 0.026, B.ST, 8)      # its coupling
	B.rod(R.M.part(S, 5), T, X * Vector3(0.030, 0, 0), X * Vector3(0.012, 0, 0), 0.013, B.ST, 6)

static func wreck(S: Array, T: Dictionary, X: Transform3D, X1: Transform3D) -> void:      # what is wrong with the old one
	var pt := R.M.part(S, 6)
	var lag := (X.origin - X1.origin).limit_length(0.05)
	B.rod(pt, T, X * Vector3(0.10, 0.030, 0.035), X * Vector3(0.19, 0.075, 0.095), 0.009, B.ST, 5, 0.004)
	B.rod(pt, T, X * Vector3(0.16, -0.040, 0.030), X * Vector3(0.25, -0.085, 0.060), 0.007, B.KN, 5, 0.003)
	for i in 4:
		var a := X * Vector3(0.11 + 0.045 * i, 0.030 * (1.0 if i % 2 == 0 else -1.0), -0.030)
		var e := a + X.basis * Vector3(0.03, 0.03 * (i - 1.5), 0) - Z * (0.10 + 0.025 * (i % 3)) - lag * 1.5
		e.z = maxf(e.z, 0.012)
		var m := (a + e) * 0.5 + X.basis * Vector3(0.02, 0.015 * (i - 1.5), 0.0)
		m.z = maxf(m.z, 0.015)
		B.cable(pt, T, [a, m, e], 0.0065 if i % 2 == 0 else 0.0048, [B.CB, R.flat(Color8(150, 40, 30)), B.ST, B.CB][i])
	R.puff(R.M.part(S, 8), X * Vector3(0.150, 0.0, 0.052), 0.016, Color(1.0, 0.42, 0.14, 1.0))      # still burning inside
	R.puff(R.M.part(S, 8), X * Vector3(0.195, 0.022, 0.045), 0.010, Color(0.9, 0.26, 0.08, 1.0))

static func props(S: Array, T: Dictionary, t: float) -> void:
	R.block(S, T, Vector3(0.58, 0.540, TOP - 0.018), Vector3(0.36, 0.33, 0.018), R.STEEL, 0.006)
	R.block(S, T, Vector3(0.62, 0.540, TOP * 0.5), Vector3(0.050, 0.050, TOP * 0.5 - 0.03), R.STEEL, 0.010)
	R.block(S, T, Vector3(0.62, 0.540, 0.022), Vector3(0.24, 0.24, 0.022), R.CONCRETE, 0.010)
	for q: Vector2 in [Vector2(0.30, 0.54), Vector2(0.88, 0.54)]:
		B.rod(R.M.part(S, 0), T, Vector3(0.62, 0.540, 0.72), Vector3(q.x, q.y, TOP - 0.04), 0.016, R.STEEL)
	var A := rest()
	for x: float in [0.10, 0.26]:      # the cradle the new arm lies in
		for s: float in [-1.0, 1.0]:
			B.rod(R.M.part(S, 0), T, A * Vector3(x, 0, -0.066), A * Vector3(x, s * 0.050, -0.026), 0.008, R.STEEL)
	if t < PICK:
		part(S, T, A, 1.7 if t < 1.7 else t, 0.0)

static func effects(S: Array, T: Dictionary, t: float) -> void:
	var pt := R.M.part(S, 8)
	var old := t < TEAR
	if t >= GRAB + 0.10 and t < LOCK:
		B.lit = 1.0
		S.append_array(arm(T, t, false))
		var b := seat(t)
		if t >= TEAR - 0.04:      # the open joint: a bright collar and three contacts
			B.rod(R.M.part(S, 5), T, b * Vector3(0.020, 0, 0), b * Vector3(0.050, 0, 0), 0.030, B.ST, 8)
			B.rod(R.M.part(S, 5), T, b * Vector3(0.050, 0, 0), b * Vector3(0.053, 0, 0), 0.018, R.flat(Color8(255, 120, 60) if t < TEAR + 0.6 or fmod(t, 0.3) < 0.15 else Color8(90, 40, 30)), 8)
	if t >= GRAB + 0.10 and t < TOSS:
		part(S, T, old_at(t), t, 0.15)
	elif t >= TOSS:
		part(S, T, thrown(t - TOSS), 1.9, 0.0)
	if t >= PICK and t < LOCK:
		part(S, T, new_at(t), t, 0.0)
	# the wreck: torn plate, loose cable, smoke, spitting
	var at := func(u: float) -> Transform3D:
		if u >= TOSS:
			return thrown(u - TOSS)
		if u >= GRAB:
			return old_at(u)
		var p := pose(u)
		var f := R.frames(p)
		var j: Array = B.ik(f.shoulder_l, R.grip(p, p.lh, "l").p, B.UA, B.FA, p.polel)
		var x: Vector3 = ((j[1] as Vector3) - (j[0] as Vector3)).normalized()
		var z := (Z - x * x.z).normalized()
		return Transform3D(Basis(x, z.cross(x), z), j[0])
	var X: Transform3D = at.call(t)
	wreck(S, T, X, at.call(maxf(0.0, t - 0.06)))
	for q: Array in [[0.05, 5], [0.62, 8], [1.24, 7], [1.62, 6], [GRAB + 0.18, 12], [TEAR - 0.02, 26], [TEAR + 0.05, 14], [3.24, 6], [3.9, 5], [5.4, 4]]:
		var d := t - float(q[0])
		if d >= 0.0 and d < 0.5:
			var c: Vector3 = at.call(float(q[0])) * Vector3(0.02 if float(q[0]) > 2.0 else 0.15, 0, 0.04)
			R.sparks(S, T, c, d, q[1], 2.4 if int(q[1]) > 10 else 1.7, Vector3(0.4, 0.2, 0.8), 0.38, q[1])
			if d < 0.06:
				R.puff(pt, c, 0.050, Color(0.75, 0.87, 1.0, 0.36))
				R.puff(pt, c, 0.020, Color(0.96, 0.98, 1.0, 1.0))
	for j in 14:
		var t0 := 0.04 + j * 0.24
		var age := t - t0
		if age > 0.0 and age < 1.0:
			var c: Vector3 = (at.call(t0) as Transform3D) * Vector3(0.15, 0, 0.05)
			R.puff(pt, c + Vector3(0.02 * sin(j * 2.0), 0, 0.44 * age), 0.018 + 0.060 * age, Color(0.26, 0.26, 0.28, 0.22 * minf(1.0, age * 8.0) * (1.0 - age)))
	# the new one seats, locks, comes alive
	var s1: Vector3 = seat(CLICK) * Vector3(0.05, 0, 0)
	R.sparks(S, T, s1, t - CLICK, 14, 2.0, Vector3(0.3, 0.1, 0.6), 0.36, 41)
	R.sparks(S, T, s1, t - LOCK, 6, 1.4, Vector3(0.3, -0.3, 0.5), 0.28, 42)
	if t > CLICK and t < CLICK + 0.07:
		R.puff(pt, s1, 0.075, Color(1.0, 0.72, 0.42, 0.5))
	if t > LOCK and t < LIVE + 0.5:
		var u := R.ss(LIVE - 0.06, LIVE + 0.16, t)
		var X2 := seat(t)
		for i in 3:      # power runs down it to the hand
			R.puff(pt, X2 * Vector3(0.06 + 0.26 * u, 0, 0.045), 0.055 - 0.014 * i, Color(1.0, 0.30, 0.14, 0.20 * (1.0 - R.ss(LIVE + 0.2, LIVE + 0.5, t))))
	C.dust(S, Vector3((thrown(0.75).origin).x, (thrown(0.75).origin).y, 0.02), t - TOSS - 0.62, 0.12)
