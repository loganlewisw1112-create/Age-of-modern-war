extends RefCounted
## Blackline animation rig: everything a clip file needs. See CLIP_GUIDE.md. Axes: x forward, y RIGHT, z up, metres, radians.
const M = preload("res://tools/art/g7_cn_mesh.gd")
const B = preload("blackline_model.gd")

const NEUTRAL := {"pel": Vector3(0, 0, 1.10), "pyaw": 0.0, "ppitch": 0.0, "proll": 0.0, "cyaw": 0.0, "cpitch": 0.0, "croll": 0.0,
	"hyaw": 0.0, "hpitch": 0.0, "hroll": 0.0, "hoff": Vector3.ZERO,
	"fl": Vector3(0.05, -0.14, 0), "fr": Vector3(-0.05, 0.14, 0), "flyaw": -0.1, "fryaw": 0.15, "flpitch": 0.0, "frpitch": 0.0,
	"rp": Vector3(0.205, 0.165, 1.56), "rd": Vector3(0.42, -0.62, -0.66), "ru": Vector3(0.35, -0.55, 0.75), "lgrip": 0.60,
	"polel": Vector3(-0.2, -0.6, -1.0), "poler": Vector3(-0.4, 0.7, -0.8), "mags": [true, true], "lit": 1.0,
	"rh": "rifle", "lh": "rifle", "rifle": true}

static func ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

static func full(p: Dictionary) -> Dictionary:
	return p.merged(NEUTRAL)

## Blend two poses (missing keys = neutral). Numbers, vectors, items and hands blend; other keys switch at w = 0.5.
static func mix(a0: Dictionary, b0: Dictionary, w: float) -> Dictionary:
	var a := full(a0)
	var b := full(b0)
	var o := {}
	for k in b.merged(a):
		var x = a.get(k)
		var y = b.get(k)
		if k in ["lh", "rh"]:
			o[k] = x if typeof(x) == typeof(y) and typeof(x) == TYPE_STRING and x == y else (x if w <= 0.0 else (y if w >= 1.0 else [x, y, w]))
		elif x == null or y == null or typeof(x) != typeof(y):
			o[k] = x if w < 0.5 else y
			if o[k] == null:
				o.erase(k)
		elif k in ["rd", "ru"]:
			o[k] = _dir(x, y, w)
		elif x is float or x is Vector3:
			o[k] = lerp(x, y, w)
		elif x is Transform3D:
			o[k] = (x as Transform3D).interpolate_with(y, w)
		elif x is Basis:
			o[k] = (x as Basis).slerp(y, w)
		elif x is Dictionary and x.has("p"):
			o[k] = mix_item(x, y, w)
		else:
			o[k] = x if w < 0.5 else y
	return o

static func _dir(a: Vector3, b: Vector3, w: float) -> Vector3:
	var u := a.normalized()
	var v := b.normalized()
	if absf(u.dot(v)) > 0.9995:
		return u.lerp(v, w)
	return u.slerp(v, w)

## Key poses: keys = [[time, pose, ease?], ...]; ease "s" smooth (default), "l" linear, "i" ease in (accelerate), "o" ease out (brake) INTO that key.
static func keys(ks: Array, t: float) -> Dictionary:
	if t <= float(ks[0][0]):
		return full(ks[0][1])
	for i in range(1, ks.size()):
		if t <= float(ks[i][0]):
			var s := (t - float(ks[i - 1][0])) / (float(ks[i][0]) - float(ks[i - 1][0]))
			return mix(ks[i - 1][1], ks[i][1], ease_(s, ks[i][2] if ks[i].size() > 2 else "s"))
	return full(ks[-1][1])

## The same for one number or Vector3: ks = [[time, value, ease?], ...]
static func curve(ks: Array, t: float):
	if t <= float(ks[0][0]):
		return ks[0][1]
	for i in range(1, ks.size()):
		if t <= float(ks[i][0]):
			var s := (t - float(ks[i - 1][0])) / (float(ks[i][0]) - float(ks[i - 1][0]))
			return lerp(ks[i - 1][1], ks[i][1], ease_(s, ks[i][2] if ks[i].size() > 2 else "s"))
	return ks[-1][1]

static func ease_(s: float, e: String) -> float:
	match e:
		"l": return s
		"i": return s * s
		"o": return 1.0 - (1.0 - s) * (1.0 - s)
	return s * s * (3.0 - 2.0 * s)

# ---------------------------------------------------------------- frames
static func _T() -> Dictionary:
	return M.pose(Vector2.ZERO, 0.0)

static func fwd(yaw: float, pitch: float) -> Vector3:
	return Vector3(cos(yaw) * cos(pitch), sin(yaw) * cos(pitch), sin(pitch))

static func _bf(T: Dictionary, o: Vector3, p: Dictionary, k: String) -> Dictionary:   # pB / cB / hB: Basis(forward, right, up) replaces the angles
	if p.has(k + "B"):
		var b: Basis = p[k + "B"]
		return B.fx(T, o, b.x, b.z)
	var d := fwd(p[k + "yaw"], p[k + "pitch"])
	return B.fx(T, o, d, Vector3(0, 0, 1) + Vector3(-d.y, d.x, 0) * -float(p[k + "roll"]))

static func _foot(p: Dictionary, k: String) -> Array:   # [sole point, forward, up]
	if p.has("f" + k + "B"):
		var b: Basis = p["f" + k + "B"]
		return [p["f" + k], b.x, b.z]
	var y: float = p["f" + k + "yaw"]
	var q: float = p["f" + k + "pitch"]
	return [p["f" + k], fwd(y, q), Vector3(-cos(y) * sin(q), -sin(y) * sin(q), cos(q))]

## Every frame of a pose without drawing: pelvis, chest, head, rifle, thigh_l/r, shin_l/r, knee_l/r (points), ankle_l/r, hip_l/r, shoulder_l/r.
static func frames(p0: Dictionary, T := {}) -> Dictionary:
	var p := full(p0)
	if T.is_empty():
		T = _T()
	var o := {}
	o.pelvis = _bf(T, p.pel, p, "p")
	o.chest = _bf(T, B.bp(o.pelvis, Vector3(0, 0, 0.265)), p, "c")
	o.head = _bf(T, B.bp(o.chest, Vector3(0.018, 0, 0.482)) + (p.hoff as Vector3), p, "h")
	o.rifle = B.fx(T, p.rp, p.rd, p.ru)
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var f := _foot(p, k)
		var hip: Vector3 = B.bp(o.pelvis, Vector3(0, s * 0.125, 0))
		var kd: Vector3 = p["k" + k] if p.has("k" + k) else ((f[1] as Vector3) * Vector3(1, 1, 0)).normalized() * 0.65 + B.bd(o.pelvis, Vector3(1, 0, 0)) * 0.35
		var ank: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * B.ANK
		var r: Array = B.ik(hip, ank, B.TH, B.SH, kd)
		o["hip_" + k] = hip
		o["knee_" + k] = r[0]
		o["ankle_" + k] = r[1]
		o["ankle_goal_" + k] = ank
		o["kd_" + k] = kd
		o["thigh_" + k] = B.fz(T, r[0], hip - r[0], kd)
		o["shin_" + k] = B.fz(T, r[1], r[0] - r[1], kd)
		o["shoulder_" + k] = B.bp(o.chest, Vector3(-0.005, s * 0.222, 0.300))
	return o

## Red eye (body space) for a pose.
static func eye(p: Dictionary) -> Vector3:
	return B.bp(frames(p).head, Vector3(0.112, -0.032, 0.041))

## Put the rifle in front of the eye along direction rd: the approved head-in-the-gun aim. back = extra recoil travel (m).
static func sight(p: Dictionary, rd: Vector3, back := 0.0, ru := Vector3(0, 0, 1)) -> Dictionary:
	var d := rd.normalized()
	var z := (ru - d * ru.dot(d)).normalized()
	p["rd"] = d
	p["ru"] = ru
	p["rp"] = eye(p) - d * (0.262 + back) - z * 0.097
	return p

# ---------------------------------------------------------------- the two shared stances every standing clip starts and ends in
## COMBAT: planted, low, head in the gun, aimed along yaw ay (rad). Exactly this at ay = 0 when a clip says "combat".
static func combat(ay := 0.0, recoil := 0.0) -> Dictionary:
	var z := Vector3(0, 0, 1)
	var p := {"pel": Vector3(-0.055, 0, 0.945), "pyaw": 0.24 + 0.38 * ay, "ppitch": -0.16, "cyaw": 0.36 + ay, "cpitch": -0.46,
		"hyaw": ay + 0.02, "hpitch": -0.20, "hroll": 0.16, "hoff": Vector3(0.045, 0.060, -0.062).rotated(z, ay),
		"fl": Vector3(0.27, -0.12, 0), "fr": Vector3(-0.31, 0.15, 0), "flyaw": -0.04, "fryaw": 0.55, "lgrip": 0.63, "cl": "flat", "cr": "flat",
		"polel": Vector3(0.15, -0.30, -1.0).rotated(z, ay), "poler": Vector3(-0.25, 0.42, -1.0).rotated(z, ay)}
	return sight(p, Vector3(cos(ay), sin(ay), 0), recoil)

## READY: upright low ready, rifle across the body, muzzle down past the left hip. For patrol and calm clips.
static func ready() -> Dictionary:
	return full({"pel": Vector3(0, 0, 1.115), "cyaw": 0.12, "cpitch": -0.05, "hyaw": -0.10, "hpitch": -0.10,
		"fl": Vector3(0.09, -0.175, 0), "fr": Vector3(-0.09, 0.175, 0), "flyaw": -0.22, "fryaw": 0.30, "cl": "flat", "cr": "flat",
		"rp": Vector3(0.175, 0.165, 1.590), "lgrip": 0.56, "polel": Vector3(-0.35, -1, -0.5), "poler": Vector3(-0.6, 0.9, -0.5)})

# ---------------------------------------------------------------- things it holds. An item is {"p": origin, "x": forward axis, "z": up axis}
static func item(p: Vector3, x: Vector3, z: Vector3) -> Dictionary:
	return {"p": p, "x": x, "z": z}

static func mix_item(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var o := a.duplicate() if w < 0.5 else b.duplicate()
	o.p = (a.p as Vector3).lerp(b.p, w)
	o.x = _dir(a.x, b.x, w)
	o.z = _dir(a.z, b.z, w)
	for k in ["hot", "curl"]:
		if a.has(k) or b.has(k):
			o[k] = lerpf(a.get(k, 0.0), b.get(k, 0.0), w)
	return o

static func _in(F: Dictionary, p: Vector3, x: Vector3, z: Vector3) -> Dictionary:
	return item(B.bp(F, p), B.bd(F, x), B.bd(F, z))

static func holstered(p: Dictionary) -> Dictionary:   # the pistol as it sits in the right thigh holster
	return _in(frames(p).thigh_r, Vector3(0, 0.118, 0.385), Vector3(0, 0, -1), Vector3(1, 0, 0))

static func sheathed(p: Dictionary) -> Dictionary:    # the knife as it sits in the left thigh sheath
	return _in(frames(p).thigh_l, Vector3(0, -0.106, 0.395), Vector3(0, 0, -1), Vector3(1, 0, 0))

static func magslot(p: Dictionary, i: int) -> Dictionary:   # magazine seated in the rifle: 0 rear, 1 front
	return _in(frames(p).rifle, Vector3(0.427 + i * 0.077, 0, -0.080), Vector3(1, 0, 0), Vector3(0, 0, 1))

static func pouch(p: Dictionary) -> Dictionary:       # spare magazine on the back of the left hip
	return _in(frames(p).pelvis, Vector3(-0.055, -0.150, 0.150), Vector3(1, 0, 0), Vector3(0, 0, 1))

## Where a hand goes: {"p": wrist, "x": toward the knuckles, "z": back of the hand, "curl": 0 open .. 1 fist}
static func grip(p: Dictionary, h, side: String, T := {}) -> Dictionary:
	if h is Array:
		return mix_item(grip(p, h[0], side, T), grip(p, h[1], side, T), h[2])
	if h is Dictionary:
		return h
	var F: Dictionary
	match String(h):
		"rifle":
			F = B.fx(_T(), p.rp, p.rd, p.ru)
			if side == "r":
				return _g(F, Vector3(0.195, 0.040, -0.105), Vector3(0.95, 0, -0.12), Vector3(0, 1, 0), 0.95)
			return _g(F, Vector3(float(p.lgrip) - 0.060, -0.030, -0.098), Vector3(0.75, 0.65, 0.1), Vector3(0, 0, -1), 0.85)
		"pistol":
			F = _itf(p.pistol if p.has("pistol") else holstered(p))
			if side == "r":
				return _g(F, Vector3(-0.098, 0.036, -0.052), Vector3(0.95, 0, -0.12), Vector3(0, 1, 0), 0.95)
			return _g(F, Vector3(-0.080, -0.052, -0.066), Vector3(0.92, 0.30, -0.05), Vector3(0.2, -1, 0), 0.85)
		"knife":
			F = _itf(p.knife if p.has("knife") else sheathed(p))
			var s := 1.0 if side == "r" else -1.0
			return _g(F, Vector3(-0.085, s * 0.026, 0.062), Vector3(0.30, 0, -0.95), Vector3(0, s, 0), 1.0)
		"mag":   # p.mag = the loose magazine in hand
			F = _itf(p.mag)
			var s := 1.0 if side == "r" else -1.0
			return _g(F, Vector3(-0.075, s * 0.034, -0.120), Vector3(1, 0, 0.1), Vector3(0, s, 0), 0.75)
	return grip(p, "rifle", side, T)

static func _g(F: Dictionary, w: Vector3, x: Vector3, z: Vector3, c: float) -> Dictionary:
	return {"p": B.bp(F, w), "x": B.bd(F, x), "z": B.bd(F, z), "curl": c}

static func _itf(i: Dictionary, T := {}) -> Dictionary:
	return B.fx(_T() if T.is_empty() else T, i.p, i.x, i.z)

# ---------------------------------------------------------------- drawing one robot
## Groups for "xf" and "hide": pelvis belly chest head legl legr shinl shinr arml armr rifle mag pistol knife carry
static func build(S: Array, T: Dictionary, p0: Dictionary) -> void:
	var p := full(p0)
	B.rng.seed = 41
	B.lit = float(p.lit)
	var first := S.size()
	var g := {}
	var f := frames(p, T)
	var mark := func(nm: String, n0: int) -> void: g[nm] = [n0, S.size()]
	var n := S.size()
	B.pelvis(S, f.pelvis)
	mark.call("pelvis", n)
	n = S.size()
	B.abdomen(S, T, f.pelvis, f.chest)
	mark.call("belly", n)
	n = S.size()
	B.chest(S, f.chest)
	mark.call("chest", n)
	n = S.size()
	B.head(S, T, f.chest, f.head)
	mark.call("head", n)
	for s: float in [-1.0, 1.0]:
		var k := "l" if s < 0.0 else "r"
		var ft := _foot(p, k)
		n = S.size()
		B.leg(S, T, f["hip_" + k], f["ankle_goal_" + k], ft[1], ft[2], f["kd_" + k], s)
		mark.call("leg" + k, n)
		g["shin" + k] = [n + 1, S.size()]   # shin, knee, foot, hoses
	n = S.size()
	B.carry(S, f.thigh_r, f.thigh_l, not p.has("pistol") and p.get("holstered", true), not p.has("knife") and p.get("sheathed", true))
	mark.call("carry", n)
	if p.rifle:
		n = S.size()
		B.rifle(S, f.rifle, p.mags)
		mark.call("rifle", n)
	if p.has("pistol"):
		n = S.size()
		B.pistol(M.part(S, 6), _itf(p.pistol, T))
		mark.call("pistol", n)
	if p.has("knife"):
		n = S.size()
		B.knife(M.part(S, 6), _itf(p.knife, T), float(p.knife.get("hot", 0.0)))
		mark.call("knife", n)
	n = S.size()
	for it in ([p.mag] if p.has("mag") else []) + p.get("loose", []):
		B.magazine(M.part(S, 6), _itf(it, T), Vector3.ZERO, 0.0273)
	mark.call("mag", n)
	for s: float in [1.0, -1.0]:
		var k := "l" if s < 0.0 else "r"
		var h := grip(p, p[k + "h"], k, T)
		n = S.size()
		B.arm(S, T, f.chest, h.p, p["pole" + k], s, s < 0.0)
		var sh: Vector3 = f["shoulder_" + k]
		var w: Vector3 = B.ik(sh, h.p, B.UA, B.FA, p["pole" + k])[1]
		B.hand(S, B.fx(T, w, h.x, h.z), 1.0, float(h.get("curl", 0.9)))
		mark.call("arm" + k, n)
	for nm in p.get("xf", {}):
		if g.has(nm):
			_move(S, g[nm][0], g[nm][1], p.xf[nm])
	for nm in p.get("hide", []):
		if g.has(nm):
			for i in range(g[nm][0], g[nm][1]):
				S[i].f = []
				S[i].dec = []
	if p.has("root"):
		_move(S, first, S.size(), p.root)

static func _move(S: Array, a: int, b: int, X: Transform3D) -> void:
	for i in range(a, b):
		var pt: Dictionary = S[i]
		pt.sum = X.basis * (pt.sum as Vector3) + X.origin * float(pt.n)
		for fc in pt.f:
			fc.w = X * (fc.w as PackedVector3Array)
			fc.n = X.basis * (fc.n as Vector3)
			fc.c = X * (fc.c as Vector3)
		for d in pt.dec:
			for k in ["a", "b"]:
				if d.has(k):
					d[k] = X * (d[k] as Vector3)
			if d.has("w"):
				d.w = X * (d.w as PackedVector3Array)
			if d.n != Vector3.ZERO:
				d.n = X.basis * (d.n as Vector3)

## Rigid move for "root"/"xf": turn by angle a about axis ax through point c, then shift by o.
static func turn(ax: Vector3, a: float, c := Vector3.ZERO, o := Vector3.ZERO) -> Transform3D:
	var b := Basis(ax.normalized(), a)
	return Transform3D(b, c - b * c + o)

# ---------------------------------------------------------------- effects (drawn over the robot; all points in metres at time t)
static func flat(c: Color) -> Array:
	return [c, c, c, c, c, c]

static func puff(pt: Dictionary, c: Vector3, r: float, col: Color) -> void:   # soft round patch that always faces the camera; alpha < .98
	pt.dec.append({"k": "puff", "a": c, "r": r, "col": col, "n": Vector3.ZERO})

static func streak(pt: Dictionary, T: Dictionary, a: Vector3, b: Vector3, r := 0.011) -> void:   # red tracer
	M.cyl(pt, T, (a + b) * 0.5, b - a, r, a.distance_to(b) * 0.5, 5, flat(Color8(255, 58, 36)), {"edge": false})
	M.dline(pt, T, a.lerp(b, 0.39), b, Color8(255, 190, 160))

static func gshift(ground: Callable, t0: float, d: float) -> Vector3:   # how far a world-fixed thing has slid back since t0
	if not ground.is_valid():
		return Vector3.ZERO
	var g: Vector2 = ground.call(t0 + d) - ground.call(t0)
	return Vector3(-g.x, -g.y, 0)

## Everything a shot shows. shots = times; tracer = indices with a red streak; muzzle(t0) -> {"p","x","z","port","root"?}
## (use R.rifle_muzzle(pose) or R.pistol_muzzle(pose)). len > 0: the clip loops.
static func shots(S: Array, T: Dictionary, t: float, len: float, times: Array, tracer: Array, muzzle: Callable, ground := Callable()) -> void:
	var pt := M.part(S, 8)
	var brass := flat(Color8(196, 150, 70))
	brass[0] = Color8(120, 86, 40)
	brass[1] = Color8(150, 110, 52)
	for i in times.size():
		var d := t - float(times[i])
		if len > 0.0:
			d = fposmod(d, len)
		if d < 0.0 or d > 1.5:
			continue
		var m: Dictionary = muzzle.call(float(times[i]))
		var back := gshift(ground, float(times[i]), d)
		var mz: Vector3 = (m.p as Vector3) + back
		var rd: Vector3 = (m.x as Vector3).normalized()
		if tracer.has(i) and d < 0.095:
			var a := 0.12 + 46.0 * d
			streak(pt, T, mz + rd * a, mz + rd * (a + 1.15))
		if d < 0.03:
			puff(pt, mz + rd * 0.025, 0.034, Color(1.0, 0.34, 0.14, 0.42))
		if d < 0.42:
			var g := d / 0.42
			for j in 3:
				puff(pt, mz + rd * (0.05 + (0.10 + 0.09 * j) * sqrt(g)) + Vector3(0, 0.02 * (j - 1), 0.02 + 0.13 * g), 0.028 + (0.050 + 0.012 * j) * sqrt(g), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - g)))
		if d < 1.25:
			var h := float((i * 37) % 11) / 11.0
			var v0 := Vector3.ZERO
			if ground.is_valid():
				var gv: Vector2 = (ground.call(float(times[i]) + 0.01) - ground.call(float(times[i]) - 0.01)) / 0.02
				v0 = Vector3(gv.x, gv.y, 0)
			var side: Vector3 = (m.y as Vector3)
			var v := v0 + side * (1.35 + 0.5 * h) - Vector3(1, 0, 0) * (0.25 + 0.35 * h) + Vector3(0, 0, 1.25 + 0.45 * h)
			var c := bounce(m.port, v, d, 0.008, 0.42, 0.32, h * 6.0)
			M.cyl(pt, T, (c[0] as Vector3) + back, c[1], 0.0075, 0.026, 5, brass, {"edge": false})

static func rifle_muzzle(p: Dictionary) -> Dictionary:
	return _muz(p, B.fx(_T(), full(p).rp, full(p).rd, full(p).ru), Vector3(1.07, 0, -0.004), Vector3(0.40, 0.045, 0.012))

static func pistol_muzzle(p: Dictionary) -> Dictionary:
	return _muz(p, _itf(p.pistol), Vector3(0.155, 0, 0.022), Vector3(0.03, 0.02, 0.035))

static func _muz(p: Dictionary, F: Dictionary, a: Vector3, b: Vector3) -> Dictionary:
	var X: Transform3D = p.get("root", Transform3D.IDENTITY)
	return {"p": X * (B.bp(F, a) as Vector3), "x": X.basis * (B.bd(F, Vector3(1, 0, 0)) as Vector3), "y": X.basis * (B.bd(F, Vector3(0, 1, 0)) as Vector3), "port": X * (B.bp(F, b) as Vector3)}

## A thrown object after d seconds: [position, long axis]. Bounces twice on the ground, then lies still. rest = its half thickness.
static func bounce(c: Vector3, v: Vector3, d: float, rest := 0.01, drag := 0.45, spring := 0.3, seed := 0.0, spin0 := 26.0) -> Array:
	var spin := 0.0
	for hop in 3:
		var land := (v.z + sqrt(maxf(0.0, v.z * v.z + 2.0 * 9.81 * (c.z - rest)))) / 9.81
		if d < land or hop == 2:
			if hop == 2:
				c.z = rest
			else:
				c += v * d - Vector3(0, 0, 4.905 * d * d)
				spin += d * spin0 * (1.0 - hop * 0.46)
			break
		c += v * land
		c.z = rest
		spin += land * spin0 * (1.0 - hop * 0.46)
		v = Vector3(v.x * drag, v.y * drag, absf(v.z - 9.81 * land) * spring)
		d -= land
	return [c, Vector3(cos(spin + seed), sin(seed * 1.5), sin(spin) if c.z > rest + 0.012 else 0.0).normalized()]

## Dust kicked up from a ground point: age d s, size in metres, dir = where it drifts.
static func dust(S: Array, c: Vector3, d: float, size := 0.25, dir := Vector3.ZERO, life := 0.6) -> void:
	if d < 0.0 or d > life:
		return
	var pt := M.part(S, 8)
	var g := d / life
	for j in 6:
		var a := j * 2.399 + c.x * 9.0
		var o := Vector3(cos(a), sin(a), 0) * size * (0.25 + 0.75 * sqrt(g)) * (0.5 + 0.1 * j) + dir * sqrt(g) + Vector3(0, 0, size * (0.12 + 0.45 * g) * (0.5 + 0.12 * j))
		puff(pt, c + o, size * (0.22 + 0.40 * sqrt(g)), Color(0.62, 0.60, 0.52, 0.24 * (1.0 - g)))

## Smoke column / puff: age-driven, dark. col alpha is the strongest value.
static func smoke(S: Array, c: Vector3, t: float, size := 0.12, rate := 5.0, col := Color(0.42, 0.42, 0.43, 0.30), rise := 0.55, t0 := 0.0) -> void:
	var pt := M.part(S, 8)
	for j in 9:
		var born := (floorf((t - t0) * rate) - j) / rate + t0
		var a := t - born
		if born < t0 or a < 0.0 or a > 1.6:
			continue
		var h := fposmod(sin(born * 91.7) * 43758.5, 1.0)
		puff(pt, c + Vector3(0.10 * a * (h - 0.3), 0.10 * a * (0.5 - h), rise * a), size * (0.5 + 1.2 * a), Color(col.r, col.g, col.b, col.a * (1.0 - a / 1.6) * minf(1.0, a * 8.0)))

## A shower of red-hot sparks thrown from c at age d. n sparks, speed m/s, dir = main direction.
static func sparks(S: Array, T: Dictionary, c: Vector3, d: float, n := 10, speed := 2.6, dir := Vector3(0, 0, 1), life := 0.45, seed := 1) -> void:
	if d < 0.0 or d > life:
		return
	var pt := M.part(S, 8)
	for i in n:
		var h := fposmod(sin((i + seed * 17) * 12.9898) * 43758.5453, 1.0)
		var h2 := fposmod(sin((i + seed * 31) * 78.233) * 24634.6345, 1.0)
		if d > life * (0.45 + 0.55 * h2):
			continue
		var v := (dir.normalized() * 0.8 + Vector3(cos(h * TAU), sin(h * TAU), (h2 - 0.4) * 1.4) * 0.8) * speed * (0.45 + 0.75 * h2)
		var p := c + v * d - Vector3(0, 0, 4.905 * d * d)
		if p.z < 0.0:
			continue
		var q := c + v * maxf(0.0, d - 0.025) - Vector3(0, 0, 4.905 * maxf(0.0, d - 0.025) * maxf(0.0, d - 0.025))
		M.dline(pt, T, q, p, Color8(255, 190, 120) if d < life * 0.3 else Color8(255, 96, 40))

## Short hot flash.
static func flash(S: Array, c: Vector3, d: float, size := 0.5, life := 0.14) -> void:
	if d < 0.0 or d > life:
		return
	var pt := M.part(S, 8)
	var g := d / life
	puff(pt, c, size * (0.5 + 0.7 * g), Color(1.0, 0.36, 0.14, 0.55 * (1.0 - g)))
	puff(pt, c, size * (0.32 + 0.3 * g), Color(1.0, 0.72, 0.42, 0.75 * (1.0 - g)))
	puff(pt, c, size * 0.18 * (1.0 - g * 0.5), Color(1.0, 0.95, 0.84, 0.92 * (1.0 - g)))

# ---------------------------------------------------------------- preview scenery (drawn with a shadow, from props())
const CONCRETE := [Color8(58, 60, 58), Color8(82, 85, 82), Color8(106, 109, 105), Color8(130, 133, 128), Color8(150, 153, 147), Color8(176, 178, 170)]
const STEEL := [Color8(36, 40, 42), Color8(54, 60, 63), Color8(74, 81, 84), Color8(96, 104, 107), Color8(120, 128, 130), Color8(160, 168, 170)]

static func block(S: Array, T: Dictionary, c: Vector3, h: Vector3, rp := CONCRETE, bev := 0.03) -> void:   # box: centre, half sizes
	M.box(M.part(S, 0), T, c, h, rp, Vector3(bev, bev, bev))
