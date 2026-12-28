extends RefCounted
## Hides the body: backs away in a crouch, left fist in the drag handle of a limp man, rifle ready in the right hand, head checking the path behind and both sides. Loop, 0.9 m/s backwards.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const SPEED := 0.90
const CYC := 0.84
const LEN := 3.36
const DUTY := 0.62
const Z := Vector3(0, 0, 1)
# [time, head yaw, head pitch] and where the rifle looks [time, yaw, pitch]
const HEAD := [[0.0, 0.02, -0.12], [0.72, 0.0, -0.12], [0.98, 2.02, -0.10], [1.44, 1.96, -0.16], [1.72, -0.74, -0.08], [2.20, -0.80, -0.08], [2.42, 0.42, -0.10], [2.84, 0.46, -0.10], [3.06, 0.02, -0.12], [3.36, 0.02, -0.12]]
const GUN := [[0.0, 0.0, -0.10], [0.84, 0.0, -0.12], [1.10, 0.18, -0.30], [1.56, 0.14, -0.30], [1.86, -0.62, -0.12], [2.24, -0.66, -0.10], [2.54, 0.40, -0.12], [2.88, 0.42, -0.12], [3.14, 0.0, -0.10], [3.36, 0.0, -0.10]]

static func info() -> Dictionary:
	return {"title": "Dragging a body away", "len": LEN, "loop": true, "cw": 62, "ch": 38, "px": 0.38, "py": 0.70}

static func ground(t: float) -> Vector2:
	return Vector2(-SPEED * t, 0)

static func lp(t: float) -> float:
	return fposmod(t, LEN)

static func look(ks: Array, t: float) -> Vector2:
	var a: Array = []
	for k: Array in ks:
		a.append([k[0], Vector3(k[1], k[2], 0)])
	var v: Vector3 = trk(a, lp(t))
	return Vector2(v.x, v.y)

## Two heaves per cycle: the load jerks after each step, then slides.
static func tug(t: float) -> float:
	return sin(2.0 * TAU * (t / CYC - 0.16)) + 0.28 * sin(4.0 * TAU * (t / CYC - 0.13))

## Backward step, phase 0 = the ball of the foot touches down behind. [sole point, pitch, contact]
static func step(p: float, y: float) -> Array:
	const BALL := 0.135
	const HEEL := 0.11
	const X0 := -0.40
	if p < DUTY:
		var u := p / DUTY
		var gx := X0 + SPEED * CYC * p
		if u < 0.24:
			var b := -0.42 * (1.0 - R.ss(0.0, 0.24, u))
			return [Vector3(gx + BALL - cos(b) * BALL, y, -sin(b) * BALL), b, "ball"]
		var a := 0.30 * R.ss(0.74, 1.0, u)
		return [Vector3(gx - HEEL + cos(a) * HEEL, y, sin(a) * HEEL), a, "flat" if u < 0.74 else "heel"]
	var s := (p - DUTY) / (1.0 - DUTY)
	var q0: Vector3 = step(DUTY - 0.00001, y)[0]
	var q1: Vector3 = step(0.0, y)[0]
	var dv := SPEED * CYC * (1.0 - DUTY)
	var x := (2*s*s*s - 3*s*s + 1) * q0.x + (s*s*s - 2*s*s + s) * dv + (3*s*s - 2*s*s*s) * q1.x + (s*s*s - s*s) * dv
	return [Vector3(x, y + 0.03 * sin(PI * s) * signf(y), lerpf(q0.z, q1.z, R.ss(0.0, 1.0, s)) + 0.075 * pow(sin(PI * pow(s, 0.9)), 1.4)), lerpf(0.30, -0.42, R.ss(0.05, 0.85, s)), ""]

# ---------------------------------------------------------------- him: limp on his back, hung by one shoulder strap; everything below the fist lags behind it
const STRAP := Vector3(0.030, -0.095, 0.350)

static func jolt(t: float) -> float:          # his pelvis bumps over a stone once a loop, and rings
	var d := lp(t - 2.30)
	return exp(-7.0 * d) * sin(17.0 * d) * R.ss(0.0, 0.03, d)

static func strap(t: float) -> Vector3:
	return Vector3(0.592 - 0.020 * tug(t), -.172 + 0.016 * sin(TAU * (t / CYC - 0.10)), .49 + 0.014 * tug(t + 0.06) + 0.012 * sin(TAU * t / LEN))

static func him(t: float) -> Dictionary:
	t = lp(t)
	var h := strap(t)
	var lag := tug(t - 0.09)
	var lag2 := tug(t - 0.17)
	var j := jolt(t)
	var sway := sin(TAU * (t / CYC - 0.30))
	var pz := 0.118 + 0.030 * j
	var v := V.full({"rifle": false})
	var yaw := 0.07 * sway + 0.05 * sin(TAU * t / LEN + 1.0)
	var roll := -0.16 + 0.06 * sway + 0.05 * j
	v.pB = V._b3(Vector3(0.12, 0.4 * roll, 1.0), Vector3(-1.0, 0.6 * yaw, 0.12))
	var a := 0.6
	for i in 6:      # the chest leans exactly as far as the fist lifts it
		var cz := Vector3(-cos(a), sin(yaw) * cos(a), sin(a))
		v.cB = V._b3(Vector3(sin(a), roll, cos(a)), cz)
		var up: float = pz + ((v.pB as Basis) * Vector3(0, 0, V.SPINE)).z + ((v.cB as Basis) * STRAP).z
		a += (h.z - up) / 0.32
	v.pel = h - (v.cB as Basis) * STRAP - (v.pB as Basis) * Vector3(0, 0, V.SPINE)
	var nod := 0.10 * lag2 - 0.30 * j
	v.hB = V._b3(Vector3(-0.10, 0.66 + 0.10 * sway, 0.77), Vector3(-0.96, 0.10 + 0.10 * sway, -0.02 + nod))
	v.hoff = Vector3(0, 0.01, -0.012)
	for q: Array in [["l", -1.0, 0.835, 0.10, 0.0], ["r", 1.0, 0.800, 0.17, 0.35]]:
		var k: String = q[0]
		var s: float = q[1]
		var hip: Vector3 = (v.pel as Vector3) + (v.pB as Basis) * Vector3(0, s * V.HIPW, 0)
		var w := sin(TAU * (t / CYC - 0.42 - float(q[4])))
		var r: float = float(q[2]) - 0.008 * lag2
		var dy: float = s * float(q[3]) - 0.030 * w - 0.4 * yaw
		var an := hip + Vector3(sqrt(maxf(0.01, r * r - dy * dy)), dy, 0)
		an.z = 0.078 + 0.016 * maxf(0.0, -jolt(t - 0.05)) + 0.006 * maxf(0.0, lag2)
		var toe := s * (0.60 + 0.12 * w) + 0.10 * j
		v["f" + k + "B"] = V._b3(Vector3(0.42, toe, 0.80), Vector3(-0.90, 0.0, 0.42))
		v["f" + k] = an - (v["f" + k + "B"] as Basis).z * V.ANK
		v["k" + k] = Vector3(0, s * (0.25 + 0.5 * float(q[4])), 1.0)
		var sh: Vector3 = (v.pel as Vector3) + (v.pB as Basis) * Vector3(0, 0, V.SPINE) + (v.cB as Basis) * Vector3(-0.005, s * V.SHW, V.SHZ)
		var hy := s * (0.13 + 0.10 * float(q[4])) + 0.018 * w
		var hz := 0.045
		var L := 0.520 + 0.010 * lag
		var hp := Vector3(sh.x + sqrt(maxf(0.01, L * L - hy * hy - (sh.z - hz) * (sh.z - hz))), sh.y + hy, hz)
		v[k + "h"] = {"p": hp, "x": Vector3(0.95, 0.30 * s, -0.10), "z": Vector3(0.05, 0.35 * s, -0.93), "curl": 0.55}
		v["pole" + k] = Vector3(-0.2, s, -0.5)
	return v

# ---------------------------------------------------------------- Blackline
static func pose(t: float) -> Dictionary:
	t = lp(t)
	var ph := fposmod(t / CYC, 1.0)
	var fl := step(ph, -0.150)
	var fr := step(fposmod(ph + 0.5, 1.0), 0.160)
	var side := sin(TAU * (ph + 0.03))             # + while the left foot carries
	var g := tug(t + 0.05)
	var bob := cos(2.0 * TAU * (ph - 0.10))
	var hd := look(HEAD, t)
	var gn := look(GUN, t)
	var early := look(GUN, t + 0.10)
	var p := R.full({})
	p.pel = Vector3(-0.085 - 0.014 * g, -0.026 * side, .68 - 0.010 * bob)
	p.pyaw = 0.22 + 0.16 * early.x + 0.07 * cos(TAU * ph)
	p.ppitch = -0.42 + 0.02 * g
	p.proll = -0.06 + 0.035 * side
	p.cyaw = .45 + 0.24 * early.x
	p.cpitch = -1.05 + 0.030 * g
	p.croll = .32 - 0.012 * side
	p.hyaw = hd.x
	p.hpitch = hd.y + 0.012 * sin(TAU * t / CYC * 2.0)
	p.hroll = 0.05
	p.hoff = Vector3(0.02, 0.01, 0.01)
	p.fl = fl[0]
	p.fr = fr[0]
	p.flpitch = fl[1]
	p.frpitch = fr[1]
	p.flyaw = -0.16
	p.fryaw = 0.34
	p.cl = fl[2]
	p.cr = fr[2]
	p.kl = Vector3(1, -0.24, 0)
	p.kr = Vector3(1, 0.36, 0)
	# rifle: butt in the shoulder pocket, one hand, always a beat behind the eye
	var f := R.frames(p)
	p.rd = R.fwd(gn.x, gn.y + 0.010 * g)
	p.ru = Vector3(0, 0.10, 1)
	var sr: Vector3 = f.shoulder_r
	p.rp = sr + Vector3(0.075, 0.030, -0.018) + R.fwd(gn.x, 0) * 0.02
	p.poler = Vector3(-0.35, 0.85, -0.9)
	p.lh = grab(t)
	p.polel = Vector3(-0.45, -1.0, 0.1)
	return p

static func grab(t: float) -> Dictionary:      # fist closed on his shoulder strap
	return {"p": strap(t) + Vector3(-0.052, -0.020, 0.074), "x": Vector3(0.55, 0.18, -0.82), "z": Vector3(-0.72, -0.45, -0.52), "curl": 1.0}

static func world(t: float) -> Dictionary: return pose(t)

static func props(S: Array, T: Dictionary, t: float) -> void:
	if V.none():
		return
	var v := him(t)
	v.die = 1.0
	v.wet = [["chest", Vector3(0.145, -0.05, 0.24), Vector3(1, 0, 0), 0.050]]
	V.build(S, T, v)
	var f := V.frames(v)
	# scrape marks of the heels, and what he leaves behind; they lie still on the ground
	var pt := R.M.part(S, -1)
	var W := SPEED * LEN
	var gx := ground(t).x
	for q: Array in [[f.ankle_l, 0.020, 1.0, Color(0.20, 0.22, 0.17, 0.42)], [f.ankle_r, 0.020, 2.0, Color(0.20, 0.22, 0.17, 0.42)], [f.pelvis.pos, 0.055, 3.0, V.BLOOD if V.kind == "blood" else V.OIL]]:
		var smear: bool = float(q[2]) == 3.0
		if smear and V.kind == "soldier":
			continue
		var a: Vector3 = q[0]
		var last := Vector3.ZERO
		for i in 15:
			var x := a.x + 0.02 + i * 0.075
			var ph := TAU * (x + gx) / W
			var y := a.y + (0.020 * sin(ph * 4.0 + float(q[2])) + 0.012 * sin(ph * 7.0)) * minf(1.0, i * 0.35)
			var c := Vector3(x, y, 0.003)
			if i > 0:
				var u := (c - last).normalized()
				var n := Vector3(-u.y, u.x, 0) * float(q[1]) * (1.0 + 0.25 * sin(ph * 11.0))
				var col: Color = q[3]
				col.a = (0.62 if smear else col.a) * (1.0 - i / 15.0)
				R.M.dpoly(pt, T, [last - n, last + n, c + n, c - n], col, Z)
			last = c

static func effects(S: Array, _T: Dictionary, t: float) -> void:
	if V.none():
		return
	var pt := R.M.part(S, 8)
	for n in 12:      # thin dust off the heels; it stays behind
		var born := n * LEN / 12.0
		var age := lp(t - born)
		if age < 0.7:
			var f := V.frames(him(born))
			var g := age / 0.7
			for q in [f.ankle_l, f.ankle_r]:
				R.puff(pt, Vector3(q.x + 0.03 + SPEED * age, q.y + 0.03 * sin(n * 2.4), 0.03 + 0.08 * g), 0.035 + 0.08 * sqrt(g), Color(0.66, 0.63, 0.55, 0.12 * (1.0 - g)))

# ---------------------------------------------------------------- shared helpers (copied between the close-combat clips)
## Smooth track through keys [[time, value, "x"?], ...] without stopping at each key. "x" = arrive at full speed (an impact).
static func trk(ks: Array, t: float):
	var n := ks.size()
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[n - 1][0]):
		return ks[n - 1][1]
	var i := 0
	while t > float(ks[i + 1][0]):
		i += 1
	var h: float = float(ks[i + 1][0]) - float(ks[i][0])
	var s: float = (t - float(ks[i][0])) / h
	var hit: bool = ks[i + 1].size() > 2
	if ks[i][1] is Vector3:
		var o := Vector3.ZERO
		for c in 3:
			o[c] = _h(ks[i][1][c], ks[i + 1][1][c], _sl(ks, i, c) * h, (1.3 * (ks[i + 1][1][c] - ks[i][1][c])) if hit else _sl(ks, i + 1, c) * h, s)
		return o
	return _h(ks[i][1], ks[i + 1][1], _sl(ks, i, -1) * h, (1.3 * (float(ks[i + 1][1]) - float(ks[i][1]))) if hit else _sl(ks, i + 1, -1) * h, s)

static func _h(a: float, b: float, m0: float, m1: float, s: float) -> float:
	return a * (2 * s * s * s - 3 * s * s + 1) + m0 * (s * s * s - 2 * s * s + s) + b * (3 * s * s - 2 * s * s * s) + m1 * (s * s * s - s * s)

static func _sl(ks: Array, i: int, c: int) -> float:   # slope at key i; zero at the ends and at turning points, so nothing overshoots
	if i == 0 or i == ks.size() - 1:
		return 0.0
	var v: Array = []
	for j in [i - 1, i, i + 1]:
		v.append(float(ks[j][1]) if c < 0 else float(ks[j][1][c]))
	var h0 := float(ks[i][0]) - float(ks[i - 1][0])
	var h1 := float(ks[i + 1][0]) - float(ks[i][0])
	var d0: float = (v[1] - v[0]) / h0
	var d1: float = (v[2] - v[1]) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var a := 2.0 * h1 + h0
	var b := h1 + 2.0 * h0
	return (a + b) / (a / d0 + b / d1)

## Sole point of a foot that stands at flat point g, rolled about its ball (pitch < 0) or heel (pitch > 0).
static func roll_sole(g: Vector3, yaw0: float, yaw: float, b: float) -> Vector3:
	if b > 0.0:
		return g - R.fwd(yaw0, 0) * 0.11 + R.fwd(yaw, b) * 0.11
	return g + R.fwd(yaw0, 0) * 0.135 - R.fwd(yaw, b) * 0.135

## Steps. st = [[land, leave, flat point, yaw, lift of the step that follows], ...]; pit / yw = tracks of extra pitch and yaw. Returns [sole, yaw, pitch, contact].
static func foot(st: Array, pit: Array, yw: Array, t: float) -> Array:
	var b: float = trk(pit, t)
	var dy: float = trk(yw, t)
	for i in st.size():
		var q: Array = st[i]
		if t <= float(q[1]) or i == st.size() - 1:
			return [roll_sole(q[2], q[3], float(q[3]) + dy, b), float(q[3]) + dy, b, "flat" if absf(b) < 0.004 else ("ball" if b < 0.0 else "heel")]
		var n: Array = st[i + 1]
		if t < float(n[0]):
			var s := (t - float(q[1])) / (float(n[0]) - float(q[1]))
			var p0 := roll_sole(q[2], q[3], float(q[3]) + float(trk(yw, q[1])), trk(pit, q[1]))
			var p1 := roll_sole(n[2], n[3], float(n[3]) + float(trk(yw, n[0])), trk(pit, n[0]))
			var o := p0.lerp(p1, s * s * (3.0 - 2.0 * s))
			o.z += float(q[4]) * pow(sin(PI * s), 1.3)
			o.z = maxf(o.z, maxf(0.135 * sin(-b), 0.11 * sin(b)) + 0.002)
			return [o, lerpf(q[3], n[3], s * s * (3.0 - 2.0 * s)) + dy, b, ""]
	return []

static func put_foot(p: Dictionary, k: String, f: Array) -> void:
	p["f" + k] = f[0]
	p["f" + k + "yaw"] = f[1]
	p["f" + k + "pitch"] = f[2]
	p["c" + k] = f[3]

## Hips can never be further from a foot than the leg is long.
static func legs(p: Dictionary, reach := 1.012) -> void:
	for n in 4:
		var f := R.frames(p)
		for k in ["l", "r"]:
			var v: Vector3 = f["ankle_goal_" + k] - f["hip_" + k]
			if v.length() > reach:
				p.pel += v.normalized() * (v.length() - reach)

static func bas(F: Dictionary) -> Basis:
	return Basis(B.bd(F, Vector3(1, 0, 0)), B.bd(F, Vector3(0, 1, 0)), B.bd(F, Vector3(0, 0, 1)))

## Hold the rifle by its grip: wrist of the right hand at h, bore x, top z.
static func gun(p: Dictionary, h: Vector3, x: Vector3, z: Vector3) -> void:
	x = x.normalized()
	z = (z - x * z.dot(x)).normalized()
	p["rd"] = x
	p["ru"] = z
	p["rp"] = h - x * 0.195 - z.cross(x) * 0.040 + z * 0.105

## The rifle never leaves the reach of the hands that hold it.
static func reach(p: Dictionary, mx := 0.598) -> void:
	for n in 6:
		var f := R.frames(p)
		for k in ["r", "l"]:
			if p.get(k + "h", "rifle") is String and p.get(k + "h", "rifle") == "rifle":
				var h: Dictionary = R.grip(p, "rifle", k)
				var v: Vector3 = f["shoulder_" + k] - h.p
				if v.length() > mx:
					p.rp += v.normalized() * (v.length() - mx)

const FL := Vector3(0.27, -0.12, 0)     # combat feet
const FR := Vector3(-0.31, 0.15, 0)

## Smooth orientation track: ks = [[time, forward, up], ...] -> Basis(forward, right, up).
static func qt(ks: Array, t: float) -> Basis:
	var a: Array = []
	var b: Array = []
	var last := Quaternion.IDENTITY
	for k: Array in ks:
		var x: Vector3 = (k[1] as Vector3).normalized()
		var z: Vector3 = k[2]
		z = (z - x * z.dot(x)).normalized()
		var q := Basis(x, z.cross(x), z).get_rotation_quaternion()
		if not a.is_empty() and q.dot(last) < 0.0:
			q = -q
		last = q
		var hit: Array = ["x"] if k.size() > 3 else []
		a.append([k[0], Vector3(q.x, q.y, q.z)] + hit)
		b.append([k[0], q.w] + hit)
	var v: Vector3 = trk(a, t)
	return Basis(Quaternion(v.x, v.y, v.z, trk(b, t)).normalized())

## Soft dust without a hard rim: age d s, size metres, dir = drift.
static func haze(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6, a := 0.11) -> void:
	if d < 0.0 or d > life:
		return
	var pt := R.M.part(S, 8)
	var g := d / life
	for j in 6:
		var an := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(an), sin(an), 0) * size * (0.35 + 0.75 * sqrt(g)) * (0.5 + 0.12 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.12 + 0.45 * g) * (0.5 + 0.12 * j))
		R.puff(pt, c + o, size * (0.20 + 0.38 * sqrt(g)), Color(0.68, 0.65, 0.56, a * (1.0 - g)))



# ---------------------------------------------------------------- takedown helpers (copied between the takedown clips)
const CP := Vector3(0.24, -0.16, 0)     # R.combat(): yaw pitch roll of pelvis, chest, head; neck shift; hips
const CC := Vector3(0.36, -0.46, 0)
const CH := Vector3(0.02, -0.20, 0.16)
const CO := Vector3(0.045, 0.060, -0.062)
const PEL := Vector3(-0.055, 0, 0.945)

static func ypr(p: Dictionary, k: String, v: Vector3) -> void:
	p[k + "yaw"] = v.x
	p[k + "pitch"] = v.y
	p[k + "roll"] = v.z

## Everything placed in the world slides back by the ground already covered.
static func to_body(p: Dictionary, g: Vector2) -> Dictionary:
	var v := Vector3(g.x, g.y, 0)
	for k in ["pel", "fl", "fr", "rp"]:
		if p.has(k):
			p[k] -= v
	for k in ["lh", "rh", "knife", "pistol"]:
		if p.has(k) and p[k] is Dictionary:
			p[k] = p[k].duplicate()
			p[k].p -= v
	return p

static func local(F: Dictionary, p: Vector3, x: Vector3, z: Vector3, curl := 0.9) -> Dictionary:   # hand or item given in a frame
	return {"p": B.bp(F, p), "x": B.bd(F, x), "z": B.bd(F, z), "curl": curl}

static func elbow(p: Dictionary, k: String) -> Vector3:
	return B.ik(R.frames(p)["shoulder_" + k], R.grip(R.full(p), p.get(k + "h", "rifle"), k).p, B.UA, B.FA, p["pole" + k])[0]

## Rifle on its sling: w 0 = in front of the eye, 1 = flat across the back, muzzle down to the left. It swings round the right side.
static func stow(p: Dictionary, w: float) -> void:
	R.sight(p, Vector3(1, 0, 0))
	if w <= 0.0:
		return
	var F: Dictionary = R.frames(p).chest
	var C := bas(F)
	var o := B.bp(F, Vector3.ZERO)
	var up := (p.ru as Vector3)
	up = (up - (p.rd as Vector3) * up.dot(p.rd)).normalized()
	var x0: Vector3 = C.inverse() * (p.rd as Vector3)
	var z0: Vector3 = C.inverse() * up
	var b := qt([[0.0, x0, z0], [0.45, Vector3(0.10, 0.22, -1.0), Vector3(0.45, -0.9, 0)], [0.72, Vector3(-0.06, -0.06, -1.0), Vector3(-0.20, -1.0, 0)], [1.0, Vector3(0.0, -0.50, -0.86), Vector3(0.0, -0.86, 0.50)]], w)
	var q: Vector3 = trk([[0.0, C.inverse() * ((p.rp as Vector3) - o)], [0.45, Vector3(0.10, 0.375, 0.36)], [0.72, Vector3(-0.200, 0.345, 0.44)], [1.0, Vector3(-0.186, 0.200, 0.460)]], w)
	p["rp"] = o + C * q
	p["rd"] = C * b.x
	p["ru"] = C * b.z

## The sling strap, for props().
static func sling(S: Array, T: Dictionary, p: Dictionary, w: float) -> void:
	if w <= 0.02:
		return
	var f := R.frames(p, T)
	var q: Array = [B.bp(f.rifle, Vector3(0.05, 0.0, 0.036))]
	for c in [Vector3(-0.02, 0.092, 0.430), Vector3(0.120, 0.030, 0.345), Vector3(0.138, -0.075, 0.150), Vector3(0.030, -0.158, 0.080), Vector3(-0.115, -0.090, 0.060)]:
		q.append(B.bp(f.chest, c))
	q.append(B.bp(f.rifle, Vector3(0.62, 0.0, 0.045)))
	B.cable(R.M.part(S, 6), T, q, 0.0075)

## His slung weapon, fixed to his chest: from where he held it (w 0) to hanging down his front (w 1).
static func vgun(v: Dictionary, held: Transform3D, w: float, sw := 0.0) -> void:
	var F: Dictionary = V.frames(v).chest
	var h := Transform3D(Basis(Vector3(0.08 + sw, -0.42, -0.90).normalized(), Vector3.ZERO, Vector3.ZERO), Vector3(0.190, 0.130, 0.250))
	var x: Vector3 = R._dir(held.basis.x, h.basis.x, w)
	var z: Vector3 = R._dir(held.basis.z, Vector3(0.95, 0.10, 0.05), w)
	var X: Transform3D = (v.get("root", Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var a: Vector3 = B.bp(F, held.origin.lerp(h.origin, w))
	var d: Vector3 = B.bd(F, x)
	d.z = lerpf(d.z, minf(d.z, 0.06), R.ss(0.45, 0.25, a.z))       # on the ground it lies flat
	x = V.fb(F).inverse() * lift(a, d, 0.84, 0.035)
	v.rp = X * a
	v.rd = X.basis * (B.bd(F, x) as Vector3)
	v.ru = X.basis * (B.bd(F, z) as Vector3)

## Direction d turned up just enough that the far end of a stick of length n stays lo above the ground.
static func lift(a: Vector3, d: Vector3, n: float, lo: float) -> Vector3:
	d = d.normalized()
	var s := maxf(d.z, (lo - a.z) / n)
	if s <= d.z:
		return d
	var f := Vector3(d.x, d.y, 0)
	return f.normalized() * sqrt(maxf(0.0, 1.0 - s * s)) + Vector3(0, 0, s)

## Right hand on the grip when the rifle hangs at the right side (half way to the back).
static func flank(p: Dictionary) -> Dictionary:
	var q := R.full(p)
	stow(q, 0.45)
	return R.grip(q, "rifle", "r")

static func gun_local(v: Dictionary) -> Transform3D:     # his rifle in his chest frame
	var F := V.frames(v)
	var C := Transform3D(V.fb(F.chest), B.bp(F.chest, Vector3.ZERO))
	return C.affine_inverse() * V.gun_x(v)

## Smooth path of a hand or item through [[time, {"p","x","z","curl"?}, "x"?], ...].
static func path(ks: Array, t: float) -> Dictionary:
	if t <= float(ks[0][0]):
		return ks[0][1]
	if t >= float(ks[-1][0]):
		return ks[-1][1]
	var a: Array = []
	var b: Array = []
	var c: Array = []
	var h: Array = []
	for k: Array in ks:
		var e: Array = ["x"] if k.size() > 2 else []
		a.append([k[0], k[1].p] + e)
		b.append([k[0], k[1].x, k[1].z] + e)
		c.append([k[0], float(k[1].get("curl", 0.9))])
		h.append([k[0], float(k[1].get("hot", 0.0))])
	var q := qt(b, t)
	return {"p": trk(a, t), "x": q.x, "z": q.z, "curl": trk(c, t), "hot": trk(h, t)}

## A free hand never leaves the reach of its arm (the item it holds goes with it).
static var cut := {"l": 0.0, "r": 0.0}        # how far a free hand had to be pulled back into reach
static func tie(p: Dictionary, k: String, mx := 0.600) -> void:
	var f := R.frames(p)
	var h: Dictionary = R.grip(R.full(p), p[k + "h"], k)
	var v: Vector3 = f["shoulder_" + k] - h.p
	if v.length() <= mx:
		return
	v = v.normalized() * (v.length() - mx)
	cut[k] = v.length()
	if p[k + "h"] is String and p.has(p[k + "h"]):
		p[p[k + "h"]] = p[p[k + "h"]].duplicate()
		p[p[k + "h"]].p += v
	elif p[k + "h"] is Dictionary:
		p[k + "h"] = p[k + "h"].duplicate()
		p[k + "h"].p += v
