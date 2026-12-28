extends RefCounted
## Extraction. The ship waits on its legs with the ramp down and its rear guns firing over the robots' heads. The team falls back in bounds: the four furthest out break off
## while the line behind them fires, then the line goes, then the last two. Between them one robot drags a cripple up the ramp by the harness. The last man backs up the ramp
## with aimed shots while the ship is already climbing. One-shot. Ground, ramp and ship are shared with ship_load, the enemy with ship_land_storm.
const R = preload("../rig.gd")
const B = preload("../blackline_model.gd")
const K = preload("../veh_kit.gd")
const D = preload("../dropship2.gd")
const Q = preload("squad_patrol.gd")
const FX = preload("../ship_fx.gd")
const H = preload("ship_load.gd")
const L_ = preload("ship_land_storm.gd")
const G = preload("battle_18.gd")
const V = preload("../victims.gd")
const DC = preload("drag_cripple.gd")
const M = R.M
const Z := Vector3(0, 0, 1)
const LEN := 17.0
const LIFT := 12.9
const LASTMAN := 9
const PULLER := 10
const CRIPPLE := 11
const CAM := [[0.0, -24.5], [4.0, -23.0], [8.0, -21.0], [12.0, -18.5], [15.0, -15.5], [17.0, -13.5]]

static func info() -> Dictionary:
	return {"title": "Dropship: extraction", "len": LEN, "loop": false, "cw": 456, "ch": 290, "px": 0.5, "py": 0.62, "views": [292, 225], "K": 4}

static func ground(t: float) -> Vector2:
	return Vector2(Q.c1(CAM, t), 0)

# ================================================================ the ship
static func path() -> Dictionary:
	return FX.path("extract", [[0.0, 0.0, 0.0, 0.0, 0.0], [LIFT, 0.0, 0.0, 0.0, 0.0], [14.1, 0.05, 0.0, 0.75, 0.0], [15.4, 0.9, 0.0, 3.0, 0.0], [17.0, 4.6, 0.0, 6.6, 0.0], [18.6, 12.0, 0.0, 10.0, 0.0], [20.0, 22.0, 0.0, 12.0, 0.0]], 20.0, {"nose": 0.7, "out": true})

static var _fly := {}
static func state(t: float) -> Dictionary:      # in the world; scene() moves it under the camera
	var key := int(round(t * 1000.0))
	if _fly.has(key):
		return _fly[key]
	var st := FX.fly(path(), t, {})
	if t < LIFT:
		st.X = Transform3D.IDENTITY
	st["gear"] = 1.0 - R.ss(LIFT + 1.7, LIFT + 3.6, t)
	st["door"] = 1.0
	st["ramp"] = 1.0
	var up := R.ss(LIFT - 1.3, LIFT - 0.1, t)
	var pl: Array = []
	for i in 4:
		pl.append(lerpf(0.30 + 0.015 * sin(t * 3.7 + i), float(st.plumes[i]), up))
	st["plumes"] = pl
	if t < LIFT - 0.6:
		st["tilts"] = [0.0, 0.0, 0.0, 0.0]
	var g: Array = []
	for i in 12:
		g.append(0.0)
	for c: Dictionary in acts:
		if c.has("cl"):
			g[c.i] = R.ss(0.0, 1.0, (t - float(c.cl)) / 0.18)
	st["grips"] = g
	var gu := {}
	for nm: String in GUNS:
		gu[nm] = FX.track(nm, GUNS[nm].look, t, st)
	st["guns"] = gu
	st["spot"] = Transform3D.IDENTITY
	if _fly.size() > 400:
		_fly.clear()
	_fly[key] = st
	return st

static func scene(t: float) -> Dictionary:
	var st := state(t).duplicate()
	var g := ground(t)
	var o := Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0))
	st["X"] = o * (st.X as Transform3D)
	st["spot"] = o
	return st

const GUNS := {
	"rear_l": {"look": [[-2.0, Vector3(-38.5, -6.4, 0.8), 0.6], [6.75, Vector3(-40.0, -9.8, 0.8), 0.5], [10.6, Vector3(-41.6, -3.0, 0.8), 0.6]],
		"b": [[0.55, 4, 0], [1.95, 4, 0], [3.35, 5, 0], [4.70, 4, 0], [6.10, 5, 0], [7.60, 4, 8], [8.75, 4, 8], [9.95, 5, 8], [11.50, 5, Vector3(-41.6, -3.0, 0.6)], [13.30, 5, Vector3(-41.6, -3.0, 0.6)], [14.80, 5, Vector3(-41.6, -3.0, 0.6)]]},
	"rear_r": {"look": [[-2.0, Vector3(-38.6, 6.2, 0.8), 0.6], [7.95, Vector3(-40.0, 9.6, 0.8), 0.5], [12.1, Vector3(-41.8, 3.4, 0.8), 0.6]],
		"b": [[1.20, 4, 3], [2.65, 4, 3], [4.05, 5, 3], [5.40, 4, 3], [7.30, 5, 3], [8.60, 4, 7], [10.45, 5, 7], [11.40, 4, 7], [12.80, 5, Vector3(-41.8, 3.4, 0.6)], [14.20, 5, Vector3(-41.8, 3.4, 0.6)], [15.70, 5, Vector3(-41.8, 3.4, 0.6)]]}}

# ================================================================ the enemy presses in from behind blocks and sandbags
const FOES := [
	{"at": Vector2(-38.5, -6.4), "up": -1.0, "b": [[0.30, 3, Vector3(-25.0, -5.6, 0.2)], [1.60, 4, Vector3(-20.4, -4.4, 0.2)], [3.00, 3, "ship"], [4.30, 4, Vector3(-19.8, -4.2, 0.2)], [5.75, 3, Vector3(-20.6, -4.9, 0.2)]], "duck": [[0.68, 1.45], [2.05, 2.85], [3.4, 4.15], [4.78, 5.6]], "end": 6.38, "push": Vector3(-2.7, -0.4, 0.6)},
	{"at": Vector2(-37.6, -2.6), "up": -1.0, "b": [[0.15, 3, Vector3(-24.6, -3.0, 0.2)], [1.90, 4, Vector3(-21.6, -1.6, 0.1)]], "duck": [[0.55, 1.75]], "end": 2.56, "push": Vector3(-2.2, 0.4, 0.2)},
	{"at": Vector2(-37.9, 2.6), "up": -1.0, "b": [[0.45, 4, Vector3(-24.0, 2.7, 0.2)], [2.00, 3, "ship"], [3.70, 4, Vector3(-20.4, 1.8, 0.2)]], "duck": [[0.95, 1.85], [2.45, 3.5]], "end": 4.42, "push": Vector3(-2.3, -0.4, 0.2)},
	{"at": Vector2(-38.6, 6.2), "up": -1.0, "b": [[0.70, 3, Vector3(-24.4, 5.9, 0.2)], [2.25, 4, "ship"], [3.60, 3, Vector3(-20.3, 4.4, 0.2)], [5.00, 4, Vector3(-19.7, 4.5, 0.2)], [6.60, 3, Vector3(-18.3, 1.5, 0.1)]], "duck": [[1.1, 2.1], [2.75, 3.45], [4.1, 4.85], [5.5, 6.45]], "end": 7.60, "push": Vector3(-2.7, 0.3, 0.6)},
	{"at": Vector2(-41.6, -4.6), "up": 0.4, "b": [[0.95, 3, "ship"], [2.70, 4, Vector3(-22.6, -1.9, 0.1)], [4.45, 3, Vector3(-20.0, -1.7, 0.1)]], "duck": [[1.4, 2.5], [3.2, 4.25]], "end": 5.14, "push": Vector3(-2.0, 0.5, 0.2)},
	{"at": Vector2(-41.8, 0.0), "up": 0.8, "b": [[1.30, 3, "ship"], [3.25, 3, Vector3(-22.4, -0.6, 0.1)], [5.35, 4, "ship"], [7.10, 3, Vector3(-18.0, 0.2, 0.1)], [9.40, 3, Vector3(-17.4, -1.7, 0.1)], [11.10, 4, Vector3(-18.2, 0.8, 0.1)], [13.00, 4, "ship"], [14.45, 3, "ship"]], "duck": [[1.75, 3.05], [3.65, 5.15], [5.85, 6.9], [7.5, 9.2], [9.8, 10.9], [11.55, 12.8], [13.45, 14.25]], "end": 14.93, "push": Vector3(-2.0, -0.4, 0.2)},
	{"at": Vector2(-41.6, 4.4), "up": 0.6, "b": [[1.80, 4, "ship"], [3.95, 3, Vector3(-21.8, 1.9, 0.1)], [5.60, 4, "ship"], [7.90, 3, Vector3(-17.9, 1.7, 0.1)]], "duck": [[2.3, 3.75], [4.4, 5.4], [6.1, 7.7], [8.4, 9.0]], "end": 9.25, "push": Vector3(-2.1, 0.5, 0.2)},
	{"at": Vector2(-40.0, 9.6), "up": 1.0, "b": [[1.50, 3, Vector3(-24.8, 8.4, 0.2)], [3.15, 4, "ship"], [6.20, 3, Vector3(-20.4, 6.9, 0.2)], [8.20, 4, "ship"], [9.85, 3, Vector3(-17.8, 3.6, 0.1)], [12.20, 4, "ship"], [13.35, 3, "ship"]], "duck": [[1.95, 3.0], [3.65, 6.0], [6.65, 8.0], [8.65, 9.7], [10.3, 12.05], [12.65, 13.2]], "end": 13.93, "push": Vector3(-1.9, 0.6, 0.2)},
	{"at": Vector2(-40.0, -9.8), "up": 0.9, "b": [[1.10, 3, Vector3(-25.2, -8.4, 0.2)], [2.95, 4, "ship"], [4.95, 3, Vector3(-20.2, -6.9, 0.2)], [6.95, 4, "ship"], [8.35, 3, Vector3(-18.2, -4.0, 0.1)], [9.55, 4, "ship"]], "duck": [[1.55, 2.8], [3.45, 4.75], [5.4, 6.75], [7.45, 8.2], [8.75, 9.4]], "end": 10.23, "push": Vector3(-2.6, -0.4, 0.6)}]

# ================================================================ the team: r = rack, pos, k = kneels, toe = when it crosses the foot of the ramp, y = lane on the ramp
static func plan() -> Array:
	return [
		{"r": 6, "pos": Vector2(-25.6, 4.6), "k": 1.0, "toe": 4.00, "y": 0.68, "cross": 1.2, "fire": [[0.12, 3, 3]]},
		{"r": 0, "pos": Vector2(-25.8, -4.6), "k": 0.0, "toe": 4.72, "y": 0.68, "cross": 0.9, "fire": [[0.20, 3, 0], [0.62, 2, 1]]},
		{"r": 7, "pos": Vector2(-26.6, 7.9), "k": 0.0, "toe": 5.45, "y": 0.68, "cross": 1.3, "fire": [[0.32, 3, 7], [1.00, 3, 3]]},
		{"r": 1, "pos": Vector2(-26.7, -7.9), "k": 1.0, "toe": 6.15, "y": 0.68, "cross": 0.8, "fire": [[0.42, 3, 8], [1.05, 3, 0]]},
		{"r": 3, "pos": Vector2(-21.2, -2.9), "k": 1.0, "toe": 9.05, "y": -0.64, "cross": -1.3, "fire": [[0.60, 2, 1], [2.30, 3, 1], [4.05, 2, 4], [4.88, 3, 4], [5.55, 3, Vector2(-41.6, -3.6)], [6.25, 3, 5], [6.85, 2, 5]]},
		{"r": 9, "pos": Vector2(-21.1, 3.0), "k": 0.0, "toe": 9.30, "y": 0.66, "cross": 1.4, "fire": [[0.50, 3, 2], [2.20, 3, 2], [3.76, 2, 2], [4.18, 3, 2], [5.10, 3, 6], [5.90, 2, 6], [6.70, 3, 6]]},
		{"r": 4, "pos": Vector2(-21.4, -6.1), "k": 0.0, "toe": 9.80, "y": -0.64, "cross": -1.5, "fire": [[0.45, 3, 0], [1.30, 2, 0], [3.05, 3, 0], [3.75, 3, 8], [4.62, 3, 0], [5.40, 3, 0], [6.35, 2, 8], [7.00, 3, 8]]},
		{"r": 10, "pos": Vector2(-21.5, 6.1), "k": 1.0, "toe": 10.05, "y": 0.66, "cross": 1.6, "fire": [[0.65, 3, 3], [1.25, 2, 3], [2.92, 3, 3], [3.55, 3, 3], [4.55, 2, 7], [5.25, 3, 3], [6.00, 3, 7], [6.75, 2, 3]]},
		{"r": 5, "pos": Vector2(-19.0, -4.5), "k": 1.0, "toe": 11.65, "y": -0.64, "cross": -1.4, "fire": [[2.15, 3, 1], [3.76, 2, 5], [4.35, 3, 5], [5.95, 3, 5], [7.20, 2, 5], [9.02, 3, 6], [9.55, 2, 5]]}]

static var acts: Array = []
static var rounds: Array = []
static var foeshots: Array = []
static var falls: Array = []
static var guns: Array = []

static func aimpt(q) -> Vector3:
	if q is Vector2:
		return Vector3(q.x, q.y, 0.95)
	var a: Vector2 = FOES[int(q)].at
	return Vector3(a.x, a.y, 1.02)

static func setup() -> void:
	if not acts.is_empty():
		return
	var o: Array = []
	for q: Dictionary in plan():
		o.append(runner(q))
	o.append(last())
	o.append(puller())
	o.append({"i": 2, "shots": [], "tr": {}, "mark": []})
	acts = o
	_fly.clear()
	for i in LASTMAN + 1:      # a rifle dips while a friend crosses in front of it, and nobody fires with one near his line
		var c: Dictionary = acts[i]
		var leave: float = 99.0 if i == LASTMAN else float(c.go[0].a)
		var hf: float = c.h[0][1]
		var win: Array = []
		var t := 0.0
		while t < minf(leave, 13.0):
			var a := Q.pos(c, t)
			var d := R.fwd(hf, 0.0)
			for f: Array in c.fire:      # where he is looking just now
				if float(f[0]) > t - 0.4:
					var e := aimpt(f[2])
					d = Vector3(e.x - a.x, e.y - a.y, 0).normalized()
					break
			for j in LASTMAN + 3:
				if j != i and j != CRIPPLE:
					var p := Q.pos(acts[j], t)
					if p.x < a.x + 0.3 and Geometry2D.get_closest_point_to_segment(p, a, a + Vector2(d.x, d.y) * 24.0).distance_to(p) < 0.62:
						if not win.is_empty() and t - float(win[-1][1]) < 0.75:
							win[-1][1] = t
						else:
							win.append([t, t])
						break
			t += 0.05
		var w: Array = [[0.0, 1.0]]
		for q: Array in win:
			if float(q[0]) < 0.4:
				w = [[0.0, 0.0]]
			else:
				w.append_array([[float(q[0]) - 0.36, 1.0], [float(q[0]) - 0.06, 0.0]])
			w.append_array([[float(q[1]) + 0.06, 0.0], [float(q[1]) + 0.38, 1.0]])
		while w.size() > 1 and float(w[-1][0]) > leave - 0.24:
			w.pop_back()
		if i != LASTMAN:
			w.append_array([[leave - 0.20, w[-1][1]], [leave + 0.12, 0.0]])
			c["sul"] = [[0.0, 0.0], [leave - 0.20, 0.0], [leave + 0.14, 1.0]]
			c["lo"] = [[0.0, 1.0], [leave - 0.20, 1.0], [leave + 0.14, 0.0]]
		c["w"] = w
		dips.append([i, win])
		var keep: Array = []
		for b: Array in c.fire:
			var ok := float(b[0]) + 0.08 * int(b[1]) < leave - 0.20
			for q: Array in win:
				if float(b[0]) + 0.08 * int(b[1]) > float(q[0]) - 0.36 and float(b[0]) < float(q[1]) + 0.42:
					ok = false
			if ok:
				keep.append(b)
			else:
				skipped.append([i, b])
		arm(c, keep)
	for n in 3:
		for i in LASTMAN + 1:
			for b: Dictionary in acts[i].bs:
				var m: Dictionary = R.rifle_muzzle(rob(i, b.t))
				var w: Vector3 = b.at - (m.p as Vector3)
				var x: Vector3 = m.x
				var f := w.length() / (w.length() + 1.15)
				b["ay"] = float(b.ay) + f * wrapf(atan2(w.y, w.x) - atan2(x.y, x.x), -PI, PI)
				b["gp"] = float(b.gp) + f * (atan2(w.z, Vector2(w.x, w.y).length()) - asin(clampf(x.z, -1.0, 1.0)))
			G.aimkeys(acts[i])
	for i in acts.size():
		var c: Dictionary = acts[i]
		if i == CRIPPLE:
			c["shots"] = LAPS
			c["tr"] = {0: true, 2: true, 4: true}
			for t0: float in LAPS:
				var m: Dictionary = R.rifle_muzzle(rob(i, t0))
				c.mark.append((m.p as Vector3) + (m.x as Vector3).normalized() * 16.0)
		for j in c.shots.size():
			var t0: float = c.shots[j]
			var m: Dictionary = R.rifle_muzzle(rob(i, t0))
			rounds.append({"t": t0, "i": i, "p": m.p, "d": (m.x as Vector3).normalized(), "y": m.y, "port": m.port, "L": (m.p as Vector3).distance_to(c.mark[j]), "tr": c.tr.has(j), "j": j})
	for i in FOES.size():
		var f: Dictionary = FOES[i]
		var p := foe_up(i, f.end)
		var u: Vector3 = f.push
		falls.append(V.ragdoll(p, {"all": u * 0.30, "chest": u, "sh_l": u * 0.9, "neck": u * 0.8, "crown": u * 0.5}, 2.2, {"tone": 0.45, "fade": 0.22}))
		guns.append(V.toss(V.gun_x(p), u * 0.35 + Vector3(0, 0, 0.8), Vector3(1.5, 3.0 - i % 3, 1.0), 2.0))
		for b: Array in f.b:
			for j in int(b[1]):
				var t0 := float(b[0]) + 0.10 * j
				if t0 >= float(f.end):
					continue
				var a: Vector3 = V.gun_x(foe_up(i, t0)) * Vector3(0.86, 0, 0)
				var ship: bool = b[2] is String
				var e: Vector3
				if ship:      # they go for the rear engines and the tail
					var h := FX.hs(i * 7 + j, b[0])
					e = (state(t0 + 0.3).X as Transform3D) * (Vector3(-9.75, (5.8 + 1.1 * (h - 0.5)) * (1.0 if f.at.y > 0.0 else -1.0), 3.55 + 0.5 * h))
				else:
					e = (b[2] as Vector3) + Vector3(0.6 * sin(j * 2.3 + i), 0.45 * sin(j * 4.1 + i * 2.0), 0.0)
				foeshots.append({"t": t0, "i": i, "a": a, "b": e, "ship": ship, "n": Vector3(-1, 0.2 * signf(e.y), 0.3), "j": j})

static var skipped: Array = []
static var dips: Array = []

static func arm(c: Dictionary, fire: Array) -> void:
	var bs: Array = []
	var mk: Array = []
	for f: Array in fire:
		var walk: bool = c.get("lastman", false) and float(f[0]) > 10.7      # on the move every single round is laid
		if not walk:
			bs.append({"t": float(f[0]), "n": int(f[1]), "at": aimpt(f[2]), "ay": 0.0, "gp": 0.0})
		for i in int(f[1]):
			if walk:
				bs.append({"t": float(f[0]) + 0.08 * i, "n": 1, "at": aimpt(f[2]), "ay": 0.0, "gp": 0.0})
			mk.append(aimpt(f[2]) + Vector3(0, 0.10 * sin(i * 2.1 + float(f[0]) * 9.0), 0.06 * sin(i * 3.7 + float(f[0]) * 5.0)))
	c["bs"] = bs
	c["mark"] = mk
	c["shots"] = Q.bursts(fire)
	c["tr"] = Q.trac(fire)
	G.aimkeys(c)

static func facing(pos: Vector2, fire: Array) -> float:
	var h := 0.0
	for f: Array in fire:
		var e := aimpt(f[2])
		h += wrapf(atan2(e.y - pos.y, e.x - pos.x) - PI, -PI, PI)
	return PI + h / maxi(1, fire.size())

## Fires from its place, breaks off, runs up the ramp and backs into its rack.
static func runner(q: Dictionary) -> Dictionary:
	var s := -1.0 if int(q.r) < 6 else 1.0
	var pos: Vector2 = q.pos
	var ly: float = q.y
	var rx := D.rack(q.r).origin.x
	var P: Array = [pos]
	if pos.x < -24.0:      # those furthest out close on the runners' lane before they reach the line
		P.append(Vector2(-23.3 if pos.y > 0.0 else -23.6, q.cross))
		P.append(Vector2(-20.5, 0.86))
	else:
		P.append(Vector2(lerpf(pos.x, -17.0, 0.55), lerpf(pos.y, float(q.cross), 0.72)))
	P.append(Vector2(-17.0, ly * 1.12))
	var L := 0.0
	for j in P.size() - 1:
		L += (P[j] as Vector2).distance_to(P[j + 1])
	var v := 4.15 + 0.05 * sin(float(q.r) * 2.0)
	var a: float = float(q.toe) - 0.26 - (L * 1.02 + 1.08) / v
	P.append(Vector2(-10.2, ly * 0.94))
	P.append(Vector2(rx - (0.22 if int(q.r) % 6 == 0 else 0.10), s * 0.55))
	for j in range(P.size() - 3, P.size() - 1):
		L += (P[j] as Vector2).distance_to(P[j + 1])
	var b := a + L / v + 0.62
	var face := -s * PI / 2.0
	var hf := facing(pos, q.fire)
	var go: Array = [{"a": a, "b": b, "n": int(round((b - a) / 0.285)), "ft": "l" if s < 0.0 else "r", "ra": 0.46, "rb": 0.62, "pts": P},
		{"a": b + 0.03, "b": b + 1.08, "n": 3, "ft": "l" if s < 0.0 else "r", "ra": 0.32, "rb": 0.34, "pts": [P[-1], Vector2(rx, s * 1.36)]}]
	var tmp := {"go": [go[0].duplicate(true)]}
	Q.compile(tmp)
	var h: Array = [[0.0, hf], [a - 0.10, hf]]
	var side := -1.0 if pos.y > 0.0 else 1.0      # turns outward, muzzle away from the others
	var t := a + 0.30
	while t < b - 0.62:
		var d := Q.pos(tmp, t + 0.12) - Q.pos(tmp, t - 0.04)
		var g := L_.turn_to(h[-1][1], d.angle())
		if h.size() == 2 and signf(g - hf) != side and absf(g - hf) > 2.4:
			g += TAU * side
		h.append([t, g])
		t += 0.14
	var h1: float = h[-1][1]
	h.append([b, h1 + wrapf(face - h1, -PI, PI) * 0.62])
	h.append([b + 0.42, h1 + wrapf(face - h1, -PI, PI)])
	var c := {"i": q.r, "s": s, "sd": "r" if ly > 0.0 else "l", "seed": float(q.r) * 1.7 + 0.4, "near": b if int(q.r) != 5 else 1e3, "hu": 0.8, "fold": 0.46, "fire": q.fire, "w": [[0.0, 1.0], [a - 0.20, 1.0], [a + 0.12, 0.0]], "lo": [[0.0, 0.0]], "sul": [[0.0, 1.0]],
		"k": [[0.0, q.k], [a - 0.34, q.k], [a + 0.12, 0.0]], "go": go, "h": h, "rel": [[a - 0.14, a + 0.18]], "ay0": [[0.0, 0.0]],
		"look": [[0.0, 0.0], [a + 0.7, 0.0], [a + 0.95, 0.35 * s], [a + 1.35, 0.35 * s], [a + 1.6, 0.0], [b - 0.9, 0.0], [b - 0.45, -0.45 * s], [b + 0.2, 0.0]], "lk": [[0.0, 0.0], [a, 0.0], [a + 0.5, -0.06]]}
	arm(c, q.fire)
	return H.rackin(Q.compile(c))

## The last man: holds at the foot of the ramp, then walks backwards up it, rifle on the field, never turning round.
static func last() -> Dictionary:
	var fire := [[1.96, 3, 2], [3.66, 2, 5], [4.75, 3, 6], [5.70, 2, 5], [6.60, 3, 6], [7.55, 3, 7], [9.24, 3, 5], [9.85, 2, 7], [10.30, 2, 5], [11.62, 3, 7], [12.55, 3, 5], [13.58, 3, 7], [14.55, 3, 5], [15.75, 2, Vector2(-41.8, 3.6)]]
	var P := [Vector2(-18.7, 4.5), Vector2(-17.5, 1.7), Vector2(-15.6, 0.85), Vector2(-13.2, 0.55), Vector2(-10.35, 0.35)]
	var hf := PI
	var c := {"i": 11, "lastman": true, "s": 1.0, "sd": "l", "seed": 4.4, "hu": 0.4, "fold": 0.46, "fire": fire, "w": [[0.0, 1.0]], "lo": [[0.0, 1.0]], "sul": [[0.0, 0.0]],
		"k": [[0.0, 1.0], [10.42, 1.0], [10.85, 0.0], [15.75, 0.0], [16.35, 0.35]], "go": [{"a": 10.75, "b": 15.15, "n": 15, "ft": "r", "ra": 0.5, "rb": 0.6, "pts": P}],
		"h": [[0.0, hf - 0.10], [10.9, hf - 0.10], [12.2, hf]], "ay0": [[0.0, 0.0]], "rel": []}
	arm(c, fire)
	return H.settle(Q.compile(c))

# ================================================================ the pair
const LAPS := [0.34, 0.42, 0.50, 1.40, 1.48]
static func puller() -> Dictionary:
	var c := {"i": 8, "s": -1.0, "sd": "l", "seed": 2.0, "hu": 0.3, "shots": [], "tr": {}, "mark": [], "w": [[0.0, 0.0]], "lo": [[0.0, 1.0]], "h": [[0.0, PI]],
		"go": [{"a": -0.9, "b": 11.8, "n": 30, "ft": "l", "ra": 0.0, "rb": 0.6, "pts": [Vector2(-20.7, -0.70), Vector2(-16.0, -0.66), Vector2(-9.5, -0.55), Vector2(-6.5, -0.56), Vector2(-3.75, -0.24)]}]}
	return H.settle(Q.compile(c))

static func cyc(t: float) -> float:      # time in the drag cycle, tied to the puller's steps
	return DC.CYC * Q.phase(acts[PULLER], t)

## The cripple of drag_cripple.gd, with its own bursts and a pull that dies away when they stop.
static func cripple(t: float) -> Dictionary:
	var live := 1.0 - R.ss(11.4, 12.0, t)
	var u := cyc(t)
	var g := DC.tug(u) * live
	var g2 := DC.tug(u - 0.06) * live
	var sw := sin(TAU * (u / DC.CYC - 0.10)) * live
	var k := 0.0
	var slow := 0.0
	for q: float in LAPS:
		var d := t - q
		if d >= 0.0 and d < 0.8:
			k += exp(-d / 0.045) * minf(1.0, 0.55 + d / 0.02)
			slow += exp(-d / 0.12) * minf(1.0, 0.55 + d / 0.02)
	var up := 1.0 - R.ss(1.75, 2.3, t)
	var p := R.full({})
	p.pel = Vector3(0.830 - 0.022 * g2, -0.100 + 0.016 * sw, 0.140 + 0.007 * maxf(0.0, g2))
	p.pB = DC.bas(0.05 * sw, 0.86 + 0.03 * g2, 0.06 * sw)
	p.cB = DC.bas(0.05 + 0.05 * sw, 0.52 + 0.035 * g - 0.08 * up + 0.012 * slow, 0.05 * sw)
	p.hB = DC.bas(lerpf(0.42 + 0.10 * sw, 0.05, up), lerpf(-0.42 + 0.09 * g2, -0.03 + 0.02 * g2 + 0.01 * slow, up), lerpf(-0.30 - 0.06 * sw, 0.06, up))
	p.hoff = Vector3(0.035, 0.0, -0.030)
	var hop := maxf(0.0, sin(TAU * (u / DC.CYC * 2.0 - 0.30))) * live
	p.flB = DC.bas(-0.55 - 0.07 * sw, 1.10 + 0.05 * g2)
	p.fl = Vector3(1.800 - 0.012 * g2, -0.330 + 0.020 * sw, 0.158 + 0.008 * hop) - (p.flB as Basis).z * B.ANK
	p.kl = Vector3(0.1, -0.55, 1)
	p.frB = DC.bas(0.62 - 0.08 * sw, 0.98 - 0.05 * g2)
	p.fr = Vector3(1.700 - 0.014 * g2, 0.110 + 0.024 * sw, 0.158) - (p.frB as Basis).z * B.ANK
	p.kr = Vector3(0.1, 0.45, 1)
	p.erase("cl")
	p.erase("cr")
	var f := R.frames(p)
	p.rd = R.fwd(0.10 + 0.01 * up + 0.03 * sw * (1.0 - up), lerpf(-0.20, 0.012, up) + 0.012 * k + 0.03 * slow)
	p.ru = (Z + Vector3(0, 0.12, 0)).normalized()
	p.rp = (f.shoulder_r as Vector3) + Vector3(0.055, 0.075, lerpf(-0.165, -0.115, up)) - (p.rd as Vector3) * 0.014 * k
	p.poler = Vector3(-0.5, 0.9, -0.6)
	var sl: Vector3 = f.shoulder_l
	p.lh = {"p": Vector3(sl.x + 0.265 - 0.02 * g2, sl.y - 0.115 + 0.015 * sw, 0.085 + 0.010 * hop), "x": Vector3(0.93, -0.15, -0.22), "z": Vector3(0.22, -0.25, 0.95), "curl": 0.35}
	p.polel = Vector3(-0.6, -0.9, -0.2)
	var fl := 0.55 + 0.35 * sin(t * 21.6) * sin(t * 7.9)
	if int(t * 25.0) % 13 in [4, 5, 9]:
		fl *= 0.25
	p.lit = lerpf(fl, 1.0, up)
	return p

static var miss := 0.0
static var _pair := [-1.0, {}, {}]
static func pair(t: float) -> Array:      # [puller, cripple] in the ship's frame, hand on the harness
	if float(_pair[0]) == t:
		return [_pair[1].duplicate(), _pair[2].duplicate()]
	var c: Dictionary = acts[PULLER]
	var p := H.man(c, t, {})
	var P := Q.pos(c, t)
	var u := cyc(t)
	var live := 1.0 - R.ss(11.4, 12.0, t)
	var side := sin(TAU * (u / DC.CYC + 0.03)) * live
	var g := DC.tug(u + 0.05) * live
	var sl := -(H.ride(P, {}) as Vector2).y      # + when the load hangs below him
	p.pel = Vector3(-0.070 - 0.014 * g, -0.026 * side, 0.760 - 0.010 * cos(2.0 * TAU * (u / DC.CYC - 0.10)) * live)
	p.pyaw = 0.20 + 0.07 * cos(TAU * u / DC.CYC) * live
	p.ppitch = -0.42 + 0.02 * g + 0.25 * sl
	p.proll = -0.06 + 0.035 * side
	p.cyaw = 0.50
	p.cpitch = -0.84 + 0.030 * g + 0.20 * sl
	p.croll = -0.27 - 0.012 * side
	p.hyaw = 0.10 + 0.35 * sin(t * 0.9) * R.ss(1.0, 2.0, t)
	p.hpitch = -0.20
	p.hroll = 0.10
	p.hoff = Vector3(0.02, 0.02, -0.02)
	p.kl = Vector3(1, -0.22, 0)
	p.kr = Vector3(1, 0.34, 0)
	p.poler = Vector3(-0.35, 0.75, -1.0)
	p.polel = Vector3(-0.45, -1.0, 0.1)
	Q.legs(p)
	var cr := cripple(t)
	var loc := B.bp(R.frames(cr).chest, Vector3(-0.105, 0.0, 0.445))
	var dx := 0.0
	var lift := 0.0      # hauled over an edge, its back leaves the ground
	var at := Transform3D.IDENTITY
	var h := Vector3.ZERO
	var inv := (p.root as Transform3D).affine_inverse()
	for n in 24:
		var a := P.x - 0.95 + dx
		var e := P.x - 1.80 + dx
		var y := Q.pos(c, t).y
		var za: float = H.over(a, y, {}) + lift
		var ze := H.over(e, y, {})
		var x := Vector3(e - a, 0, ze - za).normalized()
		var yy := Vector3(0, -1, 0)
		at = Transform3D(Basis(x, yy, x.cross(yy)), Vector3(a, y, za + 0.008) - x * 0.95)
		h = inv * (at * loc)
		var f := R.frames(p)
		var w: Vector3 = h + Vector3(-0.060, -0.005, 0.085) - (f.shoulder_l as Vector3)
		var over := w.length() - 0.57
		miss = maxf(over, 0.0)
		if over <= 0.0:
			break
		if n == 23:
			break
		lift = minf(lift + over * 0.50, 0.40)
		dx = minf(dx + over * 0.25, 0.10)
		p.pel.z = maxf(float(p.pel.z) - over * 0.35, 0.60)
		p.pel.x = minf(float(p.pel.x) + over * 0.25, 0.06)
		p.ppitch = maxf(float(p.ppitch) - over * 0.30, -0.95)
	p["lh"] = {"p": h + Vector3(-0.060, -0.005, 0.085), "x": Vector3(0.50, 0.05, -0.86), "z": Vector3(0.80, -0.30, 0.45), "curl": 1.0}
	# rifle in the right hand, muzzle down and out over the edge of the ramp, away from the runners
	var fr := R.frames(p)
	p.rd = Vector3(0.30, 0.62, -0.72).lerp(Vector3(0.34, 0.22, -0.80), R.ss(-11.6, -10.2, P.x)).normalized()
	p.ru = Vector3(0.45, 0.35, 0.80)
	p.rp = (fr.shoulder_r as Vector3) + Vector3(0.10, 0.16, lerpf(-0.24, -0.02, R.ss(-11.0, -9.4, P.x)))
	cr["root"] = at
	_pair = [t, p.duplicate(), cr.duplicate()]
	return [p, cr]

static func rob(i: int, t: float) -> Dictionary:      # men still on the field or the ramp at lift-off ride the ship
	var X: Transform3D = state(t).X
	var p: Dictionary
	if i >= PULLER:
		p = pair(t)[i - PULLER]
	else:
		var c: Dictionary = acts[i]
		if c.has("in") and t > float(c.in) + 0.48:
			p = K.rack_pose()
			p["root"] = D.rack(c.i)
		else:
			p = H.man(c, t, {})
			if c.has("in"):
				var w := R.ss(float(c.in) - 0.42, float(c.in) + 0.30, t)
				if w > 0.0:
					p = H.into(p, K.rack_pose(), w, R.ss(float(c.in) - 0.12, float(c.in) + 0.47, t))
	p["root"] = X * (p.root as Transform3D)
	return p

static func squad(t: float) -> Array:
	setup()
	var g := ground(t)
	var o: Array = []
	for i in 12:
		var p := rob(i, t)
		p["root"] = Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)) * (p.root as Transform3D)
		o.append(p)
	return o

# ================================================================ the enemy
static func foe_up(i: int, t: float) -> Dictionary:
	var f: Dictionary = FOES[i]
	var u := R.ss(float(f.up), float(f.up) + 0.35, t)
	for q: Array in f.duck:
		u = minf(u, 1.0 - R.ss(float(q[0]), float(q[0]) + 0.20, t) * (1.0 - R.ss(float(q[1]) - 0.30, q[1], t)))
	var yaw := 0.0
	var pit := 0.0
	var k := 0.0
	for b: Array in f.b:
		var to: Vector3 = b[2] if b[2] is Vector3 else (state(clampf(t, float(b[0]) - 0.35, float(b[0]) + 0.5)).X as Transform3D) * Vector3(-9.7, 5.8 * signf(f.at.y + 0.01), 3.7)
		var a := to - Vector3(f.at.x, f.at.y, 1.0)
		var w := R.ss(float(b[0]) - 0.35, float(b[0]) - 0.05, t)
		yaw = yaw + wrapf(atan2(a.y, a.x) - yaw, -PI, PI) * w
		pit = lerpf(pit, clampf(atan2(a.z, Vector2(a.x, a.y).length()), -0.15, 0.55), w)
		for j in int(b[1]):
			var d := t - float(b[0]) - 0.10 * j
			if d >= 0.0 and d < 0.4:
				k += exp(-d / 0.05)
	return G.kneel(u, f.at, yaw, k, pit)

static func foe(i: int, t: float) -> Dictionary:
	var d := t - float(FOES[i].end)
	if d < 0.0:
		return foe_up(i, t)
	var p := V.at(falls[i], d)
	V.put_gun(p, V.at_x(guns[i], d))
	return p

const BAGS := [[-36.9, -3.4, -1.8, -1.0], [-37.2, 1.8, 3.4, -1.0], [-41.1, -0.9, 0.9, -1.0], [-40.9, 3.5, 5.3, -1.0], [-40.9, -5.5, -3.7, -1.0]]
const WALLS := [[-37.75, -6.4, 0.20, 0.80, 0.80], [-37.85, 6.2, 0.20, 0.78, 0.82], [-39.25, 9.6, 0.20, 0.80, 0.80], [-39.25, -9.8, 0.20, 0.76, 0.82], [-26.55, 4.65, 0.20, 0.75, 0.80], [-27.65, -7.95, 0.20, 0.78, 0.80], [-22.15, -3.0, 0.20, 0.72, 0.82], [-22.45, 6.15, 0.20, 0.76, 0.80], [-19.95, -4.6, 0.20, 0.72, 0.80], [-19.65, 4.55, 0.20, 0.72, 0.80]]

static func scenery(S: Array, T: Dictionary) -> void:
	for q: Array in WALLS:
		R.block(S, T, Vector3(q[0], q[1], float(q[4]) * 0.5), Vector3(q[2], q[3], float(q[4]) * 0.5))
	for q: Array in BAGS:
		var n := int(round((float(q[2]) - float(q[1])) / 0.51))
		for r in 5:
			var m := n - (r % 2) - (1 if r == 4 else 0)
			for j in m:
				var h := fposmod(sin(j * 12.9 + r * 78.2 + float(q[1]) * 3.1) * 43758.5, 1.0)
				G.bag(S, T, Vector3(float(q[0]) + 0.05 * (h - 0.5), float(q[1]) + 0.255 + 0.51 * (j + 0.5 * (r % 2) + (0.5 if r == 4 else 0.0)), 0.090 + 0.172 * r), G.SAND if h > 0.45 else G.SAND2)

static func props(S: Array, T: Dictionary, t: float) -> void:
	setup()
	var first := S.size()
	scenery(S, T)
	for i in FOES.size():
		V.build(S, T, foe(i, t))
	var g := ground(t)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
	H.shade(S, scene(t))

# ================================================================ fire and dust
const VT := 95.0
static func effects(S: Array, T: Dictionary, t: float) -> void:
	setup()
	if FX.layered:      # the top picture is laid over the first: what stands in front of a robot must be in it too
		var n0 := S.size()
		scenery(S, T)
		for i in FOES.size():
			V.build(S, T, foe(i, t))
		var g0 := ground(t)
		R._move(S, n0, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g0.x, -g0.y, 0)))
	H.ship(S, scene(t))
	FX.downwash(S, T, t, scene, ground, 0.8)
	var g := ground(t)
	for nm: String in GUNS:
		var times: Array = []
		var at: Array = []
		for b: Array in GUNS[nm].b:
			for j in int(b[1]):
				times.append(float(b[0]) + 0.10 * j)
				at.append((b[2] if b[2] is Vector3 else aimpt(b[2]) - Vector3(0, 0, 0.35)) + Vector3(0.8 * sin(j * 2.6 + float(b[0])), 0.55 * sin(j * 4.3 + float(b[0]) * 3.0), 0.0))
		FX.cannon(S, T, t, times, func(t0, i): return FX.muzzle(scene(t0), nm, i), func(t0, i): return (at[i] as Vector3) - Vector3(ground(t0).x, ground(t0).y, 0), ground)
	var first := S.size()
	var pt := M.part(S, 8)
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
				R.streak(pt, T, p + x * a, p + x * minf(L, a + 1.9), 0.013)
		G.soft(pt, p + x * L, d - L / VT, 0.17, Vector3(0.22, 0, 0.12), 0.42, 0.17)
		if d < 0.7 and int(s.j) % 2 == 0:
			var hh := float((int(s.j) * 37) % 11) / 11.0
			var c := R.bounce(s.port, (s.y as Vector3) * (1.35 + 0.5 * hh) + Vector3(0, 0, 1.25 + 0.45 * hh), d, 0.008, 0.42, 0.32, hh * 6.0)
			M.cyl(pt, T, c[0], c[1], 0.0085, 0.028, 4, R.flat(Color8(196, 150, 70)), {"edge": false})
	for s: Dictionary in foeshots:
		var d := t - float(s.t)
		if d < 0.0 or d > 1.0:
			continue
		var p: Vector3 = s.a
		var x := ((s.b as Vector3) - p).normalized()
		var L := p.distance_to(s.b)
		if d < 0.045:
			R.puff(pt, p + x * 0.06, 0.13, Color(1.0, 0.80, 0.38, 0.55))
			R.puff(pt, p + x * 0.04, 0.06, Color(1.0, 0.97, 0.82, 0.9))
		var a := VT * d
		if a < L:
			M.cyl(pt, T, p + x * (a + minf(L, a + 1.6)) * 0.5, x, 0.013, (minf(L, a + 1.6) - a) * 0.5, 4, R.flat(Color8(250, 238, 150)), {"edge": false})
		elif s.ship:
			FX.ricochet(S, T, s.b, (s.n as Vector3).normalized(), d - L / VT, int(s.j) + int(s.i) * 5)
		else:
			G.soft(pt, s.b, d - L / VT, 0.20, Vector3(0.15, 0, 0.25), 0.5, 0.18)
	for i in LASTMAN:
		var c: Dictionary = acts[i]
		for k: String in ["l", "r"]:
			for q: Dictionary in c.pl[k]:
				if float(q.u) < 1e5 and float(q.v1) > 2.6 and (q.s as Vector3).x < H.XT and t > float(q.u) - 0.04 and t < float(q.u) + 0.32:
					G.soft(pt, (q.s as Vector3) + R.fwd(q.y, 0) * 0.12, t - float(q.u) + 0.04, 0.10, -R.fwd(q.y, 0) * 0.12, 0.34, 0.13)
	# the cripple leaves smoke, sparks and a trail of dust
	var X: Transform3D = state(t).X
	for j in 16:
		var age := fposmod(t, 0.1) + 0.1 * j
		var t0 := t - age
		if t0 < 0.0 or t0 > 12.6:
			continue
		var c := pair(t0)[1] as Dictionary
		var f := R.frames(c)
		var o: Transform3D = c.root
		var u := age / 1.6
		R.puff(pt, o * B.bp(f.chest, Vector3(0.10, -0.05, 0.10)) + Vector3(0.10 * age, 0.05 * sin(j * 2.0 + floorf(t * 10.0)), 0.55 * age), 0.03 + 0.09 * age, Color(0.30, 0.30, 0.32, 0.22 * minf(1.0, age * 6.0) * (1.0 - u)))
		if age < 0.75 and t0 < 11.2 and (o * Vector3(1.8, 0, 0)).x < H.XT:
			for w: Vector3 in [Vector3(1.86, -0.34, 0.03), Vector3(1.78, 0.12, 0.03)]:
				R.puff(pt, o * w + Z * 0.10 * age, 0.045 + 0.10 * sqrt(age), Color(0.62, 0.60, 0.52, 0.15 * (1.0 - age / 0.75)))
	for q: float in [0.25, 1.15, 2.4, 3.1, 4.6, 5.7, 7.0, 8.3, 9.5]:
		if t >= q and t < q + 0.4:
			var c := pair(q)[1] as Dictionary
			R.sparks(S, T, (c.root as Transform3D) * B.bp(R.frames(c).thigh_l, Vector3(0.03, -0.05, 0.02)), t - q, 7, 1.5, Vector3(-0.3, -0.5, 0.8), 0.30, int(q * 10.0))
	for i in FOES.size():
		var d := t - float(FOES[i].end)
		if d > 0.0 and d < 1.6:
			V.hurt(S, T, (falls[i][0].pel as Vector3) + Vector3(0.1, 0, 0.45), (FOES[i].push as Vector3).normalized() * -0.4 + Vector3(0, 0, 0.3), d, 0.7, i + 2)
			V.thud(S, (V.at(falls[i], 0.7).pel as Vector3) * Vector3(1, 1, 0), d - 0.55, 0.30, 0.8)
	R._move(S, first, S.size(), Transform3D(Basis.IDENTITY, Vector3(-g.x, -g.y, 0)))
