extends RefCounted
## Surrounded and nearly done: six back to back in a knot, firing in every direction. One runs dry and reloads (full_reload's hands) while the neighbours on both sides
## step round and take its sector; another is shot up, one leg dead, lights failing, and still fires from its knee. Loop.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const Q = preload("squad_patrol.gd")
const Rel = preload("full_reload.gd")
const PF = preload("prone_fire.gd")
const LEN := 5.4
const RL := 1.50               # the reload starts here
const RING := 0.80
const HURT := 4                # this one is wrecked

static var acts: Array = []

static func info() -> Dictionary:
	return {"title": "Squad: last stand", "len": LEN, "loop": true, "cw": 84, "ch": 62, "px": 0.5, "py": 0.62}

## a = bearing, r = distance from the middle, b bursts, ay = aim off the bearing, h = the feet turn, ex = the steps for that
static func cast() -> Array:
	return [
		{"a": 4.0, "r": 0.84, "b": [[0.22, 4], [0.86, 3], [4.36, 4], [4.98, 3]], "ay": [[0.0, 0.10], [0.62, 0.10], [0.74, -0.14], [1.16, -0.14], [1.44, 0.0], [4.0, 0.0], [4.22, -0.16], [4.76, -0.16], [4.88, 0.10]]},
		{"a": 62.0, "r": 0.80, "b": [[0.10, 3], [0.66, 2], [1.62, 4], [2.22, 3], [2.84, 4], [3.42, 3], [4.44, 3], [5.02, 2]], "h": [[1.14, 0.0], [1.56, -0.42], [3.92, -0.42], [4.34, 0.0]], "ex": [[1.10, 1.32, "r"], [1.36, 1.56, "l"], [3.88, 4.08, "l"], [4.12, 4.34, "r"]],
			"ay": [[0.0, -0.06], [0.48, -0.06], [0.58, 0.16], [1.06, 0.16], [1.50, -0.10], [2.02, -0.10], [2.14, 0.20], [2.60, 0.20], [2.72, -0.22], [3.18, -0.22], [3.30, 0.24], [3.80, 0.20], [4.30, 0.12], [4.76, 0.12], [4.88, -0.06]]},
		{"a": 121.0, "r": 0.84, "b": [[0.38, 3], [1.06, 4], [1.88, 2], [2.44, 3], [3.20, 4], [4.04, 3], [4.76, 4]], "ay": [[0.0, 0.05], [0.84, 0.05], [0.96, -0.24], [1.62, -0.24], [1.74, 0.18], [2.90, 0.18], [3.05, -0.10], [3.76, -0.10], [3.90, 0.28], [4.46, 0.28], [4.60, 0.05]]},
		{"a": 181.0, "r": 0.80, "b": [[0.04, 4], [0.72, 3], [1.44, 3], [2.14, 4], [2.98, 2], [3.52, 3], [4.20, 4], [4.90, 3]], "ay": [[0.0, -0.10], [0.50, -0.10], [0.62, 0.16], [1.80, 0.16], [1.98, -0.26], [2.70, -0.26], [2.84, 0.05], [3.92, 0.05], [4.06, 0.22], [4.62, 0.22], [4.76, -0.10]]},
		{"a": 241.0, "r": 0.92, "b": [[0.56, 2], [1.34, 3], [2.30, 2], [3.06, 3], [4.10, 2], [4.62, 3]], "k": [[0.0, 1.0]], "ay": [[0.0, 0.12], [1.02, 0.12], [1.22, -0.14], [2.02, -0.14], [2.20, 0.16], [2.72, 0.16], [2.94, -0.05], [3.74, -0.05], [3.96, 0.12]]},
		{"a": 303.0, "r": 0.80, "b": [[0.28, 3], [0.98, 2], [1.78, 3], [2.36, 4], [3.02, 3], [3.60, 4], [4.66, 3]], "h": [[1.24, 0.0], [1.64, 0.40], [3.98, 0.40], [4.40, 0.0]], "ex": [[1.20, 1.40, "l"], [1.44, 1.66, "r"], [3.94, 4.16, "r"], [4.20, 4.40, "l"]],
			"ay": [[0.0, 0.08], [0.60, 0.08], [0.74, -0.18], [1.20, -0.18], [1.62, 0.14], [2.10, 0.14], [2.24, -0.20], [2.78, -0.20], [2.90, 0.22], [3.36, 0.22], [3.48, -0.04], [4.0, -0.04], [4.44, -0.14], [5.0, -0.14], [5.14, 0.08]]}]

static func setup() -> void:
	if not acts.is_empty():
		return
	var i := 0
	for q: Dictionary in cast():
		var a := q.duplicate()
		var al := deg_to_rad(float(q.a))
		a["at"] = Vector2(cos(al), sin(al)) * float(q.r)
		a["go"] = [{"a": -9.0, "b": -8.0, "n": 2, "ft": "l", "pts": [a.at - Vector2(0.4, 0), a.at]}]
		var h: Array = [[-10.0, al]]
		for k: Array in q.get("h", []):
			h.append([k[0], al + float(k[1])])
		a["h"] = h
		a["w"] = [[0.0, 1.0]]
		a["seed"] = i * 1.7
		a["still"] = 1
		if q.has("k"):
			a["k"] = [[-9.0, 1.0]]
		a["shots"] = Q.bursts(q.b)
		a["tr"] = Q.trac(q.b)
		var plan := a.duplicate()
		if q.has("ex"):      # both feet land already turned to where the hips are going
			plan["h"] = [[-10.0, al], [q.ex[0][0], al], [float(q.ex[0][0]) + 0.05, h[2][1]], [q.ex[2][0], h[2][1]], [float(q.ex[2][0]) + 0.05, al]]
		var c := Q.compile(plan)
		c["h"] = h
		acts.append(c)
		i += 1

## Recoil and breath run on over the seam: the actor is asked with its shots repeated once before the loop.
static func looped(c: Dictionary) -> Dictionary:
	var d := c.duplicate()
	d["shots"] = (c.shots as Array).map(func(x): return float(x) - LEN) + (c.shots as Array)
	return d

static func life(t: float, i: int) -> float:
	return sin(TAU * t / LEN * (5 + i % 3) + i * 1.7)

static func one(i: int, t: float) -> Dictionary:
	t = fposmod(t, LEN)
	var c: Dictionary = acts[i]
	var p := Q.actor(looped(c), t)
	p["pel"] = (p.pel as Vector3) + Vector3(0, 0, 0.0025 * life(t, i))
	p["cpitch"] = float(p.cpitch) + 0.006 * life(t + 0.1, i)
	if i == 0 and t > RL - 0.2 and t < RL + Rel.LEN:
		p = reload(p, t)
	else:
		if i == 0:
			p["loose"] = lying()
		var ay := Q.key(c, "ay", t)
		var slow := Q.kicks(looped(c).shots, t, 0.11)
		var k := Q.kicks(looped(c).shots, t, 0.040)
		var pu := 0.006 * k + 0.009 * slow
		if i == HURT:
			hurt(p, t)
			pu += 0.012 * twitch(t)
		R.sight(p, Vector3(cos(ay) * cos(pu), sin(ay) * cos(pu), sin(pu)), 0.016 * k)
	return p

## full_reload's hands and rifle on this one's feet. He has fired his last round, so the clip's own two shots are skipped: we enter it when they have settled.
static func reload(p: Dictionary, t: float) -> Dictionary:
	var q := Rel.pose(clampf(t - RL, 0.20, Rel.LEN))
	var w := R.ss(RL - 0.2, RL + 0.2, t)
	var o: Dictionary = R.mix(p, q, w) if w < 1.0 else R.full(q)
	o["root"] = p.root
	var l: Array = q.get("loose", []).duplicate()
	if t - RL > 1.3 and l.size() >= 2:      # landed: they are the ones on the ground now
		l = l.slice(2)
	o["loose"] = l + lying()
	return o

## The two empties of the last reload: the new ones drop onto exactly the same spots, so nothing appears or vanishes over the loop.
static func lying() -> Array:
	return [Rel.fallen(0, Rel.LEN), Rel.fallen(1, Rel.LEN)]

static func twitch(t: float) -> float:      # a servo that keeps failing
	var o := 0.0
	for q: float in [0.92, 1.86, 2.02, 3.58, 5.02]:
		var d := t - q
		if d > 0.0 and d < 0.5:
			o += exp(-d / 0.09) * sin(d * 52.0)
	return o

## Shot up: sags to its left, dead leg stretched out to the side, head still in the gun, lights failing.
static func hurt(p: Dictionary, t: float) -> void:
	var j := twitch(t)
	var sag := 0.5 + 0.5 * sin(TAU * t / LEN * 2.0)
	p["pel"] = (p.pel as Vector3) + Vector3(-0.015, -0.010 - 0.006 * sag, -0.030 - 0.010 * sag)
	p["proll"] = float(p.proll) - 0.10
	p["croll"] = float(p.croll) - 0.13 - 0.02 * sag + 0.03 * j
	p["cpitch"] = float(p.cpitch) - 0.06 - 0.02 * sag
	p["hroll"] = float(p.hroll) + 0.05 * j
	p["fl"] = Vector3(0.62, -0.42, 0.105)
	p["flyaw"] = -0.75
	p["flpitch"] = 0.95 + 0.05 * j
	p["kl"] = Vector3(0.4, -0.5, 1.0)
	p.erase("cl")
	PF.kfloor(p, "r", 0.060)
	var f := 0.55 + 0.35 * sin(t * TAU / LEN * 17.0) * sin(t * TAU / LEN * 7.0 + 0.6)
	if int(t * 25.0) % 13 in [2, 3, 8]:
		f *= 0.12
	p["lit"] = f

static func squad(t: float) -> Array:
	setup()
	return range(6).map(func(i): return one(i, t))

static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	t = fposmod(t, LEN)
	for i in 6:
		var c: Dictionary = acts[i]
		R.shots(S, T, t, LEN, c.shots, c.tr, func(t0): return R.rifle_muzzle(one(i, t0)))
	# the wreck smokes and spits
	var p := one(HURT, t)
	var X: Transform3D = p.root
	var f := R.frames(p)
	R.smoke(S, X * (B.bp(f.chest, Vector3(-0.10, -0.12, 0.30)) as Vector3), t + LEN * 2.0, 0.065, 25.0 / LEN, Color(0.36, 0.36, 0.37, 0.23), 0.60)
	for q: float in [0.92, 1.86, 3.58, 5.02]:
		R.sparks(S, T, X * (f.knee_l as Vector3), t - q, 7, 1.8, Vector3(0.2, -0.3, 1.0), 0.35, int(q * 10))
