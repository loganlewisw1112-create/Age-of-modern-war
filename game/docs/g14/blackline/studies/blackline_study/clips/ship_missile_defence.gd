extends RefCounted
## Missile defence. The ship holds a hover over its team when it is locked from four sides one after the other: the roof launcher takes the first two out of the air, the left rear gun shreds the third,
## the fourth goes for a ripple of flares while the ship slips sideways, and bursts close: the hull is thrown over, scorched, a thruster coughs and catches again, and it settles back over the team, which never stopped covering its sectors.
## World metres, x forward, y RIGHT; ground() is the camera. Solid scenery is drawn in effects(), its shadow in props(), so the picture may be made in two layers.
const K = preload("../gunship_kit.gd")
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const FX = preload("../ship_fx.gd")
const M = R.M
const Q = K.Q
const Z := Vector3(0, 0, 1)
const LEN := 14.0
const CAM := [[0.0, -4.0, -4.0], [6.6, -4.0, -4.0], [8.8, -3.8, -4.8], [10.2, -3.8, -4.8], [12.8, -4.0, -4.1], [14.0, -4.0, -4.0]]
const NEAR := 8.02                # the last one bursts
const HURT := 2                   # rear right thruster

static func info() -> Dictionary:
	return {"title": "Dropship: missile defence", "len": LEN, "loop": false, "cw": 460, "ch": 300, "px": 0.5, "py": 0.71, "views": [0, 315], "K": 4}

static func ground(t: float) -> Vector2:
	var c := Q.ch(CAM, t)
	return Vector2(c[0], c[1])

# ================================================================ the attack: [launch, from, struck at (s after launch comes out of `kill`), kill time]
const IN := {"v0": 12.0, "acc": 26.0, "speed": 40.0, "size": 1.15, "smoke": 0.75, "enemy": true, "bow": 0.30}
const SHOT := [
	{"t": -0.70, "from": Vector3(118, 34, 1.5), "dir": Vector3(-0.90, -0.20, 0.42), "kill": 3.02, "at": Vector3(15.0, 4.0, 11.0)},
	{"t": 0.55, "from": Vector3(78, -92, 1.5), "dir": Vector3(-0.60, 0.62, 0.46), "kill": 4.12, "at": Vector3(8.0, -17.0, 10.5)},
	{"t": 1.85, "from": Vector3(-112, -56, 1.5), "dir": Vector3(0.80, 0.34, 0.55), "kill": 5.62, "at": Vector3(-19.8, -14.4, 7.8)},
	{"t": 4.55, "from": Vector3(-98, 84, 1.5), "dir": Vector3(0.74, -0.62, 0.36), "kill": NEAR}]
const INTER := [[0, 1], [1, 0]]      # which missile, roof tube
const FLARE := [6.92, 7.02, 7.12, 7.22, 7.32, 7.42, 7.52, 7.62, 7.72, 7.82, 7.92, 8.02, 8.30, 8.42]
const G_LEFT := [[4.62, 4], [5.02, 4], [5.38, 5]]
const G_RIGHT := []                # follows the fourth one, but its own thruster is in the way: that is what the flares are for

static func P() -> Dictionary:
	return FX.path("missile_defence", [[0.0, -4.2, -6.0, 6.5, 8], [3.0, -3.9, -5.8, 6.6, 10], [6.35, -4.2, -6.1, 6.7, 7], [8.85, -5.0, -12.4, 7.7, 3], [9.7, -5.1, -12.7, 7.5, 4], [12.3, -4.0, -6.6, 6.5, 9], [14.0, -3.9, -6.2, 6.5, 8]], LEN, {"mass": 0.34})

static func thrown(t: float) -> Array:      # [roll, nose, yaw, shove] of the hull after the near burst: a hard kick, then the slow weight of the ship swings back
	var d := t - NEAR
	if d <= 0.0:
		return [0.0, 0.0, 0.0, Vector3.ZERO]
	var a := 1.0 - exp(-d / 0.07) * (1.0 + d / 0.07)      # 30 m of ship: the blow needs a fifth of a second to show
	var sag := R.ss(0.10, 0.75, d) * (1.0 - R.ss(1.55, 2.75, d))      # the corner without thrust hangs
	return [a * (-0.140 * exp(-1.5 * d) * cos(d * 4.1) + 0.012 * exp(-4.0 * d) * sin(d * 19.0)) + 0.080 * sag, a * (-0.050 * exp(-1.7 * d) * cos(d * 3.4 + 0.3) + 0.005 * exp(-4.0 * d) * sin(d * 22.0)) + 0.050 * sag,
		-0.075 * a * exp(-0.9 * d) * sin(d * 2.4), Vector3(0.25, -0.75, 0.16) * a * exp(-1.0 * d) * sin(minf(d * 2.6, PI)) - Z * 0.55 * sag]

static func fire(t: float) -> float:      # how much thrust the hurt engine still gives
	var d := t - NEAR
	if d < 0.0:
		return 1.0
	return R.curve([[0.0, 1.0], [0.05, 0.25, "l"], [0.16, 0.65, "l"], [0.27, 0.08, "l"], [0.62, 0.04, "l"], [0.70, 0.55, "l"], [0.80, 0.10, "l"], [1.12, 0.05, "l"], [1.20, 0.75, "l"], [1.32, 0.22, "l"], [1.62, 0.18, "l"], [1.74, 1.25, "l"], [2.2, 1.05], [2.6, 1.0]], d)

static func base(t: float) -> Dictionary:
	var st := FX.fly(P(), t)
	var h := thrown(t)
	var X: Transform3D = st.X
	X = Transform3D(X.basis * Basis(Z, h[2]) * Basis(Vector3(0, 1, 0), -float(h[1])) * Basis(Vector3(1, 0, 0), h[0]), X.origin + (h[3] as Vector3))
	for q: Array in arms.get("fly", []):      # the roof launcher pushes down on the spine
		var d := t - float(q[0])
		if d > 0.0 and d < 1.2:
			X = X * Transform3D(Basis(Vector3(0, 1, 0), -0.006 * exp(-4.0 * d) * sin(d * 9.0)), -Z * 0.05 * exp(-4.0 * d) * sin(d * 9.0))
	var d0 := t - NEAR
	st["X"] = FX.shake(X, t, 1.8 * exp(-2.6 * d0) * R.ss(0.0, 0.10, d0) if d0 > 0.0 else 0.0)
	var pl: Array = st.plumes.duplicate()
	var f := fire(t)
	for i in 4:
		pl[i] = float(pl[i]) * f if i == HURT else minf(1.25, float(pl[i]) * (1.0 + (1.0 - f) * [0.28, 0.05, 0.0, 0.22][i]))
	st["plumes"] = pl
	st["gear"] = 0.0
	st["aa"] = snappedf(R.ss(1.10, 1.90, t) * (1.0 - R.ss(11.2, 12.4, t)), 0.01)
	return st

static func lock(t: float) -> float:      # warning: beats per second
	return R.curve([[0.8, 0.0, "l"], [1.0, 2.0, "l"], [2.9, 5.0, "l"], [4.2, 5.0, "l"], [5.6, 6.0, "l"], [5.9, 3.0, "l"], [6.6, 5.0, "l"], [NEAR, 9.0, "l"], [NEAR + 0.1, 4.0, "l"], [10.2, 2.5, "l"], [10.6, 0.0, "l"]], t)

static var arms := {}
static func state(t: float) -> Dictionary:
	setup()
	var st := base(t)
	st["aa_yaw"] = K.look(arms.roof, t).x
	st["guns"] = {"chin": K.look(arms.chin, t), "rear_l": K.look(arms.rear_l, t), "rear_r": K.look(arms.rear_r, t)}
	if t > 0.9 and t < 10.7:      # the red lights run from nose to tail, faster and faster
		var ph: float = K.look(arms.beat, t).x
		st["wake"] = clampf((ph - floorf(ph)) * 1.7, 0.0, 1.0)
	return st

static func seen(t: float) -> Dictionary:
	var st := state(t)
	var g := ground(t)
	st["X"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (st.X as Transform3D)
	return st

# ================================================================ the team: a ring, weapons out
static func plan() -> Array:
	var hu := [[0.0, 0.35], [2.9, 0.35], [3.1, 0.9], [4.0, 0.6], [5.5, 0.6], [5.7, 1.0], [6.6, 0.6], [8.0, 0.6], [8.12, 1.0], [10.0, 0.6], [12.5, 0.35]]
	return [
		{"nm": "A", "at": Vector2(8.6, 3.2), "o": 0.10, "h0": 0.12, "k0": 1.0, "w0": true, "hu": hu, "ay0": [[0.0, -0.25], [0.8, -0.25], [1.5, 0.12]], "fire": [[2.00, 3, Vector3(70, 22, 1.2)], [2.62, 3, Vector3(70, 22, 1.0)], [3.55, 2, Vector3(70, 20, 1.2)]], "ay1": [[4.3, 0.17], [5.2, -0.30], [6.6, -0.30], [7.4, 0.25], [8.9, 0.25], [9.7, -0.10], [11.2, -0.12], [12.0, 0.28], [13.4, 0.28], [14.0, 0.1]]},
		{"nm": "B", "at": Vector2(6.0, 7.0), "o": 0.32, "h0": 0.92, "k0": 0.0, "w0": true, "hu": hu, "ay0": [[0.0, 0.20], [1.1, 0.20], [2.0, -0.35], [3.4, -0.35], [4.2, 0.15], [5.6, 0.15], [6.4, -0.10], [8.2, -0.06], [9.0, 0.35], [10.6, 0.35], [11.6, -0.30], [13.2, -0.30], [14.0, 0.0]]},
		{"nm": "C", "at": Vector2(0.9, 7.2), "o": 0.21, "h0": 1.60, "k0": 1.0, "w0": true, "hu": hu, "ay0": [[0.0, 0.0], [1.4, 0.30], [2.8, 0.30], [3.7, -0.28], [4.9, -0.28], [5.9, 0.32], [7.4, 0.32], [8.4, 0.05], [9.6, 0.1], [10.4, -0.2], [11.6, 0.3], [12.8, 0.3], [13.8, 0.0]]},
		{"nm": "D", "at": Vector2(-4.4, 6.6), "o": 0.44, "h0": 2.62, "k0": 0.0, "w0": true, "hu": hu, "ay0": [[0.0, -0.3], [0.9, -0.3], [1.8, 0.25], [3.0, 0.25], [3.8, -0.1], [4.6, -0.12]], "fire": [[4.90, 3, Vector3(-62, 54, 1.2)], [5.55, 3, Vector3(-62, 54, 1.0)], [6.25, 2, Vector3(-62, 54, 1.2)], [8.85, 3, Vector3(-62, 54, 1.0)]], "ay1": [[9.8, -0.3], [11.0, -0.3], [12.0, 0.2], [14.0, 0.15]]},
		{"nm": "E", "at": Vector2(-3.6, 0.6), "o": 0.05, "h0": -2.70, "k0": 1.0, "w0": true, "hu": hu, "ay0": [[0.0, 0.2], [1.2, 0.2], [2.1, -0.2]], "fire": [[2.55, 3, Vector3(-52, -50, 1.0)], [3.30, 3, Vector3(-52, -50, 1.2)], [4.05, 2, Vector3(-52, -50, 1.0)]], "ay1": [[5.0, -0.3], [6.4, -0.3], [7.3, 0.3], [9.4, 0.3], [10.4, -0.1], [12.0, -0.15], [13.0, 0.2], [14.0, 0.2]]},
		{"nm": "F", "at": Vector2(4.6, -2.2), "o": 0.37, "h0": -0.98, "k0": 0.0, "w0": true, "hu": hu, "ay0": [[0.0, 0.0], [1.0, 0.0]], "fire": [[1.62, 3, Vector3(50, -62, 1.2)], [2.32, 3, Vector3(50, -62, 1.0)], [3.05, 2, Vector3(50, -62, 1.2)]], "ay1": [[4.3, 0.2], [5.4, 0.25], [6.3, -0.3], [8.0, -0.3], [9.0, 0.15], [10.8, 0.15], [11.7, -0.25], [13.3, -0.25], [14.0, 0.0]]}]

# ================================================================ building it once
static var acts: Array = []
static var rounds: Array = []
static var walls: Array = []
static var shots := {}
static var bits: Array = []      # burning wreckage that falls: [t, point, speed, seconds]

static func flight(i: int, d: float) -> Vector3:      # where missile i is, d seconds after launch
	var m: Dictionary = arms.in[i]
	return FX._on(m.curve, FX._far(maxf(0.0, d), m.opt))

static func setup() -> void:
	if arms.has("ok") or arms.has("busy"):
		return
	arms["busy"] = 1
	var ms: Array = []
	for i in SHOT.size():
		var q: Dictionary = SHOT[i]
		var opt := IN.duplicate()
		var at: Vector3 = (base(q.kill).X as Transform3D) * Vector3(0, 0, 4.6)
		if i == 3:      # goes for the flares: passes under the thruster's rim and bursts beside it
			at = (base(NEAR - 0.001).X as Transform3D) * (FX.engine(HURT) + Vector3(-0.6, 4.7, -0.9))
			opt["dive"] = Vector3(0.62, -0.78, 0.02)
		else:
			opt["dive"] = (at - (q.at as Vector3)).normalized()      # still heading for the ship when it is hit
			at = q.at
		var c := FX._curve(q.from, q.dir, at, opt)
		var age: float = float(q.kill) - float(q.t)
		var lo := 20.0      # arrives on the second: its cruise speed follows from that
		var hi := 90.0
		for n in 24:
			opt["speed"] = (lo + hi) * 0.5
			if FX._when(c[c.size() - 1][1], opt) > age: lo = opt.speed
			else: hi = opt.speed
		ms.append({"t": q.t, "from": q.from, "dir": q.dir, "to": at, "opt": opt, "curve": c, "kill": q.kill})
	arms["in"] = ms
	# lights: phase of the warning, summed up
	var bt := PackedVector2Array()
	var ph := 0.0
	for i in int(LEN * 100.0) + 2:
		ph += lock(i * 0.01) * 0.01
		bt.append(Vector2(ph, 0))
	arms["beat"] = bt
	# roof launcher: turns onto each missile with a limited speed, fires when it is there
	var look := func(i: int) -> Callable: return func(t: float) -> Vector2:
		var l: Vector3 = (base(t).X as Transform3D).affine_inverse() * (ms[i].to as Vector3)      # where they will meet
		return Vector2(atan2(l.y, l.x + 5.0), 0)
	arms["roof"] = K.swing("chin", [[1.35, look.call(0)], [2.72, look.call(1)], [4.3, Vector2(-0.4, 0)], [6.2, Vector2(1.15, 0)], [9.6, Vector2(0.0, 0)]], base, LEN, Vector2(3.4, 1.0), Vector2(20, 10))
	arms["fly"] = []
	for q: Array in INTER:
		var kill: float = ms[q[0]].kill
		var to := flight(q[0], kill - float(ms[q[0]].t))
		var opt := {"v0": 18.0, "acc": 95.0, "speed": 75.0, "bow": 0.42, "size": 0.85, "smoke": 0.55, "dive": Vector3(0.9, 0.0, -0.1)}
		var tl := kill - 0.5
		for n in 8:
			var st := base(tl)
			st["aa_yaw"] = K.look(arms.roof, tl).x
			var m := FX.tube(st, "roof", q[1])
			opt["dive"] = (to - (m.p as Vector3)).normalized()
			tl = kill - FX.missile_time(m.p, m.x, to, opt)
			if n == 7:
				(arms.fly as Array).append([tl, m.p, m.x, to, opt.duplicate(), kill])
	# rear guns lead their missile: shells need distance / 330 s
	var lead := func(i: int, gun: String) -> Callable: return func(t: float) -> Vector3:
		var p: Vector3 = (base(t).X as Transform3D) * FX.pivot(gun)
		var u := t
		for n in 4:
			u = t + p.distance_to(flight(i, minf(u, ms[i].kill) - float(ms[i].t))) / 330.0
		return flight(i, minf(u, ms[i].kill) - float(ms[i].t))
	arms["rear_l"] = K.swing("rear_l", [[0.6, Vector2(-1.9, 0.1)], [2.6, Vector2(-2.3, 0.15)], [3.4, lead.call(2, "rear_l")], [5.75, Vector2(-1.7, 0.10)], [8.6, Vector2(-0.9, 0.02)], [10.8, Vector2(-2.5, 0.0)]], base, LEN)
	arms["rear_r"] = K.swing("rear_r", [[1.0, Vector2(2.3, 0.05)], [3.0, Vector2(1.2, 0.05)], [5.6, lead.call(3, "rear_r")], [8.0, Vector2(1.6, 0.05)], [9.4, Vector2(1.0, 0.0)], [11.4, Vector2(2.4, -0.05)]], base, LEN)
	arms["chin"] = K.swing("chin", [[0.4, Vector2(0.5, -0.30)], [2.0, Vector2(0.15, -0.12)], [3.3, Vector2(-0.8, -0.15)], [5.0, Vector2(0.4, -0.3)], [6.4, Vector2(1.3, -0.1)], [9.0, Vector2(0.9, -0.35)], [11.0, Vector2(-0.5, -0.35)], [12.8, Vector2(0.2, -0.3)]], base, LEN)
	arms["ok"] = 1
	for q: Array in [["rear_l", G_LEFT, 2], ["rear_r", G_RIGHT, 3]]:
		var o: Array = []
		for b: Array in q[1]:
			for i in int(b[1]):
				var t0: float = float(b[0]) + 0.09 * i
				var m := FX.muzzle(state(t0), q[0], o.size())
				var tg: Vector3 = lead.call(q[2], q[0]).call(t0)
				var off := (tg - (m.p as Vector3)).normalized().angle_to(m.x) * (m.p as Vector3).distance_to(tg)
				o.append({"t": t0, "m": m, "miss": off, "at": tg})
		shots[q[0]] = o
	for q: Dictionary in plan():
		acts.append(K.make(q))
	K.settle(acts)
	rounds = K.rounds(acts)
	var low := func(y: float) -> float: return 0.72 + 0.22 * sin(y * 3.1)
	for q: Array in [[9.75, 2.5, 4.1], [12.5, -7.0, -5.2], [-9.5, 8.6, 10.6], [3.4, 13.0, 14.4], [15.4, 8.0, 9.8]]:
		walls.append(K.bricks(q[0], q[1], q[2], low, 0.20))
	for i in 3:      # what is left of a missile keeps flying and comes down burning
		var m: Dictionary = ms[i]
		var age := float(m.kill) - float(m.t)
		var p := flight(i, age)
		var v := (p - flight(i, age - 0.05)) / 0.05
		for j in 3:
			var w: Vector3 = v * float(([0.10, 0.05, -0.06] if i == 2 else [-0.04, -0.12, -0.20])[j]) + Vector3(K.hs(i, j) - 0.5, K.hs(j, i + 3.0) - 0.5, 0) * 5.0 + Z * (1.0 + 4.0 * K.hs(i + 1.0, j))
			var tf: float = (w.z + sqrt(w.z * w.z + 2.0 * 9.81 * p.z)) / 9.81
			bits.append([m.kill, p, w, tf])

# ================================================================ the picture
static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for c: Dictionary in acts:
		var p := K.rob(c, t)
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
		o.append(p)
	return o

static func stage(T: Dictionary, t: float) -> Array:
	var S: Array = []
	var g := ground(t)
	for i in walls.size():
		K.draw_wall(S, T, "mw%d" % i, walls[i], t, Vector3(-g.x, -g.y, 0))
	return S

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var g := ground(t)
	for b: Array in bits:
		var e: Vector3 = (b[1] as Vector3) + (b[2] as Vector3) * float(b[3])
		K.scorch(S, Vector3(e.x - g.x, e.y - g.y, 0), t - float(b[0]) - float(b[3]), 0.55)
	for p in stage(T, t):
		var q := M.part(S, p.layer)
		for f in p.f:
			q.f.append({"w": f.w, "n": Vector3.ZERO, "c": f.c, "rp": f.rp, "team": false, "t": 0, "dt": 0, "edge": false, "glass": false})
		q.sum = p.sum
		q.n = p.n
	FX.shadow(S, seen(t))

static var _burnt := {}
static func charred(S: Array, first: int, X: Transform3D, d: float) -> void:      # soot, bare metal and cooling hot spots on the side that took the burst
	if d < 0.0:
		return
	var I := X.affine_inverse()
	var c0 := FX.engine(HURT) + Vector3(-0.3, 2.2, -0.4)
	var c1 := FX.tp(Vector3(-6.2, 1.5, 0.6))
	var heat := int(clampf(6.0 * exp(-d / 1.1), 0.0, 5.0))
	for i in range(first, S.size()):
		for f in S[i].f:
			if f.has("soot"):
				continue
			var c: Vector3 = I * (f.c as Vector3)
			var a := c.distance_to(c0) / 3.1
			var b := c.distance_to(c1) / 1.9
			if minf(a, b) > 1.0 or (X.basis.inverse() * (f.n as Vector3)).y < -0.25:
				continue
			var h := FX.hs(roundf(c.x * 3.0) + 7.0 * roundf(c.z * 4.0), roundf(c.y * 3.0))
			if h < minf(a, b) * 0.9:
				continue
			var kind := 0 if h < 0.74 else (1 if h < 0.955 else 2)
			var key := [f.rp, kind, heat if kind == 2 else 0]
			if not _burnt.has(key):
				var o: Array = []
				for j in (f.rp as Array).size():
					var q: Color = f.rp[j]
					var v := (q.r + q.g + q.b) / 3.0
					match kind:
						0: o.append(Color(v * 0.42, v * 0.38, v * 0.35))
						1: o.append(Color(0.16 + v * 0.75, 0.14 + v * 0.66, 0.12 + v * 0.56))
						2: o.append(Color(v * 0.45, v * 0.40, v * 0.36).lerp(Color(1.0, 0.42 + 0.3 * v, 0.10), heat / 5.0 * 0.6))
				_burnt[key] = o
			f.rp = _burnt[key]
			f["soot"] = true

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	S.append_array(stage(T, t))
	var st := seen(t)
	var first := S.size()
	FX.ship(S, T, st)
	K.panels(S, first)
	charred(S, first, st.X, t - NEAR)
	if st.has("wake"):      # every beat starts with a flash of the eye in the nose
		var ph: float = K.look(arms.beat, t).x
		var pt := M.part(S, 8)
		FX.soft(pt, (st.X as Transform3D) * FX.tp(Vector3(9.95, 0, 0.12)), 1.1, Color(1.0, 0.16, 0.08, 0.42 * pow(1.0 - (ph - floorf(ph)), 2.0)))
	first = S.size()
	for m: Dictionary in arms.in:
		var d := t - float(m.t)
		FX.missile(S, T, d, m.from, m.dir, m.to, m.opt)
		if d < 9.0:
			FX.blast(S, T, FX._on(m.curve, FX._far(float(m.kill) - float(m.t), m.opt)), t - float(m.kill), 1.05 if m == arms.in[3] else 0.95, {"air": true})
	for q: Array in arms.fly:
		if t < float(q[0]) + 4.0:
			FX.missile(S, T, t - float(q[0]), q[1], q[2], q[3], q[4])
	for k: String in shots:
		var o: Array = shots[k]
		FX.cannon(S, T, t, o.map(func(s): return s.t), func(_t0, i): return o[i].m, func(_t0, _i): return null)
	for i in 5:      # the last burst of the left gun strikes home
		R.sparks(S, T, flight(2, minf(5.62, 5.44 + 0.05 * i) - float(SHOT[2].t)), t - 5.44 - 0.05 * i, 7, 7.0, Vector3(-0.6, -0.5, 0.3), 0.32, i + 3)
	FX.flares(S, T, t, FLARE, func(t0, i): return FX.flare_port(state(t0), i))
	K.draw_rounds(S, T, t, rounds, false)
	wreck(S, T, t)
	var d := t - NEAR
	if d > 0.0:
		var X: Transform3D = base(t).X
		var k: float = (1.0 - R.ss(1.6, 2.7, d))
		if k > 0.01:
			FX.burning(S, T, HURT, t, NEAR + 0.02, base, Callable(), 0.62 * k)
		for i in 2:      # splinters rattle off the hull
			R.sparks(S, T, X * (FX.engine(HURT) + Vector3(0.8 - 1.8 * i, 2.1, 0.1)), d - 0.03 * i, 14, 7.0, Vector3(0.1, 0.8, 0.5), 0.5, 11 + i)
		for a: float in [0.70, 1.20, 1.74]:
			FX.light_up_fx(S, base(t), HURT, d - a)
		if d < 5.4:
			R.smoke(S, X * (FX.engine(HURT) + Vector3(-1.0, 1.9, 0.6)), t, 0.36, 4.0, Color(0.34, 0.33, 0.33, 0.10 * (1.0 - R.ss(2.5, 5.4, d))), 1.5, NEAR)
	FX.downwash(S, T, t, base, Callable(), 0.75)
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))

static func wreck(S: Array, T: Dictionary, t: float) -> void:
	for i in bits.size():
		var b: Array = bits[i]
		var d := t - float(b[0])
		if d <= 0.0 or d > float(b[3]) + 5.0:
			continue
		var at := func(a: float) -> Vector3: return (b[1] as Vector3) + (b[2] as Vector3) * a - Z * 4.905 * a * a
		var tf: float = b[3]
		var fly := d < tf
		var p: Vector3 = at.call(minf(d, tf))
		p.z = maxf(p.z, 0.08)
		var s := 1.0 - 0.25 * (i % 3)
		var ax := Vector3(cos(minf(d, tf) * 9.0 + i), sin(minf(d, tf) * 9.0 + i), sin(minf(d, tf) * 7.0) if fly else 0.12).normalized()
		M.cyl(M.part(S, 5), T, p, ax, 0.10 * s, (0.42 if i % 3 == 0 else 0.22) * s, 7, FX.K.IN)
		var pt := M.part(S, 8)
		if fly:
			var pts: Array = []
			var r: Array = []
			var c: Array = []
			for j in 9:
				pts.append(at.call(maxf(0.0, d - 0.07 * j)))
				r.append((0.10 + 0.05 * j) * s)
				c.append(Color(0.36, 0.33, 0.31, 0.34 * (1.0 - j / 8.0)))
			FX.tubes(pt, pts, r, c, 6)
			FX.soft(pt, p, 0.34 * s, Color(1.0, 0.56, 0.18, 0.45))
		else:
			var a := d - tf
			K.soft(pt, Vector3(p.x, p.y, 0), a, 0.42 * s, Vector3.ZERO, 0.8, 0.13)
			R.smoke(S, p, t, 0.10 * s, 4.0, Color(0.36, 0.35, 0.35, 0.16 * (1.0 - clampf(a / 5.0, 0.0, 1.0))), 0.7, float(b[0]) + tf)
