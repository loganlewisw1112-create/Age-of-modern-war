extends RefCounted
## Six at the blind side of a building. One sticks three breach charges in a man-high frame, all turn away and brace, the wall blows in; they go through the hole
## in crossing pairs, each into his own sector, and clear the room with short aimed bursts. One-shot, ends on the aim. The wall is x = 0, the room is x > 0.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const GR = preload("../gear.gd")
const V = preload("../victims.gd")
const FX = preload("../ship_fx.gd")
const Q = preload("squad_patrol.gd")
const G = preload("battle_18.gd")
const W = preload("ship_transport_storm.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 10.6
const HIT := 5.20                # the charges go
const HP := PI / 2
const TURN := -0.85              # the whole scene is turned, so the camera looks along neither the wall nor the stack
const TH := 0.12                 # half the wall
const VT := 95.0

static func info() -> Dictionary:
	return {"title": "Squad: wall breach", "len": LEN, "loop": false, "cw": 172, "ch": 114, "px": 0.50, "py": 0.60}

# ================================================================ the charges: [hand, dock, place on the wall, hand leaves for the dock]
const CH := [["r", 2, Vector2(0.47, 1.22), 1.12], ["r", 1, Vector2(0.05, 1.92), 2.06], ["l", 0, Vector2(-0.47, 1.22), 3.04]]
const GRIP := 0.30               # after the start: the fingers close
const STUCK := 0.90              # it bites the wall
const OFF := 1.02                # the hand lets go

# ================================================================ the enemy
const FOES := [
	{"at": Vector2(1.55, -0.55), "yaw": 2.2, "end": HIT + 0.02, "push": Vector3(4.6, -0.9, 1.7), "b": []},
	{"at": Vector2(2.55, 0.95), "yaw": -1.9, "end": HIT + 0.05, "push": Vector3(3.4, 1.0, 1.2), "b": []},
	{"at": Vector2(5.3, 3.55), "yaw": -2.8, "end": 7.18, "push": Vector3(1.8, 0.8, 0.4), "b": [[6.45, 3, Vector3(0.0, 1.25, 2.35)]]},
	{"at": Vector2(5.2, -3.6), "yaw": 2.9, "end": 7.54, "push": Vector3(1.7, -0.7, 0.4), "b": [[6.70, 4, Vector3(0.0, -1.20, 2.35)]]},
	{"at": Vector2(7.0, 1.45), "yaw": -3.0, "end": 8.02, "push": Vector3(1.9, 0.3, 0.3), "b": [[7.10, 3, Vector3(0.0, 1.35, 2.2)]]},
	{"at": Vector2(6.9, -1.75), "yaw": 3.0, "end": 8.50, "push": Vector3(1.8, -0.3, 0.5), "b": [[7.62, 3, Vector3(0.0, -2.3, 1.05)]]}]
const COVER := [[4.55, 3.55, 0.28, 0.62, 0.72], [4.45, -3.60, 0.28, 0.66, 0.70], [6.25, 1.45, 0.26, 0.74, 0.72], [6.15, -1.75, 0.26, 0.62, 0.74]]      # x, y, half sizes, height

# ================================================================ the six. 0 sets the charges, 5 covers the far side, 1 2 3 4 wait in file
static func cast() -> Array:
	return [
		{"at": Vector2(-0.76, -2.10), "h0": HP, "go": [
			{"a": 0.36, "b": 1.16, "n": 3, "ft": "r", "ra": 0.28, "rb": 0.30, "pts": [Vector2(-0.76, -2.10), Vector2(-1.12, -0.95), Vector2(-0.80, 0.0)], "hf": 0.0},
			{"a": 4.04, "b": 4.90, "n": 3, "ft": "r", "ra": 0.25, "rb": 0.28, "hd": 0.30, "pts": [Vector2(-0.80, 0.0), Vector2(-1.14, 0.10), Vector2(-1.24, 0.90), Vector2(-0.82, 1.95)], "hf": HP + 0.12},
			{"a": 5.92, "b": 7.66, "n": 7, "ft": "r", "ra": 0.40, "rb": 0.45, "pts": [Vector2(-0.82, 1.95), Vector2(-1.18, 1.10), Vector2(-0.82, 0.28), Vector2(0.30, -0.03), Vector2(1.70, -1.15), Vector2(2.65, -2.45)], "hf": -0.18}],
			"turn": [5.38, 5.86, 3.0 * HP], "fire": [[7.36, 3, 3], [8.10, 2, Vector2(4.4, -3.9)]], "k": 0.0},
		{"at": Vector2(-0.76, -3.05), "h0": HP, "go": [
			{"a": 5.46, "b": 7.32, "n": 7, "ft": "r", "ra": 0.40, "rb": 0.45, "pts": [Vector2(-0.76, -3.05), Vector2(-1.18, -1.15), Vector2(-0.82, -0.30), Vector2(0.30, 0.02), Vector2(1.45, 1.25), Vector2(2.05, 2.75)], "hf": 0.16}],
			"fire": [[7.00, 3, 2], [7.80, 2, Vector2(4.5, 3.9)]], "k": 0.0},
		{"at": Vector2(-0.76, -4.00), "h0": HP, "go": [
			{"a": 5.98, "b": 7.92, "n": 8, "ft": "r", "ra": 0.42, "rb": 0.45, "pts": [Vector2(-0.76, -4.00), Vector2(-1.18, -1.15), Vector2(-0.82, -0.30), Vector2(0.30, 0.02), Vector2(1.90, 0.75), Vector2(3.10, 1.45)], "hf": 0.0}],
			"fire": [[7.66, 4, 4], [8.75, 2, 4]], "k": 0.0},
		{"at": Vector2(-0.76, -4.95), "h0": HP, "go": [
			{"a": 6.72, "b": 9.02, "n": 9, "ft": "r", "ra": 0.42, "rb": 0.45, "pts": [Vector2(-0.76, -4.95), Vector2(-1.18, -1.15), Vector2(-0.82, -0.30), Vector2(0.30, 0.02), Vector2(2.20, 0.05), Vector2(4.10, 0.10)], "hf": 0.0}],
			"fire": [[9.35, 2, Vector2(6.9, 0.2)]], "k": 1.0},
		{"at": Vector2(-0.76, -5.90), "h0": HP, "go": [
			{"a": 7.02, "b": 9.35, "n": 9, "ft": "r", "ra": 0.42, "rb": 0.45, "pts": [Vector2(-0.76, -5.90), Vector2(-1.18, -1.15), Vector2(-0.82, -0.30), Vector2(0.30, 0.02), Vector2(1.10, 0.05), Vector2(1.95, 0.35)], "hf": 0.30}],
			"fire": [], "k": 0.0},
		{"at": Vector2(-0.76, -1.15), "h0": HP, "go": [
			{"a": 0.14, "b": 1.46, "n": 5, "ft": "l", "ra": 0.35, "rb": 0.40, "pts": [Vector2(-0.76, -1.15), Vector2(-1.00, 0.70), Vector2(-0.80, 3.00)], "hf": HP + 0.10},
			{"a": 6.52, "b": 8.22, "n": 7, "ft": "r", "ra": 0.40, "rb": 0.45, "pts": [Vector2(-0.80, 3.00), Vector2(-1.18, 1.10), Vector2(-0.82, 0.28), Vector2(0.30, -0.03), Vector2(1.90, -0.80), Vector2(3.00, -1.60)], "hf": 0.0}],
			"turn": [5.62, 6.18, 3.0 * HP], "fire": [[8.28, 3, 5], [9.12, 2, 5]], "k": 0.0, "k0": [1.30, 5.36]}]

static var acts: Array = []
static var rounds: Array = []
static var foeshots: Array = []
static var falls: Array = []
static var guns: Array = []
static var bits: Array = []

static func aimpt(q) -> Vector3:
	if q is Vector2:
		return Vector3(q.x, q.y, 0.85)
	var a: Vector2 = FOES[int(q)].at
	return Vector3(a.x, a.y, 1.02)

static func turn_to(a: float, b: float) -> float:
	return a + wrapf(b - a, -PI, PI)

static func make(i: int, q: Dictionary) -> Dictionary:
	var bs: Array = []
	for f: Array in q.fire:
		for j in int(f[1]):      # every round is laid by itself: the gun stays on him while the legs still carry it along
			var tj := float(f[0]) + 0.08 * j
			bs.append({"t": tj, "n": 1, "at": aimpt(f[2]) + Vector3(0, 0.09 * sin(j * 2.1 + f[0] * 9.0), 0.06 * sin(j * 3.7 + f[0] * 5.0)), "ay": 0.0, "gp": 0.0})
	var a := {"i": i, "seed": i * 2.3 + 0.7, "hu": 1.0, "go": (q.go as Array).duplicate(true), "at": q.at, "bs": bs, "rel": [], "ay0": [[0.0, 0.0]], "lo": [[0.0, 0.0]]}
	var h: Array = [[0.0, q.h0]]
	for g: Dictionary in a.go:
		var tmp := {"go": [g.duplicate(true)]}
		Q.compile(tmp)
		if q.has("turn") and float(q.turn[0]) < float(g.a) and float(q.turn[0]) > float(h[-1][0]):
			h.append_array([[q.turn[0], h[-1][1]], [q.turn[1], q.turn[2]]])
		h.append([float(g.a) - 0.04, h[-1][1]])
		var t: float = float(g.a) + float(g.get("hd", 0.16))
		while t < float(g.b) - 0.42:
			h.append([t, turn_to(h[-1][1], (Q.pos(tmp, t + 0.10) - Q.pos(tmp, t - 0.02)).angle())])
			t += 0.12
		h.append([float(g.b) - 0.05, turn_to(h[-1][1], g.hf)])
	a["h"] = h
	if q.has("turn"):      # round on the spot in three steps
		var u: float = q.turn[0]
		var s := (float(q.turn[1]) - u) / 3.0
		a["ex"] = [[u, u + s * 0.86, "l"], [u + s, u + s * 1.86, "r"], [u + s * 2.0, u + s * 2.86, "l"]]
	var c := Q.compile(a)
	# through the hole with the muzzle down; up the moment it is clear of the wall and of the man in front
	var g: Dictionary = c.go[-1]
	var clear: float = g.a
	while Q.pos(c, clear).x < 0.55:
		clear += 0.01
	a["clear"] = clear
	a["w"] = [[clear, 0.0], [clear + 0.30, 1.0]]
	var k: Array = [[0.0, 0.0]]
	if q.has("k0"):
		k.append_array([[float(q.k0[0]), 0.0], [float(q.k0[0]) + 0.42, 1.0], [float(q.k0[1]) - 0.02, 1.0], [float(q.k0[1]) + 0.30, 0.0]])
	if float(q.k) > 0.0:
		k.append_array([[float(g.b) - 0.30, 0.0], [float(g.b) + 0.12, 1.03], [float(g.b) + 0.22, 1.0]])
	a["k"] = k
	a["look"] = [[0.0, 0.0]]
	a["lk"] = [[0.0, -0.12]]
	if i == 0:
		a["look"] = [[0.0, 0.0], [1.0, 0.0], [1.3, 0.0], [4.0, 0.0]]
	elif i == 5:
		a["look"] = [[0.10, 0.0], [0.5, -0.3], [1.1, 0.0], [2.0, 0.25], [2.9, 0.25], [3.3, -0.15], [4.6, -0.1]]
	else:
		var o := 0.13 * i
		a["look"] = [[0.3 + o, 0.0], [0.7 + o, -0.55 if i != 4 else -1.0], [1.7 + o * 2.0, -0.55 if i != 4 else -1.05], [2.1 + o * 2.0, 0.0]]
	var mk: Array = []
	for b: Dictionary in bs:
		mk.append(b.at)
	a["mark"] = mk
	a["shots"] = Q.bursts(q.fire)
	a["tr"] = Q.trac(q.fire)
	G.aimkeys(a)
	return Q.compile(a)

static func lay(i: int) -> void:
	var c: Dictionary = acts[i]
	for b: Dictionary in c.bs:
		var m: Dictionary = R.rifle_muzzle(one(i, b.t))
		var w: Vector3 = b.at - (m.p as Vector3)
		var x: Vector3 = m.x
		var f := w.length() / (w.length() + 1.15)
		b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
		b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
	G.aimkeys(c)

static func setup() -> void:
	if not acts.is_empty():
		return
	var cs := cast()
	for i in 6:
		acts.append(make(i, cs[i]))
	for n in 7:
		for i in 6:
			lay(i)
	for i in 6:
		var c: Dictionary = acts[i]
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(one(i, t0))
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": (m.p as Vector3).distance_to(c.mark[j]), "tr": c.tr.has(j), "j": j})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		var p := foe_up(i, f.end)
		var u: Vector3 = f.push
		falls.append(V.ragdoll(p, {"all": u * (0.8 if i < 2 else 0.30), "chest": u, "sh_l": u * 0.9, "neck": u * 0.8, "crown": u * 0.5}, 2.4, {"tone": 0.45, "fade": 0.22}))
		guns.append(V.toss(V.gun_x(p), u * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				if t0 < float(f.end):
					var a: Vector3 = V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
					foeshots.append({"t": t0, "a": a, "b": (b[2] as Vector3) + Vector3(TH, 0.35 * sin(j * 4.1 + i * 2.0), 0.14 * sin(j * 2.3 + i)), "j": j, "i": i})
	rubble()

# ---------------------------------------------------------------- one robot
static func stuck(n: int) -> Dictionary:      # the charge on the wall, world space; its foot points down, so the palm comes from below
	var s: float = -1.0 if CH[n][0] == "l" else 1.0
	var y: Vector2 = CH[n][2]
	return GR.on(Vector3(-TH, y.x, y.y), Vector3(-1, 0, 0), Vector3(0, (-0.55 * s) if n != 1 else -0.25, -1).normalized())

static func held(n: int, p: Dictionary, t: float) -> Dictionary:      # the charge between dock and wall, body space
	var q: Array = CH[n]
	var u := t - float(q[3])
	var s: float = -1.0 if q[0] == "l" else 1.0
	var a := GR.dock(p, q[1], 0.09 * R.ss(GRIP + 0.04, GRIP + 0.17, u))
	var m := {"p": Vector3(-0.10, s * 0.47, 1.17), "x": Vector3(-0.45, 0, 0.9).normalized(), "z": Vector3(-0.35, s * 0.93, 0.1).normalized()}
	var b := {"p": Vector3(0.20, s * 0.43, 1.30), "x": Vector3(-0.95, s * 0.1, -0.3).normalized(), "z": Vector3(-0.35, s * 0.90, 0.0).normalized()}
	var X: Transform3D = (p.root as Transform3D).affine_inverse()
	var g := stuck(n)
	var e := {"p": X * (g.p as Vector3), "x": X.basis * (g.x as Vector3), "z": X.basis * (g.z as Vector3)}
	var e0 := e.duplicate()
	e0.p = (e.p as Vector3) - Vector3(0.10, 0, 0)
	var o := R.mix_item(a, m, R.ss(GRIP + 0.13, GRIP + 0.32, u))
	o = R.mix_item(o, b, R.ss(GRIP + 0.24, GRIP + 0.46, u))
	o = R.mix_item(o, e0, R.ss(GRIP + 0.36, STUCK - 0.05, u))
	return R.mix_item(o, e, R.ss(STUCK - 0.10, STUCK, u))

static func plant(p: Dictionary, t: float) -> Dictionary:
	if t < 1.0 or t > 4.6:
		return p
	# the trunk goes with the hand: back to the dock, then up and into the wall
	for n in 3:
		var u := t - float(CH[n][3])
		var s: float = -1.0 if CH[n][0] == "l" else 1.0
		var bk := R.ss(0.0, 0.28, u) * (1.0 - R.ss(GRIP + 0.15, GRIP + 0.42, u))
		var fw := R.ss(GRIP + 0.30, STUCK - 0.04, u) * (1.0 - R.ss(OFF - 0.02, OFF + 0.30, u))
		var hi := 1.0 if n == 1 else 0.0
		p.cyaw = float(p.cyaw) + s * (0.16 * bk) - s * 0.30 * fw * (1.0 - 0.4 * hi)
		p.cpitch = float(p.cpitch) - 0.05 * bk + (0.24 * hi - 0.02) * fw
		p.hyaw = float(p.hyaw) + s * (0.10 * bk + 0.22 * fw * (1.0 - hi))
		p.hpitch = float(p.hpitch) + (0.42 * hi - 0.02) * fw - 0.10 * bk
		p.pel = (p.pel as Vector3) + Vector3(0.050 * fw, s * 0.030 * fw, (0.115 * hi) * fw + 0.004 * R.ss(STUCK - 0.03, STUCK, u) * (1.0 - R.ss(STUCK, STUCK + 0.12, u)))
	Q.legs(p)
	Q.reach(p)
	for n in 3:
		var u := t - float(CH[n][3])
		if u < 0.0 or u > OFF + 0.45:
			continue
		var k: String = CH[n][0]
		var s: float = -1.0 if k == "l" else 1.0
		var it := held(n, p, t)
		var w := R.ss(0.0, 0.27, u) * (1.0 - R.ss(OFF + 0.04, OFF + 0.36, u))
		if n == 0 and u > OFF:      # straight on to the next one
			w = 1.0
		var curl := lerpf(0.15, 0.62, R.ss(GRIP - 0.06, GRIP + 0.05, u)) * (1.0 - 0.8 * R.ss(OFF - 0.06, OFF + 0.04, u))
		var h := GR.hold(it, -(it.x as Vector3), curl)
		h.p = (h.p as Vector3) + (it.z as Vector3) * (0.10 * (1.0 - R.ss(0.10, 0.27, u)) + 0.09 * R.ss(OFF, OFF + 0.14, u))
		var sh: Vector3 = R.frames(p)["shoulder_" + k]
		var from: Dictionary = R.grip(p, p[k + "h"], k)      # the rifle, or the charge it has just set
		var m := R.mix_item(from, h, w)
		m.p = (m.p as Vector3) + Vector3(0, s * 0.16, 0.02) * sin(PI * w) * (1.0 if u < 0.4 else 0.6)      # round the hip, not through it
		m.p = sh + ((m.p as Vector3) - sh).limit_length(0.592)
		p[k + "h"] = m if w < 0.999 else h
		var pw: Vector3 = Vector3(-0.6, s * 0.9, -0.5).lerp(Vector3(-0.35, s * 0.9, -0.55), R.ss(GRIP + 0.2, STUCK, u))
		p["pole" + k] = (p["pole" + k] as Vector3).lerp(pw, w)
	return p

## The rifle: muzzle down and off the wall while they wait and run, straight ahead and low through the hole, then up.
static func arms(d: Dictionary, c: Dictionary, t: float) -> void:
	var w := clampf(Q.key(c, "w", t), 0.0, 1.0)
	if w >= 1.0:
		return
	var P := Q.pos(c, t)
	var v := (Q.pos(c, t + 0.03) - Q.pos(c, t - 0.03)).length() / 0.06
	var rr := R.ss(0.7, 2.3, v)
	var sl := R.ss(4.9, 5.9, t) if int(c.i) == 0 or int(c.i) == 5 else 0.0      # these two come back with the wall on their other side
	var dw := R.ss(-1.35, -0.75, P.x) * (1.0 - R.ss(1.0, 1.7, P.x)) * (1.0 - R.ss(0.75, 1.55, absf(P.y))) * R.ss(HIT, HIT + 0.3, t)
	var S: Array = []
	for i in 4:
		var a = lerp(W.STEEP["r"][i], W.RUN["r"][i], rr)
		var b = lerp(W.STEEP["l"][i], W.RUN["l"][i], rr)
		S.append(lerp(lerp(a, b, sl), W.DOOR[i], dw))
	var F: Dictionary = R.frames(d).chest
	var tw := Basis(Z, 0.45 * (float(d.cyaw) - 0.12))
	for i in [1, 2]:
		var x: Vector3 = tw * (S[i] as Vector3).normalized()
		S[i] = Vector3(x.dot(B.bd(F, Vector3(1, 0, 0))), x.dot(B.bd(F, Vector3(0, 1, 0))), x.dot(B.bd(F, Vector3(0, 0, 1))))
	S[0] += Vector3(0, 0, 0.007 * cos(2.0 * TAU * Q.phase(c, t) - 4.8) * R.ss(0.1, 1.1, v))
	var gy := Q.key(c, "ay", t)
	var pu := Q.key(c, "gp", t)
	d["lgrip"] = lerpf(S[3], 0.63, w)
	Q.gun(d, w, Vector3(cos(gy) * cos(pu), sin(gy) * cos(pu), sin(pu)), 0.0, S[0], S[1], S[2])
	Q.reach(d)
	if w <= 0.0:
		W.clear_legs(d)

## 0..1: how far each has turned away and drawn himself in.
static func brace(i: int, t: float) -> float:
	var a: float = [4.62, 4.42, 4.50, 4.36, 4.58, 4.40][i]
	return R.ss(a, a + 0.36, t) * (1.0 - R.ss(HIT + 0.10 + 0.035 * i, HIT + 0.42 + 0.05 * i, t))

static func one(i: int, t: float) -> Dictionary:
	var c: Dictionary = acts[i]
	var p := Q.actor(c, t)
	arms(p, c, t)
	if i == 0:
		p = plant(p, t)
	var b := brace(i, t)
	if b > 0.0:
		var away: float = 0.0 if i == 0 or i == 5 else 1.0      # these face the hole and must twist off it; the other two already have their backs to it
		var j := exp(-maxf(0.0, t - HIT) / 0.12) * R.ss(0.0, 0.05, t - HIT)      # the shock goes through them
		var s := 1.0
		p.pyaw = float(p.pyaw) + 0.45 * away * b
		p.cyaw = float(p.cyaw) + 0.95 * away * b
		p.hyaw = float(p.hyaw) + 1.70 * away * b + (0.10 if i == 0 else 0.0) * b
		p.cpitch = float(p.cpitch) - (0.36 if i != 5 and i != 0 else 0.26) * b - 0.07 * j * s
		p.ppitch = float(p.ppitch) - 0.14 * b
		p.hpitch = float(p.hpitch) - (0.30 if i != 0 else 0.14) * b
		p.pel = (p.pel as Vector3) + Vector3(-0.05, 0, -0.15 if i != 5 else -0.02) * b + Vector3(0, -0.018 * away, -0.02) * j
		p.rp = (p.rp as Vector3) + Vector3(0.05, 0.02, -0.13 if i == 0 else -0.03) * b
		Q.legs(p)
		Q.reach(p)
	if b > 0.0 or i == 0:
		Q.reach(p)
	return p

static func raw(t: float) -> Array:
	var o: Array = range(6).map(func(i): return one(i, t))
	# the word goes back down the file: hand on the shoulder in front
	for q: Array in [[4, 3, 3.30], [3, 2, 3.52], [2, 1, 3.74]]:
		var w: float = R.curve([[q[2], 0.0], [float(q[2]) + 0.20, 1.0, "o"], [float(q[2]) + 0.40, 1.0], [float(q[2]) + 0.64, 0.0]], t)
		if w > 0.0:
			var p: Dictionary = o[q[0]]
			var f: Dictionary = o[q[1]]
			var press: float = R.curve([[float(q[2]) + 0.18, 0.0], [float(q[2]) + 0.26, 1.0], [float(q[2]) + 0.38, 0.0]], t)
			var X: Transform3D = (p.root as Transform3D).affine_inverse() * (f.root as Transform3D)
			var h: Vector3 = X * (B.bp(R.frames(f).chest, Vector3(-0.150 + 0.018 * press, -0.170, 0.395)) as Vector3)
			var s: Vector3 = R.frames(p).shoulder_l
			h = s + (h - s).limit_length(0.585)
			var to := {"p": h, "x": Vector3(1, 0.05, 0.05), "z": Vector3(0, -0.15, 1), "curl": 0.35 + 0.3 * press}
			var m := R.mix_item(R.grip(p, "rifle", "l"), to, w)
			m.p = (m.p as Vector3) + Vector3(0, -0.08, 0.02) * sin(PI * w)
			m.p = s + ((m.p as Vector3) - s).limit_length(0.590)
			p["lh"] = m if w < 1.0 else to
	return o

static func world() -> Transform3D:
	return Transform3D(Basis(Z, TURN), Vector3(-1.9, 2.8, 0))      # the middle of the scene in the middle of the picture

static func squad(t: float) -> Array:
	setup()
	var o := raw(t)
	for p: Dictionary in o:
		p["root"] = world() * (p.root as Transform3D)
	return o

# ================================================================ soldiers in the room
static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var idle := V.stand()
	idle.hyaw = 0.35 * sin(t * 0.9 + i * 2.0)
	idle.cyaw = 0.06 * sin(t * 0.7 + i)
	idle.pel = (idle.pel as Vector3) + Vector3(0, 0.012 * sin(t * 1.1 + i), 0)
	idle["root"] = V.place(f.yaw, Vector3(f.at.x, f.at.y, 0))
	if i < 2:
		return idle
	var u := R.ss(HIT + 0.55, HIT + 1.05, t)
	var yaw: float = f.yaw
	var pit := 0.0
	var k := 0.0
	for b: Array in f.b:
		var a := (b[2] as Vector3) - Vector3(f.at.x, f.at.y, 1.0)
		var w := R.ss(float(b[0]) - 0.45, float(b[0]) - 0.08, t)
		yaw = yaw + wrapf(atan2(a.y, a.x) - yaw, -PI, PI) * w
		pit = lerpf(pit, clampf(atan2(a.z, Vector2(a.x, a.y).length()), -0.15, 0.3), w)
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.10 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	var kn := G.kneel(u, f.at, yaw, k, pit)
	var x := R.ss(HIT + 0.03 + 0.03 * i, HIT + 0.40 + 0.04 * i, t)      # the bang drives them down behind what they have
	if x >= 1.0:
		return kn
	if x <= 0.0:
		return idle
	var o := R.mix(idle, kn, x)
	o["root"] = V.place(yaw, Vector3(f.at.x, f.at.y, 0))
	return o

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(FOES[i].end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

# ================================================================ the wall
static var WALL := B.ramp([[92, 86, 75], [124, 117, 103], [150, 142, 126], [168, 160, 142], [184, 176, 157], [202, 194, 175]])
static var BLOCK := B.ramp([[74, 68, 58], [98, 91, 79], [122, 114, 99], [140, 131, 115], [154, 145, 128], [166, 157, 140]])
static var CORE := B.ramp([[52, 46, 40], [70, 62, 54], [88, 79, 69], [104, 94, 82], [118, 107, 94], [134, 122, 108]])
const DZ := 0.20
const TOP := 2.60
const Y0 := 1.70
static func rag(r: int, s: float) -> float:      # half width of the hole in course r, on side s
	var z := (r + 0.5) * DZ
	var w := 0.66 + 0.09 * (FX.hs(r, 3.0 + s) - 0.4) + (0.05 if r % 2 == 0 else -0.03) * s
	return w if z < 1.75 else (w - 0.17 if z < 1.95 else w - 0.36)
const OPEN_ := 11                # courses that are blown out

static func seg(S: Array, T: Dictionary, y0: float, y1: float, z0: float, z1: float, caps := [true, true, true, false], ref := Vector3.INF) -> void:      # piece of wall; caps: low y, high y, top, underside
	var pt := M.part(S, 0)
	var c := Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var o := {"edge": false}
	for s: float in [-1.0, 1.0]:
		M.face(pt, T, [Vector3(s * TH, y0, z0), Vector3(s * TH, y1, z0), Vector3(s * TH, y1, z1), Vector3(s * TH, y0, z1)], c, WALL, o)
	if caps[0]:
		M.face(pt, T, [Vector3(-TH, y0, z0), Vector3(TH, y0, z0), Vector3(TH, y0, z1), Vector3(-TH, y0, z1)], c, CORE, o)
	if caps[1]:
		M.face(pt, T, [Vector3(-TH, y1, z0), Vector3(TH, y1, z0), Vector3(TH, y1, z1), Vector3(-TH, y1, z1)], c, CORE, o)
	if caps[2]:
		M.face(pt, T, [Vector3(-TH, y0, z1), Vector3(TH, y0, z1), Vector3(TH, y1, z1), Vector3(-TH, y1, z1)], c, CORE, o)
	if caps[3]:
		M.face(pt, T, [Vector3(-TH, y0, z0), Vector3(TH, y0, z0), Vector3(TH, y1, z0), Vector3(-TH, y1, z0)], c, CORE, o)

static func wall(S: Array, T: Dictionary, t: float) -> void:
	# cut down to chest height left and right, so the room stays in view
	for s: float in [-1.0, 1.0]:
		var n := 11 if s < 0.0 else 7
		for i in n:
			var a := Y0 + 0.45 * i
			var h := 1.02 + 0.22 * FX.hs(i, 5.0 + s) + (0.75 if i == 0 else (0.30 if i == 1 else 0.0))
			seg(S, T, minf(s * a, s * (a + 0.45)), maxf(s * a, s * (a + 0.45)), 0.0, h)
	skin(S, T, t)
	if t < HIT:
		seg(S, T, -Y0, Y0, 0.0, TOP)
	else:
		seg(S, T, -Y0, Y0, OPEN_ * DZ, TOP, [true, true, true, true])
		for r in OPEN_:
			for s: float in [-1.0, 1.0]:
				var a := rag(r, s)
				var up := rag(r + 1, s) if r + 1 < OPEN_ else 0.0
				seg(S, T, minf(s * a, s * Y0), maxf(s * a, s * Y0), r * DZ, (r + 1) * DZ, [true, s > 0.0 and false or s < 0.0, up > a, false])
		for q: Array in [[1.72, 1.0, 0.16], [0.9, -1.0, 0.13], [1.3, 1.0, 0.10], [2.02, -1.0, 0.18], [0.5, 1.0, 0.12]]:      # bent reinforcing bars
			var r := int(float(q[0]) / DZ)
			var a := rag(r, q[1])
			B.rod(M.part(S, 0), T, Vector3(0, float(q[1]) * a, q[0]), Vector3(float(q[2]), float(q[1]) * (a - 0.10), float(q[0]) - 0.04), 0.012, R.STEEL, 5)
	# scorch round the hole
	if t >= HIT:
		var pt := M.part(S, 0)
		for j in 9:
			var z := 0.35 + 0.21 * j
			for s: float in [-1.0, 1.0]:
				R.puff(pt, Vector3(-TH - 0.02, s * (rag(int(z / DZ), s) + 0.09), z), 0.13, Color(0.13, 0.11, 0.09, 0.16))

static func face_h(y: float) -> float:      # height of the wall at y
	var a := absf(y)
	if a < Y0:
		return TOP
	var i := int((a - Y0) / 0.45)
	return 1.02 + 0.22 * FX.hs(i, 5.0 + signf(y)) + (0.75 if i == 0 else (0.30 if i == 1 else 0.0))

## Weathered plaster on the outside: a dark damp foot, patches where it has come off the brick, a few cracks.
static func skin(S: Array, T: Dictionary, t: float) -> void:
	var pt := M.part(S, 0)
	var x := -TH - 0.012
	var n := Vector3(-1, 0, 0)
	var open := func(y: float, z: float) -> bool: return t >= HIT and z < OPEN_ * DZ and absf(y) < rag(clampi(int(z / DZ), 0, OPEN_ - 1), signf(y)) + 0.03
	var y := -Y0 - 0.45 * 11
	while y < Y0 + 0.45 * 7 - 0.01:
		if not open.call(y + 0.11, 0.1):
			M.dpoly(pt, T, [Vector3(x, y, 0), Vector3(x, y + 0.225, 0), Vector3(x, y + 0.225, 0.20 + 0.05 * sin(y * 5.0 + 1.1)), Vector3(x, y, 0.20 + 0.05 * sin(y * 5.0))], Color(0.20, 0.18, 0.13, 0.42), n)
		y += 0.225
	for q: Array in [[-5.6, 0.62, 5, 3], [-3.35, 0.50, 6, 3], [-1.35, 1.75, 5, 4], [1.25, 0.80, 5, 3], [2.55, 0.40, 6, 3], [0.55, 2.38, 4, 1], [-0.35, 0.72, 4, 2], [4.2, 0.72, 4, 2]]:
		for r in int(q[3]):
			for c in int(q[2]):
				if FX.hs(c + r * 7, float(q[0])) < 0.22 or ((r == 0 or r == int(q[3]) - 1) and (c == 0 or c == int(q[2]) - 1)):
					continue
				var a: float = float(q[0]) + (c + 0.5 * (r % 2)) * 0.155
				var z: float = float(q[1]) + r * 0.085
				if open.call(a, z) or open.call(a + 0.14, z) or z + 0.08 > face_h(a) - 0.03 or z + 0.08 > face_h(a + 0.14) - 0.03:
					continue
				var k := 0.85 + 0.25 * FX.hs(c + r * 5, float(q[0]) + 2.0)
				M.dpoly(pt, T, [Vector3(x, a, z), Vector3(x, a + 0.140, z), Vector3(x, a + 0.140, z + 0.070), Vector3(x, a, z + 0.070)], Color(0.47 * k, 0.33 * k, 0.26 * k), n)
	for q: Array in [[-4.6, 0.95, -0.35, -0.5], [-0.9, 2.55, 0.25, -0.7], [1.9, 1.3, 0.3, -0.6], [3.3, 1.0, -0.3, -0.55], [-2.4, 1.05, 0.3, -0.45]]:
		var a := Vector2(q[0], q[1])
		for i in 5:
			var b := a + Vector2(float(q[2]) * (0.10 + 0.25 * FX.hs(i, float(q[0]))), float(q[3]) * 0.22)
			if not open.call(b.x, b.y) and a.y < face_h(a.x) and b.y > 0.05:
				M.dline(pt, T, Vector3(x, a.x, a.y), Vector3(x, b.x, b.y), Color8(82, 74, 62), n)
			a = b

static func room(S: Array, T: Dictionary) -> void:
	var pt := M.part(S, 0)
	var f := [Vector3(TH, -5.6, 0.003), Vector3(8.0, -5.6, 0.003), Vector3(8.0, 4.8, 0.003), Vector3(TH, 4.8, 0.003)]
	M.dpoly(pt, T, f, Color8(112, 110, 101), Z)
	for i in range(1, 6):
		M.dline(pt, T, Vector3(TH + 1.33 * i, -5.6, 0.004), Vector3(TH + 1.33 * i, 4.8, 0.004), Color8(96, 94, 86), Z)
	for i in range(1, 8):
		M.dline(pt, T, Vector3(TH, -5.6 + 1.3 * i, 0.004), Vector3(8.0, -5.6 + 1.3 * i, 0.004), Color8(96, 94, 86), Z)
	for q: Array in [[8.08, -0.4, 0.08, 5.36, 0.34], [4.1, -5.68, 4.0, 0.08, 0.30], [4.1, 4.88, 4.0, 0.08, 0.30]]:      # the other walls, cut to a kerb
		M.box(M.part(S, 0), T, Vector3(q[0], q[1], float(q[4]) * 0.5), Vector3(q[2], q[3], float(q[4]) * 0.5), WALL, Vector3(0.01, 0.01, 0.01))
	for q: Array in COVER:      # crates
		var hy: float = q[3]
		for s: float in [-0.5, 0.5]:
			var z: float = float(q[4]) * (1.0 if s < 0.0 else 0.92)
			M.box(M.part(S, 0), T, Vector3(q[0], float(q[1]) + s * hy, z * 0.5), Vector3(q[2], hy * 0.49, z * 0.5), [Color8(48, 44, 32), Color8(66, 61, 45), Color8(84, 78, 58), Color8(102, 95, 71), Color8(118, 110, 83), Color8(140, 131, 100)], Vector3(0.012, 0.012, 0.012))
			for e: float in [0.25, 0.75]:
				M.dline(M.part(S, 0), T, Vector3(float(q[0]) - float(q[2]) - 0.002, float(q[1]) + s * hy - hy * 0.47, z * e), Vector3(float(q[0]) - float(q[2]) - 0.002, float(q[1]) + s * hy + hy * 0.47, z * e), Color8(56, 51, 38), Vector3(-1, 0, 0))

# ---------------------------------------------------------------- what flies out of it: simulated once, and nothing comes to rest where a foot will stand
static func rubble() -> void:
	var feet: Array = []
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) > HIT:
					feet.append(q.s + R.fwd(q.y, 0) * 0.04)
	for i in 54:
		var best: Dictionary = {}
		for e in 26:
			var sd := i * 1.37 + e * 7.7
			var big := i < 9
			var h := Vector3(0.10 + 0.06 * FX.hs(i, sd), 0.10 + 0.09 * FX.hs(i, sd + 1.0), 0.07 + 0.05 * FX.hs(i, sd + 2.0)) if big else Vector3.ONE * (0.022 + 0.050 * pow(FX.hs(i, sd + 3.0), 2.0)) * Vector3(1.0, 1.3, 0.8)
			var p := Vector3(0.05, (FX.hs(i, sd + 4.0) - 0.5) * 1.1, 0.15 + 1.85 * FX.hs(i, sd + 5.0))
			var out := i % 9 == 8      # a few come back out
			var sp := (2.6 + 3.4 * FX.hs(i, sd + 6.0)) * (0.8 if big else 1.25)
			var v := Vector3(-0.35 * sp if out else sp, p.y * 2.6 + (FX.hs(i, sd + 7.0) - 0.5) * 3.0, 0.6 + 1.6 * FX.hs(i, sd + 8.0))
			var w := Vector3(FX.hs(i, sd + 9.0) - 0.5, -1.0, FX.hs(i, sd + 10.0) - 0.5) * (7.0 if big else 14.0)
			var run := fly(p, v, w, h)
			var q: Vector3 = run[-1].origin
			var d := 9.0
			for f: Vector3 in feet:
				d = minf(d, Vector2(f.x - q.x, f.y - q.y).length() - maxf(h.x, h.y))
			for f: Array in COVER:
				d = minf(d, maxf(absf(q.x - float(f[0])) - float(f[2]), absf(q.y - float(f[1])) - float(f[3])) - 0.05)
			if q.x > 7.8 or absf(q.y + 0.4) > 5.0 or (absf(q.x) < 0.3 and absf(q.y) > 0.5):
				d = -1.0
			if best.is_empty() or d > float(best.d):
				best = {"d": d, "h": h, "run": run}
			if d > 0.20:
				break
		if float(best.d) > 0.09:
			bits.append(best)

static func fly(p: Vector3, v: Vector3, w: Vector3, h: Vector3) -> Array:
	var o: Array = []
	var b := Basis(Vector3(0.3, 1, 0.2).normalized(), w.x)
	var dt := 1.0 / 60.0
	for n in 110:
		o.append(Transform3D(b, p))
		v.z -= 9.8 * dt
		p += v * dt
		var e := absf(b.x.z) * h.x + absf(b.y.z) * h.y + absf(b.z.z) * h.z      # lowest corner
		if w.length() > 0.01:
			b = (Basis(w.normalized(), w.length() * dt) * b).orthonormalized()
		if p.z < e:
			p.z = e
			if v.z < 0.0:
				v.z *= -0.26 if v.z < -0.8 else 0.0
			var k := 1.0 - 7.0 * dt
			v.x *= k
			v.y *= k
			w *= 1.0 - 9.0 * dt
			if v.length() < 1.3:      # settles on the face it is nearest to
				var up := b.z if absf(b.z.z) > maxf(absf(b.x.z), absf(b.y.z)) else (b.x if absf(b.x.z) > absf(b.y.z) else b.y)
				up *= signf(up.z)
				var ax := up.cross(Z)
				if ax.length() > 0.002:
					b = (Basis(ax.normalized(), minf(ax.length(), 1.0) * 0.22) * b).orthonormalized()
				v *= 0.90
	return o

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	room(S, T)
	wall(S, T, t)
	if t >= HIT:
		var d := (t - HIT) * 60.0
		for q: Dictionary in bits:
			var run: Array = q.run
			var i := mini(int(d), run.size() - 2)
			var X: Transform3D = (run[i] as Transform3D).interpolate_with(run[i + 1], clampf(d - i, 0.0, 1.0))
			var n := S.size()
			M.box(M.part(S, 0), T, Vector3.ZERO, q.h, BLOCK if float((q.h as Vector3).x) > 0.09 else CORE, (q.h as Vector3) * 0.22)
			R._move(S, n, S.size(), X)
	for i in FOES.size():
		V.build(S, T, foe(i, t))
	R._move(S, first, S.size(), world())

# ================================================================ charges, blast, fire
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	var p0 := one(0, t)
	var load := ["breach", "breach", "breach"]
	for n in 3:
		var u := t - float(CH[n][3])
		if u > GRIP + 0.04:
			load[CH[n][1]] = ""
			if u < STUCK:
				GR.charge(S, T, held(n, p0, t), "breach", {"root": p0.root})
			elif t < HIT:
				var arm := R.ss(STUCK + 0.03, STUCK + 0.22, u)
				var lit := 1.0
				if t > HIT - 1.0:
					lit = GR.beep(t - HIT + 1.0, 1.0)
				GR.charge(S, T, stuck(n), "breach", {"armed": arm, "stuck": R.ss(STUCK, STUCK + 0.09, u), "lit": lit})
	GR.mount(S, T, p0, load)
	var pt := M.part(S, 8)
	blast(S, T, pt, t - HIT)
	for s: Dictionary in rounds:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.2:
			continue
		var p: Vector3 = s.p
		var x: Vector3 = s.d
		var L: float = s.L
		if d < 0.03:
			R.puff(pt, p + x * 0.03, 0.045, Color(1.0, 0.36, 0.14, 0.50))
		if d < 0.34:
			var u := d / 0.34
			for j in 2:
				R.puff(pt, p + x * (0.06 + (0.12 + 0.12 * j) * sqrt(u)) + Vector3(0, 0, 0.02 + 0.12 * u), 0.032 + 0.055 * sqrt(u), Color(0.80, 0.82, 0.84, 0.13 * (1.0 - u)))
		if s.tr:
			var a := 0.12 + VT * d
			if a < L:
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.6), 0.012)
		G.soft(pt, p + x * L, d - L / VT, 0.14, Vector3(0.18, 0, 0.10), 0.40, 0.15)
		if d < 0.8:
			var hh := float((int(s.j) * 37 + int(s.i) * 5) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for s: Dictionary in foeshots:
		var d := t - float(s.t)
		if d < 0.0 or d > 0.8:
			continue
		var p: Vector3 = s.a
		var x := ((s.b as Vector3) - p).normalized()
		var L := p.distance_to(s.b)
		if d < 0.045:
			R.puff(pt, p + x * 0.06, 0.12, Color(1.0, 0.80, 0.38, 0.55))
			R.puff(pt, p + x * 0.04, 0.055, Color(1.0, 0.97, 0.82, 0.9))
		var a := VT * d
		if a < L:
			M.cyl(pt, T, p + x * (a + minf(L, a + 1.2)) * 0.5, x, 0.011, (minf(L, a + 1.2) - a) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
		else:      # into the plaster
			G.soft(pt, s.b, d - L / VT, 0.16, Vector3(0.35, 0, 0.05), 0.5, 0.18)
			R.sparks(S, T, s.b, d - L / VT, 4, 2.4, Vector3(1, 0, 0.2), 0.25, int(s.j) + int(s.i) * 5)
	for c: Dictionary in acts:
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.4 and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					G.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.09, -R.fwd(q.y, 0) * 0.12, 0.34, 0.11)
	for i in FOES.size():
		var d := t - float(FOES[i].end)
		if d > 0.0 and d < 1.8:
			if i > 1:
				V.hurt(S, T, (falls[i][0].pel as Vector3) + Vector3(0.1, 0, 0.45), (FOES[i].push as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.28, 0.8)
	R._move(S, first, S.size(), world())

static func blast(S: Array, T: Dictionary, pt: Dictionary, d: float) -> void:
	if d < 0.0 or d > 3.6:
		return
	if d < 0.055:      # two frames of light at the three charges
		for n in 3:
			var c: Vector3 = stuck(n).p
			R.puff(pt, c - Vector3(0.10, 0, 0), 0.62, Color(1.0, 0.74, 0.36, 0.30))
			R.puff(pt, c - Vector3(0.12, 0, 0), 0.30, Color(1.0, 0.95, 0.80, 0.92))
	for n in 3:
		var c: Vector3 = stuck(n).p
		R.sparks(S, T, c + Vector3(0.1, 0, 0), d, 12, 9.0, Vector3(1.0, 0, 0.1), 0.42, n * 5 + 2)
		R.sparks(S, T, c - Vector3(0.1, 0, 0), d, 6, 5.0, Vector3(-1.0, 0, 0.1), 0.30, n * 7 + 3)
	if d < 0.40:      # pressure ring that runs out over the ground on both sides
		var g := d / 0.40
		var r := 0.5 + 3.6 * sqrt(g)
		for j in 26:
			var a := TAU * j / 26.0
			R.puff(pt, Vector3(cos(a) * r * (1.0 if cos(a) > 0.0 else 0.62), sin(a) * r * 0.8, 0.06), 0.16 + 0.26 * g, Color(0.70, 0.66, 0.56, 0.15 * (1.0 - g)))
	var dc := Color(0.68, 0.64, 0.55)
	for j in 38:      # dust: a jet into the room that rolls up and thins out, less of it back along the wall
		var h := FX.hs(j, 2.0)
		var h2 := FX.hs(j, 6.0)
		var back := j % 5 == 4
		var life := 1.5 + 1.9 * h2
		var a := d - 0.015 * (j % 4)
		if a < 0.0 or a > life:
			continue
		var g := a / life
		var x := (0.4 + 3.6 * h) * (1.0 - exp(-3.6 * a))
		var c := Vector3(0.15 + x, (h2 - 0.5) * (0.9 + 0.75 * x), 0.25 + 1.5 * FX.hs(j, 9.0) * (0.5 + 0.5 * exp(-a)) + 0.30 * a)
		if back:
			c = Vector3(-0.25 - 0.30 * x, (h2 - 0.5) * (1.0 + 1.1 * x), 0.20 + 0.9 * h + 0.25 * a)
		R.puff(pt, c, 0.26 + 0.62 * sqrt(g), Color(dc.r, dc.g, dc.b, (0.20 if not back else 0.14) * minf(1.0, a * 14.0) * pow(1.0 - g, 1.3)))
	for j in 10:      # what trickles from the broken edge afterwards
		var a := d - 0.35 - 0.21 * j
		if a > 0.0 and a < 0.62:
			var y := (FX.hs(j, 12.0) - 0.5) * 0.7
			var z := 2.14 - 4.9 * a * a
			if z > 0.02:
				M.box(pt, T, Vector3(0.02, y, z), Vector3(0.018, 0.022, 0.014), CORE, Vector3(0.004, 0.004, 0.004), {"edge": false})
