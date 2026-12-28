extends RefCounted
## Three soldiers in the open. The squad comes up behind them in an arc, splits without a sign and goes round both ways, crouched and fast; whoever is not running holds
## its muzzle at the men's feet, so no gun ever crosses a friend. The ring closes on places picked so that no bore line, carried on through its man, comes within 1.6 m of a friend.
## At SNAP six muzzles come up onto six chests in the same instant; one step in together; one burst. One-shot. ground() only pans the picture.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const Q = preload("squad_patrol.gd")
const V = preload("../victims.gd")
const W = preload("squad_wedge.gd")
const LEN := 7.4
const SNAP := 5.12
const STEP := 5.42
const FIRE := 5.92
const Z := Vector3(0, 0, 1)

static var acts: Array = []
static var rounds: Array = []
static var fall: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: encircle", "len": LEN, "loop": false, "cw": 126, "ch": 80, "px": 0.5, "py": 0.60}

static func ground(t: float) -> Vector2:
	return Vector2(lerpf(-1.55, 0.0, R.ss(2.6, 5.1, t)), 0)

## st = start [degrees, radius] round the men; mv = [from, to, degrees, radius, steps, first foot]; man = whom it takes; kn = kneels at first
static func cast() -> Array:
	return [
		{"st": [226.0, 5.35], "mv": [[0.38, 1.62, 266.0, 4.35, 5, "l", [0.10, 0.45, 0.30], 1.2, "r"], [2.46, 3.80, 361.9, 4.0, 7, "l", [0.10, 0.30, 0.30], 1.2, "r"]], "man": 1, "d": 0.00},
		{"st": [208.0, 5.75], "mv": [[1.58, 2.50, 233.0, 4.55, 4, "l", [0.10, 0.30, 0.30]], [3.54, 4.72, 294.6, 4.0, 5, "l", [0.10, 0.30, 0.30], 1.2, "l"]], "man": 2, "d": 0.03},
		{"st": [190.5, 4.80], "mv": [[3.62, 4.72, 243.7, 4.0, 5, "l", [0.10, 0.30, 0.30], 1.2, "r"]], "man": 0, "d": 0.05, "kn": 1},
		{"st": [173.5, 6.10], "mv": [[3.90, 4.90, 173.1, 4.0, 2, "r", [-0.08, 0.30, 0.30]]], "man": 1, "d": 0.02, "kn": 1},
		{"st": [156.5, 5.10], "mv": [[1.66, 2.54, 128.2, 4.0, 3, "l", [-0.08, 0.30, 0.30], 0.7, "r"]], "man": 2, "d": 0.04},
		{"st": [137.0, 5.45], "mv": [[0.46, 1.70, 102.0, 4.35, 5, "l", [-0.08, 0.30, 0.30]], [2.50, 3.76, 51.3, 4.0, 5, "l", [-0.08, 0.30, 0.45]]], "man": 0, "d": 0.01}]

static func on(deg: float, r: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r

static func setup() -> void:
	if not acts.is_empty():
		return
	for i in 6:
		acts.append(make(cast()[i], i))
	for n in 3:
		if n == 1:      # where each man ends up lying: the muzzles follow them down
			for j in 3:
				fall.append(W.drop(man(j, FIRE + 0.05), MEN[j][3], 0.22))
			for j in acts.size():
				var p: Vector3 = fall[cast()[j].man].at
				acts[j].bs[2].at = Vector3(p.x, p.y, 0.25)
		W.lay_all(acts, one)
	rounds = W.shotlist(acts, one)

static func make(q: Dictionary, i: int) -> Dictionary:
	var a: float = q.st[0]
	var r: float = q.st[1]
	var c := {"seed": i * 2.3 + 0.7, "hu": 1.0, "go": [], "h": [[-1.0, deg_to_rad(a - 180.0)]], "w": [[-1.0, 1.0]], "lo": [[0.0, 0.0]], "look": [[-1.0, 0.0]], "lk": [[0.0, -0.10]], "ay0": [], "dip": [[-1.0, 0.0]], "inw": 1.0 if i < 3 else -1.0, "k": [[-1.0, 0.0]]}
	var hd := deg_to_rad(a - 180.0)
	var rest := -1.0
	if q.has("kn"):
		var k0: float = q.mv[0][0]
		c["k"] = [[-1.0, 1.0], [k0 - 0.42, 1.0], [k0 - 0.04, 0.0]]
	for m: Array in q.mv:
		var P: Array = []
		var n := 7
		for j in n + 1:
			var e := j / float(n)
			P.append(on(lerpf(a, m[2], e), lerpf(r, m[3], R.ss(0.0, 0.8, e))))
		var g := {"a": m[0], "b": m[1], "n": m[4], "ft": m[5], "ra": 0.36, "rb": 0.40, "pts": P}
		c.go.append(g)
		var probe := Q.compile({"go": [g.duplicate()]})
		# hips along the run, back to the men as it brakes; eyes on them all the way
		var t0: float = m[0]
		var t1: float = m[1]
		var e3: Array = m[6] if m.size() > 6 else [-0.06, 0.30, 0.40]      # hips: start to turn, on the way, start to turn back
		c.h.append([t0 + float(e3[0]), hd])
		var t := t0 + float(e3[0]) + float(e3[1])
		while t < t1 - float(e3[2]):
			var v := Q.pos(probe, t + 0.05) - Q.pos(probe, t - 0.05)
			hd += wrapf(v.angle() - hd, -PI, PI)
			c.h.append([t, hd])
			t += 0.12
		hd += wrapf(deg_to_rad(float(m[2]) - 180.0) - hd, -PI, PI)
		if m.size() > 7:      # short of the turn when it stops; two quick steps finish it
			var back := signf(hd - float(c.h[-1][1])) * float(m[7])
			c.h.append_array([[t1 - 0.02, hd - back], [t1 + 0.04, hd - back], [t1 + 0.34, hd]])
			c["ex"] = c.get("ex", []) + [[t1 + 0.03, t1 + 0.19, m[8]], [t1 + 0.20, t1 + 0.36, "r" if m[8] == "l" else "l"]]
		else:
			c.h.append([t1 - 0.02, hd])
		c.w.append_array([[t0 - 0.04, 1.0], [t0 + 0.26, 0.0], [t1 - 0.40, 0.0], [t1 - 0.06, 1.0]])
		c.ay0.append([rest, t0 - 0.02, 0.0, -0.27])
		rest = t1 - 0.30
		var up: float = t1 + (0.24 if m.size() > 7 else 0.02)      # the muzzle sweeps round low and comes up when it is past everybody
		c.dip.append_array([[t1 - 0.55, 0.0], [t1 - 0.34, 0.45], [up - 0.10, 0.45], [up + 0.10, 0.0]])
		a = m[2]
		r = m[3]
	c.ay0.append([rest, SNAP - 0.16, 0.0, -0.27])
	c.go.append({"a": STEP, "b": STEP + 0.40, "n": 2, "ft": "l", "ra": 0.14, "rb": 0.18, "pts": [on(a, r), on(a, r - 0.58)]})
	var d: float = q.d
	var man: Vector3 = Vector3(MEN[q.man][0].x, MEN[q.man][0].y, 1.18)
	W.arm(c, [[SNAP, 0, man, 0.10], [FIRE + d, 3, man], [FIRE + 0.95 + d, 0, Vector3(man.x, man.y, 0.35), 0.55]])
	c["look"] = [[-1.0, 0.0]]
	return Q.compile(c)

static func one(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	if not c.has("eyes"):
		c["eyes"] = true
	var P := Q.pos(c, t)
	var k: Array = c["look"]      # head on the men while it runs: as far round as a neck goes
	k[0][1] = clampf(wrapf((-P).angle() - Q.key(c, "h", t), -PI, PI), -1.15, 1.15)
	var d := Q.actor(c, t)
	W.runcarry(d, c, t, 0.45 * float(c.inw))
	# the instant: everybody sinks into the gun together
	var s: float = R.curve([[SNAP - 0.13, 0.0], [SNAP, 1.0, "i"], [SNAP + 0.10, 0.8], [LEN, 0.8]], t)
	if s > 0.0:
		d.pel = (d.pel as Vector3) + Vector3(0.012, 0, -0.055) * s
		d.cpitch = float(d.cpitch) - 0.05 * s
		d.hpitch = float(d.hpitch) - 0.02 * s
		Q.legs(d)
		R.sight(d, d.rd, 0.016 * Q.kicks(c.shots, t, 0.040))
	return d

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in acts.size():
		var d := one(i, t)
		d.root = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (d.root as Transform3D)
		o.append(d)
	return o

# ================================================================ the men: place, first yaw, [from, to, yaw, 1 = gun up], push when hit
const MEN := [
	[Vector2(-0.67, 0.39), 0.95, [[1.35, 2.00, 1.75, 1], [3.05, 3.70, 0.95, 1], [5.35, 5.88, 1.65, 1]], Vector3(-1.5, 0.7, 0.2)],
	[Vector2(0.01, -0.65), -0.75, [[1.15, 1.80, -1.55, 1], [2.95, 3.60, -0.80, 1], [4.15, 4.75, -1.60, 1]], Vector3(0.3, -1.9, 0.2)],
	[Vector2(0.62, 0.29), 0.10, [[1.85, 2.45, 0.80, 1], [3.10, 3.70, 0.25, 1], [4.40, 4.95, -0.35, 1]], Vector3(1.9, 0.3, 0.2)]]

static func foe(i: int, t: float) -> Dictionary:
	return man(i, t) if t < FIRE + 0.05 or fall.is_empty() else W.fallen(fall[i], t - FIRE - 0.05)

static func man(i: int, t: float) -> Dictionary:
	return turner(MEN[i], t, i)

## A man who turns on his feet: m = [place, first yaw, [[from, to, yaw, 1 = gun up, new place?]..]]; every turn is two steps, each foot stays where it is until its own.
static func turner(m: Array, t: float, i := 0) -> Dictionary:
	var at: Vector2 = m[0]
	var fat := {"l": at, "r": at}
	var p0 := at
	var y0: float = m[1]
	var a := V.stand()
	var up := 0.0
	var yaw := y0
	var fy := {"l": y0, "r": y0}
	var fw := {"l": 0.0, "r": 0.0}
	var lift := {"l": 0.0, "r": 0.0}
	for q: Array in m[2]:
		var L: float = q[1] - float(q[0])
		var turn: float = float(q[2]) - y0
		yaw += turn * R.ss(q[0], q[1], t)
		up = maxf(up, R.ss(float(q[0]) - 0.10, float(q[0]) + 0.42, t))
		var k0 := "l" if turn < 0.0 else "r"
		for k: String in ["l", "r"]:
			var s0: float = float(q[0]) + (0.02 if k == k0 else L * 0.52)
			var e := R.ss(s0, s0 + L * 0.46, t)
			fy[k] += turn * e
			fw[k] = maxf(fw[k], e)
			lift[k] += 0.09 * sin(PI * e)
			if q.size() > 4:
				fat[k] = (fat[k] as Vector2) + ((q[4] as Vector2) - p0) * e
		if q.size() > 4:
			at += ((q[4] as Vector2) - p0) * R.ss(q[0], q[1], t)
			p0 = q[4]
		y0 = q[2]
	var b := V.aim()
	var br := sin(t * 5.1 + i * 2.0)
	var o := R.mix(a, b, up)
	var X := V.place(yaw, Vector3(at.x, at.y, 0))
	o.root = X
	for k: String in ["l", "r"]:
		var s: Vector3 = (a["f" + k] as Vector3).lerp(b["f" + k], fw[k])
		var w := V.place(fy[k], Vector3(fat[k].x, fat[k].y, 0)) * (s + Vector3(0, 0, lift[k]))
		o["f" + k] = X.affine_inverse() * w
		o["f" + k + "yaw"] = float(fy[k]) - yaw + lerpf(a["f" + k + "yaw"], b["f" + k + "yaw"], fw[k])
	# he hears more than he sees: the head goes first and darts
	var ahead := yaw
	y0 = m[1]
	ahead = y0
	for q: Array in m[2]:
		ahead += (float(q[2]) - y0) * R.ss(float(q[0]) - 0.30, float(q[0]) + 0.10, t)
		y0 = q[2]
	var hy := clampf(ahead - yaw, -0.9, 0.9) + 0.5 * sin(t * 1.3 + i * 2.1) * (1.0 - up)
	o.hyaw = float(o.hyaw) + hy * lerpf(1.0, 0.7, up)
	o.cyaw = float(o.cyaw) + hy * 0.30
	o.cpitch = float(o.cpitch) + 0.008 * br
	o.pel = (o.pel as Vector3) + Vector3(0, 0, 0.004 * br)
	o.rp = (o.rp as Vector3) + Vector3(0, 0, 0.004 * br)
	return o

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	for i in 3:
		V.build(S, T, foe(i, t))
		var p: Vector2 = MEN[i][0]
		V.hurt(S, T, Vector3(p.x, p.y, 1.22), MEN[i][3], t - FIRE - 0.05, 1.0, 3 + i * 4)
		V.thud(S, fall[i].at, t - FIRE - 0.05 - float(fall[i].land), 0.18)
	shift(S, first, t)

static func shift(S: Array, first: int, t: float) -> void:
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	W.draw(S, T, t, rounds)
	W.feet(S, t, acts)
	shift(S, first, t)
