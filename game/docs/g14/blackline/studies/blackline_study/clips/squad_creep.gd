extends RefCounted
## Single file on the hunt, 0.72 m/s, very low, soles feeling for the ground before they take weight. Each gun has its own sector; the last one swings round, creeps
## backwards three steps with its gun on the track behind, and swings in again. Loop. ground() drives it.
## The lower half is the low-stance engine (creep, stand, kneel), built on squad_patrol's: squad_freeze, squad_ambush and squad_takedown preload it.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const Q = preload("squad_patrol.gd")
const V := 0.72
const CYC := 1.50
const LEN := 6.0               # 4 strides

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: silent creep", "len": LEN, "loop": true, "cw": 122, "ch": 70, "px": 0.5, "py": 0.63}

static func ground(t: float) -> Vector2:
	return Vector2(V * t, 0)

## x, y in the file, o stride offset (s), h heading of the hips, ay aim from there, w 1 = head in the gun, look = where the head goes when it is not
static func cast() -> Array:
	return [
		{"x": 4.05, "y": 0.05, "o": 0.09, "h": [[0.00, 0.0]], "ay": Q.lp([[0.82, 0.0], [1.35, -0.34], [2.71, -0.34], [3.29, 0.30], [4.71, 0.30], [5.29, 0.0]])},
		{"x": 2.42, "y": -0.12, "o": 0.88, "h": [[0.00, -0.32]], "ay": Q.lp([[0.47, -0.55], [1.18, -0.20], [3.06, -0.20], [3.88, -0.72], [5.18, -0.72], [5.88, -0.55]])},
		{"x": 0.80, "y": 0.12, "o": 0.28, "h": [[0.00, 0.34]], "ay": Q.lp([[1.41, 0.62], [2.24, 0.18], [3.88, 0.18], [4.82, 0.62]])},
		{"x": -0.82, "y": -0.10, "o": 1.10, "h": [[0.00, -0.30]], "w": Q.lp([[1.06, 0.0], [1.59, 0.0], [2.06, 1.0], [4.24, 1.0], [4.71, 0.0]]), "ay": Q.lp([[1.41, -0.40], [2.12, -0.85], [3.53, -0.60], [4.35, -0.60], [4.94, -0.40]]),
			"look": Q.lp([[0.35, 0.95], [0.88, 0.95], [1.35, -0.95], [4.59, -0.80], [5.00, 0.30], [5.35, 0.95]])},
		{"x": -2.44, "y": 0.12, "o": 0.49, "h": [[0.00, 0.32]], "ay": Q.lp([[0.94, 0.35], [1.76, 0.85], [3.41, 0.85], [4.24, 0.35]])},
		{"x": -4.10, "y": -0.05, "o": 1.15, "h": [[0.90, 0.0], [2.30, 2.80], [3.55, 2.80], [4.95, 0.0]], "w": [[1.35, 0.0], [1.95, 1.0], [3.70, 1.0], [4.20, 0.0]],
			"ay": [[0.0, 0.0], [1.9, 0.0], [2.45, 0.42], [2.95, 0.42], [3.35, -0.12], [3.7, 0.0], [6.0, 0.0]], "look": [[0.35, 0.0], [0.70, 1.15], [1.6, 1.05], [2.05, 0.10], [3.6, 0.0], [4.05, -0.95], [4.7, -0.70], [5.2, 0.0]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	for q: Dictionary in cast():
		var a := q.duplicate()
		var t0 := -float(q.o) - 2.0 * CYC
		a["go"] = [{"a": t0, "b": t0 + 10.0 * CYC, "n": 20, "ft": "l", "ra": 0.0, "rb": 0.0, "pts": [Vector2(q.x + V * t0, q.y), Vector2(q.x + V * (t0 + 10.0 * CYC), q.y)]}]
		if not a.has("w"):
			a["w"] = [[0.0, 1.0]]
		acts.append(Q.compile(a))

static func squad(t: float) -> Array:
	setup()
	return acts.map(func(c): return low(c, t, ground(t)))

# ================================================================ the low-stance engine: same dictionaries as squad_patrol, more keys:
##  z hip height when not on the knee (0.750 creeping, 0.945 combat), lit lights, fist 0..1 left fist raised, open 0..1 that hand opens, still 0..1 no life at all
static func low(c: Dictionary, t: float, g := Vector2.ZERO) -> Dictionary:
	var P := Q.pos(c, t)
	var H := Q.key(c, "h", t)
	var sd: float = c.get("seed", float(c.get("o", 0.0)) * 7.0)
	var vel := (Q.pos(c, t + 0.03) - Q.pos(c, t - 0.03)) / 0.06
	var acc := (((Q.pos(c, t + 0.12) - Q.pos(c, t)) - (Q.pos(c, t) - Q.pos(c, t - 0.12))) / 0.0144).rotated(-H).limit_length(6.0)
	var v := vel.length()
	var fw := vel.rotated(-H).x
	var bk := clampf(fw / 0.3, -1.0, 1.0)
	var p := Q.phase(c, t)
	var m := R.ss(0.05, 0.55, v)
	var w := clampf(Q.key(c, "w", t, 1.0), 0.0, 1.0)
	var kn := Q.key(c, "k", t)
	var kz := R.ss(0.0, 1.0, kn)
	var ay := Q.key(c, "ay", t)
	var early := Q.key(c, "ay", t + 0.05)
	var look := Q.key(c, "look", t)
	var k := Q.kicks(c.get("shots", []), t, 0.040)
	var slow := Q.kicks(c.get("shots", []), t, 0.11)
	var br := sin(t * 4.3 + sd) * (1.0 - m) * (1.0 - 0.8 * Q.key(c, "still", t))
	var side := sin(TAU * (p - 0.10)) * m
	var z := Q.key(c, "z", t, 0.750)
	var up := R.ss(0.760, 0.945, z)      # 0 creeping, 1 combat stance
	var d := {}
	var pel := Vector3(lerpf(-0.070, -0.055, up) + 0.008 * cos(2.0 * TAU * (p - 0.2)) * m, -0.030 * side, z + 0.004 * cos(2.0 * TAU * (p - 0.2)) * m + 0.0015 * br)
	d["pyaw"] = lerpf(0.16, 0.24, up) + 0.09 * cos(TAU * (p - 0.02)) * m * bk + 0.36 * early * lerpf(0.4, 1.0, w)
	d["ppitch"] = lerpf(-0.30, -0.16, up) - clampf(acc.x * 0.020, -0.10, 0.08)
	d["proll"] = 0.035 * side
	d["cyaw"] = lerpf(0.30, 0.36, w) + 0.45 * early + 0.55 * ay + 0.012 * k + 0.15 * look * (1.0 - w)
	d["cpitch"] = lerpf(lerpf(-0.63, -0.46, up), -0.44, kz) + 0.012 * slow + 0.004 * br - clampf(acc.x * 0.025, -0.12, 0.10) - 0.06 * sin(PI * clampf(kn, 0.0, 1.0))
	d["croll"] = -0.015 * side
	d["hyaw"] = lerpf(look, ay + 0.02, w)
	d["hpitch"] = lerpf(Q.key(c, "lk", t, -0.10), -0.20, w)
	d["hroll"] = lerpf(0.05 * look, 0.16 + 0.010 * slow, w)
	d["hoff"] = Vector3(0.045, 0.004, -0.030).lerp(Vector3(0.045, 0.060, -0.062).rotated(Vector3(0, 0, 1), ay), w)
	if kn > 0.0:
		pel = pel.lerp(Vector3(-0.040, 0.004, 0.581 + 0.0015 * br), kn)
		d.pyaw = lerpf(d.pyaw, 0.18 + 0.30 * early, kz)
		d.ppitch = lerpf(d.ppitch, -0.07, kz) - 0.12 * sin(PI * clampf(kn, 0.0, 1.0))
	d["pel"] = pel + Vector3(-0.004 * slow, 0, 0)
	# feet, planned in the world
	var ft := {"l": foot(c, "l", t), "r": foot(c, "r", t)}
	for q: String in ["l", "r"]:
		var o: Array = ft["r" if q == "l" else "l"]
		if ft[q].size() > 6:      # a swinging foot goes round the standing one, whatever way it travels
			var u: Vector3 = ft[q][7]
			var n := Vector3(-u.y, u.x, 0)
			var e: Vector3 = (o[0] as Vector3) - (ft[q][0] as Vector3)
			var off := e.dot(n)
			var lon := e.dot(u) / 0.36
			var gap := lerpf(0.19, 0.33, absf(u.cross(R.fwd(H, 0)).z))      # wider when it crosses over sideways
			if absf(lon) < 1.0 and absf(off) < gap:
				ft[q][0] = (ft[q][0] as Vector3) - n * (signf(off) * (gap - absf(off)) * pow(1.0 - lon * lon, 2.0) * minf(1.0, 6.0 * float(ft[q][6]) * (1.0 - float(ft[q][6]))))
	var I := func(q: Vector3) -> Vector3: return (q - Vector3(P.x, P.y, 0)).rotated(Vector3(0, 0, 1), -H)
	for q: String in ["l", "r"]:
		var f: Array = ft[q]
		d["f" + q] = I.call(f[0])
		var yw := wrapf(float(f[1]) - H, -PI, PI)
		d["f" + q + "yaw"] = yw
		d["f" + q + "pitch"] = f[2]
		var fx: Vector3 = R.fwd(yw, f[2])
		var fy := Vector3(-sin(yw), cos(yw), 0)
		d["f" + q + "B"] = Basis(fx, fy, fx.cross(fy)).rotated(fx, float(f[5]) * (1.0 if q == "l" else -1.0))
		d["c" + q] = f[3]
		if f[4] != null:
			d["pins"] = {"toe " + q: I.call(f[4])}
	Q.legs(d)
	for q: String in ["l", "r"]:
		var y: float = float(d.pyaw) * 0.7 + 0.65 * clampf(wrapf(float(d["f" + q + "yaw"]) - 0.7 * float(d.pyaw), -PI, PI), -1.1, 1.1)
		var kk := Vector3(0.75, 0.02, -0.75) if q == "r" else Vector3(1.0, -0.14, 0.15)
		d["k" + q] = Vector3(cos(y), sin(y) + (-0.10 if q == "l" else 0.10), -0.05).lerp(kk, R.ss(0.1, 0.8, kn))
	# rifle
	var C := Q.carries()
	var pu := Q.key(c, "gp", t) + 0.006 * k + 0.009 * slow + 0.0022 * br
	var gy := ay + 0.004 * slow + 0.0018 * sin(t * TAU / 1.5 + sd * 2.0) * (1.0 - Q.key(c, "still", t))
	d["lgrip"] = 0.63
	var ld: Vector3 = (C.low[1] as Vector3).lerp(Vector3(0.95, -0.10, -0.05), 0.55)
	Q.gun(d, w, Vector3(cos(gy) * cos(pu), sin(gy) * cos(pu), sin(pu)), 0.016 * k, (C.low[0] as Vector3) + Vector3(0.03, 0, -0.03), ld, C.low[2])
	var F: Dictionary = R.frames(d).chest
	d["polel"] = (B.bd(F, Vector3(0.0, -0.55, -1.0)) as Vector3).lerp(Vector3(0.15, -0.30, -1.0).rotated(Vector3(0, 0, 1), ay), w)
	d["poler"] = (B.bd(F, Vector3(-0.25, 0.60, -0.9)) as Vector3).lerp(Vector3(-0.25, 0.42, -1.0).rotated(Vector3(0, 0, 1), ay), w)
	if w < 1.0:
		Q.reach(d)
	if c.has("fist"):
		fist(c, d, t)
	if c.has("lit"):
		d["lit"] = Q.key(c, "lit", t)
	d["root"] = Transform3D(Basis(Vector3(0, 0, 1), H), Vector3(P.x - g.x, P.y - g.y, 0))
	return R.full(d)

## Left hand: off the handguard, up past the shoulder into a fist; "open" spreads it into a flat hand that tips forward: go.
static func fist(c: Dictionary, d: Dictionary, t: float) -> void:
	var u := Q.key(c, "fist", t)
	if u <= 0.0:
		return
	var op := Q.key(c, "open", t)
	var s: Vector3 = R.frames(d).shoulder_l
	var hi := R.mix_item({"p": s + Vector3(0.120, -0.200, 0.330), "x": Vector3(0.10, 0.08, 1), "z": Vector3(-1, -0.10, 0.10), "curl": 1.0},
		{"p": s + Vector3(0.300, -0.170, 0.270), "x": Vector3(0.80, 0.05, 0.60), "z": Vector3(-0.60, -0.10, 0.80), "curl": 0.0}, op)
	hi.curl = lerpf(1.0, 0.0, R.ss(0.0, 0.45, op))
	var h := R.mix_item(R.grip(d, "rifle", "l"), hi, u)
	h.p = (h.p as Vector3) + Vector3(0.05, -0.12, -0.02) * sin(PI * clampf(u, 0.0, 1.0))
	h.p = s + ((h.p as Vector3) - s).limit_length(0.595)
	d["lh"] = h if u < 1.0 else hi
	d["polel"] = (d.polel as Vector3).normalized().lerp(Vector3(0.05, -1.0, -0.75).normalized(), R.ss(0.0, 0.7, u))

const DOWN := -0.24     # toes first
const EDGE := 0.24      # and on the outside edge
const TOE := -0.48

## A planted sole: [point, yaw, pitch, contact, toe pin or null, roll]
static func plant(q: Dictionary, k: String, c: Dictionary, t: float) -> Array:
	var y: float = q.y
	var f := Vector3(cos(y), sin(y), 0)
	var dur: float = minf(1.25, float(q.u) - float(q.d))
	var a := 0.0
	var e := 0.0
	if float(q.d) > -1e5:
		var x := (t - float(q.d)) / dur
		a += DOWN * (1.0 - R.ss(0.02, 0.24, x))
		e = EDGE * minf(1.0, dur / 0.8) * (1.0 - R.ss(0.03, 0.20, x))
	if float(q.u) < 1e5:
		var tq: float = 0.34 * dur
		var b1: float = q.get("back1", q.back)
		a += lerpf(TOE, 0.12, b1) * R.ss(0.0, 1.0, (t - float(q.u) + tq) / tq)
	if q.kn:
		a = minf(minf(a, 0.0), -1.16 * R.ss(0.05, 0.85, Q.key(c, "k", t)))
		return [(q.s as Vector3) + f * 0.19 - R.fwd(y, a) * 0.19, y, a, "", (q.s as Vector3) + f * 0.19, e]
	var L := 0.135 if a < 0.0 else -0.11
	return [(q.s as Vector3) + f * L - R.fwd(y, a) * L + Vector3(0, 0, 0.045 * sin(e)), y, a, "heel" if a > 0.004 else ("ball" if a < -0.004 else "flat"), null, e]

static func foot(c: Dictionary, k: String, t: float) -> Array:
	var P: Array = c.pl[k]
	for i in P.size():
		var q: Dictionary = P[i]
		if t <= float(q.u):
			if t >= float(q.d):
				return plant(q, k, c, t)
			var q0: Dictionary = P[i - 1]
			var A := plant(q0, k, c, q0.u)
			var Z := plant(q, k, c, q.d)
			var s := (t - float(q0.u)) / (float(q.d) - float(q0.u))
			var es := s * s * (3.0 - 2.0 * s)
			var o := (A[0] as Vector3).lerp(Z[0], es)
			var dist: float = (A[0] as Vector3).distance_to(Z[0])
			o.z += lerpf(0.055, 0.100, clampf(dist / 0.7, 0.0, 1.0)) * pow(sin(PI * s), 1.4)
			var pit := lerpf(A[2], Z[2], R.ss(0.25, 0.95, s)) + 0.20 * sin(PI * R.ss(0.05, 1.0, s)) * (1.0 if float(A[2]) < 0.0 else 0.0)
			o.z = maxf(o.z, maxf(0.135 * sin(-pit), 0.11 * sin(pit)) + 0.001 * sin(PI * s))
			return [o, lerp_angle(A[1], Z[1], es), pit, "", null, lerpf(A[5], Z[5], R.ss(0.35, 0.95, s)), s, (((Z[0] as Vector3) - (A[0] as Vector3)) * Vector3(1, 1, 0)).normalized()]
	return plant(P[-1], k, c, t)
