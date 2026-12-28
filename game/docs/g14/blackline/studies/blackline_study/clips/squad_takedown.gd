extends RefCounted
## Six sentries, six machines behind them. They creep up dark and low, rise together, and all six men die in the same tenth of a second: three by the neck, three by the blade.
## The bodies are laid down without a sound; whoever has its hands free first takes up the watch over the others. One-shot. VICTIM = soldier | blood | robot | none.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const V = preload("../victims.gd")
const Q = preload("squad_patrol.gd")
const C = preload("squad_creep.gd")
const Neck = preload("neck_snap.gd")
const Stab = preload("sneak_grab_stab.gd")
const LEN := 6.0
const K := 2.62                # the kill

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: six silent kills", "len": LEN, "loop": false, "cw": 128, "ch": 74, "px": 0.47, "py": 0.58}

## x y yaw = where it stands when it strikes; s = knife; o = its own delay round the kill, r = its own pace; walk = creep distance; man = how he looks about, ay = its watch afterwards (seconds from having its hands free)
static func cast() -> Array:
	return [
		{"x": -0.55, "y": -3.95, "yaw": -0.20, "s": 0, "o": 0.02, "r": 1.03, "walk": 1.70, "side": 0.20, "man": [0.45, 1.1, 0.0], "ay": [[0.08, 0.0], [0.60, -0.62], [1.05, -0.66], [1.45, -0.48]], "sink": 0.80},
		{"x": -0.30, "y": -2.35, "yaw": 0.06, "s": 1, "o": -0.02, "r": 1.02, "walk": 1.55, "side": -0.12, "man": [-0.50, 0.8, 0.9], "ay": [[0.05, 0.0], [0.50, -0.22]], "sink": 0.90},
		{"x": -0.75, "y": -0.72, "yaw": -0.07, "s": 0, "o": -0.03, "r": 0.98, "walk": 1.60, "side": 0.10, "man": [0.30, 1.3, 2.0], "ay": [[0.15, 0.0], [0.50, 0.24], [0.80, 0.24], [1.36, -0.34]], "sink": 0.76},
		{"x": -0.25, "y": 0.90, "yaw": 0.10, "s": 1, "o": 0.03, "r": 1.05, "walk": 1.75, "side": -0.15, "man": [0.55, 0.9, 3.1], "ay": [[0.05, 0.0], [0.52, 0.25]], "sink": 0.88},
		{"x": -0.62, "y": 2.52, "yaw": -0.04, "s": 1, "o": 0.00, "r": 0.99, "walk": 1.50, "side": 0.14, "man": [-0.35, 1.2, 4.2], "ay": [[0.04, 0.0], [0.42, 0.12]], "sink": 0.92},
		{"x": -0.35, "y": 4.10, "yaw": 0.22, "s": 0, "o": 0.04, "r": 1.00, "walk": 1.65, "side": -0.20, "man": [0.40, 1.0, 5.0], "ay": [[0.06, 0.0], [0.62, 0.55], [1.00, 0.60], [1.39, 0.42]], "sink": 0.82}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var i := 0
	for q: Dictionary in cast():
		var a := q.duplicate()
		var yaw: float = q.yaw
		var F := Vector2(q.x, q.y)
		a["X"] = V.place(yaw, Vector3(q.x, q.y, 0))
		a["clip"] = Stab if q.s else Neck
		var hit: float = Stab.STAB if q.s else Neck.SNAP
		a["hit"] = hit
		a["t0"] = K + float(q.o) - hit / float(q.r)              # the takedown clip begins
		a["t1"] = K + float(q.o) + ((a.clip.LEN as float) - hit) / float(q.r)      # and ends
		var p0 := F - Vector2(cos(yaw), sin(yaw)) * float(q.walk) + Vector2(-sin(yaw), cos(yaw)) * float(q.side)
		var s: float = a.t0
		var arr := s - 0.24
		var n := 4
		var d0 := arr - n * 0.62
		a["in"] = Q.compile({"seed": 0.7 + i * 1.3, "h": [[0.0, yaw]], "w": [[0.0, 1.0]], "z": [[s - 0.95, 0.75 + 0.012 * (i % 3)], [s - 0.12, 0.945]], "look": [[0.0, 0.0]],
			"ay": [[0.0, 0.0]], "gp": [[0.0, -0.02], [s - 0.5, -0.02], [s - 0.1, 0.0]], "go": [{"a": d0, "b": arr, "n": n, "ft": "r" if i % 2 == 0 else "l", "ra": 0.30, "rb": 0.40, "pts": [p0, F]}]})
		var g: Vector2 = a.clip.ground(a.clip.LEN)
		var P: Vector3 = (a.X as Transform3D) * Vector3(g.x, g.y, 0)
		var e: float = a.t1
		a["out"] = Q.compile({"seed": 2.1 + i * 1.7, "at": Vector2(P.x, P.y), "h": [[0.0, yaw]], "w": [[0.0, 1.0]], "z": [[e + 0.05, 0.945], [e + 0.75, q.sink]], "ay": (q.ay as Array).map(func(x): return [e + float(x[0]), x[1]]), "gp": [[0.0, 0.0]],
			"go": [{"a": -9.0, "b": -8.0, "n": 2, "ft": "l", "pts": [Vector2(P.x - 0.4, P.y), Vector2(P.x, P.y)]}]})
		acts.append(a)
		i += 1

## This one's time inside its takedown clip.
static func own(a: Dictionary, t: float) -> float:
	return (t - K - float(a.o)) * float(a.r) + float(a.hit)

static func struck(a: Dictionary, u: float) -> Dictionary:
	var g: Vector2 = a.clip.ground(u)
	var p: Dictionary = a.clip.pose(u)
	p["root"] = (a.X as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(g.x, g.y, 0))
	return p

static func one(i: int, t: float) -> Dictionary:
	setup()
	var a: Dictionary = acts[i]
	var u := own(a, t)
	var p := {}
	if u < 0.0:
		p = C.low(a.in, t)
		var w := R.ss(-0.10, 0.0, u)
		if w > 0.0:
			p = R.mix(p, struck(a, 0.0), w)
	elif u < float(a.clip.LEN):
		p = struck(a, u)
	else:
		var w := R.ss(0.0, 0.25, t - float(a.t1))
		p = C.low(a.out, t)
		if w < 1.0:
			p = R.mix(struck(a, a.clip.LEN), p, w)
	p["lit"] = float(p.get("lit", 1.0)) * lerpf(0.16, 1.0, R.ss(float(a.t1) - 0.5, float(a.t1) + 0.1, t))      # dark until its man is down
	return p

static func squad(t: float) -> Array:
	return range(6).map(func(i): return one(i, t))

## A sentry who suspects nothing: looks about, shifts his weight. All of it has died away when the hands arrive.
static func man(i: int, t: float) -> Dictionary:
	var a: Dictionary = acts[i]
	var u := own(a, t)
	var v: Dictionary = a.clip.him(maxf(u, 0.0)).duplicate()
	var q: Array = a.man
	var idle := 1.0 - R.ss(-0.10, 0.55, u)
	if idle > 0.0:
		var s := sin(t * float(q[1]) * 2.0 + float(q[2]))
		v["hyaw"] = float(v.get("hyaw", 0.0)) + float(q[0]) * s * idle
		v["cyaw"] = float(v.get("cyaw", 0.0)) + 0.10 * float(q[0]) * sin(t * float(q[1]) * 2.0 + float(q[2]) - 0.5) * idle
		v["hpitch"] = float(v.get("hpitch", 0.0)) + 0.05 * sin(t * 1.7 + float(q[2])) * idle
		v["pel"] = (v.pel as Vector3) + Vector3(0, 0.018 * sin(t * 1.3 + float(q[2])), 0.003 * sin(t * 2.6 + float(q[2]))) * idle
	return v

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	for i in 6:
		var a: Dictionary = acts[i]
		var X: Transform3D = a.X
		var u := own(a, t)
		if u > 0.0 and u < float(a.clip.LEN):
			var w := (R.ss(0.05, 0.25, u) * (1.0 - R.ss(3.60, 3.84, u))) if a.s else (R.ss(0.04, 0.2, u) * (1.0 - R.ss(2.74, 2.93, u)))
			sling(S, T, struck(a, u), w)
		if V.none():
			continue
		var v := V.bake(man(i, t))
		v.root = X
		var N := X.basis
		if a.s:
			v.wet = Stab.wet(maxf(u, 0.0))
			V.build(S, T, v)
			if u > Stab.STAB:
				V.hurt(S, T, X * (V.pt(Stab.alive(Stab.STAB), "chest", V.NECK_R) as Vector3), N * Vector3(0.1, 1.0, 0.25), u - Stab.STAB, 0.7, 3 + i)
			if u > Stab.OUT:
				V.hurt(S, T, X * (V.pt(Stab.him(Stab.OUT + 0.02), "chest", V.NECK_R) as Vector3), N * Vector3(-0.2, 1.0, 0.35), u - Stab.OUT - 0.02, 1.0, 5 + i)
			V.stain(S, T, X * Vector3(0.86, -0.16, 0), 0.11 * R.ss(2.7, 4.1, u))
			V.thud(S, X * Vector3(1.25, -0.15, 0), u - 2.35, 0.13)
		else:
			if V.robot():
				v.wet = [["head", Vector3(-0.01, 0.055, 0.010), Vector3(0, 1, -0.1), 0.040 * R.ss(Neck.SNAP, Neck.SNAP + 0.06, u)]]
			V.build(S, T, v)
			if V.robot() and u > Neck.SNAP:
				V.hurt(S, T, X * (V.pt(Neck.alive(Neck.SNAP), "chest", V.NECK_R) as Vector3), N * Vector3(0.2, 1.0, 0.5), u - Neck.SNAP, 0.9, 4 + i)
			V.thud(S, X * Vector3(1.05, 0.05, 0), u - 1.92, 0.12)

## The sling of the takedown clips, on a machine placed by its root.
static func sling(S: Array, T: Dictionary, p: Dictionary, w: float) -> void:
	if w <= 0.02:
		return
	var X: Transform3D = p.root
	var f := R.frames(p, T)
	var q: Array = [X * (B.bp(f.rifle, Vector3(0.05, 0.0, 0.036)) as Vector3)]
	for c: Vector3 in [Vector3(-0.02, 0.092, 0.430), Vector3(0.120, 0.030, 0.345), Vector3(0.138, -0.075, 0.150), Vector3(0.030, -0.158, 0.080), Vector3(-0.115, -0.090, 0.060)]:
		q.append(X * (B.bp(f.chest, c) as Vector3))
	q.append(X * (B.bp(f.rifle, Vector3(0.62, 0.0, 0.045)) as Vector3))
	B.cable(R.M.part(S, 6), T, q, 0.0075)
